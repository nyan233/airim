package main

import (
	"bytes"
	"context"
	"net/http"
	"net/url"
	"os"
	"testing"
	"time"

	"github.com/aws/aws-sdk-go-v2/service/s3"
	"github.com/nyan233/airim/infra/config"
	"github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/filetransfer"
	"github.com/nyan233/airim/infra/service/storage/client/pb"
)

// Run only against an explicitly supplied disposable local SeaweedFS and PG.
func TestSeaweedFSLifecycle(t *testing.T) {
	endpoint := os.Getenv("AIRIM_TEST_SEAWEEDFS")
	if endpoint == "" {
		t.Skip("set AIRIM_TEST_SEAWEEDFS and test credentials for a disposable local S3 gateway")
	}
	parsed, e := url.Parse(endpoint)
	if e != nil || parsed.Hostname() != "127.0.0.1" {
		t.Fatal("test gateway must use loopback")
	}
	dbtest.Isolate(t)
	ctx := t.Context()
	db, e := database.Open(ctx)
	if e != nil {
		t.Fatal(e)
	}
	defer db.Close()
	bus := new(uploadBus)
	repo := newPostgres(db, bus)
	if e = repo.init(ctx); e != nil {
		t.Fatal(e)
	}
	s, _, now := testServer(t, repo)
	t.Setenv("AIRIM_STORAGE_ENDPOINTS", endpoint)
	s.connections.Clear()
	id := "local-im"
	c := s.snapshot().Value
	target := c.Targets[id]
	target.Endpoint = endpoint
	target.Bucket = "im-test-" + randomID()
	target.Credentials.Sealed = filetransfer.Seal(s.envelope, target.identity(id), []byte(os.Getenv("AIRIM_TEST_S3_ID")+"\x00"+os.Getenv("AIRIM_TEST_S3_SECRET")))
	c.Targets[id] = target
	s.snapshot = func() config.Snapshot[ObjectStorageConfig] {
		return config.Snapshot[ObjectStorageConfig]{Value: c, Present: true, Version: 2}
	}
	if e = c.validate(s.envelope); e != nil {
		t.Fatal(e)
	}
	backend, e := s.connect(id, target)
	if e != nil {
		t.Fatal(e)
	}
	sdk := backend.(bucket).client
	_, e = sdk.CreateBucket(ctx, &s3.CreateBucketInput{Bucket: &target.Bucket})
	if e != nil {
		t.Fatal(e)
	}
	defer func() {
		if _, e := sdk.DeleteBucket(context.Background(), &s3.DeleteBucketInput{Bucket: &target.Bucket}); e != nil {
			t.Error(e)
		}
	}()
	if e = s.probe(ctx, id, target); e != nil {
		t.Fatal(e)
	}
	for _, tc := range []struct {
		name  string
		n     int
		small bool
	}{{"single-001", 321, false}, {"native-001", partSize + 31, false}, {"compat-001", smallSize + 17, true}} {
		g, e := s.ApplyUpload(ctx, &pb.ApplyUploadRequest{RequestId: tc.name, Scope: "im", Purpose: "file", ExpectedBytes: int64(tc.n), MediaType: "application/octet-stream", ApplyToken: s.applySecret, SmallParts: tc.small})
		if e != nil {
			t.Fatal(e)
		}
		data := bytes.Repeat([]byte{1}, tc.n)
		data[len(data)-1] = 7
		off := int64(0)
		for _, p := range g.Parts {
			if code := send(s, p, data[off:off+p.Size]); code != 201 {
				t.Fatalf("%s HTTP %d", tc.name, code)
			}
			off += p.Size
		}
		out, e := s.ConfirmUpload(ctx, lookupRequest(s, g))
		if e != nil || out.State != "confirmed" {
			t.Fatalf("confirm %v", e)
		}
		w := request(s, "GET", out.FileUrl, "Bearer "+out.DownloadKey, "bytes=-3", nil)
		if w.Code != 206 || !bytes.Equal(w.Body.Bytes(), data[len(data)-3:]) {
			t.Fatalf("%s range HTTP %d", tc.name, w.Code)
		}
		if request(s, "HEAD", out.FileUrl, "Bearer "+out.DownloadKey, "", nil).Code != 200 {
			t.Fatal("HEAD failed")
		}
		m, e := repo.find(ctx, g.UploadId, "")
		if e != nil {
			t.Fatal(e)
		}
		res, e := http.Get(endpoint + "/" + m.Bucket + "/" + m.Key)
		if e != nil {
			t.Fatal(e)
		}
		res.Body.Close()
		if res.StatusCode == 200 {
			t.Fatal("anonymous access to origin")
		}
		if _, e = s.DeleteObject(ctx, lookupRequest(s, g)); e != nil {
			t.Fatal(e)
		}
		if e = s.sweep(ctx, false); e != nil {
			t.Fatal(e)
		}
	}
	g := apply(t, s, "incomplete-001", partSize+1)
	if send(s, g.Parts[0], make([]byte, partSize)) != 201 {
		t.Fatal("partial upload")
	}
	*now = now.Add(taskLifetime + time.Hour)
	if e = s.sweep(ctx, true); e != nil {
		t.Fatal(e)
	}
	if e = s.sweep(ctx, false); e != nil {
		t.Fatal(e)
	}
	m, e := repo.find(ctx, g.UploadId, "")
	if e != nil || m.Cleanup || m.State != "expired" {
		t.Fatalf("abort failed %v", e)
	}
}
