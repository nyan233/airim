//go:build !wasm && !android && !ios

package connectauth

import jjs "github.com/nyan233/jjs-go"

func marshalCredentials(credentials ConnectCredentials) ([]byte, error) {
	return jjs.Marshal(credentials)
}
