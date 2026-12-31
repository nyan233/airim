package desktop

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"time"

	"github.com/nyan233/airim/client/pb"
	call "github.com/nyan233/airim/client/pb/call"
)

// Stage values are shared with the in-process Windows adapter.
type callStage uint8

const (
	incoming callStage = iota
	answering
	outgoing
	connecting
	ongoing
	finished
)

type callCard struct {
	presentation
	stage   callStage
	video   bool
	theme   string
	expires int64
}

func (c *calls) name(peer int64) string {
	name := noticeLine(c.d.displayName(peer, ""), 60)
	if name == "" {
		name = c.d.text("AirIM 通话", "AirIM call")
	}
	return name
}
func clockText(start int64) string {
	seconds := max(int64(0), (time.Now().UnixMilli()-start)/1000)
	return fmt.Sprintf("%02d:%02d", seconds/60, seconds%60)
}
func (c *calls) card(stage callStage, detail string) callCard {
	v := c.current
	owner, _, _ := c.d.store.identity()
	peer := v.CallerId
	if peer == owner {
		peer = v.CalleeId
	}
	l := c.d.language()
	kind := l.pick("语音通话", "Voice call")
	if v.Video {
		kind = l.pick("视频通话", "Video call")
	}
	var expires int64
	switch stage {
	case incoming:
		detail = l.pick("邀请你语音通话", "Incoming voice call")
		if v.Video {
			detail = l.pick("邀请你视频通话", "Incoming video call")
		}
		expires = v.ExpiresAtMs
	case answering:
		detail = l.pick("正在接听…", "Answering…")
		expires = v.ExpiresAtMs
	case outgoing:
		detail = kind + " · " + l.pick("等待对方接听…", "Waiting for an answer…")
		expires = v.ExpiresAtMs
	case connecting:
		detail = kind + " · " + l.pick("正在连接…", "Connecting…")
	case ongoing:
		detail = l.pick("语音通话中", "Voice call in progress")
		if v.Video {
			detail = l.pick("视频通话中", "Video call in progress")
		}
		detail += " · " + clockText(v.ConnectedAtMs)
	case finished:
		expires = time.Now().Add(3 * time.Second).UnixMilli()
	}
	theme, _ := os.ReadFile(filepath.Join(c.d.support, "theme.txt"))
	return callCard{presentation: presentation{title: c.name(peer), body: detail, photo: c.d.portrait(peer), english: bool(l)}, stage: stage, theme: strings.TrimSpace(string(theme)), expires: expires, video: v.Video}
}

func (c *calls) endCard(v *call.Call, elsewhere bool) {
	if c.alarm == "" || c.current == nil || c.d.paused() {
		return
	}
	owner, _, _ := c.d.store.identity()
	caller := c.current.CallerId == owner
	l := c.d.language()
	detail := l.pick("通话结束", "Call ended")
	switch {
	case elsewhere:
		detail = l.pick("已在其他设备接听", "Answered on another device")
	case v.GetReason() == call.Reason_MISSED:
		if caller {
			detail = l.pick("无人接听", "No answer")
		} else {
			detail = l.pick("未接来电", "Missed call")
		}
	case v.GetReason() == call.Reason_DECLINED:
		if caller {
			detail = l.pick("对方已拒接", "Call declined")
		} else {
			detail = l.pick("已拒绝", "Declined")
		}
	case v.GetReason() == call.Reason_BUSY:
		detail = l.pick("对方忙线", "Busy")
	case v.GetReason() == call.Reason_FAILED:
		detail = l.pick("连接失败", "Connection failed")
	case v.GetReason() == call.Reason_CANCELLED || c.current.Phase == call.Phase_RINGING:
		if caller {
			detail = l.pick("已取消", "Cancelled")
		} else {
			detail = l.pick("对方已取消", "Caller cancelled")
		}
	case c.current.ConnectedAtMs > 0:
		detail += " · " + clockText(c.current.ConnectedAtMs)
	}
	// A finished call has no actionable reference. Native expiry is independent
	// of the next invitation; a dismissed card must not be shown again.
	if c.h.shell.updateCard(c.alarm, c.card(finished, detail)) {
		c.alarm = ""
	}
}

func (c *calls) window(p *connection, w *pb.DesktopWindow) (*pb.DesktopWindow, error) {
	c.mu.Lock()
	defer c.mu.Unlock()
	if p.peer != c.peer {
		return nil, errScope
	}
	switch w.Action {
	case pb.DesktopWindow_HIDDEN:
		c.hidden = true
		c.refreshCard()
	case pb.DesktopWindow_VISIBLE:
		c.hidden = false
		if c.granted {
			c.quiet()
		}
	default:
		return nil, errScope
	}
	return w, nil
}
func (c *calls) refreshCard() {
	if !c.hidden || !c.granted || c.current == nil {
		return
	}
	if c.d.paused() {
		c.quiet()
		return
	}
	stage := connecting
	if c.current.Phase == call.Phase_RINGING {
		stage = outgoing
	} else if c.current.ConnectedAtMs > 0 {
		stage = ongoing
	}
	if c.alarm != "" && stage == c.stage {
		return
	}
	ref := c.alarm
	if ref == "" {
		ref = fmt.Sprintf("%x", randomKey()[:16])
	}
	if c.h.shell.updateCard(ref, c.card(stage, "")) {
		c.alarm = ref
		c.stage = stage
		if stage == ongoing {
			start := c.current.ConnectedAtMs
			label := c.card(stage, "").body
			label = label[:strings.LastIndex(label, " · ")]
			go c.tick(ref, start, label)
		}
	}
}
func (c *calls) tick(ref string, start int64, label string) {
	ticker := time.NewTicker(time.Second)
	defer ticker.Stop()
	for {
		select {
		case <-c.d.ctx.Done():
			return
		case <-ticker.C:
			c.mu.Lock()
			active := c.hidden && c.granted && c.alarm == ref && c.stage == ongoing
			c.mu.Unlock()
			if !active {
				return
			}
			c.h.shell.duration(ref, label+" · "+clockText(start))
		}
	}
}

func (c *calls) action(ref string, end bool) {
	c.mu.Lock()
	if ref == "" || ref != c.alarm || c.current == nil || c.expired() {
		c.mu.Unlock()
		return
	}
	if c.granted {
		if end {
			c.hangup()
			c.finish()
		} else {
			c.h.callEvent(pb.DesktopMethod_WINDOW, &pb.DesktopWindow{})
		}
		c.mu.Unlock()
		return
	}
	c.mu.Unlock()
	// The card body can restore the app; only its answer button grants consent.
	if !end {
		c.h.show(nil)
	}
}
