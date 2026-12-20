package main

import (
	"bytes"
	"context"
	"errors"
	"fmt"
	"io"

	"github.com/aws/aws-sdk-go-v2/aws"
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
	part(context.Context, string, string, int32, []byte) (string, error)
	list(context.Context, string, string) ([]receipt, error)
	finish(context.Context, string, string, []receipt) error
	abort(context.Context, string, string) error
}

type bucket struct {
	client *s3.Client
	name   *string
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
	r, e := b.client.CreateMultipartUpload(ctx, &s3.CreateMultipartUploadInput{Bucket: b.name, Key: &k, ContentType: &mime})
	if e != nil {
		return "", e
	}
	if aws.ToString(r.UploadId) == "" {
		return "", errors.New("missing multipart id")
	}
	return *r.UploadId, nil
}
func (b bucket) part(ctx context.Context, k, id string, no int32, d []byte) (string, error) {
	r, e := b.client.UploadPart(ctx, &s3.UploadPartInput{Bucket: b.name, Key: &k, UploadId: &id, PartNumber: &no, ContentLength: aws.Int64(int64(len(d))), Body: bytes.NewReader(d)})
	if e != nil {
		return "", e
	}
	if aws.ToString(r.ETag) == "" {
		return "", fmt.Errorf("missing part %d ETag", no)
	}
	return *r.ETag, nil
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
