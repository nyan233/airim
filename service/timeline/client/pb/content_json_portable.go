//go:build wasm || android || ios

package pb

import "encoding/json"

// Use the portable codec on client platforms that cannot rely on executable memory.
func marshalContentJSON(value contentJSON) ([]byte, error) { return json.Marshal(value) }

func unmarshalContentJSON(data []byte, value *contentJSON) error {
	return json.Unmarshal(data, value)
}
