package core

import (
	"context"
	"testing"

	clientpb "github.com/nyan233/airim/client/pb"
	"github.com/nyan233/airim/infra/rpc/rpcerror"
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
