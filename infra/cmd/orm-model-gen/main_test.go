package main

import (
	"bytes"
	"os"
	"os/exec"
	"path/filepath"
	"testing"
)

func TestRunFromProto(t *testing.T) {
	if _, err := exec.LookPath("protoc"); err != nil {
		t.Skip("protoc is unavailable")
	}
	options, err := os.ReadFile(filepath.Join("..", "..", "..", "pb", "orm", "options.proto"))
	if err != nil {
		t.Fatal(err)
	}
	root := t.TempDir()
	t.Chdir(root)
	for _, dir := range []string{"pb/orm", "pb/profile", "infra", "service"} {
		if err := os.MkdirAll(dir, 0o755); err != nil {
			t.Fatal(err)
		}
	}
	if err := os.WriteFile("infra/go.mod", []byte("module github.com/nyan233/airim/infra\n"), 0o644); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile("pb/orm/options.proto", options, 0o644); err != nil {
		t.Fatal(err)
	}
	const model = `syntax = "proto3";
package profile;
import "orm/options.proto";
import "google/protobuf/timestamp.proto";
message ModelUser {
  option (airim.orm.table) = { name: "users" indexes: { name: "by_day" columns: ["joined", "name"] } };
  int64 id = 1 [(airim.orm.column) = { primary_key: true auto_increment: true }];
  string name = 2 [(airim.orm.column) = { nullable: true default_value: { text_value: "anonymous" } }];
  google.protobuf.Timestamp joined = 3 [(airim.orm.column) = { type: DATE default_value: { text_value: "2026-12-07" } }];
}
message GetUserRequest { int64 id = 1; }
`
	if err := os.WriteFile("pb/profile/model.proto", []byte(model), 0o644); err != nil {
		t.Fatal(err)
	}
	if err := run([]string{"pb/profile/model.proto"}, "", "model"); err != nil {
		t.Fatal(err)
	}
	const path = "service/profile/client/model/model_gen.go"
	before, err := os.ReadFile(path)
	if err != nil {
		t.Fatal(err)
	}
	if !bytes.Contains(before, []byte("type User struct")) || bytes.Contains(before, []byte("GetUserRequest")) {
		t.Fatalf("unexpected model file:\n%s", before)
	}
	if err := run(nil, "", "model"); err != nil {
		t.Fatal(err)
	}
	after, err := os.ReadFile(path)
	if err != nil || !bytes.Equal(before, after) {
		t.Fatalf("whole-library generation changed identical models: %v", err)
	}
}
