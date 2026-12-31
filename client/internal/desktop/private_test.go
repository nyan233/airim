package desktop

import (
	"testing"

	"github.com/nyan233/airim/client/pb"
	msg "github.com/nyan233/airim/client/pb/message"
	"google.golang.org/protobuf/proto"
)

func TestPrivatePageCanReopenAndRevoke(t *testing.T) {
	s := testStore(t)
	k := &pb.StoreChat{PeerId: 8}
	enc := &msg.EncryptedContent{Protocol: "airim-sealed-text-v1", Envelopes: []*msg.DeviceEnvelope{{DeviceId: "test", Ciphertext: []byte{1, 2}}}}
	e := &msg.Entry{SenderId: 8, MsgId: 1, Kind: msg.Kind_KIND_ENCRYPTED, Content: &msg.MessageContent{Body: &msg.MessageContent_Encrypted{Encrypted: enc}}}
	q := &pb.StoreRequest{Operation: pb.StoreOperation_STORE_COMMIT, OwnerId: 7, Epoch: s.epoch, Changes: []*pb.ConversationState{{PeerId: 8, Cursor: 1, Messages: []*msg.Entry{e}}}}
	commit := func() {
		t.Helper()
		q.BaseRevision = s.rev
		q.TxId++
		r, err := s.exchange(q)
		if err != nil || r.Conflict {
			t.Fatal(err)
		}
	}
	commit()
	scope := vaultScope(s.header)
	read := &pb.DesktopPrivate{Operation: pb.DesktopPrivate_READ_BODIES, Scope: scope, Peer: 8, Rows: []*pb.DesktopPrivateRow{{Id: 1}}}
	body := func() *pb.DesktopPrivateRow {
		t.Helper()
		r, err := s.private(read)
		if err != nil || len(r.Rows) != 1 {
			t.Fatal("expected private row", err)
		}
		return r.Rows[0]
	}
	row := body()
	if len(row.Envelope) == 0 {
		t.Fatal("missing envelope")
	}
	page, err := s.page(&pb.DesktopQuery{Kind: pb.DesktopQuery_WINDOW, Owner: 7, Count: 50, Budget: 1024, Chats: []*pb.StoreChat{k}})
	if err != nil || len(page.Window.Messages) != 1 || len(page.Window.Messages[0].Content.GetEncrypted().Envelopes) != 0 {
		t.Fatal("private envelope leaked into page")
	}
	row.Plaintext = proto.String("verified")
	open := &pb.DesktopPrivate{Operation: pb.DesktopPrivate_OPEN_BODY, Scope: scope, Peer: 8, Rows: []*pb.DesktopPrivateRow{row}}
	if r, err := s.private(open); err != nil || !r.Updated {
		t.Fatal(err)
	}
	commit()
	if body().GetPlaintext() != "verified" {
		t.Fatal("duplicate replaced opened message")
	}
	q.Revocations = []*pb.StoreRevocation{{Chat: k, MessageId: 1, RevokedAtMs: 567}}
	commit()
	if r, err := s.private(open); err != nil || r.Updated || body().Plaintext != nil {
		t.Fatal("late decrypt revived a revoked message")
	}
	read.Scope += "other"
	if _, err := s.private(read); err == nil {
		t.Fatal("other device read")
	}
}
