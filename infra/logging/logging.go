// Package logging provides the process-wide structured logger for airim
// services. Every record is written to stdout as a single newline-delimited
// JSON object with a stable field set, so Docker and Vector can collect it
// without parsing application-specific formats.
package logging

import (
	"context"
	"fmt"
	"io"
	"log/slog"
	"os"
	"slices"
	"strconv"
	"strings"
	"sync"
	"time"

	jjs "github.com/nyan233/jjs-go"
)

// RequestInfo mirrors the RPC common headers. The handler appends these fields
// to every record logged with a context that carries them.
type RequestInfo struct {
	FromService string
	CallFromID  uint64
	CallID      uint64
	ReqID       string
}

type requestKey struct{}

type setValueContext interface {
	SetValue(key, value any)
}

// WithRequest attaches RPC request metadata to ctx. littlerpc contexts store
// values in their own storage, so they are filled in place; ordinary contexts
// are wrapped with context.WithValue.
func WithRequest(ctx context.Context, info RequestInfo) context.Context {
	if setter, ok := ctx.(setValueContext); ok {
		setter.SetValue(requestKey{}, info)
		return ctx
	}
	return context.WithValue(ctx, requestKey{}, info)
}

func requestFromContext(ctx context.Context) (RequestInfo, bool) {
	info, ok := ctx.Value(requestKey{}).(RequestInfo)
	return info, ok
}

// Configure installs the process logger writing JSON to stdout. An empty level
// selects info. The environment name defaults to dev; the instance name comes
// from AIRIM_NODE_ID, falling back to the host name.
func Configure(service, level string) error {
	threshold, err := parseLevel(level)
	if err != nil {
		return err
	}
	host, err := os.Hostname()
	if err != nil {
		return fmt.Errorf("get hostname for logging: %w", err)
	}
	environment := os.Getenv("AIRIM_ENV")
	if environment == "" {
		environment = "dev"
	}
	instance := os.Getenv("AIRIM_NODE_ID")
	if instance == "" {
		instance = host
	}
	slog.SetDefault(New(os.Stdout, threshold).With(
		slog.String("service", service),
		slog.String("env", environment),
		slog.String("instance", instance),
	))
	return nil
}

// New builds a logger that writes one JSON line per record to w.
func New(w io.Writer, level slog.Level) *slog.Logger {
	return slog.New(&handler{out: &output{w: w}, level: level})
}

func parseLevel(raw string) (slog.Level, error) {
	if raw == "" {
		return slog.LevelInfo, nil
	}
	var level slog.Level
	if err := level.UnmarshalText([]byte(raw)); err != nil {
		return 0, fmt.Errorf("invalid AIRIM_LOG_LEVEL %q: %w", raw, err)
	}
	return level, nil
}

type output struct {
	mu sync.Mutex
	w  io.Writer
}

type handler struct {
	out    *output
	level  slog.Level
	attrs  []slog.Attr
	groups []string
}

func (h *handler) Enabled(_ context.Context, level slog.Level) bool {
	return level >= h.level
}

func (h *handler) Handle(ctx context.Context, record slog.Record) error {
	fields := make(map[string]any, 16)
	for _, attr := range h.attrs {
		addAttr(fields, attr)
	}
	target := fields
	for _, group := range h.groups {
		nested, _ := target[group].(map[string]any)
		if nested == nil {
			nested = make(map[string]any, 4)
			target[group] = nested
		}
		target = nested
	}
	record.Attrs(func(attr slog.Attr) bool {
		addAttr(target, attr)
		return true
	})
	if info, ok := requestFromContext(ctx); ok {
		addRequestInfo(fields, info)
	}
	fields["time"] = record.Time.UTC().Format(time.RFC3339Nano)
	fields["level"] = strings.ToLower(record.Level.String())
	fields["msg"] = record.Message

	data, err := jjs.Marshal(fields)
	if err != nil {
		// The record must still produce one JSON line; fall back to a minimal
		// record so a single unencodable attribute cannot drop the log line.
		data, _ = jjs.Marshal(map[string]any{
			"time":  fields["time"],
			"level": "error",
			"msg":   "log record could not be encoded",
			"error": err.Error(),
		})
	}
	data = append(data, '\n')
	h.out.mu.Lock()
	defer h.out.mu.Unlock()
	n, err := h.out.w.Write(data)
	if err == nil && n != len(data) {
		err = io.ErrShortWrite
	}
	return err
}

