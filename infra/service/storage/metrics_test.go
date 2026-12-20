package main

import (
	"io"
	"net/http"
	"strings"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/metrics"
)

func TestStorageMetrics(t *testing.T) {
	ctx := metrics.WithRegistry(t.Context())
	s, _, now := testServer(t, memoryRepo{})
	s.registerMetrics(ctx)
	grant := apply(t, s, "sensitive-request", 3)
	p := grant.Parts[0]
	if send(s, p, []byte("abc")) != 201 || send(s, p, []byte("abc")) != 409 {
		t.Fatal("part status")
	}
	file, e := s.ConfirmUpload(ctx, lookupRequest(s, grant))
	if e != nil {
		t.Fatal(e)
	}
	auth := "Bearer " + file.DownloadKey
	for _, tc := range []struct {
		method, header, span string
		status               int
	}{
		{"GET", auth, "bytes=0-1", 206}, {"HEAD", auth, "", 200}, {"GET", "", "", 403}, {"GET", auth, "", 200},
	} {
		if got := request(s, tc.method, file.FileUrl, tc.header, tc.span, nil); got.Code != tc.status {
			t.Fatal(got.Code)
		}
	}
	apply(t, s, "expires-later", 3)
	*now = now.Add(25 * time.Hour)
	for range 2 {
		if e = s.sweep(ctx, true); e != nil {
			t.Fatal(e)
		}
	}
	tr := originTransport{provider: "seaweedfs", stats: s.stats, next: captureRequest(func(*http.Request) (*http.Response, error) { return nil, io.ErrUnexpectedEOF })}
	req, _ := http.NewRequest("PUT", "https://private-endpoint/bucket/secret-path?uploadId=private-identifier", nil)
	_, _ = tr.RoundTrip(req)
	snapshot, err := metrics.Text(metrics.Registry(ctx))
	if err != nil {
		t.Fatal(err)
	}
	for _, sample := range []string{
		"airim_storage_upload_bytes_total 3", "airim_storage_download_bytes_total 5", "airim_storage_uploads_in_flight 0",
		`airim_storage_http_requests_total{operation="put",status="409"} 1`,
		`airim_storage_http_requests_total{operation="get",status="403"} 1`,
		`airim_storage_http_request_duration_seconds_count{operation="range"} 1`,
		`airim_storage_tasks_total{event="confirmed",scope="im"} 1`,
		`airim_storage_tasks_total{event="expired",scope="im"} 1`,
		`airim_storage_origin_requests_total{operation="part",provider="seaweedfs",status="transport"} 1`,
		"airim_storage_config_version 1",
	} {
		if !strings.Contains(string(snapshot), sample+"\n") {
			t.Errorf("missing %s", sample)
		}
	}
	for _, sensitive := range []string{grant.UploadId, p.Authorization, file.DownloadKey, "sensitive-request", "private-endpoint", "private-identifier", "secret-path"} {
		if strings.Contains(string(snapshot), sensitive) {
			t.Fatal("file details exposed in metrics")
		}
	}
}
