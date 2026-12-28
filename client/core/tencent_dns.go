package core

import (
	"context"
	"io"
	"net"
	"net/http"
	"net/netip"
	"net/url"
	"strconv"
	"strings"
	"time"
)

// https://cloud.tencent.com/document/product/379/95498
// Use HTTPS with a form body to keep the token out of URLs and errors. This
// client must neither recurse through our dialer nor follow redirects.
func newDNSClient() *http.Client {
	return &http.Client{
		Transport:     &http.Transport{IdleConnTimeout: 90 * time.Second, MaxIdleConnsPerHost: 1},
		Timeout:       1500 * time.Millisecond,
		CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse },
	}
}

type dnsAnswer struct {
	ips []netip.Addr
	ttl time.Duration
}

func (d *tencentDNS) query(ctx context.Context, host string) *dnsAnswer {
	form := url.Values{
		"dn": {host}, "token": {d.token}, "type": {"addrs"}, "ttl": {"1"}, "timeout": {"1000"},
	}.Encode()
	for _, endpoint := range []string{"https://119.29.29.99/d", "https://119.28.28.99/d"} {
		req, err := http.NewRequestWithContext(ctx, http.MethodPost, endpoint, strings.NewReader(form))
		if err != nil || ctx.Err() != nil {
			return nil
		}
		req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
		res, err := d.client.Do(req)
		if err != nil {
			continue
		}
		const maxResponse = 4096
		data, err := io.ReadAll(io.LimitReader(res.Body, maxResponse+1))
		res.Body.Close()
		if res.StatusCode >= 300 && res.StatusCode < 500 {
			return nil
		}
		if err != nil || res.StatusCode != http.StatusOK || len(data) > maxResponse {
			continue
		}
		return parseTencentAnswer(strings.TrimSpace(string(data)))
	}
	return nil
}

// type=addrs&ttl=1 returns "ip4;ip4,ttl-ip6;ip6,ttl". A missing
// family is "0". Refresh the combined result at the shorter TTL.
func parseTencentAnswer(raw string) *dnsAnswer {
	v4, v6, ok := strings.Cut(raw, "-")
	if !ok {
		return nil
	}
	answer := &dnsAnswer{ttl: 10 * time.Minute}
	var families [2][]netip.Addr
	for i, part := range []string{v4, v6} {
		list, ttl, _ := strings.Cut(part, ",")
		if list == "0" {
			continue
		}
		seconds, err := strconv.ParseUint(ttl, 10, 32)
		if err != nil || seconds == 0 {
			return nil
		}
		answer.ttl = min(answer.ttl, time.Duration(seconds)*time.Second)
		for value := range strings.SplitSeq(list, ";") {
			ip, err := netip.ParseAddr(value)
			if err != nil || ip.Zone() != "" || ip.Is4() != (i == 0) || !publicAddress(ip) {
				return nil
			}
			families[i] = append(families[i], ip)
		}
	}
	// Try the other family before another address from the same family.
	for i := 0; i < max(len(families[0]), len(families[1])); i++ {
		for _, ips := range families {
			if i < len(ips) {
				answer.ips = append(answer.ips, ips[i])
			}
		}
	}
	if len(answer.ips) == 0 {
		return nil
	}
	return answer
}

// Find the local source selected by the OS without sending any packets.
// Checking at dial time avoids a background network monitor on mobile.
func dnsSource() netip.Addr {
	c, err := net.DialUDP("udp4", nil, &net.UDPAddr{IP: net.IPv4(119, 29, 29, 99), Port: 443})
	if err != nil {
		return netip.Addr{}
	}
	defer c.Close()
	return c.LocalAddr().(*net.UDPAddr).AddrPort().Addr().Unmap()
}
