package media

import (
	"bytes"
	"context"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"image"
	_ "image/gif"
	"image/jpeg"
	_ "image/png"
	"io"
	"net/http"
	"net/url"
	"os"
	"strings"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/filetransfer"
	sp "github.com/nyan233/airim/infra/service/storage/client/pb"
	"github.com/nyan233/airim/service/media/client/model"
	"github.com/nyan233/airim/service/media/client/pb"
	_ "golang.org/x/image/webp"
)

var fileHTTP = &http.Client{Timeout: 90 * time.Second, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}

func transfer(ctx context.Context, method, link, auth, span string, data []byte) (*http.Response, error) {
	req, err := http.NewRequestWithContext(ctx, method, link, bytes.NewReader(data))
	if err != nil {
		return nil, err
	}
	if internal := os.Getenv("AIRIM_STORAGE_INTERNAL_URL"); internal != "" {
		base, e := url.Parse(internal)
		if e != nil || base.Host == "" {
			return nil, errors.New("invalid internal storage URL")
		}
		req.Host = req.URL.Host
		req.URL.Scheme = base.Scheme
		req.URL.Host = base.Host
	}
	req.Header.Set("Authorization", auth)
	if span != "" {
		req.Header.Set("Range", span)
	}
	resp, err := fileHTTP.Do(req)
	if err != nil {
		return nil, reject(pb.ErrorCode_MEDIA_UNAVAILABLE, "file entry unavailable")
	}
	if resp.StatusCode < 200 || resp.StatusCode > 299 || span != "" && resp.StatusCode != 206 {
		resp.Body.Close()
		return nil, reject(pb.ErrorCode_MEDIA_UNAVAILABLE, "file transfer failed")
	}
	return resp, nil
}
func putPart(ctx context.Context, p *sp.Part, data []byte) error {
	if p.Size != int64(len(data)) {
		return errors.New("invalid part length")
	}
	resp, e := transfer(ctx, "PUT", p.UploadUrl, p.Authorization, "", data)
	if e != nil {
		return e
	}
	return resp.Body.Close()
}
func (s *Server) auth(r *model.Asset) (string, error) {
	if s.cipher == nil {
		return "", reject(pb.ErrorCode_MEDIA_UNAVAILABLE, "media key unavailable")
	}
	key, e := filetransfer.Open(s.cipher, "auth/"+r.Id, r.SealedAuth)
	if e != nil {
		return "", e
	}
	return "Bearer " + string(key), nil
}
func (s *Server) privateView(r *model.Asset) (*pb.AssetResponse, error) {
	auth, e := s.auth(r)
	if e != nil {
		return nil, e
	}
	a := assetView(r)
	a.DownloadAuth = &pb.DownloadAuth{Headers: map[string]string{"Authorization": auth}}
	if r.SealedKey != "" {
		k, e := s.key(r)
		if e != nil {
			return nil, e
		}
		a.DecryptKey = k.Key
		a.Encryption = params(k)
	}
	return &pb.AssetResponse{Asset: a}, nil
}
func (s *Server) readChunk(ctx context.Context, row *model.Asset, i int64) ([]byte, error) {
	auth, e := s.auth(row)
	if e != nil {
		return nil, e
	}
	start := i * chunkSize
	end := min(expected(row), start+chunkSize)
	resp, e := transfer(ctx, "GET", row.FileUrl, auth, fmt.Sprintf("bytes=%d-%d", start, end-1), nil)
	if e != nil {
		return nil, e
	}
	defer resp.Body.Close()
	b, e := io.ReadAll(io.LimitReader(resp.Body, end-start+1))
	if e != nil || int64(len(b)) != end-start {
		return nil, reject(pb.ErrorCode_MEDIA_UNAVAILABLE, "short read")
	}
	if row.SealedKey == "" {
		return b, nil
	}
	k, e := s.key(row)
	if e != nil {
		return nil, e
	}
	return k.Transform(row.Size, uint32(i), b, true)
}
func terminal(r *model.Asset) error {
	switch r.State {
	case "expired":
		return reject(pb.ErrorCode_MEDIA_EXPIRED, "upload expired")
	case "rejected", "deleted":
		return reject(pb.ErrorCode_MEDIA_REJECTED, "file rejected")
	}
	return nil
}

func (s *Server) verify(ctx context.Context, row *model.Asset) (*model.Asset, error) {
	return s.verifyFile(ctx, row, 0)
}

// A foreground confirmation and the MQ worker often see the same upload.
// Let the winner finish, without downloading an entire file on every replica.
func (s *Server) awaitVerification(ctx context.Context, id string) (*model.Asset, error) {
	deadline := time.NewTimer(2 * time.Second)
	defer deadline.Stop()
	tick := time.NewTicker(100 * time.Millisecond)
	defer tick.Stop()
	for {
		row, err := findAsset(ctx, s.db, id)
		if err != nil || row.Ready {
			return row, err
		}
		if err = terminal(row); err != nil {
			return nil, err
		}
		select {
		case <-ctx.Done():
			return nil, ctx.Err()
		case <-deadline.C:
			return nil, reject(pb.ErrorCode_MEDIA_CONFLICT, "file processing")
		case <-tick.C:
		}
	}
}

