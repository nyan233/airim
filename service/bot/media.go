package bot

import (
	"context"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/service/bot/client/model"
	"github.com/nyan233/airim/service/bot/client/pb"
	media "github.com/nyan233/airim/service/media/client/pb"
	msg "github.com/nyan233/airim/service/message/client/pb"
	"github.com/valkey-io/valkey-go"
	"google.golang.org/protobuf/proto"
)

func (s *Server) BeginUpload(ctx context.Context, r *media.BeginUploadRequest) (*pb.UploadResponse, error) {
	b, _, err := s.program(ctx, r.SessionToken)
	if err != nil {
		return nil, err
	}
	if r.Mode == media.Mode_MODE_CLIENT_ENCRYPTED {
		return nil, invalid("bot uploads require server encrypted storage")
	}
	req := proto.CloneOf(r)
	req.SessionToken = ""
	req.Mode = media.Mode_MODE_SERVER_ENCRYPTED
	out, err := s.media.UploadAsBot(ctx, &media.BotUploadRequest{BotUserId: b.UserId, Begin: req})
	if err != nil {
		return nil, err
	}
	a := out.Asset
	id := s.scoped("or_", b.MerchantId, b.Id+"/"+a.ResourceId)
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		old, err := db.First[model.Resource](ctx, tx, eq("id", id))
		if err != nil || old != nil {
			return err
		}
		_, err = tx.Insert(ctx, &model.Resource{Id: id, BotId: b.Id, ResourceId: a.ResourceId})
		return err
	})
	if err == nil {
		err = s.indexResource(ctx, b.Id, id, a.ResourceId)
	}
	a.ResourceId = id
	return &pb.UploadResponse{Asset: a, NextChunk: out.NextChunk}, err
}

func (s *Server) resource(ctx context.Context, b *model.Bot, id string) (string, error) {
	row, err := db.First[model.Resource](ctx, s.db, eq("id", id), eq("bot_id", b.Id))
	if err != nil {
		return "", err
	}
	if row == nil {
		return "", notFound()
	}
	return row.ResourceId, s.indexResource(ctx, b.Id, id, row.ResourceId)
}

// Resource aliases are immutable and scoped to their uploading bot. Mirror
// only the identifiers so a media block needs no Bot database connection.
func (s *Server) indexResource(ctx context.Context, bot, id, resource string) error {
	return s.sessions.Do(ctx, s.sessions.B().Hset().Key(s.stateKey("media:"+bot)).FieldValue().FieldValue(id, resource).Build()).Error()
}

// Backfill existing aliases once on upgrade or after losing the Valkey
// index. This does not restore any reply token, stream or permission.
func (s *Server) indexExistingResources(ctx context.Context) error {
	done := s.stateKey("media-index-ready")
	if n, err := s.sessions.Do(ctx, s.sessions.B().Exists().Key(done).Build()).ToInt64(); err != nil || n != 0 {
		return err
	}
	var after string
	limit := uint32(256)
	for {
		var batch []model.Resource
		if err := s.db.Select(ctx, &batch, db.Query{Where: []db.Where{{Column: "id", Comparison: db.Greater, Value: after}}, Order: []db.Order{{Column: "id"}}, Limit: &limit}); err != nil {
			return err
		}
		if len(batch) == 0 {
			break
		}
		cmds := make([]valkey.Completed, 0, len(batch))
		for _, v := range batch {
			cmds = append(cmds, s.sessions.B().Hset().Key(s.stateKey("media:"+v.BotId)).FieldValue().FieldValue(v.Id, v.ResourceId).Build())
			after = v.Id
		}
		for _, r := range s.sessions.DoMulti(ctx, cmds...) {
			if err := r.Error(); err != nil {
				return err
			}
		}
	}
	return s.sessions.Do(ctx, s.sessions.B().Set().Key(done).Value("1").Build()).Error()
}

func (s *Server) streamContent(ctx context.Context, b *model.Bot, c *msg.MessageContent) (*msg.MessageContent, error) {
	if c.GetMedia() == nil {
		return c, nil
	}
	id, err := s.sessions.Do(ctx, s.sessions.B().Hget().Key(s.stateKey("media:"+b.Id)).Field(c.GetMedia().ResourceId).Build()).ToString()
	if valkey.IsValkeyNil(err) {
		return nil, notFound()
	}
	if err != nil {
		return nil, err
	}
	resolved := proto.CloneOf(c)
	resolved.GetMedia().ResourceId = id
	return resolved, nil
}

func (s *Server) UploadChunk(ctx context.Context, r *media.UploadChunkRequest) (*pb.UploadResponse, error) {
	return s.continueUpload(ctx, r.SessionToken, r.ResourceId, r)
}

func (s *Server) CompleteUpload(ctx context.Context, r *media.CompleteUploadRequest) (*pb.UploadResponse, error) {
	return s.continueUpload(ctx, r.SessionToken, r.ResourceId, nil)
}

func (s *Server) continueUpload(ctx context.Context, tok, external string, chunk *media.UploadChunkRequest) (*pb.UploadResponse, error) {
	b, _, err := s.program(ctx, tok)
	if err != nil {
		return nil, err
	}
	id, err := s.resource(ctx, b, external)
	if err != nil {
		return nil, err
	}
	req := &media.BotUploadRequest{BotUserId: b.UserId}
	if chunk == nil {
		req.Complete = &media.CompleteUploadRequest{ResourceId: id}
	} else {
		req.Chunk = &media.UploadChunkRequest{ResourceId: id, Index: chunk.Index, Data: chunk.Data}
	}
	out, err := s.media.UploadAsBot(ctx, req)
	if err != nil {
		return nil, err
	}
	out.Asset.ResourceId = external
	return &pb.UploadResponse{Asset: out.Asset, NextChunk: out.NextChunk}, nil
}

func (s *Server) resolveContent(ctx context.Context, b *model.Bot, c *msg.MessageContent) (*msg.MessageContent, error) {
	if c.GetMedia() == nil {
		return c, nil
	}
	id, err := s.resource(ctx, b, c.GetMedia().ResourceId)
	if err != nil {
		return nil, err
	}
	resolved := proto.CloneOf(c)
	resolved.GetMedia().ResourceId = id
	return resolved, nil
}
