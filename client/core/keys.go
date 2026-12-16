package core

import (
	"bytes"
	"context"
	"crypto/ecdh"
	"crypto/ed25519"
	"crypto/hkdf"
	"crypto/rand"
	"crypto/sha256"
	"encoding/binary"
	"errors"
	"fmt"
	"math"
	"strings"

	"github.com/nyan233/airim/client/pb"
	keypb "github.com/nyan233/airim/service/key/client/pb"
	"google.golang.org/protobuf/proto"
)

// GenerateDeviceKeys creates a local Ed25519 identity and X25519 agreement pair.
func GenerateDeviceKeys() (*pb.DeviceKeys, error) {
	_, identity, err := ed25519.GenerateKey(rand.Reader)
	if err != nil {
		return nil, err
	}
	agreement, err := ecdh.X25519().GenerateKey(rand.Reader)
	if err != nil {
		return nil, err
	}
	return &pb.DeviceKeys{IdentitySeed: identity.Seed(), AgreementPrivateKey: agreement.Bytes()}, nil
}

// BuildPublishRequest signs the public keys for the server's next bundle version.
func BuildPublishRequest(req *pb.BuildPublishRequest) (*keypb.PublishRequest, error) {
	if !validDevice(req.GetUserId(), req.GetDeviceId()) || req.GetExpectedVersion() < 0 ||
		req.GetExpectedVersion() == math.MaxInt64 || req.GetSessionToken() == "" {
		return nil, errors.New("publishing requires a user, device, session and valid expected version")
	}
	seed := req.GetKeys().GetIdentitySeed()
	if len(seed) != ed25519.SeedSize {
		return nil, errors.New("invalid Ed25519 identity seed")
	}
	identity := ed25519.NewKeyFromSeed(seed)
	agreement, err := ecdh.X25519().NewPrivateKey(req.GetKeys().GetAgreementPrivateKey())
	if err != nil {
		return nil, err
	}
	publicKey := agreement.PublicKey().Bytes()
	proof := bundleProof(req.GetUserId(), req.GetDeviceId(), req.GetExpectedVersion()+1, publicKey)
	return &keypb.PublishRequest{
		SessionToken:       req.GetSessionToken(),
		ExpectedVersion:    req.GetExpectedVersion(),
		IdentityPublicKey:  identity.Public().(ed25519.PublicKey),
		AgreementPublicKey: publicKey,
		Signature:          ed25519.Sign(identity, proof),
	}, nil
}

func validDevice(userID int64, deviceID string) bool {
	return userID > 0 && deviceID != "" && !strings.ContainsAny(deviceID, "\r\n")
}

func bundleProof(userID int64, deviceID string, version int64, agreementPublicKey []byte) []byte {
	return append(fmt.Appendf(nil, "airim-device-bundle-v1\n%d\n%s\n%d\n", userID, deviceID, version), agreementPublicKey...)
}

// VerifyBundle checks the expected peer, identity fingerprint and bundle signature.
func VerifyBundle(req *pb.VerifyBundleRequest) error {
	_, err := verifiedAgreement(req)
	return err
}

func verifiedAgreement(req *pb.VerifyBundleRequest) (*ecdh.PublicKey, error) {
	bundle := req.GetBundle()
	if !validDevice(req.GetUserId(), req.GetDeviceId()) || bundle.GetUserId() != req.GetUserId() ||
		bundle.GetDeviceId() != req.GetDeviceId() || bundle.GetVersion() <= 0 || bundle.GetRevoked() {
		return nil, errors.New("bundle does not identify the expected active device")
	}
	identity := ed25519.PublicKey(bundle.GetIdentityPublicKey())
	if len(identity) != ed25519.PublicKeySize {
		return nil, errors.New("invalid Ed25519 identity public key")
	}
	fingerprint := sha256.Sum256(identity)
	if !bytes.Equal(fingerprint[:], bundle.GetFingerprint()) {
		return nil, errors.New("invalid bundle identity fingerprint")
	}
	if pin := req.GetPinnedFingerprint(); len(pin) != 0 && !bytes.Equal(pin, fingerprint[:]) {
		return nil, errors.New("bundle identity differs from the pinned fingerprint")
	}
	public, err := ecdh.X25519().NewPublicKey(bundle.GetAgreementPublicKey())
	if err != nil {
		return nil, err
	}
	// A fixed validation probe rejects low-order public keys, as the server does.
	probe, _ := ecdh.X25519().NewPrivateKey(make([]byte, 32))
	if _, err := probe.ECDH(public); err != nil {
		return nil, err
	}
	proof := bundleProof(bundle.GetUserId(), bundle.GetDeviceId(), bundle.GetVersion(), public.Bytes())
	if !ed25519.Verify(identity, proof, bundle.GetSignature()) {
		return nil, errors.New("invalid device bundle signature")
	}
	return public, nil
}

