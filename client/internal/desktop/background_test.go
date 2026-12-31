package desktop

import (
	"context"
	"encoding/base64"
	"fmt"
	"io"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync/atomic"
	"testing"
	"time"

	"github.com/coder/websocket"
	"github.com/eclipse/paho.mqtt.golang/packets"
	"github.com/nyan233/airim/client/internal/binding"
	"github.com/nyan233/airim/client/pb"
	call "github.com/nyan233/airim/client/pb/call"
	msg "github.com/nyan233/airim/client/pb/message"
	mqtt "github.com/nyan233/airim/client/pb/mqtt"
	jjs "github.com/nyan233/jjs-go"
)

// A loopback broker exercises the real WebSocket subscription and the Go
// background Runtime. There is no Flutter client, page consumer or device.
func TestBackgroundDelivery(t *testing.T) {
	s := testStore(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()
	var subscribed, confirmed, markRead, reconciled atomic.Int64
	var watermark atomic.Int64
	watermark.Store(1000)
	publish := make(chan *mqtt.Notification, 4)
	alert, ring, quiet := make(chan string, 2), make(chan string, 2), make(chan string, 2)
	ack := make(chan struct{}, 1)
	message := func(i int64) *msg.Entry {
		return &msg.Entry{MsgId: i, SenderId: 8, SentAtMs: 1700000000000 + i, Kind: msg.Kind_KIND_TEXT, Content: &msg.MessageContent{Body: &msg.MessageContent_Text{Text: &msg.TextContent{Text: "fixture"}}}}
	}
	wait := func(fn func() bool) {
		t.Helper()
		for !fn() {
			select {
			case <-ctx.Done():
				t.Fatalf("timeout: subscriptions=%d confirmed=%d alerts=%d rings=%d", subscribed.Load(), confirmed.Load(), len(alert), len(ring))
			case <-time.After(10 * time.Millisecond):
			}
		}
	}
	mux := http.NewServeMux()
	mux.HandleFunc("/mqtt", func(w http.ResponseWriter, r *http.Request) {
		ws, err := websocket.Accept(w, r, &websocket.AcceptOptions{Subprotocols: []string{"mqtt"}})
		if err != nil {
			return
		}
		defer ws.CloseNow()
		conn := websocket.NetConn(ctx, ws, websocket.MessageBinary)
		if _, err = packets.ReadPacket(conn); err != nil {
			return
		}
		if err = packets.NewControlPacket(packets.Connack).Write(conn); err != nil {
			return
		}
		pkt, err := packets.ReadPacket(conn)
		if err != nil {
			return
		}
		sub, ok := pkt.(*packets.SubscribePacket)
		if !ok || len(sub.Topics) != 1 {
			return
		}
		reply := packets.NewControlPacket(packets.Suback).(*packets.SubackPacket)
		reply.MessageID = sub.MessageID
		reply.ReturnCodes = []byte{1}
		if err = reply.Write(conn); err != nil {
			return
		}
		subscribed.Add(1)
		for {
			select {
			case <-ctx.Done():
				return
			case n := <-publish:
				if n == nil {
					return
				}
				p := packets.NewControlPacket(packets.Publish).(*packets.PublishPacket)
				p.TopicName = sub.Topics[0]
				p.Payload = encode(n)
				if err = p.Write(conn); err != nil {
					return
				}
			}
		}
	})
	mux.HandleFunc("/api/", func(w http.ResponseWriter, r *http.Request) {
		if r.Header.Get("IM_SESSION_ID") != "fixture" {
			t.Error("lost host credentials")
			w.WriteHeader(401)
			return
		}
		body, _ := io.ReadAll(r.Body)
		w.Header().Set("Content-Type", "application/json")
		var result any = struct{}{}
		switch r.URL.Path {
		case "/api/message/ListConversations":
			fmt.Fprintf(w, `{"conversations":[{"id":1,"peer_id":8,"latest_msg_id":%d,"latest_revocation_seq":0}]}`, watermark.Load())
			return
		case "/api/message/ListGroupConversations":
			// A reconnect must finish listing private conversations before
			// the broker publishes the next, genuinely realtime message.
			reconciled.Store(subscribed.Load())
		case "/api/message/GetReadState":
			io.WriteString(w, `{"own":{"read_through":0}}`)
			return
		case "/api/message/MarkRead":
			markRead.Add(1)
		case "/api/message/Sync":
			var input struct {
				After int64 `json:"after"`
			}
			if err := jjs.Unmarshal(body, &input); err != nil {
				t.Error(err)
				return
			}
			limit := min(input.After+50, watermark.Load())
			page := &msg.PageResponse{Cursor: limit, HasMore: limit < watermark.Load()}
			for i := input.After + 1; i <= limit; i++ {
				page.Messages = append(page.Messages, message(i))
			}
			result = page
		case "/api/message/ConfirmSync":
			var input struct {
				Through int64 `json:"synced_through"`
			}
			if err := jjs.Unmarshal(body, &input); err != nil {
				t.Error(err)
				return
			}
			var n int64
			if err := s.db.QueryRow("SELECT count(*) FROM message_row WHERE msg_id<=?", input.Through).Scan(&n); err != nil || n != input.Through {
				t.Errorf("ack before commit: %d stored, %d ack", n, input.Through)
			}
			confirmed.Store(input.Through)
			fmt.Fprintf(w, `{"synced_through":%d}`, input.Through)
			return
		case "/api/user/GetConversationPreferences":
			io.WriteString(w, `{"preferences":{"muted":false}}`)
			return
		case "/api/call/Sync":
			var q call.SyncRequest
			if err := jjs.Unmarshal(body, &q); err != nil {
				t.Error(err)
				return
			}
			if q.CallId != "" {
				result = &call.CallResponse{Update: &call.Update{Call: ringing()}}
				if q.Ringing {
					select {
					case ack <- struct{}{}:
					default:
					}
				}
			}
		}
		b, err := jjs.Marshal(result)
		if err != nil {
			t.Error(err)
			return
		}
		w.Write(b)
	})
	srv := httptest.NewServer(mux)
	defer srv.Close()
	s.header.GatewayEndpoint = srv.URL
	auth := s.header.Session
	auth.DeviceId = "d_0123456789abcdef0123456789abcdef"
	auth.DeviceKey = base64.RawURLEncoding.EncodeToString(randomKey())
	auth.MqttTopic = "test"
	auth.MqttUrl = "ws" + strings.TrimPrefix(srv.URL, "http") + "/mqtt"
	auth.ExpiresAt = time.Now().Unix() + 300
	if _, err := s.db.Exec("UPDATE local_device SET header=?", encode(s.header)); err != nil {
		t.Fatal(err)
	}
	opts, err := s.options()
	if err != nil {
		t.Fatal(err)
	}
	client, err := binding.OpenResident(srv.URL, opts)
	if err != nil {
		t.Fatal(err)
	}
	h := &host{ctx: ctx, cancel: cancel}
	d := &device{ctx: ctx, cancel: cancel, store: s, client: client, support: t.TempDir()}
	h.current.Store(d)
	d.calls = newCalls(h, d)
	d.alerts = newAlerts(h, d)
	d.alerts.notify = func(ref string, title presentation) bool { alert <- ref; return true }
	d.calls.ring = func(ref string, title callCard) bool { ring <- ref; return true }
	d.calls.silence = func(ref string) { quiet <- ref }
	go d.pump(h)
	go d.calls.run()
	defer func() { cancel(); client.Close() }()
	wait(func() bool { return confirmed.Load() == 1000 && subscribed.Load() == 1 })
	if len(alert) != 0 {
		t.Fatal("catch-up generated a fresh alert")
	}
	publish <- nil
	wait(func() bool { return subscribed.Load() == 2 && reconciled.Load() == 2 })
	watermark.Store(1001)
	hint := &mqtt.Notification{SchemaVersion: 1, EventType: "message.new", Payload: encode(&msg.NotificationHint{PeerId: 8, MsgId: 1001, Entries: []*msg.Entry{message(1001)}})}
	publish <- hint
	publish <- hint
	wait(func() bool { return len(alert) > 0 })
	v := ringing()
	publish <- &mqtt.Notification{SchemaVersion: 1, EventType: "call.invite", Payload: encode(&call.Update{Call: v})}
	wait(func() bool { return len(ack) > 0 && len(ring) > 0 })
	v.Phase = call.Phase_ENDED
	publish <- &mqtt.Notification{SchemaVersion: 1, EventType: "call.ended", Payload: encode(&call.Update{Call: v})}
	wait(func() bool { return len(quiet) > 0 })
	if <-quiet != <-ring || len(alert) != 1 || markRead.Load() != 0 || h.ui != nil || h.call != nil {
		t.Fatal("duplicate alert, automatic read or unwanted child")
	}
	p, err := s.page(&pb.DesktopQuery{Owner: 7, Kind: pb.DesktopQuery_SUMMARIES, After: -1})
	if err != nil || len(p.Rows) != 1 || p.Rows[0].Unread != 1001 {
		t.Fatalf("invalid unread after reconnect: %v %v", p, err)
	}
}
