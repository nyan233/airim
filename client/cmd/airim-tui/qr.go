package main

import (
	"bytes"
	"context"
	"errors"
	"image"
	"image/color"
	"image/draw"
	"image/png"
	"io"
	"os"

	"github.com/boombuler/barcode"
	"github.com/boombuler/barcode/qr"
	"github.com/makiuchi-d/gozxing"
	"github.com/makiuchi-d/gozxing/qrcode"
)

func (t *terminal) writeQR(ctx context.Context, path string, refresh bool) error {
	f, err := os.OpenFile(path, os.O_CREATE|os.O_EXCL|os.O_WRONLY, 0600)
	if err != nil {
		return err
	}
	data, err := t.runtime.ContactQR(ctx, refresh)
	if err == nil {
		err = encodeQR(f, data)
	}
	err = errors.Join(err, f.Close())
	if err != nil {
		os.Remove(path)
		return err
	}
	t.out("Contact QR saved.")
	return nil
}

func encodeQR(w io.Writer, data []byte) error {
	// Unicode selects one byte-mode segment. The string conversion preserves the PB bytes.
	code, err := qr.Encode(string(data), qr.M, qr.Unicode)
	if err != nil {
		return err
	}
	size := code.Bounds().Dx() * 8
	scaled, err := barcode.Scale(code, size, size)
	if err != nil {
		return err
	}
	img := image.NewGray(image.Rect(0, 0, size+64, size+64))
	draw.Draw(img, img.Bounds(), image.NewUniform(color.White), image.Point{}, draw.Src)
	draw.Draw(img, scaled.Bounds().Add(image.Pt(32, 32)), scaled, image.Point{}, draw.Src)
	return png.Encode(w, img)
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
	cfg, err := png.DecodeConfig(bytes.NewReader(data))
	if err != nil || cfg.Width > 4096 || cfg.Height > 4096 {
		return nil, errors.New("expected a PNG up to 4096 × 4096")
	}
	img, err := png.Decode(bytes.NewReader(data))
	if err != nil {
		return nil, err
	}
	bitmap, err := gozxing.NewBinaryBitmapFromImage(img)
	if err != nil {
		return nil, err
	}
	res, err := qrcode.NewQRCodeReader().DecodeWithoutHints(bitmap)
	if err != nil {
		return nil, err
	}
	segments, _ := res.GetResultMetadata()[gozxing.ResultMetadataType_BYTE_SEGMENTS].([][]byte)
	if len(segments) != 1 {
		return nil, errors.New("expected a binary contact QR")
	}
	return segments[0], nil
}
