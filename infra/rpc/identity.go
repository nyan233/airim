package rpc

import (
	"context"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"os"
	"strconv"
	"time"

	jsoncodec "github.com/nyan233/jjs-go"
	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
)

// Identity is the authenticated end user, distinct from the immediate RPC
// caller. Role is a login-time hint. Resource grants still require live checks.
// SessionHash is scoped to the issuer for credential lifecycle operations.
type Identity struct {
	Type           string `json:"type"`
	Key            string `json:"key"`
	RBACKey        string `json:"rbac_key"`
	Role           string `json:"role,omitempty"`
	DeviceID       string `json:"device_id,omitempty"`
	AccountVersion int64  `json:"account_version,omitempty"`
	SessionHash    string `json:"session_hash,omitempty"`
}

type identityKey struct{}

// WithIdentity is used by the gateway after resolving the route's credential.
// A local context value alone never authenticates a wire request.
func WithIdentity(ctx context.Context, id Identity) context.Context {
	return context.WithValue(ctx, identityKey{}, id)
}

func IdentityFromContext(ctx context.Context) (Identity, bool) {
	id, ok := ctx.Value(identityKey{}).(Identity)
	return id, ok
}

const (
	identityHeader   = "airim-identity"
	signatureHeader  = "airim-identity-mac"
	maxIdentityBytes = 4096
)

func identityHeaderKey(k string) bool { return k == identityHeader || k == signatureHeader }

// Provision this key only to the gateway and trusted business services.
func CheckIdentityKey() error {
	if len(os.Getenv("AIRIM_RPC_IDENTITY_KEY")) < 32 {
		return errors.New("AIRIM_RPC_IDENTITY_KEY must contain at least 32 bytes")
	}
	return nil
}

// Bind the assertion to this hop, including the destination method and the
// original call deadline. Neither trace headers nor from_service prove identity.
func identityMAC(wire *lrpcctx.Context, method string) ([]byte, error) {
	if err := CheckIdentityKey(); err != nil {
		return nil, err
	}
	h := hmac.New(sha256.New, []byte(os.Getenv("AIRIM_RPC_IDENTITY_KEY")))
	for _, v := range []string{"airim-identity-v1", method, wire.Header.Load(HeaderFromService), wire.Header.Load(HeaderCallID), wire.Header.Load(HeaderReqID), wire.Header.Load(deadlineHeader), wire.Header.Load(identityHeader)} {
		h.Write([]byte(strconv.Itoa(len(v))))
		h.Write([]byte(":"))
		h.Write([]byte(v))
	}
	return h.Sum(nil), nil
}

func writeIdentity(ctx context.Context, wire *lrpcctx.Context, method string, req any) error {
	id, ok := IdentityFromContext(ctx)
	if !ok {
		return nil
	}
	// Only forward to the gateway's target or an RPC explicitly acting on
	// a user's behalf. Database, logging, MQ and other infra calls get no claims.
	if wire.Header.Load(HeaderFromService) != "gateway" {
		if _, ok := req.(interface{ GetSessionToken() string }); !ok {
			return nil
		}
		id.SessionHash = ""
	}
	raw, err := jsoncodec.Marshal(id)
	if err != nil || len(raw) > maxIdentityBytes || id.Type == "" || id.Key == "" || id.RBACKey == "" {
		return errors.New("invalid RPC identity")
	}
	wire.Header.Store(identityHeader, string(raw))
	mac, err := identityMAC(wire, method)
	if err != nil {
		return err
	}
	wire.Header.Store(signatureHeader, hex.EncodeToString(mac))
	return nil
}

func readIdentity(wire *lrpcctx.Context, method string) error {
	raw, sig := wire.Header.Load(identityHeader), wire.Header.Load(signatureHeader)
	if raw == "" && sig == "" {
		return nil
	}
	invalid := errors.New("invalid RPC identity assertion")
	if raw == "" || len(raw) > maxIdentityBytes || len(sig) != sha256.Size*2 {
		return invalid
	}
	until, err := strconv.ParseInt(wire.Header.Load(deadlineHeader), 10, 64)
	if err != nil || until <= time.Now().UnixNano() {
		return invalid
	}
	want, err := identityMAC(wire, method)
	if err != nil {
		return err
	}
	got, err := hex.DecodeString(sig)
	if err != nil || !hmac.Equal(got, want) {
		return invalid
	}
	var id Identity
	if jsoncodec.Unmarshal([]byte(raw), &id) != nil || id.Type == "" || id.Key == "" || id.RBACKey == "" {
		return invalid
	}
	wire.SetValue(identityKey{}, id)
	return nil
}
