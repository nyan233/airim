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
	s, o, now := testServer(t, memoryRepo{})
	s.registerMetrics(ctx)
	grant := apply(t, s, "sensitive-request", 3)
	o.parts[1] = []byte("abc")
	if _, e := s.ConfirmUpload(ctx, lookupRequest(s, grant)); e != nil {
		t.Fatal(e)
	}
	apply(t, s, "expires-later", 3)
	*now = now.Add(25 * time.Hour)
	for range 2 {
		if e := s.sweep(ctx, true); e != nil {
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
		`airim_storage_tasks_total{event="confirmed",scope="im"} 1`,
		`airim_storage_tasks_total{event="expired",scope="im"} 1`,
		`airim_storage_origin_requests_total{operation="part",provider="seaweedfs",status="transport"} 1`,
		"airim_storage_config_version 1",
	} {
		if !strings.Contains(string(snapshot), sample+"\n") {
			t.Errorf("missing %s", sample)
		}
	}
	for _, sensitive := range []string{grant.UploadId, grant.Parts[0].UploadUrl, "sensitive-request", "private-endpoint", "private-identifier", "secret-path"} {
		if strings.Contains(string(snapshot), sensitive) {
			t.Fatal("file details exposed in metrics")
		}
	}
}
