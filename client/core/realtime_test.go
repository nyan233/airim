package core

import (
	"context"
	"errors"
	"net/url"
	"testing"
	"time"

	clientpb "github.com/nyan233/airim/client/pb"
	"github.com/nyan233/airim/client/pb/rpcerror"
	"google.golang.org/protobuf/proto"
)

func TestCatchUpErrorIdentifiesFailedOperation(t *testing.T) {
	failure := serviceError(&rpcerror.RemoteError{Source: "user", Code: rpcerror.SystemError, Message: "unavailable"})
	r := testRuntime(t, NewMemoryStore(), func(_ context.Context, _ proto.Message, route string) (proto.Message, error) {
		if route == "user/Login" {
			return testSession(), nil
		}
		return nil, failure
	})
	if err := r.Login(t.Context(), "a", "b"); err != nil {
		t.Fatal(err)
	}
	r.catchUp(t.Context(), testSession().SessionToken)
	// A successful chat sync doesn't retry the timeline.
	want := []string{"runtime/Sync", "runtime/RefreshContacts", ""}
	for len(r.Events()) > 0 {
		e := <-r.Events()
		if e.Kind != clientpb.EventKind_ERROR {
			continue
		}
		if len(want) == 0 || e.FailedRoute != want[0] || !proto.Equal(e.Error, ErrorStatus(failure)) {
			t.Fatalf("unexpected catch-up error: %v, remaining routes %q", e, want)
		}
		want = want[1:]
	}
	if len(want) > 0 {
		t.Fatalf("missing catch-up errors for %q", want)
	}
}

func TestRealtimeRecoveryDistinguishesSubscriptionAndHTTP(t *testing.T) {
	offline := &url.Error{Op: "Post", URL: "https://example.invalid", Err: context.DeadlineExceeded}
	r := testRuntime(t, NewMemoryStore(), func(_ context.Context, _ proto.Message, route string) (proto.Message, error) {
		if route == "user/Login" {
			auth := testSession()
			auth.MqttUrl = "invalid" // Fail before any socket is opened.
			return auth, nil
		}
		return nil, offline
	})
	if err := r.Login(t.Context(), "a", "b"); err != nil {
		t.Fatal(err)
	}
	r.Start(t.Context())
	timeout := time.After(3 * time.Second)
	for _, route := range []string{"runtime/Sync", "runtime/RefreshContacts", "runtime/HTTP", "runtime/Connect"} {
		for {
			select {
			case event := <-r.Events():
				if event.Kind != clientpb.EventKind_ERROR {
					continue
				}
				if event.FailedRoute != route || event.Error.GetSource() != "client" {
					t.Fatalf("error route %q from %q, want %q from client", event.FailedRoute, event.Error.GetSource(), route)
				}
			case <-timeout:
				t.Fatalf("no error for %s", route)
			}
			break
		}
	}
}

func TestUnrelatedBackgroundErrorIsNotAConnectionWarning(t *testing.T) {
	r := testRuntime(t, NewMemoryStore(), nil)
	r.emitError(errors.New("invalid local data"))
	for len(r.Events()) > 0 {
		if e := <-r.Events(); e.Kind == clientpb.EventKind_ERROR {
			if e.FailedRoute != "" {
				t.Fatalf("unexpected retry route %q", e.FailedRoute)
			}
			return
		}
	}
	t.Fatal("missing background error")
}