// Exchange derives a 32-byte device-pair key using X25519 and HKDF-SHA256.
// The same identities and agreement public keys produce the same key. Callers
// must manage cipher nonces and rotate keys as needed for the message protocol.
func Exchange(req *pb.ExchangeRequest) (*pb.ExchangeResponse, error) {
	public, err := verifiedAgreement(req.GetPeer())
	if err != nil {
		return nil, err
	}
	seed := req.GetKeys().GetIdentitySeed()
	if !validDevice(req.GetUserId(), req.GetDeviceId()) || len(seed) != ed25519.SeedSize {
		return nil, errors.New("exchange requires a local user, device and Ed25519 identity seed")
	}
	private, err := ecdh.X25519().NewPrivateKey(req.GetKeys().GetAgreementPrivateKey())
	if err != nil {
		return nil, err
	}
	secret, err := private.ECDH(public)
	if err != nil {
		return nil, err
	}
	identity := ed25519.NewKeyFromSeed(seed).Public().(ed25519.PublicKey)
	peer := req.GetPeer().GetBundle()
	localParty := exchangeParty(req.GetUserId(), req.GetDeviceId(), identity, private.PublicKey().Bytes())
	peerParty := exchangeParty(peer.GetUserId(), peer.GetDeviceId(), peer.GetIdentityPublicKey(), public.Bytes())
	if bytes.Equal(localParty, peerParty) {
		return nil, errors.New("exchange requires two distinct devices")
	}
	if bytes.Compare(localParty, peerParty) > 0 {
		localParty, peerParty = peerParty, localParty
	}
	info := append([]byte("airim-device-exchange-v1\x00"), localParty...)
	info = append(info, peerParty...)
	key, err := hkdf.Key(sha256.New, secret, nil, string(info), 32)
	if err != nil {
		return nil, err
	}
	return &pb.ExchangeResponse{SessionKey: key}, nil
}

func exchangeParty(userID int64, deviceID string, identity, agreement []byte) []byte {
	party := binary.BigEndian.AppendUint64(nil, uint64(userID))
	party = binary.BigEndian.AppendUint64(party, uint64(len(deviceID)))
	party = append(party, deviceID...)
	party = append(party, identity...)
	return append(party, agreement...)
}

func (g *Gateway) invokeLocal(ctx context.Context, req proto.Message, route string) (proto.Message, error) {
	switch input := req.(type) {
	case *pb.GenerateMediaKeyRequest:
		if route == "local/GenerateMediaKey" {
			return GenerateMediaKey()
		}
	case *pb.MediaChunkRequest:
		if route == "local/TransformMediaChunk" {
			return TransformMediaChunk(input)
		}
	case *pb.LinkPreviewRequest:
		if route == "local/PreviewLink" {
			return previewLink(ctx, input, g.previewDialer())
		}
	case *pb.SealTextRequest:
		if route == "local/SealText" {
			return SealText(input)
		}
	case *pb.OpenTextRequest:
		if route == "local/OpenText" {
			return OpenText(input)
		}

	case *pb.GenerateDeviceKeysRequest:
		if route == "local/GenerateDeviceKeys" {
			return GenerateDeviceKeys()
		}
	case *pb.BuildPublishRequest:
		if route == "local/BuildPublishRequest" {
			return BuildPublishRequest(input)
		}
	case *pb.VerifyBundleRequest:
		if route == "local/VerifyBundle" {
			return &pb.VerifyBundleResponse{}, VerifyBundle(input)
		}
	case *pb.ExchangeRequest:
		if route == "local/Exchange" {
			return Exchange(input)
		}
	}
	return nil, fmt.Errorf("invalid local route or request type: %s (%T)", route, req)
}