// A nonzero lease is supplied only by the recovery worker after it claimed
// an interrupted verification. New confirmations must claim the row here.
func (s *Server) verifyFile(ctx context.Context, row *model.Asset, lease int64) (*model.Asset, error) {
	if row.Ready {
		return row, nil
	}
	if e := terminal(row); e != nil {
		return nil, e
	}
	if row.UploadId == "" {
		return nil, reject(pb.ErrorCode_MEDIA_CONFLICT, "upload not allocated")
	}
	if row.State == "verifying" && lease == 0 {
		return s.awaitVerification(ctx, row.Id)
	}
	request := &sp.UploadRequest{UploadId: row.UploadId, Scope: "im", ApplyToken: s.applyToken}
	out, e := s.storage.ConfirmUpload(ctx, request)
	if e != nil {
		return nil, e
	}
	switch out.State {
	case "expired", "deleted":
		_, e = s.db.Update(ctx, row, db.Set{"state": out.State, "next_check_at": int64(0), "sealed_key": ""}, eq("id", row.Id), eq("owner_id", row.OwnerId), eq("ready", false))
		if e != nil {
			return nil, e
		}
		row.State = out.State
		return nil, terminal(row)
	case "confirmed":
		if out.UploadedBytes != expected(row) || out.DownloadKey == "" || out.FileUrl == "" || s.cipher == nil {
			return nil, reject(pb.ErrorCode_MEDIA_UNAVAILABLE, "invalid confirmation")
		}
	default:
		return nil, reject(pb.ErrorCode_MEDIA_CONFLICT, "file processing")
	}
	// Put verification on a durable retry schedule before reading the object.
	if lease == 0 {
		lease = time.Now().Add(2 * time.Minute).Unix()
		claim, err := s.db.Update(ctx, row, db.Set{"state": "verifying", "next_check_at": lease},
			eq("id", row.Id), eq("owner_id", row.OwnerId), eq("ready", false), eq("state", "uploading"))
		if err != nil {
			return nil, err
		}
		if claim.RowsAffected != 1 {
			return s.awaitVerification(ctx, row.Id)
		}
	}
	row.FileUrl = out.FileUrl
	row.SealedAuth = filetransfer.Seal(s.cipher, "auth/"+row.Id, []byte(out.DownloadKey))
	thumb, e := s.inspect(ctx, row, out.DownloadKey)
	if e != nil {
		if !errors.Is(e, badFile) {
			return nil, e
		}
		changed, err := s.db.Update(ctx, row, db.Set{"state": "rejected", "sealed_key": "", "next_check_at": time.Now().Unix()}, eq("id", row.Id), eq("owner_id", row.OwnerId), eq("state", "verifying"), eq("next_check_at", lease), eq("ready", false))
		if err != nil {
			return nil, err
		}
		if changed.RowsAffected == 1 {
			s.removeRejected(ctx, row)
		}
		return nil, reject(pb.ErrorCode_MEDIA_REJECTED, "invalid file content")
	}
	if len(thumb) > 0 {
		row.ThumbnailUrl, e = s.thumbnail(ctx, row.Id, thumb)
		if e != nil {
			return nil, e
		}
	}
	row.NextChunk = (expected(row) + chunkSize - 1) / chunkSize
	row.State = "ready"
	row.Ready = true
	result, e := s.db.Update(ctx, row, db.Set{"file_url": row.FileUrl, "sealed_auth": row.SealedAuth, "ready": true, "state": "ready", "next_check_at": int64(0),
		"next_chunk": row.NextChunk, "file_sha256": row.FileSha256, "width": row.Width, "height": row.Height, "duration": row.Duration, "thumbnail_url": row.ThumbnailUrl},
		eq("id", row.Id), eq("owner_id", row.OwnerId), eq("upload_id", row.UploadId), eq("state", "verifying"), eq("next_check_at", lease), eq("ready", false))
	if e != nil {
		return nil, e
	}
	if result.RowsAffected != 1 {
		row, e = findAsset(ctx, s.db, row.Id)
		if e != nil {
			return nil, e
		}
		if !row.Ready {
			return nil, reject(pb.ErrorCode_MEDIA_CONFLICT, "state changed")
		}
	}
	return row, nil
}
func (s *Server) removeRejected(ctx context.Context, r *model.Asset) {
	if _, e := s.storage.DeleteObject(ctx, &sp.UploadRequest{UploadId: r.UploadId, Scope: "im", ApplyToken: s.applyToken}); e == nil {
		_, _ = s.db.Update(ctx, r, db.Set{"next_check_at": int64(0)}, eq("id", r.Id), eq("state", "rejected"))
	}
}

