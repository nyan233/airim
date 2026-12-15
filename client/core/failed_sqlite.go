//go:build cgo

package core

import (
	"database/sql"
	"errors"
	"fmt"
	"os"

	_ "github.com/mattn/go-sqlite3"
	clientpb "github.com/nyan233/airim/client/pb"
	messagepb "github.com/nyan233/airim/service/message/client/pb"
	"google.golang.org/protobuf/proto"
)

// The database is opened only for a failed send, manual retry or restore.
// No session credentials or device keys belong in this file.
func (s *fileStore) failedDB(create bool) (*sql.DB, error) {
	path := s.path + ".sqlite"
	if create {
		f, err := os.OpenFile(path, os.O_CREATE|os.O_RDWR, 0600)
		if err != nil {
			return nil, err
		}
		if err := f.Close(); err != nil {
			return nil, err
		}
	} else if _, err := os.Stat(path); err != nil {
		if errors.Is(err, os.ErrNotExist) {
			return nil, nil
		}
		return nil, err
	}
	db, err := sql.Open("sqlite3", path)
	if err != nil {
		return nil, err
	}
	db.SetMaxOpenConns(1)
	_, err = db.Exec(`CREATE TABLE IF NOT EXISTS failed_messages (
        gateway TEXT NOT NULL, owner_id INTEGER NOT NULL,
        peer_id INTEGER NOT NULL, group_id TEXT NOT NULL, client_msg_id TEXT NOT NULL,
        created_at_ms INTEGER NOT NULL, kind INTEGER NOT NULL, content BLOB NOT NULL,
        error_source TEXT NOT NULL, error_code INTEGER NOT NULL, error_message TEXT NOT NULL,
        blocked_by_me INTEGER NOT NULL,
        PRIMARY KEY (gateway, owner_id, peer_id, group_id, client_msg_id)
    )`)
	if err != nil {
		db.Close()
		return nil, err
	}
	return db, nil
}

func (s *fileStore) loadFailed(gateway string, owner int64) ([]*clientpb.FailedSend, error) {
	db, err := s.failedDB(false)
	if err != nil || db == nil {
		return nil, err
	}
	defer db.Close()
	rows, err := db.Query(`SELECT peer_id, group_id, client_msg_id, created_at_ms, kind, content,
        error_source, error_code, error_message, blocked_by_me FROM failed_messages
        WHERE gateway = ? AND owner_id = ? ORDER BY created_at_ms, rowid`, gateway, owner)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var result []*clientpb.FailedSend
	for rows.Next() {
		p := &clientpb.PendingSend{Content: &messagepb.MessageContent{}}
		status := &clientpb.ServiceError{}
		f := &clientpb.FailedSend{Send: p, Error: status}
		var content []byte
		if err := rows.Scan(&p.PeerId, &p.GroupId, &p.ClientMsgId, &f.CreatedAtMs, &p.Kind, &content,
			&status.Source, &status.Code, &status.Message, &f.BlockedByMe); err != nil {
			return nil, err
		}
		if err := proto.Unmarshal(content, p.Content); err != nil {
			return nil, fmt.Errorf("decode failed message: %w", err)
		}
		result = append(result, f)
	}
	return result, rows.Err()
}

func (s *fileStore) putFailed(gateway string, owner int64, f *clientpb.FailedSend) error {
	p := f.Send
	content, err := proto.Marshal(p.Content)
	if err != nil {
		return err
	}
	db, err := s.failedDB(true)
	if err != nil {
		return err
	}
	defer db.Close()
	_, err = db.Exec(`INSERT INTO failed_messages
        (gateway, owner_id, peer_id, group_id, client_msg_id, created_at_ms, kind, content,
         error_source, error_code, error_message, blocked_by_me)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(gateway, owner_id, peer_id, group_id, client_msg_id)
        DO UPDATE SET error_source=excluded.error_source, error_code=excluded.error_code,
        error_message=excluded.error_message, blocked_by_me=excluded.blocked_by_me`,
		gateway, owner, p.PeerId, p.GroupId, p.ClientMsgId, f.CreatedAtMs, p.Kind, content,
		f.Error.Source, f.Error.Code, f.Error.Message, f.BlockedByMe)
	return err
}

func (s *fileStore) removeFailed(gateway string, owner int64, p *clientpb.PendingSend) error {
	db, err := s.failedDB(false)
	if err != nil || db == nil {
		return err
	}
	defer db.Close()
	_, err = db.Exec(`DELETE FROM failed_messages WHERE gateway=? AND owner_id=? AND peer_id=?
        AND group_id=? AND client_msg_id=?`, gateway, owner, p.PeerId, p.GroupId, p.ClientMsgId)
	return err
}
