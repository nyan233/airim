//go:build integration

package core

import (
	"context"
	"crypto/rand"
	"fmt"
	"os"
	"slices"
	"strconv"
	"strings"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	mqtt "github.com/eclipse/paho.mqtt.golang"
	contact "github.com/nyan233/airim/client/pb/contact"
	group "github.com/nyan233/airim/client/pb/group"
	msg "github.com/nyan233/airim/client/pb/message"
	mp "github.com/nyan233/airim/client/pb/mqtt"
	"google.golang.org/protobuf/proto"
)

type observedGateway struct {
	*Gateway
	reads, confirms atomic.Int64
}

func (g *observedGateway) Invoke(ctx context.Context, req proto.Message, route string) (proto.Message, error) {
	switch route {
	case "message/Sync", "message/BatchSync", "message/GetReadState", "message/CheckStatus":
		g.reads.Add(1)
	case "message/ConfirmSync":
		g.confirms.Add(1)
	}
	return g.Gateway.Invoke(ctx, req, route)
}

// TestPushDelivery uses a disposable stack. The receiver uses the real MQTT
// transport and core, with periodic catch-up deliberately outside the timed
// window so a successful poll cannot mask a dropped or incomplete push.
func TestPushDelivery(t *testing.T) {
	if os.Getenv("AIRIM_TEST_PUSH") != "1" {
		t.Skip("requires disposable test accounts and a running stack")
	}
	ctx, cancel := context.WithTimeout(t.Context(), 150*time.Second)
	defer cancel()
	check := func(err error) {
		t.Helper()
		if err != nil {
			t.Fatal(err)
		}
	}
	gateway, err := NewGateway(os.Getenv("AIRIM_TEST_GATEWAY_URL"))
	check(err)
	codes := strings.Split(os.Getenv("AIRIM_TEST_INVITATION_CODES"), ",")
	n, err := strconv.Atoi(os.Getenv("AIRIM_TEST_PUSH_COUNT"))
	check(err)
	size, err := strconv.Atoi(os.Getenv("AIRIM_TEST_PUSH_BYTES"))
	check(err)
	interval := time.Duration(0)
	if s := os.Getenv("AIRIM_TEST_PUSH_INTERVAL"); s != "" {
		interval, err = time.ParseDuration(s)
		check(err)
	}
	if len(codes) < 2 || n < 1 || size < 8 || size > 8192 {
		t.Fatal("invalid invitation count, message count or message size")
	}
	devices := make([]*Runtime, len(codes))
	for i, code := range codes {
		r, err := NewRuntime(gateway, nil)
		check(err)
		t.Cleanup(func() { r.Close() })
		check(r.Register(ctx, "pt_"+strings.ToLower(rand.Text()[:16]), rand.Text(), "Test", code))
		devices[i] = r
	}
	call := func(route string, req proto.Message) proto.Message {
		t.Helper()
		out, err := gateway.Invoke(ctx, req, route)
		check(err)
		return out
	}
	a := devices[0].Snapshot().Session
	peers := devices[1:]
	var room string
	if len(peers) > 1 {
		room = call("group/Create", &group.CreateRequest{SessionToken: a.SessionToken, RequestId: "delivery-room", Name: "Room"}).(*group.GroupResponse).Group.GroupId
	}
	for _, r := range peers {
		b := r.Snapshot().Session
		applied := call("contact/Apply", &contact.ApplyRequest{SessionToken: a.SessionToken, ContactId: b.Profile.Id, RequestId: fmt.Sprintf("test-%d", b.Profile.Id)}).(*contact.ContactResponse)
		call("contact/Respond", &contact.RespondRequest{SessionToken: b.SessionToken, PeerId: a.Profile.Id, ApplicationVersion: applied.Contact.ApplicationVersion, Accept: true})
		if room != "" {
			call("group/AddMember", &group.MemberRequest{SessionToken: a.SessionToken, GroupId: room, UserId: b.Profile.Id})
		}
	}
	var packets, dataBytes atomic.Int64
	observed := &observedGateway{Gateway: gateway}
	delays := make([][]time.Duration, len(peers))
	starts := make([]atomic.Int64, n)
	epoch := time.Now()
	received := make(chan error, len(peers))
	var clients []mqtt.Client
	var inboxes []chan *mp.Notification
	var wg sync.WaitGroup
	defer func() { cancel(); wg.Wait() }()
	for index, r := range peers {
		b := r.Snapshot().Session
		r.gateway = observed
		lost := make(chan error, 1)
		c, err := newMQTTClient(ctx, b, lost, &r.network)
		check(err)
		check(awaitMQTT(ctx, c.Connect()))
		clients = append(clients, c)
		defer func() {
			if c.IsConnected() {
				c.Disconnect(0)
			}
		}()
		inbox := make(chan *mp.Notification, n+32)
		inboxes = append(inboxes, inbox)
		check(awaitMQTT(ctx, c.Subscribe(b.MqttTopic, 1, func(_ mqtt.Client, m mqtt.Message) {
			var notification mp.Notification
			if proto.Unmarshal(m.Payload(), &notification) == nil &&
				(notification.EventType == "message.new" || notification.EventType == "message.revoked") {
				if notification.EventType == "message.new" {
					packets.Add(1)
					dataBytes.Add(int64(len(m.Payload())))
				}
				select {
				case inbox <- &notification:
				case <-ctx.Done():
				}
			}
		})))
		call("group/BindSubscriptions", &group.BindSubscriptionsRequest{SessionToken: b.SessionToken})
		wg.Go(func() {
			for {
				select {
				case <-ctx.Done():
					return
				case e := <-lost:
					received <- fmt.Errorf("lost MQTT: %w", e)
					return
				case notification := <-inbox:
					if _, e := r.handleDecoded(ctx, b.SessionToken, notification); e != nil {
						received <- e
						return
					}
					at := time.Since(epoch)
					r.mu.Lock()
					if len(r.state.Conversations) != 1 {
						r.mu.Unlock()
						received <- fmt.Errorf("expected one conversation after delivery")
						return
					}
					chat := r.state.Conversations[0]
					for i := len(delays[index]); i < len(chat.Messages); i++ {
						entry := chat.Messages[i]
						body := entry.GetContent().GetText().GetText()
						if i >= n || entry.MsgId != int64(i+1) || entry.SenderId != a.Profile.Id ||
							body != fmt.Sprintf("%08d", i)+strings.Repeat("x", size-8) {
							r.mu.Unlock()
							received <- fmt.Errorf("unexpected body or order at %d", i)
							return
						}
						delays[index] = append(delays[index], at-time.Duration(starts[i].Load()))
					}
					complete := len(delays[index]) == n && chat.Cursor == int64(n)
					r.mu.Unlock()
					if complete {
						received <- nil
						return
					}
				}
			}
		})
	}
	peer := peers[0].Snapshot().OwnerId
	started := time.Now()
	for i := range n {
		if interval > 0 {
			time.Sleep(time.Until(started.Add(time.Duration(i) * interval)))
		}
		body := fmt.Sprintf("%08d", i) + strings.Repeat("x", size-8)
		starts[i].Store(int64(time.Since(epoch)))
		if room == "" {
			check(devices[0].Send(ctx, peer, body))
		} else {
			check(devices[0].SendGroup(ctx, room, body))
		}
	}
	for range peers {
		select {
		case err := <-received:
			check(err)
		case <-time.After(20 * time.Second):
			t.Fatalf("timed out after %d notifications and %d read RPCs", packets.Load(), observed.reads.Load())
		}
	}
	elapsed := time.Since(started)
	// A pull for an earlier hint may already include the final send. Count
	// the trailing MQTT packets too, outside the latency measurement.
	time.Sleep(500 * time.Millisecond)
	all := slices.Concat(delays...)
	slices.Sort(all)
	ms := func(p int) float64 { return float64(all[(len(all)*p-1)/100]) / float64(time.Millisecond) }
	t.Logf("sent=%d bytes=%d recipients=%d delivered=%d packets=%d mqtt_bytes=%d reads=%d confirms=%d p50_ms=%.2f p95_ms=%.2f p99_ms=%.2f seconds=%.3f",
		n, size, len(peers), len(all), packets.Load(), dataBytes.Load(), observed.reads.Load(), observed.confirms.Load(), ms(50), ms(95), ms(99), elapsed.Seconds())
	if os.Getenv("AIRIM_TEST_PUSH_RECOVERY") == "1" {
		wg.Wait()
		for _, r := range peers {
			check(r.Sync(ctx))
			chat := r.Snapshot().Conversations[0]
			if chat.ConfirmedCursor != int64(n) || len(chat.Messages) != n {
				t.Fatal("periodic sync did not preserve pushed messages")
			}
		}
		t.Logf("including one reconciliation reads=%d confirms=%d", observed.reads.Load(), observed.confirms.Load())
		// Revoke immediately, without waiting for the first MQTT delivery.
		// Exercise the actual per-conversation ordering on the wire.
		req := &msg.MessageRequest{PeerId: peer, MsgId: int64(n + 1)}
		if room != "" {
			req.PeerId, req.GroupId = 0, room
			check(devices[0].SendGroup(ctx, room, "revoke immediately"))
		} else {
			check(devices[0].Send(ctx, peer, "revoke immediately"))
		}
		_, err := devices[0].RevokeMessage(ctx, req)
		check(err)
		for i, r := range peers {
			token := r.Snapshot().Session.SessionToken
			for _, kind := range []string{"message.new", "message.revoked"} {
				select {
				case pushed := <-inboxes[i]:
					if pushed.EventType != kind {
						t.Fatalf("expected %s before %s", kind, pushed.EventType)
					}
					_, err = r.handleDecoded(ctx, token, pushed)
					check(err)
					chat := r.Snapshot().Conversations[0]
					if len(chat.Messages) != n+1 || chat.Cursor != int64(n+1) {
						t.Fatal("missing live message")
					}
					last := chat.Messages[n]
					if kind == "message.new" && last.Content.GetText().GetText() != "revoke immediately" ||
						kind == "message.revoked" && (last.Content != nil || last.RevokedAtMs <= 0) {
						t.Fatal("wrong live message state", kind)
					}
				case <-time.After(10 * time.Second):
					t.Fatal("missing MQTT event", kind)
				}
			}
			clients[i].Disconnect(0)
		}
		t.Logf("ordered live send and revoke for %d recipients", len(peers))
		req.MsgId = 1
		_, err = devices[0].RevokeMessage(ctx, req)
		check(err)
		for _, r := range peers {
			check(r.Sync(ctx))
			chat := r.Snapshot().Conversations[0]
			if chat.Messages[0].Content != nil || chat.Messages[0].RevokedAtMs <= 0 || chat.GetRevocationSeq() != 2 || chat.Cursor != int64(n+1) ||
				chat.Messages[n].Content != nil || chat.Messages[n].RevokedAtMs <= 0 {
				t.Fatal("offline revocation missed with unchanged message cursor")
			}
		}
		t.Logf("offline revocation recovered for %d recipients", len(peers))
	}
}
