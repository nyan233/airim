package desktop

import (
	"context"
	"fmt"
	"os"
	"path/filepath"
	"sync"
	"time"

	"github.com/nyan233/airim/client/pb"
	user "github.com/nyan233/airim/client/pb/user"
	jjs "github.com/nyan233/jjs-go"
)

type notification struct {
	owner       int64
	chat        *pb.StoreChat
	mid         int64
	device, ref string
}
type alerts struct {
	d      *device
	h      *host
	mu     sync.Mutex
	shown  map[string]notification
	queue  chan *pb.RuntimeEvent
	seen   map[string]int64
	prefs  func(*pb.StoreChat) bool
	notify func(string, string) bool
	remove func(string)
}

func newAlerts(h *host, d *device) *alerts {
	a := &alerts{d: d, h: h, queue: make(chan *pb.RuntimeEvent, 64), shown: map[string]notification{}, seen: map[string]int64{}, notify: h.shell.notify, remove: h.shell.remove}
	a.prefs = func(k *pb.StoreChat) bool {
		ctx, cancel := context.WithTimeout(d.ctx, 3*time.Second)
		defer cancel()
		r, err := d.client.Runtime().Invoke(ctx, &user.GetConversationPreferencesRequest{PeerId: k.PeerId, GroupId: k.GroupId}, "user/GetConversationPreferences")
		if err != nil {
			return false
		}
		prefs := r.(*user.PreferencesResponse).Preferences
		return prefs != nil && !prefs.Muted && !prefs.Blocked
	}
	return a
}
func (d *device) paused() bool {
	var settings struct {
		Paused bool `json:"paused"`
	}
	b, err := os.ReadFile(filepath.Join(d.support, "notifications.json"))
	if os.IsNotExist(err) {
		return false
	}
	return err != nil || jjs.Unmarshal(b, &settings) != nil || settings.Paused
}
func (a *alerts) enqueue(e *pb.RuntimeEvent) {
	switch e.Kind {
	case pb.EventKind_REALTIME_NOTICE, pb.EventKind_MESSAGE_READ, pb.EventKind_MESSAGE_REVOKED, pb.EventKind_STATE, pb.EventKind_CONNECTED:
		select {
		case a.queue <- e:
		default:
		}
	}
}
func (a *alerts) run() {
	t := time.NewTicker(30 * time.Second)
	defer t.Stop()
	for {
		select {
		case <-a.d.ctx.Done():
			return
		case <-t.C:
			a.reconcile(true)
		case e := <-a.queue:
			if e.Kind == pb.EventKind_REALTIME_NOTICE {
				a.present(e)
			} else {
				a.reconcile(false)
			}
		}
	}
}
func (a *alerts) valid(n notification) bool {
	id, auth, _ := a.d.store.identity()
	if id != n.owner || auth.GetDeviceId() != n.device || auth.GetSessionToken() == "" || a.d.ctx.Err() != nil {
		return false
	}
	p, err := a.d.store.page(&pb.DesktopQuery{Owner: id, Kind: pb.DesktopQuery_READ, Read: &pb.StoreRequest{Operation: pb.StoreOperation_STORE_NOTICE, Chat: n.chat, AfterId: n.mid - 1, MessageId: n.mid}})
	return err == nil && len(p.Result.Entries) == 1 && p.Result.Entries[0].RevokedAtMs == 0
}
func (a *alerts) present(e *pb.RuntimeEvent) {
	if e.MessageId <= 0 || a.d.paused() || a.h.foreground.Load() > time.Now().UnixMilli() {
		return
	}
	owner, auth, gateway := a.d.store.identity()
	if auth.GetSessionToken() == "" {
		return
	}
	k := &pb.StoreChat{PeerId: e.PeerId, GroupId: e.GroupId}
	if err := a.d.store.db.QueryRow("SELECT joined FROM chat WHERE owner=? AND peer=? AND room=?", owner, k.PeerId, k.GroupId).Scan(&k.JoinedRevision); err != nil {
		return
	}
	key := fmt.Sprintf("p:%d", k.PeerId)
	if k.GroupId != "" {
		key = "g:" + k.GroupId
	}
	scope := hash(fmt.Sprintf("%s:%d:%s", gateway, owner, auth.DeviceId))[:32]
	ref := hash(fmt.Sprintf("airim:1:%d:%s:%s", owner, auth.DeviceId, key))[:32]
	n := notification{owner, k, e.MessageId, auth.DeviceId, ref}
	dedup := fmt.Sprintf("%s/%s/%d", scope, ref, k.JoinedRevision)
	if a.seen[dedup] >= n.mid || !a.prefs(k) || !a.valid(n) || a.h.foreground.Load() > time.Now().UnixMilli() {
		return
	}
	a.mu.Lock()
	defer a.mu.Unlock()
	if a.notify(ref, "收到新消息") {
		a.seen[dedup] = n.mid
		a.shown[ref] = n
	}
}
func (a *alerts) reconcile(checkPrefs bool) {
	a.mu.Lock()
	defer a.mu.Unlock()
	if len(a.shown) == 0 {
		return
	}
	paused := a.d.paused()
	for ref, n := range a.shown {
		if paused || !a.valid(n) || checkPrefs && !a.prefs(n.chat) {
			a.remove(ref)
			delete(a.shown, ref)
		}
	}
}
func (a *alerts) open(ref string) {
	a.mu.Lock()
	n, ok := a.shown[ref]
	a.mu.Unlock()
	w := &pb.DesktopWindow{}
	if ok && a.valid(n) && a.prefs(n.chat) {
		w.Chat = n.chat
		w.MessageId = n.mid
	}
	a.h.show(w)
}
func (a *alerts) clear() {
	a.mu.Lock()
	defer a.mu.Unlock()
	for ref := range a.shown {
		a.remove(ref)
		delete(a.shown, ref)
	}
}
