package client

import (
	"crypto/hmac"
	"crypto/sha256"
	"encoding/base64"
	"fmt"
)

// Authorizations bind privileged requests to their content. Version checks on
// writes and a short time window prevent replay across configuration revisions.
func Authorization(secret, action string, version uint64, data string, minute int64) string {
	if secret == "" {
		return ""
	}
	m := hmac.New(sha256.New, []byte(secret))
	fmt.Fprintf(m, "airim:object-storage:%d:%s:%d:", minute, action, version)
	m.Write([]byte(data))
	return base64.RawURLEncoding.EncodeToString(m.Sum(nil))
}
func Authorized(secret, action string, version uint64, data string, minute int64, provided string) bool {
	if secret == "" || provided == "" {
		return false
	}
	for _, t := range []int64{minute, minute - 1, minute + 1} {
		if hmac.Equal([]byte(provided), []byte(Authorization(secret, action, version, data, t))) {
			return true
		}
	}
	return false
}
