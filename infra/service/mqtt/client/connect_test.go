package client

import (
	"testing"
	"time"

	jjs "github.com/nyan233/jjs-go"
)

// Fixed interoperability vector computed with Python's standard hmac/hashlib.
func TestConnectSignatureVector(t *testing.T) {
	got, err := SignConnect("d_00000000000000000000000000000000", "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8", "0123456789abcdef0123456789abcdef", "1700000000")
	if err != nil || got != "ef5a79b2de954ac2928022d765630eaaa67f169bb244fb172824f5a53b5fdc1b" {
		t.Fatalf("signature vector mismatch: %s, %v", got, err)
	}
}

func TestNewConnectPasswordUsesFreshNonce(t *testing.T) {
	now := time.Unix(1700000000, 0)
	a, err := NewConnectPassword("d_00000000000000000000000000000000", "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8", now)
	if err != nil {
		t.Fatal(err)
	}
	b, err := NewConnectPassword("d_00000000000000000000000000000000", "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8", now)
	if err != nil {
		t.Fatal(err)
	}
	var first, second ConnectCredentials
	if err = jjs.Unmarshal([]byte(a), &first); err != nil {
		t.Fatal(err)
	}
	if err = jjs.Unmarshal([]byte(b), &second); err != nil {
		t.Fatal(err)
	}
	if first.Nonce == second.Nonce || first.Timestamp != "1700000000" || second.Timestamp != first.Timestamp || first.Signature == second.Signature {
		t.Fatal("reconnect credentials were reused or timestamp was not canonical")
	}
}
