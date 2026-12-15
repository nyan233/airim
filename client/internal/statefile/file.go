// Package statefile adapts the TUI's private PB file to protocol state changes.
package statefile

import (
	"errors"
	"os"
	"path/filepath"

	"github.com/nyan233/airim/client/core"
	clientpb "github.com/nyan233/airim/client/pb"
	"google.golang.org/protobuf/proto"
)

func Open(path string) (*core.RuntimeOptions, error) {
	if path == "" {
		return nil, nil
	}
	data, err := os.ReadFile(path)
	if err != nil && !errors.Is(err, os.ErrNotExist) {
		return nil, err
	}
	opts := &core.RuntimeOptions{}
	if len(data) > 0 {
		opts.Initial = &clientpb.RuntimeState{}
		if err := proto.Unmarshal(data, opts.Initial); err != nil {
			return nil, err
		}
	}
	opts.OnState = func(change *clientpb.StateChange) error {
		data, err := proto.Marshal(change.State)
		if err != nil {
			return err
		}
		return save(path, data)
	}
	return opts, nil
}

func save(path string, data []byte) error {
	dir := filepath.Dir(path)
	if err := os.MkdirAll(dir, 0700); err != nil {
		return err
	}
	tmp, err := os.CreateTemp(dir, ".airim-state-*")
	if err != nil {
		return err
	}
	defer os.Remove(tmp.Name())
	_, err = tmp.Write(data)
	if err == nil {
		err = tmp.Sync()
	}
	closeErr := tmp.Close()
	if err != nil || closeErr != nil {
		return errors.Join(err, closeErr)
	}
	return os.Rename(tmp.Name(), path)
}
