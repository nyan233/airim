// Package client provides the producer half of the push MQ contract.
// Callers must have already confirmed an offline, active device.
package client

import (
	"context"
	"crypto/sha256"
	"encoding/binary"
	"errors"
	"fmt"
	"os"
	"regexp"
	"strings"
	"time"
	"unicode"
	"unicode/utf8"

	mq "github.com/nyan233/airim/infra/service/mq/client"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	"github.com/nyan233/airim/service/syspush/client/pb"
	"github.com/rivo/uniseg"
	"google.golang.org/protobuf/proto"
)

const (
	Topic         = "syspush.push.v1"
	Subscription  = "syspush-push-v1"
	Chat          = "chat.new"
	Friend        = "contact.requested"
	Test          = "syspush.test"
	Lifetime      = 120 * time.Second
	RetryInterval = time.Minute
)

func Enabled() bool { return os.Getenv("AIRIM_SYSPUSH_ENABLED") == "1" }

var binding = regexp.MustCompile("^[a-f0-9]{32}$")
var thread = regexp.MustCompile("^chat-[a-f0-9]{32}$")
var code = regexp.MustCompile("^[A-F0-9]{6}$")

func ConversationRef(owner int64, device string, peer int64, group string) string {
	key := fmt.Sprintf("p:%d", peer)
	if group != "" {
		key = "g:" + group
	}
	return fmt.Sprintf("chat-%.16x", sha256.Sum256([]byte(fmt.Sprintf("airim:1:%d:%s:%s", owner, device, key))))
}

// Bound wire size in code points, but cut only between complete graphemes.
func Short(text string, max int) string {
	if max <= 0 {
		return ""
	}
	text = strings.Join(strings.FieldsFunc(text, func(r rune) bool {
		return unicode.IsSpace(r) || unicode.IsControl(r) || r >= 0x202a && r <= 0x202e || r >= 0x2066 && r <= 0x2069
	}), " ")
	if utf8.RuneCountInString(text) > max {
		remaining := max - 1
		clusters := uniseg.NewGraphemes(text)
		for clusters.Next() {
			remaining -= utf8.RuneCountInString(clusters.Str())
			if remaining < 0 {
				start, _ := clusters.Positions()
				return strings.TrimSpace(text[:start]) + "…"
			}
		}
	}
	return text
}

func Valid(kind string, p *pb.Push) bool {
	if !binding.MatchString(p.GetBindingRef()) || p.ExpiresAtMs <= 0 {
		return false
	}
	switch kind {
	case Chat:
		return p.TestCode == "" && thread.MatchString(p.ConversationRef) && p.Title != "" && p.Body != "" && Short(p.Title, 80) == p.Title && Short(p.Body, 180) == p.Body
	case Friend, Test:
		return p.Title == "" && p.Body == "" && p.ConversationRef == "" && ((kind == Test && code.MatchString(p.TestCode)) || (kind == Friend && p.TestCode == ""))
	}
	return false
}

func NewEvent(kind, sourceID string, atMS int64, payload *pb.Push) (*mqpb.Message, error) {
	if payload == nil || atMS <= 0 || sourceID == "" {
		return nil, errors.New("missing push event")
	}
	p := proto.CloneOf(payload)
	p.ExpiresAtMs = atMS + Lifetime.Milliseconds()
	if !Valid(kind, p) {
		return nil, errors.New("invalid push event")
	}
	b, err := proto.Marshal(p)
	if err != nil {
		return nil, err
	}
	id := sha256.Sum256([]byte(kind + ":" + sourceID + ":" + p.BindingRef))
	h := sha256.Sum256([]byte(p.BindingRef))
	return &mqpb.Message{
		Topic: Topic, EventId: fmt.Sprintf("sp-%x", id), EventType: kind, SchemaVersion: 1,
		PartitionKey: fmt.Sprintf("%x", h[:16]), Hash: binary.BigEndian.Uint64(h[:]),
		Payload: b, CreatedAtMs: atMS,
	}, nil
}

func Subscribe(ctx context.Context, bus mq.NotificationBus) error {
	_, err := bus.CreateTopic(ctx, &mqpb.AdminRequest{
		TopicConfig: &mqpb.Topic{
			Name: Topic, Partitions: 4, Mode: mqpb.DeliveryMode_CONCURRENT, SyncMode: mqpb.SyncMode_SYNC,
			MaxInflightPerPartition: 16, MaxBytes: 256 << 20,
		},
		OperationId: Topic + ".topic", Reason: "durable offline notifications",
	})
	if err != nil {
		return err
	}
	_, err = bus.CreateSubscription(ctx, &mqpb.AdminRequest{
		SubscriptionConfig: &mqpb.Subscription{
			Id: Subscription, Topic: Topic, TargetService: "syspush", TargetMethod: "HandlePush",
			TimeoutMs: 15000, RetryIntervalMs: uint32(RetryInterval / time.Millisecond), RetryUnknown: false,
		},
		OperationId: Topic + ".subscription", Reason: "deliver each notification through FCM",
	})
	return err
}
