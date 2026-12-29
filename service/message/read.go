package message

import (
	"cmp"
	"context"
	"crypto/rand"
	"encoding/hex"
	mp "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	"slices"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

func readState(ctx context.Context, tx *db.Tx, conversation, owner int64) (*pb.ReadState, bool, error) {
	state := &pb.ReadState{}
	row, err := db.First[model.Read](ctx, tx, eq("record_key", key(conversation, owner)))
	if err != nil || row == nil {
		return state, false, err
	}
	return state, true, proto.Unmarshal(row.State, state)
}

// Merge adjacent ranges without interpreting a skipped message as read.
func mergeRead(old *pb.ReadState, incoming []*pb.ReadRange, prefix int64) *pb.ReadState {
	ranges := append(slices.Clone(old.Extra), incoming...)
	slices.SortFunc(ranges, func(a, b *pb.ReadRange) int { return cmp.Compare(a.First, b.First) })
	res := &pb.ReadState{ReadThrough: max(old.ReadThrough, prefix)}
	for _, span := range ranges {
		if span.First-1 <= res.ReadThrough {
			res.ReadThrough = max(res.ReadThrough, span.Last)
			continue
		}
		if n := len(res.Extra); n > 0 && span.First-1 <= res.Extra[n-1].Last {
			res.Extra[n-1].Last = max(res.Extra[n-1].Last, span.Last)
			continue
		}
		res.Extra = append(res.Extra, &pb.ReadRange{First: span.First, Last: span.Last})
	}
	return res
}

func (s *Server) receiptsAllowed(ctx context.Context, owner, peer int64) (bool, error) {
	response, err := s.users.GetChatPolicy(ctx, &userpb.ChatPolicyRequest{UserId: owner, PeerId: peer})
	return response.GetShareReadReceipts(), err
}

func (s *Server) GetReadState(ctx context.Context, req *pb.ConversationRequest) (*pb.ReadResponse, error) {
	target, err := s.target(ctx, req)
	if err != nil {
		return nil, err
	}
	owner, peer := target.owner, target.peer
	var share bool
	if target.group == "" {
		share, err = s.receiptsAllowed(ctx, owner, peer)
		if err != nil {
			return nil, err
		}
	}
	res := &pb.ReadResponse{Own: &pb.ReadState{}}
	err = s.db.Transact(ctx, true, func(tx *db.Tx) error {
		c, err := target.find(ctx, tx)
		if c == nil || err != nil {
			return err
		}
		res.Own, _, err = readState(ctx, tx, c.id, owner)
		if err == nil && target.joinedAfter > 0 {
			res.Own = mergeRead(res.Own, nil, target.joinedAfter)
		}
		if err == nil && share {
			res.Peer, _, err = readState(ctx, tx, c.id, peer)
		}
		return err
	})
	return res, err
}

func (s *Server) MarkRead(ctx context.Context, req *pb.MarkReadRequest) (*pb.ReadResponse, error) {
	target, err := s.target(ctx, req)
	if err != nil {
		return nil, err
	}
	if len(req.GetRanges()) > 100 || req.GetReadThrough() < 0 {
		return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid read ranges")
	}
	owner, peer := target.owner, target.peer
	var share bool
	if target.group == "" {
		share, err = s.receiptsAllowed(ctx, owner, peer)
		if err != nil {
			return nil, err
		}
	}
	res := &pb.ReadResponse{}
	var changed bool
	err = s.writeWithHints(ctx, func(tx *db.Tx, hints *directHints) error {
		changed = false
		c, err := target.find(ctx, tx)
		if err != nil {
			return err
		}
		if c == nil || req.ReadThrough > c.latest {
			return reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "read cursor exceeds latest message")
		}
		for _, span := range req.Ranges {
			if span.GetFirst() <= 0 || span.GetLast() < span.GetFirst() || span.GetLast() > c.latest {
				return reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid read range")
			}
		}
		previous, exists, err := readState(ctx, tx, c.id, owner)
		if err != nil {
			return err
		}
		if share {
			res.Peer, _, err = readState(ctx, tx, c.id, peer)
			if err != nil {
				return err
			}
		}
		res.Own = mergeRead(previous, req.Ranges, max(req.ReadThrough, target.joinedAfter))
		if proto.Equal(res.Own, previous) {
			return nil
		}
		data, err := proto.Marshal(res.Own)
		if err != nil {
			return err
		}
		id := key(c.id, owner)
		if exists {
			_, err = tx.Update(ctx, &model.Read{}, db.Set{"state": data}, eq("record_key", id))
		} else {
			_, err = tx.Insert(ctx, &model.Read{Key: id, State: data})
		}
		changed = err == nil
		if err != nil || target.group != "" {
			return err
		}
		var nonce [16]byte
		if _, err := rand.Read(nonce[:]); err != nil {
			return err
		}
		eventID := "read-" + hex.EncodeToString(nonce[:])
		*hints = append(*hints, directHint{eventID: eventID + "-own", userID: owner, peerID: peer, kind: "message.read"})
		if share {
			*hints = append(*hints, directHint{eventID: eventID + "-peer", userID: peer, peerID: owner, kind: "message.peer_read"})
		}
		return nil
	})
	// A group read belongs only to the reader. The group MQ topic would
	// broadcast it to other members, so use the account dispatcher directly.
	if err == nil && changed && target.group != "" && s.mqtt != nil {
		payload, _ := proto.Marshal(&pb.NotificationHint{GroupId: target.group})
		call, cancel := context.WithTimeout(ctx, time.Second)
		defer cancel()
		user.PublishHints(call, s.mqtt, s.users, []user.Hint{{UserID: owner, ByDevice: map[string]*mp.Notification{target.device: nil}, Notification: &mp.Notification{EventType: "message.read", EventId: "group-read-" + rand.Text(), SchemaVersion: 1, Payload: payload}}})
	}
	return res, err
}