func (h *handler) WithAttrs(attrs []slog.Attr) slog.Handler {
	if len(attrs) == 0 {
		return h
	}
	clone := *h
	if len(h.groups) > 0 {
		attrs = slices.Clone(attrs)
		for i := len(h.groups) - 1; i >= 0; i-- {
			attrs = []slog.Attr{{Key: h.groups[i], Value: slog.GroupValue(attrs...)}}
		}
	}
	clone.attrs = append(slices.Clone(h.attrs), attrs...)
	return &clone
}

func (h *handler) WithGroup(name string) slog.Handler {
	if name == "" {
		return h
	}
	clone := *h
	clone.groups = append(slices.Clone(h.groups), name)
	return &clone
}

func addRequestInfo(fields map[string]any, info RequestInfo) {
	if info.FromService != "" {
		fields["from_service"] = info.FromService
	}
	if info.ReqID != "" {
		fields["req_id"] = info.ReqID
	}
	if info.CallID != 0 {
		fields["call_id"] = strconv.FormatUint(info.CallID, 10)
		fields["call_from_id"] = strconv.FormatUint(info.CallFromID, 10)
	}
}

func addAttr(fields map[string]any, attr slog.Attr) {
	attr.Value = attr.Value.Resolve()
	if attr.Equal(slog.Attr{}) {
		return
	}
	if attr.Value.Kind() == slog.KindGroup {
		children := attr.Value.Group()
		if len(children) == 0 {
			return
		}
		nested := make(map[string]any, len(children))
		for _, child := range children {
			addAttr(nested, child)
		}
		if attr.Key == "" {
			for key, value := range nested {
				fields[key] = value
			}
			return
		}
		fields[attr.Key] = nested
		return
	}
	if sensitiveKey(attr.Key) {
		fields[attr.Key] = "[REDACTED]"
		return
	}
	fields[attr.Key] = normalizeValue(attr.Value.Any())
}

func normalizeValue(value any) any {
	switch v := value.(type) {
	case error:
		return v.Error()
	case time.Time:
		return v.UTC().Format(time.RFC3339Nano)
	case time.Duration:
		return v.String()
	case nil, string, bool,
		int, int8, int16, int32, int64,
		uint, uint8, uint16, uint32, uint64,
		float32, float64:
		return v
	default:
		return fmt.Sprint(v)
	}
}

var redactedKeys = map[string]struct{}{
	"authorization":     {},
	"cookie":            {},
	"set-cookie":        {},
	"proof":             {},
	"password":          {},
	"passwd":            {},
	"password_hash":     {},
	"device_key":        {},
	"devicekey":         {},
	"invitation_code":   {},
	"invitationcode":    {},
	"signature":         {},
	"secret":            {},
	"token":             {},
	"token_hash":        {},
	"apply_token":       {},
	"operator_token":    {},
	"upload_url":        {},
	"api_key":           {},
	"private_key":       {},
	"client_secret":     {},
	"access_token":      {},
	"refresh_token":     {},
	"session_token":     {},
	"session_id":        {},
	"credential":        {},
	"credentials":       {},
	"connection_string": {},
}

var redactedSuffixes = []string{"_token", "_secret", "_password", "_credential", "_credentials"}

// IsSensitiveKey reports whether a field name denotes credential material that
// must not be written to logs. It is shared by the handler and by RPC payload
// snapshot redaction.
func IsSensitiveKey(key string) bool {
	normalized := strings.ToLower(strings.TrimSpace(key))
	if normalized == "" {
		return false
	}
	if _, ok := redactedKeys[normalized]; ok {
		return true
	}
	for _, suffix := range redactedSuffixes {
		if strings.HasSuffix(normalized, suffix) {
			return true
		}
	}
	return false
}

func sensitiveKey(key string) bool {
	return IsSensitiveKey(key)
}
