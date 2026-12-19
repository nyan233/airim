package rpc

import (
	"net/netip"
	"os"
	"strconv"
	"syscall"
	"testing"
)

// A child process holding the old socket keeps its epoll registration alive
// even after the parent closes the descriptor and reuses its number.
func TestClientSocketCloseOnExec(t *testing.T) {
	_, addr := startLoopback(t, &loopbackRPC{})
	target := netip.MustParseAddrPort(addr)
	entries, err := os.ReadDir("/proc/self/fd")
	if err != nil {
		t.Fatal(err)
	}
	for _, entry := range entries {
		fd, err := strconv.Atoi(entry.Name())
		if err != nil {
			continue
		}
		peer, _ := syscall.Getpeername(fd)
		tcp, ok := peer.(*syscall.SockaddrInet4)
		if !ok || tcp.Port != int(target.Port()) || tcp.Addr != target.Addr().As4() {
			continue
		}
		flags, _, errno := syscall.Syscall(syscall.SYS_FCNTL, uintptr(fd), syscall.F_GETFD, 0)
		if errno != 0 {
			t.Fatal(errno)
		}
		if flags&syscall.FD_CLOEXEC == 0 {
			t.Fatal("RPC client socket would be inherited by child processes")
		}
		return
	}
	t.Fatalf("no RPC connection to %s", addr)
}
