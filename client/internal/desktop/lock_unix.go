//go:build !windows

package desktop

import (
	"golang.org/x/sys/unix"
	"os"
)

// Match dart:io FileLock.exclusive (fcntl, not BSD flock).
func lockFile(f *os.File) error {
	return unix.FcntlFlock(f.Fd(), unix.F_SETLK, &unix.Flock_t{Type: unix.F_WRLCK, Whence: 0, Len: 1})
}
