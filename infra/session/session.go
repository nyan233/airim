// Package session stores independent, opaque sessions in Valkey.
package session

import (
	"context"
	"crypto/rand"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"net"
	"os"
	"strings"
	"time"

	"github.com/valkey-io/valkey-go"
	"google.golang.org/protobuf/proto"
)

var (
	ErrInvalid  = errors.New("session: invalid record, lifetime or ID")
	ErrNotFound = errors.New("session: unknown or expired ID")
)

// NoExpiry is reserved for long-lived program credentials.
const NoExpiry time.Duration = -1

// Open connects to the shared session store. The caller owns the client and
// should reuse it until shutdown. Get and Set also accept an existing client.
func Open() (valkey.Client, error) {
	addr := os.Getenv("AIRIM_SESSION_VALKEY_ADDR")
	if addr == "" {
		addr = "valkey:6379"
	}
	return valkey.NewClient(valkey.ClientOption{
		InitAddress: []string{addr}, Password: os.Getenv("AIRIM_SESSION_VALKEY_PASSWORD"),
		ForceSingleClient: true, DisableCache: true, DisableRetry: true,
		Dialer: net.Dialer{Timeout: 2 * time.Second}, ConnWriteTimeout: 2 * time.Second,
	})
}

func valid(v *Session) bool {
	for _, field := range []string{v.GetType(), v.GetKey(), v.GetRbacKey()} {
		if len(field) > 512 || strings.TrimSpace(field) == "" || strings.ContainsAny(field, "\x00\r\n") {
			return false
		}
	}
	return true
}

// Set always issues a fresh UUIDv4. Only bot program credentials can opt
// out of expiration. Every login needs a TTL of at least one millisecond.
func Set(ctx context.Context, c valkey.Client, v *Session, ttl time.Duration) (string, error) {
	return storeSession(ctx, c, v, ttl, 0)
}

// SetUntil shares an absolute Unix deadline with a durable session record.
func SetUntil(ctx context.Context, c valkey.Client, v *Session, expiresAt int64) (string, error) {
	if expiresAt <= time.Now().Unix() {
		return "", ErrInvalid
	}
	return storeSession(ctx, c, v, 0, expiresAt)
}

func storeSession(ctx context.Context, c valkey.Client, v *Session, ttl time.Duration, expiresAt int64) (string, error) {
	permanent := ttl == NoExpiry && v.GetType() == "bot"
	if !valid(v) || (expiresAt == 0 && !permanent && ttl < time.Millisecond) {
		return "", ErrInvalid
	}
	encoded, err := proto.Marshal(v)
	if err != nil {
		return "", fmt.Errorf("%w: %w", ErrInvalid, err)
	}
	for range 3 {
		id := newID()
		cmd := c.B().Set().Key(storageKey(id)).Value(string(encoded)).Nx()
		var op valkey.Completed
		if expiresAt > 0 {
			op = cmd.ExatTimestamp(expiresAt).Build()
		} else if ttl == NoExpiry {
			op = cmd.Build()
		} else {
			op = cmd.PxMilliseconds(ttl.Milliseconds()).Build()
		}
		err = c.Do(ctx, op).Error()
		if valkey.IsValkeyNil(err) {
			continue
		}
		if err != nil {
			return "", err
		}
		return id, nil
	}
	return "", errors.New("session: unable to reserve unique ID")
}

// Get looks up an ID without extending its lifetime. A session identifies a
// subject. Business services remain responsible for authorization and revocation.
func Get(ctx context.Context, c valkey.Client, id string) (*Session, error) {
	if !ValidID(id) {
		return nil, ErrInvalid
	}
	encoded, err := c.Do(ctx, c.B().Get().Key(storageKey(id)).Build()).AsBytes()
	if valkey.IsValkeyNil(err) {
		return nil, ErrNotFound
	}
	if err != nil {
		return nil, err
	}
	record := new(Session)
	if err := proto.Unmarshal(encoded, record); err != nil || !valid(record) {
		return nil, errors.New("session: invalid stored record")
	}
	return record, nil
}

// v1 was used only for rate limiting and may contain revoked sessions.
const storagePrefix = "airim:session:v2:"

func storageKey(id string) string {
	return fmt.Sprintf("%s%x", storagePrefix, sha256.Sum256([]byte(id)))
}

// ValidHash checks the canonical lowercase digest of an unprefixed session ID.
func ValidHash(digest string) bool {
	if len(digest) != sha256.Size*2 || strings.ToLower(digest) != digest {
		return false
	}
	_, err := hex.DecodeString(digest)
	return err == nil
}

// RevokeHash accepts the lowercase SHA-256 digest of an unprefixed session ID.
// Owners can invalidate all devices from their DB rows without storing tokens.
// Repeating DEL on a transaction retry or an expired key is safe.
func RevokeHash(ctx context.Context, c valkey.Client, digest string) error {
	if !ValidHash(digest) {
		return ErrInvalid
	}
	return c.Do(ctx, c.B().Del().Key(storagePrefix+digest).Build()).Error()
}

func newID() string {
	var id [16]byte
	rand.Read(id[:])
	id[6] = id[6]&0x0f | 0x40
	id[8] = id[8]&0x3f | 0x80
	return fmt.Sprintf("%x-%x-%x-%x-%x", id[:4], id[4:6], id[6:8], id[8:10], id[10:])
}

// ValidID accepts the canonical, lowercase UUIDv4 spelling emitted by Set.
// Checking the spelling is not a substitute for Get.
func ValidID(id string) bool {
	if len(id) != 36 || id[14] != '4' {
		return false
	}
	switch id[19] {
	case '8', '9', 'a', 'b':
	default:
		return false
	}
	for i := range len(id) {
		switch i {
		case 8, 13, 18, 23:
			if id[i] != '-' {
				return false
			}
		default:
			c := id[i]
			if !(c >= '0' && c <= '9' || c >= 'a' && c <= 'f') {
				return false
			}
		}
	}
	return true
}
