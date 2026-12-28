package core

import (
	"context"
	"errors"
	"net"
	"net/http"
	"net/netip"
	"net/url"
	"strconv"
	"strings"
	"sync/atomic"
	"time"

	"golang.org/x/net/proxy"
)

// A runtime owns its connection pools. Swapping the transport leaves in-flight
// operations alone and prevents new requests from reusing the previous route.
type networkRoute struct {
	base   http.RoundTripper
	active atomic.Pointer[http.Transport]
	dns    *tencentDNS
}

func (n *networkRoute) RoundTrip(req *http.Request) (*http.Response, error) {
	if t := n.active.Load(); t != nil {
		return t.RoundTrip(req)
	}
	if n.dns != nil && n.dns.handles(req) {
		return n.dns.direct.RoundTrip(req)
	}
	if n.base != nil {
		return n.base.RoundTrip(req)
	}
	return http.DefaultTransport.RoundTrip(req)
}

func (n *networkRoute) replace(next *http.Transport) {
	if old := n.active.Swap(next); old != nil {
		old.CloseIdleConnections()
	}
}

var errProxyAddress = errors.New("invalid SOCKS5 address")

func socksDialer(address string) (proxy.ContextDialer, error) {
	host, port, err := net.SplitHostPort(address)
	n, parseErr := strconv.ParseUint(port, 10, 16)
	if err != nil || parseErr != nil || n == 0 || host == "" || len(host) > 253 {
		return nil, errProxyAddress
	}
	if ip, err := netip.ParseAddr(host); err != nil {
		if strings.Trim(host, ".") != host || strings.ContainsAny(address, "[]") {
			return nil, errProxyAddress
		}
		for _, label := range strings.Split(host, ".") {
			if len(label) == 0 || len(label) > 63 || label[0] == '-' || label[len(label)-1] == '-' {
				return nil, errProxyAddress
			}
			for _, c := range label {
				if !(c >= 'a' && c <= 'z' || c >= 'A' && c <= 'Z' || c >= '0' && c <= '9' || c == '-') {
					return nil, errProxyAddress
				}
			}
		}
	} else if ip.Zone() != "" || ip.IsUnspecified() {
		return nil, errProxyAddress
	}
	d, err := proxy.SOCKS5("tcp", address, nil, &net.Dialer{Timeout: 8 * time.Second})
	if err != nil {
		return nil, err
	}
	return d.(proxy.ContextDialer), nil
}

// TestProxy checks the SOCKS handshake and TCP connection to the actual gateway.
// It does not send credentials, mutate the live connection or resolve the gateway locally.
func (r *Runtime) TestProxy(ctx context.Context, address string) error {
	d, err := socksDialer(address)
	if err != nil {
		return err
	}
	u, err := url.Parse(r.endpoint)
	if err != nil {
		return err
	}
	port := u.Port()
	if port == "" {
		port = "80"
		if u.Scheme == "https" {
			port = "443"
		}
	}
	ctx, cancel := context.WithTimeout(ctx, 8*time.Second)
	defer cancel()
	conn, err := d.DialContext(ctx, "tcp", net.JoinHostPort(u.Hostname(), port))
	if err != nil {
		return err
	}
	return conn.Close()
}

// SetProxy accepts a SOCKS5 host:port or the empty string for normal routing.
func (r *Runtime) SetProxy(address string) error {
	var next *http.Transport
	if address != "" {
		d, err := socksDialer(address)
		if err != nil {
			return err
		}
		next = &http.Transport{
			DialContext: func(ctx context.Context, network, target string) (net.Conn, error) {
				ctx, cancel := context.WithTimeout(ctx, 10*time.Second)
				defer cancel()
				return d.DialContext(ctx, network, target)
			},
			TLSHandshakeTimeout: 10 * time.Second,
			IdleConnTimeout:     90 * time.Second,
			ForceAttemptHTTP2:   true,
		}
	}
	r.mu.Lock()
	defer r.mu.Unlock()
	if r.ctx.Err() != nil {
		return ErrClosed
	}
	r.network.replace(next)
	if d := r.network.dns; d != nil {
		d.setProxy(next != nil)
	}
	r.signalLocked()
	return nil
}
