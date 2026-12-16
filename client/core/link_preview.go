package core

import (
	"bytes"
	"context"
	"encoding/binary"
	"errors"
	"fmt"
	"image"
	_ "image/gif"
	_ "image/jpeg"
	"image/png"
	"io"
	"net"
	"net/http"
	"net/netip"
	"net/url"
	"strings"
	"time"
	"unicode/utf8"

	"github.com/nyan233/airim/client/pb"
	"golang.org/x/net/html"
	"golang.org/x/net/html/charset"
)

func publicAddress(ip netip.Addr) bool {
	ip = ip.Unmap()
	for _, block := range []string{"100.64.0.0/10", "198.18.0.0/15", "192.0.0.0/24", "192.0.2.0/24", "198.51.100.0/24", "203.0.113.0/24", "2001:db8::/32"} {
		if netip.MustParsePrefix(block).Contains(ip) {
			return false
		}
	}
	return ip.IsGlobalUnicast() && !ip.IsPrivate() && !ip.IsLoopback() && !ip.IsLinkLocalUnicast() && !ip.IsUnspecified()
}
func webURL(raw string) (*url.URL, error) {
	u, err := url.Parse(strings.TrimSpace(raw))
	if err != nil || u.Hostname() == "" || u.User != nil || (u.Scheme != "http" && u.Scheme != "https") || len(raw) > 2048 {
		return nil, errors.New("请输入有效的 http/https 网页地址")
	}
	return u, nil
}

type previewDialer func(context.Context, string, string) (net.Conn, error)

func (g *Gateway) previewDialer() previewDialer {
	if route, ok := g.http.Transport.(*networkRoute); ok {
		if t := route.active.Load(); t != nil {
			return t.DialContext
		}
	}
	return nil
}

