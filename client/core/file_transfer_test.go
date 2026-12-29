package core

import (
	"bytes"
	"context"
	"crypto/sha256"
	"fmt"
	"io"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/nyan233/airim/client/internal/filetransfer"
	media "github.com/nyan233/airim/client/pb/media"
	"google.golang.org/protobuf/proto"
)

const getQuery = "?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Signature=test%2Bsig"
const partQuery = getQuery + "&uploadId=upload&partNumber=1"

func TestMediaTransferEncryptsBeforePUT(t *testing.T) {
	key := filetransfer.NewKey()
	source := bytes.Repeat([]byte("clip"), 60000)
	ciphertext := make(chan []byte, 1)
	var uploaded []byte
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Header.Get("IM_SESSION_ID") != "" || r.Header.Get("Authorization") != "" || r.Header.Get("Cookie") != "" {
			t.Error("credentials leaked")
		}
		switch r.Method {
		case "PUT":
			if "?"+r.URL.RawQuery != partQuery {
				t.Error("invalid signed PUT")
			}
			b, _ := io.ReadAll(r.Body)
			ciphertext <- b
			w.Header().Set("ETag", "part-tag")
			w.WriteHeader(200)
		case "GET":
			if "?"+r.URL.RawQuery != getQuery {
				t.Error("invalid signed GET")
			}
			http.ServeContent(w, r, "file", time.Time{}, bytes.NewReader(uploaded))
		}
	}))
	defer srv.Close()
	a := &media.Asset{ResourceId: "file", Size: int64(len(source)), ChunkSize: filetransfer.PlainChunk, Mode: media.Mode_MODE_SERVER_ENCRYPTED}
	encryption := &media.Encryption{NoncePrefix: key.Prefix, ContextId: key.Context, Version: 1, PlaintextChunkSize: filetransfer.PlainChunk}
	r := avatarRuntime(t, NewMemoryStore(), func(ctx context.Context, req proto.Message, route string) (proto.Message, error) {
		switch route {
		case "media/PreUpload":
			return &media.UploadResponse{Asset: a, UploadId: "upload", AesKey: key.Key, Encryption: encryption, ExpiresAt: time.Now().Add(time.Minute).Unix(), UploadDeadline: time.Now().Add(time.Hour).Unix(), Parts: []*media.UploadPart{{Number: 1, UploadUrl: srv.URL + "/bucket/file" + partQuery, Size: filetransfer.CipherSize(a.Size)}}}, nil
		case "media/Get":
			file := proto.CloneOf(a)
			file.Ready = true
			file.FileUrl = srv.URL + "/bucket/file" + getQuery
			file.FileSha256 = fmt.Sprintf("%x", sha256.Sum256(source))
			file.ExpiresAt = time.Now().Add(time.Minute).Unix()
			file.DecryptKey = key.Key
			file.Encryption = encryption
			return &media.AssetResponse{Asset: file}, nil
		default:
			t.Fatalf("unexpected gateway upload/download %s", route)
			return nil, nil
		}
	})
	r.endpoint = "http://127.0.0.1"
	defer r.Close()
	ctx := t.Context()
	if _, e := r.Invoke(ctx, &media.BeginUploadRequest{RequestId: "media-test", Size: a.Size, Mode: a.Mode}, "media/PreUpload"); e != nil {
		t.Fatal(e)
	}
	for i, start := int64(0), 0; start < len(source); i, start = i+1, start+filetransfer.PlainChunk {
		_, e := r.Invoke(ctx, &media.UploadChunkRequest{ResourceId: a.ResourceId, Index: i, Data: source[start:min(start+filetransfer.PlainChunk, len(source))]}, "media/UploadChunk")
		if e != nil {
			t.Fatal(e)
		}
	}
	select {
	case uploaded = <-ciphertext:
	default:
		t.Fatal("PUT was not sent")
	}
	if bytes.Contains(uploaded, source[:256]) || int64(len(uploaded)) != filetransfer.CipherSize(a.Size) {
		t.Fatal("unexpected wire bytes")
	}
	resource := &media.DownloadRequest{ResourceId: a.ResourceId}
	if _, e := r.Invoke(ctx, resource, "media/Get"); e != nil {
		t.Fatal(e)
	}
	var got []byte
	for i := int64(0); len(got) < len(source); i++ {
		v, e := r.Invoke(ctx, &media.DownloadChunkRequest{Index: i, Resource: resource}, "media/DownloadChunk")
		if e != nil {
			t.Fatal(e)
		}
		got = append(got, v.(*media.ChunkResponse).Data...)
		if i == 0 {
			r.transfers.downloads[a.ResourceId].file.ExpiresAt = 1
		}
	}
	if !bytes.Equal(got, source) {
		t.Fatal("media data changed")
	}
}

