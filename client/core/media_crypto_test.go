package core

import (
	"bytes"
	"github.com/nyan233/airim/client/pb"
	"google.golang.org/protobuf/proto"
	"testing"
)

func TestMediaChunkAuthentication(t *testing.T) {
	key, err := GenerateMediaKey()
	if err != nil {
		t.Fatal(err)
	}
	input := &pb.MediaChunkRequest{Key: key, Index: 0, PlaintextSize: int64(MediaPlainChunk + 9), Data: bytes.Repeat([]byte{42}, MediaPlainChunk)}
	sealed, err := TransformMediaChunk(input)
	if err != nil {
		t.Fatal(err)
	}
	input.Data = sealed.Data
	input.Decrypt = true
	opened, err := TransformMediaChunk(input)
	if err != nil || !bytes.Equal(opened.GetData(), bytes.Repeat([]byte{42}, MediaPlainChunk)) {
		t.Fatal("roundtrip failed", err)
	}
	for _, change := range []func(*pb.MediaChunkRequest){func(r *pb.MediaChunkRequest) { r.Data[0] ^= 1 }, func(r *pb.MediaChunkRequest) { r.Index++ }, func(r *pb.MediaChunkRequest) { r.PlaintextSize++ }, func(r *pb.MediaChunkRequest) { r.Key.ContextId[0] ^= 1 }, func(r *pb.MediaChunkRequest) { r.Data = r.Data[:len(r.Data)-1] }, func(r *pb.MediaChunkRequest) { r.Key.Key[0] ^= 1 }} {
		request := proto.Clone(input).(*pb.MediaChunkRequest)
		change(request)
		if _, err := TransformMediaChunk(request); err == nil {
			t.Fatal("tampered media accepted")
		}
	}
	final := &pb.MediaChunkRequest{Key: key, Index: 1, PlaintextSize: int64(MediaPlainChunk + 9), Data: []byte("lastbytes")}
	out, err := TransformMediaChunk(final)
	if err != nil {
		t.Fatal(err)
	}
	final.Data = out.Data
	final.Decrypt = true
	out, err = TransformMediaChunk(final)
	if err != nil || string(out.GetData()) != "lastbytes" {
		t.Fatal("final chunk failed", err)
	}
}
