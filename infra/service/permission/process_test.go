package main

import (
	"context"
	"errors"
	"fmt"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"slices"
	"sync"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	db "github.com/nyan233/airim/infra/service/database/client"
	client "github.com/nyan233/airim/infra/service/permission/client"
	"github.com/nyan233/airim/infra/service/permission/client/pb"
	jjs "github.com/nyan233/jjs-go"
)

type processOutput struct {
	mu   sync.Mutex
	data []byte
}

func (b *processOutput) Write(p []byte) (int, error) {
	b.mu.Lock()
	defer b.mu.Unlock()
	b.data = append(b.data, p...)
	if len(b.data) > 32<<10 {
		b.data = append([]byte(nil), b.data[len(b.data)-(32<<10):]...)
	}
	return len(p), nil
}
func (b *processOutput) String() string { b.mu.Lock(); defer b.mu.Unlock(); return string(b.data) }

type testProcess struct {
	cmd    *exec.Cmd
	done   chan struct{}
	output processOutput
}

func TestProcessRBACPersistenceAndDiscovery(t *testing.T) {
	if os.Getenv("AIRIM_PERMISSION_INTEGRATION") != "1" {
		t.Skip("set AIRIM_PERMISSION_INTEGRATION=1 for database-backed process tests")
	}
	ctx, cancel := context.WithTimeout(context.Background(), 150*time.Second)
	defer cancel()
	dir := t.TempDir()
	bin := filepath.Join(dir, "bin")
	if err := os.Mkdir(bin, 0700); err != nil {
		t.Fatal(err)
	}
	build := exec.CommandContext(ctx, "go", "build", "-buildvcs=false", "-o", bin+string(os.PathSeparator), "./service/metakv", "./service/nameserver", "./service/database", "./service/permission", "./cmd/permissioncheck")
	build.Dir = filepath.Join("..", "..")
	if data, err := build.CombinedOutput(); err != nil {
		t.Fatalf("build: %v %s", err, data)
	}
	ext := ""
	if runtime.GOOS == "windows" {
		ext = ".exe"
	}
	var registry []rpc.Service
	ports := map[string]int{}
	for _, name := range []string{"metakv", "nameserver", "database", "permission"} {
		listener, err := net.Listen("tcp", "127.0.0.1:0")
		if err != nil {
			t.Fatal(err)
		}
		ports[name] = listener.Addr().(*net.TCPAddr).Port
		_ = listener.Close()
		registry = append(registry, rpc.Service{Service: name, Ports: []rpc.ServicePort{{Kind: "rpc", Port: ports[name]}}})
	}
	data, err := jjs.Marshal(registry)
	if err != nil {
		t.Fatal(err)
	}
	registryPath := filepath.Join(dir, "services.json")
	if err = os.WriteFile(registryPath, data, 0600); err != nil {
		t.Fatal(err)
	}
	for key, value := range map[string]string{
		"AIRIM_SERVICES_FILE": registryPath, "AIRIM_BIND_HOST": "127.0.0.1", "AIRIM_ADVERTISE_HOST": "127.0.0.1",
		"AIRIM_NAMESERVER_HOST": "127.0.0.1", "AIRIM_METAKV_HOST": "127.0.0.1", "AIRIM_DATABASE_HOST": "127.0.0.1",
		"AIRIM_DATABASE_ADDR": "", "AIRIM_RPC_DENY_FROM_SERVICE": "", "AIRIM_LOG_LEVEL": "warn",
		"AIRIM_RPC_LOG_REQ_MAX_BYTES": "0", "AIRIM_RPC_LOG_RSP_MAX_BYTES": "0",
	} {
		t.Setenv(key, value)
	}
	var processes []*testProcess
	defer func() {
		if t.Failed() {
			for _, p := range processes {
				t.Logf("%s:\n%s", p.cmd.Path, p.output.String())
			}
		}
	}()
	start := func(name string) *testProcess {
		p := &testProcess{cmd: exec.CommandContext(ctx, filepath.Join(bin, name+ext)), done: make(chan struct{})}
		p.cmd.Env = append(os.Environ(), "AIRIM_DATA_DIR="+filepath.Join(dir, name), "AIRIM_NODE_ID="+name+"-test")
		p.cmd.Stdout, p.cmd.Stderr = &p.output, &p.output
		if err := p.cmd.Start(); err != nil {
			t.Fatal(err)
		}
		go func() { _ = p.cmd.Wait(); close(p.done) }()
		t.Cleanup(func() { _ = p.cmd.Process.Kill(); <-p.done })
		processes = append(processes, p)
		return p
	}
	wait := func(what string, check func(context.Context) bool) {
		t.Helper()
		deadline := time.Now().Add(20 * time.Second)
		for time.Now().Before(deadline) {
			poll, stop := context.WithTimeout(ctx, time.Second)
			ok := check(poll)
			stop()
			if ok {
				return
			}
			time.Sleep(30 * time.Millisecond)
		}
		t.Fatalf("timed out waiting for %s", what)
	}
	start("metakv")
	start("nameserver")
	database := start("database")
	orm := db.NewORM("")
	wait("database", func(poll context.Context) bool {
		_, err := orm.Raw(poll, "CREATE TABLE IF NOT EXISTS permission_test_probe (id INTEGER PRIMARY KEY)")
		return err == nil
	})
	process := start("permission")
	c := client.NewClient("")
	waitReady := func() {
		wait("permission readiness and discovery", func(poll context.Context) bool {
			res, err := c.GetNodeStatus(poll, &pb.NodeStatusRequest{})
			return err == nil && res.Ready
		})
	}
	waitReady()
	roles, err := c.ListRoles(ctx, &pb.ListRolesRequest{})
	if err != nil || len(roles.Roles) != 5 {
		t.Fatalf("built-in roles: %v %v", roles, err)
	}
	for _, role := range roles.Roles {
		if !role.Builtin {
			t.Fatalf("role is not built-in: %v", role)
		}
		if role.RoleId != client.RoleSuperadmin && len(role.Permissions) != 0 {
			t.Fatalf("unexpected default grants: %v", role)
		}
	}
	expectCode := func(err error, code pb.ErrorCode) {
		t.Helper()
		var remote *rpc.RemoteError
		if !errors.As(err, &remote) || remote.Source != "permission" || remote.Code != int32(code) {
			t.Fatalf("expected %s, got %v", code, err)
		}
	}
	expectAllowed := func(key, permission string, want bool) {
		t.Helper()
		allowed, err := c.Allowed(ctx, key, permission)
		if err != nil || allowed != want {
			t.Fatalf("%s %s = %v %v; want %v", key, permission, allowed, err, want)
		}
	}
	expectAllowed("user:42", "message.read", false)
	unknown, err := c.GetSubject(ctx, &pb.GetSubjectRequest{Key: "user:42"})
	if err != nil || unknown.Subject.Version != 0 || unknown.Subject.RoleId != "" {
		t.Fatalf("unknown key: %v %v", unknown, err)
	}
	role, err := c.PutRole(ctx, &pb.PutRoleRequest{RoleId: client.RoleUser, Name: "用户", ExpectedVersion: 1, Permissions: []string{"message.read", "profile.read", "message.read"}})
	if err != nil || len(role.Role.Permissions) != 2 {
		t.Fatalf("update built-in: %v %v", role, err)
	}
	bound, err := c.SetSubjectRole(ctx, &pb.SetSubjectRoleRequest{Key: "user:42", RoleId: client.RoleUser})
	if err != nil || bound.Subject.Version != 1 {
		t.Fatalf("bind: %v %v", bound, err)
	}
	expectAllowed("user:42", "message.read", true)
	expectAllowed("42", "message.read", false)
	expectAllowed("device:42", "message.read", false)
	checks, err := c.Check(ctx, &pb.CheckRequest{Key: "user:42", Permissions: []string{"message.read", "message.write"}})
	if err != nil || checks.AllAllowed || !checks.Decisions[0].Allowed || checks.Decisions[1].Allowed || checks.Decisions[0].MatchedRoleId != client.RoleUser {
		t.Fatalf("batch check: %v %v", checks, err)
	}
	expectCode(c.Require(ctx, "user:42", "message.write"), pb.ErrorCode_PERMISSION_DENIED)
	_, err = c.SetSubjectRole(ctx, &pb.SetSubjectRoleRequest{Key: "user:42", RoleId: client.RoleSuperadmin})
	expectCode(err, pb.ErrorCode_PERMISSION_VERSION_CONFLICT)
	_, err = c.PutRole(ctx, &pb.PutRoleRequest{RoleId: "custom", Name: "custom", Permissions: []string{"*"}})
	expectCode(err, pb.ErrorCode_PERMISSION_INVALID_ARGUMENT)
	_, err = c.DeleteRole(ctx, &pb.DeleteRoleRequest{RoleId: client.RoleUser, ExpectedVersion: 2})
	expectCode(err, pb.ErrorCode_PERMISSION_BUILTIN_ROLE)
	_, err = c.PutRole(ctx, &pb.PutRoleRequest{RoleId: client.RoleSuperadmin, Name: "超管", ExpectedVersion: 1})
	expectCode(err, pb.ErrorCode_PERMISSION_INVALID_ARGUMENT)
	custom, err := c.PutRole(ctx, &pb.PutRoleRequest{RoleId: "reviewer", Name: "审核员", Permissions: []string{"image.review"}})
	if err != nil {
		t.Fatal(err)
	}
	bound, err = c.SetSubjectRole(ctx, &pb.SetSubjectRoleRequest{Key: "user:42", RoleId: "reviewer", ExpectedVersion: 1})
	if err != nil || bound.Subject.RoleId != "reviewer" {
		t.Fatalf("single role replacement: %v %v", bound, err)
	}
	expectAllowed("user:42", "message.read", false)
	expectAllowed("user:42", "image.review", true)
	_, err = c.DeleteRole(ctx, &pb.DeleteRoleRequest{RoleId: "reviewer", ExpectedVersion: custom.Role.Version})
	expectCode(err, pb.ErrorCode_PERMISSION_ROLE_IN_USE)
	bound, err = c.SetSubjectRole(ctx, &pb.SetSubjectRoleRequest{Key: "user:42", ExpectedVersion: 2})
	if err != nil || bound.Subject.Version != 3 {
		t.Fatalf("revoke: %v %v", bound, err)
	}
	expectAllowed("user:42", "image.review", false)
	deleted, err := c.DeleteRole(ctx, &pb.DeleteRoleRequest{RoleId: "reviewer", ExpectedVersion: 1})
	if err != nil || !deleted.Role.Deleted || deleted.Role.Version != 2 {
		t.Fatalf("delete: %v %v", deleted, err)
	}
	_, err = c.SetSubjectRole(ctx, &pb.SetSubjectRoleRequest{Key: "service:review", RoleId: "reviewer"})
	expectCode(err, pb.ErrorCode_PERMISSION_NOT_FOUND)
	_, err = c.PutRole(ctx, &pb.PutRoleRequest{RoleId: "reviewer", Name: "stale"})
	expectCode(err, pb.ErrorCode_PERMISSION_VERSION_CONFLICT)
	_, err = c.PutRole(ctx, &pb.PutRoleRequest{RoleId: "reviewer", Name: "审核员", ExpectedVersion: 2, Permissions: []string{"image.review"}})
	if err != nil {
		t.Fatal(err)
	}
	bound, err = c.SetSubjectRole(ctx, &pb.SetSubjectRoleRequest{Key: "user:42", RoleId: client.RoleSuperadmin, ExpectedVersion: 3})
	if err != nil || bound.Subject.Version != 4 {
		t.Fatalf("superadmin bind: %v %v", bound, err)
	}
	expectAllowed("user:42", "future.permission", true)
	_, err = c.SetSubjectRole(ctx, &pb.SetSubjectRoleRequest{Key: "service:worker", RoleId: client.RoleUser})
	if err != nil {
		t.Fatal(err)
	}
	// A role edit applies immediately to already-bound subjects.
	_, err = c.PutRole(ctx, &pb.PutRoleRequest{RoleId: client.RoleUser, Name: "用户", ExpectedVersion: 2, Permissions: []string{"profile.read"}})
	if err != nil {
		t.Fatal(err)
	}
	expectAllowed("service:worker", "message.read", false)
	expectAllowed("service:worker", "profile.read", true)
	// Two writers sharing an expected version must not both win.
	var wg sync.WaitGroup
	outcomes := make(chan error, 2)
	for _, id := range []string{client.RoleOps, client.RoleAdmin} {
		wg.Add(1)
		go func(roleID string) {
			defer wg.Done()
			_, err := c.SetSubjectRole(ctx, &pb.SetSubjectRoleRequest{Key: "service:worker", RoleId: roleID, ExpectedVersion: 1})
			outcomes <- err
		}(id)
	}
	wg.Wait()
	close(outcomes)
	wins, conflicts := 0, 0
	for err := range outcomes {
		if err == nil {
			wins++
		} else {
			expectCode(err, pb.ErrorCode_PERMISSION_VERSION_CONFLICT)
			conflicts++
		}
	}
	if wins != 1 || conflicts != 1 {
		t.Fatalf("concurrent writers: %d wins, %d conflicts", wins, conflicts)
	}
	page, err := c.ListSubjects(ctx, &pb.ListSubjectsRequest{Limit: 1})
	if err != nil || len(page.Subjects) != 1 || page.NextAfterKey == "" {
		t.Fatalf("subject page: %v %v", page, err)
	}
	page2, err := c.ListSubjects(ctx, &pb.ListSubjectsRequest{Limit: 1, AfterKey: page.NextAfterKey})
	if err != nil || len(page2.Subjects) != 1 || page2.Subjects[0].Key == page.Subjects[0].Key || page2.NextAfterKey != "" {
		t.Fatalf("subject page2: %v %v", page2, err)
	}
	var listed []string
	after := ""
	for {
		page, err := c.ListRoles(ctx, &pb.ListRolesRequest{Limit: 2, AfterRoleId: after})
		if err != nil {
			t.Fatal(err)
		}
		for _, role := range page.Roles {
			listed = append(listed, role.RoleId)
		}
		after = page.NextAfterRoleId
		if after == "" {
			break
		}
	}
	if len(listed) != 6 || !slices.IsSorted(listed) {
		t.Fatalf("role pagination: %v", listed)
	}
	// Deletion and binding write separate tables. The shared policy revision
	// must prevent both from succeeding against the same old snapshot.
	for i := 0; i < 8; i++ {
		roleID, key := fmt.Sprintf("race-%d", i), fmt.Sprintf("race:%d", i)
		if _, err := c.PutRole(ctx, &pb.PutRoleRequest{RoleId: roleID, Name: "race", Permissions: []string{"test.run"}}); err != nil {
			t.Fatal(err)
		}
		startRace := make(chan struct{})
		outcomes := make(chan error, 2)
		go func() {
			<-startRace
			_, err := c.DeleteRole(ctx, &pb.DeleteRoleRequest{RoleId: roleID, ExpectedVersion: 1})
			outcomes <- err
		}()
		go func() {
			<-startRace
			_, err := c.SetSubjectRole(ctx, &pb.SetSubjectRoleRequest{Key: key, RoleId: roleID})
			outcomes <- err
		}()
		close(startRace)
		wins := 0
		for n := 0; n < 2; n++ {
			err := <-outcomes
			if err == nil {
				wins++
				continue
			}
			var remote *rpc.RemoteError
			if !errors.As(err, &remote) || remote.Source != "permission" || (remote.Code != int32(pb.ErrorCode_PERMISSION_VERSION_CONFLICT) && remote.Code != int32(pb.ErrorCode_PERMISSION_NOT_FOUND) && remote.Code != int32(pb.ErrorCode_PERMISSION_ROLE_IN_USE)) {
				t.Fatalf("delete/bind race: %v", err)
			}
		}
		if wins != 1 {
			t.Fatalf("delete and binding race had %d successful writers", wins)
		}
		bound, err := c.GetSubject(ctx, &pb.GetSubjectRequest{Key: key})
		if err != nil {
			t.Fatal(err)
		}
		if bound.Subject.RoleId != "" {
			role, err := c.GetRole(ctx, &pb.GetRoleRequest{RoleId: bound.Subject.RoleId})
			if err != nil || role.Role.Deleted {
				t.Fatalf("binding points to deleted role: %v %v", role, err)
			}
		}
	}
	jsonClient := client.NewClient("", client.WithCodec("json"))
	if allowed, err := jsonClient.Allowed(ctx, "user:42", "profile.read"); err != nil || !allowed {
		t.Fatalf("JSON codec: %v %v", allowed, err)
	}
	blocked := rpc.WithHeaders(ctx, rpc.Headers{FromService: "gateway"})
	if _, err := c.GetSubject(blocked, &pb.GetSubjectRequest{Key: "user:42"}); err == nil {
		t.Fatal("gateway was allowed")
	}
	probe := exec.CommandContext(ctx, filepath.Join(bin, "permissioncheck"+ext), "-addr", fmt.Sprintf("127.0.0.1:%d", ports["permission"]))
	if data, err := probe.CombinedOutput(); err != nil {
		t.Fatalf("readiness CLI: %v %s", err, data)
	}
	// Kill both processes to verify that policy survives database recovery.
	_ = process.cmd.Process.Kill()
	<-process.done
	_ = database.cmd.Process.Kill()
	<-database.done
	start("database")
	wait("database recovery", func(poll context.Context) bool {
		_, err := orm.Raw(poll, "CREATE TABLE IF NOT EXISTS permission_test_probe (id INTEGER PRIMARY KEY)")
		return err == nil
	})
	start("permission")
	waitReady()
	expectAllowed("user:42", "future.permission", true)
	role, err = c.GetRole(ctx, &pb.GetRoleRequest{RoleId: client.RoleUser})
	if err != nil || role.Role.Version != 3 || !slices.Equal(role.Role.Permissions, []string{"profile.read"}) {
		t.Fatalf("seed overwrote configured role: %v %v", role, err)
	}
	bound, err = c.GetSubject(ctx, &pb.GetSubjectRequest{Key: "user:42"})
	if err != nil || bound.Subject.RoleId != client.RoleSuperadmin || bound.Subject.Version != 4 {
		t.Fatalf("binding lost: %v %v", bound, err)
	}
	_ = processes[len(processes)-2].cmd.Process.Kill()
	<-processes[len(processes)-2].done
	if allowed, err := c.Allowed(ctx, "user:42", "future.permission"); err == nil || allowed {
		t.Fatalf("database failure granted: %v %v", allowed, err)
	}
}
