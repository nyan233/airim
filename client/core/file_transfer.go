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
	"net/netip"
	"net/url"
	"runtime"
	"strings"
	"sync"
	"sync/atomic"
	"time"

	"github.com/nyan233/airim/client/internal/filetransfer"
	clientpb "github.com/nyan233/airim/client/pb"
	media "github.com/nyan233/airim/client/pb/media"
	"google.golang.org/protobuf/proto"
)

// Runtime.mu guards the upload registry. Downloads still use Runtime.operation.
type fileTransfers struct {
	uploads   map[string]*outgoing
	downloads map[string]*incoming
}
type outgoing struct {
	mu          sync.Mutex
	ctx         context.Context
	cancel      context.CancelFunc
	resource    string
	deadline    int64
	total       int64
	transferred atomic.Int64
	confirmed   int64
	grant       *media.UploadResponse
	request     *media.BeginUploadRequest
	buffer      []byte
	next        int64
	part        int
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

var errGrantExpired = errors.New("文件访问授权已过期")

func (r *Runtime) storageOrigin(gateway *url.URL) string {
	origin := r.objectOrigin
	if origin == "" && gateway != nil {
		if suffix, ok := strings.CutPrefix(gateway.Host, "im."); ok {
			origin = "https://objects." + suffix
		} else if ip, err := netip.ParseAddr(gateway.Hostname()); err == nil && ip.Is4() && ip.IsPrivate() && gateway.Scheme == "https" && (gateway.Port() == "" || gateway.Port() == "443") {
			origin = "https://" + ip.String() + ":9443"
		}
	}
	return origin
}

func (r *Runtime) objectRequest(ctx context.Context, method, link string, data []byte) (*http.Request, error) {
	u, e := url.Parse(link)
	if e != nil || u.User != nil || u.Hostname() == "" || u.Fragment != "" || len(link) > 8192 {
		return nil, errors.New("文件地址无效")
	}
	gateway, _ := url.Parse(r.endpoint)
	origin := r.storageOrigin(gateway)
	local := func(host string) bool { return host == "127.0.0.1" || host == "localhost" || host == "::1" }
	dev := gateway != nil && local(gateway.Hostname()) && local(u.Hostname()) && gateway.Scheme == "http" && u.Scheme == "http"
	if (!dev && (origin == "" || u.Scheme != "https")) || (origin != "" && origin != u.Scheme+"://"+u.Host) {
		return nil, errors.New("文件服务域名不匹配")
	}
	q := u.Query()
	if q.Get("X-Amz-Signature") == "" || q.Get("X-Amz-Algorithm") != "AWS4-HMAC-SHA256" || method == "PUT" && (q.Get("uploadId") == "" || q.Get("partNumber") == "") {
		return nil, errors.New("文件授权无效")
	}
	req, e := http.NewRequestWithContext(ctx, method, link, bytes.NewReader(data))
	if e != nil {
		return nil, errors.New("文件地址无效")
	}
	if runtime.GOOS == "js" {
		req.Header.Set("js.fetch:credentials", "omit")
		req.Header.Set("js.fetch:redirect", "error")
	}
	return req, nil
}

func (r *Runtime) putFilePart(ctx context.Context, link string, data []byte) (string, error) {
	return r.putPart(ctx, link, data, nil)
}

func (r *Runtime) putPart(ctx context.Context, link string, data []byte, progress *atomic.Int64) (string, error) {
	req, e := r.objectRequest(ctx, "PUT", link, data)
	if e != nil {
		return "", e
	}
	if progress != nil {
		req.Body = &partReader{ReadCloser: req.Body, progress: progress, offset: progress.Load()}
	}
	req.Header.Set("Content-Type", "application/octet-stream")
	resp, e := r.fileHTTP().Do(req)
	if e != nil {
		return "", errors.New("上传中断，请重试")
	}
	defer resp.Body.Close()
	if resp.StatusCode == 403 {
		return "", errGrantExpired
	}
	tag := resp.Header.Get("ETag")
	if resp.StatusCode != http.StatusOK || tag == "" {
		return "", fmt.Errorf("上传失败（HTTP %d）", resp.StatusCode)
	}
	return tag, nil
}

type partReader struct {
	io.ReadCloser
	progress *atomic.Int64
	offset   int64
}

func (p *partReader) Read(b []byte) (int, error) {
	n, err := p.ReadCloser.Read(b)
	p.offset += int64(n)
	p.progress.Store(p.offset)
	return n, err
}

// ControlUpload can interrupt a PUT even while the part's worker is blocked.
// No credentials, keys or signed storage URLs leave the runtime.
func (r *Runtime) ControlUpload(req *clientpb.UploadControl) (*clientpb.UploadProgress, error) {
	r.mu.Lock()
	defer r.mu.Unlock()
	if req.GetSessionToken() == "" || req.SessionToken != r.state.GetSession().GetSessionToken() {
		return nil, ErrNoSession
	}
	o := r.transfers.uploads[req.RequestId]
	if o == nil {
		return &clientpb.UploadProgress{}, nil
	}
	if req.Cancel {
		o.cancel()
		delete(r.transfers.uploads, req.RequestId)
	}
	return &clientpb.UploadProgress{TransferredBytes: o.transferred.Load(), TotalBytes: o.total}, nil
}

// Each task owns its ordered frames. Hold the registry lock only long enough to
// validate the login and claim a task; neither network nor crypto needs r.op.
func (r *Runtime) claimUpload(request proto.Message, route string) (*outgoing, error) {
	r.mu.Lock()
	defer r.mu.Unlock()
	if r.ctx.Err() != nil {
		return nil, ErrClosed
	}
	token, err := sessionToken(r.state)
	if err != nil {
		return nil, err
	}
	if request == nil || !request.ProtoReflect().IsValid() {
		return nil, errors.New("invalid upload")
	}
	t := &r.transfers
	var resource, given string
	switch b := request.(type) {
	case *media.BeginUploadRequest:
		if route != "media/PreUpload" || b.RequestId == "" {
			return nil, errors.New("invalid upload")
		}
		if b.SessionToken != "" && b.SessionToken != token {
			return nil, ErrNoSession
		}
		if t.uploads == nil {
			t.uploads = make(map[string]*outgoing)
		}
		var oldest *outgoing
		for _, o := range t.uploads {
			if !o.mu.TryLock() {
				continue
			}
			o.mu.Unlock()
			if o.deadline <= time.Now().Unix() || o.request.RequestId == b.RequestId {
				o.cancel()
				delete(t.uploads, o.request.RequestId)
			} else if oldest == nil || o.deadline < oldest.deadline {
				oldest = o
			}
		}
		if t.uploads[b.RequestId] != nil {
			return nil, errors.New("upload already running")
		}
		if len(t.uploads) >= 16 {
			if oldest == nil {
				return nil, errors.New("too many uploads")
			}
			oldest.cancel()
			delete(t.uploads, oldest.request.RequestId)
		}
		req := proto.CloneOf(b)
		req.SessionToken = token
		ctx, cancel := context.WithCancel(r.ctx)
		o := &outgoing{ctx: ctx, cancel: cancel, request: req}
		o.mu.Lock()
		t.uploads[b.RequestId] = o
		r.worker.Add(1)
		return o, nil
	case *media.UploadChunkRequest:
		if route != "media/UploadChunk" {
			return nil, errors.New("invalid frame")
		}
		resource, given = b.ResourceId, b.SessionToken
	case *media.CompleteUploadRequest:
		if route != "media/CompleteUpload" {
			return nil, errors.New("invalid upload completion")
		}
		resource, given = b.ResourceId, b.SessionToken
	default:
		return nil, errors.New("invalid upload request")
	}
	if given != "" && given != token {
		return nil, ErrNoSession
	}
	for _, o := range t.uploads {
		if resource != "" && resource == o.resource && o.mu.TryLock() {
			r.worker.Add(1)
			return o, nil
		}
	}
	return nil, errors.New("请重新获取上传进度")
}

func (r *Runtime) invokeUpload(ctx context.Context, request proto.Message, route string) (response proto.Message, err error) {
	o, err := r.claimUpload(request, route)
	if err != nil {
		return nil, err
	}
	defer r.worker.Done()
	defer o.mu.Unlock()
	ctx, cancel := context.WithCancel(ctx)
	defer cancel()
	stop := context.AfterFunc(o.ctx, cancel)
	defer stop()
	defer func() {
		r.mu.Lock()
		defer r.mu.Unlock()
		if r.transfers.uploads[o.request.RequestId] != o || o.ctx.Err() != nil {
			response, err = nil, context.Canceled
			return
		}
		if (route == "media/PreUpload" && (err != nil || o.grant == nil)) || (route == "media/CompleteUpload" && err == nil) {
			delete(r.transfers.uploads, o.request.RequestId)
			o.cancel()
		}
	}()
	switch b := request.(type) {
	case *media.BeginUploadRequest:
		g, e := invoke[*media.UploadResponse](ctx, r, route, o.request)
		if e != nil {
			return nil, e
		}
		if !validGrant(o.request, g) {
			return nil, errors.New("invalid upload grant")
		}
		a := g.Asset
		if !a.Ready {
			if len(g.Parts) == 0 {
				return nil, errors.New("文件仍在处理中，请重试")
			}
			o.grant = g
			for o.part < len(g.Parts) && g.Parts[o.part].Uploaded {
				size := g.Parts[o.part].Size
				o.confirmed += size
				o.next += (size + filetransfer.CipherChunk - 1) / filetransfer.CipherChunk
				o.part++
			}
			o.transferred.Store(o.confirmed)
			r.mu.Lock()
			o.resource, o.deadline = a.ResourceId, g.UploadDeadline
			for _, p := range g.Parts {
				o.total += p.Size
			}
			r.mu.Unlock()
		}
		return &media.UploadResponse{Asset: proto.CloneOf(a), NextChunk: o.next, UploadId: g.UploadId, UploadDeadline: g.UploadDeadline, ExpiresAt: g.ExpiresAt}, nil
	case *media.UploadChunkRequest:
		if b.Index != o.next || o.part >= len(o.grant.Parts) {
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
			o.transferred.Store(o.confirmed)
			if !p.Uploaded {
				etag, e := r.putPart(ctx, p.UploadUrl, append(o.buffer, data...), &o.transferred)
				if errors.Is(e, errGrantExpired) {
					o.grant.ExpiresAt = 0
				}
				if e != nil {
					return nil, e
				}
				p.Etag = etag
				p.Uploaded = true
			}
			o.confirmed += p.Size
			o.transferred.Store(o.confirmed)
			o.buffer = nil
			o.part++
		} else {
			o.buffer = append(o.buffer, data...)
		}
		o.next++
		return &media.UploadResponse{Asset: proto.CloneOf(a), NextChunk: o.next}, nil
	case *media.CompleteUploadRequest:
		if o.part != len(o.grant.Parts) {
			return nil, errors.New("文件尚未上传完成")
		}
		done := &media.CompleteUploadRequest{SessionToken: o.request.SessionToken, ResourceId: o.resource, UploadId: o.grant.UploadId}
		for _, p := range o.grant.Parts {
			done.Etags = append(done.Etags, p.Etag)
		}
		return r.gateway.Invoke(ctx, done, route)
	}
	return nil, errors.New("invalid upload")
}

func (r *Runtime) invokeTransfer(ctx context.Context, req proto.Message, route string, owner int64) (proto.Message, error) {
	if !strings.HasPrefix(route, "media/") {
		return r.gateway.Invoke(ctx, req, route)
	}
	t := &r.transfers
	if t.downloads == nil {
		t.downloads = make(map[string]*incoming)
	}
	switch route {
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
			v.Asset = proto.CloneOf(v.Asset)
			v.Asset.FileUrl, v.Asset.DecryptKey, v.Asset.Encryption = "", nil, nil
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
		var data []byte
		e := errGrantExpired
		if d.file.ExpiresAt > time.Now().Unix() {
			data, e = r.fetchFrame(ctx, d.file, b.Index)
		}
		if errors.Is(e, errGrantExpired) {
			res, err := invoke[*media.AssetResponse](ctx, r, "media/Get", d.request)
			if err != nil {
				return nil, err
			}
			f := res.GetAsset()
			if !f.GetReady() || f.ResourceId != d.file.ResourceId || f.FileId != d.file.FileId || f.FileSha256 != d.file.FileSha256 || f.Size != d.file.Size || f.Mode != d.file.Mode || f.ChunkSize != d.file.ChunkSize || !bytes.Equal(f.DecryptKey, d.file.DecryptKey) || !proto.Equal(f.Encryption, d.file.Encryption) || f.ExpiresAt <= time.Now().Unix() {
				return nil, errors.New("文件授权已变更")
			}
			d.file = f
			data, e = r.fetchFrame(ctx, f, b.Index)
		}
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
	if a.Size <= 0 || a.Size > filetransfer.MaxSize || i < 0 || i > filetransfer.MaxSize/filetransfer.PlainChunk {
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
	req, e := r.objectRequest(ctx, "GET", a.FileUrl, nil)
	if e != nil {
		return nil, e
	}
	req.Header.Set("Range", fmt.Sprintf("bytes=%d-%d", start, end-1))
	resp, e := r.fileHTTP().Do(req)
	if e != nil {
		return nil, errors.New("文件下载失败")
	}
	defer resp.Body.Close()
	if resp.StatusCode == 403 || resp.StatusCode == 401 {
		return nil, errGrantExpired
	}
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
