package media

import "encoding/binary"

// Only the ISO BMFF box headers and the start of moov/mvhd are needed.
// Skip mdat by its declared size, even when it spans many encrypted frames.
type movieHeader struct {
	end, skip    int64
	header       [48]byte
	n            int
	inside, done bool
	duration     int64
}

func (m *movieHeader) feed(data []byte) {
	for len(data) > 0 && !m.done {
		if m.skip > 0 {
			n := min(m.skip, int64(len(data)))
			m.skip -= n
			data = data[n:]
			continue
		}
		// Read just enough bytes for the next decision. A box may be only
		// eight bytes long and a split header may straddle two frames.
		need := 8
		b := m.header[:]
		if m.n >= 8 && binary.BigEndian.Uint32(b) == 1 {
			need = 16
		}
		if m.n < need {
			n := copy(b[m.n:need], data)
			m.n += n
			data = data[n:]
			if m.n < need || need == 8 && binary.BigEndian.Uint32(b) == 1 {
				continue
			}
		}
		size := int64(binary.BigEndian.Uint32(b))
		switch size {
		case 0:
			size = m.end
		case 1:
			size = int64(binary.BigEndian.Uint64(b[8:]))
		}
		if size < int64(need) || size > m.end {
			m.done = true
			return
		}
		body := size - int64(need)
		kind := string(b[4:8])
		switch {
		case !m.inside && kind == "moov":
			m.inside = true
			m.end = body
		case m.inside && kind == "mvhd":
			want := need + int(min(32, body))
			n := copy(b[m.n:want], data)
			m.n += n
			data = data[n:]
			if m.n < want {
				return
			}
			m.duration = movieDuration(b[need:want])
			m.done = true
		default:
			m.skip = body
			m.end -= size
		}
		m.n = 0
	}
}

func movieDuration(b []byte) int64 {
	if len(b) < 20 {
		return 0
	}
	var scale uint32
	var duration uint64
	switch {
	case b[0] == 0:
		scale = binary.BigEndian.Uint32(b[12:])
		duration = uint64(binary.BigEndian.Uint32(b[16:]))
		if duration == 1<<32-1 {
			return 0
		}
	case b[0] == 1 && len(b) >= 32:
		scale = binary.BigEndian.Uint32(b[20:])
		duration = binary.BigEndian.Uint64(b[24:])
	}
	if scale == 0 || duration >= 1<<52 {
		return 0
	}
	return int64(duration * 1000 / uint64(scale))
}
