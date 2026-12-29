package media

import (
	"bytes"
	"context"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"image"
	_ "image/gif"
	"image/jpeg"
	_ "image/png"
	"io"
	"net/http"
	"strings"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/filetransfer"
	sp "github.com/nyan233/airim/infra/service/storage/client/pb"
	"github.com/nyan233/airim/service/media/client/model"
	"github.com/nyan233/airim/service/media/client/pb"
	"golang.org/x/image/draw"
	_ "golang.org/x/image/webp"
)

var fileHTTP = &http.Client{Timeout: 90 * time.Second, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}

func transfer(ctx context.Context, method, link, span string, data []byte) (*http.Response, error) {
	req, err := http.NewRequestWithContext(ctx, method, link, bytes.NewReader(data))
	if err != nil {
		return nil, err
	}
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
	resp, e := transfer(ctx, "PUT", p.UploadUrl, "", data)
	if e != nil {
		return e
	}
	return resp.Body.Close()
}
func (s *Server) download(ctx context.Context, r *model.Asset, internal bool) (*sp.DownloadResponse, error) {
	d, e := s.storage.PresignDownload(ctx, &sp.UploadRequest{UploadId: r.UploadId, Scope: "im", ApplyToken: s.applyToken, Internal: internal})
	if e != nil {
		return nil, e
	}
	if d.GetUrl() == "" || d.ExpiresAt <= time.Now().Unix() {
		return nil, reject(pb.ErrorCode_MEDIA_UNAVAILABLE, "invalid file grant")
	}
	return d, nil
}

func (s *Server) privateView(ctx context.Context, r *model.Asset) (*pb.AssetResponse, error) {
	d, e := s.download(ctx, r, false)
	if e != nil {
		return nil, e
	}
	a := assetView(r)
	a.FileUrl, a.ExpiresAt = d.Url, d.ExpiresAt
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
func (s *Server) verifyFile(ctx context.Context, row *model.Asset, lease int64, etags ...string) (*model.Asset, error) {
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
	request := &sp.UploadRequest{UploadId: row.UploadId, Scope: "im", ApplyToken: s.applyToken, Etags: etags}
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
		if out.UploadedBytes != expected(row) || s.cipher == nil {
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
	d, e := s.download(ctx, row, true)
	if e != nil {
		return nil, e
	}
	thumb, e := s.inspect(ctx, row, d.Url)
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
		row.ThumbnailUrl, e = s.thumbnail(ctx, row, thumb)
		if e != nil {
			return nil, e
		}
	}
	row.NextChunk = (expected(row) + chunkSize - 1) / chunkSize
	row.State = "ready"
	row.Ready = true
	result, e := s.db.Update(ctx, row, db.Set{"ready": true, "state": "ready", "next_check_at": int64(0),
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

const maxPreviewBytes = 16 << 20

func (s *Server) inspect(ctx context.Context, r *model.Asset, link string) ([]byte, error) {
	resp, e := transfer(ctx, "GET", link, "", nil)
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
		limit = maxPreviewBytes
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
	if r.Purpose == "group_avatar" && (cfg.Width != 1024 || cfg.Height != 1024 || int64(len(head)) < r.Size) {
		return nil, badFile
	}
	r.Width = int64(cfg.Width)
	r.Height = int64(cfg.Height)
	if r.Purpose == "profile_background" && (cfg.Width > 1500 || cfg.Width*2 != cfg.Height*5) {
		return nil, badFile
	}
	if int64(len(head)) < r.Size {
		return nil, nil
	}
	img, _, e := image.Decode(bytes.NewReader(head))
	if e != nil {
		return nil, badFile
	}
	// Group avatars are membership scoped. Never create a public thumbnail.
	if r.Purpose == "group_avatar" {
		return nil, nil
	}
	return previewFor(r.Purpose).jpeg(img), nil
}

// Storage binds a request ID to the byte count. Version each rendition
// independently so a retry cannot collide with an older, smaller preview.
type previewSpec struct {
	maxEdge, quality int
	prefix           string
}

func previewFor(purpose string) previewSpec {
	if purpose == "profile_background" {
		return previewSpec{1500, 92, "profile-bg-v1-"}
	}
	if purpose == "avatar" {
		return previewSpec{1024, 94, "avatar-thumb-v1-"}
	}
	return previewSpec{512, 90, "thumb-v2-"}
}

func (p previewSpec) jpeg(im image.Image) []byte {
	b := im.Bounds()
	if long := max(b.Dx(), b.Dy()); long > p.maxEdge {
		scale := func(n int) int { return max(1, (n*p.maxEdge+long/2)/long) }
		out := image.NewRGBA(image.Rect(0, 0, scale(b.Dx()), scale(b.Dy())))
		draw.CatmullRom.Scale(out, out.Bounds(), im, b, draw.Src, nil)
		im = out
	}
	// Very detailed 1024px photos can exceed storage's 1 MiB thumbnail limit.
	var buf bytes.Buffer
	for quality := p.quality; quality > 0; quality -= 6 {
		buf.Reset()
		if jpeg.Encode(&buf, im, &jpeg.Options{Quality: quality}) != nil {
			return nil
		}
		if buf.Len() <= 1<<20 {
			return buf.Bytes()
		}
	}
	return nil
}

func (s *Server) thumbnail(ctx context.Context, row *model.Asset, b []byte) (string, error) {
	g, e := s.storage.ApplyUpload(ctx, &sp.ApplyUploadRequest{
		Scope: "im", ApplyToken: s.applyToken, Internal: true, Purpose: "thumbnail",
		RequestId: previewFor(row.Purpose).prefix + row.Id, ExpectedBytes: int64(len(b)), MediaType: "image/jpeg",
	})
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
	if o.State != "confirmed" || o.FileUrl == "" {
		return "", reject(pb.ErrorCode_MEDIA_UNAVAILABLE, "thumbnail not ready")
	}
	return o.FileUrl, nil
}
