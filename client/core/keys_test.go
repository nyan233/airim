package core

import (
	"bytes"
	"crypto/ed25519"
	"crypto/sha256"
	"testing"

	"github.com/nyan233/airim/client/pb"
	keypb "github.com/nyan233/airim/service/key/client/pb"
	"google.golang.org/protobuf/proto"
)

func exchangeFixture(t *testing.T, userID int64, deviceID string) (*pb.DeviceKeys, *pb.VerifyBundleRequest) {
	t.Helper()
	keys, err := GenerateDeviceKeys()
	if err != nil {
		t.Fatal(err)
	}
	publish, err := BuildPublishRequest(&pb.BuildPublishRequest{
		Keys: keys, UserId: userID, DeviceId: deviceID, SessionToken: "test-session", ExpectedVersion: 2,
	})
	if err != nil {
		t.Fatal(err)
	}
	fingerprint := sha256.Sum256(publish.IdentityPublicKey)
	bundle := &keypb.Bundle{
		UserId: userID, DeviceId: deviceID, Version: 3, Fingerprint: fingerprint[:],
		IdentityPublicKey: publish.IdentityPublicKey, AgreementPublicKey: publish.AgreementPublicKey,
		Signature: publish.Signature,
	}
	return keys, &pb.VerifyBundleRequest{Bundle: bundle, UserId: userID, DeviceId: deviceID, PinnedFingerprint: fingerprint[:]}
}

func TestDeviceKeysExchange(t *testing.T) {
	aliceKeys, alice := exchangeFixture(t, 123, "alice-device")
	bobKeys, bob := exchangeFixture(t, 456, "bob-device")
	// Independently check the input the key server verifies when Alice publishes.
	proof := append([]byte("airim-device-bundle-v1\n123\nalice-device\n3\n"), alice.Bundle.AgreementPublicKey...)
	if !ed25519.Verify(alice.Bundle.IdentityPublicKey, proof, alice.Bundle.Signature) {
		t.Fatal("publish signature is incompatible with the key server")
	}

	aliceRequest := &pb.ExchangeRequest{Keys: aliceKeys, UserId: alice.UserId, DeviceId: alice.DeviceId, Peer: bob}
	bobRequest := &pb.ExchangeRequest{Keys: bobKeys, UserId: bob.UserId, DeviceId: bob.DeviceId, Peer: alice}
	aliceKey, err := Exchange(aliceRequest)
	if err != nil {
		t.Fatal(err)
	}
	bobKey, err := Exchange(bobRequest)
	if err != nil {
		t.Fatal(err)
	}
	if len(aliceKey.SessionKey) != 32 || !bytes.Equal(aliceKey.SessionKey, bobKey.SessionKey) {
		t.Fatal("exchange did not produce the same session key for both parties")
	}

	changedIdentity := proto.CloneOf(aliceRequest)
	changedIdentity.UserId++
	changedKey, err := Exchange(changedIdentity)
	if err != nil || bytes.Equal(changedKey.GetSessionKey(), aliceKey.GetSessionKey()) {
		t.Fatalf("exchange key did not bind local user ID (%v)", err)
	}
}

func TestVerifyBundleRejectsTampering(t *testing.T) {
	_, verify := exchangeFixture(t, 123, "alice-device")
	for name, corrupt := range map[string]func(*pb.VerifyBundleRequest){
		"peer mismatch": func(r *pb.VerifyBundleRequest) { r.DeviceId = "different-device" },
		"revoked":       func(r *pb.VerifyBundleRequest) { r.Bundle.Revoked = true },
		"version":       func(r *pb.VerifyBundleRequest) { r.Bundle.Version++ },
		"low order":     func(r *pb.VerifyBundleRequest) { r.Bundle.AgreementPublicKey = make([]byte, 32) },
		"identity pin":  func(r *pb.VerifyBundleRequest) { r.PinnedFingerprint = make([]byte, 32) },
	} {
		t.Run(name, func(t *testing.T) {
			input := proto.CloneOf(verify)
			corrupt(input)
			if err := VerifyBundle(input); err == nil {
				t.Fatal("accepted tampered key bundle")
			}
		})
	}
}
