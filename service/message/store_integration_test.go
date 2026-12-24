//go:build integration

package message

import (
	"bytes"
	"crypto/rand"
	"errors"
	"fmt"
	"strings"
	"testing"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	"google.golang.org/protobuf/proto"
)

func TestMessageStoreMigration(t *testing.T) {
	ctx := t.Context()
	dbtest.Isolate(t)
	orm, err := db.Open(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer orm.Close()
	defaultDB := orm.LegacySource()
	if _, err := defaultDB.Use(ctx, "missing"); err == nil {
		t.Fatal("accepted unknown database")
	}
	for _, spec := range schema {
		if err := defaultDB.Migrate(ctx, spec.ddl()...); err != nil {
			t.Fatal(err)
		}
	}
	body := &pb.MessageContent{Body: &pb.MessageContent_Text{Text: &pb.TextContent{Text: "history"}}}
	data, err := proto.Marshal(body)
	if err != nil {
		t.Fatal(err)
	}
	insert := func(row db.Model) {
		t.Helper()
		if _, err := defaultDB.Insert(ctx, row); err != nil {
			t.Fatal(err)
		}
	}
	insert(model.Conversation{Id: 42, LowId: 1, HighId: 2, LatestMsgId: 33})
	insert(model.GroupStream{Id: 42, GroupId: "room", LatestMsgId: 1})
	for n := int64(1); n <= 33; n++ {
		insert(model.Meta{Key: key(42, n), ConversationId: 42, MsgId: n, SenderId: 1, ClientMsgId: fmt.Sprint(n), Kind: int64(pb.Kind_KIND_TEXT), Fingerprint: "digest"})
		insert(model.Payload{Key: key(42, n), Data: data})
	}
	insert(model.Meta{Key: key(-42, 1), ConversationId: -42, MsgId: 1, SenderId: 1, ClientMsgId: "stream", Kind: int64(pb.Kind_KIND_MULTI_BLOCK)})
	insert(model.Block{RecordKey: keyBlock(key(-42, 1), 0), ConversationId: -42, MsgId: 1, ClientBlockId: "first", Content: data})
	insert(model.Cursor{Key: "cursor", SyncedThrough: 3})
	insert(model.Read{Key: "read", State: []byte{1}})
	// Leave retired outboxes alone, including unconsumed legacy events.
	retired := []string{"message_outbox", "message_group_outbox", "message_bot_outbox"}
	for _, table := range retired {
		if err := defaultDB.Migrate(ctx, "CREATE TABLE IF NOT EXISTS "+table+" (id TEXT PRIMARY KEY)", "INSERT INTO "+table+" (id) VALUES ('old')"); err != nil {
			t.Fatal(err)
		}
	}
	if _, err := NewFromEnv(ctx); err == nil || !strings.Contains(err.Error(), "-migrate") {
		t.Fatalf("did not block unsafe cutover: %v", err)
	}
	// An invalid row on page 2 must not publish the version marker. Once the
	// source is repaired the first, already committed page must be reusable.
	insert(model.Payload{Key: "bad-key", Data: data})
	if err := MigrateLegacy(ctx); err == nil || !strings.Contains(err.Error(), "invalid legacy payload key") {
		t.Fatalf("partial migration: %v", err)
	}
	if _, err := NewFromEnv(ctx); err == nil || !strings.Contains(err.Error(), "-migrate") {
		t.Fatalf("started with partial migration: %v", err)
	}
	if _, err := defaultDB.Delete(ctx, model.Payload{}, eq("record_key", "bad-key")); err != nil {
		t.Fatal(err)
	}
	if err := MigrateLegacy(ctx); err != nil {
		t.Fatal(err)
	}
	if err := MigrateLegacy(ctx); err != nil {
		t.Fatal(err)
	}
	server, err := NewFromEnv(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer server.Close()
	store := server.db
	for _, table := range retired {
		if _, err := store.QueryRaw(ctx, "SELECT * FROM "+table+" LIMIT 1"); err == nil {
			t.Fatalf("retired table %s created in message database", table)
		}
		if old, err := defaultDB.QueryRaw(ctx, "SELECT id FROM "+table); err != nil || len(old.Rows) != 1 {
			t.Fatalf("retired table %s modified: %v", table, err)
		}
	}
	bus := new(recordingBus)
	server.direct.bus = bus
	for _, spec := range schema {
		if spec.table.Name != "message_meta" && spec.table.Name != "message_payloads" && spec.table.Name != "message_multi_block" {
			rows, err := store.QueryRaw(ctx, "SELECT COUNT(*) FROM "+spec.table.Name)
			if err != nil || rows.Rows[0].Values[0].GetIntegerValue() != 1 {
				t.Fatalf("missing %s: %v %v", spec.table.Name, rows, err)
			}
			continue
		}
		for i := range 256 {
			if _, err := store.QueryRaw(ctx, "SELECT record_key FROM "+db.Shard(i).Name(spec.table.Name)+" LIMIT 1"); err != nil {
				t.Fatal(err)
			}
		}
		if _, err := store.QueryRaw(ctx, "SELECT record_key FROM "+spec.table.Name); err == nil {
			t.Fatalf("unsharded %s still present in message DB", spec.table.Name)
		}
	}
	b, err := db.First[model.Block](ctx, store, eq("record_key", keyBlock(key(-42, 1), 0)))
	if err != nil || b == nil || !bytes.Equal(b.Content, data) {
		t.Fatalf("group block %v %v", b, err)
	}
	// Verify both directions, forward and reverse pagination and client dedup.
	for _, target := range []conversationTarget{{owner: 1, peer: 2}, {owner: 2, peer: 1}} {
		before := int64(0)
		page, err := server.page(ctx, target, &before, 2, true)
		if err != nil || !page.HasMore || page.Cursor != 32 || page.Messages[0].Content.GetText().Text != "history" {
			t.Fatalf("history: %v %v", page, err)
		}
		page, err = server.page(ctx, target, &before, 2, false)
		if err != nil || !page.HasMore || page.Cursor != 2 {
			t.Fatalf("sync: %v %v", page, err)
		}
	}
	tx, err := store.Begin(ctx)
	if err != nil {
		t.Fatal(err)
	}
	prior, err := priorSend(ctx, tx, &stream{id: 42}, conversationTarget{owner: 1, peer: 2}, "33", "digest")
	if err != nil || prior.GetMsgId() != 33 {
		t.Fatalf("dedup: %v %v", prior, err)
	}
	c, err := (conversationTarget{owner: 4, peer: 3}).create(ctx, tx)
	if err != nil || c.id <= 42 {
		t.Fatalf("auto increment after import: %v %v", c, err)
	}
	if err := tx.Rollback(ctx); err != nil {
		t.Fatal(err)
	}
	group := conversationTarget{owner: 1, group: "room", canSend: true}
	req := &pb.SendRequest{GroupId: "room", Kind: pb.Kind_KIND_TEXT, Content: body, ClientMsgId: "new"}
	for range 2 {
		response, err := server.send(ctx, group, req, nil)
		if err != nil || response.GetMessage().GetMsgId() != 2 {
			t.Fatalf("group append: %v %v", response, err)
		}
	}
	if len(bus.messages) != 1 || bus.messages[0].Topic != groupPushTopic {
		t.Fatal("expected one committed group event")
	}
	rollback := errors.New("abort group write")
	err = server.writeWithHints(ctx, func(tx *db.Tx, hints *directHints) error {
		if _, err := tx.Insert(ctx, &model.Payload{Key: key(-42, 3), Data: []byte("test")}); err != nil {
			return err
		}
		group.notifyMessage(hints, nil, 3, "message.new")
		return rollback
	})
	if !errors.Is(err, rollback) || len(bus.messages) != 1 {
		t.Fatal("group hint escaped rollback", err)
	}
	g, err := group.find(ctx, store)
	if err != nil || g.latest != 2 {
		t.Fatalf("counter escaped rollback: %v %v", g, err)
	}
	where := eq("record_key", key(-42, 3))
	if row, err := db.First[model.Meta](ctx, store, where); err != nil || row != nil {
		t.Fatalf("metadata escaped rollback %v %v", row, err)
	}
	if row, err := db.First[model.Payload](ctx, store, where); err != nil || row != nil {
		t.Fatalf("payload escaped rollback %v %v", row, err)
	}
	if err := store.Transact(ctx, false, func(tx *db.Tx) error {
		if _, err := tx.Update(ctx, model.Meta{}, db.Set{"revoked_at_ms": int64(1)}, eq("record_key", key(-42, 2))); err != nil {
			return err
		}
		_, err := tx.Delete(ctx, model.Payload{}, eq("record_key", key(-42, 2)))
		return err
	}); err != nil {
		t.Fatal(err)
	}
	page, err := server.page(ctx, group, nil, 2, true)
	if err != nil || len(page.Messages) != 2 || page.Messages[0].RevokedAtMs != 1 || page.Messages[0].Content != nil {
		t.Fatalf("revocation: %v %v", page, err)
	}
}

func TestBatchedMessageReads(t *testing.T) {
	dbtest.Isolate(t)
	ctx := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: "7", DeviceID: "phone"})
	s, err := NewFromEnv(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	insert := func(row db.Model) {
		t.Helper()
		if _, err := s.db.Insert(ctx, row); err != nil {
			t.Fatal(err)
		}
	}
	insert(model.Conversation{Id: 42, LowId: 1, HighId: 7, LatestMsgId: 4})
	insert(model.Meta{Key: "42:1", ConversationId: 42, MsgId: 1, SenderId: 7, ClientMsgId: "mine", Kind: int64(pb.Kind_KIND_TEXT)})
	insert(model.Meta{Key: "42:2", ConversationId: 42, MsgId: 2, SenderId: 1, ClientMsgId: "gone", RevokedAtMs: 123})
	insert(model.Meta{Key: "42:3", ConversationId: 42, MsgId: 3, SenderId: 1, ClientMsgId: "stream", Kind: int64(pb.Kind_KIND_MULTI_BLOCK), LastBlockId: 5})
	insert(model.Meta{Key: "42:4", ConversationId: 42, MsgId: 4, SenderId: 1, ClientMsgId: "theirs", Kind: int64(pb.Kind_KIND_ENCRYPTED)})
	text := &pb.MessageContent{Body: &pb.MessageContent_Text{Text: &pb.TextContent{Text: "first"}}}
	sealed := &pb.MessageContent{Body: &pb.MessageContent_Encrypted{Encrypted: &pb.EncryptedContent{
		Envelopes: []*pb.DeviceEnvelope{{DeviceId: "desktop"}, {DeviceId: "phone"}},
	}}}
	for k, content := range map[string]*pb.MessageContent{"42:1": text, "42:4": sealed} {
		data, err := proto.Marshal(content)
		if err != nil {
			t.Fatal(err)
		}
		insert(model.Payload{Key: k, Data: data})
	}
	page, err := s.History(ctx, &pb.HistoryRequest{PeerId: 1})
	if err != nil || page.GetCursor() != 1 || len(page.Messages) != 4 {
		t.Fatalf("history: %v, %v", page, err)
	}
	m := page.Messages
	if m[0].MsgId != 4 || m[0].ClientMsgId != "" || !proto.Equal(m[0].Content, contentForDevice(sealed, "phone")) ||
		m[1].Kind != pb.Kind_KIND_MULTI_BLOCK || m[1].LastBlockId != 5 || m[1].Content != nil ||
		m[2].RevokedAtMs != 123 || m[2].Content != nil || m[3].ClientMsgId != "mine" || !proto.Equal(m[3].Content, text) {
		t.Fatalf("mixed history: %v", m)
	}
	status, err := s.CheckStatus(ctx, &pb.CheckStatusRequest{PeerId: 1, MsgIds: []int64{2, 1, 2}})
	if err != nil || len(status.GetMessages()) != 3 || status.Messages[0].RevokedAtMs != 123 ||
		status.Messages[1].MsgId != 1 || status.Messages[1].RevokedAtMs != 0 || !proto.Equal(status.Messages[0], status.Messages[2]) {
		t.Fatalf("status order or duplicates: %v, %v", status, err)
	}
	var remote *rpc.RemoteError
	if _, err := s.CheckStatus(ctx, &pb.CheckStatusRequest{PeerId: 1, MsgIds: []int64{1, 5}}); !errors.As(err, &remote) || remote.Code != int32(pb.ErrorCode_MESSAGE_NOT_FOUND) {
		t.Fatalf("missing status: %v", err)
	}
	if page, err := s.Sync(ctx, &pb.SyncRequest{PeerId: 1, After: proto.Int64(5)}); !errors.As(err, &remote) || remote.Code != int32(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT) {
		t.Fatalf("cursor beyond latest: %v, %v", page, err)
	}
	if _, err := s.db.Delete(ctx, model.Payload{}, eq("record_key", "42:4")); err != nil {
		t.Fatal(err)
	}
	if _, err := s.Sync(ctx, &pb.SyncRequest{PeerId: 1}); err == nil || !strings.Contains(err.Error(), "42:4 has no content") {
		t.Fatalf("missing payload: %v", err)
	}
}

func TestConversationListProgress(t *testing.T) {
	dbtest.Isolate(t)
	t.Setenv("AIRIM_RPC_IDENTITY_KEY", rand.Text()+rand.Text())
	new(privateChecks).serve(t, "group", "AIRIM_GROUP_ADDR")
	ctx := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: "7", RBACKey: "im:7", DeviceID: "phone"})
	s, err := NewFromEnv(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	state, err := proto.Marshal(&pb.ReadState{ReadThrough: 3})
	if err != nil {
		t.Fatal(err)
	}
	for _, row := range []db.Model{
		model.Conversation{Id: 42, LowId: 1, HighId: 7, LatestMsgId: 10},
		model.Conversation{Id: 43, LowId: 7, HighId: 9, LatestMsgId: 8},
		model.GroupStream{Id: 42, GroupId: "room", LatestMsgId: 9},
		model.GroupStream{Id: 43, GroupId: "not-a-member", LatestMsgId: 1},
		model.Read{Key: "42:7", State: state}, model.Read{Key: "43:9", State: state},
		model.Cursor{Key: "42:7:phone", SyncedThrough: 5}, model.Cursor{Key: "43:7:desktop", SyncedThrough: 6},
		model.Cursor{Key: "-42:7:phone", SyncedThrough: 8},
	} {
		if _, err := s.db.Insert(ctx, row); err != nil {
			t.Fatal(err)
		}
	}
	list, err := s.ListConversations(ctx, &pb.ListRequest{})
	if err != nil || len(list.GetConversations()) != 2 {
		t.Fatal(list, err)
	}
	a, b := list.Conversations[0], list.Conversations[1]
	if a.PeerId != 1 || a.OwnRead.GetReadThrough() != 3 || a.SyncedThrough != 5 ||
		b.PeerId != 9 || b.OwnRead == nil || b.OwnRead.ReadThrough != 0 || b.SyncedThrough != 0 {
		t.Fatalf("wrong user or device: %v", list)
	}
	account := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: "7", RBACKey: "im:7"})
	page, err := s.ListConversations(account, &pb.ListRequest{Limit: 1})
	if err != nil || page.GetNextConversationId() != 42 || len(page.Conversations) != 1 ||
		page.Conversations[0].SyncedThrough != 0 || page.Conversations[0].OwnRead.GetReadThrough() != 3 {
		t.Fatalf("account without device: %v, %v", page, err)
	}
	groups, err := s.ListGroupConversations(ctx, &pb.ListGroupConversationsRequest{})
	if err != nil || len(groups.GetConversations()) != 2 || groups.NextGroupId != "room" {
		t.Fatal(groups, err)
	}
	empty, room := groups.Conversations[0], groups.Conversations[1]
	if empty.GroupId != "empty" || empty.OwnRead == nil || empty.LatestMsgId != 0 ||
		room.GroupId != "room" || room.Id != 0 || room.LatestMsgId != 9 || room.SyncedThrough != 8 || room.OwnRead.ReadThrough != 0 {
		t.Fatalf("wrong group progress: %v", groups)
	}
}

