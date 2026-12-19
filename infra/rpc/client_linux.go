package rpc

import (
	"syscall"

	"github.com/nyan233/littlerpc/core/common/transport"
)

func init() {
	clientNetwork = "airim_tcp"
	transport.Manager.RegisterClientEngine(clientNetwork, func() transport.ClientBuilder {
		return linuxClient{transport.NewNBioBaseClient("tcp")}
	})
}

type linuxClient struct{ transport.ClientBuilder }

func (c linuxClient) EventDriveInter() transport.EventDriveInter {
	return clientEvents{c.ClientBuilder.EventDriveInter()}
}

type clientEvents struct{ transport.EventDriveInter }

func (e clientEvents) OnOpen(next func(transport.ConnAdapter)) {
	e.EventDriveInter.OnOpen(func(conn transport.ConnAdapter) {
		// nbio duplicates Go's TCP descriptor with dup, clearing FD_CLOEXEC.
		// Restore it before epoll registration. Otherwise a spawned service
		// can keep the old socket registered after a peer restart, and stale
		// hangups can close a new connection using the same descriptor number.
		if sc, ok := conn.(syscall.Conn); ok {
			if raw, err := sc.SyscallConn(); err == nil {
				_ = raw.Control(func(fd uintptr) { syscall.CloseOnExec(int(fd)) })
			}
		}
		next(conn)
	})
}