func previewHTTP(dial previewDialer) *http.Client {
	if dial == nil {
		dial = (&net.Dialer{Timeout: 5 * time.Second}).DialContext
	}
	return &http.Client{Timeout: 12 * time.Second, Transport: &http.Transport{
		Proxy: nil,
		DialContext: func(ctx context.Context, network, address string) (net.Conn, error) {
			host, port, err := net.SplitHostPort(address)
			if err != nil {
				return nil, err
			}
			ips, err := net.DefaultResolver.LookupNetIP(ctx, "ip", host)
			if err != nil {
				return nil, err
			}
			if len(ips) == 0 {
				return nil, errors.New("网页地址无法解析")
			}
			for _, ip := range ips {
				if !publicAddress(ip) {
					return nil, errors.New("链接预览仅支持公网地址")
				}
			}
			var last error
			for _, ip := range ips {
				conn, e := dial(ctx, network, net.JoinHostPort(ip.String(), port))
				if e == nil {
					return conn, nil
				}
				last = e
			}
			return nil, last
		},
	}, CheckRedirect: func(req *http.Request, via []*http.Request) error {
		if len(via) >= 4 {
			return errors.New("网页重定向过多")
		}
		_, err := webURL(req.URL.String())
		return err
	}}
}
func previewGet(ctx context.Context, client *http.Client, address string, max int64) ([]byte, *http.Response, error) {
	if _, err := webURL(address); err != nil {
		return nil, nil, err
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, address, nil)
	if err != nil {
		return nil, nil, err
	}
	req.Header.Set("User-Agent", "AirIM-LinkPreview/1.0")
	res, err := client.Do(req)
	if err != nil {
		return nil, nil, err
	}
	defer res.Body.Close()
	if res.StatusCode < 200 || res.StatusCode >= 300 {
		return nil, nil, fmt.Errorf("网页返回 HTTP %d", res.StatusCode)
	}
	data, err := io.ReadAll(io.LimitReader(res.Body, max+1))
	if int64(len(data)) > max {
		return nil, nil, errors.New("网页内容过大")
	}
	return data, res, err
}
func clipText(s string, max int) string {
	s = strings.Join(strings.Fields(s), " ")
	if len(s) <= max {
		return s
	}
	s = s[:max]
	for !utf8.ValidString(s) {
		s = s[:len(s)-1]
	}
	return s
}
func parsePreview(data []byte, base *url.URL, contentType string) (string, string, []string) {
	reader, err := charset.NewReader(bytes.NewReader(data), contentType)
	if err != nil {
		return "", "", nil
	}
	z := html.NewTokenizer(reader)
	title, description, ogTitle := "", "", ""
	inTitle := false
	icons := []string{}
	ogImage := ""
	for {
		tt := z.Next()
		if tt == html.ErrorToken {
			break
		}
		if tt == html.TextToken && inTitle {
			title += string(z.Text())
		}
		if tt == html.EndTagToken {
			t := z.Token()
			if t.Data == "title" {
				inTitle = false
			}
		}
		if tt != html.StartTagToken && tt != html.SelfClosingTagToken {
			continue
		}
		t := z.Token()
		attrs := map[string]string{}
		for _, a := range t.Attr {
			attrs[strings.ToLower(a.Key)] = a.Val
		}
		switch t.Data {
		case "title":
			inTitle = true
		case "meta":
			key := strings.ToLower(attrs["property"])
			if key == "" {
				key = strings.ToLower(attrs["name"])
			}
			switch key {
			case "og:title":
				ogTitle = attrs["content"]
			case "description":
				if description == "" {
					description = attrs["content"]
				}
			case "og:description":
				description = attrs["content"]
			case "og:image":
				ogImage = attrs["content"]
			}
		case "link":
			for _, rel := range strings.Fields(strings.ToLower(attrs["rel"])) {
				if rel == "icon" || rel == "apple-touch-icon" {
					icons = append(icons, attrs["href"])
					break
				}
			}
		}
	}
	if ogTitle != "" {
		title = ogTitle
	}
	icons = append(icons, ogImage, "/favicon.ico")
	resolved := []string{}
	for _, raw := range icons {
		if raw == "" {
			continue
		}
		u, err := url.Parse(raw)
		if err != nil {
			continue
		}
		target := base.ResolveReference(u)
		if _, err := webURL(target.String()); err == nil {
			resolved = append(resolved, target.String())
		}
	}
	return clipText(title, 512), clipText(description, 2048), resolved
}
func smallLogo(data []byte) []byte {
	// Modern ICO files may wrap one or more PNG images. All offsets are untrusted.
	if len(data) >= 6 && bytes.Equal(data[:4], []byte{0, 0, 1, 0}) {
		count := int(binary.LittleEndian.Uint16(data[4:6]))
		for i := 0; i < count && 6+(i+1)*16 <= len(data); i++ {
			entry := data[6+i*16 : 6+(i+1)*16]
			size, offset := uint64(binary.LittleEndian.Uint32(entry[8:12])), uint64(binary.LittleEndian.Uint32(entry[12:16]))
			if offset+size <= uint64(len(data)) && size >= 8 && bytes.Equal(data[offset:offset+8], []byte("\x89PNG\r\n\x1a\n")) {
				if logo := smallLogo(data[offset : offset+size]); len(logo) > 0 {
					return logo
				}
			}
		}
		return nil
	}
	config, _, err := image.DecodeConfig(bytes.NewReader(data))
	if err != nil || config.Width <= 0 || config.Height <= 0 || int64(config.Width)*int64(config.Height) > 4_000_000 {
		return nil
	}
	src, _, err := image.Decode(bytes.NewReader(data))
	if err != nil {
		return nil
	}
	dst := image.NewNRGBA(image.Rect(0, 0, 32, 32))
	bounds := src.Bounds()
	for y := 0; y < 32; y++ {
		for x := 0; x < 32; x++ {
			dst.Set(x, y, src.At(bounds.Min.X+x*bounds.Dx()/32, bounds.Min.Y+y*bounds.Dy()/32))
		}
	}
	var out bytes.Buffer
	if png.Encode(&out, dst) != nil || out.Len() > 4096 {
		return nil
	}
	return out.Bytes()
}
func PreviewLink(req *pb.LinkPreviewRequest) (*pb.LinkPreviewResponse, error) {
	return previewLink(context.Background(), req, nil)
}

func previewLink(ctx context.Context, req *pb.LinkPreviewRequest, dial previewDialer) (*pb.LinkPreviewResponse, error) {
	target, err := webURL(req.GetUrl())
	if err != nil {
		return nil, err
	}
	ctx, cancel := context.WithTimeout(ctx, 15*time.Second)
	defer cancel()
	client := previewHTTP(dial)
	defer client.CloseIdleConnections()
	data, res, err := previewGet(ctx, client, target.String(), 1<<20)
	if err != nil {
		return nil, err
	}
	kind := strings.ToLower(res.Header.Get("Content-Type"))
	if !strings.Contains(kind, "text/html") && !strings.Contains(kind, "application/xhtml") {
		return nil, errors.New("该地址不是网页")
	}
	title, description, icons := parsePreview(data, res.Request.URL, kind)
	if title == "" {
		title = target.Hostname()
	}
	result := &pb.LinkPreviewResponse{Url: target.String(), Title: title, Description: description}
	for i, address := range icons {
		if i >= 3 {
			break
		}
		data, _, err := previewGet(ctx, client, address, 512<<10)
		if err == nil {
			result.LogoPng = smallLogo(data)
			if len(result.LogoPng) > 0 {
				break
			}
		}
	}
	return result, nil
}
