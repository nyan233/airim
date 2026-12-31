package desktop

import (
	"golang.org/x/sys/windows"
	"image"
	"image/png"
	"os"
	"path/filepath"
	"testing"
	"unsafe"
)

// WM_PRINTCLIENT paints only this process's synthetic call, never the desktop.
func saveTestCard(t *testing.T, hwnd uintptr, name string) {
	t.Helper()
	dir := os.Getenv("AIRIM_TEST_CARD_DIR")
	if dir == "" {
		return
	}
	ui := windows.NewLazySystemDLL("user32.dll")
	gdi := windows.NewLazySystemDLL("gdi32.dll")
	var owner uint32
	ui.NewProc("GetWindowThreadProcessId").Call(hwnd, uintptr(unsafe.Pointer(&owner)))
	if owner != uint32(os.Getpid()) {
		t.Fatal("unexpected window")
	}
	dpi, _, _ := ui.NewProc("GetDpiForWindow").Call(hwnd)
	w, h := int((365*dpi+48)/96), int((176*dpi+48)/96)
	if name == "cancelled" {
		h = int((111*dpi + 48) / 96)
	}
	if w < 100 || w > 2400 {
		t.Fatal("unexpected DPI")
	}
	dc, _, _ := gdi.NewProc("CreateCompatibleDC").Call(0)
	defer gdi.NewProc("DeleteDC").Call(dc)
	header := [10]uint32{40, uint32(w), uint32(-h), 32<<16 | 1}
	var data *byte
	bmp, _, _ := gdi.NewProc("CreateDIBSection").Call(dc, uintptr(unsafe.Pointer(&header)), 0, uintptr(unsafe.Pointer(&data)), 0, 0)
	if bmp == 0 {
		t.Fatal("no test bitmap")
	}
	defer gdi.NewProc("DeleteObject").Call(bmp)
	old, _, _ := gdi.NewProc("SelectObject").Call(dc, bmp)
	defer gdi.NewProc("SelectObject").Call(dc, old)
	ui.NewProc("SendMessageW").Call(hwnd, 0x0318, dc, 4)
	buf := unsafe.Slice(data, 4*w*h)
	out := image.NewRGBA(image.Rect(0, 0, w, h))
	for i := 0; i < len(buf); i += 4 {
		out.Pix[i], out.Pix[i+1], out.Pix[i+2], out.Pix[i+3] = buf[i+2], buf[i+1], buf[i], 255
	}
	f, err := os.Create(filepath.Join(dir, name+".png"))
	if err != nil {
		t.Fatal(err)
	}
	defer f.Close()
	if err = png.Encode(f, out); err != nil {
		t.Fatal(err)
	}
}
