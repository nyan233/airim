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

const metadataMagic = "AIRIMDQ2"

var checksumTable = crc32.MakeTable(crc32.Castagnoli)

type position struct {
	byte int64
	size uint32
}

type segment struct {
	first     uint64
	positions []position
}

// Queue retains NSQ's length-prefixed, segmented disk format and explicit
// write positions. Reads are non-destructive: Channel acknowledgement, rather
// than ReadChan delivery, controls progress. Sync publishes the durable tail.
// Buffered appends after that point are readable, but may be lost on restart.
type Queue struct {
	mu                  sync.RWMutex
	dir                 string
	maxBytesPerFile     int64
	maxMsgSize          uint32
	writeFileNum        int64
	writePos            int64
	writeFile           *os.File
	base, next, durable uint64
	firstFile           int64
	segments            []segment
	closed              bool
	failure             error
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
	legacy := len(meta) == 36 && string(meta[:8]) == "AIRIMDQ1"
	if (!legacy && (len(meta) != 52 || string(meta[:8]) != metadataMagic)) || crc32.Checksum(meta[:len(meta)-4], checksumTable) != binary.BigEndian.Uint32(meta[len(meta)-4:]) {
		return nil, errors.New("invalid diskqueue tail checkpoint")
	}
	d.writeFileNum = int64(binary.BigEndian.Uint64(meta[8:16]))
	d.writePos = int64(binary.BigEndian.Uint64(meta[16:24]))
	tail := binary.BigEndian.Uint64(meta[24:32])
	if !legacy {
		d.base = binary.BigEndian.Uint64(meta[32:40])
		d.firstFile = int64(binary.BigEndian.Uint64(meta[40:48]))
	}
	d.next = d.base
	d.durable = tail
	if d.firstFile < 0 || d.writeFileNum < d.firstFile || d.writePos < 0 || d.base > tail || (legacy && d.writePos == 0 && (tail != 0 || d.writeFileNum != 0)) {
		return nil, errors.New("invalid diskqueue tail position")
	}
	expected := d.firstFile
	for _, fileNum := range files {
		if fileNum < d.firstFile || fileNum > d.writeFileNum || (d.writePos == 0 && fileNum == d.writeFileNum) {
			// Interrupted unlink or uncommitted append outside the durable bounds.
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
	if d.writePos != 0 {
		expected--
	}
	if d.next != tail || expected != d.writeFileNum {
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
	if limit == 0 {
		return errors.New("HISTORY_LOST: empty diskqueue segment")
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
		p := position{byte: pos, size: size}
		if _, err = readOne(f, p); err != nil {
			return err
		}
		d.record(fileNum, p)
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

func (d *Queue) record(file int64, p position) {
	if file == d.firstFile+int64(len(d.segments)) {
		d.segments = append(d.segments, segment{first: d.next})
	}
	last := &d.segments[len(d.segments)-1]
	last.positions = append(last.positions, p)
	d.next++
}

func (d *Queue) BaseOffset() uint64 {
	d.mu.RLock()
	defer d.mu.RUnlock()
	return d.base
}

// SegmentEnds returns exclusive ends, including the current writer.
func (d *Queue) SegmentEnds() []uint64 {
	d.mu.RLock()
	defer d.mu.RUnlock()
	ends := make([]uint64, len(d.segments))
	for i, seg := range d.segments {
		ends[i] = seg.first + uint64(len(seg.positions))
	}
	return ends
}

// TrimBefore removes only whole segments. Persist the new lower bound before
// unlinking anything, so Open can finish an interrupted deletion.
func (d *Queue) TrimBefore(offset uint64) (err error) {
	d.mu.Lock()
	defer d.mu.Unlock()
	if d.closed {
		return errors.New("diskqueue closed")
	}
	if d.failure != nil {
		return d.failure
	}
	if offset > d.durable {
		return errors.New("trim exceeds durable tail")
	}
	n := sort.Search(len(d.segments), func(i int) bool {
		seg := &d.segments[i]
		return seg.first+uint64(len(seg.positions)) > offset
	})
	if n == 0 {
		return nil
	}
	defer func() {
		if err != nil {
			d.failure = err
		}
	}()
	// Trim writes both bounds, so the current tail must also be safe.
	if err = d.flush(); err != nil {
		return err
	}
	old := d.firstFile
	d.firstFile += int64(n)
	if d.firstFile > d.writeFileNum {
		if d.writeFile != nil {
			err = d.writeFile.Close()
			d.writeFile = nil
			if err != nil {
				return err
			}
		}
		d.writeFileNum = d.firstFile
		d.writePos = 0
	}
	last := d.segments[n-1]
	d.base = last.first + uint64(len(last.positions))
	clear(d.segments[:n])
	d.segments = d.segments[n:]
	if err = d.persistMetaData(); err != nil {
		return err
	}
	for file := old; file < d.firstFile; file++ {
		if err = os.Remove(d.fileName(file)); err != nil {
			return err
		}
	}
	return SyncDirectory(d.dir)
}

func (d *Queue) NextOffset() uint64 {
	d.mu.RLock()
	defer d.mu.RUnlock()
	return d.next
}

func (d *Queue) Append(data []byte) (uint64, error) {
	return d.AppendBatch([][]byte{data}, true)
}

func (d *Queue) DurableOffset() uint64 {
	d.mu.RLock()
	defer d.mu.RUnlock()
	return d.durable
}

func (d *Queue) Sync() error {
	d.mu.Lock()
	defer d.mu.Unlock()
	if d.closed {
		return errors.New("diskqueue closed")
	}
	return d.flush()
}

// Called with d.mu held. A failed sync has an uncertain outcome; stop appends
// until recovery reopens the last complete checkpoint.
func (d *Queue) flush() error {
	if d.failure != nil || d.durable == d.next {
		return d.failure
	}
	if d.failure = d.writeFile.Sync(); d.failure != nil {
		return d.failure
	}
	if d.failure = d.persistMetaData(); d.failure != nil {
		return d.failure
	}
	d.durable = d.next
	return nil
}

// AppendBatch packs adjacent frames into one write per segment. The returned
// first offset is meaningful only on success. Rotation seals the previous file.
func (d *Queue) AppendBatch(records [][]byte, syncNow bool) (uint64, error) {
	d.mu.Lock()
	defer d.mu.Unlock()
	if d.closed {
		return 0, errors.New("diskqueue closed")
	}
	if d.failure != nil {
		return 0, d.failure
	}
	for _, data := range records {
		if uint64(len(data)) > uint64(d.maxMsgSize) {
			return 0, errors.New("diskqueue message exceeds limit")
		}
	}
	first := d.next
	for len(records) > 0 {
		if d.writePos > 0 && d.writePos+int64(len(records[0])+8) > d.maxBytesPerFile {
			if err := d.flush(); err != nil {
				return 0, err
			}
			if d.writeFile != nil {
				d.failure = d.writeFile.Close()
				d.writeFile = nil
				if d.failure != nil {
					return 0, d.failure
				}
			}
			d.writeFileNum++
			d.writePos = 0
		}
		var size, n int
		for n < len(records) {
			next := size + 8 + len(records[n])
			if n > 0 && d.writePos+int64(next) > d.maxBytesPerFile {
				break
			}
			size = next
			n++
		}
		if d.failure = d.writeFrames(records[:n], size); d.failure != nil {
			return 0, d.failure
		}
		records = records[n:]
	}
	if syncNow || d.next-d.durable >= 1000 {
		if err := d.flush(); err != nil {
			return 0, err
		}
	}
	return first, nil
}

func (d *Queue) writeFrames(records [][]byte, size int) error {
	if d.writeFile == nil {
		var err error
		d.writeFile, err = os.OpenFile(d.fileName(d.writeFileNum), os.O_RDWR|os.O_CREATE, 0600)
		if err != nil {
			return err
		}
	}
	buf := make([]byte, 0, size)
	for _, data := range records {
		buf = binary.BigEndian.AppendUint32(buf, uint32(len(data)+4))
		buf = binary.BigEndian.AppendUint32(buf, crc32.Checksum(data, checksumTable))
		buf = append(buf, data...)
	}
	n, err := d.writeFile.WriteAt(buf, d.writePos)
	if err != nil {
		return err
	}
	if n != len(buf) {
		return io.ErrShortWrite
	}
	for _, data := range records {
		d.record(d.writeFileNum, position{byte: d.writePos, size: uint32(len(data) + 4)})
		d.writePos += int64(8 + len(data))
	}
	return nil
}

// ReadBatch reuses the file descriptor and coalesces contiguous selected
// offsets. A retry can leave holes, so never read the entire intervening span.
func (d *Queue) ReadBatch(offsets []uint64) (_ [][]byte, err error) {
	d.mu.RLock()
	defer d.mu.RUnlock()
	var f *os.File
	var current int64 = -1
	defer func() {
		if f != nil {
			err = errors.Join(err, f.Close())
		}
	}()
	out := make([][]byte, 0, len(offsets))
	for len(offsets) > 0 {
		off := offsets[0]
		if d.closed || off < d.base || off >= d.next {
			return nil, errors.New("diskqueue position unavailable")
		}
		i := sort.Search(len(d.segments), func(i int) bool { return d.segments[i].first > off }) - 1
		file := d.firstFile + int64(i)
		if current != file {
			if f != nil {
				if err = f.Close(); err != nil {
					return nil, err
				}
			}
			f, err = os.Open(d.fileName(file))
			if err != nil {
				return nil, err
			}
			current = file
		}
		seg := &d.segments[i]
		ps := seg.positions[off-seg.first:]
		n := 1
		for n < len(ps) && n < len(offsets) && offsets[n] == off+uint64(n) {
			n++
		}
		buf := make([]byte, ps[n-1].byte+int64(ps[n-1].size)+4-ps[0].byte)
		if _, err = f.ReadAt(buf, ps[0].byte); err != nil {
			return nil, err
		}
		for _, p := range ps[:n] {
			frame := buf[:int(p.size)+4]
			data, checkErr := checkFrame(frame, p)
			if checkErr != nil {
				return nil, checkErr
			}
			out = append(out, data)
			buf = buf[len(frame):]
		}
		offsets = offsets[n:]
	}
	return out, nil
}

func (d *Queue) ReadAt(offset uint64) ([]byte, error) {
	frames, err := d.ReadBatch([]uint64{offset})
	if err != nil {
		return nil, err
	}
	return frames[0], nil
}

func readOne(f *os.File, p position) ([]byte, error) {
	frame := make([]byte, int(p.size)+4)
	if _, err := f.ReadAt(frame, p.byte); err != nil {
		return nil, err
	}
	return checkFrame(frame, p)
}

func checkFrame(frame []byte, p position) ([]byte, error) {
	if binary.BigEndian.Uint32(frame[:4]) != p.size || crc32.Checksum(frame[8:], checksumTable) != binary.BigEndian.Uint32(frame[4:8]) {
		return nil, errors.New("HISTORY_LOST: diskqueue frame checksum mismatch")
	}
	return frame[8:], nil
}

func (d *Queue) persistMetaData() error {
	var meta [52]byte
	copy(meta[:8], metadataMagic)
	binary.BigEndian.PutUint64(meta[8:16], uint64(d.writeFileNum))
	binary.BigEndian.PutUint64(meta[16:24], uint64(d.writePos))
	binary.BigEndian.PutUint64(meta[24:32], d.next)
	binary.BigEndian.PutUint64(meta[32:40], d.base)
	binary.BigEndian.PutUint64(meta[40:48], uint64(d.firstFile))
	binary.BigEndian.PutUint32(meta[48:], crc32.Checksum(meta[:48], checksumTable))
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
	err := d.flush()
	if d.writeFile != nil {
		err = errors.Join(err, d.writeFile.Close())
	}
	return err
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
