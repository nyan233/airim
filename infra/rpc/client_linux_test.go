package rpc

import (
	"context"
	"errors"
	"net"
	"net/netip"
	"os"
	"strconv"
	"syscall"
	"testing"
	"time"
)

// A stalled connection to a retired task must not prevent the scheduler
// from opening a fresh connection to a healthy executor.
func TestClientDialDoesNotBlockOtherAddresses(t *testing.T) {
	slow, err := net.ListenTCP("tcp4", &net.TCPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	defer slow.Close()
	raw, err := slow.SyscallConn()
	if err != nil {
		t.Fatal(err)
	}
	// Linux admits backlog+1 completed handshakes. Leave them unaccepted
	// so the next connect stalls without relying on an external network.
	var listenErr error
	if err := raw.Control(func(fd uintptr) { listenErr = syscall.Listen(int(fd), 1) }); err != nil || listenErr != nil {
		t.Fatal(err, listenErr)
	}
	addr := slow.Addr().String()
	for range 2 {
		conn, err := net.DialTimeout("tcp4", addr, time.Second)
		if err != nil {
			t.Fatal(err)
		}
		defer conn.Close()
	}
	if conn, err := net.DialTimeout("tcp4", addr, 100*time.Millisecond); err == nil {
		conn.Close()
		t.Skip("kernel did not stall a connection to the full accept queue")
	} else if e, ok := err.(net.Error); !ok || !e.Timeout() {
		t.Fatal(err)
	}
	ctx, cancel := context.WithTimeout(t.Context(), 200*time.Millisecond)
	defer cancel()
	if _, err := FetchMetrics(ctx, addr); !errors.Is(err, context.DeadlineExceeded) {
		t.Fatalf("expected a deadline on the stalled address, got %v", err)
	}
	// startLoopback requires a successful RPC on a new address.
	startLoopback(t, &loopbackRPC{})
}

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
