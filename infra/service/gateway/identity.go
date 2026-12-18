package main

import (
	"context"
	"errors"
	"fmt"
	"net"
	"net/http"
	"net/netip"
	"slices"
	"strings"
	"time"

	"github.com/nyan233/airim/infra/session"
)

// Only the selected header can supply a session ID. An unresolved credential
// must not reach the business method as an authenticated, IP-limited request.
func (g *gateway) subject(ctx context.Context, r *http.Request, cred credential) (string, *session.Session, error) {
	if id, ok := strings.CutPrefix(cred.token, cred.prefix); ok && session.ValidID(id) {
		lookup, cancel := context.WithTimeout(ctx, time.Second)
		defer cancel()
		result, err := g.getSession(lookup, id)
		switch {
		case errors.Is(err, session.ErrNotFound):
			// The method policy determines whether anonymous access is allowed.
		case err != nil:
			return "", nil, err
		case result.GetRbacKey() == "" || result.GetKey() == "" || result.GetType() == "":
			return "", nil, errors.New("invalid session record")
		case result.Type == cred.kind:
			return result.RbacKey, result, nil
		}
	}
	return "ip:" + clientIP(r, g.trustedProxies), nil, nil
}

func parseTrustedProxies(raw string) ([]netip.Prefix, error) {
	if strings.TrimSpace(raw) == "" {
		return nil, nil
	}
	var prefixes []netip.Prefix
	for item := range strings.SplitSeq(raw, ",") {
		prefix, err := netip.ParsePrefix(strings.TrimSpace(item))
		if err != nil {
			return nil, fmt.Errorf("invalid AIRIM_GATEWAY_TRUSTED_PROXY_CIDRS: %w", err)
		}
		prefixes = append(prefixes, prefix)
	}
	return prefixes, nil
}

func clientIP(r *http.Request, trusted []netip.Prefix) string {
	host, _, err := net.SplitHostPort(r.RemoteAddr)
	if err != nil {
		host = r.RemoteAddr
	}
	peer, err := netip.ParseAddr(host)
	if err != nil {
		return "unknown"
	}
	peer = peer.WithZone("").Unmap()
	isTrusted := func(ip netip.Addr) bool {
		return slices.ContainsFunc(trusted, func(prefix netip.Prefix) bool { return prefix.Contains(ip) })
	}
	if !isTrusted(peer) {
		return peer.String()
	}
	for _, value := range slices.Backward(r.Header.Values("X-Forwarded-For")) {
		for _, raw := range slices.Backward(strings.Split(value, ",")) {
			address, err := netip.ParseAddr(strings.TrimSpace(raw))
			if err != nil || address.Zone() != "" {
				return peer.String()
			}
			address = address.Unmap()
			if !isTrusted(address) {
				return address.String()
			}
		}
	}
	return peer.String()
}
