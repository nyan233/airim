package timeline

import (
	"encoding/base64"
	"fmt"
	"strconv"
	"strings"
)

// Sequence gaps can reveal hidden interactions. Encrypt the position and
// bind it to the viewer, method and resource, even across server restarts.
func (q *query) cursor(scope string, upper int64, after string) string {
	data := fmt.Sprintf("%020d/%s", upper, after)
	aad := []byte(fmt.Sprintf("%d/%s", q.viewer, scope))
	return base64.RawURLEncoding.EncodeToString(q.cursors.Seal(nil, nil, []byte(data), aad))
}

func (q *query) parseCursor(scope, raw string) (int64, string, error) {
	if len(raw) > 256 {
		return 0, "", invalid("invalid cursor")
	}
	body, err := base64.RawURLEncoding.Strict().DecodeString(raw)
	if err != nil || strings.ContainsAny(raw, "\r\n") {
		return 0, "", invalid("invalid cursor")
	}
	aad := []byte(fmt.Sprintf("%d/%s", q.viewer, scope))
	data, err := q.cursors.Open(nil, nil, body, aad)
	if err != nil {
		return 0, "", invalid("invalid cursor")
	}
	seq, after, _ := strings.Cut(string(data), "/")
	n, e := strconv.ParseInt(seq, 10, 64)
	if e != nil || n < 0 || after == "" {
		return 0, "", invalid("invalid cursor")
	}
	return n, after, nil
}
