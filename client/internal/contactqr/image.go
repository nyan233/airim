// Package contactqr preserves AirIM's protobuf QR bytes across client hosts.
package contactqr

import (
	"bytes"
	"errors"
	"image"
	"image/color"
	"image/draw"
	_ "image/jpeg"
	"image/png"
	"io"

	"github.com/boombuler/barcode"
	"github.com/boombuler/barcode/qr"
	"github.com/makiuchi-d/gozxing"
	"github.com/makiuchi-d/gozxing/qrcode"
)

func Encode(w io.Writer, data []byte) error {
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

// Decode reads the original byte segment without guessing a text encoding.
func Decode(data []byte) ([]byte, error) {
	if len(data) == 0 || len(data) > 8<<20 {
		return nil, errors.New("expected a QR image up to 8 MiB")
	}
	cfg, _, err := image.DecodeConfig(bytes.NewReader(data))
	if err != nil || cfg.Width > 4096 || cfg.Height > 4096 || cfg.Width <= 0 || cfg.Height <= 0 {
		return nil, errors.New("expected a QR image up to 4096 × 4096")
	}
	img, _, err := image.Decode(bytes.NewReader(data))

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
