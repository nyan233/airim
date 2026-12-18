package main

import (
	"fmt"
	"testing"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"google.golang.org/protobuf/proto"
)

func TestBatchDevicePagesPostgres(t *testing.T) {
	dbtest.Isolate(t)
	ctx := t.Context()
	orm, err := db.Open(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer orm.Close()
	if err = orm.Migrate(ctx, schemaStatements...); err != nil {
		t.Fatal(err)
	}
	s := newServer(&databaseStore{orm: orm}, "test")
	s.ready.Store(true)
	insert := func(lo, hi int) {
		t.Helper()
		_, err := orm.Raw(ctx, `INSERT INTO mqtt_devices
   (device_id,user_id,device_key,status,key_version,registration_id,connection_id,node_id,online,presence_version,created_at_ms,updated_at_ms,last_seen_at_ms)
   SELECT 'd_' || lpad(i::text,32,'0'),CASE i WHEN 3 THEN 2 ELSE 1 END,'secret',1,1,i::text,'conn','test',i%2=0,1,1,1,1
   FROM generate_series($1::int,$2::int) AS i`, lo, hi)
		if err != nil {
			t.Fatal(err)
		}
	}
	insert(1, 6)
	id := func(i int) string { return fmt.Sprintf("d_%032d", i) }
	// Run both the combined miss and the overflow path. A busy user must not
	// starve another user's page or mark a filtered subset as complete.
	for _, large := range []bool{false, true} {
		if large {
			insert(7, 210)
		}
		req := &pb.BatchListDevicesRequest{UserIds: []int64{1, 2, 3}, Limit: 2, Online: proto.Bool(true)}
		list := func() map[int64]*pb.DevicePage {
			t.Helper()
			res, err := s.BatchListDevices(ctx, req)
			if err != nil || res.RPCError() != nil || len(res.Users) != 3 {
				t.Fatalf("list: %v %v", res, err)
			}
			return res.Users
		}
		p := list()
		if len(p[1].Devices) != 2 || p[1].Devices[0].DeviceId != id(2) || p[1].NextAfterDeviceId != id(4) || len(p[2].Devices) != 0 || len(p[3].Devices) != 0 {
			t.Fatal(p)
		}
		req.AfterDeviceIds = map[int64]string{1: p[1].NextAfterDeviceId}
		if next := list()[1]; len(next.Devices) == 0 || next.Devices[0].DeviceId != id(6) {
			t.Fatal(next)
		}
		req.AfterDeviceIds = nil
		req.Online = proto.Bool(false)
		p = list()
		if len(p[2].Devices) != 1 || p[2].Devices[0].DeviceId != id(3) || p[1].Devices[1].DeviceId != id(5) {
			t.Fatal(p)
		}
	}
}
