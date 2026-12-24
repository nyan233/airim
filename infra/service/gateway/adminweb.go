package main

import (
	"bytes"
	"encoding/json"
	"errors"
	"maps"
	"net/http"
	"regexp"
	"strings"

	jsoncodec "github.com/nyan233/jjs-go"
)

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

var sessionKey = regexp.MustCompile(`(?i)"session_?token"`)

// The HTTP body is never a credential source. Most objects can be forwarded
// verbatim. Escapes can disguise a key, so check decoded keys in that case.
func sessionBody(body []byte) ([]byte, error) {
	if !json.Valid(body) {
		return nil, errors.New("request body must be valid JSON")
	}
	if bytes.TrimSpace(body)[0] != '{' {
		return nil, errors.New("request body must be a JSON object")
	}
	if !bytes.ContainsRune(body, '\\') && !sessionKey.Match(body) {
		return body, nil
	}
	var input map[string]json.RawMessage
	if err := jsoncodec.Unmarshal(body, &input); err != nil {
		return nil, errors.New("request body must be a JSON object")
	}
	n := len(input)
	maps.DeleteFunc(input, func(key string, _ json.RawMessage) bool {
		return strings.EqualFold(key, "session_token") || strings.EqualFold(key, "sessionToken")
	})
	if len(input) == n {
		return body, nil
	}
	return jsoncodec.Marshal(input)
}
