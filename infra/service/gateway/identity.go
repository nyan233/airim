package main

import (
	"container/list"
	"context"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"net"
	"net/http"
	"net/netip"
	"slices"
	"strconv"
	"strings"
	"sync"
	"time"

	"github.com/nyan233/airim/infra/rpc/rpcerror"
	jsoncodec "github.com/nyan233/jjs-go"
	"golang.org/x/sync/singleflight"
)

type identityEntry struct {
	key     [sha256.Size]byte
	id      int64
	expires time.Time
}

type identityCache struct {
	mu      sync.Mutex
	entries map[[sha256.Size]byte]*list.Element
	order   list.List
	probes  chan struct{}
	pending singleflight.Group
}

func newIdentityCache() *identityCache {
	return &identityCache{
		entries: make(map[[sha256.Size]byte]*list.Element),
		probes:  make(chan struct{}, 32),
	}
}

func (c *identityCache) get(key [sha256.Size]byte, now time.Time) (int64, bool) {
	c.mu.Lock()
	defer c.mu.Unlock()
	element := c.entries[key]
	if element == nil {
		return 0, false
	}
	entry := element.Value.(identityEntry)
	if !now.Before(entry.expires) {
		delete(c.entries, key)
		c.order.Remove(element)
		return 0, false
	}
	c.order.MoveToFront(element)
	return entry.id, true
}

func (c *identityCache) put(entry identityEntry) {
	c.mu.Lock()
	defer c.mu.Unlock()
	if element := c.entries[entry.key]; element != nil {
		element.Value = entry
		c.order.MoveToFront(element)
		return
	}
	c.entries[entry.key] = c.order.PushFront(entry)
	if len(c.entries) > 4096 {
		oldest := c.order.Back()
		delete(c.entries, oldest.Value.(identityEntry).key)
		c.order.Remove(oldest)
	}
}

type sessionInput struct {
	Token string `json:"session_token"`
}

func (g *gateway) subject(ctx context.Context, snapshot *catalogSnapshot, service string, r *http.Request, body []byte) (string, error) {
	domain := "user"
	if service == "merchant" || service == "bot" {
		domain = service
	}
	if service == "admin" {
		domain = "admin"
	}
	id, err := g.verifiedID(ctx, snapshot, domain, body)
	if err != nil {
		return "", err
	}
	if id > 0 {
		return domain + ":" + strconv.FormatInt(id, 10), nil
	}
	return "ip:" + clientIP(r, g.trustedProxies), nil
}

type identityStatus struct {
	Code int32 `json:"code"`
}

type principal struct {
	ID int64 `json:"id"`
}

var errIdentityUnavailable = errors.New("gateway session verification is unavailable")

// Identity is used only to select a shared quota. Each forwarded operation
// still carries its original payload and runs its own authorization checks.
func (g *gateway) verifiedID(ctx context.Context, snapshot *catalogSnapshot, domain string, body []byte) (int64, error) {
	var input sessionInput
	if err := jsoncodec.Unmarshal(body, &input); err != nil || input.Token == "" {
		return 0, nil
	}
	raw := input.Token
	method := "GetMyProfile"
	if domain == "admin" {
		method = "Me"
		var ok bool
		raw, ok = strings.CutPrefix(raw, "adm_")
		if !ok {
			return 0, nil
		}
	}
	botDomain := domain == "merchant" || domain == "bot"
	if botDomain {
		prefix := "bt_"
		if domain == "merchant" {
			prefix = "mer_"
		}
		var ok bool
		raw, ok = strings.CutPrefix(raw, prefix)
		if !ok {
			return 0, nil
		}
		method = "InspectCredential"
	}
	if len(raw) != 64 {
		return 0, nil
	}
	if _, err := hex.DecodeString(raw); err != nil {
		return 0, nil
	}
	if !botDomain && !snapshot.Routes[domain+"/"+method].public() {
		return 0, errIdentityUnavailable
	}
	key := sha256.Sum256([]byte(domain + ":" + input.Token))
	if id, ok := g.identities.get(key, time.Now()); ok {
		return id, nil
	}
	result, err, _ := g.identities.pending.Do(string(key[:]), func() (any, error) {
		if id, ok := g.identities.get(key, time.Now()); ok {
			return id, nil
		}
		id, err := g.lookupPrincipal(context.WithoutCancel(ctx), snapshot, domain, method, input)
		if err != nil {
			return nil, err
		}
		g.identities.put(identityEntry{key: key, id: id, expires: time.Now().Add(5 * time.Second)})
		return id, nil
	})
	if err != nil {
		return 0, err
	}
	return result.(int64), nil
}

func (g *gateway) lookupPrincipal(ctx context.Context, snapshot *catalogSnapshot, domain, method string, input sessionInput) (int64, error) {
	select {
	case g.identities.probes <- struct{}{}:
		defer func() { <-g.identities.probes }()
	default:
		return 0, errIdentityUnavailable
	}
	probeCtx, cancel := context.WithTimeout(ctx, 750*time.Millisecond)
	defer cancel()
	service := domain
	if domain == "merchant" {
		service = "bot"
	}
	address, err := g.discoverAddress(probeCtx, snapshot, service)
	if err != nil {
		return 0, err
	}
	request, err := jsoncodec.Marshal(input)
	if err != nil {
		return 0, err
	}
	response, err := g.call(probeCtx, address, service, method, request)
	if err != nil {
		return 0, err
	}
	return parsePrincipal(domain, response)
}

func parsePrincipal(domain string, response []byte) (int64, error) {
	var identity principal
	var status identityStatus
	if domain == "merchant" || domain == "bot" {
		var reply struct {
			ID     int64          `json:"id"`
			Status identityStatus `json:"status"`
		}
		if err := jsoncodec.Unmarshal(response, &reply); err != nil {
			return 0, errIdentityUnavailable
		}
		identity.ID, status = reply.ID, reply.Status
	} else if domain == "admin" {
		var reply struct {
			Account principal      `json:"account"`
			Status  identityStatus `json:"status"`
		}
		if err := jsoncodec.Unmarshal(response, &reply); err != nil {
			return 0, errIdentityUnavailable
		}
		identity, status = reply.Account, reply.Status
	} else {
		var reply struct {
			Profile principal      `json:"profile"`
			Status  identityStatus `json:"status"`
		}
		if err := jsoncodec.Unmarshal(response, &reply); err != nil {
			return 0, errIdentityUnavailable
		}
		identity, status = reply.Profile, reply.Status
	}
	if status.Code == rpcerror.SystemError || (status.Code == rpcerror.Success && identity.ID <= 0) {
		return 0, errIdentityUnavailable
	}
	if status.Code != rpcerror.Success {
		return 0, nil
	}
	return identity.ID, nil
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
