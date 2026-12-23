package main

import (
	"context"
	"errors"
	"os"
	"strings"
	"time"

	"github.com/aws/aws-sdk-go-v2/aws"
	awscredentials "github.com/aws/aws-sdk-go-v2/credentials"
	"github.com/aws/aws-sdk-go-v2/service/s3"
	"github.com/nyan233/airim/infra/filetransfer"
)

type signingIdentity struct{ access, secret string }

func publicBucket() string {
	if name := os.Getenv("AIRIM_STORAGE_PUBLIC_BUCKET"); name != "" {
		return name
	}
	return "airim-public"
}

func (s *Server) loadSigners() error {
	for name, identity := range map[string]*signingIdentity{"AIRIM_STORAGE_S3_READ": &s.read, "AIRIM_STORAGE_S3_WRITE": &s.write} {
		value, err := filetransfer.Secret(name)
		if err != nil {
			return err
		}
		access, secret, ok := strings.Cut(value, ":")
		if !ok || access == "" || secret == "" {
			return errors.New(name + " requires access_id:secret")
		}
		*identity = signingIdentity{access, secret}
	}
	if s.read.access == s.write.access || !label.MatchString(publicBucket()) {
		return invalidConfig
	}
	return nil
}

// Sign the actual destination. Changing the Host on a presigned request breaks SigV4.
func (s *Server) signer(m *manifest, internal, write bool) (*s3.PresignClient, error) {
	t, ok := s.snapshot().Value.Targets[m.Target]
	if !ok || t.Scope != m.Scope || t.Bucket != m.Bucket || t.Bucket == publicBucket() {
		return nil, invalidConfig
	}
	identity := s.read
	if write {
		identity = s.write
	}
	management, _, err := t.key(m.Target, s.envelope)
	if err != nil || identity.access == "" || identity.access == management {
		return nil, invalidConfig
	}
	endpoint := s.publicURL.String()
	if internal {
		endpoint = t.Endpoint
	}
	opts := s3.Options{Region: t.Region, Credentials: awscredentials.NewStaticCredentialsProvider(identity.access, identity.secret, ""),
		UsePathStyle:               !internal || t.Provider == "seaweedfs",
		RequestChecksumCalculation: aws.RequestChecksumCalculationWhenRequired,
		ResponseChecksumValidation: aws.ResponseChecksumValidationWhenRequired}
	if endpoint != "" {
		opts.BaseEndpoint = aws.String(endpoint)
	}
	return s3.NewPresignClient(s3.New(opts)), nil
}

func signPart(ctx context.Context, client *s3.PresignClient, m *manifest, n int32, ttl time.Duration) (string, error) {
	req, err := client.PresignUploadPart(ctx, &s3.UploadPartInput{Bucket: &m.Bucket, Key: &m.Key, UploadId: &m.Multipart, PartNumber: &n, ContentLength: aws.Int64(m.length(n))}, s3.WithPresignExpires(ttl))
	if err != nil {
		return "", err
	}
	return req.URL, nil
}

func signDownload(ctx context.Context, client *s3.PresignClient, m *manifest, ttl time.Duration) (string, error) {
	req, err := client.PresignGetObject(ctx, &s3.GetObjectInput{Bucket: &m.Bucket, Key: &m.Key}, s3.WithPresignExpires(ttl))
	if err != nil {
		return "", err
	}
	return req.URL, nil
}
