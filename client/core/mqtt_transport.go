//go:build !js

package core

import (
	"net/http"

	"github.com/coder/websocket"
)

func mqttDialOptions(route *networkRoute) *websocket.DialOptions {
	return &websocket.DialOptions{
		Subprotocols: []string{"mqtt"},
		HTTPClient:   &http.Client{Transport: route},
	}
}
