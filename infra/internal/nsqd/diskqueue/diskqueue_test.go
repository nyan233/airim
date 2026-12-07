package diskqueue

import (
	"bytes"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func openTestQueue(t *testing.T, dir string) *Queue {
	t.Helper()
	q, err := Open(dir, 40, 128)
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = q.Close() })
	return q
}

func TestRetainedReadsAndRotatedSegmentsSurviveRestart(t *testing.T) {
	dir := t.TempDir()
	q := openTestQueue(t, dir)
	for i := byte(0); i < 12; i++ {
		offset, err := q.Append(bytes.Repeat([]byte{i}, 13))
		if err != nil || offset != uint64(i) {
			t.Fatalf("append %d: offset=%d, %v", i, offset, err)
		}
	}
	if err := q.Close(); err != nil {
		t.Fatal(err)
	}
	q = openTestQueue(t, dir)
	for range 2 {
		for i := byte(0); i < 12; i++ {
			data, err := q.ReadAt(uint64(i))
			if err != nil || !bytes.Equal(data, bytes.Repeat([]byte{i}, 13)) {
				t.Fatalf("retained offset %d: %v", i, err)
			}
		}
	}
	if q.NextOffset() != 12 {
		t.Fatal("reading advanced the durable write position")
	}
	files, _ := q.files()
	if len(files) < 2 {
		t.Fatal("test did not rotate segments")
	}
}

func TestRecoveryDiscardsOnlyUnacknowledgedTail(t *testing.T) {
	for _, rotate := range []bool{false, true} {
		name := "same-segment"
		if rotate {
			name = "new-segment"
		}
		t.Run(name, func(t *testing.T) {
			dir := t.TempDir()
			q := openTestQueue(t, dir)
			if _, err := q.Append([]byte("accepted")); err != nil {
				t.Fatal(err)
			}
			if rotate {
				q.maxBytesPerFile = 1
			}
			// The data write is synced, but the acceptance checkpoint is not.
			if err := q.writeOne([]byte("not-acknowledged")); err != nil {
				t.Fatal(err)
			}
			_ = q.Close()
			q = openTestQueue(t, dir)
			if q.NextOffset() != 1 {
				t.Fatal("unacknowledged record became accepted history")
			}
			data, err := q.ReadAt(0)
			if err != nil || string(data) != "accepted" {
				t.Fatal("accepted record lost", err)
			}
			offset, err := q.Append([]byte("after-restart"))
			if err != nil || offset != 1 {
				t.Fatal("offset continuity lost", err)
			}
		})
	}
}

func TestCorruptOrMissingAcceptedHistoryFailsWithoutSkipping(t *testing.T) {
	for _, fault := range []string{"checksum", "truncated", "missing", "missing-metadata"} {
		t.Run(fault, func(t *testing.T) {
			dir := t.TempDir()
			q := openTestQueue(t, dir)
			if _, err := q.Append([]byte("must-not-disappear")); err != nil {
				t.Fatal(err)
			}
			_ = q.Close()
			path := q.fileName(0)
			switch fault {
			case "checksum":
				data, _ := os.ReadFile(path)
				data[len(data)-1] ^= 1
				if err := os.WriteFile(path, data, 0600); err != nil {
					t.Fatal(err)
				}
			case "truncated":
				if err := os.Truncate(path, 9); err != nil {
					t.Fatal(err)
				}
			case "missing":
				if err := os.Remove(path); err != nil {
					t.Fatal(err)
				}
			case "missing-metadata":
				if err := os.Remove(filepath.Join(dir, "queue.diskqueue.meta.dat")); err != nil {
					t.Fatal(err)
				}
			}
			opened, err := Open(dir, 40, 128)
			if err == nil {
				_ = opened.Close()
				t.Fatal("accepted history was silently skipped")
			}
			if !strings.Contains(err.Error(), "HISTORY_LOST") {
				t.Fatal(err)
			}
		})
	}
}
