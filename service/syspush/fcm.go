package syspush

import (
	"bytes"
	"context"
	"errors"
	"io"
	"log/slog"
	"net/http"
	"os"
	"regexp"
	"strconv"
	"strings"
	"sync"
	"sync/atomic"
	"time"

	mq "github.com/nyan233/airim/infra/service/mq/client/pb"
	push "github.com/nyan233/airim/service/syspush/client"
	"github.com/nyan233/airim/service/syspush/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	jjs "github.com/nyan233/jjs-go"
	"golang.org/x/oauth2"
	"golang.org/x/oauth2/jwt"
)

const retryInterval = push.RetryInterval

type fcm struct {
	project                      string
	tokens                       oauth2.TokenSource
	http                         *http.Client
	mu                           sync.Mutex
	paused                       map[string]time.Time
	attempted, accepted, unknown atomic.Uint64
}

func newFCM(ctx context.Context) (*fcm, error) {
	project := os.Getenv("AIRIM_FCM_PROJECT_ID")
	var key struct {
		Project string `json:"project_id"`
		Email   string `json:"client_email"`
		Key     string `json:"private_key"`
		KeyID   string `json:"private_key_id"`
		Type    string `json:"type"`
	}
	data, err := os.ReadFile(os.Getenv("GOOGLE_APPLICATION_CREDENTIALS"))
	if err != nil || jjs.Unmarshal(data, &key) != nil || key.Type != "service_account" || key.Email == "" || key.Key == "" || key.Project != project || !regexp.MustCompile("^[a-z][a-z0-9-]{4,28}[a-z0-9]$").MatchString(project) {
		return nil, errors.New("invalid FCM service account or project configuration")
	}
	cfg := jwt.Config{Email: key.Email, PrivateKey: []byte(key.Key), PrivateKeyID: key.KeyID,
		Scopes: []string{"https://www.googleapis.com/auth/firebase.messaging"}, TokenURL: "https://oauth2.googleapis.com/token"}
	client := &http.Client{Timeout: 5 * time.Second, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}
	tokens := cfg.TokenSource(context.WithValue(ctx, oauth2.HTTPClient, client))
	return &fcm{project: project, http: client, tokens: tokens, paused: make(map[string]time.Time)}, nil
}

type object = map[string]any

func payload(m *mq.Message, p *pb.Push, t *userpb.ResolvedPushEndpoint, ttl int64) ([]byte, error) {
	title, body, tag, channel := p.Title, p.Body, p.ConversationRef, "airim_chat"
	english := strings.HasPrefix(strings.ToLower(t.Locale), "en")
	if tag == "" {
		tag = m.EventId[:min(len(m.EventId), 63)]
	}
	switch m.EventType {
	case push.Friend:
		title, body, channel = "AirIM", "你有新的好友申请", "airim_contact"
		if english {
			body = "You have a new friend request"
		}
	case push.Test:
		title, body, channel = "AirIM 推送测试", "测试编号 "+p.TestCode+"，无需回复", "airim_test"
		if english {
			title, body = "AirIM push test", "Test code "+p.TestCode+". No reply needed."
		}
	}
	alert := object{"title": title, "body": body}
	data := map[string]string{"version": "1", "kind": m.EventType, "notice_ref": m.EventId, "recipient_ref": m.PartitionKey}
	if p.ConversationRef != "" {
		data["conversation_ref"] = p.ConversationRef
	}
	if p.TestCode != "" {
		data["test_code"] = p.TestCode
	}
	msg := object{"fid": t.Fid, "data": data}
	seconds := strconv.FormatInt(ttl, 10)
	switch t.Platform {
	case "android":
		msg["notification"] = alert
		msg["android"] = object{"ttl": seconds + "s", "priority": "HIGH", "notification": object{"tag": tag, "channel_id": channel}}
	case "ios", "macos":
		aps := object{"alert": alert, "sound": "default", "thread-id": tag}
		msg["apns"] = object{"headers": object{"apns-collapse-id": tag, "apns-push-type": "alert", "apns-expiration": strconv.FormatInt(p.ExpiresAtMs/1000, 10)}, "payload": object{"aps": aps}}
	case "web":
		data["title"], data["body"] = title, body
		msg["webpush"] = object{"headers": object{"TTL": seconds, "Urgency": "high"}}
	default:
		return nil, errors.New("unsupported push platform")
	}
	return jjs.Marshal(object{"message": msg})
}

func (f *fcm) send(ctx context.Context, m *mq.Message, p *pb.Push, t *userpb.ResolvedPushEndpoint, now func() time.Time) string {
	if f.project != t.AppId {
		return "project_mismatch"
	}
	f.mu.Lock()
	paused := now().Before(f.paused[t.Platform])
	f.mu.Unlock()
	if paused {
		return "paused"
	}
	tok, err := f.tokens.Token()
	if err != nil || ctx.Err() != nil {
		return "before_send"
	}
	ttl := (p.ExpiresAtMs - now().UnixMilli()) / 1000
	if ttl < 1 {
		return "expired"
	}
	b, err := payload(m, p, t, ttl)
	if err != nil {
		return "invalid_payload"
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, "https://fcm.googleapis.com/v1/projects/"+f.project+"/messages:send", bytes.NewReader(b))
	if err != nil {
		return "invalid_request"
	}
	tok.SetAuthHeader(req)
	req.Header.Set("Content-Type", "application/json")
	f.attempted.Add(1)
	resp, err := f.http.Do(req)
	result := "unknown"
	if err == nil {
		defer resp.Body.Close()
		result = classify(resp, now())
		if resp.StatusCode == 401 || resp.StatusCode == 403 {
			f.mu.Lock()
			if f.paused == nil {
				f.paused = make(map[string]time.Time)
			}
			f.paused[t.Platform] = now().Add(retryInterval)
			f.mu.Unlock()
			slog.WarnContext(ctx, "FCM authorization rejected, platform paused", "platform", t.Platform, "http_status", resp.StatusCode)
		}
	}
	switch result {
	case "accepted":
		f.accepted.Add(1)
	case "unknown":
		f.unknown.Add(1)
	}
	// This entry is also counted by the administrator's test result query.
	slog.InfoContext(ctx, "FCM send "+m.EventId, "event_id", m.EventId, "fcm_result", result)
	return result
}

func classify(r *http.Response, now time.Time) string {
	b, _ := io.ReadAll(io.LimitReader(r.Body, 32<<10))
	if r.StatusCode == 200 {
		return "accepted"
	}
	if r.StatusCode == 404 {
		var envelope struct {
			Error struct {
				Details []struct {
					Code string `json:"errorCode"`
				} `json:"details"`
			} `json:"error"`
		}
		if jjs.Unmarshal(b, &envelope) == nil {
			for _, d := range envelope.Error.Details {
				if d.Code == "UNREGISTERED" {
					return "unregistered"
				}
			}
		}
	}
	if r.StatusCode == 429 || r.StatusCode == 500 || r.StatusCode == 503 {
		if after := r.Header.Get("Retry-After"); after != "" {
			if n, err := strconv.ParseInt(after, 10, 32); err == nil {
				if n < 0 || n > int64(retryInterval/time.Second) {
					return "rejected"
				}
			} else if at, err := http.ParseTime(after); err != nil || at.After(now.Add(retryInterval)) {
				return "rejected"
			}
		}
		return "retry"
	}
	if r.StatusCode >= 500 || r.StatusCode == 408 {
		return "unknown"
	}
	return "rejected"
}
