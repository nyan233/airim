package media

import (
	"encoding/binary"
	"testing"
)

func TestMovieDurationAfterMediaFrames(t *testing.T) {
	box := func(kind string, payload []byte) []byte {
		b := binary.BigEndian.AppendUint32(nil, uint32(len(payload)+8))
		return append(append(b, kind...), payload...)
	}
	for _, version := range []byte{0, 1} {
		header := make([]byte, 40)
		header[0] = version
		if version == 0 {
			binary.BigEndian.PutUint32(header[12:], 3000)
			binary.BigEndian.PutUint32(header[16:], 55020)
		} else {
			binary.BigEndian.PutUint32(header[20:], 3000)
			binary.BigEndian.PutUint64(header[24:], 55020)
		}
		b := box("ftyp", []byte("mp42"))
		b = append(b, box("mdat", make([]byte, (2<<20)+5))...)
		moov := append(box("free", nil), box("mvhd", header)...)
		b = binary.BigEndian.AppendUint32(b, 1)
		b = append(b, "moov"...)
		b = binary.BigEndian.AppendUint64(b, uint64(len(moov)+16))
		b = append(b, moov...)
		for _, step := range []int{1, 7, chunkSize, len(b)} {
			m := movieHeader{end: int64(len(b))}
			for i := 0; i < len(b); i += step {
				m.feed(b[i:min(len(b), i+step)])
			}
			if m.duration != 18340 {
				t.Fatalf("v%d step %d: got %d ms", version, step, m.duration)
			}
		}
	}
}

func TestMalformedMovieDoesNotSupplyDuration(t *testing.T) {
	for _, b := range [][]byte{[]byte("not a movie"), {0, 0, 0, 7, 'm', 'o', 'o', 'v'}, {0, 0, 0, 1, 'm', 'o', 'o', 'v', 255, 255, 255, 255, 255, 255, 255, 255}} {
		m := movieHeader{end: int64(len(b))}
		m.feed(b)
		if m.duration != 0 {
			t.Fatal("malformed header")
		}
	}
}
