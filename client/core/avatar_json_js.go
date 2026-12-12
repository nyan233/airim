//go:build js

package core

import "encoding/json"

// jjs-go's JIT requires native executable memory. The browser uses the same
// portable JSON decoder as the gateway transport instead.
func unmarshalAvatarResponse(data []byte, response *avatarUploadResponse) error {
	return json.Unmarshal(data, response)
}
