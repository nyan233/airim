// Derived from github.com/nsqio/go-diskqueue v1.1.0 (MIT).
// Copyright (c) 2017 NSQ Authors. See LICENSE and ../UPSTREAM.md.
package diskqueue

import (
	"encoding/binary"
	"errors"
	"fmt"
	"hash/crc32"
	"io"
	"os"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
	"sync"
)

const metadataMagic = "AIRIMDQ1"

var checksumTable = crc32.MakeTable(crc32.Castagnoli)

type position struct {
	file, byte int64
	size       uint32
}

// Queue retains NSQ's length-prefixed, segmented disk format and explicit
// write positions. Reads are non-destructive: Channel acknowledgement, rather
// than ReadChan delivery, controls progress. Each acknowledged append persists
// the data and an atomic tail checkpoint. No background network or timer runs.
type Queue struct {
	mu              sync.RWMutex
	dir             string
	maxBytesPerFile int64
	maxMsgSize      uint32
	writeFileNum    int64
	writePos        int64
	writeFile       *os.File
	positions       []position
	closed          bool
	failure         error
}

func Open(dir string, segmentBytes int64, maxMessageBytes uint32) (_ *Queue, err error) {
	if segmentBytes <= 0 || maxMessageBytes == 0 || maxMessageBytes > 8<<20 {
		return nil, errors.New("invalid diskqueue limits")
	}
	if err = os.MkdirAll(dir, 0700); err != nil {
		return nil, err
	}
	d := &Queue{dir: dir, maxBytesPerFile: segmentBytes, maxMsgSize: maxMessageBytes}
	meta, err := os.ReadFile(filepath.Join(dir, "queue.diskqueue.meta.dat"))
	files, listErr := d.files()
	if listErr != nil {
		return nil, listErr
	}
	if errors.Is(err, os.ErrNotExist) {
		if len(files) != 0 {
			return nil, errors.New("HISTORY_LOST: diskqueue data has no tail checkpoint")
		}
		if err = d.persistMetaData(); err != nil {
			return nil, err
		}
		return d, nil
	}
	if err != nil {
		return nil, err
	}
	if len(meta) != 36 || string(meta[:8]) != metadataMagic || crc32.Checksum(meta[:32], checksumTable) != binary.BigEndian.Uint32(meta[32:]) {
		return nil, errors.New("invalid diskqueue tail checkpoint")
	}
	d.writeFileNum = int64(binary.BigEndian.Uint64(meta[8:16]))
	d.writePos = int64(binary.BigEndian.Uint64(meta[16:24]))
	depth := binary.BigEndian.Uint64(meta[24:32])
	if d.writeFileNum < 0 || d.writePos < 0 || (d.writePos == 0 && (d.writeFileNum != 0 || depth != 0)) {
		return nil, errors.New("invalid diskqueue tail position")
	}
	var expected int64
	for _, fileNum := range files {
		if fileNum > d.writeFileNum || (d.writePos == 0 && depth == 0) {
			// The atomic checkpoint is the acceptance boundary. Files after it
			// contain only writes that were never acknowledged.
			if err = os.Remove(d.fileName(fileNum)); err != nil {
				return nil, err
			}
			continue
		}
		if fileNum != expected {
			return nil, errors.New("HISTORY_LOST: missing diskqueue segment")
		}
		expected++
		if err = d.recoverFile(fileNum); err != nil {
			return nil, err
		}
	}
	if uint64(len(d.positions)) != depth || (depth > 0 && expected != d.writeFileNum+1) {
		return nil, errors.New("HISTORY_LOST: diskqueue checkpoint exceeds retained history")
	}
	if err = SyncDirectory(dir); err != nil {
		return nil, err
	}
	return d, nil
}

func (d *Queue) files() ([]int64, error) {
	entries, err := os.ReadDir(d.dir)
	if err != nil {
		return nil, err
	}
	var files []int64
	for _, entry := range entries {
		name := entry.Name()
		if !strings.HasPrefix(name, "queue.diskqueue.") || !strings.HasSuffix(name, ".dat") || name == "queue.diskqueue.meta.dat" {
			continue
		}
		id, err := strconv.ParseInt(strings.TrimSuffix(strings.TrimPrefix(name, "queue.diskqueue."), ".dat"), 10, 64)
		if err != nil || id < 0 || filepath.Base(d.fileName(id)) != name || entry.IsDir() {
			return nil, errors.New("invalid diskqueue segment name")
		}
		files = append(files, id)
	}
	sort.Slice(files, func(i, j int) bool { return files[i] < files[j] })
	return files, nil
}

func (d *Queue) recoverFile(fileNum int64) (err error) {
	f, err := os.OpenFile(d.fileName(fileNum), os.O_RDWR, 0600)
	if err != nil {
		return err
	}
	defer func() { err = errors.Join(err, f.Close()) }()
	info, err := f.Stat()
	if err != nil {
		return err
	}
	limit := info.Size()
	if fileNum == d.writeFileNum {
		limit = d.writePos
		if info.Size() < limit {
			return errors.New("HISTORY_LOST: diskqueue segment is shorter than committed tail")
		}
	}
	for pos := int64(0); pos < limit; {
		var header [4]byte
		if _, err = f.ReadAt(header[:], pos); err != nil {
			return fmt.Errorf("HISTORY_LOST: diskqueue frame header: %w", err)
		}
		size := binary.BigEndian.Uint32(header[:])
		if size < 4 || size-4 > d.maxMsgSize || pos+4+int64(size) > limit {
			return errors.New("HISTORY_LOST: invalid committed diskqueue frame length")
		}
		p := position{file: fileNum, byte: pos, size: size}
		if _, err = readOne(f, p); err != nil {
			return err
		}
		d.positions = append(d.positions, p)
		pos += 4 + int64(size)
	}
	if info.Size() > limit {
		if err = f.Truncate(limit); err != nil {
			return err
		}
		return f.Sync()
	}
	return nil
}

