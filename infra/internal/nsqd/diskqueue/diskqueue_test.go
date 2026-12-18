package diskqueue

import (
	"bytes"
	"encoding/binary"
	"hash/crc32"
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
			if _, err := q.AppendBatch([][]byte{[]byte("not-acknowledged")}, false); err != nil {
				t.Fatal(err)
			}
			if err := q.writeFile.Sync(); err != nil {
				t.Fatal(err)
			}
			// Simulate abrupt exit, bypass the graceful Close barrier.
			if err := q.writeFile.Close(); err != nil {
				t.Fatal(err)
			}
			q.closed = true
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

func TestTrimAndResumeAbsoluteOffsets(t *testing.T) {
	dir := t.TempDir()
	q := openTestQueue(t, dir)
	for i := range 5 {
		if off, err := q.Append(bytes.Repeat([]byte{byte(i)}, 11)); err != nil || off != uint64(i) {
			t.Fatal(off, err)
		}
	}
	first := q.fileName(0)
	stale, err := os.ReadFile(first)
	if err != nil {
		t.Fatal(err)
	}
	if err = q.TrimBefore(3); err != nil || q.BaseOffset() != 2 || q.NextOffset() != 5 {
		t.Fatal(q.BaseOffset(), err)
	}
	if _, err = os.Stat(first); !os.IsNotExist(err) {
		t.Fatal("first segment still present", err)
	}
	if _, err = q.ReadAt(1); err == nil {
		t.Fatal("expired offset readable")
	}
	if err = q.Close(); err != nil {
		t.Fatal(err)
	}
	// Simulate a crash after metadata fsync but before unlink.
	if err = os.WriteFile(first, stale, 0600); err != nil {
		t.Fatal(err)
	}
	q = openTestQueue(t, dir)
	if _, err = os.Stat(first); !os.IsNotExist(err) {
		t.Fatal("stale segment not removed", err)
	}
	b, err := q.ReadAt(2)
	if err != nil || b[0] != 2 {
		t.Fatal(err, b)
	}
	if err = q.TrimBefore(5); err != nil {
		t.Fatal(err)
	}
	if err = q.Close(); err != nil {
		t.Fatal(err)
	}
	q = openTestQueue(t, dir)
	if q.BaseOffset() != 5 || q.NextOffset() != 5 {
		t.Fatal("empty tail lost")
	}
	if off, err := q.Append([]byte("new")); err != nil || off != 5 {
		t.Fatal(off, err)
	}
	if err = q.Close(); err != nil {
		t.Fatal(err)
	}
	q = openTestQueue(t, dir)
	if b, err = q.ReadAt(5); err != nil || string(b) != "new" {
		t.Fatal(err, b)
	}
}

func TestV1QueueUpgrade(t *testing.T) {
	dir := t.TempDir()
	q := openTestQueue(t, dir)
	if _, err := q.Append([]byte("existing")); err != nil {
		t.Fatal(err)
	}
	if err := q.Close(); err != nil {
		t.Fatal(err)
	}
	path := filepath.Join(dir, "queue.diskqueue.meta.dat")
	meta, err := os.ReadFile(path)
	if err != nil {
		t.Fatal(err)
	}
	copy(meta, "AIRIMDQ1")
	binary.BigEndian.PutUint32(meta[32:], crc32.Checksum(meta[:32], checksumTable))
	if err = os.WriteFile(path, meta[:36], 0600); err != nil {
		t.Fatal(err)
	}
	q = openTestQueue(t, dir)
	if b, e := q.ReadAt(0); e != nil || string(b) != "existing" {
		t.Fatal(e, b)
	}
	if err = q.TrimBefore(1); err != nil {
		t.Fatal(err)
	}
	if err = q.Close(); err != nil {
		t.Fatal(err)
	}
	if q = openTestQueue(t, dir); q.BaseOffset() != 1 {
		t.Fatal("lost tail after upgrade")
	}
}

func TestBatchRotationAndNonContiguousRead(t *testing.T) {
	dir := t.TempDir()
	q := openTestQueue(t, dir)
	rows := [][]byte{[]byte("a"), []byte("b"), []byte("c"), []byte("d"), []byte("e"), []byte("f")}
	if first, err := q.AppendBatch(rows, false); err != nil || first != 0 {
		t.Fatal(first, err)
	}
	if q.DurableOffset() != 4 || q.NextOffset() != 6 {
		t.Fatal("rotation must seal only the previous segment")
	}
	if err := q.TrimBefore(6); err == nil {
		t.Fatal("trim crossed unflushed messages")
	}
	check := func(q *Queue) {
		t.Helper()
		offsets := []uint64{2, 3, 4, 5, 0, 2}
		out, err := q.ReadBatch(offsets)
		if err != nil || len(out) != len(offsets) {
			t.Fatal(out, err)
		}
		for i, off := range offsets {
			if !bytes.Equal(out[i], rows[off]) {
				t.Fatalf("offset %d: %q", off, out[i])
			}
		}
	}
	check(q)
	if err := q.Close(); err != nil {
		t.Fatal(err)
	}
	q = openTestQueue(t, dir)
	check(q)
	if q.DurableOffset() != 6 {
		t.Fatal("graceful shutdown did not sync tail")
	}
	if _, err := q.AppendBatch([][]byte{{1}, make([]byte, 129)}, true); err == nil || q.NextOffset() != 6 {
		t.Fatal("invalid batch appended partially")
	}
}

func TestBufferedSyncThreshold(t *testing.T) {
	q, err := Open(t.TempDir(), 1<<20, 128)
	if err != nil {
		t.Fatal(err)
	}
	defer q.Close()
	if _, err = q.AppendBatch(make([][]byte, 999), false); err != nil || q.DurableOffset() != 0 {
		t.Fatal("premature sync", err)
	}
	if _, err = q.AppendBatch([][]byte{{1}}, false); err != nil || q.DurableOffset() != 1000 {
		t.Fatal("no sync at threshold", err)
	}
	if _, err = q.AppendBatch([][]byte{{2}, {3}}, true); err != nil || q.DurableOffset() != 1002 {
		t.Fatal("strict batch did not sync", err)
	}
}

// Each iteration represents 256 events. Include the final durability barrier
// so even the buffered case finishes with all events recoverable.
func BenchmarkAppend256Events(b *testing.B) {
	const count = 256
	rows := make([][]byte, count)
	for i := range rows {
		rows[i] = bytes.Repeat([]byte{byte(i)}, 256)
	}
	for _, tc := range []struct {
		name    string
		width   int
		syncNow bool
	}{
		{"single-sync", 1, true},
		{"group-sync", count, true},
		{"group-buffered", count, false},
	} {
		b.Run(tc.name, func(b *testing.B) {
			q, err := Open(b.TempDir(), 16<<20, 1024)
			if err != nil {
				b.Fatal(err)
			}
			defer q.Close()
			b.SetBytes(count * 256)
			b.ResetTimer()
			for i := 0; i < b.N; i++ {
				for start := 0; start < count; start += tc.width {
					if _, err = q.AppendBatch(rows[start:start+tc.width], tc.syncNow); err != nil {
						b.Fatal(err)
					}
				}
			}
			if err = q.Sync(); err != nil {
				b.Fatal(err)
			}
			b.StopTimer()
			if q.DurableOffset() != uint64(b.N)*count {
				b.Fatal("durable tail mismatch")
			}
			b.ReportMetric(float64(b.Elapsed().Nanoseconds())/float64(b.N*count), "ns/event")
		})
	}
}
