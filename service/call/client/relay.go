package client

import (
	"crypto/hmac"
	"crypto/sha256"
	"errors"
	"os"
	"strings"

	"github.com/nyan233/airim/service/call/client/pb"
	"google.golang.org/protobuf/proto"
)

// The relay agent is not an admin. Its separate key only authenticates telemetry
// and policy polling, never issuance of TURN credentials or policy writes.
func RelayAgentKey() ([]byte, error) {
	path := os.Getenv("AIRIM_RELAY_AGENT_KEY_FILE")
	if path == "" {
		return nil, nil
	}
	data, err := os.ReadFile(path)
	if err != nil {
		return nil, err
	}
	data = []byte(strings.TrimSpace(string(data)))
	if len(data) < 32 {
		return nil, errors.New("relay agent key must be at least 32 bytes")
	}
	return data, nil
}

func SignRelayReport(key []byte, node *pb.RelayNode, timestamp int64) []byte {
	data, err := (proto.MarshalOptions{Deterministic: true}).Marshal(&pb.RelayReport{Node: node, Timestamp: timestamp})
	if err != nil {
		return nil
	}
	mac := hmac.New(sha256.New, key)
	mac.Write(data)
	return mac.Sum(nil)
}