var badFile = errors.New("file integrity failure")

func (s *Server) inspect(ctx context.Context, r *model.Asset, auth string) ([]byte, error) {
	resp, e := transfer(ctx, "GET", r.FileUrl, "Bearer "+auth, "", nil)
	if e != nil {
		return nil, e
	}
	defer resp.Body.Close()
	if resp.ContentLength != expected(r) {
		return nil, io.ErrUnexpectedEOF
	}
	var k filetransfer.Key
	if r.SealedKey != "" {
		k, e = s.key(r)
		if e != nil {
			return nil, e
		}
	}
	h := sha256.New()
	var preview bytes.Buffer
	limit := 512
	if strings.HasPrefix(r.MediaType, "image/") {
		limit = 16 << 20
	}
	var movie *movieHeader
	if k.Key != nil && (r.MediaType == "video/mp4" || r.MediaType == "audio/mp4") {
		movie = &movieHeader{end: r.Size}
	}
	buf := make([]byte, chunkSize)
	remain := expected(r)
	for i := uint32(0); remain > 0; i++ {
		b := buf[:min(int64(chunkSize), remain)]
		if _, e = io.ReadFull(resp.Body, b); e != nil {
			return nil, e
		}
		remain -= int64(len(b))
		if k.Key != nil {
			b, e = k.Transform(r.Size, i, b, true)
			if e != nil {
				return nil, badFile
			}
		}
		h.Write(b)
		if movie != nil {
			movie.feed(b)
		}
		if preview.Len() < limit {
			preview.Write(b[:min(len(b), limit-preview.Len())])
		}
	}
	sum := hex.EncodeToString(h.Sum(nil))
	if r.FileSha256 != "" && r.FileSha256 != sum {
		return nil, badFile
	}
	r.FileSha256 = sum
	if k.Key == nil {
		return nil, nil
	}
	head := preview.Bytes()
	actual := http.DetectContentType(head)
	if (strings.HasPrefix(r.MediaType, "image/") || strings.HasPrefix(r.MediaType, "video/") || r.MediaType == "application/pdf") && actual != r.MediaType {
		return nil, badFile
	}
	if movie != nil && movie.duration > 0 {
		r.Duration = movie.duration
	}
	if !strings.HasPrefix(actual, "image/") || r.MediaType != actual {
		return nil, nil
	}
	cfg, _, e := image.DecodeConfig(bytes.NewReader(head))
	if e != nil || cfg.Width <= 0 || cfg.Height <= 0 || cfg.Width > 32768 || cfg.Height > 32768 || int64(cfg.Width)*int64(cfg.Height) > 25_000_000 {
		return nil, badFile
	}
	r.Width = int64(cfg.Width)
	r.Height = int64(cfg.Height)
	if int64(len(head)) < r.Size {
		return nil, nil
	}
	img, _, e := image.Decode(bytes.NewReader(head))
	if e != nil {
		return nil, badFile
	}
	return previewJPEG(img), nil
}

func previewJPEG(im image.Image) []byte {
	b := im.Bounds()
	w, h := b.Dx(), b.Dy()
	long := max(192, w, h)
	out := image.NewRGBA(image.Rect(0, 0, max(1, w*192/long), max(1, h*192/long)))
	for y := 0; y < out.Rect.Dy(); y++ {
		for x := 0; x < out.Rect.Dx(); x++ {
			out.Set(x, y, im.At(b.Min.X+x*w/out.Rect.Dx(), b.Min.Y+y*h/out.Rect.Dy()))
		}
	}
	var buf bytes.Buffer
	if jpeg.Encode(&buf, out, &jpeg.Options{Quality: 78}) != nil {
		return nil
	}
	return buf.Bytes()
}
func (s *Server) thumbnail(ctx context.Context, id string, b []byte) (string, error) {
	g, e := s.storage.ApplyUpload(ctx, &sp.ApplyUploadRequest{Scope: "im", ApplyToken: s.applyToken, Purpose: "thumbnail", RequestId: "thumb-" + id, ExpectedBytes: int64(len(b)), MediaType: "image/jpeg"})
	if e != nil {
		return "", e
	}
	if len(g.Parts) == 1 && !g.Parts[0].Uploaded {
		// A concurrent verifier may already have finished this same preview.
		// Confirm by its stable upload ID even when this PUT lost its response.
		_ = putPart(ctx, g.Parts[0], b)
	}
	o, e := s.storage.ConfirmUpload(ctx, &sp.UploadRequest{Scope: "im", ApplyToken: s.applyToken, UploadId: g.UploadId})
	if e != nil {
		return "", e
	}
	if o.State != "confirmed" || o.FileUrl == "" || o.DownloadKey != "" {
		return "", reject(pb.ErrorCode_MEDIA_UNAVAILABLE, "thumbnail not ready")
	}
	return o.FileUrl, nil
}
