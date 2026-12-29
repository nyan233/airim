package main

import (
	"context"
	"crypto/cipher"
	"crypto/hmac"
	"crypto/rand"
	"encoding/hex"
	"errors"
	"mime"
	"net/url"
	"regexp"
	"strings"
	"sync"
	"time"

	"github.com/nyan233/airim/infra/config"
	"github.com/nyan233/airim/infra/filetransfer"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/storage/client/pb"
)

const (
	uploadLifetime = 15 * time.Minute
	taskLifetime   = 24 * time.Hour
	partSize       = 6 << 20
)

type Server struct {
	repo                     repository
	publicURL                *url.URL
	envelope                 cipher.AEAD
	applySecret, adminSecret string
	snapshot                 func() config.Snapshot[ObjectStorageConfig]
	connections              sync.Map
	now                      func() time.Time
	stats                    *storageMetrics
	read, write              signingIdentity
}

func rpcResult[T any, P interface {
	*T
	SetStatus(*pb.Status)
}](ctx context.Context, r P, err error) (P, error) {
	if err == nil {
		return r, nil
	}
	if errors.Is(err, errChanged) {
		err = reject(pb.ErrorCode_STORAGE_CONFLICT, "upload changed, retry")
	}
	r = new(T)
	r.SetStatus(rpc.PublicError(ctx, ServiceName, err).Status())
	return r, nil
}
func reject(code pb.ErrorCode, reason string) error {
	return &rpc.RemoteError{Source: ServiceName, Code: int32(code), Message: reason}
}
func randomID() string { var b [16]byte; rand.Read(b[:]); return hex.EncodeToString(b[:]) }

func newServer(repo repository, base, apply, admin string, env cipher.AEAD) (*Server, error) {
	u, e := url.Parse(base)
	if e != nil || u.Hostname() == "" || (u.Scheme != "http" && u.Scheme != "https") || u.User != nil || u.RawQuery != "" || u.ForceQuery || u.Fragment != "" || u.RawPath != "" || (u.Path != "" && u.Path != "/") || (u.Scheme == "http" && u.Hostname() != "127.0.0.1" && u.Hostname() != "localhost" && u.Hostname() != "::1") {
		return nil, errors.New("invalid AIRIM_STORAGE_S3_PUBLIC_URL")
	}
	u.Path = strings.TrimRight(u.Path, "/")
	if env == nil || apply == "" || admin == "" || apply == admin {
		return nil, errors.New("separate storage application and admin secrets required")
	}
	return &Server{repo: repo, publicURL: u, envelope: env, applySecret: apply, adminSecret: admin, now: time.Now, stats: newStorageMetrics()}, nil
}
func (s *Server) allowed(scope, credential string) bool {
	switch scope {
	case "im":
		return hmac.Equal([]byte(credential), []byte(s.applySecret))
	case "admin":
		return hmac.Equal([]byte(credential), []byte(s.adminSecret))
	}
	return false
}

var operation = regexp.MustCompile("^[a-zA-Z0-9._-]{8,150}$")