func TestPreUploadResumesOnlyMissingPartAndClearsSession(t *testing.T) {
	key := filetransfer.NewKey()
	plain := int64(32*filetransfer.PlainChunk + 7)
	tail := []byte("trailer")
	body := make(chan []byte, 1)
	files := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Method != "PUT" || r.URL.Path != "/uploads/job/2" || "?"+r.URL.RawQuery != partQuery ||
			r.Header.Get("IM_SESSION_ID") != "" || r.Header.Get("Authorization") != "" || r.Header.Get("Cookie") != "" {
			t.Error("invalid part request")
			http.Error(w, "denied", 403)
			return
		}
		data, e := io.ReadAll(r.Body)
		if e != nil {
			t.Error(e)
		}
		body <- data
		w.Header().Set("ETag", "part-tag")
		w.WriteHeader(200)
	}))
	defer files.Close()
	a := &media.Asset{FileId: "file", ResourceId: "file", FileSize: plain, Size: plain, ChunkSize: filetransfer.PlainChunk, Mode: media.Mode_MODE_SERVER_ENCRYPTED}
	req := &media.BeginUploadRequest{RequestId: "retry-same-task", Size: plain, Mode: a.Mode}
	grant := &media.UploadResponse{Asset: a, UploadId: "job", UploadDeadline: time.Now().Add(time.Hour).Unix(), ExpiresAt: time.Now().Add(time.Minute).Unix(),
		AesKey: key.Key, Encryption: &media.Encryption{Version: 1, ContextId: key.Context, NoncePrefix: key.Prefix, PlaintextChunkSize: filetransfer.PlainChunk},
		Parts: []*media.UploadPart{{Number: 1, Size: 6 << 20, Uploaded: true}, {Number: 2, Size: 23, UploadUrl: files.URL + "/uploads/job/2" + partQuery}}}
	r := avatarRuntime(t, NewMemoryStore(), func(ctx context.Context, p proto.Message, route string) (proto.Message, error) {
		switch route {
		case "media/PreUpload":
			if p.(*media.BeginUploadRequest).RequestId != req.RequestId {
				t.Error("request changed")
			}
			return proto.CloneOf(grant), nil
		case "user/Logout":
			return nil, nil
		default:
			t.Fatalf("unexpected RPC %s", route)
			return nil, nil
		}
	})
	r.endpoint = "http://127.0.0.1"
	defer r.Close()
	ctx := t.Context()
	v, e := r.Invoke(ctx, req, "media/PreUpload")
	if e != nil {
		t.Fatal(e)
	}
	g := v.(*media.UploadResponse)
	if g.NextChunk != 32 || g.UploadId != "job" || g.UploadDeadline != grant.UploadDeadline || len(g.Parts) != 0 || len(g.AesKey) != 0 {
		t.Fatal("wrong managed grant")
	}
	if _, e = r.Invoke(ctx, &media.UploadChunkRequest{ResourceId: a.FileId, Index: 32, Data: tail}, "media/UploadChunk"); e != nil {
		t.Fatal(e)
	}
	select {
	case data := <-body:
		got, e := key.Transform(plain, 32, data, true)
		if e != nil || !bytes.Equal(got, tail) {
			t.Fatal("last frame damaged")
		}
	default:
		t.Fatal("no final PUT")
	}
	broken := proto.CloneOf(grant)
	broken.Parts[0].Size--
	if validGrant(req, broken) {
		t.Error("truncated reservation accepted")
	}
	broken = proto.CloneOf(grant)
	broken.Parts[1].Number = 3
	if validGrant(req, broken) {
		t.Error("non-contiguous parts accepted")
	}
	_ = r.Logout(ctx)
	if len(r.transfers.uploads) != 0 {
		t.Fatal("cached credentials after logout")
	}
}

func TestPrivateLANObjectOrigin(t *testing.T) {
	r := &Runtime{endpoint: "https://192.168.1.35"}
	for _, tt := range []struct {
		host string
		ok   bool
	}{
		{"https://192.168.1.35:9443", true},
		{"https://192.168.1.36:9443", false},
		{"https://192.168.1.35:8443", false},
		{"http://192.168.1.35:9443", false},
	} {
		_, err := r.objectRequest(t.Context(), "PUT", tt.host+"/bucket/key"+partQuery, nil)
		if (err == nil) != tt.ok {
			t.Errorf("unexpected result for %s: %v", tt.host, err)
		}
	}
}
