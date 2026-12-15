package pb

import (
	"errors"
	"testing"

	"github.com/nyan233/airim/infra/rpc/rpcerror"
)

func TestHintErrorKeepsSource(t *testing.T) {
	offline := int32(ErrorCode_MQTT_OFFLINE)
	for _, tc := range []struct {
		source    string
		code      int32
		wantError bool
	}{
		{"mqtt", rpcerror.Success, false},
		{"mqtt", offline, false},
		{"mqtt", rpcerror.SystemError, true},
		{"user", offline, true},
	} {
		r := &PublishResult{Status: &Status{Source: tc.source, Code: tc.code, Message: "detail"}}
		err := r.HintError()
		if !tc.wantError {
			if err != nil {
				t.Fatal(err)
			}
			continue
		}
		var remote *rpcerror.RemoteError
		if !errors.As(err, &remote) || remote.Source != tc.source || remote.Code != tc.code || remote.Message != "detail" {
			t.Errorf("hint for %s/%d: %v", tc.source, tc.code, err)
		}
	}
}
