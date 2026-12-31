package desktop

import (
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/nyan233/airim/client/pb"
	m "github.com/nyan233/airim/client/pb/message"
	user "github.com/nyan233/airim/client/pb/user"
	"google.golang.org/protobuf/proto"
)

const testGateway = "http://127.0.0.1:1"

// Exercise exactly the schema created by the legacy Dart host, including
// its triggers. A schema change should break this interoperability test.
func testStore(t *testing.T) *Store {
	t.Helper()
	path := filepath.Join(t.TempDir(), "设备.pb")
	db, err := database(path+".sqlite", 512)
	if err != nil {
		t.Fatal(err)
	}
	for _, name := range []string{"device_database", "message_store"} {
		b, err := os.ReadFile("../../desktop/lib/storage/" + name + ".dart")
		if err != nil {
			t.Fatal(err)
		}
		for i, s := range strings.Split(string(b), "'''") {
			if i%2 == 1 && strings.HasPrefix(strings.TrimSpace(s), "CREATE ") {
				if _, err = db.Exec(s); err != nil {
					t.Fatal(err)
				}
			}
		}
	}
	h := &pb.RuntimeState{GatewayEndpoint: testGateway, DeviceInstanceId: "id", OwnerId: 7, Session: &user.AuthResponse{Profile: &user.Profile{Id: 7}, SessionToken: "fixture", DeviceId: "test"}}
	if _, err = db.Exec("INSERT INTO local_device(id,header,rev) VALUES(1,?,0)", encode(h)); err != nil {
		t.Fatal(err)
	}
	if _, err = db.Exec("PRAGMA user_version=2"); err != nil {
		t.Fatal(err)
	}
	db.Close()
	s, err := OpenStore(path, testGateway)
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(s.Close)
	return s
}

func TestDurablePages(t *testing.T) {
	s := testStore(t)
	ref := &pb.StoreChat{PeerId: 8}
	q := &pb.StoreRequest{Operation: pb.StoreOperation_STORE_COMMIT, Epoch: s.epoch, OwnerId: 7}
	commit := func(cursor, mid int64) *pb.StoreReply {
		t.Helper()
		q.TxId++
		q.BaseRevision = s.rev
		c := &pb.ConversationState{PeerId: 8, Cursor: cursor}
		if mid > 0 {
			c.Messages = []*m.Entry{{SenderId: 8, MsgId: mid, Content: &m.MessageContent{Body: &m.MessageContent_Text{Text: &m.TextContent{Text: "你好"}}}}}
		}
		q.Changes = []*pb.ConversationState{c}
		r, err := s.exchange(q)
		if err != nil || r.Conflict {
			t.Fatalf("commit %v %v", r, err)
		}
		again, err := s.exchange(q)
		if err != nil || !proto.Equal(r, again) {
			t.Fatal("lost acknowledgement", err)
		}
		return r
	}
	commit(1, 1)
	commit(1, 3)
	q.History = true
	q.BeforeId = 3
	if r := commit(9, 2); r.Progress[0].Cursor != 1 {
		t.Fatal("history confirmed a gap")
	}
	q.History = false
	if r := commit(2, 2); r.Progress[0].Cursor != 3 {
		t.Fatal("contiguous delivery did not join")
	}
	q.Revocations = []*pb.StoreRevocation{{Chat: ref, MessageId: 2, RevokedAtMs: 123}}
	commit(3, 0)
	q.Revocations = nil
	commit(3, 2)
	p, err := s.page(&pb.DesktopQuery{Owner: 7, Kind: pb.DesktopQuery_WINDOW, Chats: []*pb.StoreChat{ref}, Count: 50, Budget: 512 << 10})
	if err != nil || len(p.Window.Messages) != 3 || p.Window.Messages[1].Content != nil {
		t.Fatal(err, p)
	}
	p, err = s.page(&pb.DesktopQuery{Owner: 7, Kind: pb.DesktopQuery_SUMMARIES, After: -1})
	if err != nil || len(p.Rows) != 1 || p.Rows[0].Unread != 2 {
		t.Fatal(err, p)
	}
	q.History = true
	if r, err := s.exchange(q); err != nil || !r.Conflict {
		t.Fatal("changed replay accepted")
	}
	q.History = false
	q.TxId++
	q.BaseRevision = s.rev
	q.Changes = append(q.Changes, &pb.ConversationState{PeerId: 8, Cursor: 1})
	q.Queued = []*pb.PendingSend{{PeerId: 8, ClientMsgId: "rollback"}}
	if _, err := s.exchange(q); err == nil {
		t.Fatal("cursor regression")
	}
	opts, err := s.options()
	if err != nil || len(opts.Initial.PendingSends) != 0 || len(opts.Initial.Conversations[0].Messages) != 0 {
		t.Fatal("failed transaction visible", err)
	}
	if _, err = s.page(&pb.DesktopQuery{Owner: 9, Kind: pb.DesktopQuery_SUMMARIES}); err == nil {
		t.Fatal("cross account read")
	}
}
