package main

import (
	"bytes"
	"context"
	"errors"
	"io"
	"net/http"
	"time"

	"github.com/aws/aws-sdk-go-v2/aws"
	awscredentials "github.com/aws/aws-sdk-go-v2/credentials"
	"github.com/aws/aws-sdk-go-v2/service/s3"
	"github.com/aws/aws-sdk-go-v2/service/s3/types"
	"github.com/aws/smithy-go"
)

var absent = errors.New("object not found")

type origin interface {
	put(context.Context, string, []byte, string) error
	head(context.Context, string) (int64, error)
	get(context.Context, string, string) (io.ReadCloser, error)
	remove(context.Context, string) error
	start(context.Context, string, string) (string, error)
	publish(context.Context, *manifest) error
	unpublish(context.Context, *manifest) error
	list(context.Context, string, string) ([]receipt, error)
	finish(context.Context, string, string, []receipt) error
	abort(context.Context, string, string) error
}

type bucket struct {
	client *s3.Client
	name   *string
}

func (s *Server) connect(id string, t target) (origin, error) {
	k, v, err := t.key(id, s.envelope)
	if err != nil {
		return nil, err
	}
	opt := s3.Options{
		Region: t.Region, Credentials: awscredentials.NewStaticCredentialsProvider(k, v, ""),
		UsePathStyle:               t.Provider == "seaweedfs",
		RequestChecksumCalculation: aws.RequestChecksumCalculationWhenRequired,
		ResponseChecksumValidation: aws.ResponseChecksumValidationWhenRequired,
		HTTPClient:                 &http.Client{Transport: originTransport{next: http.DefaultTransport, provider: t.Provider, stats: s.stats}, Timeout: 60 * time.Second, CheckRedirect: denyRedirect},
	}
	if t.Endpoint != "" {
		opt.BaseEndpoint = aws.String(t.Endpoint)
	}
	return bucket{s3.New(opt), aws.String(t.Bucket)}, nil
}
func denyRedirect(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }
func (s *Server) backend(m *manifest) (origin, error) {
	t, ok := s.snapshot().Value.Targets[m.Target]
	if !ok || t.Bucket != m.Bucket || t.Scope != m.Scope {
		return nil, invalidConfig
	}
	if cached, ok := s.connections.Load(m.Target); ok {
		return cached.(origin), nil
	}
	o, e := s.connect(m.Target, t)
	if e != nil {
		return nil, e
	}
	cached, _ := s.connections.LoadOrStore(m.Target, o)
	return cached.(origin), nil
}
func (s *Server) probe(ctx context.Context, id string, t target) error {
	o, e := s.connect(id, t)
	if e != nil {
		return e
	}
	k := "probe/" + randomID()
	payload := []byte("airim")
	if e = o.put(ctx, k, payload, "text/plain"); e != nil {
		return e
	}
	n, e := o.head(ctx, k)
	if e == nil && n == int64(len(payload)) {
		var r io.ReadCloser
		r, e = o.get(ctx, k, "bytes=0-4")
		if e == nil {
			b, err := io.ReadAll(io.LimitReader(r, 6))
			r.Close()
			if err != nil || !bytes.Equal(b, payload) {
				e = invalidConfig
			}
		}
	} else {
		e = invalidConfig
	}
	cleanup, cancel := context.WithTimeout(context.WithoutCancel(ctx), 10*time.Second)
	defer cancel()
	return errors.Join(e, o.remove(cleanup, k))
}
func objectError(err error) error {
	var api smithy.APIError
	if errors.As(err, &api) {
		switch api.ErrorCode() {
		case "NotFound", "NoSuchKey", "NoSuchUpload":
			return absent
		}
	}
	return err
}
func (b bucket) put(ctx context.Context, k string, d []byte, mime string) error {
	_, err := b.client.PutObject(ctx, &s3.PutObjectInput{Bucket: b.name, Key: &k, ContentType: &mime, ContentLength: aws.Int64(int64(len(d))), Body: bytes.NewReader(d)})
	return err
}
func (b bucket) head(ctx context.Context, k string) (int64, error) {
	r, e := b.client.HeadObject(ctx, &s3.HeadObjectInput{Bucket: b.name, Key: &k})
	if e != nil {
		return 0, objectError(e)
	}
	return aws.ToInt64(r.ContentLength), nil
}
func (b bucket) get(ctx context.Context, k, span string) (io.ReadCloser, error) {
	p := &s3.GetObjectInput{Bucket: b.name, Key: &k}
	if span != "" {
		p.Range = &span
	}
	r, e := b.client.GetObject(ctx, p)
	if e != nil {
		return nil, objectError(e)
	}
	if span != "" && r.ContentRange == nil {
		r.Body.Close()
		return nil, errors.New("origin ignored range")
	}
	return r.Body, nil
}
func (b bucket) remove(ctx context.Context, k string) error {
	_, e := b.client.DeleteObject(ctx, &s3.DeleteObjectInput{Bucket: b.name, Key: &k})
	return e
}
func (b bucket) start(ctx context.Context, k, mime string) (string, error) {
	r, e := b.client.CreateMultipartUpload(ctx, &s3.CreateMultipartUploadInput{CacheControl: aws.String("private, no-store"), Bucket: b.name, Key: &k, ContentType: &mime})
	if e != nil {
		return "", e
	}
	if aws.ToString(r.UploadId) == "" {
		return "", errors.New("missing multipart id")
	}
	return *r.UploadId, nil
}
func (b bucket) publish(ctx context.Context, m *manifest) error {
	_, e := b.client.CopyObject(ctx, &s3.CopyObjectInput{CopySource: aws.String(m.Bucket + "/" + m.Key), Bucket: &m.PublicBucket, Key: aws.String(m.publicKey()), ContentType: &m.MediaType, CacheControl: aws.String("public, max-age=86400"), MetadataDirective: types.MetadataDirectiveReplace})
	return e
}
func (b bucket) unpublish(ctx context.Context, m *manifest) error {
	b.name = &m.PublicBucket
	return b.remove(ctx, m.publicKey())
}
func (b bucket) list(ctx context.Context, k, id string) ([]receipt, error) {
	p := s3.NewListPartsPaginator(b.client, &s3.ListPartsInput{Bucket: b.name, Key: &k, UploadId: &id})
	var parts []receipt
	for p.HasMorePages() {
		r, e := p.NextPage(ctx)
		if e != nil {
			return nil, objectError(e)
		}
		for _, v := range r.Parts {
			parts = append(parts, receipt{Number: aws.ToInt32(v.PartNumber), Size: aws.ToInt64(v.Size), ETag: aws.ToString(v.ETag)})
		}
	}
	return parts, nil
}
func (b bucket) finish(ctx context.Context, k, id string, parts []receipt) error {
	list := make([]types.CompletedPart, 0, len(parts))
	for _, p := range parts {
		list = append(list, types.CompletedPart{PartNumber: aws.Int32(p.Number), ETag: aws.String(p.ETag)})
	}
	_, e := b.client.CompleteMultipartUpload(ctx, &s3.CompleteMultipartUploadInput{Bucket: b.name, Key: &k, UploadId: &id, MultipartUpload: &types.CompletedMultipartUpload{Parts: list}})
	return e
}
func (b bucket) abort(ctx context.Context, k, id string) error {
	_, e := b.client.AbortMultipartUpload(ctx, &s3.AbortMultipartUploadInput{Bucket: b.name, Key: &k, UploadId: &id})
	if errors.Is(objectError(e), absent) {
		return nil
	}
	return e
}
