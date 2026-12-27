package main

import (
	"io/fs"
	"maps"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"
)

func TestRegenerateSelectedService(t *testing.T) {
	for _, tool := range []string{"protoc", "protoc-gen-go"} {
		if _, err := exec.LookPath(tool); err != nil {
			t.Skipf("%s is required to exercise service generation", tool)
		}
	}
	root, err := filepath.EvalSymlinks(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	read := func(name string) string {
		t.Helper()
		data, err := os.ReadFile(filepath.Join(root, name))
		if err != nil {
			t.Fatal(err)
		}
		return string(data)
	}
	write := func(name, data string) {
		t.Helper()
		filename := filepath.Join(root, name)
		if err := os.MkdirAll(filepath.Dir(filename), 0755); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(filename, []byte(data), 0644); err != nil {
			t.Fatal(err)
		}
	}
	for name, source := range map[string]string{
		"infra/go.mod": "../../go.mod", "infra/go.sum": "../../go.sum",
		"pb/options/method.proto": "../../../pb/options/method.proto",
	} {
		data, err := os.ReadFile(filepath.FromSlash(source))
		if err != nil {
			t.Fatal(err)
		}
		write(name, string(data))
	}
	write("pb/unrelated.proto", "this intentionally fails protoc")
	const input = "profile/api.proto"
	writeMethods := func(methods string) {
		write("pb/"+input, `syntax = "proto3";
package example.profile;
import "options/method.proto";
message Query {}
message Other {}
message Reply { string label = 1; }
service profile {
  option (airim.service_kind) = SERVICE_KIND_BIZ;
  option (airim.default_rate_per_second) = 500;
`+methods+`}
`)
	}
	const first = `rpc Get(Query) returns (Reply) { option (airim.impl_file) = "users.go"; option (airim.visibility) = METHOD_VISIBILITY_EXTERNAL; option (airim.allow_anonymous) = true; }`
	const second = `rpc List(Query) returns (Reply) { option (airim.impl_file) = "users.go"; option (airim.visibility) = METHOD_VISIBILITY_INTERNAL; option (airim.rate_per_second) = 20; option (airim.burst) = 50; }`
	writeMethods(strings.Replace(first, "option (airim.allow_anonymous) = true;", "option (airim.raw_http) = true;", 1))
	if err := generate(root, []string{input}); err == nil || !strings.Contains(err.Error(), "airim.raw_http") {
		t.Fatalf("invalid raw signature accepted: %v", err)
	}
	writeMethods(first)
	gen := func() {
		t.Helper()
		if err := generate(root, []string{input}); err != nil {
			t.Fatal(err)
		}
	}
	gen()
	const configPath = "service/profile/config/config.toml"
	if !strings.Contains(read(configPath), "profile service configuration") ||
		!strings.Contains(read("service/profile/cmd/main.go"), "rpc.Main(service.ServiceName") ||
		!strings.Contains(read("service/profile/registration_gen.go"), `var ServiceName = "profile"`) ||
		!strings.Contains(read("service/profile/registration_gen.go"), `{Name: "Get", Visibility: options.MethodVisibility_METHOD_VISIBILITY_EXTERNAL, RatePerSecond: 500, Burst: 500, AllowAnonymous: true}`) {
		t.Fatal("missing configuration template or protobuf ServiceName")
	}
	write(configPath, "enabled = true\n")
	const users = "service/profile/users.go"
	const moved = "service/profile/handled.go"
	const bindings = "service/profile/registration_gen.go"
	implementation := strings.Replace(read(users), "return nil, ErrUnimplemented", `return &pb.Reply{Label: "handwritten"}, nil`, 1)
	write(moved, implementation)
	if err := os.Remove(filepath.Join(root, users)); err != nil {
		t.Fatal(err)
	}
	writeMethods(strings.Replace(first, "users.go", "other.go", 1) + second)
	gen()
	if read(configPath) != "enabled = true\n" {
		t.Fatal("regeneration overwrote the service's TOML file")
	}
	if read(moved) != implementation || !strings.Contains(read(users), "func (s *Server) List(") ||
		!strings.Contains(read(bindings), `{Name: "List", Visibility: options.MethodVisibility_METHOD_VISIBILITY_INTERNAL, RatePerSecond: 20, Burst: 50}`) {
		t.Fatal("generation did not preserve the moved method and add the new method")
	}
	if _, err := os.Stat(filepath.Join(root, "service/profile/other.go")); !os.IsNotExist(err) {
		t.Fatalf("existing Get was emitted at a changed impl_file path: %v", err)
	}
	snapshot := func() map[string]string {
		t.Helper()
		result := make(map[string]string)
		err := filepath.WalkDir(root, func(filename string, entry fs.DirEntry, err error) error {
			if err != nil || entry.IsDir() {
				return err
			}
			name, err := filepath.Rel(root, filename)
			if err != nil {
				return err
			}
			result[name] = read(name)
			return nil
		})
		if err != nil {
			t.Fatal(err)
		}
		return result
	}
	before := snapshot()
	gen()
	if !maps.Equal(before, snapshot()) {
		t.Fatal("regenerating the same input changed files")
	}
	writeMethods(strings.Replace(first, "Get(Query)", "Get(Other)", 1) + second)
	before = snapshot()
	if err := generate(root, []string{input}); err == nil || !strings.Contains(err.Error(), "conflicts with Server.Get at service/profile/handled.go") {
		t.Fatalf("expected a located signature conflict, got %v", err)
	}
	if !maps.Equal(before, snapshot()) {
		t.Fatal("a signature conflict left partial output")
	}
	writeMethods(second)
	gen()
	if read(moved) != implementation || strings.Contains(read(bindings), "func (m *rpcHandlers) Get(") {
		t.Fatal("dropping the RPC failed to preserve the implementation and remove the registration")
	}
	const watch = `rpc Watch(Query) returns (stream Reply) { option (airim.visibility) = METHOD_VISIBILITY_INTERNAL; }`
	writeMethods(second + watch)
	gen()
	if !strings.Contains(read(bindings), "Watch(ctx *lrpcctx.Context, out *stream.Sender[pb.Reply], req *pb.Query) error") ||
		!strings.Contains(read("service/profile/client/client_gen.go"), `rpc.OpenServerStream[pb.Reply](ctx, c.addr, "profile", "Watch", req, c.codec)`) ||
		!strings.Contains(read("service/profile/server.go"), "Watch(ctx context.Context, req *pb.Query, send func(*pb.Reply) error) error") {
		t.Fatal("missing typed server stream bindings")
	}
	before = snapshot()
	gen()
	if !maps.Equal(before, snapshot()) {
		t.Fatal("regenerating a server stream changed files")
	}
	for _, invalid := range []struct{ change, want string }{
		{strings.Replace(watch, "stream Reply", "stream Other", 1), "conflicts with Server.Watch"},
		{strings.Replace(watch, "stream Reply", "Reply", 1), "conflicts with Server.Watch"},
		{strings.Replace(watch, "INTERNAL", "EXTERNAL", 1), "server streams must be internal"},
		{strings.Replace(watch, "(Query)", "(stream Query)", 1), "client streaming"},
		{"option (airim.map_status_errors) = true;" + watch, "map_status_errors"},
	} {
		writeMethods(second + invalid.change)
		before = snapshot()
		if err := generate(root, []string{input}); err == nil || !strings.Contains(err.Error(), invalid.want) {
			t.Fatalf("expected %q, got %v", invalid.want, err)
		}
		if !maps.Equal(before, snapshot()) {
			t.Fatal("invalid stream declaration left partial output")
		}
	}
	writeMethods(second)
	valid := read("pb/" + input)
	for _, invalid := range []struct {
		old, replacement, want string
	}{
		{"option (airim.service_kind) = SERVICE_KIND_BIZ;", "", "must declare a valid airim.service_kind"},
		{"option (airim.visibility) = METHOD_VISIBILITY_INTERNAL;", "option (airim.visibility) = METHOD_VISIBILITY_INTERNAL; option (airim.allow_anonymous) = true;", "requires an external business method"},
		{"option (airim.visibility) = METHOD_VISIBILITY_INTERNAL;", "", "must declare a valid airim.visibility"},
		{"METHOD_VISIBILITY_INTERNAL", "METHOD_VISIBILITY_UNSPECIFIED", "must declare a valid airim.visibility"},
		{"SERVICE_KIND_BIZ", "SERVICE_KIND_UNSPECIFIED", "must declare a valid airim.service_kind"},
	} {
		write("pb/"+input, strings.Replace(valid, invalid.old, invalid.replacement, 1))
		before = snapshot()
		err := generate(root, []string{input})
		if err == nil || !strings.Contains(err.Error(), invalid.want) {
			t.Fatalf("expected %q, got %v", invalid.want, err)
		}
		if !maps.Equal(before, snapshot()) {
			t.Fatal("invalid gateway metadata left partial output")
		}
	}
	write("pb/"+input, valid)
	write("pb/other/duplicate.proto", `syntax = "proto3";
package example.other;
import "options/method.proto";
service profile { option (airim.service_kind) = SERVICE_KIND_BIZ; }
`)
	before = snapshot()
	if err := generate(root, []string{"other/duplicate.proto"}); err == nil || !strings.Contains(err.Error(), "declared in both pb/profile/api.proto and pb/other/duplicate.proto") {
		t.Fatalf("expected a duplicate service conflict, got %v", err)
	}
	if !maps.Equal(before, snapshot()) {
		t.Fatal("a second service declaration changed the original binding")
	}
}
