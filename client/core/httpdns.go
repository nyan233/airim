package core

import (
	"context"
	"errors"
	"net"
	"net/http"
	"net/netip"
	"net/url"
	"strings"
	"sync"
	"time"
)

type dnsQuery func(context.Context, *http.Client, string) *dnsAnswer

func (opts *RuntimeOptions) dnsQuery() (dnsQuery, error) {
	if opts == nil {
		return nil, nil
	}
	token := strings.TrimSpace(opts.TencentHTTPDNSToken)
	endpoint := strings.TrimSpace(opts.DoHURL)
	switch {
	case token != "" && endpoint != "":
		return nil, errors.New("configure only one of DoH and Tencent HTTPDNS")
	case endpoint != "":
		if !validDoHURL(endpoint) {
			return nil, errors.New("invalid DoH endpoint: expected an HTTPS URL for DNS POST requests")
		}
		return func(ctx context.Context, client *http.Client, host string) *dnsAnswer {
			return queryDoH(ctx, client, endpoint, host)
		}, nil
	case token != "":
		return func(ctx context.Context, client *http.Client, host string) *dnsAnswer {
			return queryTencentDNS(ctx, client, token, host)
		}, nil
	default:
		return nil, nil
	}
}

// Resolver traffic must not recurse through the application dialer, send
// application cookies or follow redirects to another endpoint.
func newDNSClient() *http.Client {
	return &http.Client{
		Transport:     &http.Transport{IdleConnTimeout: 90 * time.Second, MaxIdleConnsPerHost: 2, ForceAttemptHTTP2: true},
		Timeout:       1500 * time.Millisecond,
		CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse },
	}
}

type dnsAnswer struct {
	ips []netip.Addr
	ttl time.Duration
}

// Try the other family before another address from the same family.
func mergeDNSAnswers(families [2]dnsAnswer) *dnsAnswer {
	answer := &dnsAnswer{ttl: 10 * time.Minute}
	for _, family := range families {
		if len(family.ips) != 0 {
			answer.ttl = min(answer.ttl, family.ttl)
		}
	}
	for i := 0; i < max(len(families[0].ips), len(families[1].ips)); i++ {
		for _, family := range families {
			if i < len(family.ips) {
				answer.ips = append(answer.ips, family.ips[i])
			}
		}
	}
	if len(answer.ips) == 0 {
		return nil
	}
	return answer
}

// Ask the OS for the default IPv4 source without sending any packets.
func dnsSource() netip.Addr {
	c, err := net.DialUDP("udp4", nil, &net.UDPAddr{IP: net.IPv4(192, 0, 2, 1), Port: 443})
	if err != nil {
		return netip.Addr{}
	}
	defer c.Close()
	return c.LocalAddr().(*net.UDPAddr).AddrPort().Addr().Unmap()
}

// One resolver per runtime. Only TCP destinations change. net/http retains
// the original URL, Host, TLS server name, certificate checks and S3 signature.
type httpDNS struct {
	ctx              context.Context
	query            dnsQuery
	client           *http.Client
	direct           *http.Transport
	base             *http.Transport
	gateway, objects string

	mu      sync.Mutex
	broker  string
	proxied bool
	source  netip.Addr
	cache   map[string]*dnsEntry
}

type dnsEntry struct {
	answer                  *dnsAnswer
	expires, refresh, retry time.Time
	pending                 *dnsLookup
	cancel                  context.CancelFunc
}

type dnsLookup struct {
	done     chan struct{}
	uncached *dnsAnswer // TTL zero is usable only by waiters on this query.
}

func (r *Runtime) newHTTPDNS(query dnsQuery) *httpDNS {
	if query == nil {
		return nil
	}
	gateway, err := url.Parse(r.endpoint)
	if err != nil || gateway.Scheme != "https" || !dnsHostname(gateway.Hostname()) {
		return nil
	}
	base := r.network.base
	if base == nil {
		base = http.DefaultTransport
	}
	t, ok := base.(*http.Transport)
	if !ok {
		return nil
	}
	d := &httpDNS{
		ctx: r.ctx, query: query, client: newDNSClient(), gateway: gateway.Hostname(),
		base: t, direct: t.Clone(), cache: make(map[string]*dnsEntry),
	}
	if u, err := url.Parse(r.storageOrigin(gateway)); err == nil && u.Scheme == "https" && dnsHostname(u.Hostname()) {
		d.objects = u.Host
	}
	d.direct.Proxy = nil
	d.direct.DialContext = d.dialContext
	return d
}

func dnsHostname(host string) bool {
	host = strings.ToLower(strings.TrimSuffix(host, "."))
	if _, err := netip.ParseAddr(host); err == nil || !strings.Contains(host, ".") {
		return false
	}
	for _, suffix := range []string{".localhost", ".local", ".lan", ".internal", ".home.arpa", ".localdomain"} {
		if strings.HasSuffix(host, suffix) {
			return false
		}
	}
	return host != "home.arpa"
}

