package core

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"image"
	"image/color"
	"image/gif"
	"image/png"
	"io"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"strings"
	"testing"
	"time"

	clientpb "github.com/nyan233/airim/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

func avatarPNG(t *testing.T, width, height int) []byte {
	t.Helper()
	picture := image.NewNRGBA(image.Rect(0, 0, width, height))
	picture.Set(0, 0, color.NRGBA{R: 20, G: 130, B: 90, A: 255})
	var b bytes.Buffer
	if err := png.Encode(&b, picture); err != nil {
		t.Fatal(err)
	}
	return b.Bytes()
}

func avatarGIF(t testing.TB, width, height, count int) []byte {
	t.Helper()
	colors := color.Palette{color.Transparent, color.RGBA{R: 255, A: 255}, color.RGBA{G: 255, A: 255}}
	animation := &gif.GIF{Config: image.Config{ColorModel: colors, Width: width, Height: height}, LoopCount: 2}
	for i := range count {
		palette := colors
		if i%2 == 1 {
			palette = color.Palette{colors[0], colors[2], colors[1]} // Local color table.
		}
		frame := image.NewPaletted(image.Rect(0, 0, 1, 1), palette)
		frame.SetColorIndex(0, 0, 1)
		animation.Image = append(animation.Image, frame)
		animation.Delay = append(animation.Delay, 5+i%3)
		animation.Disposal = append(animation.Disposal, gif.DisposalBackground)
	}
	var b bytes.Buffer
	if err := gif.EncodeAll(&b, animation); err != nil {
		t.Fatal(err)
	}
	return b.Bytes()
}

func avatarRuntime(t *testing.T, store Store, invoke testInvoker) *Runtime {
	t.Helper()
	r := testRuntime(t, store, invoke)
	state := r.Snapshot()
	state.Session, state.OwnerId = testSession(), 100
	state.Session.Profile.Name = "unchanged name"
	state.Session.Profile.AvatarUrl = "https://example.invalid/objects/old"
	if err := r.commit(state); err != nil {
		t.Fatal(err)
	}
	return r
}

func TestUploadAvatarPersistsProfileWithoutChangingCredentials(t *testing.T) {
	t.Run("PNG", func(t *testing.T) {
		testUploadAvatar(t, avatarPNG(t, 512, 512), "image/png")
	})
	t.Run("animated GIF with timing looping transparency and local palette", func(t *testing.T) {
		testUploadAvatar(t, avatarGIF(t, 2, 2, 2), "image/gif")
	})
}

func testUploadAvatar(t *testing.T, data []byte, mediaType string) {
	t.Helper()
	var storageURL string
	storage := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, req *http.Request) {
		if req.Method != "POST" || req.URL.Path != "/base/uploads/credential" || req.Header.Get("Content-Type") != mediaType {
			t.Errorf("unexpected upload request: %s %s", req.Method, req.URL.Path)
		}
		if req.Header.Get("Authorization") != "" || req.Header.Get("Cookie") != "" {
			t.Error("credentials leaked to storage")
		}
		body, err := io.ReadAll(req.Body)
		if err != nil || !bytes.Equal(body, data) || req.ContentLength != int64(len(data)) {
			t.Error("uploaded bytes differ from selected avatar")
		}
		body, _ = json.Marshal(map[string]string{"url": storageURL + "/base/objects/avatar"})
		w.WriteHeader(http.StatusCreated)
		_, _ = w.Write(body)
	}))
	defer storage.Close()
	storageURL = storage.URL
	store := NewFileStore(filepath.Join(t.TempDir(), "state.pb"))
	var routes []string
	r := avatarRuntime(t, store, func(_ context.Context, req proto.Message, route string) (proto.Message, error) {
		routes = append(routes, route)
		switch route {
		case "user/ApplyAvatarUpload":
			apply := req.(*userpb.ApplyAvatarUploadRequest)
			if apply.SessionToken != "session" || apply.MediaType != mediaType || apply.Size != int64(len(data)) {
				t.Fatalf("invalid upload authorization: %v", apply)
			}
			return &userpb.ApplyAvatarUploadResponse{UploadUrl: storage.URL + "/base/uploads/credential", ExpiresAt: time.Now().Add(time.Minute).Unix()}, nil
		case "user/SetAvatar":
			set := req.(*userpb.SetAvatarRequest)
			if set.SessionToken != "session" || set.AvatarUrl != storage.URL+"/base/objects/avatar" {
				t.Fatal("avatar update used the wrong identity or URL")
			}
			return &userpb.ProfileResponse{Profile: &userpb.Profile{Id: 100, Name: "unchanged name", AvatarUrl: set.AvatarUrl}}, nil
		default:
			t.Fatalf("unexpected route %s", route)
			return nil, nil
		}
	})
	result, err := r.UploadAvatar(t.Context(), &clientpb.UploadAvatarRequest{Data: data})
	if err != nil {
		t.Fatal(err)
	}
	if strings.Join(routes, ",") != "user/ApplyAvatarUpload,user/SetAvatar" {
		t.Fatalf("unexpected upload flow: %v", routes)
	}
	persisted, err := store.Load()
	if err != nil {
		t.Fatal(err)
	}
	saved := new(clientpb.RuntimeState)
	if err := proto.Unmarshal(persisted, saved); err != nil {
		t.Fatal(err)
	}
	if !proto.Equal(saved.Session.Profile, result.Profile) || saved.Session.SessionToken != "session" || saved.Session.DeviceId != "test" {
		t.Fatal("new avatar was not persisted with the original session")
	}
	result.Profile.Name = "caller mutation"
	if r.Snapshot().Session.Profile.Name != "unchanged name" {
		t.Fatal("response aliases persisted profile")
	}
}

