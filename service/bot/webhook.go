package bot

import (
	"context"
	"errors"
	"net"
	"net/http"
	"net/netip"
	"net/url"
	"time"
)

var specialNetworks = []netip.Prefix{
	netip.MustParsePrefix("0.0.0.0/8"), netip.MustParsePrefix("100.64.0.0/10"), netip.MustParsePrefix("192.0.0.0/24"),
	netip.MustParsePrefix("192.0.2.0/24"), netip.MustParsePrefix("198.18.0.0/15"), netip.MustParsePrefix("198.51.100.0/24"),
	netip.MustParsePrefix("203.0.113.0/24"), netip.MustParsePrefix("240.0.0.0/4"), netip.MustParsePrefix("2001::/23"),
	netip.MustParsePrefix("2001:db8::/32"), netip.MustParsePrefix("2002::/16"), netip.MustParsePrefix("168.63.129.16/32"),
}

func routable(ip netip.Addr) bool {
	ip = ip.Unmap()
	if ip.Zone() != "" || !ip.IsGlobalUnicast() || ip.IsPrivate() || ip.IsLoopback() {
		return false
	}
	if ip.Is6() && !netip.MustParsePrefix("2000::/3").Contains(ip) {
		return false
	}
	for _, p := range specialNetworks {
		if p.Contains(ip) {
			return false
		}
	}
	return true
}

func (s *Server) devEndpoint(u *url.URL) bool {
	return s.localWebhook != "" && u.String() == s.localWebhook && u.Scheme == "http" && u.Hostname() == "127.0.0.1" && u.Port() != ""
}

func (s *Server) checkURL(raw string) error {
	if raw == "" {
		return nil
	}
	u, err := url.Parse(raw)
	if err != nil || u.Hostname() == "" || u.User != nil || u.Fragment != "" || len(raw) > 2048 {
		return invalid("invalid webhook URL")
	}
	if s.devEndpoint(u) {
		return nil
	}
	if u.Scheme != "https" || u.Port() != "" && u.Port() != "443" {
		return invalid("public HTTPS webhook required")
	}
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()
	if _, err = resolve(ctx, u.Hostname()); err != nil {
		return invalid("public webhook address required")
	}
	return nil
}

func resolve(ctx context.Context, host string) (netip.Addr, error) {
	ips, err := net.DefaultResolver.LookupNetIP(ctx, "ip", host)
	if err != nil || len(ips) == 0 {
		return netip.Addr{}, errors.New("cannot resolve endpoint")
	}
	for _, ip := range ips {
		if !routable(ip) {
			return netip.Addr{}, errors.New("restricted address")
		}
	}
	return ips[0], nil
}

func (s *Server) webhookClient() *http.Client {
	// Resolve once per connection, then dial the checked IP directly. The
	// original URL hostname remains the TLS name. Never follow redirects.
	tr := &http.Transport{
		DisableCompression:     true,
		MaxConnsPerHost:        8,
		IdleConnTimeout:        30 * time.Second,
		ResponseHeaderTimeout:  10 * time.Second,
		TLSHandshakeTimeout:    5 * time.Second,
		MaxResponseHeaderBytes: 16 << 10,
	}
	tr.DialContext = func(ctx context.Context, network, addr string) (net.Conn, error) {
		host, port, err := net.SplitHostPort(addr)
		if err != nil {
			return nil, err
		}
		dial := net.Dialer{Timeout: 5 * time.Second}
		if dev, e := url.Parse(s.localWebhook); e == nil && s.devEndpoint(dev) && dev.Host == addr {
			return dial.DialContext(ctx, network, addr)
		}
		ip, err := resolve(ctx, host)
		if err != nil {
			return nil, err
		}
		return dial.DialContext(ctx, network, net.JoinHostPort(ip.String(), port))
	}
	return &http.Client{Transport: tr, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}
}
