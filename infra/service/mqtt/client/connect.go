package client

import (
	"time"

	"github.com/nyan233/airim/infra/service/mqtt/connectauth"
)

const PresenceTopic = connectauth.PresenceTopic
const PresencePartitions = connectauth.PresencePartitions
const SignatureWindow = connectauth.SignatureWindow

var DeviceIDPattern = connectauth.DeviceIDPattern
var NoncePattern = connectauth.NoncePattern

type ConnectCredentials = connectauth.ConnectCredentials

func SignConnect(deviceID, deviceKey, nonce, timestamp string) (string, error) {
	return connectauth.SignConnect(deviceID, deviceKey, nonce, timestamp)
}

func NewConnectPassword(deviceID, deviceKey string, now time.Time) (string, error) {
	return connectauth.NewConnectPassword(deviceID, deviceKey, now)
}

func DeviceTopic(userID int64, deviceID string) string {
	return connectauth.DeviceTopic(userID, deviceID)
}
