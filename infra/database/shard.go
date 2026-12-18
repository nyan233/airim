package database

import (
	"encoding/binary"
	"fmt"
	"hash/crc32"
)

// Shard is the physical suffix shared by a table and its indexes.
type Shard uint16

// HashShard maps a signed key using CRC32-IEEE over its little-endian bits.
// count must be positive and fixed by the schema. Changing it requires moving existing rows.
func HashShard(key int64, count uint16) Shard {
	if count == 0 {
		panic("database: hash shard count must be positive")
	}
	var b [8]byte
	binary.LittleEndian.PutUint64(b[:], uint64(key))
	return Shard(crc32.ChecksumIEEE(b[:]) % uint32(count))
}

func (s Shard) Name(base string) string {
	return fmt.Sprintf("%s_%03d", base, s)
}
