package core

import (
	"bytes"
	"context"
	"io"
	"mime"
	"net/http"
	"net/netip"
	"net/url"
	"strconv"
	"strings"
	"sync"
	"time"

	dns "golang.org/x/net/dns/dnsmessage"
)

const dohMediaType = "application/dns-message"

func validDoHURL(endpoint string) bool {
	u, err := url.Parse(endpoint)
	if err != nil || u.Scheme != "https" || u.Hostname() == "" || u.User != nil ||
		strings.ContainsAny(endpoint, "#{}") || strings.HasSuffix(u.Host, ":") || u.Query().Has("dns") {
		return false
	}
	if u.Port() != "" {
		port, err := strconv.ParseUint(u.Port(), 10, 16)
		return err == nil && port != 0
	}
	return true
}

// RFC 8484 POST carries one DNS wire message per request. Use ID zero and
// correlate by HTTP exchange and question. A failure of one family is local.
func queryDoH(ctx context.Context, client *http.Client, endpoint, host string) *dnsAnswer {
	name, err := dns.NewName(strings.TrimSuffix(host, ".") + ".")
	if err != nil {
		return nil
	}
	var families [2]dnsAnswer
	var wg sync.WaitGroup
	for i, typ := range []dns.Type{dns.TypeA, dns.TypeAAAA} {
		wg.Go(func() {
			q := dns.Question{Name: name, Type: typ, Class: dns.ClassINET}
			families[i] = exchangeDoH(ctx, client, endpoint, q)
		})
	}
	wg.Wait()
	return mergeDNSAnswers(families)
}

func exchangeDoH(ctx context.Context, client *http.Client, endpoint string, q dns.Question) dnsAnswer {
	query := dns.Message{Header: dns.Header{RecursionDesired: true}, Questions: []dns.Question{q}}
	wire, err := query.Pack()
	if err != nil {
		return dnsAnswer{}
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, endpoint, bytes.NewReader(wire))
	if err != nil {
		return dnsAnswer{}
	}
	req.Header.Set("Content-Type", dohMediaType)
	req.Header.Set("Accept", dohMediaType)
	resp, err := client.Do(req)
	if err != nil {
		return dnsAnswer{}
	}
	defer resp.Body.Close()
	mediaType, _, err := mime.ParseMediaType(resp.Header.Get("Content-Type"))
	if err != nil || mediaType != dohMediaType || resp.StatusCode/100 != 2 {
		return dnsAnswer{}
	}
	const maxWire = 65535
	body, err := io.ReadAll(io.LimitReader(resp.Body, maxWire+1))
	if err != nil || len(body) > maxWire {
		return dnsAnswer{}
	}
	var msg dns.Message
	if err := msg.Unpack(body); err != nil || !msg.Response || msg.ID != 0 || msg.OpCode != 0 ||
		msg.Truncated || msg.RCode != dns.RCodeSuccess || len(msg.Questions) != 1 {
		return dnsAnswer{}
	}
	got := msg.Questions[0]
	if got.Class != q.Class || got.Type != q.Type || !strings.EqualFold(got.Name.String(), q.Name.String()) {
		return dnsAnswer{}
	}
	return applyDoHCacheHeaders(dohRecords(q, msg.Answers), resp.Header)
}

// Only accept addresses at the end of the queried name's CNAME chain.
// Servers may return the records out of order.
func dohRecords(q dns.Question, records []dns.Resource) dnsAnswer {
	aliases := make(map[string]dns.Resource)
	for _, rr := range records {
		if rr.Header.Class == q.Class && rr.Header.Type == dns.TypeCNAME {
			aliases[strings.ToLower(rr.Header.Name.String())] = rr
		}
	}
	name := strings.ToLower(q.Name.String())
	answer := dnsAnswer{ttl: time.Duration(1<<32-1) * time.Second}
	for hops := 0; ; hops++ {
		rr, ok := aliases[name]
		if !ok {
			break
		}
		if hops >= len(aliases) {
			return dnsAnswer{} // CNAME loop
		}
		answer.ttl = min(answer.ttl, time.Duration(rr.Header.TTL)*time.Second)
		name = strings.ToLower(rr.Body.(*dns.CNAMEResource).CNAME.String())
	}
	seen := make(map[netip.Addr]bool)
	for _, rr := range records {
		if rr.Header.Class != q.Class || rr.Header.Type != q.Type || !strings.EqualFold(rr.Header.Name.String(), name) {
			continue
		}
		var ip netip.Addr
		switch data := rr.Body.(type) {
		case *dns.AResource:
			ip = netip.AddrFrom4(data.A)
		case *dns.AAAAResource:
			ip = netip.AddrFrom16(data.AAAA)
		}
		if !publicAddress(ip) || ip.Is4In6() {
			continue
		}
		answer.ttl = min(answer.ttl, time.Duration(rr.Header.TTL)*time.Second)
		if !seen[ip] {
			seen[ip] = true
			answer.ips = append(answer.ips, ip)
		}
	}
	return answer
}

// Account for HTTP caches before applying the local TTL cap (RFC 8484 §5.1).
func applyDoHCacheHeaders(answer dnsAnswer, headers http.Header) dnsAnswer {
	for _, value := range headers.Values("Cache-Control") {
		for directive := range strings.SplitSeq(value, ",") {
			key, param, _ := strings.Cut(strings.TrimSpace(directive), "=")
			switch strings.ToLower(key) {
			case "no-cache", "no-store":
				answer.ttl = 0
			case "max-age":
				seconds, _ := strconv.ParseUint(strings.Trim(param, "\""), 10, 32)
				answer.ttl = min(answer.ttl, time.Duration(seconds)*time.Second)
			}
		}
	}
	if raw := headers.Get("Age"); raw != "" {
		age, err := strconv.ParseUint(raw, 10, 32)
		elapsed := time.Duration(age) * time.Second
		if err != nil || (elapsed > 0 && elapsed >= answer.ttl) {
			return dnsAnswer{} // An expired cached response is not a fresh zero-TTL answer.
		}
		answer.ttl -= elapsed
	}
	return answer
}
