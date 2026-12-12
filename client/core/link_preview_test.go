package core

import (
	"net/netip"
	"net/url"
	"testing"
)

func TestLinkMetadata(t *testing.T) {
	base, _ := url.Parse("https://example.com/docs/page")
	title, desc, icons := parsePreview([]byte(`<html><head><title>Fallback</title><meta property="og:title" content="A &amp; B"><meta name="description" content="Hello world"><link rel="shortcut icon" href="../logo.png"></head></html>`), base, "text/html")
	if title != "A & B" || desc != "Hello world" || icons[0] != "https://example.com/logo.png" {
		t.Fatalf("metadata: %q %q %v", title, desc, icons)
	}
	for _, address := range []string{"127.0.0.1", "10.0.0.1", "169.254.169.254", "192.168.1.1", "::1", "fc00::1", "::ffff:127.0.0.1", "100.64.0.1", "198.18.0.1"} {
		if publicAddress(netip.MustParseAddr(address)) {
			t.Fatalf("private address accepted: %s", address)
		}
	}
	for _, raw := range []string{"file:///etc/passwd", "javascript:alert(1)", "https://user:pass@example.com"} {
		if _, err := webURL(raw); err == nil {
			t.Fatal("invalid URL accepted")
		}
	}
}
