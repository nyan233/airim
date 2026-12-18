package main

import (
	"net/http"
	"strings"
	"testing"
)

func TestBotCredentialDomains(t *testing.T) {
	for _, tc := range []struct{ domain, header, value string }{
		{"im", "IM_SESSION_ID", "test-im"},
		{"merchant", "MERCHANT_SESSION_ID", "mer_x"},
		{"bot", "BOT_TOKEN", "bt_y"},
		{"anonymous", "", ""},
	} {
		h := http.Header{}
		if tc.header != "" {
			h.Set(tc.header, tc.value)
		}
		cred, err := readCredential("bot", tc.domain, h)
		if err != nil {
			t.Fatal(err)
		}
		body, err := sessionBody([]byte(`{"session_token":"fake","sessionToken":"fake"}`))
		if err != nil || strings.Contains(string(body), "fake") || cred.token != tc.value || strings.Contains(string(body), "session_token") {
			t.Errorf("%s: %s %v", tc.domain, body, err)
		}
		h.Add("ADMIN_SESSION_ID", "other")
		if _, err = readCredential("bot", tc.domain, h); err == nil {
			t.Errorf("accepted mixed credentials on %s", tc.domain)
		}
	}
	h := http.Header{}
	h.Set("BOT_TOKEN", "mer_wrong")
	if _, err := readCredential("bot", "bot", h); err == nil {
		t.Fatal("merchant token accepted as bot")
	}
	if _, err := readCredential("bot", "", h); err == nil {
		t.Fatal("missing credential metadata failed open")
	}
}
