package desktop

import (
	"context"
	"sync"
	"time"

	"github.com/godbus/dbus/v5"
)

const desktopBus = "org.freedesktop.Notifications"

type native struct {
	mu  sync.Mutex
	bus *dbus.Conn
	ids map[string]uint32
}

func (s *native) init(action func(int, string)) {
	s.ids = map[string]uint32{}
	b, err := dbus.SessionBus()
	if err != nil {
		return
	}
	s.bus = b
	ch := make(chan *dbus.Signal, 16)
	b.Signal(ch)
	b.AddMatchSignal(dbus.WithMatchInterface(desktopBus))
	go func() {
		for event := range ch {
			if len(event.Body) < 1 {
				continue
			}
			id, ok := event.Body[0].(uint32)
			if !ok {
				continue
			}
			s.mu.Lock()
			ref := ""
			for key, n := range s.ids {
				if id == n {
					ref = key
					break
				}
			}
			if event.Name == desktopBus+".NotificationClosed" {
				delete(s.ids, ref)
			}
			s.mu.Unlock()
			if ref == "" || event.Name != desktopBus+".ActionInvoked" || len(event.Body) < 2 {
				continue
			}
			switch event.Body[1] {
			case "answer":
				action(3, ref)
			case "reject":
				action(4, ref)
			case "default":
				action(5, ref)
			}
		}
	}()
}
func (s *native) hasTray() bool {
	if s.bus == nil {
		return false
	}
	var has bool
	ctx, cancel := context.WithTimeout(context.Background(), time.Second)
	defer cancel()
	s.bus.BusObject().CallWithContext(ctx, "org.freedesktop.DBus.NameHasOwner", 0, "org.kde.StatusNotifierWatcher").Store(&has)
	return has
}
func (s *native) send(ref, title string, actions []string) bool {
	if s.bus == nil {
		return false
	}
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
	defer cancel()
	s.mu.Lock()
	defer s.mu.Unlock()
	var id uint32
	err := s.bus.Object(desktopBus, "/org/freedesktop/Notifications").CallWithContext(ctx, desktopBus+".Notify", 0,
		"AirIM", s.ids[ref], "", "AirIM", title, actions, map[string]dbus.Variant{"sound-name": dbus.MakeVariant("message-new-instant")}, int32(-1)).Store(&id)
	if err == nil {
		s.ids[ref] = id
	}
	return err == nil
}
func (s *native) notify(ref, title string) bool {
	return s.send(ref, title, []string{"default", "打开"})
}
func (s *native) ring(ref, title string) bool {
	return s.send(ref, title, []string{"answer", "接听", "reject", "拒绝"})
}
func (s *native) remove(ref string) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if id := s.ids[ref]; id != 0 {
		s.bus.Object(desktopBus, "/org/freedesktop/Notifications").Call(desktopBus+".CloseNotification", dbus.FlagNoReplyExpected, id)
	}
	delete(s.ids, ref)
}
func (s *native) silence(ref string) { s.remove(ref) }
