package core

import (
	"errors"
	"os"
	"path/filepath"
	"sync"
)

// Store persists a complete protobuf runtime snapshot. A failed Save must leave
// the previous value readable.
type Store interface {
	Load() ([]byte, error)
	Save([]byte) error
}

type memoryStore struct {
	mu   sync.Mutex
	data []byte
}

func NewMemoryStore() Store { return &memoryStore{} }

func (s *memoryStore) Load() ([]byte, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	return append([]byte(nil), s.data...), nil
}

func (s *memoryStore) Save(data []byte) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.data = append([]byte(nil), data...)
	return nil
}

type fileStore struct{ path string }

func NewFileStore(path string) Store { return &fileStore{path: path} }

func (s *fileStore) Load() ([]byte, error) {
	data, err := os.ReadFile(s.path)
	if errors.Is(err, os.ErrNotExist) {
		return nil, nil
	}
	return data, err
}

func (s *fileStore) Save(data []byte) error {
	dir := filepath.Dir(s.path)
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
	return os.Rename(tmp.Name(), s.path)
}
