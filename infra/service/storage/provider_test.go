package main

import (
	"bytes"
	"io"
	"net/http"
	"strings"
	"testing"

	"github.com/nyan233/airim/infra/filetransfer"
)

type captureRequest func(*http.Request) (*http.Response, error)

func (f captureRequest) RoundTrip(r *http.Request) (*http.Response, error) { return f(r) }

// Exercise SDK endpoint resolution, payload encoding and signing without
// sending credentials or data to a cloud provider.
func TestS3ProviderRequests(t *testing.T) {
	s, _, _ := testServer(t, memoryRepo{})
	for _, tc := range []struct{ provider, region, bucket, endpoint, host, path string }{
		{"s3", "eu-west-1", "airim-im", "", "airim-im.s3.eu-west-1.amazonaws.com", "/im/part"},
		{"cos", "ap-guangzhou", "airim-im-1234567890", "https://cos.ap-guangzhou.myqcloud.com", "airim-im-1234567890.cos.ap-guangzhou.myqcloud.com", "/im/part"},
		{"oss", "cn-hangzhou", "airim-im", "https://s3.oss-cn-hangzhou.aliyuncs.com", "airim-im.s3.oss-cn-hangzhou.aliyuncs.com", "/im/part"},
		{"seaweedfs", "us-east-1", "airim-im", "http://seaweedfs:8333", "seaweedfs:8333", "/airim-im/im/part"},
	} {
		t.Run(tc.provider, func(t *testing.T) {
			const id = "provider-test"
			dest := target{Provider: tc.provider, Region: tc.region, Scope: "im", Bucket: tc.bucket, Endpoint: tc.endpoint}
			if !dest.valid() {
				t.Fatal("invalid provider settings")
			}
			dest.Credentials = credentials{"k1", filetransfer.Seal(s.envelope, dest.identity(id), []byte("test\x00synthetic"))}
			o, err := s.connect(id, dest)
			if err != nil {
				t.Fatal(err)
			}
			calls := 0
			payload := []byte("object")
			cli := o.(bucket).client.Options().HTTPClient.(*http.Client)
			cli.Transport = captureRequest(func(r *http.Request) (*http.Response, error) {
				calls++
				b, e := io.ReadAll(r.Body)
				if e != nil || !bytes.Equal(b, payload) || r.ContentLength != int64(len(payload)) || len(r.TransferEncoding) != 0 || strings.Contains(r.Header.Get("Content-Encoding"), "aws-chunked") {
					t.Error("expected a fixed-length payload")
				}
				if r.URL.Host != tc.host || r.URL.Path != tc.path || r.Method != "PUT" {
					t.Errorf("unexpected destination %q %q", r.URL.Host, r.URL.Path)
				}
				sig := r.Header.Get("Authorization")
				if !strings.HasPrefix(sig, "AWS4-HMAC-SHA256 ") || !strings.Contains(sig, "/"+tc.region+"/s3/aws4_request") || r.URL.Query().Has("X-Amz-Signature") {
					t.Error("expected a signed request header")
				}
				return &http.Response{StatusCode: 200, Header: make(http.Header), Body: http.NoBody, Request: r}, nil
			})
			if err = o.put(t.Context(), "im/part", payload, "application/octet-stream"); err != nil || calls != 1 {
				t.Fatalf("put failed (%d calls): %v", calls, err)
			}
		})
	}
}