func TestUploadAvatarFailureKeepsPreviousProfile(t *testing.T) {
	data := avatarPNG(t, 8, 8)
	for _, mode := range []string{"http", "redirect", "malformed", "oversized", "foreign-url", "expired", "save", "wrong-account"} {
		t.Run(mode, func(t *testing.T) {
			var storageURL string
			var uploadCalls, saveCalls int
			storage := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, req *http.Request) {
				uploadCalls++
				switch mode {
				case "http":
					w.WriteHeader(http.StatusServiceUnavailable)
				case "redirect":
					http.Redirect(w, req, "/redirected", http.StatusTemporaryRedirect)
				case "malformed":
					_, _ = w.Write([]byte("invalid"))
				case "oversized":
					_, _ = w.Write(bytes.Repeat([]byte("x"), 8193))
				case "foreign-url":
					_, _ = w.Write([]byte(`{"url":"https://evil.invalid/objects/a"}`))
				default:
					body, _ := json.Marshal(map[string]string{"url": storageURL + "/objects/avatar"})
					_, _ = w.Write(body)
				}
			}))
			defer storage.Close()
			storageURL = storage.URL
			serviceErr := errors.New("save rejected")
			store := NewFileStore(filepath.Join(t.TempDir(), "state.pb"))
			r := avatarRuntime(t, store, func(_ context.Context, request proto.Message, route string) (proto.Message, error) {
				if route == "user/ApplyAvatarUpload" {
					expires := time.Now().Add(time.Minute).Unix()
					if mode == "expired" {
						expires = 1
					}
					return &userpb.ApplyAvatarUploadResponse{UploadUrl: storage.URL + "/uploads/secret-token", ExpiresAt: expires}, nil
				}
				saveCalls++
				if mode == "save" {
					return nil, serviceErr
				}
				return &userpb.ProfileResponse{Profile: &userpb.Profile{Id: 999, AvatarUrl: request.(*userpb.SetAvatarRequest).AvatarUrl}}, nil
			})
			before, _ := store.Load()
			_, err := r.UploadAvatar(t.Context(), &clientpb.UploadAvatarRequest{Data: data})
			if err == nil || strings.Contains(err.Error(), "secret-token") {
				t.Fatalf("expected safe upload failure, got %v", err)
			}
			if mode == "save" && !errors.Is(err, serviceErr) {
				t.Fatal("service error was not preserved")
			}
			expectedSave := 0
			if mode == "save" || mode == "wrong-account" {
				expectedSave = 1
			}
			if saveCalls != expectedSave || uploadCalls > 1 || (mode == "expired" && uploadCalls != 0) {
				t.Fatalf("upload calls = %d, save calls = %d", uploadCalls, saveCalls)
			}
			after, _ := store.Load()
			if !bytes.Equal(before, after) || r.Snapshot().Session.Profile.AvatarUrl != "https://example.invalid/objects/old" {
				t.Fatal("failed upload changed the saved profile")
			}
		})
	}
}

func TestUploadAvatarRejectsInvalidImagesBeforeApplying(t *testing.T) {
	valid := avatarPNG(t, 8, 8)
	animated := avatarGIF(t, 2, 2, 2)
	r := avatarRuntime(t, NewFileStore(filepath.Join(t.TempDir(), "state.pb")), func(context.Context, proto.Message, string) (proto.Message, error) {
		t.Fatal("invalid avatar reached user service")
		return nil, nil
	})
	for _, data := range [][]byte{
		nil, []byte("not an image"), valid[:len(valid)-8], avatarPNG(t, 1025, 1), make([]byte, maxAvatarBytes+1),
		animated[:len(animated)-2], avatarGIF(t, 1025, 1, 1), avatarGIF(t, 1, 1, 501), avatarGIF(t, 1024, 1024, 33),
	} {
		if _, err := r.UploadAvatar(t.Context(), &clientpb.UploadAvatarRequest{Data: data}); err == nil {
			t.Fatal("invalid image accepted")
		}
	}
	state := r.Snapshot()
	state.Session = nil
	if err := r.commit(state); err != nil {
		t.Fatal(err)
	}
	if _, err := r.UploadAvatar(t.Context(), &clientpb.UploadAvatarRequest{Data: valid}); !errors.Is(err, ErrNoSession) {
		t.Fatalf("signed-out upload error = %v", err)
	}
}

func TestAvatarGIFRejectsDamagedLaterFrames(t *testing.T) {
	data := avatarGIF(t, 2, 2, 2)
	// Keep valid sub-block framing, but corrupt the final frame's LZW bytes.
	data[len(data)-4] ^= 0xff
	if _, err := avatarMediaType(data); err == nil {
		t.Fatal("corrupt second GIF frame accepted")
	}
}

func FuzzAvatarGIFValidation(f *testing.F) {
	f.Add(avatarGIF(f, 2, 2, 2))
	f.Add([]byte("GIF89a"))
	f.Add([]byte("GIF89a\x01\x00\x01\x00\x00\x00\x00;"))
	f.Fuzz(func(t *testing.T, data []byte) {
		if len(data) > maxAvatarBytes {
			return
		}
		_, _ = avatarMediaType(data)
	})
}
