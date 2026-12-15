package main

import (
	"bytes"
	"os"
	"path/filepath"
	"testing"

	"github.com/nyan233/airim/client/internal/contactqr"
)

func TestBinaryQR(t *testing.T) {
	data := []byte("\x08\x01airim.contact\x00\xff\x80\x00\x0312345678901234567890")
	var img bytes.Buffer
	if err := contactqr.Encode(&img, data); err != nil {
		t.Fatal(err)
	}
	path := filepath.Join(t.TempDir(), "contact.png")
	if err := os.WriteFile(path, img.Bytes(), 0600); err != nil {
		t.Fatal(err)
	}
	got, err := readQR(path)
	if err != nil || !bytes.Equal(got, data) {
		t.Fatalf("binary QR got %x: %v", got, err)
	}
}
