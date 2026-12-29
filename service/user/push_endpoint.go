package user

import (
	"context"
	"crypto/aes"
	"crypto/cipher"
	"crypto/rand"
	"crypto/sha256"
	"database/sql"
	"encoding/base64"
	"encoding/hex"
	"errors"
	"fmt"
	"os"
	"regexp"
	"strings"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
)

var fidPattern = regexp.MustCompile("^[A-Za-z0-9_-]{22}$")
var localePattern = regexp.MustCompile("^[A-Za-z0-9_-]{0,32}$")

func endpointCipher() (cipher.AEAD, error) {
	path := os.Getenv("AIRIM_PUSH_KEY_FILE")
	if path == "" {
		return nil, errors.New("push endpoint encryption not configured")
	}
	raw, err := os.ReadFile(path)
	if err != nil {
		return nil, errors.New("push key unavailable")
	}
	key, err := base64.StdEncoding.DecodeString(strings.TrimSpace(string(raw)))
	if err != nil || len(key) != 32 {
		return nil, errors.New("invalid push key")
	}
	block, err := aes.NewCipher(key)
	if err != nil {
		return nil, err
	}
	return cipher.NewGCMWithRandomNonce(block)
}
func pushHash(key, value string) string {
	return fmt.Sprintf("%x", sha256.Sum256([]byte(key+"\x00"+value)))
}
func endpointAAD(e *model.PushEndpoint) []byte {
	return []byte(fmt.Sprintf("%d:%s:%s:%s:%s", e.UserId, e.DeviceId, e.BindingRef, e.AppId, e.Platform))
}
func (s *Server) RegisterPushEndpoint(ctx context.Context, req *pb.RegisterPushEndpointRequest) (*pb.PushEndpointResponse, error) {
	if req == nil || !deviceInstancePattern.MatchString(req.InstallationId) || !localePattern.MatchString(req.Locale) || len(req.AppId) > 128 || strings.ContainsRune(req.AppId, 0) {
		return nil, ErrInvalidArgument
	}
	switch req.Platform {
	case "android", "ios", "macos", "web", "windows":
	default:
		return nil, ErrInvalidArgument
	}
	var box cipher.AEAD
	if req.Fid != "" {
		if !req.Permission || req.Platform == "windows" || !fidPattern.MatchString(req.Fid) || req.AppId == "" || req.AppId != os.Getenv("AIRIM_FCM_PROJECT_ID") {
			return nil, ErrInvalidArgument
		}
		var err error
		box, err = endpointCipher()
		if err != nil {
			return nil, err
		}
	}
	digest := sessionDigest(ctx, req.SessionToken)
	if digest == "" {
		return nil, ErrUnauthenticated
	}
	var nonce [16]byte
	if _, err := rand.Read(nonce[:]); err != nil {
		return nil, err
	}
	out := new(pb.PushEndpointResponse)
	err := s.orm.Transact(ctx, false, func(tx *db.Tx) error {
		session, err := activeSessionHash(ctx, tx, digest, s.now().Unix())
		if err != nil {
			return err
		}
		device, err := inspectBinding(ctx, tx, digest)
		if err != nil {
			return err
		}
		if device == "" {
			return ErrUnauthenticated
		}
		row := &model.PushEndpoint{
			DeviceId: device, UserId: session.UserId, Platform: req.Platform, AppId: req.AppId,
			InstallationHash: pushHash(req.Platform, req.InstallationId),
			FidHash:          "local:" + device, EncryptedFid: []byte{}, Permission: req.Permission, Locale: req.Locale,
			BindingRef: hex.EncodeToString(nonce[:]), BoundAtMs: s.now().UnixMilli(),
		}
		if req.Fid != "" {
			row.FidHash = pushHash(req.AppId, req.Fid)
		}
		old, err := db.First[model.PushEndpoint](ctx, tx, equals("device_id", device))
		if err != nil {
			return err
		}
		if old != nil && old.UserId == row.UserId && old.FidHash == row.FidHash && old.InstallationHash == row.InstallationHash && old.Permission == row.Permission && old.AppId == row.AppId {
			row.BindingRef = old.BindingRef
			row.BoundAtMs = old.BoundAtMs
		}
		if box != nil {
			row.EncryptedFid = box.Seal(nil, nil, []byte(req.Fid), endpointAAD(row))
		}
		for _, where := range []db.Where{equals("device_id", device), equals("installation_hash", row.InstallationHash), equals("fid_hash", row.FidHash)} {
			if _, err = tx.Delete(ctx, row, where); err != nil {
				return err
			}
		}
		out.BindingRef = row.BindingRef
		_, err = tx.Insert(ctx, row)
		return err
	})
	return out, err
}
func (s *Server) UnregisterPushEndpoint(ctx context.Context, req *pb.PushBindingRequest) (*pb.PushEndpointResponse, error) {
	if req.GetBindingRef() == "" {
		return nil, ErrInvalidArgument
	}
	digest := sessionDigest(ctx, req.SessionToken)
	if digest == "" {
		return nil, ErrUnauthenticated
	}
	err := s.orm.Transact(ctx, false, func(tx *db.Tx) error {
		session, err := activeSessionHash(ctx, tx, digest, s.now().Unix())
		if err != nil {
			return err
		}
		device, err := inspectBinding(ctx, tx, digest)
		if err != nil {
			return err
		}
		_, err = tx.Delete(ctx, &model.PushEndpoint{}, equals("device_id", device), equals("user_id", session.UserId), equals("binding_ref", req.BindingRef))
		return err
	})
	return &pb.PushEndpointResponse{}, err
}

