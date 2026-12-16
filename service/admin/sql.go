package admin

import (
	"context"
	"encoding/base64"
	"errors"
	"strconv"
	"strings"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	dbpb "github.com/nyan233/airim/infra/service/database/client/pb"
	"github.com/nyan233/airim/service/admin/client/pb"
)

func (s *Server) ExecuteSQL(ctx context.Context, req *pb.ExecuteSQLRequest) (*pb.ExecuteSQLResponse, error) {
	actor, err := s.authorize(ctx, req.GetSessionToken(), "")
	if err != nil {
		return nil, err
	}
	if strings.TrimSpace(req.GetSql()) == "" {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "SQL required")
	}
	raw := &dbpb.RawRequest{}
	if req.GetWrite() {
		if !validReason(req.GetReason()) {
			return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "write reason required (up to 512 bytes)")
		}
		raw.Sql = req.GetSql()
	} else {
		raw.Query = req.GetSql()
	}
	result, err := s.database.Raw(ctx, raw)
	if err != nil {
		return nil, err
	}
	if f := result.GetFailure(); f != nil {
		return nil, &rpc.RemoteError{Source: "database", Code: int32(f.GetCode()), Message: f.GetMessage()}
	}
	if req.GetWrite() {
		audit(ctx, actor.Id, "execute_sql", result.GetDatabase(), req.GetReason())
		return &pb.ExecuteSQLResponse{
			Database:     result.GetDatabase(),
			RowsAffected: strconv.FormatInt(result.GetRowsAffected(), 10),
			LastInsertId: strconv.FormatInt(result.GetLastInsertId(), 10),
		}, nil
	}
	return sqlRows(result)
}

func sqlRows(result *dbpb.MutationResponse) (*pb.ExecuteSQLResponse, error) {
	set := result.GetResultSet()
	if set == nil {
		return nil, errors.New("database.Raw returned no result set")
	}
	out := &pb.ExecuteSQLResponse{
		Database: result.GetDatabase(), Columns: set.GetColumns(), Truncated: set.GetTruncated(),
	}
	for _, row := range set.GetRows() {
		display := &pb.SQLRow{Cells: make([]*pb.SQLCell, len(row.GetValues()))}
		for i, v := range row.GetValues() {
			cell := &pb.SQLCell{}
			switch x := v.GetKind().(type) {
			case *dbpb.Value_NullValue:
				cell.IsNull = true
			case *dbpb.Value_IntegerValue:
				cell.Value = strconv.FormatInt(x.IntegerValue, 10)
			case *dbpb.Value_RealValue:
				cell.Value = strconv.FormatFloat(x.RealValue, 'g', -1, 64)
			case *dbpb.Value_TextValue:
				cell.Value = x.TextValue
			case *dbpb.Value_BooleanValue:
				cell.Value = strconv.FormatBool(x.BooleanValue)
			case *dbpb.Value_BlobValue:
				cell.Value = "base64:" + base64.StdEncoding.EncodeToString(x.BlobValue)
			case *dbpb.Value_TimeValue:
				cell.Value = x.TimeValue.AsTime().Format(time.RFC3339Nano)
			default:
				return nil, errors.New("database.Raw returned an unsupported value")
			}
			display.Cells[i] = cell
		}
		out.Rows = append(out.Rows, display)
	}
	return out, nil
}
