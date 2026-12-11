//go:build wasm || android || ios

package connectauth

import "encoding/json"

func marshalCredentials(credentials ConnectCredentials) ([]byte, error) {
	return json.Marshal(credentials)
}
