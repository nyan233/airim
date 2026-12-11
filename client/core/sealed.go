package core

import (
	"bytes"
	"crypto/ed25519"
	"crypto/rand"
	"errors"
	"strings"
	"unicode/utf8"

	"github.com/nyan233/airim/client/pb"
	keypb "github.com/nyan233/airim/service/key/client/pb"
	"golang.org/x/crypto/nacl/box"
	"google.golang.org/protobuf/proto"
)

func checkLocal(keys *pb.DeviceKeys, bundle *keypb.Bundle) error {
	if err := VerifyBundle(&pb.VerifyBundleRequest{Bundle: bundle, UserId: bundle.GetUserId(), DeviceId: bundle.GetDeviceId()}); err != nil {
		return err
	}
	if len(keys.GetIdentitySeed()) != 32 || len(keys.GetAgreementPrivateKey()) != 32 {
		return errors.New("invalid local private keys")
	}
	built, err := BuildPublishRequest(&pb.BuildPublishRequest{Keys: keys, UserId: bundle.UserId, DeviceId: bundle.DeviceId, ExpectedVersion: bundle.Version - 1, SessionToken: "local"})
	if err != nil {
		return err
	}
	if !bytes.Equal(built.IdentityPublicKey, bundle.IdentityPublicKey) || !bytes.Equal(built.AgreementPublicKey, bundle.AgreementPublicKey) {
		return errors.New("local bundle does not match private keys")
	}
	return nil
}
func envelopeBytes(e *pb.SealedEnvelope) ([]byte, error) {
	clone := proto.Clone(e).(*pb.SealedEnvelope)
	clone.Signature = nil
	data, err := proto.MarshalOptions{Deterministic: true}.Marshal(clone)
	return append([]byte("airim-sealed-text-v1\x00"), data...), err
}
func SealText(r *pb.SealTextRequest) (*pb.SealedText, error) {
	if err := checkLocal(r.GetKeys(), r.GetSender()); err != nil {
		return nil, err
	}
	if r.PeerId <= 0 || r.PeerId == r.Sender.UserId || len(r.ClientMsgId) == 0 || len(r.ClientMsgId) > 128 || !utf8.ValidString(r.Text) || strings.TrimSpace(r.Text) == "" || len(r.Text) > 16384 || len(r.Recipients) == 0 || len(r.Recipients) > 32 {
		return nil, errors.New("invalid private text request")
	}
	out := &pb.SealedText{}
	seen := map[string]bool{}
	hasPeer := false
	for _, recipient := range r.Recipients {
		if err := VerifyBundle(&pb.VerifyBundleRequest{Bundle: recipient, UserId: recipient.GetUserId(), DeviceId: recipient.GetDeviceId()}); err != nil {
			return nil, err
		}
		if seen[recipient.DeviceId] || (recipient.UserId != r.PeerId && recipient.UserId != r.Sender.UserId) {
			return nil, errors.New("invalid private recipient")
		}
		seen[recipient.DeviceId] = true
		hasPeer = hasPeer || recipient.UserId == r.PeerId
		public := [32]byte{}
		copy(public[:], recipient.AgreementPublicKey)
		sealed, err := box.SealAnonymous(nil, []byte(r.Text), &public, rand.Reader)
		if err != nil {
			return nil, err
		}
		e := &pb.SealedEnvelope{Sender: proto.Clone(r.Sender).(*keypb.Bundle), PeerId: r.PeerId, ClientMsgId: r.ClientMsgId, RecipientUserId: recipient.UserId, RecipientDeviceId: recipient.DeviceId, RecipientFingerprint: recipient.Fingerprint, Ciphertext: sealed}
		e.Sender.Online = false
		data, err := envelopeBytes(e)
		if err != nil {
			return nil, err
		}
		e.Signature = ed25519.Sign(ed25519.NewKeyFromSeed(r.Keys.IdentitySeed), data)
		out.Envelopes = append(out.Envelopes, e)
	}
	if !hasPeer {
		return nil, errors.New("a peer recipient is required")
	}
	return out, nil
}
func OpenText(r *pb.OpenTextRequest) (*pb.OpenTextResponse, error) {
	if err := checkLocal(r.GetKeys(), r.GetLocal()); err != nil {
		return nil, err
	}
	e := r.GetEnvelope()
	sender := e.GetSender()
	if sender.GetUserId() != r.SenderId || e.GetRecipientUserId() != r.Local.UserId || e.GetRecipientDeviceId() != r.Local.DeviceId || !bytes.Equal(e.GetRecipientFingerprint(), r.Local.Fingerprint) || e.GetClientMsgId() == "" {
		return nil, errors.New("private envelope identity mismatch")
	}
	if (r.SenderId == r.Local.UserId && e.PeerId != r.PeerId) || (r.SenderId != r.Local.UserId && (r.SenderId != r.PeerId || e.PeerId != r.Local.UserId)) {
		return nil, errors.New("private envelope conversation mismatch")
	}
	if err := VerifyBundle(&pb.VerifyBundleRequest{Bundle: sender, UserId: r.SenderId, DeviceId: sender.DeviceId, PinnedFingerprint: r.PinnedFingerprint}); err != nil {
		return nil, err
	}
	data, err := envelopeBytes(e)
	if err != nil {
		return nil, err
	}
	if !ed25519.Verify(ed25519.PublicKey(sender.IdentityPublicKey), data, e.Signature) {
		return nil, errors.New("private envelope signature invalid")
	}
	pub, priv := [32]byte{}, [32]byte{}
	copy(pub[:], r.Local.AgreementPublicKey)
	copy(priv[:], r.Keys.AgreementPrivateKey)
	plain, ok := box.OpenAnonymous(nil, e.Ciphertext, &pub, &priv)
	if !ok || !utf8.Valid(plain) {
		return nil, errors.New("private text decryption failed")
	}
	return &pb.OpenTextResponse{Text: string(plain)}, nil
}
