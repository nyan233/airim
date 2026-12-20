package main

import (
	"context"
	"crypto/cipher"
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"errors"
	"fmt"
	"mime"
	"net/url"
	"regexp"
	"strings"
	"sync"
	"sync/atomic"
	"time"

	"github.com/nyan233/airim/infra/config"
	"github.com/nyan233/airim/infra/filetransfer"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/storage/client/pb"
)

const (
	uploadLifetime = 15 * time.Minute
	taskLifetime   = 24 * time.Hour
	sweepInterval  = 6 * time.Hour
	partSize       = 6 << 20
	smallSize      = 192 << 10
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
	uploadsInFlight          atomic.Int64
	uploadBytes              atomic.Uint64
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
func randomID() string       { var b [16]byte; rand.Read(b[:]); return hex.EncodeToString(b[:]) }
func digest(b []byte) string { d := sha256.Sum256(b); return hex.EncodeToString(d[:]) }

func newServer(repo repository, base, apply, admin string, env cipher.AEAD) (*Server, error) {
	u, e := url.Parse(base)
	if e != nil || u.Hostname() == "" || (u.Scheme != "http" && u.Scheme != "https") || u.User != nil || u.RawQuery != "" || u.ForceQuery || u.Fragment != "" || u.RawPath != "" {
		return nil, errors.New("invalid AIRIM_STORAGE_PUBLIC_URL")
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
	case "im/file", "im/avatar", "im/cover":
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
	if r.SmallParts {
		size = smallSize
	}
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
	if m.State == "deleted" || m.State == "expired" || m.State == "uploading" && s.now().Unix() >= m.Deadline && m.Pending == nil {
		return nil, reject(pb.ErrorCode_STORAGE_EXPIRED, "upload expired")
	}
	result := &pb.ApplyUploadResponse{UploadId: m.ID, State: m.State, UploadDeadline: m.Deadline, ExpiresAt: min(s.now().Add(uploadLifetime).Unix(), m.Deadline)}
	if m.State != "uploading" || s.now().Unix() >= m.Deadline {
		return result, nil
	}
	for i := int32(1); i <= m.count(); i++ {
		u := s.publicURL.JoinPath("uploads", m.ID, fmt.Sprint(i))
		p := &pb.Part{Number: i, UploadUrl: u.String(), Size: m.length(i), Uploaded: m.receipt(i) != nil}
		if !p.Uploaded {
			p.Authorization = s.header(m, i, result.ExpiresAt)
		}
		result.Parts = append(result.Parts, p)
	}
	result.UploadUrl = result.Parts[0].UploadUrl
	return result, nil
}
func (s *Server) header(m *manifest, no int32, exp int64) string {
	secret := s.applySecret
	if m.Scope == "admin" {
		secret = s.adminSecret
	}
	mac := hmac.New(sha256.New, []byte(secret))
	fmt.Fprintf(mac, "airim/upload/PUT/%s/%s/%s/%d/%d", m.Scope, m.ID, m.Key, no, exp)
	return fmt.Sprintf("Bearer %d.%s", exp, base64.RawURLEncoding.EncodeToString(mac.Sum(nil)))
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
func (m *manifest) staged() bool { return m.PartSize == smallSize && m.count() > 1 }
func (m *manifest) partKey(n int32) string {
	if m.staged() {
		return fmt.Sprintf("%s/stage-%d", m.Key, n)
	}
	return m.Key
}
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
	if m.State == "assembling" || m.Pending != nil && m.NextCheck <= s.now().Unix() {
		if e = s.advance(ctx, m); e != nil && !errors.Is(e, errChanged) {
			return nil, e
		}
		m, e = s.lookup(ctx, r)
		if e != nil {
			return nil, e
		}
	}
	res := &pb.UploadResult{State: m.State, ExpectedBytes: m.Expected, UploadedBytes: m.Uploaded, UploadDeadline: m.Deadline}
	if m.State == "uploading" && s.now().Unix() >= m.Deadline {
		if m.Pending == nil {
			res.State = "expired"
		} else {
			res.State = "checking"
		}
	}
	if m.State == "confirmed" {
		res.FileUrl = s.publicURL.JoinPath(m.prefix(), m.ID+".file").String()
		if m.private() {
			key, err := filetransfer.Open(s.envelope, "download/"+m.ID, m.Download)
			if err != nil {
				return nil, err
			}
			res.DownloadKey = string(key)
		}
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
		m.Download = ""
		m.Digest = ""
		m.NextCheck = s.now().Unix()
		m.Cleanup = true
		if e = s.repo.save(ctx, m, ""); e != nil {
			return nil, e
		}
		s.stats.transitions.WithLabelValues(m.Scope, "deleted").Inc()
	}
	return &pb.UploadResult{State: m.State}, nil
}
