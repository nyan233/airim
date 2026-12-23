package main

import (
	"context"
	"errors"
	"fmt"

	db "github.com/nyan233/airim/infra/database"
	mq "github.com/nyan233/airim/infra/service/mq/client"
	json "github.com/nyan233/jjs-go"
)

// Keep only metadata in PostgreSQL. The bounded part manifest and revision
// are updated atomically. All S3 and broker calls happen outside transactions.
type manifest struct {
	LastWrite                                                   int32
	ID, Request, Scope, Purpose, Target, Bucket, Key, MediaType string
	Version                                                     uint64
	Expected, Uploaded, Created, Deadline, NextCheck            int64
	PartSize                                                    int64
	State, Multipart, Download, Digest                          string
	Parts                                                       []receipt
	Pending                                                     *receipt
	Cleanup                                                     bool
	Revision                                                    int64
}

type receipt struct {
	Number         int32
	Size, Received int64
	Digest, ETag   string
}

type position struct {
	At int64
	ID string
}

type repository interface {
	create(context.Context, *manifest) error
	find(context.Context, string, string) (*manifest, error)
	save(context.Context, *manifest, string) error
	due(context.Context, bool, int64, position) ([]position, error)
}

type postgres struct {
	db   *db.ORM
	bus  mq.TopicPublisher
	wake mq.OutboxWake
}

func newPostgres(orm *db.ORM, bus mq.TopicPublisher) postgres {
	return postgres{db: orm, bus: bus, wake: make(mq.OutboxWake, 1)}
}

func (p postgres) init(ctx context.Context) error {
	return p.db.Migrate(ctx,
		`CREATE TABLE IF NOT EXISTS storage_uploads (
 upload_id TEXT PRIMARY KEY, operation TEXT UNIQUE NOT NULL, revision BIGINT NOT NULL,
 status TEXT NOT NULL, upload_deadline BIGINT NOT NULL, uploaded_bytes BIGINT NOT NULL,
 expected_bytes BIGINT NOT NULL, next_check_at BIGINT NOT NULL, manifest TEXT NOT NULL)`,
		`CREATE INDEX IF NOT EXISTS storage_incomplete ON storage_uploads(upload_deadline,upload_id)
 WHERE status='uploading' AND uploaded_bytes<expected_bytes`,
		`CREATE INDEX IF NOT EXISTS storage_retry ON storage_uploads(next_check_at,upload_id) WHERE next_check_at>0`,
		`CREATE TABLE IF NOT EXISTS storage_upload_outbox (event_id TEXT PRIMARY KEY,upload_id TEXT NOT NULL, kind TEXT NOT NULL, created_at BIGINT NOT NULL)`)
}
func (p postgres) create(ctx context.Context, m *manifest) error {
	b, e := json.Marshal(m)
	if e != nil {
		return e
	}
	_, e = p.db.Raw(ctx, `INSERT INTO storage_uploads(upload_id,operation,revision,status,upload_deadline,uploaded_bytes,expected_bytes,next_check_at,manifest)
 VALUES(?,?,0,'uploading',?,0,?,0,?) ON CONFLICT (operation) DO NOTHING`, m.ID, m.Scope+"/"+m.Request, m.Deadline, m.Expected, string(b))
	return e
}
func (p postgres) find(ctx context.Context, id, op string) (*manifest, error) {
	q := "SELECT manifest FROM storage_uploads WHERE upload_id=?"
	if op != "" {
		q = "SELECT manifest FROM storage_uploads WHERE operation=?"
		id = op
	}
	res, e := p.db.QueryRaw(ctx, q, id)
	if e != nil || len(res.Rows) == 0 {
		return nil, e
	}
	var m manifest
	if e = json.Unmarshal([]byte(res.Rows[0].Values[0].GetTextValue()), &m); e != nil {
		return nil, e
	}
	return &m, nil
}

var errChanged = errors.New("upload changed")

func (p postgres) save(ctx context.Context, m *manifest, event string) error {
	next := *m
	next.Revision++
	b, e := json.Marshal(&next)
	if e != nil {
		return e
	}
	q := `UPDATE storage_uploads SET revision=revision+1,status=?,uploaded_bytes=?,next_check_at=?,manifest=? WHERE upload_id=? AND revision=?`
	r, e := p.db.Raw(ctx, q, m.State, m.Uploaded, m.NextCheck, string(b), m.ID, m.Revision)
	if e != nil {
		return e
	}
	if r.RowsAffected != 1 {
		return errChanged
	}
	m.Revision = next.Revision
	if event != "" && m.Scope == "im" && m.Purpose != "thumbnail" {
		p.sendUpload(ctx, uploadEvent(event+"-"+m.ID, m.ID, event, m.Created))
	}
	return nil
}
func (p postgres) due(ctx context.Context, expired bool, now int64, cursor position) ([]position, error) {
	filter, col := "next_check_at>0", "next_check_at"
	if expired {
		filter, col = "status='uploading' AND uploaded_bytes<expected_bytes", "upload_deadline"
	}
	q := fmt.Sprintf(`SELECT %s,upload_id FROM storage_uploads
 WHERE %s AND %s<=? AND (%s,upload_id)>(?,?) ORDER BY %s,upload_id LIMIT 100`, col, filter, col, col, col)
	rows, e := p.db.QueryRaw(ctx, q, now, cursor.At, cursor.ID)
	if e != nil {
		return nil, e
	}
	var ids []position
	for _, r := range rows.Rows {
		ids = append(ids, position{r.Values[0].GetIntegerValue(), r.Values[1].GetTextValue()})
	}
	return ids, nil
}
