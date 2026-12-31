package core

import (
	"bytes"
	"context"
	"crypto/rand"
	"encoding/binary"
	"errors"
	"image/gif"
	"image/png"
	"io"
	"net/http"
	"net/url"
	"time"

	"github.com/nyan233/airim/client/internal/filetransfer"
	clientpb "github.com/nyan233/airim/client/pb"
	media "github.com/nyan233/airim/client/pb/media"
	userpb "github.com/nyan233/airim/client/pb/user"
	"google.golang.org/protobuf/proto"
)

const maxAvatarBytes = 5 << 20
const maxAvatarGIFFrames = 500
const maxAvatarGIFPixels = 32 << 20

// UploadAvatar keeps authorization, storage transfer and profile persistence in
// the shared core. The runtime operation lock prevents account changes halfway
// through the upload. Only the preview URL is public.
func (r *Runtime) UploadAvatar(ctx context.Context, request *clientpb.UploadAvatarRequest) (*userpb.ProfileResponse, error) {
	data := request.GetData()
	if len(data) == 0 || len(data) > maxAvatarBytes {
		return nil, errors.New("头像大小须在 1 字节至 5 MiB 之间")
	}
	mediaType, err := avatarMediaType(data)
	if err != nil {
		return nil, err
	}
	var result *userpb.ProfileResponse
	err = r.operation(ctx, func(ctx context.Context, state *clientpb.RuntimeState) error {
		token, err := sessionToken(state)
		if err != nil {
			return err
		}
		channel, err := invoke[*userpb.ApplyAvatarUploadResponse](ctx, r, "user/ApplyAvatarUpload", &userpb.ApplyAvatarUploadRequest{
			SessionToken: token, RequestId: rand.Text(), Size: int64(len(data)), MediaType: mediaType,
		})
		if err != nil {
			return err
		}
		if channel.AvatarFileId == "" || channel.UploadId == "" || channel.ExpiresAt <= time.Now().Unix() || channel.PlaintextChunkSize != filetransfer.PlainChunk {
			return errors.New("头像上传参数已失效，请重试")
		}
		k := filetransfer.Key{Key: channel.AesKey, Prefix: channel.NoncePrefix, Context: channel.ContextId}
		var encrypted []byte
		for i, start := uint32(0), 0; start < len(data); i, start = i+1, start+filetransfer.PlainChunk {
			b, e := k.Transform(int64(len(data)), i, data[start:min(start+filetransfer.PlainChunk, len(data))], false)
			if e != nil {
				return e
			}
			encrypted = append(encrypted, b...)
		}
		etag, err := r.putFilePart(ctx, channel.UploadUrl, encrypted)
		if err != nil {
			return err
		}
		if _, err = invoke[*media.UploadResponse](ctx, r, "media/CompleteUpload", &media.CompleteUploadRequest{
			SessionToken: token, ResourceId: channel.AvatarFileId, UploadId: channel.UploadId, Etags: []string{etag},
		}); err != nil {
			return err
		}
		result, err = invoke[*userpb.ProfileResponse](ctx, r, "user/SetAvatar", &userpb.SetAvatarRequest{
			SessionToken: token, AvatarFileId: channel.AvatarFileId,
		})
		if err != nil {
			return err
		}
		if result.GetProfile().GetId() != state.OwnerId || result.GetProfile().GetAvatarFileId() != channel.AvatarFileId {
			return errors.New("保存头像返回了无效的用户资料，请刷新后重试")
		}
		state.Session.Profile = proto.Clone(result.Profile).(*userpb.Profile)
		return r.commit(state)
	})
	return result, err
}

func avatarMediaType(data []byte) (string, error) {
	if bytes.HasPrefix(data, []byte("GIF87a")) || bytes.HasPrefix(data, []byte("GIF89a")) {
		config, err := gif.DecodeConfig(bytes.NewReader(data))
		if err != nil || config.Width < 1 || config.Height < 1 || config.Width > 1024 || config.Height > 1024 {
			return "", errors.New("GIF 头像须为不超过 1024×1024 的图片")
		}
		// DecodeAll retains every decoded frame. Check the encoded block layout
		// and total canvas budget before allowing it to allocate those frames.
		if err := checkAvatarGIFBudget(data, config.Width, config.Height); err != nil {
			return "", err
		}
		if _, err := gif.DecodeAll(bytes.NewReader(data)); err != nil {
			return "", errors.New("GIF 头像已损坏，请重新选择")
		}
		return "image/gif", nil
	}
	config, err := png.DecodeConfig(bytes.NewReader(data))
	if err != nil || config.Width < 1 || config.Height < 1 || config.Width > 1024 || config.Height > 1024 {
		return "", errors.New("头像须为不超过 1024×1024 的 PNG 或 GIF 图片")
	}
	if _, err := png.Decode(bytes.NewReader(data)); err != nil {
		return "", errors.New("头像图片已损坏，请重新选择")
	}
	return "image/png", nil
}

