package bot

import (
	"bufio"
	"context"
	"crypto/sha256"
	"errors"
	"fmt"
	db "github.com/nyan233/airim/infra/service/database/client"
	"io"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"

	"github.com/nyan233/airim/service/bot/client/model"
	msg "github.com/nyan233/airim/service/message/client/pb"
	json "github.com/nyan233/jjs-go"
	"google.golang.org/protobuf/proto"
)

func decodeBlock(raw []byte) (*msg.SendRequest, error) {
	var r msg.SendRequest
	if !utf8.Valid(raw) || json.Unmarshal(raw, &r) != nil || r.Content == nil || r.Kind == 0 || r.ClientMsgId != "" || r.PeerId != 0 || r.GroupId != "" || r.SessionToken != "" {
		return nil, errors.New("expected message kind and content")
	}
	return &r, nil
}

// Only a complete event dispatches a write. Ignore heartbeat comments and
// preserve whitespace inside the ordinary message text, including newlines.
func readSSE(r io.Reader, apply func(int, *msg.SendRequest) error) error {
	scanner := bufio.NewScanner(io.LimitReader(r, 8<<20))
	var event, id string
	var data strings.Builder
	var hashes [][32]byte
	started := false
	for scanner.Scan() {
		line := scanner.Text()
		if line != "" {
			k, val, _ := strings.Cut(line, ":")
			val = strings.TrimPrefix(val, " ")
			switch k {
			case "event":
				event = val
			case "id":
				id = val
			case "data":
				if data.Len()+len(val) > 65536 {
					return errors.New("event too large")
				}
				data.WriteString(val)
				data.WriteByte('\n')
			}
			continue
		}
		switch event {
		case "", "status":
		case "start":
			if started || len(hashes) > 0 {
				return errors.New("duplicate stream start")
			}
			started = true
		case "block":
			n, err := strconv.Atoi(id)
			if err != nil || n < 1 || n > len(hashes)+1 || n > 8192 || strconv.Itoa(n) != id {
				return errors.New("invalid block sequence")
			}
			block, err := decodeBlock([]byte(data.String()))
			if err != nil {
				return err
			}
			raw, err := proto.MarshalOptions{Deterministic: true}.Marshal(block)
			if err != nil {
				return err
			}
			hash := sha256.Sum256(raw)
			if n <= len(hashes) {
				if hashes[n-1] != hash {
					return errors.New("block id reused with different content")
				}
			} else {
				if err = apply(n, block); err != nil {
					return err
				}
				hashes = append(hashes, hash)
			}
		case "done":
			return nil
		case "error":
			return errors.New("merchant stopped stream")
		default:
			return errors.New("unknown stream event")
		}
		data.Reset()
		event = ""
		id = ""
	}
	if err := scanner.Err(); err != nil {
		return err
	}
	return io.ErrUnexpectedEOF
}

func streamKey(bot, target int64, group string, id int64) string {
	return digest(fmt.Sprintf("%d/%s/%d", bot, targetKey(target, group), id))
}

// Once the merchant responds with SSE, take the event out of the retry
// queue before consuming the first byte. The end marker is owned by message.
func (s *Server) streamReply(ctx context.Context, d destination, v *model.Delivery, r io.ReadCloser) error {
	res, err := s.db.Update(ctx, v, db.Set{"state": "streaming", "stream_key": "accepted"}, eq("record_key", v.RecordKey), eq("state", "pending"), eq("due_at_ms", v.DueAtMs))
	if err != nil {
		return err
	}
	if res.RowsAffected != 1 {
		return conflict()
	}
	v.State = "streaming"
	watch, stop := context.WithCancel(ctx)
	defer stop()
	var id, last int64
	err = readSSE(r, func(n int, block *msg.SendRequest) error {
		if n == 1 {
			entry, e := s.post(ctx, d, "reply/"+v.EventId, block.Kind, block.Content, true, v.ActorId)
			if e != nil {
				return e
			}
			id = entry.MsgId
			key := streamKey(d.bot.UserId, d.install.TargetId, d.install.GroupId, id)
			if _, e = s.db.Update(ctx, v, db.Set{"stream_key": key}, eq("record_key", v.RecordKey), eq("state", "streaming")); e != nil {
				return e
			}
			go s.watchReply(watch, v.RecordKey, r)
			return nil
		}
		next, e := s.appendBlock(ctx, d, id, last, strconv.Itoa(n), block.Kind, block.Content)
		last = next
		return e
	})
	stop()
	if id != 0 {
		// A broken HTTP connection or deadline must still terminate the IM message.
		closeCtx, cancel := context.WithTimeout(context.WithoutCancel(ctx), 5*time.Second)
		defer cancel()
		if e := s.finish(closeCtx, d, id, err == nil); e != nil {
			return e
		}
	}
	return err
}

// New blocks always check the message's terminal state. This also interrupts
// an idle upstream connection, even when it only emits SSE comments.
func (s *Server) watchReply(ctx context.Context, key string, r io.Closer) {
	tick := time.NewTicker(time.Second)
	defer tick.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-tick.C:
			v, err := db.First[model.Delivery](ctx, s.db, eq("record_key", key))
			if err == nil && (v == nil || v.State != "streaming") {
				_ = r.Close()
				return
			}
		}
	}
}