func TestPrivateHintsOnlyAfterCommit(t *testing.T) {
	ctx := t.Context()
	dbtest.Isolate(t)
	orm, err := db.Open(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer orm.Close()
	s := &Server{db: orm}
	bus := new(recordingBus)
	s.direct.bus = bus
	target := conversationTarget{owner: 9, peer: 4, device: "origin"}
	c := &stream{id: 12}
	stage := func(tx *db.Tx, hints *directHints, msg int64) error {
		target.notifyMessage(hints, c, msg, "message.new")
		return nil
	}
	rollback := errors.New("rollback")
	if err := s.writeWithHints(ctx, func(tx *db.Tx, hints *directHints) error {
		if err := stage(tx, hints, 1); err != nil {
			return err
		}
		return rollback
	}); !errors.Is(err, rollback) || len(bus.messages) != 0 {
		t.Fatalf("rolled back notification: %v", err)
	}

	// A retry may find the client ID has already been written by a peer.
	for _, noop := range []bool{true, false} {
		attempt := 0
		err := s.writeWithHints(ctx, func(tx *db.Tx, hints *directHints) error {
			attempt++
			if len(*hints) != 0 || len(bus.messages) != 0 {
				t.Fatal("uncommitted hint escaped its attempt")
			}
			if attempt == 1 {
				if err := stage(tx, hints, 2); err != nil {
					return err
				}
				return db.ErrTransactionConflict
			}
			if noop {
				return nil
			}
			return stage(tx, hints, 3)
		})
		if err != nil || attempt != 2 || (noop && len(bus.messages) != 0) {
			t.Fatalf("transaction retry: %v attempts=%d queued=%d", err, attempt, len(bus.messages))
		}
	}
	if len(bus.messages) != 2 {
		t.Fatal("expected both events")
	}
	for i, h := range []directHint{
		{eventID: "c12-m3-message.new-low", kind: "message.new", userID: 4, peerID: 9, convID: 12, msgID: 3},
		{eventID: "c12-m3-message.new-high", kind: "message.new", userID: 9, peerID: 4, convID: 12, msgID: 3, excludeDeviceID: "origin"},
	} {
		want, err := h.event()
		if err != nil || !proto.Equal(want, bus.messages[i]) {
			t.Fatal(err, bus.messages[i])
		}
	}
}

func TestPrivateMQRecoveryAndBatchSync(t *testing.T) {
	dbtest.Isolate(t)
	ctx := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: "7", RBACKey: "im:7", DeviceID: "phone"})
	s, err := NewFromEnv(ctx)
	if err != nil {
		t.Fatal(err)
	}
	bus := &recordingBus{reject: "u7-c2-m1"}
	s.direct.bus = bus
	own := newTestHint(7, 3, 2, 1)
	own.excludeDeviceID = "phone"
	req := testPushBatch(t, newTestHint(3, 7, 2, 1), own)
	s.handoff(ctx, &mqpb.PublishBatchRequest{Messages: []*mqpb.Message{req.Items[0].Message, req.Items[1].Message}})
	s.Close()
	s, err = NewFromEnv(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	s.direct.bus = bus
	if err := s.flushPushRetries(ctx); err == nil {
		t.Fatal("forgot unconfirmed event")
	}
	bus.reject = ""
	for range 2 {
		if err := s.flushPushRetries(ctx); err != nil {
			t.Fatal(err)
		}
	}
	if len(bus.messages) != 2 || bus.messages[0].PartitionKey != "3" || !proto.Equal(bus.messages[1], req.Items[1].Message) {
		t.Fatal("failed to recover one missing target", bus.messages)
	}
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		for _, peer := range []int64{1, 2} {
			c, err := (conversationTarget{owner: 7, peer: peer}).create(ctx, tx)
			if err != nil {
				return err
			}
			c.latest = 26
			if err := c.advance(ctx, tx); err != nil {
				return err
			}
			for id := int64(1); id <= c.latest; id++ {
				row := model.Meta{Key: key(c.id, id), ConversationId: c.id, MsgId: id, SenderId: peer, ClientMsgId: fmt.Sprint(id), RevokedAtMs: 1}
				if _, err := tx.Insert(ctx, &row); err != nil {
					return err
				}
			}
		}
		return nil
	})
	if err != nil {
		t.Fatal(err)
	}
	sync := &pb.BatchSyncRequest{Positions: []*pb.SyncPosition{{PeerId: 2}, {PeerId: 1}}}
	first, err := s.BatchSync(ctx, sync)
	if err != nil || len(first.Pages) != 2 {
		t.Fatal(err, first)
	}
	for i, p := range first.Pages {
		if p.PeerId != sync.Positions[i].PeerId || p.Page.Cursor != 25 || !p.Page.HasMore || len(p.Page.Messages) != 25 || p.Page.Messages[0].SenderId != p.PeerId {
			t.Fatal(p)
		}
		sync.Positions[i].After = p.Page.Cursor
		sync.Positions[i].ConfirmAfter = true
	}
	sync.Positions[1].After = 28
	if _, err := s.BatchSync(ctx, sync); err == nil {
		t.Fatal("invalid cursor accepted")
	}
	old, err := s.Sync(ctx, &pb.SyncRequest{PeerId: 2})
	if err != nil || old.GetMessages()[0].MsgId != 1 {
		t.Fatal("partial confirmation escaped rollback", old, err)
	}
	sync.Positions[1].After = 25
	second, err := s.BatchSync(ctx, sync)
	if err != nil {
		t.Fatal(err)
	}
	for _, p := range second.Pages {
		if p.Page.Cursor != 27 || p.Page.HasMore || len(p.Page.Messages) != 2 {
			t.Fatal(p)
		}
		original, err := s.Sync(ctx, &pb.SyncRequest{PeerId: p.PeerId})
		if err != nil || !proto.Equal(original, p.Page) {
			t.Fatal("wrong acknowledgement", err, original)
		}
		past, err := s.Sync(ctx, &pb.SyncRequest{PeerId: p.PeerId, After: &p.Page.Cursor})
		if err != nil || past.GetCursor() != p.Page.Cursor || past.HasMore || len(past.Messages) != 0 {
			t.Fatal("invalid caught-up page", past, err)
		}
	}
}
