package core

import "github.com/coder/websocket"

// Browsers own the WebSocket transport.
func mqttDialOptions(*networkRoute) *websocket.DialOptions {
	return &websocket.DialOptions{Subprotocols: []string{"mqtt"}}
}
