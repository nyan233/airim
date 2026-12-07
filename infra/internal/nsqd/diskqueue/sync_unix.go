//go:build !windows

package diskqueue

import (
	"errors"
	"os"
)

func SyncDirectory(path string) error {
	f, err := os.Open(path)
	if err != nil {
		return err
	}
	return errors.Join(f.Sync(), f.Close())
}
