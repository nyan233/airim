package user

import (
	"context"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
)

func (s *Server) issueDeviceSession(ctx context.Context, user *model.User, now int64, instanceID string) (*pb.AuthResponse, error) {
	if instanceID == "" {
		return s.issueSession(ctx, user, now)
	}
	device, err := s.registerDevice(ctx, user.Id, instanceID)
	if err != nil {
		return nil, err
	}
	deviceID := device.GetDevice().GetDeviceId()
	token, err := s.newSessionToken(ctx, user.Id, deviceID)
	if err != nil {
		return nil, err
	}
	expires := now + int64(s.config.sessionTTL.Seconds())
	session := &model.Session{TokenHash: hashSessionToken(token), UserId: user.Id, CreatedAt: now, ExpiresAt: expires}
	err = s.orm.Transact(ctx, false, func(tx *db.Tx) error {
		if err := fenceSessionIssuance(ctx, tx, user.Id); err != nil {
			return err
		}
		if _, err := tx.Delete(ctx, &model.SessionDevice{}, db.Where{Column: "expires_at", Comparison: db.LessOrEqual, Value: now}); err != nil {
			return err
		}
		if _, err := tx.Delete(ctx, &model.Session{}, equals("user_id", user.Id), db.Where{Column: "expires_at", Comparison: db.LessOrEqual, Value: now}); err != nil {
			return err
		}
		// A fresh login must never reactivate a previous installation's
		// push grant after its last session expired. Token refresh follows
		// the separate rotation path and preserves the current binding.
		if _, err := tx.Delete(ctx, &model.PushEndpoint{}, equals("device_id", deviceID)); err != nil {
			return err
		}
		return insertBoundSession(ctx, tx, session, deviceID)
	})
	if err != nil {
		s.discardSession(ctx, token)
		return nil, err
	}
	s.sessionsIssued.Add(1)
	return &pb.AuthResponse{
		ContactIssuer: s.contactIssuer,
		SessionToken:  token, ExpiresAt: expires, Profile: s.toProfile(user), DeviceId: deviceID,
		DeviceKey: device.GetDeviceKey(), MqttTopic: device.GetTopic(), MqttUrl: s.mqttURL,
	}, nil
}
