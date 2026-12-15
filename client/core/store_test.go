package core

import (
	"sync"
	"testing"

	clientpb "github.com/nyan233/airim/client/pb"
	"google.golang.org/protobuf/proto"
)

func testOptions(t *testing.T, s Store) *RuntimeOptions {
	t.Helper()
	opts := &RuntimeOptions{}
	data, err := s.Load()
	if err != nil {
		t.Fatal(err)
	}
	if len(data) > 0 {
		opts.Initial = new(clientpb.RuntimeState)
		if err := proto.Unmarshal(data, opts.Initial); err != nil {
			t.Fatal(err)
		}
	}
	opts.OnState = func(change *clientpb.StateChange) error {
		data, err := proto.Marshal(change.State)
		if err != nil {
			return err
		}
		return s.Save(data)
	}
	return opts
}

// Store is a test fixture for simulating restarts and failed host writes.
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
