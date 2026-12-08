package config_test

import (
	"context"
	"errors"
	"os"
	"path/filepath"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/config"
)

func TestFileReloadKeepsLastValidSnapshot(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	dir := t.TempDir()
	path := filepath.Join(dir, "config.toml")
	replace := func(data string) {
		t.Helper()
		tmp := filepath.Join(dir, "replacement.toml")
		if err := os.WriteFile(tmp, []byte(data), 0600); err != nil {
			t.Fatal(err)
		}
		if err := os.Rename(tmp, path); err != nil {
			t.Fatal(err)
		}
	}
	type settings struct {
		Limit int      `toml:"limit"`
		Hosts []string `toml:"hosts"`
	}
	replace("limit = 10\nhosts = ['initial']\n")
	errs := make(chan error, 1)
	cfg, err := config.NewTomlConfig(ctx, path, config.Options[settings]{
		Validate: func(s settings) error {
			if s.Limit <= 0 {
				return errors.New("limit must be positive")
			}
			return nil
		},
		OnError: func(err error) { errs <- err },
	})
	if err != nil {
		t.Fatal(err)
	}
	initial := cfg.Load()
	if !initial.Present || initial.Value.Limit != 10 {
		t.Fatalf("initial configuration = %+v", initial)
	}
	replace("limit = -1\n")
	select {
	case <-errs:
	case <-ctx.Done():
		t.Fatal("invalid configuration was not reported")
	}
	if got := cfg.Load(); got.Value.Limit != 10 {
		t.Fatalf("invalid configuration replaced active value: %+v", got)
	}
	replace("limit = 20\n")
	for cfg.Load().Value.Limit != 20 && ctx.Err() == nil {
		time.Sleep(10 * time.Millisecond)
	}
	if got := cfg.Load(); got.Value.Limit != 20 || len(got.Value.Hosts) != 0 ||
		len(initial.Value.Hosts) != 1 || initial.Value.Hosts[0] != "initial" {
		t.Fatalf("replacement was not a fresh snapshot: old=%+v new=%+v", initial, got)
	}
}
