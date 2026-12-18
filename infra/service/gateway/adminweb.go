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

// HTTP credentials come only from the route's designated header. Prefixes
// belong to existing wire protocols and are not part of the session ID.
type credential struct {
	kind, prefix, token string
}

func readCredential(service, domain string, headers http.Header) (credential, error) {
	c := credential{kind: "user"}
	name := "IM_SESSION_ID"
	switch service {
	case "admin":
		c.kind, c.prefix, name = "admin", "adm_", "ADMIN_SESSION_ID"
	case "bot":
		switch domain {
		case "bot":
			c.kind, c.prefix, name = "bot", "bt_", "BOT_TOKEN"
		case "merchant":
			c.kind, c.prefix, name = "merchant", "mer_", "MERCHANT_SESSION_ID"
		case "im":
		case "anonymous":
			name = ""
		default:
			return c, errors.New("missing bot credential domain")
		}
		for _, header := range []string{"IM_SESSION_ID", "ADMIN_SESSION_ID", "MERCHANT_SESSION_ID", "BOT_TOKEN"} {
			if header != name && len(headers.Values(header)) != 0 {
				return c, errors.New("wrong credentials")
			}
		}
	}
	if name == "" {
		return c, nil
	}
	if len(headers.Values(name)) > 1 {
		return c, errors.New("duplicate session header")
	}
	c.token = headers.Get(name)
	if len(c.token) > 4096 || strings.ContainsAny(c.token, ", \t\r\n") {
		return c, errors.New("invalid session header")
	}
	if service == "bot" && c.token != "" && !strings.HasPrefix(c.token, c.prefix) {
		return c, errors.New("wrong credentials")
	}
	return c, nil
}

// The HTTP body is never a credential source. Preserve business fields such
// as a target user_id or an administrative role, but never inject a bearer token.
func sessionBody(body []byte) ([]byte, error) {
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
	return jsoncodec.Marshal(input)
}
