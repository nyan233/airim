package ormgen

import (
	"fmt"
	"go/token"
	"math"
	"strconv"
	"time"
	"unicode"

	"github.com/nyan233/airim/infra/pb/orm"
	"google.golang.org/protobuf/reflect/protoreflect"
)

func describeColumn(field protoreflect.FieldDescriptor, options *orm.Column) (column, error) {
	col := column{
		field:    goName(string(field.Name())),
		name:     options.GetName(),
		sqlType:  options.GetType(),
		primary:  options.GetPrimaryKey(),
		auto:     options.GetAutoIncrement(),
		nullable: options.GetNullable(),
	}
	if !token.IsIdentifier(col.field) || !unicode.IsUpper(rune(col.field[0])) {
		return column{}, fmt.Errorf("invalid generated Go field %q", col.field)
	}
	if col.name == "" {
		col.name = string(field.Name())
	}
	if !sqlName.MatchString(col.name) {
		return column{}, fmt.Errorf("invalid column name %q", col.name)
	}
	if field.IsList() || field.IsMap() {
		return column{}, fmt.Errorf("repeated and map types are unsupported")
	}
	if oneof := field.ContainingOneof(); oneof != nil && !oneof.IsSynthetic() {
		return column{}, fmt.Errorf("oneof fields are unsupported")
	}
	goType, sqlType, err := fieldType(field)
	if err != nil {
		return column{}, err
	}
	col.goType = goType
	if col.sqlType == orm.SQLType_SQL_TYPE_UNSPECIFIED {
		col.sqlType = sqlType
	}
	if col.sqlType != sqlType &&
		!(sqlType == orm.SQLType_TIMESTAMP && (col.sqlType == orm.SQLType_DATETIME || col.sqlType == orm.SQLType_DATE)) {
		return column{}, fmt.Errorf("protobuf %s is incompatible with %s", field.Kind(), col.sqlType)
	}
	if col.primary && (col.nullable || (col.sqlType != orm.SQLType_INTEGER && col.sqlType != orm.SQLType_TEXT)) {
		return column{}, fmt.Errorf("primary key must be a non-null INTEGER or TEXT")
	}
	if col.auto && (!col.primary || col.sqlType != orm.SQLType_INTEGER) {
		return column{}, fmt.Errorf("auto_increment requires an INTEGER primary key")
	}
	if v := options.GetDefaultValue(); v != nil {
		col.defaultExpr, err = constantDefault(col, v)
		if err != nil {
			return column{}, err
		}
	}
	return col, nil
}

func fieldType(field protoreflect.FieldDescriptor) (string, orm.SQLType, error) {
	switch field.Kind() {
	case protoreflect.Int32Kind, protoreflect.Sint32Kind, protoreflect.Sfixed32Kind:
		return "int32", orm.SQLType_INTEGER, nil
	case protoreflect.Uint32Kind, protoreflect.Fixed32Kind:
		return "uint32", orm.SQLType_INTEGER, nil
	case protoreflect.Int64Kind, protoreflect.Sint64Kind, protoreflect.Sfixed64Kind:
		return "int64", orm.SQLType_INTEGER, nil
	case protoreflect.FloatKind:
		return "float32", orm.SQLType_REAL, nil
	case protoreflect.DoubleKind:
		return "float64", orm.SQLType_REAL, nil
	case protoreflect.StringKind:
		return "string", orm.SQLType_TEXT, nil
	case protoreflect.BoolKind:
		return "bool", orm.SQLType_BOOLEAN, nil
	case protoreflect.BytesKind:
		return "[]byte", orm.SQLType_BLOB, nil
	case protoreflect.MessageKind:
		if field.Message().FullName() == "google.protobuf.Timestamp" {
			return "time.Time", orm.SQLType_TIMESTAMP, nil
		}
	}
	return "", 0, fmt.Errorf("unsupported protobuf field kind %s", field.Kind())
}

func constantDefault(col column, d *orm.Default) (string, error) {
	if v, ok := d.GetValue().(*orm.Default_NullValue); ok {
		if v.NullValue == 0 && col.nullable {
			return "nil", nil
		}
		return "", fmt.Errorf("NULL default requires a nullable column")
	}
	switch col.sqlType {
	case orm.SQLType_INTEGER:
		if v, ok := d.GetValue().(*orm.Default_IntegerValue); ok {
			n := v.IntegerValue
			if (col.goType == "int32" && (n < math.MinInt32 || n > math.MaxInt32)) ||
				(col.goType == "uint32" && (n < 0 || n > math.MaxUint32)) {
				return "", fmt.Errorf("default %d exceeds %s range", n, col.goType)
			}
			return "int64(" + strconv.FormatInt(n, 10) + ")", nil
		}
	case orm.SQLType_REAL:
		var n float64
		switch v := d.GetValue().(type) {
		case *orm.Default_RealValue:
			n = v.RealValue
		case *orm.Default_IntegerValue:
			n = float64(v.IntegerValue)
		default:
			return "", fmt.Errorf("REAL default requires a number")
		}
		if math.IsNaN(n) || math.IsInf(n, 0) || (col.goType == "float32" && math.Abs(n) > math.MaxFloat32) {
			return "", fmt.Errorf("default must be finite and fit %s", col.goType)
		}
		return "float64(" + strconv.FormatFloat(n, 'g', -1, 64) + ")", nil
	case orm.SQLType_TEXT:
		if v, ok := d.GetValue().(*orm.Default_TextValue); ok {
			return strconv.Quote(v.TextValue), nil
		}
	case orm.SQLType_BOOLEAN:
		if v, ok := d.GetValue().(*orm.Default_BooleanValue); ok {
			return strconv.FormatBool(v.BooleanValue), nil
		}
	case orm.SQLType_BLOB:
		if v, ok := d.GetValue().(*orm.Default_BlobValue); ok {
			return "[]byte(" + strconv.Quote(string(v.BlobValue)) + ")", nil
		}
	case orm.SQLType_DATE, orm.SQLType_DATETIME, orm.SQLType_TIMESTAMP:
		return timeDefault(col.sqlType, d)
	}
	return "", fmt.Errorf("default has the wrong type for %s", col.sqlType)
}

func timeDefault(sqlType orm.SQLType, d *orm.Default) (string, error) {
	var t time.Time
	switch v := d.GetValue().(type) {
	case *orm.Default_TimeValue:
		if err := v.TimeValue.CheckValid(); err != nil {
			return "", err
		}
		t = v.TimeValue.AsTime()
	case *orm.Default_TextValue:
		var err error
		for _, layout := range []string{time.RFC3339Nano, "2006-01-02 15:04:05.999999999", time.DateOnly} {
			t, err = time.Parse(layout, v.TextValue)
			if err == nil {
				break
			}
		}
		if err != nil {
			return "", fmt.Errorf("invalid time default %q", v.TextValue)
		}
	default:
		return "", fmt.Errorf("default has the wrong type for %s", sqlType)
	}
	t = t.UTC()
	if t.Year() < 1 || t.Year() > 9999 {
		return "", fmt.Errorf("time default year outside 1..9999")
	}
	if sqlType == orm.SQLType_DATE {
		t = t.Truncate(24 * time.Hour)
	}
	return fmt.Sprintf("time.Unix(%d, %d).UTC()", t.Unix(), t.Nanosecond()), nil
}
