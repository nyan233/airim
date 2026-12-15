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
		body, err := credentialBody("bot", tc.domain, h, []byte(`{"session_token":"fake","sessionToken":"fake"}`))
		if err != nil || strings.Contains(string(body), "fake") || !strings.Contains(string(body), tc.value) {
			t.Errorf("%s: %s %v", tc.domain, body, err)
		}
		h.Add("ADMIN_SESSION_ID", "other")
		if _, err = credentialBody("bot", tc.domain, h, []byte("{}")); err == nil {
			t.Errorf("accepted mixed credentials on %s", tc.domain)
		}
	}
	h := http.Header{}
	h.Set("BOT_TOKEN", "mer_wrong")
	if _, err := credentialBody("bot", "bot", h, []byte("{}")); err == nil {
		t.Fatal("merchant token accepted as bot")
	}
	if _, err := credentialBody("bot", "", h, []byte("{}")); err == nil {
		t.Fatal("missing credential metadata failed open")
	}
}
