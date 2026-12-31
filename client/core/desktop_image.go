//go:build (windows || linux || darwin) && !android && !ios

package core

import (
	"context"
	"errors"
	"net/url"
)

// DesktopPreview shares the runtime's network policy and object origin, and
// remains usable with the system resolver. Do not accept arbitrary origins.
func (r *Runtime) DesktopPreview(ctx context.Context, raw string) ([]byte, error) {
	u, err := avatarStorageURL(raw)
	if err != nil {
		return nil, err
	}
	gateway, err := url.Parse(r.endpoint)
	if err != nil {
		return nil, err
	}
	local := func(name string) bool { return name == "localhost" || name == "127.0.0.1" || name == "::1" }
	dev := gateway.Scheme == "http" && u.Scheme == "http" && local(gateway.Hostname()) && local(u.Hostname())
	if !dev && r.storageOrigin(gateway) != u.Scheme+"://"+u.Host {
		return nil, errors.New("invalid desktop preview origin")
	}
	return downloadPublicImage(ctx, &r.network, u)
}
