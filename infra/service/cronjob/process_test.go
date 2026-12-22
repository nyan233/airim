package main

import (
	"bytes"
	"context"
	"errors"
	"fmt"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
	"testing"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	cron "github.com/nyan233/airim/infra/service/cronjob/client"
	"github.com/nyan233/airim/infra/service/cronjob/client/model"
	"github.com/nyan233/airim/infra/service/cronjob/client/pb"
	meta "github.com/nyan233/airim/infra/service/metakv/client"
	mp "github.com/nyan233/airim/infra/service/metakv/client/pb"
)

// Use real metakv, independent RPC listeners, and a fresh PostgreSQL schema.
// A standby accepts work before and after the scheduler process is killed.
func TestProcessTakeover(t *testing.T) {
	if os.Getenv("AIRIM_CRONJOB_INTEGRATION") != "1" {
		t.Skip("set AIRIM_CRONJOB_INTEGRATION=1 and AIRIM_TEST_POSTGRES=1")
	}
	dbtest.Isolate(t)
	ctx, cancel := context.WithTimeout(t.Context(), 150*time.Second)
	defer cancel()
	dir := t.TempDir()
	build := exec.CommandContext(ctx, "go", "build", "-buildvcs=false", "-o", dir+string(os.PathSeparator), "./service/metakv", "./service/cronjob")
	build.Dir = "../.."
	if buf, err := build.CombinedOutput(); err != nil {
		t.Fatalf("build: %v %s", err, buf)
	}
	port := func() int {
		l, e := net.Listen("tcp", "127.0.0.1:0")
		if e != nil {
			t.Fatal(e)
		}
		defer l.Close()
		return l.Addr().(*net.TCPAddr).Port
	}
	addr := func(n int) string { return fmt.Sprintf("127.0.0.1:%d", n) }
	kvPort, aPort, bPort := port(), port(), port()
	start := func(name, node string, p int) *exec.Cmd {
		t.Helper()
		file := filepath.Join(dir, node+".json")
		reg := fmt.Sprintf(`[{"service":"metakv","ports":[{"kind":"rpc","port":%d}]},{"service":"cronjob","ports":[{"kind":"rpc","port":%d}]}]`, kvPort, p)
		if e := os.WriteFile(file, []byte(reg), 0600); e != nil {
			t.Fatal(e)
		}
		path := filepath.Join(dir, name)
		if runtime.GOOS == "windows" {
			path += ".exe"
		}
		cmd := exec.CommandContext(ctx, path)
		cmd.Env = append(os.Environ(), "AIRIM_BIND_HOST=127.0.0.1", "AIRIM_SERVICES_FILE="+file, "AIRIM_NODE_ID="+node,
			"AIRIM_DATA_DIR="+filepath.Join(dir, "data"), "AIRIM_METAKV_ADDR="+addr(kvPort), "AIRIM_DISCOVERY_MODE=local",
			"AIRIM_CRONJOB_RPC_ADDRS="+addr(aPort)+","+addr(bPort), "AIRIM_RPC_DENY_FROM_SERVICE=",
			"AIRIM_RPC_LOG_REQ_MAX_BYTES=0", "AIRIM_RPC_LOG_RSP_MAX_BYTES=0", "AIRIM_LOG_LEVEL=warn")
		logs := new(bytes.Buffer)
		cmd.Stdout, cmd.Stderr = logs, logs
		if err := cmd.Start(); err != nil {
			t.Fatal(err)
		}
		t.Cleanup(func() {
			_ = cmd.Process.Kill()
			_ = cmd.Wait()
			if t.Failed() {
				t.Log(node, logs.String())
			}
		})
		return cmd
	}
	wait := func(label string, ok func() bool) {
		t.Helper()
		deadline := time.Now().Add(30 * time.Second)
		for !ok() {
			if ctx.Err() != nil || time.Now().After(deadline) {
				t.Fatalf("timeout: %s", label)
			}
			time.Sleep(100 * time.Millisecond)
		}
	}
	start("metakv", "kv", aPort)
	kv := meta.NewClient(addr(kvPort))
	owner := func(prefix string) bool {
		call, stop := context.WithTimeout(ctx, time.Second)
		defer stop()
		entry, err := kv.Get(call, &mp.GetRequest{Key: "master/v1/cronjob/scheduler"})
		return err == nil && strings.HasPrefix(string(entry.GetValue()), prefix+"/")
	}
	primary := start("cronjob", "primary", aPort)
	wait("leader election", func() bool { return owner("primary") })
	start("cronjob", "standby", bPort)
	c := cron.NewClient(addr(bPort))
	admin := rpc.WithHeaders(ctx, rpc.Headers{FromService: "admin", ReqID: "integration"})
	wait("standby", func() bool {
		call, stop := context.WithTimeout(admin, time.Second)
		defer stop()
		_, err := c.Manage(call, &pb.Request{ActorId: 7, Action: "list"})
		return err == nil
	})
	job := testJob()
	job.Enabled = false
	_, err := c.Manage(admin, &pb.Request{ActorId: 7, Action: "save", Reason: "integration", Job: job})
	if err != nil {
		t.Fatal(err)
	}
	_, err = c.Manage(admin, &pb.Request{ActorId: 7, Action: "save", Reason: "conflict", Job: job})
	var remote *rpc.RemoteError
	if !errors.As(err, &remote) || remote.Source != "cronjob" || remote.Code != int32(pb.ErrorCode_CRONJOB_VERSION_CONFLICT) {
		t.Fatalf("error mapping: %v", err)
	}
	submit := func(op string) string {
		t.Helper()
		res, e := c.Manage(admin, &pb.Request{ActorId: 7, Action: "run", OperationId: op, Reason: "integration", JobKey: job.JobKey, ExpectedVersion: 1})
		if e != nil {
			t.Fatal(e)
		}
		return res.GetRun().GetRunId()
	}
	check := func(id string) *pb.Run {
		t.Helper()
		var run *pb.Run
		wait("run "+id, func() bool {
			res, e := c.Manage(admin, &pb.Request{ActorId: 7, Action: "detail", RunId: id})
			if e != nil {
				t.Fatal(e)
			}
			r := res.Run
			if r.State == running || r.State == pending {
				return false
			}
			if r.State != succeeded || r.Succeeded != 3 || len(r.Attempts) != 3 {
				t.Fatalf("unexpected result %v", r)
			}
			run = r
			return true
		})
		return run
	}
	if r := check(submit("before")); r.Attempts[0].NodeId == r.Attempts[1].NodeId {
		t.Fatalf("shards did not reach both replicas: %v", r.Attempts)
	}
	// Move a yearly task's cursor back to its previous scheduled time in
	// this isolated schema. Exercise real automatic dispatch without sleeping
	// until the next wall-clock minute.
	annual := testJob()
	annual.JobKey, annual.CronExpr = "annual", "0 0 1 1 *"
	if _, err = c.Manage(admin, &pb.Request{ActorId: 7, Action: "save", Reason: "integration", Job: annual}); err != nil {
		t.Fatal(err)
	}
	orm, err := db.Open(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer orm.Close()
	at := time.Date(time.Now().UTC().Year(), 1, 1, 0, 0, 0, 0, time.UTC).UnixMilli()
	if _, err = orm.Update(ctx, &model.Job{}, db.Set{"next_run_at_ms": at}, eq("job_key", annual.JobKey)); err != nil {
		t.Fatal(err)
	}
	history := func() []*pb.Run {
		t.Helper()
		out, e := c.Manage(admin, &pb.Request{ActorId: 7, Action: "runs", Trigger: "scheduled", JobKey: annual.JobKey})
		if e != nil {
			t.Fatal(e)
		}
		return out.Runs
	}
	wait("scheduled run", func() bool { return len(history()) > 0 })
	scheduled := check(history()[0].RunId)
	if scheduled.ScheduledAtMs != at || scheduled.StartedAtMs == 0 || scheduled.FinishedAtMs < scheduled.StartedAtMs {
		t.Fatal("incorrect plan or execution times", scheduled)
	}
	if err = primary.Process.Kill(); err != nil {
		t.Fatal(err)
	}
	id := submit("after")
	wait("takeover", func() bool { return owner("standby") })
	after := check(id)
	if len(history()) != 1 || after.Attempts[0].Term <= scheduled.Attempts[0].Term || after.Attempts[0].NodeId != "standby" {
		t.Fatal("duplicate schedule or wrong leader after takeover", after)
	}
}
