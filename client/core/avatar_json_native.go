//go:build !js && !ios && !android

package core

import json "github.com/nyan233/jjs-go"

func unmarshalAvatarResponse(data []byte, response *avatarUploadResponse) error {
	return json.Unmarshal(data, response)
}
