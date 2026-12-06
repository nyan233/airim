package main

import (
	"context"
	"testing"

	kvpb "github.com/nyan233/airim/infra/service/metakv/client/pb"
	"github.com/nyan233/airim/infra/service/nameserver/client/pb"
	"google.golang.org/protobuf/proto"
)

type registryKV struct {
	version   uint64
	data      []byte
	onNextPut func()
}

func (s *registryKV) Get(context.Context, *kvpb.GetRequest) (*kvpb.GetResponse, error) {
	return &kvpb.GetResponse{Exists: s.version > 0, Version: s.version, Value: s.data}, nil
}

func (s *registryKV) Put(_ context.Context, req *kvpb.PutRequest) (*kvpb.WriteResponse, error) {
	if s.onNextPut != nil {
		s.onNextPut()
		s.onNextPut = nil
	}
	if req.GetVersion() != s.version+1 {
		return &kvpb.WriteResponse{Version: s.version, Conflict: true}, nil
	}
	s.version, s.data = req.GetVersion(), req.Value
	return &kvpb.WriteResponse{Version: s.version}, nil
}

func TestRegisterMergesUpdateAfterConflict(t *testing.T) {
	ctx := context.Background()
	kv := &registryKV{}
	s := &Server{kv: kv}
	kv.onNextPut = func() {
		kv.version = 1
		var err error
		kv.data, err = proto.Marshal(&pb.DiscoverResponse{Nodes: []*pb.Node{{NodeId: "node-b", Address: "b:4321"}}})
		if err != nil {
			t.Fatal(err)
		}
	}
	if _, err := s.Register(ctx, &pb.RegisterRequest{Service: "storage", NodeId: "node-a", Address: "a:4321"}); err != nil {
		t.Fatal(err)
	}
	if _, err := s.Register(ctx, &pb.RegisterRequest{Service: "storage", NodeId: "node-a", Address: "a:1234"}); err != nil {
		t.Fatal(err)
	}
	if _, err := s.Unregister(ctx, &pb.UnregisterRequest{Service: "storage", NodeId: "node-a", Address: "a:4321"}); err != nil {
		t.Fatal(err)
	}
	got, err := s.Discover(ctx, &pb.DiscoverRequest{Service: "storage"})
	want := &pb.DiscoverResponse{Nodes: []*pb.Node{
		{NodeId: "node-a", Address: "a:1234"},
		{NodeId: "node-b", Address: "b:4321"},
	}}
	if err != nil || !proto.Equal(got, want) || kv.version != 3 {
		t.Fatalf("discover = %v at %d, %v; want %v at 3", got, kv.version, err, want)
	}
}
