package media

import (
	"bytes"
	"image"
	"image/color"
	"image/jpeg"
	"math/rand/v2"
	"testing"
)

func TestProfileBackgroundRendition(t *testing.T) {
	spec := previewFor("profile_background")
	if spec.prefix == previewFor("avatar").prefix || spec.prefix == previewFor("file").prefix {
		t.Fatal("profile backgrounds require independent thumbnail reservations")
	}
	data := spec.jpeg(image.NewRGBA(image.Rect(0, 0, 1500, 600)))
	got, err := jpeg.DecodeConfig(bytes.NewReader(data))
	if err != nil || got.Width != 1500 || got.Height != 600 || len(data) > 1<<20 {
		t.Fatalf("background preview: %dx%d, %d bytes, %v", got.Width, got.Height, len(data), err)
	}
}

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
		got, err := jpeg.DecodeConfig(bytes.NewReader(previewFor("file").jpeg(src)))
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
	got, err := jpeg.Decode(bytes.NewReader(previewFor("file").jpeg(src)))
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
	for purpose, quality := range map[string]int{"file": 90, "cover": 90, "avatar": 94} {
		var want bytes.Buffer
		if err := jpeg.Encode(&want, src, &jpeg.Options{Quality: quality}); err != nil {
			t.Fatal(err)
		}
		if !bytes.Equal(previewFor(purpose).jpeg(src), want.Bytes()) {
			t.Errorf("small %s should be encoded unchanged at JPEG quality %d", purpose, quality)
		}
	}
}

func TestAvatarPreview(t *testing.T) {
	spec := previewFor("avatar")
	if spec.prefix == previewFor("file").prefix {
		t.Fatal("avatar retries may reuse an old thumbnail grant")
	}
	src := image.NewRGBA(image.Rect(0, 0, 1024, 1024))
	rng := rand.New(rand.NewPCG(1, 2))
	for i := 0; i < len(src.Pix); i += 4 {
		n := rng.Uint32()
		src.Pix[i], src.Pix[i+1], src.Pix[i+2], src.Pix[i+3] = byte(n), byte(n>>8), byte(n>>16), 255
	}
	var full bytes.Buffer
	if err := jpeg.Encode(&full, src, &jpeg.Options{Quality: 94}); err != nil || full.Len() <= 1<<20 {
		t.Fatal("fixture must exercise the thumbnail size limit", err)
	}
	data := spec.jpeg(src)
	got, err := jpeg.DecodeConfig(bytes.NewReader(data))
	if err != nil || got.Width != 1024 || got.Height != 1024 || len(data) > 1<<20 {
		t.Fatalf("avatar preview: %dx%d, %d bytes, %v", got.Width, got.Height, len(data), err)
	}
	if !bytes.Equal(data, spec.jpeg(src)) {
		t.Fatal("avatar retry produced a different preview")
	}
}
