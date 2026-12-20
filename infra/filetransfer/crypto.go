// Package filetransfer defines the on-wire encrypted file format shared by
// media, server-side producers and the client core. It does not access storage.
package filetransfer

import (
	"crypto/aes"
	"crypto/cipher"
	"crypto/rand"
	"encoding/base64"
	"encoding/binary"
	"errors"
	"os"
	"strings"
)

const PlainChunk = (192 << 10) - 16
const MaxSize = 100 << 20
const CipherChunk = PlainChunk + 16

func CipherSize(n int64) int64 { return n + 16*((n+PlainChunk-1)/PlainChunk) }

type Key struct{ Key, Prefix, Context []byte }

func NewKey() Key { b := make([]byte, 56); rand.Read(b); return Key{b[:32:32], b[32:40:40], b[40:]} }
func (k Key) Transform(size int64, index uint32, b []byte, decrypt bool) ([]byte, error) {
	n := min(int64(PlainChunk), size-int64(index)*PlainChunk)
	if len(k.Key) != 32 || len(k.Prefix) != 8 || len(k.Context) != 16 || size <= 0 || size > MaxSize || n <= 0 {
		return nil, errors.New("invalid media encryption parameters")
	}
	if decrypt {
		n += 16
	}
	if int64(len(b)) != n {
		return nil, errors.New("invalid media chunk length")
	}
	block, err := aes.NewCipher(k.Key)
	if err != nil {
		return nil, err
	}
	gcm, err := cipher.NewGCM(block)
	if err != nil {
		return nil, err
	}
	nonce := binary.BigEndian.AppendUint32(k.Prefix[:8:8], index)
	aad := append([]byte("airim-media-aesgcm-v1\x00"), k.Context...)
	aad = binary.BigEndian.AppendUint64(aad, uint64(size))
	aad = binary.BigEndian.AppendUint32(aad, index)
	if decrypt {
		return gcm.Open(nil, nonce, b, aad)
	}
	return gcm.Seal(nil, nonce, b, aad), nil
}

func Secret(name string) (string, error) {
	if f := os.Getenv(name + "_FILE"); f != "" {
		b, err := os.ReadFile(f)
		if err != nil {
			return "", err
		}
		return strings.TrimSpace(string(b)), nil
	}
	return os.Getenv(name), nil
}
func Envelope(name string) (cipher.AEAD, error) {
	s, err := Secret(name)
	if err != nil {
		return nil, err
	}
	raw, err := base64.StdEncoding.DecodeString(s)
	if err != nil || len(raw) != 32 {
		return nil, errors.New(name + " requires 32 base64-encoded bytes")
	}
	block, err := aes.NewCipher(raw)
	if err != nil {
		return nil, err
	}
	return cipher.NewGCMWithRandomNonce(block)
}
func Seal(a cipher.AEAD, id string, b []byte) string {
	return base64.RawStdEncoding.EncodeToString(a.Seal(nil, nil, b, []byte(id)))
}
func Open(a cipher.AEAD, id, value string) ([]byte, error) {
	b, err := base64.RawStdEncoding.DecodeString(value)
	if err != nil {
		return nil, err
	}
	return a.Open(nil, nil, b, []byte(id))
}
