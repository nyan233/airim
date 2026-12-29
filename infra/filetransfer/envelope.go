package filetransfer

import (
	"crypto/aes"
	"crypto/cipher"
	"encoding/base64"
	"errors"
	"os"
	"strings"
)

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
