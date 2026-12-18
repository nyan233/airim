package main

import (
	"context"
	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/service/mqtt/client/model"
	"github.com/nyan233/airim/infra/service/mqtt/client/pb"
)

func (s *databaseStore) device(ctx context.Context, user int64, id string) (*pb.Device, error) {
	d, err := deviceByID(ctx, s.orm, id)
	if err != nil {
		return nil, err
	}
	if err := requireOwner(d, user); err != nil {
		return nil, err
	}
	return publicDevice(d), nil
}

func (s *databaseStore) list(ctx context.Context, req *pb.ListDevicesRequest, count uint32) ([]*pb.Device, error) {
	n := count + 1
	var rows []model.Device
	err := s.orm.Select(ctx, &rows, db.Query{Where: []db.Where{eq("user_id", req.UserId), {Column: "device_id", Comparison: db.Greater, Value: req.AfterDeviceId}}, Order: []db.Order{{Column: "device_id"}}, Limit: limit(n)})
	if err != nil {
		return nil, err
	}
	devices := make([]*pb.Device, len(rows))
	for i := range rows {
		devices[i] = publicDevice(&rows[i])
	}
	return devices, nil
}
