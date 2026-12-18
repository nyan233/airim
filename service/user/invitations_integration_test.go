//go:build integration

package user

import (
	"context"
	"errors"
	"strings"
	"testing"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
)

// TestInvitationTransactions requires disposable PostgreSQL databases. Each server
// uses a separate ORM to exercise the same path as independent user processes.
func TestInvitationTransactions(t *testing.T) {
	dbtest.Isolate(t)
	ctx, cancel := context.WithTimeout(t.Context(), 20*time.Second)
	defer cancel()
	orm, err := db.Open(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer orm.Close()
	if err := migrate(ctx, orm); err != nil {
		t.Fatal(err)
	}
	sessions := &testSessions{}
	newUserServer := func(orm *db.ORM) *Server {
		store := &databaseStore{orm: orm}
		server := newServer(store, nil, serverConfig{sessionTTL: time.Hour})
		server.orm = orm
		server.setSession = sessions.Set
		server.revokeSession = func(context.Context, string) error { return nil }
		return server
	}
	first := newUserServer(orm)
	otherORM, err := db.Open(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer otherORM.Close()
	second := newUserServer(otherORM)
	adminCtx := rpc.WithHeaders(ctx, rpc.Headers{FromService: "admin"})
	generated, err := first.AdminGenerateInvitationCodes(adminCtx, &pb.AdminGenerateInvitationCodesRequest{Count: 4, CreatedByAdminId: 8})
	if err != nil {
		t.Fatal(err)
	}
	rows := generated.GetInvitations()
	if len(rows) != 4 {
		t.Fatalf("generated %d invitations, want 4", len(rows))
	}
	seen := make(map[string]bool, len(rows))
	for _, row := range rows {
		code, err := normalizeInvitationCode(row.GetCode())
		if err != nil || code != row.GetCode() || seen[code] || row.GetCreatedByAdminId() != 8 || row.GetCreatedAt() == 0 {
			t.Fatal("generated invitation has invalid metadata")
		}
		seen[code] = true
	}
	firstCode, spareCode, raceCode, reusedCode := rows[0].Code, rows[1].Code, rows[2].Code, rows[3].Code

	defaultBatch, err := first.AdminGenerateInvitationCodes(adminCtx, &pb.AdminGenerateInvitationCodesRequest{CreatedByAdminId: 8})
	if err != nil || len(defaultBatch.GetInvitations()) != 1 {
		t.Fatalf("default generation count = %d (%v), want 1", len(defaultBatch.GetInvitations()), err)
	}
	maxBatch, err := first.AdminGenerateInvitationCodes(adminCtx, &pb.AdminGenerateInvitationCodesRequest{Count: 100, CreatedByAdminId: 8})
	if err != nil || len(maxBatch.GetInvitations()) != 100 {
		t.Fatalf("maximum generation count = %d (%v), want 100", len(maxBatch.GetInvitations()), err)
	}
	if _, err := first.AdminGenerateInvitationCodes(adminCtx, &pb.AdminGenerateInvitationCodesRequest{Count: 101, CreatedByAdminId: 8}); !errors.Is(err, ErrInvalidArgument) {
		t.Fatalf("oversized generation request returned %v, want ErrInvalidArgument", err)
	}
	if _, err := first.AdminGenerateInvitationCodes(adminCtx, &pb.AdminGenerateInvitationCodesRequest{}); !errors.Is(err, ErrInvalidArgument) {
		t.Fatalf("missing actor returned %v, want ErrInvalidArgument", err)
	}

	page, err := first.AdminListInvitationCodes(adminCtx, &pb.AdminListInvitationCodesRequest{})
	if err != nil || len(page.GetInvitations()) != 25 || page.GetNextAfterCode() != page.GetInvitations()[24].GetCode() {
		t.Fatalf("default page has %d rows, returned error %v", len(page.GetInvitations()), err)
	}
	next, err := first.AdminListInvitationCodes(adminCtx, &pb.AdminListInvitationCodesRequest{AfterCode: page.GetNextAfterCode(), Limit: 1})
	if err != nil || len(next.GetInvitations()) != 1 || next.GetInvitations()[0].GetCode() <= page.GetNextAfterCode() {
		t.Fatalf("next page has %d rows, returned error %v", len(next.GetInvitations()), err)
	}

	for _, request := range []*pb.AdminListInvitationCodesRequest{
		{Limit: 101},
		{AfterCode: "ZZZZZZZZZZZZZZZZ"},
		{State: "unknown"},
	} {
		if _, err := first.AdminListInvitationCodes(adminCtx, request); !errors.Is(err, ErrInvalidArgument) {
			t.Fatalf("invalid pagination or filter %v returned %v, want ErrInvalidArgument", request, err)
		}
	}

	// Follow both a persisted collision and a collision within the batch
	// with fresh candidates.
	discarded, replacementOne, replacementTwo := randomInvitationCode(), randomInvitationCode(), randomInvitationCode()
	candidates := []string{firstCode, replacementOne, replacementOne, replacementTwo}
	replacements, err := first.generateInvitationCodes(adminCtx, 2, 8, func() string {
		candidate := candidates[0]
		candidates = candidates[1:]
		return candidate
	})
	if err != nil || len(replacements) != 2 || replacements[0].GetCode() != replacementOne || replacements[1].GetCode() != replacementTwo {
		t.Fatalf("collision retry returned %d rows (%v), want both replacements", len(replacements), err)
	}
	candidate := discarded
	failedBatch, err := first.generateInvitationCodes(adminCtx, 2, 8, func() string {
		out := candidate
		candidate = firstCode
		return out
	})
	if err == nil || len(failedBatch) != 0 {
		t.Fatal("exhausted generation exposed an uncommitted partial batch")
	}
	rolledBack, err := db.First[model.InvitationCode](ctx, orm, equals("code", discarded))
	if err != nil || rolledBack != nil {
		t.Fatalf("failed batch inserted a partial result: %v", err)
	}
	register := func(server *Server, account, code string) (*pb.AuthResponse, error) {
		return server.Register(ctx, &pb.RegisterRequest{Account: account, Password: testPassword, InvitationCode: code})
	}
	lookup := func(code, state string) *pb.InvitationCode {
		t.Helper()
		out, err := first.AdminListInvitationCodes(adminCtx, &pb.AdminListInvitationCodesRequest{Code: code, State: state})
		if err != nil || len(out.GetInvitations()) != 1 {
			t.Fatalf("expected one invitation in state %q, got %d (%v)", state, len(out.GetInvitations()), err)
		}
		return out.Invitations[0]
	}

	registered, err := register(first, "it_"+firstCode, " "+strings.ToUpper(firstCode)+" ")
	if err != nil {
		t.Fatal(err)
	}
	used := lookup(firstCode, "used")
	if used.GetUsedByUserId() != registered.GetProfile().GetId() || used.GetUsedAt() == 0 {
		t.Fatal("registration did not record the consuming user and timestamp")
	}
	if _, err := register(second, "it_"+firstCode, spareCode); !errors.Is(err, ErrConflict) {
		t.Fatalf("duplicate registration error = %v, want ErrConflict", err)
	}
	lookup(spareCode, "available")
	if _, err := register(second, "it_"+spareCode, spareCode); err != nil {
		t.Fatalf("register with invitation from failed duplicate request: %v", err)
	}

	// Race two registrations for a single invitation.
	start := make(chan struct{})
	results := make(chan error, 2)
	go func() {
		<-start
		_, err := register(first, "a_"+reusedCode, reusedCode)
		results <- err
	}()
	go func() {
		<-start
		_, err := register(second, "b_"+reusedCode, reusedCode)
		results <- err
	}()
	close(start)
	a, b := <-results, <-results
	if !(a == nil && errors.Is(b, ErrInvitationCodeUsed) || b == nil && errors.Is(a, ErrInvitationCodeUsed)) {
		t.Fatalf("simultaneous registration errors = (%v, %v)", a, b)
	}
	used = lookup(reusedCode, "used")
	var accounts []model.User
	for _, prefix := range []string{"a_", "b_"} {
		account, err := first.store.UserByAccount(ctx, prefix+reusedCode)
		if errors.Is(err, ErrNotFound) {
			continue
		}
		if err != nil {
			t.Fatal(err)
		}
		accounts = append(accounts, *account)
	}
	if len(accounts) != 1 || accounts[0].Id != used.GetUsedByUserId() {
		t.Fatal("simultaneous registration did not commit exactly one account and its invitation")
	}

	// The unique account index also fences two different invitations trying
	// to create the same account. The rejected request leaves its code unused.
	start = make(chan struct{})
	sameAccount := "same_" + raceCode
	oneDone := make(chan error, 1)
	twoDone := make(chan error, 1)
	go func() {
		<-start
		_, err := register(first, sameAccount, replacementOne)
		oneDone <- err
	}()
	go func() {
		<-start
		_, err := register(second, sameAccount, replacementTwo)
		twoDone <- err
	}()
	close(start)
	oneErr, twoErr := <-oneDone, <-twoDone
	switch {
	case oneErr == nil && errors.Is(twoErr, ErrConflict):
		lookup(replacementOne, "used")
		lookup(replacementTwo, "available")
	case twoErr == nil && errors.Is(oneErr, ErrConflict):
		lookup(replacementTwo, "used")
		lookup(replacementOne, "available")
	default:
		t.Fatalf("concurrent requests for same account: (%v, %v)", oneErr, twoErr)
	}

	start = make(chan struct{})
	registerDone := make(chan error, 1)
	disableDone := make(chan error, 1)
	disableReq := &pb.AdminDisableInvitationCodeRequest{Code: raceCode}
	go func() {
		<-start
		_, err := register(first, "it_"+raceCode, raceCode)
		registerDone <- err
	}()
	go func() {
		<-start
		_, err := second.AdminDisableInvitationCode(adminCtx, disableReq)
		disableDone <- err
	}()
	close(start)
	regErr, disableErr := <-registerDone, <-disableDone
	switch {
	case regErr == nil && errors.Is(disableErr, ErrInvitationCodeUsed):
		lookup(raceCode, "used")
	case disableErr == nil && errors.Is(regErr, ErrInvitationCodeDisabled):
		disabled := lookup(raceCode, "disabled")
		repeated, err := second.AdminDisableInvitationCode(adminCtx, disableReq)
		if err != nil || disabled.GetDisabledAt() == 0 || disabled.GetDisabledAt() != repeated.GetInvitation().GetDisabledAt() {
			t.Fatalf("repeating disable did not preserve the disabled state: %v", err)
		}
		if _, err := first.store.UserByAccount(ctx, "it_"+raceCode); !errors.Is(err, ErrNotFound) {
			t.Fatalf("disabled invitation committed an account: %v", err)
		}
	default:
		t.Fatalf("register vs disable errors = (%v, %v)", regErr, disableErr)
	}
}
