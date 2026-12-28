package media

import (
	"bytes"
	"image"
	"image/color"
	"image/jpeg"
	"testing"
)

func TestPreviewJPEGSize(t *testing.T) {
	for _, tc := range []struct{ w, h, wantW, wantH int }{
		{1080, 2400, 230, 512},
		{1200, 800, 512, 341},
		{513, 257, 512, 256},
		{512, 512, 512, 512},
		{120, 75, 120, 75},
		{1, 32768, 1, 512},
	} {
		src := image.NewGray(image.Rect(0, 0, tc.w, tc.h))
		got, err := jpeg.DecodeConfig(bytes.NewReader(previewJPEG(src)))
		if err != nil || got.Width != tc.wantW || got.Height != tc.wantH {
			t.Errorf("%dx%d: got %dx%d, want %dx%d (err %v)", tc.w, tc.h, got.Width, got.Height, tc.wantW, tc.wantH, err)
		}
	}
}

func TestPreviewJPEGFiltersFineLines(t *testing.T) {
	// Sampling every other pixel would turn these stripes solid black.
	src := image.NewGray(image.Rect(17, 7, 1041, 39))
	for i := 1; i < len(src.Pix); i += 2 {
		src.Pix[i] = 255
	}
	got, err := jpeg.Decode(bytes.NewReader(previewJPEG(src)))
	if err != nil {
		t.Fatal(err)
	}
	for x := 16; x < 496; x++ {
		y := color.GrayModel.Convert(got.At(x, 8)).(color.Gray).Y
		if y < 124 || y > 132 {
			t.Fatalf("stripe pair at x=%d became %d, want mid-gray", x, y)
		}
	}
}

func TestPreviewJPEGQuality(t *testing.T) {
	src := image.NewRGBA(image.Rect(0, 0, 32, 32))
	for y := range 32 {
		for x := range 32 {
			src.SetRGBA(x, y, color.RGBA{R: byte(x * 7), G: byte(y * 5), B: 30, A: 255})
		}
	}
	var want bytes.Buffer
	if err := jpeg.Encode(&want, src, &jpeg.Options{Quality: 90}); err != nil {
		t.Fatal(err)
	}
	if !bytes.Equal(previewJPEG(src), want.Bytes()) {
		t.Error("small image should be encoded unchanged at JPEG quality 90")
	}
}
