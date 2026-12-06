package main

import (
	"context"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/service/storage/client/pb"
	json "github.com/nyan233/jjs-go"
)

func TestUploadPersistsAndRetries(t *testing.T) {
	const base = "https://assets.example.test/files"
	dir := t.TempDir()
	server, err := newServer(dir, base, "test credential")
	if err != nil {
		t.Fatal(err)
	}
	ctx := context.Background()
	if _, err := server.ApplyUpload(ctx, &pb.ApplyUploadRequest{Size: 3, MediaType: "text/plain"}); err == nil {
		t.Fatal("ApplyUpload accepted an unauthorized request")
	}
	channel, err := server.ApplyUpload(ctx, &pb.ApplyUploadRequest{Size: 3, MediaType: "text/plain", ApplyToken: "test credential"})
	if err != nil {
		t.Fatal(err)
	}
	request := func(s *Server, method, address, data string, chunked bool) *httptest.ResponseRecorder {
		t.Helper()
		r := httptest.NewRequest(method, address, strings.NewReader(data))
		if chunked {
			r.ContentLength = -1
		}
		w := httptest.NewRecorder()
		s.routes().ServeHTTP(w, r)
		return w
	}
	if w := request(server, http.MethodPost, channel.UploadUrl, "ab", true); w.Code != http.StatusBadRequest {
		t.Fatalf("short upload returned %d: %s", w.Code, w.Body)
	}
	if w := request(server, http.MethodPost, channel.UploadUrl, "abcd", true); w.Code != http.StatusRequestEntityTooLarge {
		t.Fatalf("oversize upload returned %d: %s", w.Code, w.Body)
	}

	// Pending channels remain valid when the process restarts.
	server, err = newServer(dir, base, "test credential")
	if err != nil {
		t.Fatal(err)
	}
	created := request(server, http.MethodPost, channel.UploadUrl, "abc", true)
	if created.Code != http.StatusCreated {
		t.Fatalf("upload returned %d: %s", created.Code, created.Body)
	}
	var result struct {
		URL string `json:"url"`
	}
	if err := json.Unmarshal(created.Body.Bytes(), &result); err != nil {
		t.Fatal(err)
	}
	if !strings.HasPrefix(result.URL, base+"/objects/") {
		t.Fatalf("unexpected resource URL %q", result.URL)
	}
	server, err = newServer(dir, base, "test credential")
	if err != nil {
		t.Fatal(err)
	}
	retry := request(server, http.MethodPost, channel.UploadUrl, "xyz", false)
	if retry.Code != http.StatusOK || retry.Body.String() != created.Body.String() {
		t.Fatalf("retry returned %d: %s", retry.Code, retry.Body)
	}
	unused, err := server.ApplyUpload(ctx, &pb.ApplyUploadRequest{MediaType: "text/plain", ApplyToken: "test credential"})
	if err != nil {
		t.Fatal(err)
	}
	if err := server.expireUnused(time.Now().Add(uploadLifetime)); err != nil {
		t.Fatal(err)
	}
	if w := request(server, http.MethodPost, unused.UploadUrl, "", false); w.Code != http.StatusNotFound {
		t.Fatalf("removed channel returned %d: %s", w.Code, w.Body)
	}
	read := request(server, http.MethodGet, result.URL, "", false)
	if read.Code != http.StatusOK || read.Body.String() != "abc" || read.Header().Get("Content-Type") != "text/plain" {
		t.Fatalf("read returned %d: %s", read.Code, read.Body)
	}
}
