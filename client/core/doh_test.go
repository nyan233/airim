//go:build !js

package core

import (
	"context"
	"errors"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"net/netip"
	"slices"
	"strings"
	"sync/atomic"
	"testing"
	"time"

	dns "golang.org/x/net/dns/dnsmessage"
	"google.golang.org/protobuf/proto"
)

func TestDoHOptions(t *testing.T) {
	g, _ := NewGateway("https://im.example.com")
	for _, opts := range []RuntimeOptions{
		{DoHURL: "http://resolver.example.org/dns-query"},
		{DoHURL: "https:///no-host"},
		{DoHURL: "https://resolver.example.org:65536/"},
		{DoHURL: "https://user@resolver.example.org/"},
		{DoHURL: "https://resolver.example.org/dns-query{?dns}"},
		{DoHURL: "https://resolver.example.org/dns-query?dns=sample"},
		{DoHURL: "https://resolver.example.org/", TencentHTTPDNSToken: "fixture-only"},
	} {
		r, err := NewRuntime(g, &opts)
		if err == nil {
			r.Close()
			t.Fatal("accepted invalid or conflicting resolver settings")
		}
		if strings.Contains(err.Error(), "resolver.example.org") || strings.Contains(err.Error(), "fixture-only") {
			t.Fatal("error disclosed resolver configuration")
		}
	}
	for _, raw := range []string{"", "  ", " https://[::1]:8443/dns-query ", "https://resolver.example.org/route?p=1"} {
		r, err := NewRuntime(g, &RuntimeOptions{DoHURL: raw})
		if err != nil {
			t.Fatal(err)
		}
		if (r.network.dns != nil) != (strings.TrimSpace(raw) != "") {
			t.Fatalf("wrong route for %q", raw)
		}
		r.Close()
	}
}

func TestDoHLookup(t *testing.T) {
	var v4, v6 atomic.Int32
	resolver := httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter, req *http.Request) {
		if req.Method != "POST" || req.RequestURI != "/custom?profile=1" ||
			req.Header.Get("Content-Type") != dohMediaType || req.Header.Get("Accept") != dohMediaType ||
			req.Header.Get("IM_SESSION_ID") != "" || req.Header.Get("Cookie") != "" {
			t.Error("unexpected DoH request")
		}
		body, err := io.ReadAll(req.Body)
		var msg dns.Message
		if err != nil || msg.Unpack(body) != nil || msg.ID != 0 || !msg.RecursionDesired || msg.Response || len(msg.Questions) != 1 {
			t.Error("invalid DNS question")
			return
		}
		q := msg.Questions[0]
		if q.Name.String() != "im.example.com." || q.Class != dns.ClassINET {
			t.Error("unexpected DNS name or class")
		}
		target := dns.MustNewName("cdn.example.com.")
		ip := dns.Resource{Header: dns.ResourceHeader{Name: target, Class: q.Class, TTL: 90}}
		switch q.Type {
		case dns.TypeA:
			v4.Add(1)
			ip.Body = &dns.AResource{A: [4]byte{1, 1, 1, 1}}
		case dns.TypeAAAA:
			v6.Add(1)
			ip.Body = &dns.AAAAResource{AAAA: netip.MustParseAddr("2606:4700:4700::1111").As16()}
		default:
			t.Error("unexpected query type")
			return
		}
		msg.Response = true
		msg.Answers = []dns.Resource{ip, ip, {
			Header: dns.ResourceHeader{Name: q.Name, Class: q.Class, TTL: 45},
			Body:   &dns.CNAMEResource{CNAME: dns.MustNewName("CDN.example.com.")},
		}}
		response, err := msg.Pack()
		if err != nil {
			t.Error(err)
			return
		}
		w.Header().Set("Content-Type", dohMediaType)
		w.Header().Set("Age", "5")
		w.Write(response)
	}))
	defer resolver.Close()
	g, _ := NewGateway("https://im.example.com")
	g.http.Transport = &http.Transport{}
	r, err := NewRuntime(g, &RuntimeOptions{DoHURL: resolver.URL + "/custom?profile=1"})
	if err != nil {
		t.Fatal(err)
	}
	defer r.Close()
	if state, _ := proto.Marshal(r.Snapshot()); strings.Contains(string(state), "profile=1") {
		t.Fatal("resolver endpoint persisted in snapshot")
	}
	d := r.network.dns
	d.client.Transport = resolver.Client().Transport
	lookup := func() *dnsAnswer { return d.lookup(t.Context(), d.gateway, netip.Addr{}) }
	got := lookup()
	want := []netip.Addr{netip.MustParseAddr("1.1.1.1"), netip.MustParseAddr("2606:4700:4700::1111")}
	if got == nil || !slices.Equal(got.ips, want) || got.ttl != 40*time.Second || lookup() != got {
		t.Fatalf("unexpected DNS response or cache miss: %+v", got)
	}
	if err := r.SetProxy("127.0.0.1:1080"); err != nil || lookup() != nil || v4.Load() != 1 || v6.Load() != 1 {
		t.Fatal("additional DNS traffic or lookup while proxied", err)
	}
}

