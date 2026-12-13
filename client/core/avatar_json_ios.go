package core

import "encoding/json"

// The native jjs-go decoder uses executable memory, which iOS disallows.
func unmarshalAvatarResponse(data []byte, response *avatarUploadResponse) error {
	return json.Unmarshal(data, response)
}
