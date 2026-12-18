package database

import (
	"database/sql/driver"
	"fmt"
	"math"
	"slices"
	"time"
	"unicode/utf8"

	"github.com/nyan233/airim/infra/database/pb"
	"google.golang.org/protobuf/types/known/timestamppb"
)

func encodeValue(value any) (*pb.Value, error) {
	value, err := driver.DefaultParameterConverter.ConvertValue(value)
	if err != nil {
		return nil, err
	}
	switch v := value.(type) {
	case nil:
		return nullValue(), nil
	case int64:
		return &pb.Value{Kind: &pb.Value_IntegerValue{IntegerValue: v}}, nil
	case float64:
		if math.IsInf(v, 0) || math.IsNaN(v) {
			return nil, fmt.Errorf("non-finite REAL value")
		}
		return &pb.Value{Kind: &pb.Value_RealValue{RealValue: v}}, nil
	case string:
		if !utf8.ValidString(v) {
			return nil, fmt.Errorf("TEXT value must be UTF-8")
		}
		return &pb.Value{Kind: &pb.Value_TextValue{TextValue: v}}, nil
	case bool:
		return &pb.Value{Kind: &pb.Value_BooleanValue{BooleanValue: v}}, nil
	case []byte:
		if v == nil {
			return nullValue(), nil
		}
		return &pb.Value{Kind: &pb.Value_BlobValue{BlobValue: slices.Clone(v)}}, nil
	case time.Time:
		stamp := timestamppb.New(v)
		if err := stamp.CheckValid(); err != nil {
			return nil, err
		}
		return &pb.Value{Kind: &pb.Value_TimeValue{TimeValue: stamp}}, nil
	default:
		return nil, fmt.Errorf("unsupported SQL value %T", value)
	}
}

func nullValue() *pb.Value {
	return &pb.Value{Kind: &pb.Value_NullValue{}}
}