func TestDoHResponseChecks(t *testing.T) {
	q := dns.Question{Name: dns.MustNewName("im.example.com."), Class: dns.ClassINET, Type: dns.TypeA}
	for _, test := range []string{"redirect", "json", "oversize", "bad-wire", "id", "query", "truncated", "rcode",
		"wrong-host", "wrong-family", "private", "unrelated", "loop", "max-age", "expired", "no-store", "ttl-zero"} {
		t.Run(test, func(t *testing.T) {
			client := newDNSClient()
			client.Transport = dnsTransport(func(req *http.Request) (*http.Response, error) {
				if req.URL.Host != "resolver.example.org" {
					t.Fatal("followed resolver redirect")
				}
				ip := &dns.AResource{A: [4]byte{8, 8, 8, 8}}
				msg := dns.Message{
					Header:    dns.Header{Response: true},
					Questions: []dns.Question{q},
					Answers:   []dns.Resource{{Header: dns.ResourceHeader{Name: q.Name, Class: q.Class, TTL: 120}, Body: ip}},
				}
				header := http.Header{"Content-Type": {dohMediaType}}
				switch test {
				case "redirect":
					header.Set("Location", "https://redirect.example.org")
					return &http.Response{StatusCode: 302, Header: header, Body: http.NoBody}, nil
				case "json":
					header.Set("Content-Type", "application/dns-json")
				case "id":
					msg.ID++
				case "query":
					msg.Response = false
				case "truncated":
					msg.Truncated = true
				case "rcode":
					msg.RCode = dns.RCodeNameError
				case "wrong-host":
					msg.Questions[0].Name = dns.MustNewName("other.example.com.")
				case "wrong-family":
					msg.Questions[0].Type = dns.TypeAAAA
				case "private":
					ip.A[0] = 10
				case "unrelated":
					msg.Answers[0].Header.Name = dns.MustNewName("other.example.com.")
				case "loop":
					msg.Answers[0].Body = &dns.CNAMEResource{CNAME: q.Name}
				case "max-age":
					header.Set("Cache-Control", "public, max-age=60")
					header.Set("Age", "19")
				case "expired":
					header.Set("Age", "120")
				case "no-store":
					header.Set("Cache-Control", "no-store")
				case "ttl-zero":
					msg.Answers[0].Header.TTL = 0
				}
				wire, err := msg.Pack()
				if err != nil {
					return nil, err
				}
				if test == "oversize" {
					wire = append(wire, make([]byte, 65536)...)
				}
				if test == "bad-wire" {
					wire = wire[:10]
				}
				resp := dnsResponse(string(wire))
				resp.Header = header
				return resp, nil
			})
			got := exchangeDoH(t.Context(), client, "https://resolver.example.org/", q)
			switch test {
			case "max-age":
				if len(got.ips) != 1 || got.ttl != 41*time.Second {
					t.Fatalf("wrong lifetime: %+v", got)
				}
			case "no-store", "ttl-zero":
				if len(got.ips) != 1 || got.ttl != 0 {
					t.Fatalf("expected a one-use answer: %+v", got)
				}
			default:
				if len(got.ips) != 0 {
					t.Fatal("invalid response accepted")
				}
			}
		})
	}
}

func TestDoHDialAndFallback(t *testing.T) {
	g, _ := NewGateway("https://im.example.com")
	var dials []string
	g.http.Transport = &http.Transport{DialContext: func(ctx context.Context, network, address string) (net.Conn, error) {
		dials = append(dials, address)
		return nil, errors.New("offline")
	}}
	r, err := NewRuntime(g, &RuntimeOptions{DoHURL: "https://resolver.example.org/dns-query"})
	if err != nil {
		t.Fatal(err)
	}
	defer r.Close()
	d := r.network.dns
	var queries atomic.Int32
	d.client.Transport = dnsTransport(func(req *http.Request) (*http.Response, error) {
		queries.Add(1)
		var msg dns.Message
		body, _ := io.ReadAll(req.Body)
		if msg.Unpack(body) != nil || msg.Questions[0].Type != dns.TypeA {
			return nil, errors.New("AAAA unavailable")
		}
		msg.Response = true
		msg.Answers = []dns.Resource{{
			Header: dns.ResourceHeader{Name: msg.Questions[0].Name, Class: dns.ClassINET, TTL: 0},
			Body:   &dns.AResource{A: [4]byte{1, 1, 1, 1}},
		}}
		wire, _ := msg.Pack()
		resp := dnsResponse(string(wire))
		resp.Header.Set("Content-Type", dohMediaType)
		return resp, nil
	})
	const target = "im.example.com:8443"
	for range 2 {
		_, _ = d.dialContext(t.Context(), "tcp", target)
	}
	if queries.Load() != 4 || !slices.Equal(dials, []string{"1.1.1.1:8443", target, "1.1.1.1:8443", target}) {
		t.Fatalf("unexpected reuse, partial answer or fallback: %d %v", queries.Load(), dials)
	}
}
