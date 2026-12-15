package main

import (
	"context"
	"errors"
	"io"
	"os"

	"github.com/nyan233/airim/client/internal/contactqr"
)

func (t *terminal) writeQR(ctx context.Context, path string, refresh bool) error {
	f, err := os.OpenFile(path, os.O_CREATE|os.O_EXCL|os.O_WRONLY, 0600)
	if err != nil {
		return err
	}
	data, err := t.runtime.ContactQR(ctx, refresh)
	if err == nil {
		err = contactqr.Encode(f, data)
	}
	err = errors.Join(err, f.Close())
	if err != nil {
		os.Remove(path)
		return err
	}
	t.out("Contact QR saved.")
	return nil
}

func readQR(path string) ([]byte, error) {
	f, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer f.Close()
	data, err := io.ReadAll(io.LimitReader(f, 8<<20+1))
	if err != nil || len(data) > 8<<20 {
		return nil, errors.New("invalid or oversized PNG")
	}
	return contactqr.Decode(data)
}
