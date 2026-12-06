package wire

import (
	"database/sql/driver"
	"fmt"
	"math"
	"slices"
	"time"
	"unicode/utf8"

	"github.com/nyan233/airim/infra/service/database/client/pb"
	"google.golang.org/protobuf/types/known/timestamppb"
)

func Encode(value any) (*pb.Value, error) {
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

func Decode(value *pb.Value) (any, error) {
	switch v := value.GetKind().(type) {
	case *pb.Value_NullValue:
		if v.NullValue == pb.Value_NULL {
			return nil, nil
		}
	case *pb.Value_IntegerValue:
		return v.IntegerValue, nil
	case *pb.Value_RealValue:
		if math.IsInf(v.RealValue, 0) || math.IsNaN(v.RealValue) {
			return nil, fmt.Errorf("non-finite REAL value")
		}
		return v.RealValue, nil
	case *pb.Value_TextValue:
		if !utf8.ValidString(v.TextValue) {
			return nil, fmt.Errorf("TEXT value must be UTF-8")
		}
		return v.TextValue, nil
	case *pb.Value_BooleanValue:
		return v.BooleanValue, nil
	case *pb.Value_BlobValue:
		// The oneof carries presence even when protobuf omits empty bytes.
		return append([]byte{}, v.BlobValue...), nil
	case *pb.Value_TimeValue:
		if err := v.TimeValue.CheckValid(); err != nil {
			return nil, err
		}
		return v.TimeValue.AsTime(), nil
	}
	return nil, fmt.Errorf("missing or invalid SQL value")
}
