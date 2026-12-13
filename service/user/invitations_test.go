package user

import (
	"context"
	"errors"
	"testing"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
)

func TestRegisterInvitationErrors(t *testing.T) {
	for _, tc := range []struct {
		name string
		code string
		row  *model.InvitationCode
		want pb.ErrorCode
	}{
		{name: "missing", want: pb.ErrorCode_USER_INVITATION_CODE_INVALID},
		{name: "malformed", code: "0123456789ABCDEG", want: pb.ErrorCode_USER_INVITATION_CODE_INVALID},
		{name: "unknown", code: "000000000000dead", want: pb.ErrorCode_USER_INVITATION_CODE_INVALID},
		{name: "used", code: testInvitation, row: &model.InvitationCode{UsedByUserId: 12}, want: pb.ErrorCode_USER_INVITATION_CODE_USED},
		{name: "disabled", code: testInvitation, row: &model.InvitationCode{Disabled: true}, want: pb.ErrorCode_USER_INVITATION_CODE_DISABLED},
	} {
		t.Run(tc.name, func(t *testing.T) {
			server, store, _ := newTestServer(t)
			if tc.row != nil {
				store.invitations[tc.code] = tc.row
			}
			out, err := server.Register(t.Context(), &pb.RegisterRequest{
				Account: testAccount, Password: testPassword, InvitationCode: tc.code,
			})
			out, err = rpcResult(t.Context(), out, err)
			if err != nil {
				t.Fatal(err)
			}
			var remote *rpc.RemoteError
			if err := out.RPCError(); !errors.As(err, &remote) || remote.Source != "user" || remote.Code != int32(tc.want) || remote.Message == "" {
				t.Fatalf("register error = %v, want user %v", err, tc.want)
			}
			if len(store.users) != 0 || len(store.sessions) != 0 {
				t.Fatal("invalid registration created a user or session")
			}
		})
	}
}

func TestInvitationAdministrationRejectsNonAdminCaller(t *testing.T) {
	ctx := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: "gateway"})
	server := &Server{}
	_, generateErr := server.AdminGenerateInvitationCodes(ctx, &pb.AdminGenerateInvitationCodesRequest{CreatedByAdminId: 1})
	_, listErr := server.AdminListInvitationCodes(ctx, &pb.AdminListInvitationCodesRequest{})
	_, disableErr := server.AdminDisableInvitationCode(ctx, &pb.AdminDisableInvitationCodeRequest{Code: testInvitation})
	for _, err := range []error{generateErr, listErr, disableErr} {
		var remote *rpc.RemoteError
		if !errors.As(err, &remote) || remote.Source != "user" || remote.Code != int32(pb.ErrorCode_USER_FORBIDDEN) {
			t.Fatalf("administration error = %v, want user USER_FORBIDDEN", err)
		}
	}
}

type failingSessionStore struct {
	Store
	err error
}

func (s failingSessionStore) InsertSession(context.Context, *model.Session) error {
	return s.err
}

func TestRegisterKeepsInvitationConsumedWhenSessionFails(t *testing.T) {
	ctx := t.Context()
	server, store, _ := newTestServer(t)
	unavailable := errors.New("session storage unavailable")
	server.store = failingSessionStore{Store: store, err: unavailable}
	_, err := server.Register(ctx, &pb.RegisterRequest{
		Account: testAccount, Password: testPassword, InvitationCode: testInvitation,
	})
	if !errors.Is(err, unavailable) {
		t.Fatalf("Register() returned %v, want %v", err, unavailable)
	}
	if store.invitations[testInvitation].UsedByUserId <= 0 {
		t.Fatal("registration did not consume invitation before issuing session")
	}
	server.store = store
	if _, err := server.Login(ctx, &pb.LoginRequest{Account: testAccount, Password: testPassword}); err != nil {
		t.Fatalf("Login() after session storage recovery: %v", err)
	}
}
