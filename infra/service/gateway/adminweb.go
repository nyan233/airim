package main

import (
	"encoding/json"
	"errors"
	"maps"
	"net/http"
	"strings"

	jsoncodec "github.com/nyan233/jjs-go"
)

// gatewayProtocols enables TLS h2 and prior-knowledge h2c, retaining HTTP/1.1.
func gatewayProtocols() *http.Protocols {
	p := new(http.Protocols)
	p.SetHTTP1(true)
	p.SetHTTP2(true)
	p.SetUnencryptedHTTP2(true)
	return p
}

// HTTP credentials come only from the service-specific header. RPC schemas
// keep session_token so internal callers and business authorization stay intact.
func sessionBody(service string, headers http.Header, body []byte) ([]byte, error) {
	var input map[string]json.RawMessage
	if err := jsoncodec.Unmarshal(body, &input); err != nil {
		return nil, err
	}
	if input == nil {
		return nil, errors.New("expected JSON object")
	}
	maps.DeleteFunc(input, func(key string, _ json.RawMessage) bool {
		return strings.EqualFold(key, "session_token") || strings.EqualFold(key, "sessionToken")
	})
	name := "IM_SESSION_ID"
	if service == "admin" {
		name = "ADMIN_SESSION_ID"
	}
	values := headers.Values(name)
	if len(values) > 1 {
		return nil, errors.New("duplicate session header")
	}
	if token := headers.Get(name); token != "" {
		if len(token) > 4096 || strings.ContainsAny(token, ", \t\r\n") {
			return nil, errors.New("invalid session header")
		}
		encoded, err := jsoncodec.Marshal(token)
		if err != nil {
			return nil, err
		}
		input["session_token"] = encoded
	}
	return jsoncodec.Marshal(input)
}
