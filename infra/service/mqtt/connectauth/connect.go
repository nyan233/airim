// Package connectauth signs AIRIM MQTT device handshakes and is available to browsers.
package connectauth

import (
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"fmt"
	"regexp"
	"strconv"
	"time"
)

const PresenceTopic = "airim.mqtt.device.presence.v1"
const PresencePartitions uint32 = 16
const SignatureWindow = 5 * time.Minute

var DeviceIDPattern = regexp.MustCompile(`^d_[0-9a-f]{32}$`)
var NoncePattern = regexp.MustCompile(`^[0-9a-f]{32}$`)

type ConnectCredentials struct {
	Nonce     string `json:"nonce"`
	Timestamp string `json:"timestamp"`
	Signature string `json:"signature"`
}

func SignConnect(deviceID, deviceKey, nonce, timestamp string) (string, error) {
	key, err := base64.RawURLEncoding.DecodeString(deviceKey)
	if err != nil || len(key) != 32 || !DeviceIDPattern.MatchString(deviceID) || !NoncePattern.MatchString(nonce) {
		return "", fmt.Errorf("invalid device credentials")
	}
	seconds, err := strconv.ParseInt(timestamp, 10, 64)
	if err != nil || seconds < 0 || strconv.FormatInt(seconds, 10) != timestamp {
		return "", fmt.Errorf("invalid timestamp")
	}
	mac := hmac.New(sha256.New, key)
	_, _ = mac.Write([]byte("airim-mqtt-connect-v1\n" + deviceID + "\n" + nonce + "\n" + timestamp))
	return hex.EncodeToString(mac.Sum(nil)), nil
}

// NewConnectPassword creates fresh credentials for one CONNECT. Set MQTT
// client ID and username to deviceID, clean session/start to true, and use this
// JSON string as the password. Every reconnect must call this function again.
func NewConnectPassword(deviceID, deviceKey string, now time.Time) (string, error) {
	var nonce [16]byte
	if _, err := rand.Read(nonce[:]); err != nil {
		return "", err
	}
	credentials := ConnectCredentials{Nonce: hex.EncodeToString(nonce[:]), Timestamp: strconv.FormatInt(now.Unix(), 10)}
	signature, err := SignConnect(deviceID, deviceKey, credentials.Nonce, credentials.Timestamp)
	if err != nil {
		return "", err
	}
	credentials.Signature = signature
	data, err := marshalCredentials(credentials)
	return string(data), err
}

func DeviceTopic(userID int64, deviceID string) string {
	return fmt.Sprintf("airim/users/%d/devices/%s/events", userID, deviceID)
}
