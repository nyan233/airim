package main

import (
	"bytes"
	"context"
	"io"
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
	s.publicURL = parsed
	s.read = signingIdentity{os.Getenv("AIRIM_TEST_READ_ID"), os.Getenv("AIRIM_TEST_READ_SECRET")}
	s.write = signingIdentity{os.Getenv("AIRIM_TEST_WRITE_ID"), os.Getenv("AIRIM_TEST_WRITE_SECRET")}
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
		name string
		n    int
	}{{"single-001", 321}, {"native-001", partSize + 31}} {
		g, e := s.ApplyUpload(ctx, &pb.ApplyUploadRequest{RequestId: tc.name, Scope: "im", Purpose: "file", ExpectedBytes: int64(tc.n), MediaType: "application/octet-stream", ApplyToken: s.applySecret})
		if e != nil {
			t.Fatal(e)
		}
		data := bytes.Repeat([]byte{1}, tc.n)
		data[len(data)-1] = 7
		off := int64(0)
		confirm := lookupRequest(s, g)
		for _, p := range g.Parts {
			confirm.Etags = append(confirm.Etags, putPartS3(t, p, data[off:off+p.Size]))
			off += p.Size
		}
		out, e := s.ConfirmUpload(ctx, confirm)
		if e != nil || out.State != "confirmed" {
			t.Fatalf("confirm %v", e)
		}
		link, e := s.PresignDownload(ctx, lookupRequest(s, g))
		if e != nil {
			t.Fatal(e)
		}
		req, _ := http.NewRequestWithContext(ctx, "GET", link.Url, nil)
		req.Header.Set("Range", "bytes=-3")
		rsp, e := http.DefaultClient.Do(req)
		if e != nil {
			t.Fatal("signed GET failed")
		}
		buf, e := io.ReadAll(rsp.Body)
		rsp.Body.Close()
		if e != nil || rsp.StatusCode != 206 || !bytes.Equal(buf, data[len(data)-3:]) {
			t.Fatalf("%s range HTTP %d", tc.name, rsp.StatusCode)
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
	if public := os.Getenv("AIRIM_TEST_PUBLIC_BUCKET"); public != "" {
		t.Setenv("AIRIM_STORAGE_PUBLIC_BUCKET", public)
		if _, e = sdk.CreateBucket(ctx, &s3.CreateBucketInput{Bucket: &public}); e != nil {
			t.Fatal(e)
		}
		defer func() {
			if _, err := sdk.DeleteBucket(context.Background(), &s3.DeleteBucketInput{Bucket: &public}); err != nil {
				t.Error(err)
			}
		}()
		g, err := s.ApplyUpload(ctx, &pb.ApplyUploadRequest{RequestId: "preview-001", Internal: true, Scope: "im", Purpose: "thumbnail", ExpectedBytes: 3, MediaType: "image/jpeg", ApplyToken: s.applySecret})
		if err != nil {
			t.Fatal(err)
		}
		req := lookupRequest(s, g)
		req.Etags = []string{putPartS3(t, g.Parts[0], []byte("jpg"))}
		out, err := s.ConfirmUpload(ctx, req)
		if err != nil || out.FileUrl != endpoint+"/"+public+"/thumb/"+g.UploadId+".file" {
			t.Fatal("publish", err)
		}
		resp, err := http.Get(out.FileUrl)
		if err != nil {
			t.Fatal("public GET failed")
		}
		body, err := io.ReadAll(resp.Body)
		resp.Body.Close()
		if err != nil || resp.StatusCode != 200 || string(body) != "jpg" {
			t.Errorf("preview response %d", resp.StatusCode)
		}
		if _, err = s.DeleteObject(ctx, req); err != nil {
			t.Fatal(err)
		}
		if err = s.sweep(ctx, false); err != nil {
			t.Fatal(err)
		}
	}
	g := apply(t, s, "incomplete-001", partSize+1)
	putPartS3(t, g.Parts[0], make([]byte, partSize))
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
func putPartS3(t *testing.T, p *pb.Part, data []byte) string {
	t.Helper()
	req, _ := http.NewRequestWithContext(t.Context(), "PUT", p.UploadUrl, bytes.NewReader(data))
	res, e := http.DefaultClient.Do(req)
	if e != nil {
		t.Fatal("signed PUT failed")
	}
	defer res.Body.Close()
	if res.StatusCode != 200 || res.Header.Get("ETag") == "" {
		t.Fatalf("signed PUT status %d", res.StatusCode)
	}
	return res.Header.Get("ETag")
}
