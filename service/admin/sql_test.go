package admin

import (
	"errors"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	dbpb "github.com/nyan233/airim/infra/service/database/client/pb"
	"github.com/nyan233/airim/service/admin/client/pb"
	jjs "github.com/nyan233/jjs-go"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/known/timestamppb"
)

func TestSQLResultJSON(t *testing.T) {
	stamp := time.Date(2026, 1, 2, 3, 4, 5, 6000000, time.UTC)
	set := &dbpb.SelectResponse{
		Columns:   []string{"id", "value", "value", "active", "number", "data", "created"},
		Truncated: true,
		Rows: []*dbpb.Row{{Values: []*dbpb.Value{
			{Kind: &dbpb.Value_IntegerValue{IntegerValue: 9007199254740993}},
			{Kind: &dbpb.Value_NullValue{}},
			{Kind: &dbpb.Value_TextValue{TextValue: ""}},
			{Kind: &dbpb.Value_BooleanValue{BooleanValue: false}},
			{Kind: &dbpb.Value_RealValue{RealValue: 1.25}},
			{Kind: &dbpb.Value_BlobValue{BlobValue: []byte{0, 1, 2}}},
			{Kind: &dbpb.Value_TimeValue{TimeValue: timestamppb.New(stamp)}},
		}}},
	}
	got, err := sqlRows(&dbpb.MutationResponse{Database: "test", ResultSet: set})
	if err != nil {
		t.Fatal(err)
	}
	data, err := jjs.Marshal(got)
	if err != nil {
		t.Fatal(err)
	}
	decoded := new(pb.ExecuteSQLResponse)
	if err := jjs.Unmarshal(data, decoded); err != nil {
		t.Fatal(err)
	}
	want := &pb.ExecuteSQLResponse{
		Database: "test", Columns: set.Columns, Truncated: true,
		Rows: []*pb.SQLRow{{Cells: []*pb.SQLCell{
			{Value: "9007199254740993"}, {IsNull: true}, {}, {Value: "false"},
			{Value: "1.25"}, {Value: "base64:AAEC"}, {Value: "2026-01-02T03:04:05.006Z"},
		}}},
	}
	if !proto.Equal(decoded, want) {
		t.Fatalf("unexpected SQL result: %v", decoded)
	}
}

func TestExecuteSQLRequiresSession(t *testing.T) {
	ctx := t.Context()
	result, err := new(Server).ExecuteSQL(ctx, &pb.ExecuteSQLRequest{Sql: "SHOW TABLES"})
	response, err := rpcResult(ctx, result, err)
	var remote *rpc.RemoteError
	if err != nil || !errors.As(response.RPCError(), &remote) || remote.Source != ServiceName || remote.Code != int32(pb.ErrorCode_ADMIN_UNAUTHENTICATED) {
		t.Fatalf("invalid session: %v, %v", response, err)
	}
}
