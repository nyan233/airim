package core

import "encoding/json"

// Android emulators may lack AVX2. Avoid initializing the native JIT at startup.
func unmarshalAvatarResponse(data []byte, response *avatarUploadResponse) error {
	return json.Unmarshal(data, response)
}
