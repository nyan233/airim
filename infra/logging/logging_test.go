package logging

import (
	"bufio"
	"bytes"
	"context"
	"encoding/json"
	"log/slog"
	"strings"
	"sync"
	"testing"
	"time"

	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
)

func decodeLines(t *testing.T, data []byte) []map[string]any {
	t.Helper()
	var records []map[string]any
	scanner := bufio.NewScanner(bytes.NewReader(data))
	scanner.Buffer(make([]byte, 0, 64*1024), 4*1024*1024)
	for scanner.Scan() {
		line := scanner.Bytes()
		if len(line) == 0 {
			continue
		}
		var record map[string]any
		if err := json.Unmarshal(line, &record); err != nil {
			t.Fatalf("line %q is not JSON: %v", line, err)
		}
		records = append(records, record)
	}
	if err := scanner.Err(); err != nil {
		t.Fatal(err)
	}
	return records
}

func TestHandlerWritesStableJSONFields(t *testing.T) {
	var buf bytes.Buffer
	logger := New(&buf, slog.LevelDebug).With(
		slog.String("service", "gateway"),
		slog.String("env", "dev"),
		slog.String("instance", "gateway:8080"),
	)
	logger.Info("hello", "answer", 42, "ok", true)

	records := decodeLines(t, buf.Bytes())
	if len(records) != 1 {
		t.Fatalf("got %d records, want 1", len(records))
	}
	record := records[0]
	if record["msg"] != "hello" || record["level"] != "info" || record["service"] != "gateway" {
		t.Fatalf("unexpected record: %#v", record)
	}
	if record["answer"] != float64(42) || record["ok"] != true {
		t.Fatalf("unexpected attribute values: %#v", record)
	}
	created, ok := record["time"].(string)
	if !ok || !strings.HasSuffix(created, "Z") {
		t.Fatalf("time field %q is not UTC RFC3339", record["time"])
	}
	if _, err := time.Parse(time.RFC3339Nano, created); err != nil {
		t.Fatalf("time field %q is not RFC3339Nano: %v", created, err)
	}
}

func TestHandlerLevelsAreLowercaseAndFiltered(t *testing.T) {
	var buf bytes.Buffer
	logger := New(&buf, slog.LevelWarn)
	logger.Debug("debug")
	logger.Info("info")
	logger.Warn("warn")
	logger.Error("error")

	records := decodeLines(t, buf.Bytes())
	if len(records) != 2 {
		t.Fatalf("got %d records, want 2: %s", len(records), buf.String())
	}
	if records[0]["level"] != "warn" || records[1]["level"] != "error" {
		t.Fatalf("levels = %v, %v", records[0]["level"], records[1]["level"])
	}
}

func TestHandlerAddsRequestInfo(t *testing.T) {
	var buf bytes.Buffer
	logger := New(&buf, slog.LevelInfo)
	ctx := WithRequest(context.Background(), RequestInfo{
		FromService: "gateway",
		CallFromID:  41,
		CallID:      42,
		ReqID:       "req-1",
	})
	logger.InfoContext(ctx, "rpc")

	records := decodeLines(t, buf.Bytes())
	if len(records) != 1 {
		t.Fatalf("got %d records, want 1", len(records))
	}
	record := records[0]
	if record["from_service"] != "gateway" || record["req_id"] != "req-1" {
		t.Fatalf("missing request fields: %#v", record)
	}
	if record["call_id"] != "42" || record["call_from_id"] != "41" {
		t.Fatalf("call ids must be decimal strings: %#v", record)
	}
}

func TestWithRequestSupportsLittlerpcContext(t *testing.T) {
	var buf bytes.Buffer
	logger := New(&buf, slog.LevelInfo)
	wire := lrpcctx.NewContext(context.Background())
	WithRequest(wire, RequestInfo{FromService: "database", ReqID: "req-2", CallID: 7})
	logger.InfoContext(wire, "rpc")

	records := decodeLines(t, buf.Bytes())
	if len(records) != 1 || records[0]["from_service"] != "database" || records[0]["req_id"] != "req-2" {
		t.Fatalf("littlerpc context request info not attached: %#v", records)
	}
}

func TestHandlerRedactsSensitiveKeys(t *testing.T) {
	var buf bytes.Buffer
	logger := New(&buf, slog.LevelInfo)
	logger.Info("login",
		"password", "hunter2",
		"password_hash", "bcrypt-hash",
		"token_hash", "sha256-hash",
		"upload_url", "http://storage/uploads/secret",
		"apply_token", "token-value",
		"invitation_code", "0123456789abcdef",
		"invitationCode", "abcdef0123456789",
		"nested", slog.GroupValue(
			slog.String("Authorization", "Bearer x"),
			slog.String("safe", "visible"),
		),
	)

	records := decodeLines(t, buf.Bytes())
	if len(records) != 1 {
		t.Fatalf("got %d records, want 1", len(records))
	}
	record := records[0]
	if record["password"] != "[REDACTED]" || record["apply_token"] != "[REDACTED]" {
		t.Fatalf("top-level secrets not redacted: %#v", record)
	}
	for _, key := range []string{"password_hash", "token_hash", "upload_url", "invitation_code", "invitationCode"} {
		if record[key] != "[REDACTED]" {
			t.Fatalf("%s not redacted: %#v", key, record[key])
		}
	}
	nested, ok := record["nested"].(map[string]any)
	if !ok || nested["Authorization"] != "[REDACTED]" || nested["safe"] != "visible" {
		t.Fatalf("nested secrets not redacted: %#v", record["nested"])
	}
}

func TestHandlerSupportsGroups(t *testing.T) {
	var buf bytes.Buffer
	logger := New(&buf, slog.LevelInfo).WithGroup("http")
	logger.Info("request", "status", 200)

	records := decodeLines(t, buf.Bytes())
	if len(records) != 1 {
		t.Fatalf("got %d records, want 1", len(records))
	}
	httpFields, ok := records[0]["http"].(map[string]any)
	if !ok || httpFields["status"] != float64(200) {
		t.Fatalf("group field = %#v", records[0]["http"])
	}
}

func TestConfigureRejectsInvalidLevel(t *testing.T) {
	if err := Configure("test", "verbose"); err == nil {
		t.Fatal("Configure accepted an invalid level")
	}
}

func TestParseLevelAcceptsCaseInsensitiveNames(t *testing.T) {
	for raw, want := range map[string]slog.Level{
		"":       slog.LevelInfo,
		"debug":  slog.LevelDebug,
		"DEBUG":  slog.LevelDebug,
		"Info":   slog.LevelInfo,
		"warn":   slog.LevelWarn,
		"ERROR":  slog.LevelError,
		"info+1": slog.LevelInfo + 1,
	} {
		got, err := parseLevel(raw)
		if err != nil {
			t.Fatalf("parseLevel(%q): %v", raw, err)
		}
		if got != want {
			t.Fatalf("parseLevel(%q) = %v, want %v", raw, got, want)
		}
	}
}

func TestHandlerConcurrentWritesStayOneLinePerRecord(t *testing.T) {
	var buf bytes.Buffer
	logger := New(&buf, slog.LevelInfo)
	var wg sync.WaitGroup
	for range 32 {
		wg.Add(1)
		go func() {
			defer wg.Done()
			for range 16 {
				logger.Info("concurrent", "key", "value")
			}
		}()
	}
	wg.Wait()

	records := decodeLines(t, buf.Bytes())
	if len(records) != 32*16 {
		t.Fatalf("got %d records, want %d", len(records), 32*16)
	}
}
