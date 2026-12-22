package database

import (
	"database/sql/driver"
	"errors"
	"fmt"
	"math"
	"slices"
	"strings"
	"time"
	"unicode/utf8"

	"github.com/nyan233/airim/infra/database/pb"
	"google.golang.org/protobuf/types/known/timestamppb"
)

var errInvalidText = errors.New("SQL text must be valid UTF-8 without NUL")

func validText(s string) bool {
	return !strings.ContainsRune(s, 0) && utf8.ValidString(s)
}

// Normalize before validating so aliases and driver.Valuer results receive
// the same checks. Binary parameters must be able to carry arbitrary bytes.
func parameter(v any) (driver.Value, error) {
	value, err := driver.DefaultParameterConverter.ConvertValue(v)
	if err != nil {
		return nil, err
	}
	if s, ok := value.(string); ok && !validText(s) {
		return nil, errInvalidText
	}
	return value, nil
}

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