// This only bounds decoding work; image/gif performs full format validation.
// Both extension payloads and compressed image data use GIF sub-blocks.
func checkAvatarGIFBudget(data []byte, width, height int) error {
	corrupt := errors.New("GIF 头像已损坏，请重新选择")
	if len(data) < 13 {
		return corrupt
	}
	position := 13 // Signature and logical screen descriptor.
	skip := func(size int) bool {
		if size > len(data)-position {
			return false
		}
		position += size
		return true
	}
	palette := func(flags byte) bool {
		return flags&0x80 == 0 || skip(3*(1<<((flags&7)+1)))
	}
	blocks := func() bool {
		for position < len(data) {
			size := int(data[position])
			position++
			if size == 0 {
				return true
			}
			if !skip(size) {
				return false
			}
		}
		return false
	}
	if !palette(data[10]) {
		return corrupt
	}
	frames := 0
	for position < len(data) {
		kind := data[position]
		position++
		switch kind {
		case 0x21: // Extension label, then sub-blocks.
			if !skip(1) || !blocks() {
				return corrupt
			}
		case 0x2c: // Image descriptor, optional local palette and LZW data.
			if len(data)-position < 9 {
				return corrupt
			}
			descriptor := data[position : position+9]
			left, top := int(binary.LittleEndian.Uint16(descriptor)), int(binary.LittleEndian.Uint16(descriptor[2:]))
			w, h := int(binary.LittleEndian.Uint16(descriptor[4:])), int(binary.LittleEndian.Uint16(descriptor[6:]))
			if w == 0 || h == 0 || left+w > width || top+h > height {
				return corrupt
			}
			frames++
			if frames > maxAvatarGIFFrames || int64(width)*int64(height)*int64(frames) > maxAvatarGIFPixels {
				return errors.New("GIF 头像帧数或总像素过多，请缩小图片或缩短动画")
			}
			position += 9
			if !palette(descriptor[8]) || !skip(1) || !blocks() {
				return corrupt
			}
		case 0x3b: // Trailer.
			if frames > 0 {
				return nil
			}
			return corrupt
		default:
			return corrupt
		}
	}
	return corrupt
}

func avatarStorageURL(raw string) (*url.URL, error) {
	u, err := url.Parse(raw)
	if err != nil || len(raw) > 2048 || u.Hostname() == "" || u.User != nil ||
		(u.Scheme != "http" && u.Scheme != "https") || u.RawQuery != "" || u.ForceQuery || u.Fragment != "" {
		return nil, errors.New("头像存储服务返回了无效地址")
	}
	return u, nil
}

// ProxyAvatar never falls back to a direct connection, including when an old
// widget requests an image after the proxy has already been switched off.
func (r *Runtime) ProxyAvatar(ctx context.Context, rawURL string) ([]byte, error) {
	transport := r.network.active.Load()
	if transport == nil {
		return nil, errors.New("SOCKS5 is disabled")
	}
	u, err := avatarStorageURL(rawURL)
	if err != nil {
		return nil, err
	}
	return downloadPublicImage(ctx, transport, u)
}

// VoiceAvatar downloads a group profile image selected by the resident host.
// The call renderer supplies a user ID, never a URL or a proxy configuration.
func (r *Runtime) VoiceAvatar(ctx context.Context, rawURL string) ([]byte, error) {
	u, err := avatarStorageURL(rawURL)
	if err != nil {
		return nil, err
	}
	return downloadPublicImage(ctx, &r.network, u)
}

// HTTPDNSImageOrigin tells the native host which public images to route through Go.
func (r *Runtime) HTTPDNSImageOrigin() string {
	if d := r.network.dns; d != nil && d.objects != "" {
		return "https://" + d.objects
	}
	return ""
}

// PublicImage lets native image widgets share the direct HTTPDNS route for
// the pinned object service. ProxyAvatar remains strictly proxy-only.
func (r *Runtime) PublicImage(ctx context.Context, rawURL string) ([]byte, error) {
	u, err := avatarStorageURL(rawURL)
	if err != nil || u.Scheme+"://"+u.Host != r.HTTPDNSImageOrigin() {
		return nil, errors.New("invalid public image origin")
	}
	return downloadPublicImage(ctx, &r.network, u)
}

func downloadPublicImage(ctx context.Context, transport http.RoundTripper, u *url.URL) ([]byte, error) {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, u.String(), nil)
	if err != nil {
		return nil, err
	}
	client := &http.Client{Transport: transport, Timeout: 12 * time.Second, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}
	res, err := client.Do(req)
	if err != nil {
		return nil, errors.New("avatar download failed")
	}
	defer res.Body.Close()
	if res.StatusCode != http.StatusOK {
		return nil, errors.New("avatar unavailable")
	}
	data, err := io.ReadAll(io.LimitReader(res.Body, maxAvatarBytes+1))
	if err != nil || len(data) == 0 || len(data) > maxAvatarBytes {
		return nil, errors.New("invalid avatar size")
	}
	return data, nil
}
