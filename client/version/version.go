// Package version reports the AirIM client release version.
//
// Version may be overridden at link time, for example:
//
//	go build -ldflags "-X github.com/nyan233/airim/client/version.Version=0.1.0 -X github.com/nyan233/airim/client/version.Commit=$(git rev-parse --short HEAD)"
package version

var (
	Version   = "0.1.0"
	Commit    = ""
	BuildTime = ""
)

// String returns the version line printed by command-line clients.
func String() string {
	s := "AirIM " + Version
	if Commit != "" {
		s += " (" + Commit + ")"
	}
	return s
}
