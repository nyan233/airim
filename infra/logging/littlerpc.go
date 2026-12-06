package logging

import (
	"context"
	"fmt"
	"log/slog"
)

// LittlerpcLogger adapts littlerpc's formatting logger interface to slog. The
// interface carries only formatted strings, so these records have the message
// text and module=littlerpc, without structured fields.
type LittlerpcLogger struct{}

// NewLittlerpcLogger returns an adapter suitable for littlerpc's
// server.WithLogger / client.WithCustomLogger options.
func NewLittlerpcLogger() LittlerpcLogger {
	return LittlerpcLogger{}
}

func (LittlerpcLogger) Debug(format string, v ...any) {
	littlerpcLog(slog.LevelDebug, format, v...)
}

func (LittlerpcLogger) Info(format string, v ...any) {
	littlerpcLog(slog.LevelInfo, format, v...)
}

func (LittlerpcLogger) Warn(format string, v ...any) {
	littlerpcLog(slog.LevelWarn, format, v...)
}

func (LittlerpcLogger) Error(format string, v ...any) {
	littlerpcLog(slog.LevelError, format, v...)
}

// Panic keeps littlerpc's "panic" severity but does not panic: bilog, the
// default implementation, only writes a record for this method.
func (LittlerpcLogger) Panic(format string, v ...any) {
	littlerpcLog(slog.LevelError, format, v...)
}

func littlerpcLog(level slog.Level, format string, v ...any) {
	slog.Default().Log(context.Background(), level, fmt.Sprintf(format, v...), "module", "littlerpc")
}
