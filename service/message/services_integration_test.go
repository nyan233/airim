//go:build integration

package message_test

import (
	"bytes"
	"crypto/ecdh"
	"crypto/ed25519"
	"crypto/rand"
	"fmt"
	"testing"

	grouppb "github.com/nyan233/airim/service/group/client/pb"
	keypb "github.com/nyan233/airim/service/key/client/pb"
	mediapb "github.com/nyan233/airim/service/media/client/pb"
	"github.com/nyan233/airim/service/message/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

func TestComposeGroupMedia(t *testing.T) {
	g := composeGateway(t)
	owner := register(t, g, "ci_group_owner", "ci-group-owner")
	member := register(t, g, "ci_group_member", "ci-group-member")
	outsider := register(t, g, "ci_group_outsider", "ci-group-outsider")
	group := &grouppb.GroupResponse{}
	issue(t, g, "group/Create", &grouppb.CreateRequest{
		SessionToken: owner.SessionToken, RequestId: "new-group", Name: "Media test group",
	}, group)
	groupID := group.GetGroup().GetGroupId()
	if groupID == "" {
		t.Fatal("group creation did not return an ID")
	}
	issue(t, g, "group/AddMember", &grouppb.MemberRequest{
		SessionToken: owner.SessionToken, GroupId: groupID, UserId: member.Profile.Id,
	}, &grouppb.MemberResponse{})
	issue(t, g, "group/SetMember", &grouppb.SetMemberRequest{
		SessionToken: owner.SessionToken, GroupId: groupID, UserId: member.Profile.Id, Muted: proto.Bool(true),
	}, &grouppb.MemberResponse{})
	reject(t, g, "message/Send", &pb.SendRequest{
		SessionToken: member.SessionToken, GroupId: groupID, ClientMsgId: "muted-send",
		Kind: pb.Kind_KIND_TEXT, Content: textBody("cannot post"),
	}, &pb.MessageResponse{}, "message", int32(pb.ErrorCode_MESSAGE_FORBIDDEN))

	events := subscribe(t, member)
	issue(t, g, "group/BindSubscriptions", &grouppb.BindSubscriptionsRequest{SessionToken: member.SessionToken}, &grouppb.BindSubscriptionsResponse{})
	content := bytes.Repeat([]byte("file fixture\n"), 20000)
	asset := uploadFile(t, g, owner.SessionToken, content)
	sent := &pb.MessageResponse{}
	issue(t, g, "message/Send", &pb.SendRequest{
		SessionToken: owner.SessionToken, GroupId: groupID, ClientMsgId: "file",
		Kind: pb.Kind_KIND_FILE, Content: &pb.MessageContent{
			Body: &pb.MessageContent_Media{Media: &pb.MediaContent{ResourceId: asset.ResourceId}},
		},
	}, sent)
	if sent.GetMessage().GetMsgId() != 1 || sent.GetMessage().GetContent().GetMedia().GetResourceId() != asset.ResourceId {
		t.Fatal("group message did not retain the media reference")
	}
	expectNewMessage(t, events, 0, groupID, 1)

	download := &mediapb.DownloadRequest{
		SessionToken: member.SessionToken, GroupId: groupID, MsgId: 1, ResourceId: asset.ResourceId,
	}
	for offset := 0; offset < len(content); offset += int(asset.ChunkSize) {
		page := &mediapb.ChunkResponse{}
		issue(t, g, "media/DownloadChunk", &mediapb.DownloadChunkRequest{
			SessionToken: member.SessionToken, Resource: &mediapb.DownloadRequest{GroupId: groupID, MsgId: 1, ResourceId: asset.ResourceId}, Index: int64(offset) / asset.ChunkSize,
		}, page)
		end := min(offset+int(asset.ChunkSize), len(content))
		if !bytes.Equal(page.Data, content[offset:end]) {
			t.Fatalf("downloaded chunk at offset %d differs", offset)
		}
	}
	reject(t, g, "media/Get", &mediapb.DownloadRequest{
		SessionToken: outsider.SessionToken, GroupId: groupID, MsgId: 1, ResourceId: asset.ResourceId,
	}, &mediapb.AssetResponse{}, "message", int32(pb.ErrorCode_MESSAGE_FORBIDDEN))

	reject(t, g, "message/Revoke", &pb.MessageRequest{
		SessionToken: member.SessionToken, GroupId: groupID, MsgId: 1,
	}, &pb.MessageResponse{}, "message", int32(pb.ErrorCode_MESSAGE_FORBIDDEN))
	revoked := &pb.MessageResponse{}
	request := &pb.MessageRequest{SessionToken: owner.SessionToken, GroupId: groupID, MsgId: 1}
	issue(t, g, "message/Revoke", request, revoked)
	repeated := &pb.MessageResponse{}
	issue(t, g, "message/Revoke", request, repeated)
	if revoked.GetMessage().GetRevokedAtMs() == 0 || !proto.Equal(revoked, repeated) {
		t.Fatal("repeated revocation did not retain the same placeholder")
	}
	status := &pb.StatusResponse{}
	issue(t, g, "message/CheckStatus", &pb.CheckStatusRequest{SessionToken: member.SessionToken, GroupId: groupID, MsgIds: []int64{1}}, status)
	if len(status.Messages) != 1 || status.Messages[0].RevokedAtMs != revoked.Message.RevokedAtMs {
		t.Fatal("status check did not report the revocation")
	}
	reject(t, g, "media/Get", download, &mediapb.AssetResponse{}, "media", int32(mediapb.ErrorCode_MEDIA_FORBIDDEN))
	history := &pb.PageResponse{}
	issue(t, g, "message/History", &pb.HistoryRequest{SessionToken: member.SessionToken, GroupId: groupID}, history)
	if len(history.Messages) != 1 || history.Messages[0].RevokedAtMs == 0 || history.Messages[0].Content != nil {
		t.Fatal("history did not replace the revoked message with a placeholder")
	}
}

func uploadFile(t *testing.T, g *gateway, session string, data []byte) *mediapb.Asset {
	t.Helper()
	upload := &mediapb.UploadResponse{}
	issue(t, g, "media/BeginUpload", &mediapb.BeginUploadRequest{
		SessionToken: session, RequestId: "test-upload", Size: int64(len(data)), Filename: "fixture.bin",
		MediaType: "application/octet-stream", Mode: mediapb.Mode_MODE_SERVER_ENCRYPTED,
	}, upload)
	asset := upload.Asset
	if asset.GetChunkSize() <= 0 || asset.GetChunkSize() >= int64(len(data)) {
		t.Fatal("expected a multi-chunk upload")
	}
	chunkSize := int(asset.ChunkSize)
	for offset := 0; offset < len(data); offset += chunkSize {
		chunk := &mediapb.UploadChunkRequest{SessionToken: session, ResourceId: asset.ResourceId,
			Index: int64(offset / chunkSize), Data: data[offset:min(offset+chunkSize, len(data))]}
		for range 2 {
			reply := &mediapb.UploadResponse{}
			issue(t, g, "media/UploadChunk", chunk, reply)
			if reply.NextChunk != chunk.Index+1 {
				t.Fatal("retry advanced the upload more than once")
			}
		}
	}
	completed := &mediapb.UploadResponse{}
	issue(t, g, "media/CompleteUpload", &mediapb.CompleteUploadRequest{SessionToken: session, ResourceId: asset.ResourceId}, completed)
	if !completed.GetAsset().GetReady() {
		t.Fatal("completed asset is not ready")
	}
	return completed.Asset
}

func TestComposeDeviceKeys(t *testing.T) {
	g := composeGateway(t)
	alice := register(t, g, "ci_keys_alice", "ci-keys-alice")
	bob := register(t, g, "ci_keys_bob", "ci-keys-bob-phone")
	computer := loginDevice(t, g, "ci_keys_bob", "ci-keys-bob-computer")
	becomeContacts(t, g, alice, bob)
	bundle := publishBundle(t, g, bob, 0)
	subscribe(t, bob)

	opaque := []byte("an opaque envelope for Bob's phone")
	send := &pb.SendRequest{SessionToken: alice.SessionToken, PeerId: bob.Profile.Id, ClientMsgId: "sealed-message",
		Kind: pb.Kind_KIND_ENCRYPTED, Content: &pb.MessageContent{
			Body: &pb.MessageContent_Encrypted{Encrypted: &pb.EncryptedContent{
				Protocol:  "test-envelope",
				Envelopes: []*pb.DeviceEnvelope{{DeviceId: bob.DeviceId, BundleVersion: bundle.Version, Ciphertext: opaque}},
			}},
		}}
	result := &pb.MessageResponse{}
	issue(t, g, "message/Send", send, result)
	if result.GetMessage().GetMsgId() <= 0 {
		t.Fatal("encrypted send did not produce a message ID")
	}
	for _, device := range []*userpb.AuthResponse{bob, computer} {
		page := &pb.PageResponse{}
		issue(t, g, "message/History", &pb.HistoryRequest{SessionToken: device.SessionToken, PeerId: alice.Profile.Id}, page)
		if len(page.Messages) != 1 || page.Messages[0].GetMsgId() != result.Message.MsgId {
			t.Fatal("encrypted message did not appear in the device history")
		}
		envelopes := page.Messages[0].GetContent().GetEncrypted().GetEnvelopes()
		if device == computer {
			if page.Messages[0].Content != nil {
				t.Fatal("unselected device received encrypted content")
			}
		} else if len(envelopes) != 1 || envelopes[0].DeviceId != bob.DeviceId || !bytes.Equal(envelopes[0].Ciphertext, opaque) {
			t.Fatal("selected device did not receive its envelope")
		}
	}
	rotated := publishBundle(t, g, bob, bundle.Version)
	if rotated.Version != bundle.Version+1 || bytes.Equal(rotated.Fingerprint, bundle.Fingerprint) {
		t.Fatal("identity key rotation did not change the version and fingerprint")
	}
	retry := &pb.MessageResponse{}
	issue(t, g, "message/Send", send, retry)
	if retry.GetMessage().GetMsgId() != result.Message.MsgId {
		t.Fatal("retry after key rotation created a second message")
	}
	stale := proto.Clone(send).(*pb.SendRequest)
	stale.ClientMsgId = "stale-recipient-version"
	reject(t, g, "message/Send", stale, &pb.MessageResponse{}, "key", int32(keypb.ErrorCode_KEY_FORBIDDEN))
}

func publishBundle(t *testing.T, g *gateway, auth *userpb.AuthResponse, previous int64) *keypb.Bundle {
	t.Helper()
	public, private, err := ed25519.GenerateKey(rand.Reader)
	if err != nil {
		t.Fatal(err)
	}
	agreement, err := ecdh.X25519().GenerateKey(rand.Reader)
	if err != nil {
		t.Fatal(err)
	}
	agreementPublic := agreement.PublicKey().Bytes()
	proof := append([]byte(fmt.Sprintf("airim-device-bundle-v1\n%d\n%s\n%d\n", auth.Profile.Id, auth.DeviceId, previous+1)), agreementPublic...)
	res := &keypb.BundleResponse{}
	issue(t, g, "key/Publish", &keypb.PublishRequest{SessionToken: auth.SessionToken, ExpectedVersion: previous,
		IdentityPublicKey: public, AgreementPublicKey: agreementPublic, Signature: ed25519.Sign(private, proof)}, res)
	if res.GetBundle().GetVersion() <= 0 || len(res.GetBundle().GetFingerprint()) == 0 {
		t.Fatal("key publication did not return a versioned fingerprint")
	}
	return res.Bundle
}
