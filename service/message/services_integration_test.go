//go:build integration

package message_test

import (
	"bytes"
	"crypto/ecdh"
	"crypto/ed25519"
	"crypto/rand"
	"fmt"
	"io"
	"net/http"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/filetransfer"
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
	ownerView := &mediapb.DownloadRequest{SessionToken: owner.SessionToken, GroupId: groupID, MsgId: 1, ResourceId: asset.ResourceId}
	issue(t, g, "media/Get", ownerView, &mediapb.AssetResponse{})
	view := &mediapb.AssetResponse{}
	issue(t, g, "media/Get", download, view)
	a := view.Asset
	key := filetransfer.Key{Key: a.DecryptKey, Prefix: a.Encryption.NoncePrefix, Context: a.Encryption.ContextId}
	for offset := 0; offset < len(content); offset += int(asset.ChunkSize) {
		i := offset / int(asset.ChunkSize)
		start := int64(i * filetransfer.CipherChunk)
		end := min(start+filetransfer.CipherChunk, filetransfer.CipherSize(asset.Size))
		req, err := http.NewRequestWithContext(t.Context(), "GET", a.FileUrl, nil)
		if err != nil {
			t.Fatal("missing signed download")
		}
		req.Header.Set("Range", fmt.Sprintf("bytes=%d-%d", start, end-1))
		resp, err := g.http.Do(req)
		if err != nil {
			t.Fatal("GET failed")
		}
		body, err := io.ReadAll(resp.Body)
		resp.Body.Close()
		if err != nil || resp.StatusCode != 206 {
			t.Fatal("invalid range")
		}
		plain, err := key.Transform(a.Size, uint32(i), body, true)
		if err != nil || !bytes.Equal(plain, content[offset:min(offset+int(asset.ChunkSize), len(content))]) {
			t.Fatal("frame differs")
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
	reject(t, g, "media/Get", ownerView, &mediapb.AssetResponse{}, "media", int32(mediapb.ErrorCode_MEDIA_FORBIDDEN))
	// Revoking a message does not delete its author's independent upload.
	issue(t, g, "media/Get", &mediapb.DownloadRequest{
		SessionToken: owner.SessionToken, ResourceId: asset.ResourceId,
	}, &mediapb.AssetResponse{})
	history := &pb.PageResponse{}
	issue(t, g, "message/History", &pb.HistoryRequest{SessionToken: member.SessionToken, GroupId: groupID}, history)
	if len(history.Messages) != 1 || history.Messages[0].RevokedAtMs == 0 || history.Messages[0].Content != nil {
		t.Fatal("history did not replace the revoked message with a placeholder")
	}
}

func uploadFile(t *testing.T, g *gateway, session string, data []byte) *mediapb.Asset {
	t.Helper()
	upload := &mediapb.UploadResponse{}
	issue(t, g, "media/PreUpload", &mediapb.BeginUploadRequest{
		SessionToken: session, RequestId: "test-upload", Size: int64(len(data)), Filename: "fixture.bin",
		MediaType: "application/octet-stream", Mode: mediapb.Mode_MODE_SERVER_ENCRYPTED,
	}, upload)
	asset := upload.Asset
	if asset.GetChunkSize() <= 0 || asset.GetChunkSize() >= int64(len(data)) {
		t.Fatal("expected a multi-chunk upload")
	}
	key := filetransfer.Key{Key: upload.AesKey, Prefix: upload.Encryption.NoncePrefix, Context: upload.Encryption.ContextId}
	var enc []byte
	for offset := 0; offset < len(data); offset += filetransfer.PlainChunk {
		frame, e := key.Transform(asset.Size, uint32(offset/filetransfer.PlainChunk), data[offset:min(offset+filetransfer.PlainChunk, len(data))], false)
		if e != nil {
			t.Fatal(e)
		}
		enc = append(enc, frame...)
	}
	req, e := http.NewRequestWithContext(t.Context(), "PUT", upload.Parts[0].UploadUrl, bytes.NewReader(enc))
	if e != nil {
		t.Fatal("invalid grant")
	}
	res, e := g.http.Do(req)
	if e != nil {
		t.Fatal("PUT failed")
	}
	res.Body.Close()
	if res.StatusCode != 200 || res.Header.Get("ETag") == "" {
		t.Fatal("missing S3 receipt")
	}
	completed := &mediapb.UploadResponse{}
	for range 2 {
		issue(t, g, "media/CompleteUpload", &mediapb.CompleteUploadRequest{SessionToken: session, ResourceId: asset.ResourceId, UploadId: upload.UploadId, Etags: []string{res.Header.Get("ETag")}}, completed)
	}
	if !completed.GetAsset().GetReady() {
		t.Fatal("completed asset is not ready")
	}
	return completed.Asset
}

func TestComposeDeviceKeys(t *testing.T) {
	g := composeGateway(t)
	stamp := fmt.Sprint(time.Now().UnixNano())
	alice := register(t, g, "ka_"+stamp, "ci-keys-alice")
	bob := register(t, g, "kb_"+stamp, "ci-keys-bob-phone")
	computer := loginDevice(t, g, "kb_"+stamp, "ci-keys-bob-computer")
	becomeContacts(t, g, alice, bob)
	bundle := publishBundle(t, g, bob, 0)
	// Bob has never connected to MQTT. Only a published key and a valid
	// device login are needed, even for the first message.
	list := func(after string) *keypb.ListResponse {
		page := &keypb.ListResponse{}
		issue(t, g, "key/List", &keypb.ListRequest{SessionToken: alice.SessionToken, UserId: bob.Profile.Id, AfterDeviceId: after, Limit: 1}, page)
		return page
	}
	if page := list(""); len(page.Bundles) != 1 || page.Bundles[0].DeviceId != bob.DeviceId || page.Bundles[0].Online {
		t.Fatal("offline phone missing from device list")
	}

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
		issue(t, g, "message/Sync", &pb.SyncRequest{SessionToken: device.SessionToken, PeerId: alice.Profile.Id, After: proto.Int64(0)}, page)
		if page.Cursor != result.Message.MsgId {
			t.Fatal("wrong offline sync position")
		}
		history := &pb.PageResponse{}
		issue(t, g, "message/History", &pb.HistoryRequest{SessionToken: device.SessionToken, PeerId: alice.Profile.Id}, history)
		if len(history.Messages) != 1 || len(page.Messages) != 1 || !proto.Equal(history.Messages[0], page.Messages[0]) {
			t.Fatal("sync and history disagree on the device envelope")
		}
		if page.Messages[0].GetMsgId() != result.Message.MsgId {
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

	other := publishBundle(t, g, computer, 0)
	first, second := bob, computer
	if first.DeviceId > second.DeviceId {
		first, second = second, first
	}
	both := proto.Clone(stale).(*pb.SendRequest)
	both.ClientMsgId = "mixed-presence"
	body := both.Content.GetEncrypted()
	body.Envelopes[0].BundleVersion = rotated.Version
	body.Envelopes = append(body.Envelopes, &pb.DeviceEnvelope{DeviceId: computer.DeviceId, BundleVersion: other.Version, Ciphertext: []byte("for the computer")})
	subscribe(t, computer)
	presence := map[string]bool{}
	for page := list(""); ; page = list(page.NextDeviceId) {
		for _, b := range page.Bundles {
			presence[b.DeviceId] = b.Online
		}
		if page.NextDeviceId == "" {
			break
		}
	}
	if len(presence) != 2 || presence[bob.DeviceId] || !presence[computer.DeviceId] {
		t.Fatal("wrong presence for phone and computer")
	}
	mixed := &pb.MessageResponse{}
	issue(t, g, "message/Send", both, mixed)
	for i, device := range []*userpb.AuthResponse{bob, computer} {
		batch := &pb.BatchSyncResponse{}
		issue(t, g, "message/BatchSync", &pb.BatchSyncRequest{SessionToken: device.SessionToken,
			Positions: []*pb.SyncPosition{{PeerId: alice.Profile.Id, After: result.Message.MsgId, ConfirmAfter: true}}}, batch)
		if len(batch.Pages) != 1 || batch.Pages[0].Page == nil {
			t.Fatal("missing peer page")
		}
		page := batch.Pages[0].Page
		if len(page.Messages) != 1 || page.Messages[0].MsgId != mixed.Message.MsgId {
			t.Fatal("mixed presence message missing")
		}
		env := page.Messages[0].Content.GetEncrypted().GetEnvelopes()
		if len(env) != 1 || !proto.Equal(env[0], body.Envelopes[i]) {
			t.Fatal("device received the wrong envelope")
		}
	}
	both.ClientMsgId = "logged-out-target"
	issue(t, g, "user/Logout", &userpb.LogoutRequest{SessionToken: first.SessionToken}, &userpb.LogoutResponse{})
	reject(t, g, "message/Send", both, &pb.MessageResponse{}, "key", int32(keypb.ErrorCode_KEY_FORBIDDEN))
	if page := list(""); len(page.Bundles) != 0 || page.NextDeviceId != first.DeviceId {
		t.Fatal("filtered page lost its cursor or returned a logged-out device")
	}
	page := list(first.DeviceId)
	if len(page.Bundles) != 1 || page.Bundles[0].DeviceId != second.DeviceId {
		t.Fatal("missing active login after filtered page")
	}
	issue(t, g, "key/Revoke", &keypb.RevokeRequest{SessionToken: second.SessionToken, ExpectedVersion: page.Bundles[0].Version}, &keypb.BundleResponse{})
	both.ClientMsgId = "revoked-target"
	for _, env := range body.Envelopes {
		if env.DeviceId == second.DeviceId {
			body.Envelopes = []*pb.DeviceEnvelope{env}
			break
		}
	}
	reject(t, g, "message/Send", both, &pb.MessageResponse{}, "key", int32(keypb.ErrorCode_KEY_FORBIDDEN))
	if len(list("").Bundles) != 0 {
		t.Fatal("revoked or logged-out bundle still offered")
	}
	issue(t, g, "message/Send", send, retry)
	if retry.Message.GetMsgId() != result.Message.MsgId {
		t.Fatal("retry after logout/revocation lost the original result")
	}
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
