package main

import (
	"encoding/binary"
	"errors"
	"hash/crc32"
	"os"
	"path/filepath"
	"time"

	"github.com/nyan233/airim/infra/internal/nsqd/diskqueue"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
	"google.golang.org/protobuf/proto"
)

const snapshotMagic = "AIRIMCP1"

// The snapshot is a complete projection up to an exclusive journal offset.
// A crash between rename and TrimBefore leaves overlapping, harmless records.
func (e *diskEngine) checkpoint(now time.Time) error {
	e.wal.Lock()
	defer e.wal.Unlock()
	if e.journalBytes == 0 {
		return nil
	}
	end := e.runtime.NextOffset()
	data := binary.BigEndian.AppendUint64([]byte(snapshotMagic), end)
	data, err := proto.MarshalOptions{}.MarshalAppend(data, &pb.StateBatch{Updates: e.entriesLocked("")})
	if err != nil {
		return err
	}
	data = binary.BigEndian.AppendUint32(data, crc32.ChecksumIEEE(data))
	if err = diskqueue.WriteFile(filepath.Join(e.dir, "runtime.snapshot"), data); err != nil {
		return err
	}
	if err = e.runtime.TrimBefore(end); err != nil {
		return err
	}
	e.journalBytes = 0
	e.lastSnapshot = now
	return nil
}

func (e *diskEngine) loadSnapshot() (uint64, error) {
	data, err := os.ReadFile(filepath.Join(e.dir, "runtime.snapshot"))
	base := e.runtime.BaseOffset()
	if errors.Is(err, os.ErrNotExist) {
		if base != 0 {
			return 0, errors.New("HISTORY_LOST: missing runtime snapshot")
		}
		return 0, nil
	}
	if err != nil {
		return 0, err
	}
	if len(data) < 20 || string(data[:8]) != snapshotMagic || crc32.ChecksumIEEE(data[:len(data)-4]) != binary.BigEndian.Uint32(data[len(data)-4:]) {
		return 0, errors.New("HISTORY_LOST: corrupt runtime snapshot")
	}
	end := binary.BigEndian.Uint64(data[8:16])
	if end < base || end > e.runtime.NextOffset() {
		return 0, errors.New("HISTORY_LOST: runtime snapshot outside journal")
	}
	batch := new(pb.StateBatch)
	if err = proto.Unmarshal(data[16:len(data)-4], batch); err != nil {
		return 0, err
	}
	if err = e.validate(batch); err != nil {
		return 0, err
	}
	for _, row := range batch.Updates {
		e.values[row.Key] = row.Value
	}
	return end, e.runtime.TrimBefore(end)
}
