package desktop

import (
	"github.com/nyan233/airim/client/pb"
	m "github.com/nyan233/airim/client/pb/message"
	"testing"
)

func commitNotice(t *testing.T, d *device) {
	t.Helper()
	q := &pb.StoreRequest{Operation: pb.StoreOperation_STORE_COMMIT, Epoch: d.store.epoch, OwnerId: 7, TxId: 1, Changes: []*pb.ConversationState{{PeerId: 8, Cursor: 1, Messages: []*m.Entry{{MsgId: 1, SenderId: 8, Kind: m.Kind_KIND_TEXT, Content: &m.MessageContent{Body: &m.MessageContent_Text{Text: &m.TextContent{Text: "本机测试 <AirIM> & 你好"}}}}}}}}
	if r, err := d.store.exchange(q); err != nil || r.Conflict {
		t.Fatal("fixture commit", err)
	}
}
func TestOneUseRoles(t *testing.T) {
	s := scope{1, 2, 3}
	key := randomKey()
	h := &host{ui: &child{scope: s, proof: key}}
	p := &connection{role: pb.DesktopHello_CONTROL, scope: s, ctx: t.Context()}
	w := new(pb.DesktopHello)
	if h.authorize(&connection{role: pb.DesktopHello_CALL_CONTROL, scope: s}, w, key) || !h.authorize(p, w, key) || h.authorize(p, w, key) {
		t.Fatal("invalid proof handling")
	}
	p = &connection{role: pb.DesktopHello_DATA, scope: s, ctx: t.Context()}
	if h.authorize(p, w, key) || !h.authorize(p, w, w.Proof) || h.authorize(p, w, w.Proof) {
		t.Fatal("invalid data grant")
	}
}
