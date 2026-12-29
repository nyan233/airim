package main

import (
	"context"
	"encoding/base64"
	"log/slog"
	"strings"
	"time"
	"unicode/utf8"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
)

func eventAttrs(msg *pb.Message, loc *pb.Location, started time.Time) []slog.Attr {
	payload := msg.GetPayload()
	prefix := payload[:min(512, len(payload))]
	encoding, body := "utf8", string(prefix)
	if !utf8.Valid(prefix) || !printable(prefix) {
		encoding, body = "base64", base64.StdEncoding.EncodeToString(prefix)
	}
	if strings.HasPrefix(msg.GetTopic(), "message.") || msg.GetTopic() == "syspush.push.v1" {
		body = ""
		encoding = "omitted"
	}
	return []slog.Attr{
		slog.String("topic", msg.GetTopic()), slog.String("event_id", msg.GetEventId()), slog.String("partition_key", msg.GetPartitionKey()), slog.Uint64("hash", msg.GetHash()),
		slog.Uint64("partition", uint64(loc.GetPartition())), slog.Uint64("offset", loc.GetOffset()),
		slog.Int64("created_at_ms", msg.GetCreatedAtMs()), slog.Int64("duration_us", time.Since(started).Microseconds()),
		slog.String("body", body), slog.String("body_encoding", encoding), slog.Int("body_bytes", len(payload)), slog.Bool("body_truncated", len(payload) > len(prefix)),
	}
}
func printable(b []byte) bool {
	for _, c := range b {
		if c < 32 && c != '\n' && c != '\r' && c != '\t' {
			return false
		}
	}
	return true
}
func logPublish(ctx context.Context, msg *pb.Message, r *pb.PublishResponse, started time.Time) {
	if !slog.Default().Enabled(ctx, slog.LevelInfo) {
		return
	}
	attrs := append(eventAttrs(msg, r.GetLocation(), started), slog.String("publisher", rpc.HeadersFromContext(ctx).FromService),
		slog.Bool("duplicate", r.GetDuplicate()), slog.Int("code", int(r.GetStatus().GetCode())))
	slog.LogAttrs(ctx, slog.LevelInfo, "mq pub", attrs...)
}
func logDelivery(sub *pb.Subscription, msg *pb.Message, d *pb.Delivery, started time.Time, batchID string) {
	ctx := context.Background()
	if !slog.Default().Enabled(ctx, slog.LevelInfo) {
		return
	}
	attrs := append(eventAttrs(msg, d.Location, started),
		slog.String("subscription_id", sub.Id), slog.String("consumer", sub.TargetService+"."+sub.TargetMethod),
		slog.String("batch_id", batchID), slog.String("state", d.State.String()), slog.Uint64("attempt", uint64(d.Attempts)),
		slog.String("source", d.LastError.GetSource()), slog.Int("code", int(d.LastError.GetCode())), slog.Int64("next_retry_ms", d.NextRetryAtMs))
	slog.LogAttrs(ctx, slog.LevelInfo, "mq sub", attrs...)
}
