package core

import (
	"bytes"
	"context"
	"crypto/sha256"
	"errors"
	"fmt"
	"hash"
	"io"
	"net/http"
	"strings"
	"time"

	"github.com/nyan233/airim/infra/filetransfer"
	media "github.com/nyan233/airim/service/media/client/pb"
	"google.golang.org/protobuf/proto"
)

// Runtime.operation serializes access. Host chunk callbacks stay unchanged,
// while the client combines encrypted frames into provider-sized PUTs.
type fileTransfers struct {
	owner     int64
	uploads   map[string]*outgoing
	downloads map[string]*incoming
}
type outgoing struct {
	grant   *media.UploadResponse
	request *media.BeginUploadRequest
	buffer  []byte
	next    int64
	part    int
}
type incoming struct {
	request *media.DownloadRequest
	file    *media.Asset
	next    int64
	hash    hash.Hash
}

func (r *Runtime) fileHTTP() *http.Client {
	return &http.Client{Transport: &r.network, Timeout: 90 * time.Second, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}
}
func (r *Runtime) putFilePart(ctx context.Context, link, header string, data []byte) error {
	u, e := avatarStorageURL(link)
	if e != nil || !strings.HasPrefix(header, "Bearer ") || !strings.Contains(u.Path, "/uploads/") {
		return errors.New("上传参数无效")
	}
	req, e := http.NewRequestWithContext(ctx, "PUT", link, bytes.NewReader(data))
	if e != nil {
		return e
	}
	req.Header.Set("Authorization", header)
	req.Header.Set("Content-Type", "application/octet-stream")
	resp, e := r.fileHTTP().Do(req)
	if e != nil {
		return errors.New("上传中断，请重试")
	}
	defer resp.Body.Close()
	if resp.StatusCode != 201 {
		return fmt.Errorf("上传失败（HTTP %d）", resp.StatusCode)
	}
	return nil
}
func (r *Runtime) invokeTransfer(ctx context.Context, req proto.Message, route string, owner int64) (proto.Message, error) {
	if !strings.HasPrefix(route, "media/") {
		return r.gateway.Invoke(ctx, req, route)
	}
	t := &r.transfers
	if t.owner != owner || t.uploads == nil {
		*t = fileTransfers{owner: owner, uploads: make(map[string]*outgoing), downloads: make(map[string]*incoming)}
	}
	switch route {
	case "media/PreUpload", "media/BeginUpload":
		b, ok := req.(*media.BeginUploadRequest)
		if !ok {
			return nil, errors.New("invalid media request")
		}
		g, e := invoke[*media.UploadResponse](ctx, r, "media/PreUpload", b)
		if e != nil {
			return nil, e
		}
		a := g.GetAsset()
		if !validGrant(b, g) {
			return nil, errors.New("invalid upload grant")
		}
		next := g.NextChunk
		if a.Ready {
			delete(t.uploads, a.ResourceId)
		} else {
			if len(g.Parts) == 0 {
				return nil, errors.New("文件仍在处理中，请重试")
			}
			for id, o := range t.uploads {
				if time.Now().Unix() >= o.grant.UploadDeadline {
					delete(t.uploads, id)
				}
			}
			if len(t.uploads) >= 16 && t.uploads[a.ResourceId] == nil {
				// Evict an old cancelled host operation. PreUpload can resume it
				// from the last part committed by storage.
				var oldest string
				for id, pending := range t.uploads {
					if oldest == "" || pending.grant.UploadDeadline < t.uploads[oldest].grant.UploadDeadline {
						oldest = id
					}
				}
				delete(t.uploads, oldest)
			}
			o := &outgoing{grant: g, request: proto.CloneOf(b)}
			for o.part < len(g.Parts) && g.Parts[o.part].Uploaded {
				o.next += (g.Parts[o.part].Size + filetransfer.CipherChunk - 1) / filetransfer.CipherChunk
				o.part++
			}
			next = o.next
			t.uploads[a.ResourceId] = o
		}
		// The Runtime owns transfer credentials. Hosts get IDs, deadlines and
		// the first frame not covered by a durable part receipt.
		return &media.UploadResponse{Asset: proto.CloneOf(a), NextChunk: next, UploadId: g.UploadId, UploadDeadline: g.UploadDeadline, ExpiresAt: g.ExpiresAt}, nil
	case "media/UploadChunk":
		b, ok := req.(*media.UploadChunkRequest)
		if !ok {
			return nil, errors.New("invalid chunk")
		}
		o := t.uploads[b.ResourceId]
		if o == nil || b.Index != o.next || o.part >= len(o.grant.Parts) || o.request.SessionToken != b.SessionToken {
			return nil, errors.New("请重新获取上传进度")
		}
		if time.Now().Unix() >= o.grant.ExpiresAt {
			g, e := invoke[*media.UploadResponse](ctx, r, "media/PreUpload", o.request)
			if e != nil {
				return nil, e
			}
			if !validGrant(o.request, g) || g.UploadId != o.grant.UploadId || g.Asset.ResourceId != b.ResourceId || g.UploadDeadline != o.grant.UploadDeadline || !bytes.Equal(g.AesKey, o.grant.AesKey) || !proto.Equal(g.Encryption, o.grant.Encryption) || len(g.Parts) != len(o.grant.Parts) {
				return nil, errors.New("上传任务已变化")
			}
			o.grant = g
		}
		p := o.grant.Parts[o.part]
		data := b.Data
		a := o.grant.Asset
		if int64(len(data)) != min(a.ChunkSize, a.Size-b.Index*a.ChunkSize) || len(data) == 0 {
			return nil, errors.New("invalid frame")
		}
		if a.Mode == media.Mode_MODE_SERVER_ENCRYPTED {
			k := filetransfer.Key{Key: o.grant.AesKey, Prefix: o.grant.Encryption.GetNoncePrefix(), Context: o.grant.Encryption.GetContextId()}
			enc, e := k.Transform(a.Size, uint32(b.Index), data, false)
			if e != nil {
				return nil, e
			}
			data = enc
		}
		size := int64(len(o.buffer) + len(data))
		if size > p.Size || p.Size > 6<<20 {
			return nil, errors.New("invalid part size")
		}
		if size == p.Size {
			if !p.Uploaded {
				if e := r.putFilePart(ctx, p.UploadUrl, p.Authorization, append(o.buffer, data...)); e != nil {
					return nil, e
				}
			}
			o.buffer = nil
			o.part++
		} else {
			o.buffer = append(o.buffer, data...)
		}
		o.next++
		return &media.UploadResponse{Asset: proto.CloneOf(a), NextChunk: o.next}, nil
	case "media/CompleteUpload":
		res, e := r.gateway.Invoke(ctx, req, route)
		if e == nil {
			if b, ok := req.(*media.CompleteUploadRequest); ok {
				delete(t.uploads, b.ResourceId)
			}
		}
		return res, e
	case "media/Get":
		res, e := r.gateway.Invoke(ctx, req, route)
		if e != nil {
			return nil, e
		}
		resource := req.(*media.DownloadRequest)
		delete(t.downloads, resource.ResourceId)
		if v, ok := res.(*media.AssetResponse); ok && v.GetAsset().GetReady() {
			if v.Asset.ResourceId != resource.ResourceId || (v.Asset.FileId != "" && v.Asset.FileId != resource.ResourceId) {
				return nil, errors.New("invalid download identity")
			}
			if len(t.downloads) >= 32 {
				for id := range t.downloads {
					delete(t.downloads, id)
					break
				}
			}
			t.downloads[resource.ResourceId] = &incoming{request: proto.CloneOf(resource), file: proto.CloneOf(v.Asset), hash: sha256.New()}
		}
		return res, nil
	case "media/DownloadChunk":
		b, ok := req.(*media.DownloadChunkRequest)
		if !ok || b.Resource == nil || b.Index < 0 {
			return nil, errors.New("invalid download")
		}
		resource := proto.CloneOf(b.Resource)
		if b.SessionToken != "" {
			resource.SessionToken = b.SessionToken
		}
		if active := t.downloads[resource.ResourceId]; active == nil || !proto.Equal(active.request, resource) {
			if _, e := r.invokeTransfer(ctx, resource, "media/Get", owner); e != nil {
				return nil, e
			}
		}
		d := t.downloads[resource.ResourceId]
		if d == nil || d.file.ResourceId != resource.ResourceId {
			return nil, errors.New("file unavailable")
		}
		data, e := r.fetchFrame(ctx, d.file, b.Index)
		if e != nil {
			return nil, e
		}
		if b.Index == 0 {
			d.next = 0
			d.hash.Reset()
		}
		if b.Index == d.next {
			d.hash.Write(data)
			d.next++
			if d.next*d.file.ChunkSize >= d.file.Size {
				delete(t.downloads, resource.ResourceId)
				if fmt.Sprintf("%x", d.hash.Sum(nil)) != d.file.FileSha256 {
					return nil, errors.New("文件摘要不匹配")
				}
			}
		}
		return &media.ChunkResponse{Data: data}, nil
	}
	return r.gateway.Invoke(ctx, req, route)
}

