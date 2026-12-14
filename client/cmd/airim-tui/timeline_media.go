package main

import (
	"bytes"
	"context"
	"crypto/sha256"
	"errors"
	"fmt"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"strings"

	pb "github.com/nyan233/airim/service/media/client/pb"
)

const timelineMediaLimit = 100 << 20

func (t *terminal) uploadTimeline(ctx context.Context, path string) error {
	f, err := os.Open(path)
	if err != nil {
		return err
	}
	defer f.Close()
	data, err := io.ReadAll(io.LimitReader(f, timelineMediaLimit+1))
	if err != nil {
		return err
	}
	if len(data) == 0 || len(data) > timelineMediaLimit {
		return errors.New("expected 1 byte to 100 MiB")
	}
	mime := http.DetectContentType(data)
	if !strings.HasPrefix(mime, "image/") && !strings.HasPrefix(mime, "video/") {
		return errors.New("expected an image or video")
	}
	name := filepath.Base(path)
	digest := sha256.New()
	digest.Write([]byte(name + "\x00"))
	digest.Write(data)
	req := &pb.BeginUploadRequest{RequestId: fmt.Sprintf("timeline-%x", digest.Sum(nil)), MediaType: mime, Filename: name, Size: int64(len(data)), Mode: pb.Mode_MODE_SERVER_ENCRYPTED}
	result, err := t.runtime.Invoke(ctx, req, "media/BeginUpload")
	if err != nil {
		return err
	}
	upload := result.(*pb.UploadResponse)
	asset := upload.Asset
	if asset.GetChunkSize() <= 0 || upload.NextChunk < 0 {
		return errors.New("invalid upload state")
	}
	if !asset.Ready {
		for i := upload.NextChunk; i*asset.ChunkSize < asset.Size; i++ {
			start := i * asset.ChunkSize
			if _, err = t.runtime.Invoke(ctx, &pb.UploadChunkRequest{ResourceId: asset.ResourceId, Index: i, Data: data[start:min(asset.Size, start+asset.ChunkSize)]}, "media/UploadChunk"); err != nil {
				return err
			}
		}
		result, err = t.runtime.Invoke(ctx, &pb.CompleteUploadRequest{ResourceId: asset.ResourceId}, "media/CompleteUpload")
		if err != nil {
			return err
		}
		if !result.(*pb.UploadResponse).GetAsset().GetReady() {
			return errors.New("upload incomplete")
		}
	}
	t.out("Uploaded " + asset.ResourceId)
	return nil
}

// Buffer until every authorized chunk has arrived. Never leave a partial file
// when a post expires or the author revokes access in the middle of a download.
func (t *terminal) saveTimeline(ctx context.Context, post, arg string) error {
	id, path, _ := strings.Cut(arg, " ")
	if id == "" || path == "" {
		return errors.New("usage: /tl save POST RESOURCE FILE")
	}
	resource := &pb.DownloadRequest{PostId: post, ResourceId: id}
	result, err := t.runtime.Invoke(ctx, resource, "media/Get")
	if err != nil {
		return err
	}
	a := result.(*pb.AssetResponse).Asset
	if a.GetSize() <= 0 || a.Size > timelineMediaLimit || a.ChunkSize <= 0 {
		return errors.New("invalid download metadata")
	}
	var buf bytes.Buffer
	for i := int64(0); int64(buf.Len()) < a.Size; i++ {
		reply, err := t.runtime.Invoke(ctx, &pb.DownloadChunkRequest{Resource: resource, Index: i}, "media/DownloadChunk")
		if err != nil {
			return err
		}
		chunk := reply.(*pb.ChunkResponse).Data
		if int64(len(chunk)) != min(a.ChunkSize, a.Size-int64(buf.Len())) {
			return errors.New("invalid chunk length")
		}
		buf.Write(chunk)
	}
	f, err := os.OpenFile(path, os.O_CREATE|os.O_EXCL|os.O_WRONLY, 0600)
	if err != nil {
		return err
	}
	_, err = buf.WriteTo(f)
	if err = errors.Join(err, f.Close()); err != nil {
		os.Remove(path)
		return err
	}
	t.out(fmt.Sprintf("Saved %d bytes.", a.Size))
	return nil
}
