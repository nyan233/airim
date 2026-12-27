// Package httpentry shares HTTP metadata conversion between the ddio
// listeners. Request and response bodies stay on the native Ctx.
package httpentry

import (
	"net/http"
	"net/url"

	dhttp "github.com/nyan233/ddio/http"
)

// Request preserves the raw target, including query order, and repeated
// headers. Read the body from c.Body() within the current handler only.
func Request(c *dhttp.Ctx) (*http.Request, error) {
	target := string(c.Target())
	u, err := url.ParseRequestURI(target)
	if err != nil {
		return nil, err
	}
	r := new(http.Request).WithContext(c.Context())
	r.Method, r.URL, r.RequestURI = string(c.Method()), u, target
	r.Proto, r.ProtoMajor, r.ProtoMinor = "HTTP/1.1", 1, 1
	r.RemoteAddr = c.RemoteAddr().String()
	r.Header = make(http.Header)
	c.VisitHeaders(func(name, value []byte) {
		key := http.CanonicalHeaderKey(string(name))
		switch key {
		case "Host":
			r.Host = string(value)
		case "Transfer-Encoding":
			// ddio has already decoded the transfer framing.
		default:
			r.Header[key] = append(r.Header[key], string(value))
		}
	})
	return r, nil
}

// AddHeaders preserves separate values (notably Set-Cookie). Reply and
// Stream supply the content type and control the wire framing.
func AddHeaders(c *dhttp.Ctx, headers http.Header) error {
	for name, values := range headers {
		if name == "Content-Type" || name == "Content-Length" {
			continue
		}
		for _, value := range values {
			if err := c.AddHeader(name, []byte(value)); err != nil {
				return err
			}
		}
	}
	return nil
}
