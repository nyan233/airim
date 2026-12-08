package config

import (
	"bytes"
	"context"
	"errors"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"time"

	"github.com/pelletier/go-toml/v2"
)

// NewTomlConfig loads a required TOML file and checks its contents once per second.
// Reading the path again on each check also detects atomic file replacement.
func NewTomlConfig[T any](ctx context.Context, path string, options ...Options[T]) (*Config[T], error) {
	if path == "" {
		return nil, errors.New("TOML configuration path is required")
	}
	path, err := filepath.Abs(path)
	if err != nil {
		return nil, err
	}
	opts, err := resolveOptions(options)
	if err != nil {
		return nil, err
	}
	initial, err := readFile(path)
	if err != nil {
		return nil, err
	}
	snapshot, err := decodeTOML(initial, opts)
	if err != nil {
		return nil, fmt.Errorf("load TOML config %q: %w", path, err)
	}
	if err := ctx.Err(); err != nil {
		return nil, err
	}
	c := new(Config[T])
	c.current.Store(snapshot)
	go c.watchFile(ctx, path, initial, opts)
	return c, nil
}

func readFile(path string) ([]byte, error) {
	info, err := os.Stat(path)
	if err != nil {
		return nil, err
	}
	if !info.Mode().IsRegular() {
		return nil, fmt.Errorf("TOML config %q must be a regular file", path)
	}
	file, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer file.Close()
	data, err := io.ReadAll(io.LimitReader(file, MaxDocumentBytes+1))
	if err == nil && len(data) > MaxDocumentBytes {
		return nil, fmt.Errorf("TOML config %q exceeds %d bytes", path, MaxDocumentBytes)
	}
	return data, err
}

func decodeTOML[T any](data []byte, opts Options[T]) (Snapshot[T], error) {
	snapshot := Snapshot[T]{Present: true}
	if err := toml.NewDecoder(bytes.NewReader(data)).DisallowUnknownFields().Decode(&snapshot.Value); err != nil {
		return snapshot, err
	}
	if opts.Validate != nil {
		return snapshot, opts.Validate(snapshot.Value)
	}
	return snapshot, nil
}

func (c *Config[T]) watchFile(ctx context.Context, path string, last []byte, opts Options[T]) {
	ticker := time.NewTicker(time.Second)
	defer ticker.Stop()
	var readFailed bool
	for {
		select {
		case <-ctx.Done():
			return
		case <-ticker.C:
		}
		data, err := readFile(path)
		if err != nil {
			if !readFailed {
				opts.report(ctx, path, err)
			}
			readFailed = true
			continue
		}
		readFailed = false
		if bytes.Equal(data, last) {
			continue
		}
		last = data
		snapshot, err := decodeTOML(data, opts)
		if err != nil {
			opts.report(ctx, path, fmt.Errorf("reload TOML config %q: %w", path, err))
			continue
		}
		if ctx.Err() == nil {
			c.current.Store(snapshot)
		}
	}
}
