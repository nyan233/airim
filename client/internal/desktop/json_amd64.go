package desktop

import (
	"github.com/nyan233/airim/client/internal/connectauth"
	jjs "github.com/nyan233/jjs-go"
)

// jjs-go's amd64 assembler initializes its global instruction tables on
// first compilation (golang-asm v0.15.1, x86.instinit). Compile the actual
// MQTT credential layout once on the startup thread before notification,
// network and call goroutines can race on different JSON types.
func init() {
	_, _ = jjs.Marshal(connectauth.ConnectCredentials{})
}
