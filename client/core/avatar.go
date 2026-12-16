package core

import (
	"bytes"
	"context"
	"encoding/binary"
	"errors"
	"fmt"
	"image/gif"
	"image/png"
	"io"
	"net/http"
	"net/url"
	"strings"
	"time"

	clientpb "github.com/nyan233/airim/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

const maxAvatarBytes = 5 << 20
const maxAvatarGIFFrames = 500
const maxAvatarGIFPixels = 32 << 20

type avatarUploadResponse struct {
	URL string `json:"url"`
}

// UploadAvatar keeps authorization, storage transfer and profile persistence in
// the shared core. The runtime operation lock prevents account changes halfway
// through the upload. Avatars are public profile images, not message attachments.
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
			SessionToken: token, Size: int64(len(data)), MediaType: mediaType,
		})
		if err != nil {
			return err
		}
		if channel.GetExpiresAt() <= time.Now().Unix() {
			return errors.New("头像上传地址已过期，请重试")
		}
		avatarURL, err := uploadAvatar(ctx, channel.GetUploadUrl(), mediaType, data, &r.network)
		if err != nil {
			return err
		}
		result, err = invoke[*userpb.ProfileResponse](ctx, r, "user/SetAvatar", &userpb.SetAvatarRequest{
			SessionToken: token, AvatarUrl: avatarURL,
		})
		if err != nil {
			return err
		}
		if result.GetProfile().GetId() != state.OwnerId || result.GetProfile().GetAvatarUrl() != avatarURL {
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

func uploadAvatar(ctx context.Context, rawURL, mediaType string, data []byte, route http.RoundTripper) (string, error) {
	endpoint, err := avatarStorageURL(rawURL)
	if err != nil {
		return "", err
	}
	uploadBase, credential, ok := strings.Cut(endpoint.Path, "/uploads/")
	if !ok || credential == "" || strings.Contains(credential, "/") {
		return "", errors.New("头像存储服务返回了无效上传地址")
	}
	request, err := http.NewRequestWithContext(ctx, http.MethodPost, endpoint.String(), bytes.NewReader(data))
	if err != nil {
		return "", errors.New("无法创建头像上传请求")
	}
	// This channel authorizes only one upload. Never forward session credentials
	// or follow a redirect carrying the avatar to a different endpoint.
	request.Header.Set("Content-Type", mediaType)
	client := &http.Client{Transport: route, Timeout: 25 * time.Second, CheckRedirect: func(*http.Request, []*http.Request) error {
		return http.ErrUseLastResponse
	}}
	response, err := client.Do(request)
	if err != nil {
		var transport *url.Error
		if errors.As(err, &transport) {
			err = transport.Err // Do not expose the upload token embedded in the URL.
		}
		return "", fmt.Errorf("上传头像失败：%w", err)
	}
	defer response.Body.Close()
	if response.StatusCode != http.StatusOK && response.StatusCode != http.StatusCreated {
		return "", fmt.Errorf("头像上传失败（HTTP %d），请重试", response.StatusCode)
	}
	const maxResponseBytes = 8 << 10
	body, err := io.ReadAll(io.LimitReader(response.Body, maxResponseBytes+1))
	if err != nil || len(body) > maxResponseBytes {
		return "", errors.New("无法读取头像上传结果，请重试")
	}
	var uploaded avatarUploadResponse
	if err := unmarshalAvatarResponse(body, &uploaded); err != nil {
		return "", errors.New("头像上传返回了无效结果，请重试")
	}
	object, err := avatarStorageURL(uploaded.URL)
	prefix := uploadBase + "/objects/"
	if err != nil || object.Scheme != endpoint.Scheme || object.Host != endpoint.Host ||
		!strings.HasPrefix(object.Path, prefix) || len(object.Path) == len(prefix) {
		return "", errors.New("头像上传返回了无效资源地址")
	}
	return uploaded.URL, nil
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