func (d *Queue) NextOffset() uint64 {
	d.mu.RLock()
	defer d.mu.RUnlock()
	return uint64(len(d.positions))
}

func (d *Queue) Append(data []byte) (uint64, error) {
	d.mu.Lock()
	defer d.mu.Unlock()
	if d.closed {
		return 0, errors.New("diskqueue closed")
	}
	if d.failure != nil {
		return 0, d.failure
	}
	if uint64(len(data)) > uint64(d.maxMsgSize) {
		return 0, errors.New("diskqueue message exceeds limit")
	}
	offset := uint64(len(d.positions))
	if err := d.writeOne(data); err != nil {
		d.failure = err
		return 0, err
	}
	if err := d.persistMetaData(); err != nil {
		d.failure = err
		return 0, err
	}
	return offset, nil
}

// writeOne is adapted from NSQ's writeOne: rotate before an oversized frame,
// encode the big-endian length and make a single write. A CRC protects each
// payload, and fsync completes before the checkpoint can accept this frame.
func (d *Queue) writeOne(data []byte) error {
	totalBytes := int64(8 + len(data))
	if d.writePos > 0 && d.writePos+totalBytes > d.maxBytesPerFile {
		if d.writeFile != nil {
			if err := d.writeFile.Close(); err != nil {
				return err
			}
			d.writeFile = nil
		}
		d.writeFileNum++
		d.writePos = 0
	}
	if d.writeFile == nil {
		var err error
		d.writeFile, err = os.OpenFile(d.fileName(d.writeFileNum), os.O_RDWR|os.O_CREATE, 0600)
		if err != nil {
			return err
		}
	}
	frame := make([]byte, totalBytes)
	binary.BigEndian.PutUint32(frame[:4], uint32(len(data)+4))
	binary.BigEndian.PutUint32(frame[4:8], crc32.Checksum(data, checksumTable))
	copy(frame[8:], data)
	n, err := d.writeFile.WriteAt(frame, d.writePos)
	if err == nil && n != len(frame) {
		err = io.ErrShortWrite
	}
	if err != nil {
		return err
	}
	if err = d.writeFile.Sync(); err != nil {
		return err
	}
	d.positions = append(d.positions, position{file: d.writeFileNum, byte: d.writePos, size: uint32(len(data) + 4)})
	d.writePos += totalBytes
	return nil
}

func (d *Queue) ReadAt(offset uint64) (_ []byte, err error) {
	d.mu.RLock()
	defer d.mu.RUnlock()
	if d.closed || offset >= uint64(len(d.positions)) {
		return nil, errors.New("diskqueue position unavailable")
	}
	p := d.positions[offset]
	f, err := os.Open(d.fileName(p.file))
	if err != nil {
		return nil, err
	}
	defer func() { err = errors.Join(err, f.Close()) }()
	return readOne(f, p)
}

func readOne(f *os.File, p position) ([]byte, error) {
	frame := make([]byte, int(p.size)+4)
	if _, err := f.ReadAt(frame, p.byte); err != nil {
		return nil, err
	}
	if binary.BigEndian.Uint32(frame[:4]) != p.size || crc32.Checksum(frame[8:], checksumTable) != binary.BigEndian.Uint32(frame[4:8]) {
		return nil, errors.New("HISTORY_LOST: diskqueue frame checksum mismatch")
	}
	return frame[8:], nil
}

func (d *Queue) persistMetaData() error {
	var meta [36]byte
	copy(meta[:8], metadataMagic)
	binary.BigEndian.PutUint64(meta[8:16], uint64(d.writeFileNum))
	binary.BigEndian.PutUint64(meta[16:24], uint64(d.writePos))
	binary.BigEndian.PutUint64(meta[24:32], uint64(len(d.positions)))
	binary.BigEndian.PutUint32(meta[32:], crc32.Checksum(meta[:32], checksumTable))
	return WriteFile(filepath.Join(d.dir, "queue.diskqueue.meta.dat"), meta[:])
}

func (d *Queue) fileName(fileNum int64) string {
	return filepath.Join(d.dir, fmt.Sprintf("queue.diskqueue.%06d.dat", fileNum))
}

func (d *Queue) Close() error {
	d.mu.Lock()
	defer d.mu.Unlock()
	if d.closed {
		return nil
	}
	d.closed = true
	if d.writeFile != nil {
		return d.writeFile.Close()
	}
	return nil
}

// WriteFile follows NSQ's temp-file + fsync + rename metadata protocol, with
// error checking and directory synchronization for Linux crash durability.
func WriteFile(path string, data []byte) (err error) {
	f, err := os.CreateTemp(filepath.Dir(path), filepath.Base(path)+".*.tmp")
	if err != nil {
		return err
	}
	defer os.Remove(f.Name())
	n, err := f.Write(data)
	if err == nil && n != len(data) {
		err = io.ErrShortWrite
	}
	if err == nil {
		err = f.Sync()
	}
	err = errors.Join(err, f.Close())
	if err != nil {
		return err
	}
	if err = os.Rename(f.Name(), path); err != nil {
		return err
	}
	return SyncDirectory(filepath.Dir(path))
}
