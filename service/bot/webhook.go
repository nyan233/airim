package bot

import (
	"bytes"
	"context"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"io"
	"mime"
	"net"
	"net/http"
	"net/netip"
	"net/url"
	"strconv"
	"strings"
	"time"

	"github.com/nyan233/airim/service/bot/client/model"
	"github.com/nyan233/airim/service/bot/client/pb"
	msg "github.com/nyan233/airim/service/message/client/pb"
	json "github.com/nyan233/jjs-go"
	"google.golang.org/protobuf/proto"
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

type sender struct {
	UserID string `json:"user_id"`
}

type eventData struct {
	InstallationID   string              `json:"installation_id"`
	ConversationType string              `json:"conversation_type,omitempty"`
	ConversationID   string              `json:"conversation_id,omitempty"`
	GroupID          string              `json:"group_id,omitempty"`
	MessageID        string              `json:"message_id,omitempty"`
	Sender           *sender             `json:"sender,omitempty"`
	Kind             msg.Kind            `json:"kind,omitempty"`
	Content          *msg.MessageContent `json:"content,omitempty"`
	ReceiveMode      string              `json:"receive_mode,omitempty"`
	CanSend          *bool               `json:"can_send_message,omitempty"`
	Name             string              `json:"name,omitempty"`
	Arguments        string              `json:"arguments,omitempty"`
}

type event struct {
	Version   int       `json:"schema_version"`
	ID        string    `json:"event_id"`
	Type      string    `json:"event_type"`
	BotID     string    `json:"bot_id"`
	Timestamp int64     `json:"timestamp_ms"`
	Data      eventData `json:"data"`
}

func (s *Server) payload(d destination, v *model.Delivery, entry *msg.Entry) ([]byte, error) {
	i := d.install
	data := eventData{InstallationID: i.Id}
	if v.EventType != "installation.removed" {
		data.ConversationType = scope(i.GroupId)
		data.ConversationID = i.ConversationId
		if i.GroupId != "" {
			data.GroupID = s.scoped("og_", d.merchant.Id, i.GroupId)
		}
		if strings.HasPrefix(v.EventType, "installation.") {
			data.ReceiveMode = pb.ReceiveMode(i.Mode).String()
			data.CanSend = &i.CanSendMessage
		}
		if v.ActorId != 0 && v.EventType != "message.revoked" {
			data.Sender = &sender{s.scoped("ou_", d.merchant.Id, strconv.FormatInt(v.ActorId, 10))}
		}
		if v.MsgId != 0 {
			data.MessageID = s.messageID(d, v.MsgId)
		}
		if len(v.Payload) > 0 {
			action := &pb.InteractionRequest{}
			if err := proto.Unmarshal(v.Payload, action); err != nil {
				return nil, err
			}
			data.Name = action.Name
			data.Arguments = action.Arguments
		}
		if entry != nil {
			data.Kind = entry.Kind
			data.Content = proto.Clone(entry.Content).(*msg.MessageContent)
			if rich := data.Content.GetRichText(); rich != nil {
				var plain strings.Builder
				for _, node := range rich.Nodes {
					plain.WriteString(node.Text)
				}
				data.Kind = msg.Kind_KIND_TEXT
				data.Content = &msg.MessageContent{Body: &msg.MessageContent_Text{Text: &msg.TextContent{Text: plain.String()}}}
			}
			if media := data.Content.GetMedia(); media != nil {
				media.ResourceId = s.scoped("or_", d.merchant.Id, media.ResourceId)
			}
		}
	}
	return json.Marshal(event{Version: 1, ID: v.EventId, Type: v.EventType, BotID: d.bot.Id, Timestamp: v.EventTime, Data: data})
}

func signature(secret, ts, nonce string, body []byte) string {
	mac := hmac.New(sha256.New, []byte(secret))
	fmt.Fprintf(mac, "%s\n%s\n", ts, nonce)
	mac.Write(body)
	return hex.EncodeToString(mac.Sum(nil))
}

func (s *Server) webhook(ctx context.Context, d destination, v *model.Delivery, entry *msg.Entry) (string, error) {
	if d.bot.WebhookUrl == "" {
		return "skipped", nil
	}
	if err := s.checkURL(d.bot.WebhookUrl); err != nil {
		return "pending", err
	}
	raw, err := s.payload(d, v, entry)
	if err != nil {
		return "failed", err
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, d.bot.WebhookUrl, bytes.NewReader(raw))
	if err != nil {
		return "failed", err
	}
	ts := strconv.FormatInt(time.Now().Unix(), 10)
	nonce := random("")
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("X-AirIM-Key-Id", d.bot.Id)
	req.Header.Set("X-AirIM-Timestamp", ts)
	req.Header.Set("X-AirIM-Nonce", nonce)
	req.Header.Set("X-AirIM-Signature", signature(s.signingKey(d.bot), ts, nonce, raw))
	res, err := s.http.Do(req)
	if err != nil {
		return "pending", err
	}
	defer res.Body.Close()
	if res.StatusCode == http.StatusTooManyRequests || res.StatusCode >= 500 {
		return "pending", errors.New("webhook unavailable")
	}
	if res.StatusCode == 204 || res.StatusCode == 202 {
		return "sent", nil
	}
	if res.StatusCode != 200 {
		return "failed", errors.New("webhook rejected")
	}
	if entry == nil && !strings.HasPrefix(v.EventType, "interaction.") {
		return "sent", nil
	}
	media, _, _ := mime.ParseMediaType(res.Header.Get("Content-Type"))
	switch media {
	case "application/json":
		body, err := io.ReadAll(io.LimitReader(res.Body, 65537))
		if err != nil || len(body) > 65536 {
			return "failed", errors.New("invalid webhook response")
		}
		reply, err := decodeBlock(body)
		if err != nil {
			return "failed", err
		}
		_, err = s.post(ctx, d, "reply/"+v.EventId, reply.Kind, reply.Content, false, v.ActorId)
		if err != nil {
			return "pending", err
		}
	case "text/event-stream":
		if err = s.streamReply(ctx, d, v, res.Body); err != nil {
			return "failed", err
		}
	default:
		return "failed", errors.New("unknown webhook response type")
	}
	return "sent", nil
}
