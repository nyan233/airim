package media

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/service/media/client/model"
	"github.com/nyan233/airim/service/media/client/pb"
)

// ThumbnailBatch is an explicit maintenance operation. It never starts the
// service, runs migrations, or queues work on the upload recovery path.
type ThumbnailBatch struct {
	ID, After string
	Limit     int
	Apply     bool
}

func (b ThumbnailBatch) Run(ctx context.Context) error {
	if b.Limit < 1 || b.Limit > 256 {
		return errors.New("limit must be between 1 and 256")
	}
	if b.ID != "" && b.After != "" {
		return errors.New("-id and -after cannot be combined")
	}
	for _, id := range []string{b.ID, b.After} {
		if id != "" && !resourceID.MatchString(id) {
			return errors.New("invalid file ID")
		}
	}
	orm, err := db.Open(ctx)
	if err != nil {
		return err
	}
	defer orm.Close()
	s := &Server{db: orm}
	if b.Apply {
		if err := s.configureStorage(); err != nil {
			return err
		}
		if s.cipher == nil || s.applyToken == "" {
			return errors.New("media storage key and upload credentials required")
		}
	}
	return s.rebuildThumbnails(ctx, b)
}

func (s *Server) rebuildThumbnails(ctx context.Context, b ThumbnailBatch) error {
	// Only replace existing public previews of ordinary image attachments.
	// Avatars and video covers have URLs copied into other records.
	limit := uint32(b.Limit)
	query := db.Query{
		Where: []db.Where{
			eq("ready", true), eq("state", "ready"), eq("purpose", "file"),
			eq("mode", int64(pb.Mode_MODE_SERVER_ENCRYPTED)),
			db.In("media_type", []string{"image/jpeg", "image/png", "image/gif", "image/webp"}),
			{Column: "size", Comparison: db.LessOrEqual, Value: int64(maxPreviewBytes)},
			{Column: "upload_id", Comparison: db.NotEqual, Value: ""},
			{Column: "thumbnail_url", Comparison: db.NotEqual, Value: ""},
			{Column: "sealed_key", Comparison: db.NotEqual, Value: ""},
			{Column: "file_sha256", Comparison: db.NotEqual, Value: ""},
		},
		Order: []db.Order{{Column: "id"}}, Limit: &limit,
	}
	if b.ID != "" {
		query.Where = append(query.Where, eq("id", b.ID))
	} else if b.After != "" {
		query.Where = append(query.Where, db.Where{Column: "id", Comparison: db.Greater, Value: b.After})
	}
	if !b.Apply {
		query.Columns = []string{"id"}
	}
	var rows []model.Asset
	if err := s.db.Select(ctx, &rows, query); err != nil {
		return err
	}
	for i := range rows {
		row := &rows[i]
		if !b.Apply {
			slog.InfoContext(ctx, "thumbnail candidate", "file_id", row.Id)
			continue
		}
		attempt, cancel := context.WithTimeout(ctx, 110*time.Second)
		updated, err := s.rebuildThumbnail(attempt, row)
		cancel()
		if err != nil {
			return fmt.Errorf("rebuild thumbnail %s: %w", row.Id, err)
		}
		slog.InfoContext(ctx, "thumbnail checked", "file_id", row.Id, "updated", updated)
	}
	slog.InfoContext(ctx, "thumbnail batch finished", "images", len(rows), "apply", b.Apply)
	return nil
}

func (s *Server) rebuildThumbnail(ctx context.Context, row *model.Asset) (bool, error) {
	grant, err := s.download(ctx, row, true)
	if err != nil {
		return false, err
	}
	// inspect verifies the original's authentication tags and saved digest.
	// A failed rebuild must never reject or delete an already verified file.
	data, err := s.inspect(ctx, row, grant.Url)
	if err != nil {
		return false, err
	}
	if len(data) == 0 {
		return false, errors.New("no image preview generated")
	}
	url, err := s.thumbnail(ctx, row, data)
	if err != nil || url == row.ThumbnailUrl {
		return false, err
	}
	changed, err := s.db.Update(ctx, row, db.Set{"thumbnail_url": url},
		eq("id", row.Id), eq("upload_id", row.UploadId), eq("ready", true), eq("state", "ready"),
		eq("file_sha256", row.FileSha256), eq("thumbnail_url", row.ThumbnailUrl))
	return changed.RowsAffected == 1, err
}
