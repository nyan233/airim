package statefile

import (
	"os"
	"path/filepath"
	"runtime"
	"testing"

	"github.com/nyan233/airim/client/core"
)

func TestTUIStateOnlyUsesRequestedFile(t *testing.T) {
	gateway, err := core.NewGateway("https://example.invalid")
	if err != nil {
		t.Fatal(err)
	}
	dir := t.TempDir()
	path := filepath.Join(dir, "device.pb")
	var id string
	for range 2 {
		opts, err := Open(path)
		if err != nil {
			t.Fatal(err)
		}
		r, err := core.NewRuntime(gateway, opts)
		if err != nil {
			t.Fatal(err)
		}
		actual := r.Snapshot().DeviceInstanceId
		if actual == "" || id != "" && actual != id {
			t.Fatal("device not restored")
		}
		id = actual
		if err := r.Close(); err != nil {
			t.Fatal(err)
		}
	}
	entries, err := os.ReadDir(dir)
	if err != nil || len(entries) != 1 || entries[0].Name() != "device.pb" {
		t.Fatalf("unexpected files: %v, %v", entries, err)
	}
	if info, err := os.Stat(path); err != nil || runtime.GOOS != "windows" && info.Mode().Perm()&0077 != 0 {
		t.Fatalf("private state expected: %v", err)
	}
}
