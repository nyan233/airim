package main

import (
	"context"
	"errors"
	"fmt"
	"net"
	"regexp"
	"slices"
	"strconv"
	"strings"
	"sync/atomic"
	"time"

	kvpb "github.com/nyan233/airim/infra/service/metakv/client/pb"
	"github.com/nyan233/airim/infra/service/nameserver/client/pb"
	"google.golang.org/protobuf/proto"
)

const registryPrefix = "nameserver/services/"

var serviceName = regexp.MustCompile(`^[a-zA-Z_][a-zA-Z0-9_-]{0,62}$`)

type metadataClient interface {
	Get(context.Context, *kvpb.GetRequest) (*kvpb.GetResponse, error)
	Put(context.Context, *kvpb.PutRequest) (*kvpb.WriteResponse, error)
}

type Server struct {
	kv        metadataClient
	conflicts atomic.Uint64
}

func (s *Server) Register(ctx context.Context, req *pb.RegisterRequest) (*pb.RegisterResponse, error) {
	if err := validIdentity(req.GetService(), req.GetNodeId()); err != nil {
		return nil, err
	}
	if err := validAddress(req.GetAddress()); err != nil {
		return nil, err
	}
	err := s.update(ctx, req.Service, func(nodes *pb.DiscoverResponse) (bool, error) {
		for _, node := range nodes.Nodes {
			if node.NodeId == req.NodeId {
				if node.Address == req.Address {
					return false, nil
				}
				node.Address = req.Address
				return true, nil
			}
		}
		if req.Service == "database" && len(nodes.Nodes) > 0 {
			return false, errors.New("database already has a registered node")
		}
		nodes.Nodes = append(nodes.Nodes, &pb.Node{NodeId: req.NodeId, Address: req.Address})
		slices.SortFunc(nodes.Nodes, func(a, b *pb.Node) int { return strings.Compare(a.NodeId, b.NodeId) })
		return true, nil
	})
	if err != nil {
		return nil, err
	}
	return &pb.RegisterResponse{}, nil
}

func (s *Server) Unregister(ctx context.Context, req *pb.UnregisterRequest) (*pb.UnregisterResponse, error) {
	if err := validIdentity(req.GetService(), req.GetNodeId()); err != nil {
		return nil, err
	}
	err := s.update(ctx, req.Service, func(nodes *pb.DiscoverResponse) (bool, error) {
		for i, node := range nodes.Nodes {
			if node.NodeId == req.NodeId && (req.Address == "" || node.Address == req.Address) {
				nodes.Nodes = slices.Delete(nodes.Nodes, i, i+1)
				return true, nil
			}
		}
		return false, nil
	})
	if err != nil {
		return nil, err
	}
	return &pb.UnregisterResponse{}, nil
}

func (s *Server) Discover(ctx context.Context, req *pb.DiscoverRequest) (*pb.DiscoverResponse, error) {
	if !serviceName.MatchString(req.GetService()) {
		return nil, fmt.Errorf("invalid service name %q", req.GetService())
	}
	nodes, _, err := s.read(ctx, registryPrefix+req.Service)
	return nodes, err
}

func (s *Server) read(ctx context.Context, key string) (*pb.DiscoverResponse, uint64, error) {
	result, err := s.kv.Get(ctx, &kvpb.GetRequest{Key: key})
	if err != nil {
		return nil, 0, err
	}
	nodes := &pb.DiscoverResponse{}
	if result.Exists {
		if err := proto.Unmarshal(result.Value, nodes); err != nil {
			return nil, 0, fmt.Errorf("decode registry key %q: %w", key, err)
		}
	}
	return nodes, result.Version, nil
}

func (s *Server) update(ctx context.Context, service string, change func(*pb.DiscoverResponse) (bool, error)) error {
	key := registryPrefix + service
	delay := time.Millisecond
	for {
		nodes, version, err := s.read(ctx, key)
		if err != nil {
			return err
		}
		changed, err := change(nodes)
		if err != nil || !changed {
			return err
		}
		data, err := proto.Marshal(nodes)
		if err != nil {
			return err
		}
		next := version + 1
		result, err := s.kv.Put(ctx, &kvpb.PutRequest{Key: key, Value: data, Version: &next})
		if err != nil || !result.Conflict {
			return err
		}
		s.conflicts.Add(1)
		timer := time.NewTimer(delay)
		select {
		case <-timer.C:
		case <-ctx.Done():
			timer.Stop()
			return ctx.Err()
		}
		delay = min(delay*2, 32*time.Millisecond)
	}
}

func validIdentity(service, nodeID string) error {
	if !serviceName.MatchString(service) {
		return fmt.Errorf("invalid service name %q", service)
	}
	if strings.TrimSpace(nodeID) == "" || len(nodeID) > 255 {
		return errors.New("node_id must contain between 1 and 255 bytes")
	}
	return nil
}

func validAddress(addr string) error {
	host, port, err := net.SplitHostPort(addr)
	if err != nil || host == "" || strings.ContainsAny(host, " \t\r\n/") || net.ParseIP(host).IsUnspecified() {
		return fmt.Errorf("invalid RPC address %q", addr)
	}
	if number, err := strconv.ParseUint(port, 10, 16); err != nil || number == 0 {
		return fmt.Errorf("invalid RPC port in %q", addr)
	}
	return nil
}