func (s *Server) ApplyUpload(ctx context.Context, r *pb.ApplyUploadRequest) (*pb.ApplyUploadResponse, error) {
	if !s.allowed(r.GetScope(), r.GetApplyToken()) {
		return nil, reject(pb.ErrorCode_STORAGE_FORBIDDEN, "invalid upload scope")
	}
	mimeType, _, e := mime.ParseMediaType(r.MediaType)
	if e != nil || len(mimeType) > 128 || !operation.MatchString(r.RequestId) || r.ExpectedBytes <= 0 || r.ExpectedBytes > filetransfer.CipherSize(filetransfer.MaxSize) {
		return nil, reject(pb.ErrorCode_STORAGE_INVALID, "invalid upload parameters")
	}
	switch r.Scope + "/" + r.Purpose {
	case "im/file", "im/avatar", "im/cover", "im/profile_background":
		if mimeType != "application/octet-stream" {
			return nil, reject(pb.ErrorCode_STORAGE_INVALID, "encrypted file required")
		}
	case "im/thumbnail":
		if mimeType != "image/jpeg" || r.ExpectedBytes > 1<<20 {
			return nil, reject(pb.ErrorCode_STORAGE_INVALID, "invalid thumbnail")
		}
	case "admin/public":
	default:
		return nil, reject(pb.ErrorCode_STORAGE_INVALID, "invalid purpose")
	}
	size := int64(partSize)
	op := r.Scope + "/" + r.RequestId
	m, e := s.repo.find(ctx, "", op)
	if e != nil {
		return nil, e
	}
	if m == nil {
		snap := s.snapshot()
		id := snap.Value.Routes[r.Scope]
		t, ok := snap.Value.Targets[id]
		if !ok || t.Scope != r.Scope {
			return nil, reject(pb.ErrorCode_STORAGE_UNAVAILABLE, "configure the storage route first")
		}
		now := s.now()
		m = &manifest{ID: randomID(), Request: r.RequestId, Scope: r.Scope, Purpose: r.Purpose, Target: id, Bucket: t.Bucket, Version: snap.Version,
			Key: r.Scope + "/" + randomID(), MediaType: mimeType, Expected: r.ExpectedBytes, PartSize: size, Created: now.Unix(), Deadline: now.Add(taskLifetime).Unix(), State: "uploading"}
		if !m.private() {
			m.PublicBucket = publicBucket()
		}
		if e = s.repo.create(ctx, m); e != nil {
			return nil, e
		}
		m, e = s.repo.find(ctx, "", op)
		if e != nil {
			return nil, e
		}
		if m == nil {
			return nil, errChanged
		}
	}
	if m.Expected != r.ExpectedBytes || m.MediaType != mimeType || m.Purpose != r.Purpose || m.PartSize != size {
		return nil, reject(pb.ErrorCode_STORAGE_CONFLICT, "upload metadata changed")
	}
	if m.State == "deleted" || m.State == "expired" || m.State == "uploading" && s.now().Unix() >= m.Deadline {
		return nil, reject(pb.ErrorCode_STORAGE_EXPIRED, "upload expired")
	}
	result := &pb.ApplyUploadResponse{UploadId: m.ID, State: m.State, UploadDeadline: m.Deadline, ExpiresAt: min(s.now().Add(uploadLifetime).Unix(), m.Deadline)}
	if m.State != "uploading" || s.now().Unix() >= m.Deadline {
		return result, nil
	}
	o, e := s.backend(m)
	if e != nil {
		return nil, e
	}
	if m.Multipart == "" {
		m.Multipart, e = o.start(ctx, m.Key, m.MediaType)
		if e != nil {
			return nil, e
		}
		if e = s.repo.save(ctx, m, ""); e != nil {
			cleanup, cancel := context.WithTimeout(context.WithoutCancel(ctx), 10*time.Second)
			defer cancel()
			_ = o.abort(cleanup, m.Key, m.Multipart)
			return nil, e
		}
	} else if e = loadParts(ctx, o, m); e != nil {
		return nil, e
	}
	signer, e := s.signer(m, r.Internal, true)
	if e != nil {
		return nil, e
	}
	for i := int32(1); i <= m.count(); i++ {
		p := &pb.Part{Number: i, Size: m.length(i)}
		if part := m.receipt(i); part != nil {
			p.Uploaded = true
			p.Etag = part.ETag
		} else {
			ttl := time.Duration(result.ExpiresAt-s.now().Unix()) * time.Second
			if ttl <= 0 {
				return nil, reject(pb.ErrorCode_STORAGE_EXPIRED, "upload expired")
			}
			p.UploadUrl, e = signPart(ctx, signer, m, i, ttl)
			if e != nil {
				return nil, e
			}
		}
		result.Parts = append(result.Parts, p)
	}
	return result, nil
}
func (m *manifest) private() bool { return m.Scope == "im" && m.Purpose != "thumbnail" }
func (m *manifest) prefix() string {
	if m.Purpose == "thumbnail" {
		return "thumb"
	}
	return m.Scope
}
func (m *manifest) count() int32 { return int32((m.Expected + m.PartSize - 1) / m.PartSize) }
func (m *manifest) length(n int32) int64 {
	if n < 1 || n > m.count() {
		return -1
	}
	return min(m.PartSize, m.Expected-int64(n-1)*m.PartSize)
}
func (m *manifest) receipt(n int32) *receipt {
	for i := range m.Parts {
		if m.Parts[i].Number == n {
			return &m.Parts[i]
		}
	}
	return nil
}
func (m *manifest) publicKey() string { return m.prefix() + "/" + m.ID + ".file" }
func (s *Server) lookup(ctx context.Context, r *pb.UploadRequest) (*manifest, error) {
	if !s.allowed(r.GetScope(), r.GetApplyToken()) {
		return nil, reject(pb.ErrorCode_STORAGE_FORBIDDEN, "invalid scope")
	}
	m, e := s.repo.find(ctx, r.UploadId, "")
	if e != nil {
		return nil, e
	}
	if m == nil || m.Scope != r.Scope {
		return nil, reject(pb.ErrorCode_STORAGE_NOT_FOUND, "unknown upload")
	}
	return m, nil
}
func (s *Server) ConfirmUpload(ctx context.Context, r *pb.UploadRequest) (*pb.UploadResult, error) {
	m, e := s.lookup(ctx, r)
	if e != nil {
		return nil, e
	}
	if m.State == "uploading" && s.now().Unix() < m.Deadline && m.Multipart != "" {
		o, err := s.backend(m)
		if err != nil {
			return nil, err
		}
		if err = loadParts(ctx, o, m); err != nil {
			return nil, err
		}
		if len(r.Etags) > 0 {
			if len(r.Etags) != int(m.count()) || len(m.Parts) != len(r.Etags) {
				return nil, reject(pb.ErrorCode_STORAGE_CONFLICT, "incomplete part receipts")
			}
			for i, p := range m.Parts {
				if !sameETag(p.ETag, r.Etags[i]) {
					return nil, reject(pb.ErrorCode_STORAGE_CONFLICT, "part etag mismatch")
				}
			}
		}
		if m.Uploaded == m.Expected {
			m.State = "assembling"
			m.NextCheck = s.now().Unix()
			if e = s.repo.save(ctx, m, ""); e != nil {
				return nil, e
			}
		}
	}
	if m.State == "assembling" || m.State == "uploading" && s.now().Unix() >= m.Deadline {
		if e = s.advance(ctx, m); e != nil && !errors.Is(e, errChanged) {
			return nil, e
		}
		m, e = s.lookup(ctx, r)
		if e != nil {
			return nil, e
		}
	}
	res := &pb.UploadResult{State: m.State, ExpectedBytes: m.Expected, UploadedBytes: m.Uploaded, UploadDeadline: m.Deadline}
	if m.State == "confirmed" && !m.private() {
		res.FileUrl = s.publicURL.JoinPath(m.PublicBucket, m.publicKey()).String()
	}
	return res, nil
}
func (s *Server) DeleteObject(ctx context.Context, r *pb.UploadRequest) (*pb.UploadResult, error) {
	m, e := s.lookup(ctx, r)
	if e != nil {
		return nil, e
	}
	if m.State != "deleted" && m.State != "expired" {
		if m.State != "confirmed" {
			return nil, reject(pb.ErrorCode_STORAGE_CONFLICT, "upload pending")
		}
		m.State = "deleted"
		m.NextCheck = s.now().Unix()
		m.Cleanup = true
		if e = s.repo.save(ctx, m, ""); e != nil {
			return nil, e
		}
		s.stats.transitions.WithLabelValues(m.Scope, "deleted").Inc()
	}
	return &pb.UploadResult{State: m.State}, nil
}

func (s *Server) PresignDownload(ctx context.Context, req *pb.UploadRequest) (*pb.DownloadResponse, error) {
	m, err := s.lookup(ctx, req)
	if err != nil {
		return nil, err
	}
	if m.State != "confirmed" || !m.private() {
		return nil, reject(pb.ErrorCode_STORAGE_NOT_FOUND, "file unavailable")
	}
	signer, err := s.signer(m, req.Internal, false)
	if err != nil {
		return nil, err
	}
	const ttl = time.Minute
	expires := s.now().Add(ttl).Unix()
	link, err := signDownload(ctx, signer, m, ttl)
	if err != nil {
		return nil, err
	}
	return &pb.DownloadResponse{Url: link, ExpiresAt: expires}, nil
}
