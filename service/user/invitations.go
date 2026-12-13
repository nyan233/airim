package user

import (
	"cmp"
	"context"
	"crypto/rand"
	"encoding/hex"
	"errors"
	"fmt"
	"strings"

	db "github.com/nyan233/airim/infra/service/database/client"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
)

const invitationCodeBytes = 8

var (
	ErrInvitationCodeInvalid  = errors.New("invalid invitation code")
	ErrInvitationCodeUsed     = errors.New("invitation code already used")
	ErrInvitationCodeDisabled = errors.New("invitation code disabled")
)

func normalizeInvitationCode(raw string) (string, error) {
	code := strings.ToLower(strings.TrimSpace(raw))
	if len(code) != hex.EncodedLen(invitationCodeBytes) {
		return "", ErrInvitationCodeInvalid
	}
	var decoded [invitationCodeBytes]byte
	if _, err := hex.Decode(decoded[:], []byte(code)); err != nil {
		return "", ErrInvitationCodeInvalid
	}
	return code, nil
}

func availableInvitation(row *model.InvitationCode) error {
	switch {
	case row == nil:
		return ErrInvitationCodeInvalid
	case row.Disabled:
		return ErrInvitationCodeDisabled
	case row.UsedByUserId != 0:
		return ErrInvitationCodeUsed
	default:
		return nil
	}
}

// Consuming and disabling an invitation write the same record within their
// transactions. An optimistic write conflict retries the full transaction.
func updateAvailableInvitation(ctx context.Context, tx *db.Tx, code string, set db.Set) error {
	result, err := tx.Update(ctx, &model.InvitationCode{}, set,
		equals("code", code), equals("disabled", false), equals("used_by_user_id", int64(0)))
	if err != nil {
		return err
	}
	if result.RowsAffected != 1 {
		return db.ErrTransactionConflict
	}
	return nil
}

func invitationView(row *model.InvitationCode) *pb.InvitationCode {
	return &pb.InvitationCode{
		Code: row.Code, CreatedAt: row.CreatedAt, CreatedByAdminId: row.CreatedByAdminId,
		Disabled: row.Disabled, UsedByUserId: row.UsedByUserId, UsedAt: row.UsedAt, DisabledAt: row.DisabledAt,
	}
}

func (s *Server) AdminGenerateInvitationCodes(ctx context.Context, req *pb.AdminGenerateInvitationCodesRequest) (*pb.InvitationCodesResponse, error) {
	if err := requireAdmin(ctx); err != nil {
		return nil, err
	}
	count := cmp.Or(req.GetCount(), 1)
	actor := req.GetCreatedByAdminId()
	if count > 100 || actor <= 0 {
		return nil, ErrInvalidArgument
	}

	invitations, err := s.generateInvitationCodes(ctx, count, actor, randomInvitationCode)
	if err != nil {
		return nil, err
	}
	return &pb.InvitationCodesResponse{Invitations: invitations}, nil
}

func randomInvitationCode() string {
	var entropy [invitationCodeBytes]byte
	// crypto/rand.Read fills its buffer and never returns an error on Go 1.24.
	rand.Read(entropy[:])
	return hex.EncodeToString(entropy[:])
}

func (s *Server) generateInvitationCodes(ctx context.Context, count uint32, actor int64, newCode func() string) ([]*pb.InvitationCode, error) {
	invitations := make([]*pb.InvitationCode, 0, count)
	now := s.now().Unix()
	err := s.orm.Transact(ctx, false, func(tx *db.Tx) error {
		invitations = invitations[:0]
		for range count {
			row, err := insertInvitation(ctx, tx, actor, now, newCode)
			if err != nil {
				return err
			}
			invitations = append(invitations, invitationView(row))
		}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return invitations, nil
}

func insertInvitation(ctx context.Context, tx *db.Tx, actor, now int64, newCode func() string) (*model.InvitationCode, error) {
	for range 10 {
		code := newCode()
		existing, err := db.First[model.InvitationCode](ctx, tx, equals("code", code))
		if err != nil {
			return nil, err
		}
		if existing != nil {
			continue
		}
		// Inserting the primary key detects any concurrent collision outside
		// the snapshot. Transact then retries the whole batch.
		row := &model.InvitationCode{Code: code, CreatedAt: now, CreatedByAdminId: actor}
		if _, err := tx.Insert(ctx, row); err != nil {
			return nil, err
		}
		return row, nil
	}
	return nil, errors.New("generate unique invitation code: too many collisions")
}

func (s *Server) AdminListInvitationCodes(ctx context.Context, req *pb.AdminListInvitationCodesRequest) (*pb.InvitationCodesResponse, error) {
	if err := requireAdmin(ctx); err != nil {
		return nil, err
	}
	limit := cmp.Or(req.GetLimit(), 25)
	if limit > 100 {
		return nil, ErrInvalidArgument
	}
	where := make([]db.Where, 0, 4)
	if req.GetAfterCode() != "" {
		after, err := normalizeInvitationCode(req.GetAfterCode())
		if err != nil {
			return nil, fmt.Errorf("%w: invalid invitation cursor", ErrInvalidArgument)
		}
		where = append(where, db.Where{Column: "code", Comparison: db.Greater, Value: after})
	}
	if req.GetCode() != "" {
		code, err := normalizeInvitationCode(req.GetCode())
		if err != nil {
			return nil, err
		}
		where = append(where, equals("code", code))
	}
	switch req.GetState() {
	case "":
	case "available":
		where = append(where, equals("disabled", false), equals("used_by_user_id", int64(0)))
	case "used":
		where = append(where, db.Where{Column: "used_by_user_id", Comparison: db.Greater, Value: int64(0)})
	case "disabled":
		where = append(where, equals("disabled", true))
	default:
		return nil, fmt.Errorf("%w: invalid invitation state", ErrInvalidArgument)
	}

	size := limit + 1
	var rows []model.InvitationCode
	err := s.orm.Select(ctx, &rows, db.Query{Where: where, Order: []db.Order{{Column: "code"}}, Limit: &size})
	if err != nil {
		return nil, err
	}
	out := &pb.InvitationCodesResponse{}
	if len(rows) > int(limit) {
		rows = rows[:limit]
		out.NextAfterCode = rows[limit-1].Code
	}
	for i := range rows {
		out.Invitations = append(out.Invitations, invitationView(&rows[i]))
	}
	return out, nil
}

func (s *Server) AdminDisableInvitationCode(ctx context.Context, req *pb.AdminDisableInvitationCodeRequest) (*pb.InvitationCodeResponse, error) {
	if err := requireAdmin(ctx); err != nil {
		return nil, err
	}
	code, err := normalizeInvitationCode(req.GetCode())
	if err != nil {
		return nil, err
	}
	out := &pb.InvitationCodeResponse{}
	now := s.now().Unix()
	err = s.orm.Transact(ctx, false, func(tx *db.Tx) error {
		row, err := db.First[model.InvitationCode](ctx, tx, equals("code", code))
		if err != nil {
			return err
		}
		if row != nil && row.Disabled {
			out.Invitation = invitationView(row)
			return nil
		}
		if err := availableInvitation(row); err != nil {
			return err
		}
		if err := updateAvailableInvitation(ctx, tx, code, db.Set{"disabled": true, "disabled_at": now}); err != nil {
			return err
		}
		row.Disabled, row.DisabledAt = true, now
		out.Invitation = invitationView(row)
		return nil
	})
	return out, err
}
