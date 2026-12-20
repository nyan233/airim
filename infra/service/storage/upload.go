package main

import (
	"context"
	"crypto/rand"
	"encoding/base64"
	"errors"
	"io"
	"slices"
	"time"

	"github.com/nyan233/airim/infra/filetransfer"
)

var errExpired = errors.New("expired upload")
var errLength = errors.New("unexpected stored length")

// Reserve each write before touching the origin. A lost reply leaves a durable
// pending receipt. Its timestamp records receipt of the last byte at ingress.
func (s *Server) write(ctx context.Context, m *manifest, no int32, data []byte, received int64) error {
	if received >= m.Deadline {
		return errExpired
	}
	if m.State != "uploading" || m.Pending != nil || m.receipt(no) != nil {
		return errChanged
	}
	if int64(len(data)) != m.length(no) {
		return errLength
	}
	o, e := s.backend(m)
	if e != nil {
		return e
	}
	m.LastWrite = no
	m.Pending = &receipt{Number: no, Received: received, Size: int64(len(data)), Digest: digest(data)}
	m.NextCheck = s.now().Add(2 * time.Minute).Unix()
	if e = s.repo.save(ctx, m, ""); e != nil {
		return e
	}
	if m.count() == 1 || m.staged() {
		e = o.put(ctx, m.partKey(no), data, m.MediaType)
	} else {
		if m.Multipart == "" {
			m.Multipart, e = o.start(ctx, m.Key, m.MediaType)
			if e != nil {
				return e
			}
			if e = s.repo.save(ctx, m, ""); e != nil {
				_ = o.abort(ctx, m.Key, m.Multipart)
				return e
			}
		}
		m.Pending.ETag, e = o.part(ctx, m.Key, m.Multipart, no, data)
	}
	if e != nil {
		return e
	}
	return s.accept(ctx, m)
}

func (s *Server) accept(ctx context.Context, m *manifest) error {
	p := m.Pending
	if p == nil || p.Size != m.length(p.Number) || p.Received >= m.Deadline || m.receipt(p.Number) != nil {
		return errChanged
	}
	m.Parts = append(m.Parts, *p)
	m.Uploaded += p.Size
	m.Pending = nil
	m.NextCheck = 0
	if m.Uploaded == m.Expected && len(m.Parts) == int(m.count()) {
		slices.SortFunc(m.Parts, func(a, b receipt) int { return int(a.Number - b.Number) })
		m.State = "assembling"
		m.NextCheck = s.now().Unix()
	}
	if err := s.repo.save(ctx, m, ""); err != nil {
		return err
	}
	s.uploadBytes.Add(uint64(p.Size))
	if m.State == "assembling" {
		return s.advance(ctx, m)
	}
	return nil
}

func (s *Server) recoverWrite(ctx context.Context, m *manifest, o origin) error {
	p := m.Pending
	if p == nil {
		return nil
	}
	if m.staged() || m.count() == 1 {
		n, e := o.head(ctx, m.partKey(p.Number))
		if e == nil {
			if n != p.Size {
				return errLength
			}
			r, e := o.get(ctx, m.partKey(p.Number), "")
			if e != nil {
				return e
			}
			defer r.Close()
			data, e := io.ReadAll(io.LimitReader(r, p.Size+1))
			if e != nil {
				return e
			}
			if digest(data) != p.Digest {
				return errLength
			}
			return s.accept(ctx, m)
		}
		if !errors.Is(e, absent) {
			return e
		}
	} else if m.Multipart != "" {
		parts, e := o.list(ctx, m.Key, m.Multipart)
		if e != nil {
			return e
		}
		for _, part := range parts {
			if part.Number == p.Number {
				if p.Size != part.Size || part.ETag == "" {
					return errLength
				}
				p.ETag = part.ETag
				return s.accept(ctx, m)
			}
		}
	}
	m.Pending = nil
	m.NextCheck = 0
	if s.now().Unix() >= m.Deadline {
		return s.expire(ctx, m)
	}
	return s.repo.save(ctx, m, "")
}

// Legacy RPC frames are smaller than S3's minimum non-final part size.
// Consolidate temporary encrypted objects in at most one 6 MiB buffer.
func (s *Server) combine(ctx context.Context, o origin, m *manifest) error {
	var data []byte
	var combined []receipt
	for i, p := range m.Parts {
		r, e := o.get(ctx, m.partKey(p.Number), "")
		if e != nil {
			return e
		}
		b, e := io.ReadAll(io.LimitReader(r, p.Size+1))
		r.Close()
		if e != nil {
			return e
		}
		if int64(len(b)) != p.Size || digest(b) != p.Digest {
			return errLength
		}
		data = append(data, b...)
		if len(data) < partSize && i+1 < len(m.Parts) {
			continue
		}
		if m.Expected <= partSize {
			return o.put(ctx, m.Key, data, m.MediaType)
		}
		n := int32(len(combined) + 1)
		tag, e := o.part(ctx, m.Key, m.Multipart, n, data)
		if e != nil {
			return e
		}
		combined = append(combined, receipt{Number: n, ETag: tag})
		data = nil
	}
	return o.finish(ctx, m.Key, m.Multipart, combined)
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
	if m.Pending != nil {
		return s.recoverWrite(ctx, m, o)
	}
	if m.State == "uploading" && m.Deadline <= now.Unix() {
		return s.expire(ctx, m)
	}
	if m.State != "assembling" || m.Uploaded != m.Expected {
		return errChanged
	}
	n, e := o.head(ctx, m.Key)
	if errors.Is(e, absent) && m.count() > 1 {
		if m.staged() {
			if m.Expected > partSize && m.Multipart == "" {
				m.Multipart, e = o.start(ctx, m.Key, m.MediaType)
				if e != nil {
					return e
				}
				if e = s.repo.save(ctx, m, ""); e != nil {
					_ = o.abort(ctx, m.Key, m.Multipart)
					return e
				}
			}
			e = s.combine(ctx, o, m)
		} else {
			e = o.finish(ctx, m.Key, m.Multipart, m.Parts)
		}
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
	m.State = "confirmed"
	if m.private() {
		var raw [32]byte
		rand.Read(raw[:])
		key := []byte(base64.RawURLEncoding.EncodeToString(raw[:]))
		m.Download = filetransfer.Seal(s.envelope, "download/"+m.ID, key)
		m.Digest = digest(key)
	}
	m.NextCheck = 0
	if m.staged() {
		m.Cleanup = true
		m.NextCheck = s.now().Unix()
	}
	return s.recordTransition(ctx, m, "storage.uploaded", "confirmed")
}
func (s *Server) expire(ctx context.Context, m *manifest) error {
	if m.State != "uploading" || m.Pending != nil || m.Uploaded >= m.Expected || m.Deadline > s.now().Unix() {
		return errChanged
	}
	m.State = "expired"
	// A reservation that never received any data has nothing to remove.
	m.Cleanup = m.LastWrite != 0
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
	if m.staged() {
		if m.LastWrite != 0 && m.receipt(m.LastWrite) == nil {
			if err := o.remove(ctx, m.partKey(m.LastWrite)); err != nil {
				return err
			}
		}
		for _, p := range m.Parts {
			if e := o.remove(ctx, m.partKey(p.Number)); e != nil {
				return e
			}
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
