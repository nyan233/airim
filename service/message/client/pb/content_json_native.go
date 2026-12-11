//go:build !wasm && !android && !ios

package pb

import jjs "github.com/nyan233/jjs-go"

func marshalContentJSON(value contentJSON) ([]byte, error) { return jjs.Marshal(value) }

func unmarshalContentJSON(data []byte, value *contentJSON) error {
	return jjs.Unmarshal(data, value)
}
