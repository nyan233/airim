package bot

import (
	"bytes"
	"fmt"
	"io"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/metrics"
	"github.com/nyan233/airim/service/bot/client/model"
)

func TestWebhookAcknowledgementMetrics(t *testing.T) {
	for _, tc := range []struct {
		status                    int
		media, body, code, result string
	}{
		{204, "", "", "none", "ok"},
		{202, "application/json", `{"code":0}`, "0", "ok"},
		{200, "application/json", `{"code":-12}`, "-12", "data_error"},
		{503, "application/json", `{"data_code":443}`, "443", "http_error"},
		{400, "text/plain", "bad", "none", "http_error"},
		{200, "application/json", `{"kind":1,"content":{"text":{"text":"must not post"}}}`, "none", "ok"},
		{200, "text/event-stream", "event: block\n\n", "none", "ok"},
		{200, "application/json", "{", "invalid", "invalid_response"},
		{200, "application/json", strings.Repeat("a", 65537), "invalid", "invalid_response"},
	} {
		t.Run(fmt.Sprintf("%d_%s_%s", tc.status, tc.result, tc.code), func(t *testing.T) {
			h := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				w.Header().Set("Content-Type", tc.media)
				w.WriteHeader(tc.status)
				_, _ = io.WriteString(w, tc.body)
				if tc.media == "text/event-stream" {
					w.(http.Flusher).Flush()
					select {
					case <-r.Context().Done():
					case <-time.After(2 * time.Second):
						t.Error("webhook waited on the stream")
					}
				}
			}))
			defer h.Close()
			ctx := metrics.WithRegistry(t.Context())
			s := &Server{webhooks: newWebhookMetrics(ctx), localWebhook: h.URL}
			s.http = s.webhookClient()
			defer s.http.CloseIdleConnections()
			d := sampleDestination()
			d.bot.WebhookUrl = h.URL
			// A legacy command response must never be interpreted as a reply.
			v := &model.Delivery{EventId: "evt_private", EventType: "interaction.command", ActorId: 45}
			state, err := s.webhook(ctx, d, v, nil)
			if (state == "sent") != (tc.result == "ok") || (err == nil) != (tc.result == "ok") {
				t.Fatalf("state=%s err=%v", state, err)
			}
			data, err := metrics.Text(metrics.Registry(ctx))
			if err != nil {
				t.Fatal(err)
			}
			for _, want := range []string{"airim_bot_webhook_requests_total{", `merchant_id="7"`, `bot_id="bot_sample"`, fmt.Sprintf(`http_code="%d"`, tc.status), `data_code="` + tc.code + `"`, `result="` + tc.result + `"`, "airim_bot_webhook_duration_seconds_count{"} {
				if !bytes.Contains(data, []byte(want)) {
					t.Errorf("missing metric %s", want)
				}
			}
			if bytes.Contains(data, []byte(v.EventId)) || bytes.Contains(data, []byte(h.URL)) {
				t.Fatal("event ID or endpoint in metrics")
			}
		})
	}
}
