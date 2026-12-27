package main

import (
	"context"
	"crypto/aes"
	"crypto/cipher"
	"encoding/base64"
	"encoding/binary"
	"encoding/hex"
	"errors"
	"net"
	"net/http"
	"net/netip"
	"net/url"
	"os"
	"slices"
	"strconv"
	"strings"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/session"
	jsoncodec "github.com/nyan233/jjs-go"
)

const (
	monitorRoute  = "admin/GrafanaAuth"
	monitorPath   = "/internal/grafana/auth"
	monitorCookie = "__Secure-airim_monitor"
	userHeader    = "X-Webauth-User"
	roleHeader    = "X-Webauth-Role"
)

type monitorAccess struct {
	host    string
	trusted []netip.Prefix
	seal    cipher.AEAD
}

func (g *gateway) configureMonitor() error {
	address, file := os.Getenv("AIRIM_GRAFANA_PUBLIC_URL"), os.Getenv("AIRIM_MONITOR_KEY_FILE")
	if address == "" && file == "" {
		return nil
	}
	u, err := url.Parse(address)
	if err != nil || u.Scheme != "https" || u.Host == "" || u.User != nil || u.RequestURI() != "/grafana/" || u.Fragment != "" || len(g.trustedProxies) == 0 {
		return errors.New("monitor requires HTTPS /grafana/ public URL and trusted ingress CIDRs")
	}
	raw, err := os.ReadFile(file)
	if err != nil {
		return err
	}
	key, err := hex.DecodeString(strings.TrimSpace(string(raw)))
	if err != nil || len(key) != 32 {
		return errors.New("monitor key must be 32 bytes in hex")
	}
	block, err := aes.NewCipher(key)
	if err != nil {
		return err
	}
	aead, err := cipher.NewGCMWithRandomNonce(block)
	if err != nil {
		return err
	}
	g.monitor = &monitorAccess{host: u.Host, trusted: g.trustedProxies, seal: aead}
	g.bindings[monitorPath] = &httpBinding{Path: monitorPath, Route: monitorRoute, Method: http.MethodGet, monitor: true,
		RequestHeaders: []string{"X-Forwarded-Method", "X-Forwarded-Uri"}, ResponseHeaders: []string{userHeader, roleHeader}}
	return nil
}

func (m *monitorAccess) trustedPeer(r *http.Request) bool {
	host, _, err := net.SplitHostPort(r.RemoteAddr)
	if err != nil {
		return false
	}
	ip, err := netip.ParseAddr(host)
	return err == nil && slices.ContainsFunc(m.trusted, func(p netip.Prefix) bool { return p.Contains(ip.Unmap()) })
}

func single(h http.Header, name string) string {
	v := h.Values(name)
	if len(v) != 1 {
		return ""
	}
	return v[0]
}

func (m *monitorAccess) validCallback(r *http.Request) bool {
	h := r.Header
	if !m.trustedPeer(r) || r.URL.RequestURI() != monitorPath || single(h, "X-Forwarded-Host") != m.host || single(h, "X-Forwarded-Proto") != "https" {
		return false
	}
	uri, err := url.ParseRequestURI(single(h, "X-Forwarded-Uri"))
	if err != nil || uri.IsAbs() || !strings.HasPrefix(uri.Path, "/grafana/") {
		return false
	}
	method := single(h, "X-Forwarded-Method")
	if method == "" || len(h.Values("Sec-Fetch-Site")) > 1 {
		return false
	}
	switch h.Get("Sec-Fetch-Site") {
	case "", "none", "same-origin":
	default:
		return false
	}
	if method == "GET" || method == "HEAD" {
		if len(h.Values("Origin")) == 0 {
			return true
		}
	}
	return single(h, "Origin") == "https://"+m.host
}

func (m *monitorAccess) onResponse(headers http.Header, r *http.Request, method string, data []byte, now time.Time) {
	if method != "Login" && method != "ChangePassword" && method != "Logout" {
		return
	}
	if !m.trustedPeer(r) || r.Host != m.host || single(r.Header, "Origin") != "https://"+m.host ||
		single(r.Header, "X-Forwarded-Proto") != "https" || r.Header.Get("Sec-Fetch-Site") == "cross-site" {
		return
	}
	var result struct {
		Token   string `json:"session_token"`
		Expires int64  `json:"expires_at"`
		Status  *struct {
			Code int32 `json:"code"`
		} `json:"status"`
	}
	if jsoncodec.Unmarshal(data, &result) != nil || result.Status != nil && result.Status.Code != 0 {
		return
	}
	c := &http.Cookie{Name: monitorCookie, Path: "/grafana/", Secure: true, HttpOnly: true, SameSite: http.SameSiteStrictMode, MaxAge: -1}
	if method != "Logout" {
		id, ok := strings.CutPrefix(result.Token, "adm_")
		if !ok || !session.ValidID(id) || result.Expires <= now.Unix() {
			return
		}
		plain := binary.BigEndian.AppendUint64(nil, uint64(result.Expires))
		plain = append(plain, id...)
		c.Value = base64.RawURLEncoding.EncodeToString(m.seal.Seal(nil, nil, plain, []byte(m.host)))
		c.MaxAge = int(result.Expires - now.Unix())
	}
	headers.Add("Set-Cookie", c.String())
}

func (m *monitorAccess) session(r *http.Request, now time.Time) string {
	cookies := r.CookiesNamed(monitorCookie)
	if len(cookies) != 1 || len(cookies[0].Value) > 256 {
		return ""
	}
	sealed, err := base64.RawURLEncoding.Strict().DecodeString(cookies[0].Value)
	if err != nil {
		return ""
	}
	plain, err := m.seal.Open(nil, nil, sealed, []byte(m.host))
	if err != nil || len(plain) < 8 || int64(binary.BigEndian.Uint64(plain)) <= now.Unix() || !session.ValidID(string(plain[8:])) {
		return ""
	}
	return "adm_" + string(plain[8:])
}

func validIdentity(ctx context.Context, h http.Header, code int32) bool {
	actor, ok := rpc.IdentityFromContext(ctx)
	id, err := strconv.ParseInt(actor.Key, 10, 64)
	if !ok || actor.Type != "admin" || code != 204 || err != nil || id <= 0 || single(h, userHeader) != "airim-admin-"+strconv.FormatInt(id, 10) {
		return false
	}
	switch single(h, roleHeader) {
	case "Admin", "Editor", "Viewer":
		return true
	}
	return false
}