func validGrant(b *media.BeginUploadRequest, g *media.UploadResponse) bool {
	a := g.GetAsset()
	if a.GetResourceId() == "" || (a.FileId != "" && a.FileId != a.ResourceId) || a.Size != b.Size || a.Size <= 0 || a.Size > filetransfer.MaxSize || a.Mode != b.Mode || g.UploadId == "" {
		return false
	}
	size := a.Size
	switch a.Mode {
	case media.Mode_MODE_SERVER_ENCRYPTED:
		if a.ChunkSize != filetransfer.PlainChunk {
			return false
		}
		size = filetransfer.CipherSize(size)
		if !a.Ready && (len(g.AesKey) != 32 || g.Encryption.GetVersion() != 1 || g.Encryption.GetPlaintextChunkSize() != filetransfer.PlainChunk || len(g.Encryption.GetNoncePrefix()) != 8 || len(g.Encryption.GetContextId()) != 16) {
			return false
		}
	case media.Mode_MODE_CLIENT_ENCRYPTED:
		if a.ChunkSize != filetransfer.CipherChunk || len(g.AesKey) > 0 || g.Encryption != nil {
			return false
		}
	default:
		return false
	}
	if a.Ready {
		return b.FileSha256 == "" || strings.EqualFold(b.FileSha256, a.FileSha256)
	}
	if g.UploadDeadline <= 0 || g.ExpiresAt <= 0 || g.ExpiresAt > g.UploadDeadline {
		return false
	}
	for i, p := range g.Parts {
		if p.GetNumber() != int32(i+1) || p.Size <= 0 || p.Size != min(int64(6<<20), size) {
			return false
		}
		size -= p.Size
	}
	return size == 0
}

