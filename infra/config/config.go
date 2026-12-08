// Package config loads typed configuration and publishes immutable snapshots.
package config

import (
	"context"
	"errors"
	"log/slog"
	"sync/atomic"
)

const MaxDocumentBytes = 1 << 20

// Snapshot describes one complete configuration. Version is the metakv version
// for remote sources and zero for files. A missing remote key has Present=false.
type Snapshot[T any] struct {
	Value   T
	Present bool
	Version uint64
}

// Config holds the latest snapshot. Use a constructor to create it and cancel
// the constructor's context to stop watching. A Config must not be copied.
type Config[T any] struct {
	current atomic.Value
}

// Load returns a snapshot in one atomic read. Treat any maps, slices, or
// pointers reachable from Value as read-only, including after a later reload.
func (c *Config[T]) Load() Snapshot[T] {
	return c.current.Load().(Snapshot[T])
}

type Options[T any] struct {
	// Validate is called with a newly decoded value before publishing it.
	Validate func(T) error
	// OnError reports reload failures from the watch goroutine. Leave it nil
	// to log a warning without printing the configuration or decoder error.
	OnError func(error)
}

func resolveOptions[T any](options []Options[T]) (Options[T], error) {
	switch len(options) {
	case 0:
		return Options[T]{}, nil
	case 1:
		return options[0], nil
	default:
		return Options[T]{}, errors.New("expected at most one config options value")
	}
}

func (o Options[T]) report(ctx context.Context, source string, err error) {
	if ctx.Err() != nil {
		return
	}
	if o.OnError != nil {
		o.OnError(err)
		return
	}
	slog.WarnContext(ctx, "configuration reload failed", "source", source)
}
