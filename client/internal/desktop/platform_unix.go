//go:build darwin || linux

package desktop

import (
	"os"
	"path/filepath"
	"sync"
	"sync/atomic"
	"syscall"

	"fyne.io/systray"
)

func privateRoot() (string, error) {
	if root := os.Getenv("XDG_RUNTIME_DIR"); root != "" {
		return root, nil
	}
	return os.TempDir(), nil
}
func protectDir(path string) error {
	s, err := os.Lstat(path)
	if err != nil || !s.IsDir() || s.Mode().Perm()&0077 != 0 || int(s.Sys().(*syscall.Stat_t).Uid) != os.Getuid() {
		return errScope
	}
	return nil
}

type platform struct {
	once  sync.Once
	ready chan struct{}
	up    atomic.Bool
	native
}

func (s *platform) started() chan struct{} {
	s.once.Do(func() { s.ready = make(chan struct{}) })
	return s.ready
}
func (s *platform) available() bool { return s.up.Load() && s.hasTray() }
func (s *platform) quit()           { <-s.started(); systray.Quit() }
func (s *platform) hold(v bool) {
	title := "AirIM"
	if v {
		title += " · 保留未完成的操作"
	}
	systray.SetTooltip(title)
}
func (s *platform) ring(ref string, n callCard) bool {
	return s.native.ring(ref, n.title+" · "+n.body)
}
func (s *platform) duration(string, string)          {}
func (s *platform) updateCard(string, callCard) bool { return false }
func (s *platform) message(ref string, n presentation) bool {
	return s.native.notify(ref, n.title+" · "+n.body)
}
func (s *platform) run(action func(int, string)) {
	systray.Run(func() {
		exe, _ := os.Executable()
		icon, err := os.ReadFile(filepath.Join(filepath.Dir(exe), "data", "flutter_assets", "assets", "airim.png"))
		if err == nil && len(icon) > 0 {
			systray.SetIcon(icon)
		} else {
			systray.SetTitle("AirIM")
		}
		systray.SetTooltip("AirIM")
		show := systray.AddMenuItem("打开 AirIM", "")
		ret := systray.AddMenuItem("返回通话", "")
		settings := systray.AddMenuItem("通知设置", "")
		quit := systray.AddMenuItem("退出 AirIM", "")
		s.init(action)
		s.up.Store(true)
		close(s.started())
		go func() {
			for {
				select {
				case <-show.ClickedCh:
					action(1, "")
				case <-ret.ClickedCh:
					action(7, "")
				case <-settings.ClickedCh:
					action(6, "")
				case <-quit.ClickedCh:
					action(2, "")
					return
				}
			}
		}()
	}, func() { s.up.Store(false) })
}
