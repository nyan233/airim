// Package filetransfer defines the on-wire encrypted file format shared by
// media, server-side producers and the client core. It does not access storage.
package filetransfer

import (
	"crypto/aes"
	"crypto/cipher"
	"crypto/rand"
	"encoding/binary"
	"errors"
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