// Join the candidate list once. Keep the input order, including unavailable
// devices, so callers never infer offline status from a missing row.
func (s *Server) BatchPushTargets(ctx context.Context, req *pb.PushTargetsRequest) (*pb.PushTargetsResponse, error) {
	switch rpc.HeadersFromContext(ctx).FromService {
	case "message", "contact", "admin":
	default:
		return nil, reject(pb.ErrorCode_USER_FORBIDDEN, "internal method")
	}
	if len(req.GetCandidates()) < 1 || len(req.Candidates) > 100 {
		return nil, ErrInvalidArgument
	}
	args := []any{s.now().Unix()}
	values := make([]string, len(req.Candidates))
	for i, c := range req.Candidates {
		if c.GetUserId() <= 0 || c.DeviceId == "" || len(c.DeviceId) > 128 || len(c.GroupId) > 256 {
			return nil, ErrInvalidArgument
		}
		n := len(args) + 1
		values[i] = fmt.Sprintf("(%d,$%d::bigint,$%d::text,$%d::bigint,$%d::text,$%d::bigint)", i, n, n+1, n+2, n+3, n+4)
		args = append(args, c.UserId, c.DeviceId, c.PeerId, c.GroupId, c.CreatedAtMs)
	}
	q := `WITH c(i,uid,device,peer,gid,at_ms) AS (VALUES ` + strings.Join(values, ",") + `),
 targets AS (SELECT c.*, NOT coalesce(a.disabled,false) AND EXISTS (
   SELECT 1 FROM user_session_devices d JOIN user_sessions s ON s.token_hash=d.token_hash
   WHERE d.device_id=c.device AND s.user_id=c.uid AND d.expires_at>$1 AND s.expires_at>$1
 ) AS active FROM c LEFT JOIN user_account_controls a ON a.user_id=c.uid)
 SELECT t.active,coalesce(e.platform,''),e.permission,CASE WHEN t.active AND e.permission
 AND octet_length(e.encrypted_fid)>0 AND (t.at_ms=0 OR e.bound_at_ms<=t.at_ms)
 AND NOT coalesce(pref.muted,false) AND NOT coalesce(pref.blocked,false)
 AND NOT coalesce(peer.blocked,false) AND NOT coalesce(reverse_pref.blocked,false)
 THEN e.binding_ref ELSE '' END
 FROM targets t LEFT JOIN user_push_endpoints e ON e.device_id=t.device AND e.user_id=t.uid
 LEFT JOIN user_conversation_preferences pref ON pref.record_key=t.uid::text||':'||coalesce(nullif(t.gid,''),t.peer::text)
 LEFT JOIN user_conversation_preferences peer ON t.peer>0 AND peer.record_key=t.uid::text||':'||t.peer::text
 LEFT JOIN user_conversation_preferences reverse_pref ON t.peer>0 AND reverse_pref.record_key=t.peer::text||':'||t.uid::text
 ORDER BY t.i`
	out := new(pb.PushTargetsResponse)
	err := s.orm.ScanRows(ctx, q, args, func(r *sql.Rows) error {
		t := new(pb.PushTarget)
		var permission sql.NullBool
		if err := r.Scan(&t.Active, &t.Platform, &permission, &t.BindingRef); err != nil {
			return err
		}
		if permission.Valid {
			t.Permission = &permission.Bool
		}
		out.Targets = append(out.Targets, t)
		return nil
	})
	if err == nil && len(out.Targets) != len(req.Candidates) {
		return nil, errors.New("incomplete push policy result")
	}
	return out, err
}
func (s *Server) ResolvePushEndpoint(ctx context.Context, req *pb.PushBindingRequest) (*pb.ResolvedPushEndpoint, error) {
	if rpc.HeadersFromContext(ctx).FromService != "syspush" {
		return nil, reject(pb.ErrorCode_USER_FORBIDDEN, "internal method")
	}
	row := &model.PushEndpoint{BindingRef: req.GetBindingRef()}
	found, err := s.orm.ScanRow(ctx, `SELECT e.user_id,e.device_id,e.app_id,e.platform,e.locale,e.encrypted_fid
 FROM user_push_endpoints e JOIN user_session_devices d ON d.device_id=e.device_id
 JOIN user_sessions s ON s.token_hash=d.token_hash AND s.user_id=e.user_id
 LEFT JOIN user_account_controls a ON a.user_id=e.user_id
 WHERE e.binding_ref=$1 AND e.permission AND d.expires_at>$2 AND s.expires_at>$2 AND NOT coalesce(a.disabled,false) LIMIT 1`,
		[]any{row.BindingRef, s.now().Unix()}, &row.UserId, &row.DeviceId, &row.AppId, &row.Platform, &row.Locale, &row.EncryptedFid)
	out := new(pb.ResolvedPushEndpoint)
	if err != nil || !found || len(row.EncryptedFid) == 0 {
		return out, err
	}
	box, err := endpointCipher()
	if err != nil {
		return nil, err
	}
	data, err := box.Open(nil, nil, row.EncryptedFid, endpointAAD(row))
	if err != nil {
		return nil, errors.New("cannot open push endpoint")
	}
	out.Fid = string(data)
	out.AppId = row.AppId
	out.Platform = row.Platform
	out.Locale = row.Locale
	return out, nil
}
func (s *Server) InvalidatePushEndpoint(ctx context.Context, req *pb.PushBindingRequest) (*pb.PushEndpointResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService != "syspush" {
		return nil, reject(pb.ErrorCode_USER_FORBIDDEN, "internal method")
	}
	_, err := s.orm.Delete(ctx, &model.PushEndpoint{}, equals("binding_ref", req.GetBindingRef()))
	return &pb.PushEndpointResponse{}, err
}
