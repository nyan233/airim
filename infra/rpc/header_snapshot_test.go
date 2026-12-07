package rpc

import (
	"context"
	"testing"
	"time"

	jjs "github.com/nyan233/jjs-go"
	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
	"google.golang.org/protobuf/types/known/wrapperspb"
)

type snapshotRPC struct{ loopbackRPC }

func (*snapshotRPC) InspectAll(ctx *lrpcctx.Context, _ *wrapperspb.StringValue) (*wrapperspb.StringValue, error) {
	data, err := jjs.Marshal(SnapshotHeaders(ctx))
	return wrapperspb.String(string(data)), err
}
func TestSnapshotRestoresUnknownHeadersAcrossRealRPC(t *testing.T) {
	previous := localService
	localService = "mq"
	defer func() { localService = previous }()
	base, addr := startLoopback(t, &snapshotRPC{})
	ctx, err := RestoreHeaders(base, []HeaderValue{{Key: "future-field", Value: "future-value"}, {Key: HeaderCallID, Value: "201"}, {Key: HeaderCallFromID, Value: "101"}, {Key: HeaderReqID, Value: "root-request"}, {Key: HeaderFromService, Value: "publisher"}, {Key: deadlineHeader, Value: "1"}, {Key: "codec", Value: "json"}, {Key: "packer", Value: "invalid-old-packer"}, {Key: "code", Value: "-1"}})
	if err != nil {
		t.Fatal(err)
	}
	ctx, cancel := context.WithTimeout(ctx, time.Second)
	defer cancel()
	response := new(wrapperspb.StringValue)
	if err = Call(ctx, addr, "loopback", "InspectAll", wrapperspb.String(""), response); err != nil {
		t.Fatal(err)
	}
	var values []HeaderValue
	if err = jjs.Unmarshal([]byte(response.Value), &values); err != nil {
		t.Fatal(err)
	}
	got := map[string]string{}
	for _, value := range values {
		got[value.Key] = value.Value
	}
	if got["future-field"] != "future-value" || got[HeaderReqID] != "root-request" || got[HeaderFromService] != "mq" || got[HeaderCallFromID] != "201" || got[HeaderCallID] == "201" || got[deadlineHeader] == "1" {
		t.Fatalf("incorrect restored headers: %v", got)
	}
	snapshot := SnapshotHeaders(ctx)
	snapshot[0].Value = "mutated"
	if SnapshotHeaders(ctx)[0].Value == "mutated" {
		t.Fatal("snapshot aliases mutable headers")
	}
}
func TestRestoreHeadersRejectsDuplicatesAndInvalidIDs(t *testing.T) {
	for _, values := range [][]HeaderValue{{{Key: "x", Value: "a"}, {Key: "x", Value: "b"}}, {{Key: HeaderCallID, Value: "-1"}}, {{Key: "", Value: "x"}}} {
		if _, err := RestoreHeaders(context.Background(), values); err == nil {
			t.Fatal("invalid headers accepted")
		}
	}
}
