package core

import (
	"bytes"
	"crypto/sha256"
	"github.com/nyan233/airim/client/pb"
	keypb "github.com/nyan233/airim/service/key/client/pb"
	"google.golang.org/protobuf/proto"
	"testing"
)

func privateFixture(t *testing.T, user int64, device string) (*pb.DeviceKeys, *keypb.Bundle) {
	t.Helper()
	keys, err := GenerateDeviceKeys()
	if err != nil {
		t.Fatal(err)
	}
	p, err := BuildPublishRequest(&pb.BuildPublishRequest{Keys: keys, UserId: user, DeviceId: device, SessionToken: "test"})
	if err != nil {
		t.Fatal(err)
	}
	fingerprint := sha256.Sum256(p.IdentityPublicKey)
	return keys, &keypb.Bundle{UserId: user, DeviceId: device, Version: 1, IdentityPublicKey: p.IdentityPublicKey, AgreementPublicKey: p.AgreementPublicKey, Signature: p.Signature, Fingerprint: fingerprint[:]}
}
func TestSealedTextAuthenticatedContext(t *testing.T) {
	a, ab := privateFixture(t, 1, "device-a")
	b, bb := privateFixture(t, 2, "device-b")
	r := &pb.SealTextRequest{Keys: a, Sender: ab, Recipients: []*keypb.Bundle{ab, bb}, PeerId: 2, ClientMsgId: "test-1", Text: "私密文字 👋"}
	sealed, err := SealText(r)
	if err != nil {
		t.Fatal(err)
	}
	for i, local := range []*keypb.Bundle{ab, bb} {
		keys, peer := a, int64(2)
		if i == 1 {
			keys, peer = b, 1
		}
		req := &pb.OpenTextRequest{Keys: keys, Local: local, Envelope: sealed.Envelopes[i], SenderId: 1, PeerId: peer, PinnedFingerprint: ab.Fingerprint}
		opened, err := OpenText(req)
		if err != nil || opened.GetText() != r.Text {
			t.Fatalf("round trip: %v", err)
		}
		if bytes.Contains(sealed.Envelopes[i].Ciphertext, []byte(r.Text)) {
			t.Fatal("plaintext leaked")
		}
	}
	req := &pb.OpenTextRequest{Keys: b, Local: bb, Envelope: sealed.Envelopes[1], SenderId: 1, PeerId: 1}
	for _, test := range []struct {
		name   string
		mutate func(*pb.OpenTextRequest)
	}{
		{"ciphertext", func(r *pb.OpenTextRequest) { r.Envelope.Ciphertext[0] ^= 1 }},
		{"signature", func(r *pb.OpenTextRequest) { r.Envelope.Signature[0] ^= 1 }},
		{"sender", func(r *pb.OpenTextRequest) { r.SenderId = 3 }},
		{"conversation", func(r *pb.OpenTextRequest) { r.PeerId = 3 }},
		{"recipient", func(r *pb.OpenTextRequest) { r.Envelope.RecipientDeviceId = "another-device" }},
		{"message identity", func(r *pb.OpenTextRequest) { r.Envelope.ClientMsgId = "another-message" }},
		{"changed fingerprint", func(r *pb.OpenTextRequest) { r.PinnedFingerprint = bytes.Repeat([]byte{1}, 32) }},
	} {
		t.Run(test.name, func(t *testing.T) {
			copy := proto.Clone(req).(*pb.OpenTextRequest)
			test.mutate(copy)
			if _, err := OpenText(copy); err == nil {
				t.Fatal("accepted forged private envelope")
			}
		})
	}
	again, err := SealText(r)
	if err != nil {
		t.Fatal(err)
	}
	if bytes.Equal(again.Envelopes[1].Ciphertext, sealed.Envelopes[1].Ciphertext) {
		t.Fatal("encryption reused ephemeral randomness")
	}
}
func TestSealedTextRejectsInvalidRecipient(t *testing.T) {
	keys, local := privateFixture(t, 1, "a")
	_, stranger := privateFixture(t, 3, "c")
	_, err := SealText(&pb.SealTextRequest{Keys: keys, Sender: local, Recipients: []*keypb.Bundle{stranger}, PeerId: 2, ClientMsgId: "id", Text: "secret"})
	if err == nil {
		t.Fatal("accepted stranger")
	}
}
