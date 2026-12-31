// The tray host never loads the Flutter engine or its plugins.
package main

import (
	"os"
	"path/filepath"
	"runtime"

	"github.com/nyan233/airim/client/internal/desktop"
)

func main() {
	exe, err := os.Executable()
	if err != nil {
		os.Exit(1)
	}
	name := "airim_desktop"
	switch runtime.GOOS {
	case "windows":
		name += ".exe"
	case "darwin":
		name = "AirIM"
	}
	if desktop.Run(filepath.Join(filepath.Dir(exe), name)) != nil {
		os.Exit(1)
	}
}
