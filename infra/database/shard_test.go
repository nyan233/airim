package database

import (
	"math"
	"testing"
)

func TestHashShardLayout(t *testing.T) {
	for key, want := range map[int64]Shard{1: 247, -1: 28, 256: 221, 257: 67, math.MinInt64: 73, math.MaxInt64: 60} {
		if got := HashShard(key, 256); got != want {
			t.Errorf("shard(%d)=%d, want %d", key, got, want)
		}
	}
	if Shard(9).Name("t") != "t_009" {
		t.Fatal("wrong suffix")
	}
}