func (r *Runtime) fetchFrame(ctx context.Context, a *media.Asset, i int64) ([]byte, error) {
	if _, e := avatarStorageURL(a.FileUrl); e != nil {
		return nil, e
	}
	auth := a.DownloadAuth.GetHeaders()["Authorization"]
	if !strings.HasPrefix(auth, "Bearer ") || a.Size <= 0 || a.Size > filetransfer.MaxSize || i < 0 || i > filetransfer.MaxSize/filetransfer.PlainChunk {
		return nil, errors.New("invalid file grant")
	}
	size := a.Size
	if a.Mode == media.Mode_MODE_SERVER_ENCRYPTED {
		size = filetransfer.CipherSize(size)
	}
	start := i * filetransfer.CipherChunk
	end := min(start+filetransfer.CipherChunk, size)
	if start >= end {
		return nil, errors.New("invalid range")
	}
	req, e := http.NewRequestWithContext(ctx, "GET", a.FileUrl, nil)
	if e != nil {
		return nil, e
	}
	req.Header.Set("Authorization", auth)
	req.Header.Set("Range", fmt.Sprintf("bytes=%d-%d", start, end-1))
	resp, e := r.fileHTTP().Do(req)
	if e != nil {
		return nil, errors.New("文件下载失败")
	}
	defer resp.Body.Close()
	if resp.StatusCode != 206 || resp.Header.Get("Content-Range") != fmt.Sprintf("bytes %d-%d/%d", start, end-1, size) {
		return nil, errors.New("文件分段无效")
	}
	b, e := io.ReadAll(io.LimitReader(resp.Body, end-start+1))
	if e != nil || int64(len(b)) != end-start {
		return nil, io.ErrUnexpectedEOF
	}
	if a.Mode == media.Mode_MODE_CLIENT_ENCRYPTED {
		return b, nil
	}
	k := filetransfer.Key{Key: a.DecryptKey, Prefix: a.Encryption.GetNoncePrefix(), Context: a.Encryption.GetContextId()}
	return k.Transform(a.Size, uint32(i), b, true)
}
