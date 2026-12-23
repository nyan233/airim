package main

import (
	"context"
	"errors"
	"sort"
	"strings"
	"time"

	"github.com/nyan233/airim/infra/service/storage/client/pb"
)

var errLength = errors.New("unexpected stored length")

func sameETag(a, b string) bool { return strings.Trim(a, "\"") == strings.Trim(b, "\"") && b != "" }

// S3 is authoritative even if a PUT completed after the caller lost its reply.
func loadParts(ctx context.Context, o origin, m *manifest) error {
	parts, e := o.list(ctx, m.Key, m.Multipart)
	if e != nil {
		return e
	}
	sort.Slice(parts, func(i, j int) bool { return parts[i].Number < parts[j].Number })
	m.Uploaded = 0
	m.Parts = nil
	var prev int32
	for _, p := range parts {
		if p.Number <= prev || p.Number > m.count() || p.Size != m.length(p.Number) || p.ETag == "" {
			return reject(pb.ErrorCode_STORAGE_CONFLICT, "invalid multipart receipt")
		}
		prev = p.Number
		m.Uploaded += p.Size
	}
	m.Parts = parts
	return nil
}

func (s *Server) advance(ctx context.Context, m *manifest) error {
	o, e := s.backend(m)
	if e != nil {
		return e
	}
	now := s.now()
	if m.NextCheck > now.Unix() {
		return nil
	}
	// A revision check gives one replica a bounded lease. A crashed claimant
	// cannot block a later confirmation or overwrite the winner.
	m.NextCheck = now.Add(2 * time.Minute).Unix()
	if e = s.repo.save(ctx, m, ""); e != nil {
		return e
	}
	if m.Cleanup {
		return s.cleanup(ctx, m, o)
	}

	if m.State == "uploading" && m.Deadline <= now.Unix() {
		return s.expire(ctx, m)
	}
	if m.State != "assembling" || m.Uploaded != m.Expected {
		return errChanged
	}
	n, e := o.head(ctx, m.Key)
	if errors.Is(e, absent) {
		e = o.finish(ctx, m.Key, m.Multipart, m.Parts)
		if e != nil {
			return e
		}
		n, e = o.head(ctx, m.Key)
	}
	if e != nil {
		return e
	}
	if n != m.Expected {
		return errLength
	}
	if !m.private() {
		if e = o.publish(ctx, m); e != nil {
			return e
		}
	}
	m.State = "confirmed"
	m.NextCheck = 0
	return s.recordTransition(ctx, m, "storage.uploaded", "confirmed")
}
func (s *Server) expire(ctx context.Context, m *manifest) error {
	if m.State != "uploading" || m.Uploaded >= m.Expected || m.Deadline > s.now().Unix() {
		return errChanged
	}
	m.State = "expired"
	m.Cleanup = m.Multipart != ""
	m.NextCheck = 0
	if m.Cleanup {
		m.NextCheck = s.now().Unix()
	}
	return s.recordTransition(ctx, m, "storage.upload_expired", "expired")
}
func (s *Server) cleanup(ctx context.Context, m *manifest, o origin) error {
	if m.State == "expired" || m.State == "deleted" {
		if m.Multipart != "" && m.State == "expired" {
			if e := o.abort(ctx, m.Key, m.Multipart); e != nil {
				return e
			}
			if parts, e := o.list(ctx, m.Key, m.Multipart); !errors.Is(e, absent) && (e != nil || len(parts) > 0) {
				return errors.New("multipart cleanup pending")
			}
		}
		if e := o.remove(ctx, m.Key); e != nil {
			return e
		}
	}
	if m.State == "deleted" && !m.private() {
		if e := o.unpublish(ctx, m); e != nil {
			return e
		}
	}
	m.Cleanup = false
	m.NextCheck = 0
	return s.recordTransition(ctx, m, "", "cleaned")
}

func (s *Server) recordTransition(ctx context.Context, m *manifest, notification, event string) error {
	if err := s.repo.save(ctx, m, notification); err != nil {
		return err
	}
	s.stats.transitions.WithLabelValues(m.Scope, event).Inc()
	return nil
}
