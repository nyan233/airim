package ormgen

import (
	"bytes"
	"strings"
	"testing"

	"github.com/nyan233/airim/infra/pb/orm"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/reflect/protodesc"
	"google.golang.org/protobuf/types/descriptorpb"
	"google.golang.org/protobuf/types/known/structpb"
	"google.golang.org/protobuf/types/known/timestamppb"
)

const inputName = "profile/models.proto"

func schema() *descriptorpb.FileDescriptorSet {
	id := &descriptorpb.FieldDescriptorProto{Name: proto.String("id"), Number: proto.Int32(1),
		Type: descriptorpb.FieldDescriptorProto_TYPE_INT64.Enum(), Options: new(descriptorpb.FieldOptions)}
	proto.SetExtension(id.Options, orm.E_Column, &orm.Column{PrimaryKey: true, AutoIncrement: true})
	name := &descriptorpb.FieldDescriptorProto{Name: proto.String("name"), Number: proto.Int32(2),
		Type: descriptorpb.FieldDescriptorProto_TYPE_STRING.Enum(), Options: new(descriptorpb.FieldOptions)}
	proto.SetExtension(name.Options, orm.E_Column, &orm.Column{Nullable: proto.Bool(true), Index: "users_by_name",
		DefaultValue: &orm.Default{Value: &orm.Default_TextValue{TextValue: "anonymous"}}})
	since := &descriptorpb.FieldDescriptorProto{Name: proto.String("registered_on"), Number: proto.Int32(3),
		Type: descriptorpb.FieldDescriptorProto_TYPE_MESSAGE.Enum(), TypeName: proto.String(".google.protobuf.Timestamp"),
		Options: new(descriptorpb.FieldOptions)}
	proto.SetExtension(since.Options, orm.E_Column, &orm.Column{Type: orm.SQLType_DATE})
	user := &descriptorpb.DescriptorProto{Name: proto.String("ModelUser"),
		Field: []*descriptorpb.FieldDescriptorProto{id, name, since}, Options: new(descriptorpb.MessageOptions)}
	proto.SetExtension(user.Options, orm.E_Table, &orm.Table{Name: "users",
		Indexes: []*orm.Index{{Name: "users_age_name", Columns: []string{"registered_on", "name"}}}})
	return &descriptorpb.FileDescriptorSet{File: []*descriptorpb.FileDescriptorProto{
		{
			Name:        proto.String(inputName),
			Package:     proto.String("profile"),
			Syntax:      proto.String("proto3"),
			Dependency:  []string{"orm/options.proto", "google/protobuf/timestamp.proto"},
			MessageType: []*descriptorpb.DescriptorProto{user, {Name: proto.String("GetUserRequest")}},
		},
		protodesc.ToFileDescriptorProto(orm.File_orm_options_proto),
		protodesc.ToFileDescriptorProto(descriptorpb.File_google_protobuf_descriptor_proto),
		protodesc.ToFileDescriptorProto(structpb.File_google_protobuf_struct_proto),
		protodesc.ToFileDescriptorProto(timestamppb.File_google_protobuf_timestamp_proto),
	}}
}

func TestGenerateModel(t *testing.T) {
	input := schema()
	got, err := Generate(input, []string{inputName}, "model")
	if err != nil {
		t.Fatal(err)
	}
	for _, want := range []string{
		Header, "type User struct {", "*string", "time.Time",
		`Name: "users"`, `Type: "DATE"`, "AutoIncrement: true",
		`Default: "anonymous"`, `{Name: "users_by_name", Columns: []string{"name"}`,
		`{Name: "users_age_name", Columns: []string{"registered_on", "name"}`,
	} {
		if !bytes.Contains(got, []byte(want)) {
			t.Errorf("generated file lacks %q:\n%s", want, got)
		}
	}
	if bytes.Contains(got, []byte("GetUserRequest")) {
		t.Error("generated a non-model message")
	}
	again, err := Generate(input, []string{inputName}, "model")
	if err != nil || !bytes.Equal(got, again) {
		t.Fatalf("generation is not repeatable: %v", err)
	}
}

func TestInvalidModel(t *testing.T) {
	cases := []struct {
		name   string
		change func(*descriptorpb.DescriptorProto)
		want   string
	}{
		{"duplicate column", func(m *descriptorpb.DescriptorProto) {
			proto.SetExtension(m.Field[1].Options, orm.E_Column, &orm.Column{Name: "id"})
		}, `field name: duplicate column "id"`},
		{"unknown index column", func(m *descriptorpb.DescriptorProto) {
			proto.SetExtension(m.Options, orm.E_Table, &orm.Table{
				Indexes: []*orm.Index{{Name: "bad_index", Columns: []string{"absent"}}},
			})
		}, `index bad_index references unknown column "absent"`},
		{"unsupported field", func(m *descriptorpb.DescriptorProto) {
			m.Field[0].Type = descriptorpb.FieldDescriptorProto_TYPE_UINT64.Enum()
		}, "field id: unsupported protobuf field kind uint64"},
		{"auto increment on text", func(m *descriptorpb.DescriptorProto) {
			m.Field[0].Type = descriptorpb.FieldDescriptorProto_TYPE_STRING.Enum()
		}, "field id: auto_increment requires an INTEGER primary key"},
	}
	for _, tt := range cases {
		t.Run(tt.name, func(t *testing.T) {
			input := schema()
			tt.change(input.File[0].MessageType[0])
			_, err := Generate(input, []string{inputName}, "model")
			if err == nil || !strings.Contains(err.Error(), "profile.ModelUser") || !strings.Contains(err.Error(), tt.want) {
				t.Fatalf("expected diagnostic %q for profile.ModelUser, got %v", tt.want, err)
			}
		})
	}
}
