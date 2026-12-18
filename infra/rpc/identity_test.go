package rpc

import (
	"strconv"
	"strings"
	"testing"
	"time"

	jsoncodec "github.com/nyan233/jjs-go"
	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
	"google.golang.org/protobuf/types/known/wrapperspb"
)

type identityRPC struct{ loopbackRPC }

func (*identityRPC) Actor(ctx *lrpcctx.Context, _ *wrapperspb.StringValue) (*wrapperspb.StringValue, error) {
	id, _ := IdentityFromContext(ctx)
	raw, err := jsoncodec.Marshal(id)
	return wrapperspb.String(string(raw)), err
}

func TestIdentityOverRealRPC(t *testing.T) {
	t.Setenv("AIRIM_RPC_IDENTITY_KEY", strings.Repeat("a", 32))
	base, addr := startLoopback(t, &identityRPC{})
	ctx, err := StartRootCall(base, "gateway", "identity-test")
	if err != nil {
		t.Fatal(err)
	}
	id := Identity{Type: "user", Key: "42", RBACKey: "im:42", Role: "user", DeviceID: "device", SessionHash: strings.Repeat("0", 64)}
	ctx = WithIdentity(ctx, id)
	data, err := CallJSON(ctx, addr, "loopback", "Actor", []byte("{}"))
	if err != nil {
		t.Fatal(err)
	}
	var out wrapperspb.StringValue
	var got Identity
	if jsoncodec.Unmarshal(data, &out) != nil || jsoncodec.Unmarshal([]byte(out.Value), &got) != nil || got != id {
		t.Fatal("identity was not propagated")
	}
	fresh, err := StartRootCall(ctx, "gateway", "another-request")
	if err != nil {
		t.Fatal(err)
	}
	if _, ok := IdentityFromContext(fresh); ok {
		t.Fatal("identity leaked into another root")
	}
}

type onBehalf struct{}

func (onBehalf) GetSessionToken() string { return "" }

func TestRPCIdentitySignatureAndLifetime(t *testing.T) {
	t.Setenv("AIRIM_RPC_IDENTITY_KEY", strings.Repeat("a", 32))
	const route = "group.ListMyGroups"
	id := Identity{Type: "user", Key: "42", RBACKey: "im:42", Role: "reader", SessionHash: "first-hop-only"}
	ctx := WithIdentity(t.Context(), id)
	makeCall := func(tgt string, until time.Time, req any) *lrpcctx.Context {
		w := lrpcctx.NewContext(t.Context())
		w.Header.Store(HeaderFromService, "message")
		w.Header.Store(deadlineHeader, strconv.FormatInt(until.UnixNano(), 10))
		if err := writeIdentity(ctx, w, tgt, req); err != nil {
			t.Fatal(err)
		}
		return w
	}
	future := time.Now().Add(time.Second)
	normal := makeCall(route, future, onBehalf{})
	if err := readIdentity(normal, route); err != nil {
		t.Fatal(err)
	}
	actor, ok := IdentityFromContext(normal)
	if !ok || actor.Key != id.Key || actor.SessionHash != "" {
		t.Fatal("incorrect delegated identity")
	}
	for _, v := range SnapshotHeaders(normal) {
		if identityHeaderKey(v.Key) {
			t.Fatal("identity may not be persisted")
		}
	}
	restored, err := RestoreHeaders(ctx, []HeaderValue{{Key: identityHeader, Value: "forged"}, {Key: signatureHeader, Value: "forged"}})
	if err != nil {
		t.Fatal(err)
	}
	if _, ok := IdentityFromContext(restored); ok || len(SnapshotHeaders(restored)) != 0 {
		t.Fatal("restored reserved identity")
	}
	infra := makeCall("database.Raw", future, struct{}{})
	if infra.Header.Load(identityHeader) != "" {
		t.Fatal("identity forwarded to infrastructure")
	}
	if readIdentity(makeCall(route, time.Now().Add(-time.Second), onBehalf{}), route) == nil {
		t.Fatal("expired signature accepted")
	}
	if readIdentity(makeCall(route, future, onBehalf{}), "user.Logout") == nil {
		t.Fatal("method substitution accepted")
	}
	for _, k := range []string{identityHeader, signatureHeader, HeaderFromService, HeaderCallID, HeaderReqID, deadlineHeader} {
		forged := makeCall(route, future, onBehalf{})
		forged.Header.Store(k, "modified")
		if readIdentity(forged, route) == nil {
			t.Fatalf("modified %s accepted", k)
		}
	}
	w := makeCall(route, future, onBehalf{})
	t.Setenv("AIRIM_RPC_IDENTITY_KEY", "")
	if readIdentity(w, route) == nil {
		t.Fatal("verified without a key")
	}
	if err := writeIdentity(ctx, w, route, onBehalf{}); err == nil {
		t.Fatal("issued without a key")
	}
}
