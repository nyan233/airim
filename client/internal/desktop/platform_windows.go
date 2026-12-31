package desktop

import (
	"os"
	"path/filepath"
	"runtime"
	"sync"
	"sync/atomic"
	"syscall"
	"unsafe"

	"golang.org/x/sys/windows"
	"golang.org/x/sys/windows/registry"
)

func privateRoot() (string, error) { return os.UserCacheDir() }
func protectDir(path string) error {
	st, err := os.Lstat(path)
	if err != nil || !st.IsDir() {
		return errScope
	}
	u, err := windows.GetCurrentProcessToken().GetTokenUser()
	if err != nil {
		return err
	}
	sd, err := windows.SecurityDescriptorFromString("D:P(A;OICI;FA;;;" + u.User.Sid.String() + ")")
	if err != nil {
		return err
	}
	acl, _, err := sd.DACL()
	if err != nil {
		return err
	}
	return windows.SetNamedSecurityInfo(path, windows.SE_FILE_OBJECT, windows.DACL_SECURITY_INFORMATION|windows.PROTECTED_DACL_SECURITY_INFORMATION, nil, nil, acl, nil)
}

type platform struct {
	once     sync.Once
	ready    chan struct{}
	up       atomic.Bool
	send     *windows.LazyProc
	postMu   sync.Mutex
	quitting bool
}

func (s *platform) started() chan struct{} {
	s.once.Do(func() { s.ready = make(chan struct{}) })
	return s.ready
}
func (s *platform) available() bool { return s.up.Load() }
func (s *platform) run(action func(int, string)) {
	runtime.LockOSThread()
	defer runtime.UnlockOSThread()
	exe, _ := os.Executable()
	dll := windows.NewLazyDLL(filepath.Join(filepath.Dir(exe), "airim_shell.dll"))
	loop := dll.NewProc("AirimLoop")
	s.send = dll.NewProc("AirimPost")
	if loop.Find() != nil || s.send.Find() != nil {
		close(s.started())
		return
	}
	callback := syscall.NewCallback(func(what uintptr, value *uint16) uintptr {
		switch what {
		case 0:
			s.up.Store(value != nil)
			close(s.started())
		case 9:
			s.up.Store(value != nil)
		default:
			ref := ""
			if value != nil {
				ref = windows.UTF16PtrToString(value)
			}
			go action(int(what), ref)
		}
		return 0
	})
	var activation uintptr
	if os.Getenv("AIRIM_SUPPORT_DIR") == "" && os.Getenv("AIRIM_STATE") == "" && filepath.Base(exe) == "airim-host.exe" && registerWindowsToasts(exe) == nil {
		activation = 1
	}
	loop.Call(callback, activation)
	s.up.Store(false)
}
func (s *platform) post(kind uintptr, ref, title string) bool {
	return s.display(kind, ref, presentation{title: "AirIM", body: title}, 0, 0)
}
func (s *platform) message(ref string, n presentation) bool { return s.display(1, ref, n, 0, 0) }
func (s *platform) display(kind uintptr, ref string, notice presentation, flags uintptr, expires int64) bool {
	s.postMu.Lock()
	defer s.postMu.Unlock()
	if s.quitting {
		return false
	}
	if kind == 0 {
		s.quitting = true
	}
	if s.send == nil {
		return false
	}
	a, err := windows.UTF16PtrFromString(ref)
	if err != nil {
		return false
	}
	b, err := windows.UTF16PtrFromString(notice.body)
	if err != nil {
		return false
	}
	heading, err := windows.UTF16PtrFromString(notice.title)
	if err != nil {
		return false
	}
	photo, err := windows.UTF16PtrFromString(notice.photo)
	if err != nil {
		return false
	}
	if notice.english {
		flags |= 1
	}
	ok, _, _ := s.send.Call(kind, uintptr(unsafe.Pointer(a)), uintptr(unsafe.Pointer(b)), uintptr(unsafe.Pointer(heading)), uintptr(unsafe.Pointer(photo)), flags, uintptr(expires))
	return ok != 0
}
func (s *platform) quit()                            { <-s.started(); s.post(0, "", "") }
func (s *platform) notify(ref, title string) bool    { return s.post(1, ref, title) }
func (s *platform) remove(ref string)                { s.post(2, ref, "") }
func (s *platform) ring(ref string, n callCard) bool { return s.updateCard(ref, n) }
func (s *platform) duration(ref, body string)        { s.post(9, ref, body) }
func (s *platform) updateCard(ref string, n callCard) bool {
	flags := uintptr(n.stage) << 8
	if n.video {
		flags |= 2
	}
	dark := n.theme == "dark"
	if n.theme != "dark" && n.theme != "light" {
		if key, err := registry.OpenKey(registry.CURRENT_USER, "Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize", registry.QUERY_VALUE); err == nil {
			v, _, err := key.GetIntegerValue("AppsUseLightTheme")
			dark = err == nil && v == 0
			key.Close()
		}
	}
	if dark {
		flags |= 4
	}
	return s.display(3, ref, n.presentation, flags, n.expires)
}
func (s *platform) silence(ref string) { s.post(4, ref, "") }
func (s *platform) hold(v bool) {
	if v {
		s.post(5, "", "AirIM · 保留未完成的操作")
	} else {
		s.post(5, "", "AirIM")
	}
}
func (s *platform) permitted() bool { return s.post(6, "", "") }

// Register only for the normal desktop profile. Isolated tests, benchmarks
// and side-by-side data roots must never replace an installed COM server.
func registerWindowsToasts(exe string) error {
	const id = "{9db33c52-eeed-4668-bbc9-8713c9297e27}"
	const classes = "Software\\Classes\\"
	server, _, err := registry.CreateKey(registry.CURRENT_USER, classes+"CLSID\\"+id+"\\LocalServer32", registry.SET_VALUE)
	if err != nil {
		return err
	}
	defer server.Close()
	if err = server.SetStringValue("", "\""+exe+"\" -Embedding"); err != nil {
		return err
	}
	app, _, err := registry.CreateKey(registry.CURRENT_USER, classes+"AppUserModelId\\io.github.nyan233.airim", registry.SET_VALUE)
	if err != nil {
		return err
	}
	defer app.Close()
	if err = app.SetStringValue("DisplayName", "AirIM"); err != nil {
		return err
	}
	if err = app.SetStringValue("IconUri", filepath.Join(filepath.Dir(exe), "data", "flutter_assets", "windows", "runner", "resources", "app_icon.ico")); err != nil {
		return err
	}
	return app.SetStringValue("CustomActivator", id)
}
