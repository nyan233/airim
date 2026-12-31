package desktop

/*
#cgo darwin LDFLAGS: -framework Cocoa -framework UserNotifications
#include <stdlib.h>
void setupAlerts(void);
int postAlert(const char*, const char*, int);
void dismissAlert(const char*);
*/
import "C"

import "unsafe"

var onAlert func(int, string)

type native struct{}

func (s *native) init(action func(int, string)) { onAlert = action; C.setupAlerts() }

//export airimAction
func airimAction(code C.int, id *C.char) { go onAlert(int(code), C.GoString(id)) }
func (s *native) hasTray() bool          { return true }
func (s *native) post(ref, title string, call int) bool {
	a, b := C.CString(ref), C.CString(title)
	defer C.free(unsafe.Pointer(a))
	defer C.free(unsafe.Pointer(b))
	return C.postAlert(a, b, C.int(call)) != 0
}
func (s *native) notify(ref, title string) bool { return s.post(ref, title, 0) }
func (s *native) ring(ref, title string) bool   { return s.post(ref, title, 1) }
func (s *native) remove(ref string) {
	a := C.CString(ref)
	defer C.free(unsafe.Pointer(a))
	C.dismissAlert(a)
}
func (s *native) silence(ref string) { s.remove(ref) }
