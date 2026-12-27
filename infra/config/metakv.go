package config

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"regexp"
	"time"

	metakv "github.com/nyan233/airim/infra/service/metakv/client"
	"github.com/nyan233/airim/infra/service/metakv/client/pb"
	jjs "github.com/nyan233/jjs-go"
)

var keySegment = regexp.MustCompile(`^[A-Za-z0-9_][A-Za-z0-9_.-]{0,127}$`)

// JSONConfigPath maps a service name and config name to the metakv config bucket.
func JSONConfigPath(serviceName, name string) (string, error) {
	if !keySegment.MatchString(serviceName) || !keySegment.MatchString(name) {
		return "", errors.New("service name and config name must each be a valid key segment")
	}
	return "config/" + serviceName + "/" + name, nil
}

// NewJsonConfig loads a named service configuration from the config bucket using the
// configured metakv service and watches subsequent versions.
// A missing key is represented by Present=false so it can be created later.
func NewJsonConfig[T any](ctx context.Context, serviceName, name string, options ...Options[T]) (*Config[T], error) {
	path, err := JSONConfigPath(serviceName, name)
	if err != nil {
		return nil, err
	}
	opts, err := resolveOptions(options)
	if err != nil {
		return nil, err
	}
	client := metakv.NewClient("")
	initial, err := client.Get(ctx, &pb.GetRequest{Key: path})
	if err != nil {
		return nil, fmt.Errorf("read metakv config %q: %w", path, err)
	}
	c := new(Config[T])
	if err = c.applyMetaKV(ctx, initial.Exists, initial.Version, initial.Value, opts); err != nil {
		return nil, fmt.Errorf("load metakv config %q: %w", path, err)
	}
	go c.watchMetaKV(ctx, client, path, initial.Version, opts)
	return c, nil
}

// ValidateJSON checks the remote document format before an operator writes it.
func ValidateJSON(data []byte) error {
	if len(data) > MaxDocumentBytes {
		return fmt.Errorf("JSON config exceeds %d bytes", MaxDocumentBytes)
	}
	data = bytes.TrimSpace(data)
	if len(data) == 0 || data[0] != '{' || !json.Valid(data) {
		return errors.New("config must be a valid JSON object")
	}
	return nil
}

func (c *Config[T]) applyMetaKV(ctx context.Context, present bool, version uint64, data []byte, opts Options[T]) error {
	snapshot := Snapshot[T]{Present: present, Version: version}
	if present {
		if err := ValidateJSON(data); err != nil {
			return err
		}
		if err := jjs.Unmarshal(data, &snapshot.Value); err != nil {
			return err
		}
		if opts.Validate != nil {
			if err := opts.Validate(snapshot.Value); err != nil {
				return err
			}
		}
	}
	if err := ctx.Err(); err != nil {
		return err
	}
	c.current.Store(snapshot)
	return nil
}

func (c *Config[T]) watchMetaKV(ctx context.Context, client *metakv.Client, path string, version uint64, opts Options[T]) {
	apply := func(present bool, version uint64, data []byte) {
		if err := c.applyMetaKV(ctx, present, version, data, opts); err != nil {
			opts.report(ctx, path, fmt.Errorf("reload metakv config %q at version %d: %w", path, version, err))
		}
	}
	for ctx.Err() == nil {
		err := client.Subscribe(ctx, path, version, func(event *pb.Event) error {
			apply(!event.Deleted, event.Version, event.Value)
			return nil // Reject this document, but continue watching later versions.
		})
		if ctx.Err() != nil {
			return
		}
		opts.report(ctx, path, fmt.Errorf("watch metakv config %q: %w", path, err))
		compacted := errors.Is(err, metakv.ErrCompacted)
		// Following compaction or a broken subscription, re-read the key before
		// subscribing again so the cursor never skips a new write.
		for ctx.Err() == nil {
			current, err := client.Get(ctx, &pb.GetRequest{Key: path})
			if err == nil {
				version = current.Version
				apply(current.Exists, version, current.Value)
				break
			}
			opts.report(ctx, path, fmt.Errorf("resync metakv config %q: %w", path, err))
			if !pause(ctx) {
				return
			}
		}
		// A compacted stream has a fresh resume point. Reopen it immediately
		// so a busy key does not lose another history window while sleeping.
		if !compacted && !pause(ctx) {
			return
		}
	}
}

func pause(ctx context.Context) bool {
	timer := time.NewTimer(time.Second)
	defer timer.Stop()
	select {
	case <-ctx.Done():
		return false
	case <-timer.C:
		return true
	}
}
