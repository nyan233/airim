package session

import (
	"context"
	"crypto/sha256"
	"errors"
	"fmt"
	"os"
	"sync"
	"testing"
	"time"

	"google.golang.org/protobuf/proto"
)

func TestValidation(t *testing.T) {
	ctx := t.Context()
	v := &Session{Type: "user", Key: "42", RbacKey: "im:42"}
	for _, tt := range []struct {
		value *Session
		ttl   time.Duration
	}{
		{nil, time.Minute}, {&Session{Type: "user", Key: "42"}, time.Minute},
		{v, 0}, {v, -time.Second}, {v, time.Microsecond},
		{v, NoExpiry},
		{&Session{Type: "admin", Key: "1", RbacKey: "admin:1"}, NoExpiry},
		{&Session{Type: "merchant", Key: "1", RbacKey: "merchant:1"}, NoExpiry},
		{&Session{Type: "user", Key: "42\x00", RbacKey: "im:42"}, time.Minute},
		{&Session{Type: "user", Key: "42", RbacKey: "im:42\n"}, time.Minute},
	} {
		if id, err := Set(ctx, nil, tt.value, tt.ttl); id != "" || !errors.Is(err, ErrInvalid) {
			t.Fatal("invalid input reached storage")
		}
	}
	for _, id := range []string{"", "user:42", "00000000-0000-0000-0000-000000000000", "00000000-0000-4000-8000-00000000000g"} {
		if _, err := Get(ctx, nil, id); !errors.Is(err, ErrInvalid) {
			t.Fatal("invalid ID reached storage")
		}
	}
	if id := newID(); !ValidID(id) || id == newID() {
		t.Fatal("invalid ID generator")
	}
}

func TestValkeySessions(t *testing.T) {
	addr := os.Getenv("AIRIM_SESSION_TEST_VALKEY_ADDR")
	if addr == "" {
		t.Skip("set AIRIM_SESSION_TEST_VALKEY_ADDR to an isolated test store")
	}
	t.Setenv("AIRIM_SESSION_VALKEY_ADDR", addr)
	t.Setenv("AIRIM_SESSION_VALKEY_PASSWORD", os.Getenv("AIRIM_SESSION_TEST_VALKEY_PASSWORD"))
	a, err := Open()
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(a.Close)
	b, err := Open()
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(b.Close)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()
	v := &Session{Type: "user", Key: "42", RbacKey: "im:42", Data: []byte{0, 255, 1}}
	put := func(ttl time.Duration) string {
		id, err := Set(ctx, a, v, ttl)
		if err != nil || !ValidID(id) {
			t.Fatalf("Set: %v", err)
		}
		return id
	}
	read := func(id string) {
		t.Helper()
		record, err := Get(ctx, b, id)
		if err != nil || !proto.Equal(v, record) {
			t.Fatalf("Get mismatch: %v", err)
		}
	}

	// v1 could outlive logout. Do not upgrade it to an authenticated session.
	legacy := newID()
	key := fmt.Sprintf("airim:session:v1:%x", sha256.Sum256([]byte(legacy)))
	const wire = "\x0a\x04user\x12\x0242\x1a\x05im:42\x22\x03\x00\xff\x01"
	if err := a.Do(ctx, a.B().Set().Key(key).Value(wire).ExSeconds(30).Build()).Error(); err != nil {
		t.Fatal(err)
	}
	if _, err := Get(ctx, b, legacy); !errors.Is(err, ErrNotFound) {
		t.Fatal("pre-migration session accepted")
	}
	key = storageKey(legacy)
	if err := a.Do(ctx, a.B().Set().Key(key).Value(wire).ExSeconds(30).Build()).Error(); err != nil {
		t.Fatal(err)
	}
	read(legacy)
	for range 2 {
		if err := RevokeHash(ctx, a, fmt.Sprintf("%x", sha256.Sum256([]byte(legacy)))); err != nil {
			t.Fatal(err)
		}
	}
	if _, err := Get(ctx, b, legacy); !errors.Is(err, ErrNotFound) {
		t.Fatal("revoked session accepted")
	}

	first, second := put(time.Second), put(30*time.Second)
	if first == second {
		t.Fatal("same subject reused its previous ID")
	}
	read(first)
	read(second)
	time.Sleep(1100 * time.Millisecond)
	if _, err := Get(ctx, b, first); !errors.Is(err, ErrNotFound) {
		t.Fatalf("expired session: %v", err)
	}
	read(second)

	// Concurrent writers for one subject must not overwrite each other's data.
	const n = 64
	var ids [n]string
	var wg sync.WaitGroup
	for i := range n {
		wg.Add(1)
		go func() {
			defer wg.Done()
			record := &Session{Type: v.Type, Key: v.Key, RbacKey: v.RbacKey, Data: []byte{byte(i)}}
			id, err := Set(ctx, a, record, 30*time.Second)
			if err != nil {
				t.Errorf("concurrent Set: %v", err)
			}
			ids[i] = id
		}()
	}
	wg.Wait()
	for i, id := range ids {
		record, err := Get(ctx, b, id)
		if err != nil || string(record.GetData()) != string([]byte{byte(i)}) {
			t.Fatalf("lost independent session %d: %v", i, err)
		}
	}
	read(second)

	program := &Session{Type: "bot", Key: "test-program", RbacKey: "bot:42"}
	longLived, err := Set(ctx, a, program, NoExpiry)
	if err != nil {
		t.Fatal(err)
	}
	longKey := storageKey(longLived)
	defer b.Do(context.Background(), b.B().Del().Key(longKey).Build())
	if ttl, err := b.Do(ctx, b.B().Ttl().Key(longKey).Build()).AsInt64(); err != nil || ttl != -1 {
		t.Fatalf("program credential TTL: %d (%v)", ttl, err)
	}
	if err := a.Do(ctx, a.B().Set().Key(key).Value("invalid").ExSeconds(30).Build()).Error(); err != nil {
		t.Fatal(err)
	}
	if _, err := Get(ctx, b, legacy); err == nil || errors.Is(err, ErrNotFound) {
		t.Fatal("corrupt record treated as a miss")
	}
	a.Close()
	if _, err := Get(ctx, a, second); err == nil || errors.Is(err, ErrNotFound) {
		t.Fatal("unavailable store treated as a miss")
	}
	if id, err := Set(ctx, a, v, time.Second); err == nil || id != "" {
		t.Fatal("unavailable store returned an ID")
	}
}
