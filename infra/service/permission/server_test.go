package main

import (
	"context"
	"errors"
	"fmt"
	"testing"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/permission/client/pb"
)

func TestErrorOwnershipSurvivesForwarding(t *testing.T) {
	source := &rpc.RemoteError{Source: "another-service", Code: 10042, Message: "upstream failure"}
	s := resultStatus(fmt.Errorf("wrapped: %w", source))
	var got *rpc.RemoteError
	err := (&pb.RoleResponse{Status: s}).RPCError()
	if !errors.As(err, &got) || *got != *source {
		t.Fatalf("error ownership lost: %v", err)
	}
}

func TestInvalidChecksNeverReachStorageOrGrant(t *testing.T) {
	s := &Server{}
	for _, req := range []*pb.CheckRequest{nil, {}, {Key: "user:1"}, {Key: "user:1", Permissions: []string{"*"}}, {Key: "user:1", Permissions: []string{"user.*"}}, {Key: "\x00", Permissions: []string{"read"}}} {
		res, err := s.Check(context.Background(), req)
		if err != nil || res.Status.Code != int32(pb.ErrorCode_PERMISSION_INVALID_ARGUMENT) || res.AllAllowed || len(res.Decisions) != 0 {
			t.Fatalf("invalid request granted: %v %v", res, err)
		}
	}
}