func (d *httpDNS) handles(req *http.Request) bool {
	host := strings.ToLower(req.URL.Hostname())
	if req.URL.Scheme != "https" || !dnsHostname(host) {
		return false
	}
	if d.base.Proxy != nil {
		if proxy, err := d.base.Proxy(req); err != nil || proxy != nil {
			return false
		}
	}
	d.mu.Lock()
	defer d.mu.Unlock()
	return host == d.gateway || req.URL.Host == d.objects || host == d.broker
}

func (d *httpDNS) setBroker(host string) {
	d.mu.Lock()
	defer d.mu.Unlock()
	host = strings.ToLower(host)
	if d.broker != host {
		if e := d.cache[d.broker]; e != nil && d.broker != d.gateway && d.broker != d.objects {
			if e.cancel != nil {
				e.cancel()
			}
			delete(d.cache, d.broker)
		}
		d.broker = host
	}
}

func (d *httpDNS) resetLocked() {
	for _, e := range d.cache {
		if e.cancel != nil {
			e.cancel()
		}
	}
	clear(d.cache)
	d.client.CloseIdleConnections()
}

func (d *httpDNS) setProxy(enabled bool) {
	d.mu.Lock()
	d.proxied = enabled
	d.resetLocked()
	d.mu.Unlock()
	d.direct.CloseIdleConnections()
}

// Concurrent cold dials wait for the same lookup. Once 75% of the TTL
// has elapsed, a new dial refreshes in the background while the answer
// remains valid. A healthy idle app needs no timers or periodic requests.
func (d *httpDNS) lookup(ctx context.Context, host string, source netip.Addr) *dnsAnswer {
	d.mu.Lock()
	if d.proxied || d.ctx.Err() != nil || ctx.Err() != nil {
		d.mu.Unlock()
		return nil
	}
	if source != d.source {
		d.resetLocked()
		d.source = source
	}
	e := d.cache[host]
	if e == nil {
		e = &dnsEntry{}
		d.cache[host] = e
	}
	now := time.Now()
	if e.pending == nil && !now.Before(e.refresh) && !now.Before(e.retry) {
		var queryCtx context.Context
		queryCtx, e.cancel = context.WithCancel(d.ctx)
		e.pending = &dnsLookup{done: make(chan struct{})}
		go d.refresh(queryCtx, host, e)
	}
	pending := e.pending
	if now.Before(e.expires) {
		defer d.mu.Unlock()
		return e.answer
	}
	d.mu.Unlock()
	if pending == nil {
		return nil
	}

	select {
	case <-ctx.Done():
		return nil
	case <-pending.done:
		d.mu.Lock()
		defer d.mu.Unlock()
		if d.cache[host] != e {
			return nil
		}
		if time.Now().Before(e.expires) {
			return e.answer
		}
		return pending.uncached
	}
}

func (d *httpDNS) refresh(ctx context.Context, host string, e *dnsEntry) {
	answer := d.query(ctx, d.client, host)
	d.mu.Lock()
	defer d.mu.Unlock()
	e.cancel()
	e.cancel = nil
	pending := e.pending
	defer close(pending.done)
	e.pending = nil
	now := time.Now()
	if answer == nil {
		e.retry = now.Add(5 * time.Second)
		return
	}
	if answer.ttl == 0 {
		pending.uncached = answer
		*e = dnsEntry{}
		return
	}
	e.answer = answer
	e.expires = now.Add(answer.ttl)
	e.refresh = now.Add(answer.ttl * 3 / 4)
	e.retry = now.Add(min(5*time.Second, answer.ttl*3/4))
}

// A SOCKS5 switch can cancel an outstanding query or interrupt a series
// of failed IPs. Do not interpret that as permission to dial directly.
func (d *httpDNS) dial(ctx context.Context, network, address string) (net.Conn, error) {
	if err := ctx.Err(); err != nil {
		return nil, err
	}
	d.mu.Lock()
	stopped := d.proxied || d.ctx.Err() != nil
	d.mu.Unlock()
	if stopped {
		return nil, context.Canceled
	}
	if d.base.DialContext != nil {
		return d.base.DialContext(ctx, network, address)
	}
	return (&net.Dialer{Timeout: 30 * time.Second}).DialContext(ctx, network, address)
}

func (d *httpDNS) dialContext(ctx context.Context, network, address string) (net.Conn, error) {
	host, port, err := net.SplitHostPort(address)
	if err != nil {
		return nil, err
	}
	host = strings.ToLower(host)
	answer := d.lookup(ctx, host, dnsSource())
	if answer != nil {
		// Reserve time for the system resolver even on an 8s MQTT connect.
		ipCtx, cancel := context.WithTimeout(ctx, 3*time.Second)
		defer cancel()
		for _, ip := range answer.ips {
			if ipCtx.Err() != nil {
				break
			}
			attempt, stop := context.WithTimeout(ipCtx, 1200*time.Millisecond)
			conn, err := d.dial(attempt, network, net.JoinHostPort(ip.String(), port))
			stop()
			if err == nil {
				return conn, nil
			}
		}
		if ctx.Err() == nil {
			d.mu.Lock()
			if e := d.cache[host]; e != nil && e.answer == answer {
				e.expires, e.refresh = time.Time{}, time.Time{}
			}
			d.mu.Unlock()
		}
	}
	return d.dial(ctx, network, address)
}
