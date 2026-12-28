package main

import (
	"context"
	"crypto/rand"
	"crypto/sha256"
	"errors"
	"fmt"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"time"

	"github.com/nyan233/airim/client/core"
	clientpb "github.com/nyan233/airim/client/pb"
	"github.com/nyan233/airim/infra/filetransfer"
	pb "github.com/nyan233/airim/service/media/client/pb"
	message "github.com/nyan233/airim/service/message/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

// Retain only the last interrupted operation. Repeating it resumes the same
// upload and message. A successful send releases its ID for intentional repeats.
type pendingFile struct {
	key, requestID string
	deadline       int64
}

func (t *terminal) fileCommand(ctx context.Context, cmd, arg string) error {
	if t.runtime.Snapshot().GetSession() == nil {
		return core.ErrNoSession
	}
	if cmd == "/avatar" {
		if arg == "" {
			return errors.New("usage: /avatar PNG_OR_GIF")
		}
		f, e := os.Open(arg)
		if e != nil {
			return e
		}
		defer f.Close()
		data, e := io.ReadAll(io.LimitReader(f, (5<<20)+1))
		if e != nil {
			return e
		}
		if _, e = t.runtime.UploadAvatar(ctx, &clientpb.UploadAvatarRequest{Data: data}); e != nil {
			return e
		}
		t.out("Avatar updated.")
		return nil
	}
	if t.chat == (conversation{}) {
		return errors.New("select a chat with /peer USER_ID or /group GROUP_ID")
	}
	if cmd == "/save" {
		raw, path, _ := strings.Cut(arg, " ")
		id, e := strconv.ParseInt(raw, 10, 64)
		if e != nil || id <= 0 || id == 1<<63-1 || strings.TrimSpace(path) == "" {
			return errors.New("usage: /save MESSAGE_ID NEW_FILE")
		}
		result, e := t.runtime.Invoke(ctx, &message.HistoryRequest{PeerId: t.chat.peer, GroupId: t.chat.group, BeforeMsgId: id + 1, Limit: 1}, "message/History")
		if e != nil {
			return e
		}
		entries := result.(*message.PageResponse).Messages
		if len(entries) != 1 || entries[0].MsgId != id || entries[0].RevokedAtMs != 0 {
			return errors.New("attachment unavailable")
		}
		if entries[0].GetContent().GetEncrypted() != nil {
			return errors.New("open private attachments on a selected recipient device")
		}
		file := entries[0].GetContent().GetMedia().GetResourceId()
		if file == "" {
			return errors.New("message has no attachment")
		}
		return t.saveFile(ctx, &pb.DownloadRequest{ResourceId: file, PeerId: t.chat.peer, GroupId: t.chat.group, MsgId: id}, strings.TrimSpace(path))
	}
	if arg == "" {
		return errors.New("usage: /send FILE")
	}
	if t.chat.peer > 0 {
		res, err := t.runtime.Invoke(ctx, &userpb.GetConversationPreferencesRequest{PeerId: t.chat.peer}, "user/GetConversationPreferences")
		if err != nil {
			return err
		}
		if p := res.(*userpb.PreferencesResponse).Preferences; p == nil || p.E2Ee {
			return errors.New("cannot upload an ordinary file here; use the desktop or mobile client for private messages")
		}
	}
	a, e := t.uploadFile(ctx, arg, "file", "", false)
	if e != nil {
		return e
	}
	kind := message.Kind_KIND_FILE
	switch typ, _, _ := strings.Cut(a.FileContentType, "/"); typ {
	case "image":
		kind = message.Kind_KIND_IMAGE
	case "video":
		kind = message.Kind_KIND_VIDEO
	case "audio":
		kind = message.Kind_KIND_AUDIO
	}
	entry, e := t.runtime.SendMessage(ctx, &message.SendRequest{PeerId: t.chat.peer, GroupId: t.chat.group, ClientMsgId: t.upload.requestID, Kind: kind,
		Content: &message.MessageContent{Body: &message.MessageContent_Media{Media: &message.MediaContent{ResourceId: a.FileId}}}})
	if e != nil {
		return e
	}
	t.upload = pendingFile{}
	t.recordSent(entry)
	return nil
}

func (t *terminal) uploadTimeline(ctx context.Context, path, purpose, cover string) error {
	a, e := t.uploadFile(ctx, path, purpose, cover, true)
	if e != nil {
		return e
	}
	t.upload = pendingFile{}
	t.out("Uploaded " + visible(a.FileId))
	if a.Duration > 0 {
		t.out(fmt.Sprintf("Duration %d ms", a.Duration))
	}
	return nil
}

func (t *terminal) uploadFile(ctx context.Context, path, purpose, cover string, timeline bool) (*pb.Asset, error) {
	f, e := os.Open(path)
	if e != nil {
		return nil, e
	}
	defer f.Close()
	st, e := f.Stat()
	if e != nil {
		return nil, e
	}
	size := st.Size()
	if !st.Mode().IsRegular() || size <= 0 || size > filetransfer.MaxSize {
		return nil, errors.New("expected a regular file of 1 byte to 100 MiB")
	}
	buf := make([]byte, core.MediaPlainChunk)
	var frames [][32]byte
	hash := sha256.New()
	var mime string
	for off := int64(0); off < size; off += int64(len(buf)) {
		if e = ctx.Err(); e != nil {
			return nil, e
		}
		frame := buf[:min(int64(len(buf)), size-off)]
		if _, e = io.ReadFull(f, frame); e != nil {
			return nil, e
		}
		if off == 0 {
			mime, _, _ = strings.Cut(http.DetectContentType(frame), ";")
		}
		frames = append(frames, sha256.Sum256(frame))
		hash.Write(frame)
	}
	if timeline && !strings.HasPrefix(mime, "image/") && !strings.HasPrefix(mime, "video/") {
		return nil, errors.New("expected an image or video")
	}
	if purpose == "cover" && (!strings.HasPrefix(mime, "image/") || size > 5<<20) {
		return nil, errors.New("expected a cover image up to 5 MiB")
	}
	if cover != "" && !strings.HasPrefix(mime, "video/") {
		return nil, errors.New("expected a video")
	}
	state := t.runtime.Snapshot()
	name := filepath.Base(path)
	digest := fmt.Sprintf("%x", hash.Sum(nil))
	key := fmt.Sprintf("%d/%s/%t/%s/%s/%s/%s", state.OwnerId, t.chat, timeline, purpose, cover, digest, name)
	if t.upload.key != key || t.upload.deadline > 0 && time.Now().Unix() >= t.upload.deadline {
		t.upload = pendingFile{key: key, requestID: rand.Text()}
	}
	token := state.GetSession().GetSessionToken()
	req := &pb.BeginUploadRequest{SessionToken: token, RequestId: t.upload.requestID, Size: size, MediaType: mime, Filename: name, Mode: pb.Mode_MODE_SERVER_ENCRYPTED, Purpose: purpose, FileSha256: digest, CoverFileId: cover}
	result, e := t.runtime.Invoke(ctx, req, "media/PreUpload")
	if e != nil {
		return nil, e
	}
	grant := result.(*pb.UploadResponse)
	a := grant.Asset
	if a.GetFileId() == "" || a.FileId != a.ResourceId || a.FileSize != size || a.ChunkSize != core.MediaPlainChunk || grant.NextChunk < 0 || grant.NextChunk > int64(len(frames)) {
		return nil, errors.New("invalid upload grant")
	}
	t.upload.deadline = grant.UploadDeadline
	if !a.Ready {
		if grant.NextChunk > 0 {
			t.out(fmt.Sprintf("Resuming from frame %d/%d", grant.NextChunk+1, len(frames)))
		}
		if _, e = f.Seek(grant.NextChunk*a.ChunkSize, io.SeekStart); e != nil {
			return nil, e
		}
		for i := grant.NextChunk; i < int64(len(frames)); i++ {
			frame := buf[:min(a.ChunkSize, size-i*a.ChunkSize)]
			if _, e = io.ReadFull(f, frame); e != nil {
				return nil, e
			}
			if sha256.Sum256(frame) != frames[i] {
				return nil, errors.New("file changed while uploading")
			}
			if _, e = t.runtime.Invoke(ctx, &pb.UploadChunkRequest{SessionToken: token, ResourceId: a.FileId, Index: i, Data: frame}, "media/UploadChunk"); e != nil {
				return nil, e
			}
			if (i+1)%32 == 0 || i+1 == int64(len(frames)) {
				t.out(fmt.Sprintf("Upload %d%%", (i+1)*100/int64(len(frames))))
			}
		}
		result, e = t.runtime.Invoke(ctx, &pb.CompleteUploadRequest{SessionToken: token, ResourceId: a.FileId, UploadId: grant.UploadId}, "media/CompleteUpload")
		if e != nil {
			return nil, e
		}
		final := result.(*pb.UploadResponse)
		if final.UploadId != grant.UploadId || final.GetAsset().GetFileId() != a.FileId {
			return nil, errors.New("upload changed")
		}
		a = final.Asset
	}
	if !a.Ready || a.FileSha256 != digest || a.FileSize != size || a.Mode != req.Mode {
		return nil, errors.New("upload verification failed")
	}
	return a, nil
}

func (t *terminal) saveTimeline(ctx context.Context, post, arg string) error {
	id, path, _ := strings.Cut(arg, " ")
	if post == "" || id == "" || path == "" {
		return errors.New("usage: /tl save POST RESOURCE FILE")
	}
	return t.saveFile(ctx, &pb.DownloadRequest{PostId: post, ResourceId: id}, path)
}

// Publish the completed file without overwriting an existing destination.
func (t *terminal) saveFile(ctx context.Context, resource *pb.DownloadRequest, path string) error {
	if _, err := os.Lstat(path); !os.IsNotExist(err) {
		if err != nil {
			return err
		}
		return os.ErrExist
	}
	result, e := t.runtime.Invoke(ctx, resource, "media/Get")
	if e != nil {
		return e
	}
	a := result.(*pb.AssetResponse).Asset
	if !a.GetReady() || a.FileId != resource.ResourceId || a.FileSize <= 0 || a.FileSize > filetransfer.MaxSize || a.ChunkSize != core.MediaPlainChunk || a.Mode != pb.Mode_MODE_SERVER_ENCRYPTED {
		return errors.New("invalid download metadata")
	}
	f, e := os.CreateTemp(filepath.Dir(path), ".airim-*.part")
	if e != nil {
		return e
	}
	defer os.Remove(f.Name())
	defer f.Close()
	hash := sha256.New()
	w := io.MultiWriter(f, hash)
	for i := int64(0); i*a.ChunkSize < a.FileSize; i++ {
		reply, e := t.runtime.Invoke(ctx, &pb.DownloadChunkRequest{Resource: resource, Index: i}, "media/DownloadChunk")
		if e != nil {
			return e
		}
		data := reply.(*pb.ChunkResponse).Data
		if int64(len(data)) != min(a.ChunkSize, a.FileSize-i*a.ChunkSize) {
			return io.ErrUnexpectedEOF
		}
		if _, e = w.Write(data); e != nil {
			return e
		}
	}
	if fmt.Sprintf("%x", hash.Sum(nil)) != a.FileSha256 {
		return errors.New("file digest mismatch")
	}
	if e = f.Close(); e != nil {
		return e
	}
	if e = os.Link(f.Name(), path); e != nil {
		return e
	}
	t.out(fmt.Sprintf("Saved %d bytes.", a.FileSize))
	return nil
}
