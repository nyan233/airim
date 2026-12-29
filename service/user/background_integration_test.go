package user

import (
	"testing"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/user/client/pb"
)

func TestBackgroundUpgradeAndReload(t *testing.T) {
	dbtest.Isolate(t)
	ctx := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: "1", RBACKey: "im:1"})
	orm, err := db.Open(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer orm.Close()
	if err = orm.Migrate(ctx, `CREATE TABLE users (
  id INTEGER PRIMARY KEY, account TEXT, password_hash TEXT, name TEXT, avatar_url TEXT, avatar_file_id TEXT,
  gender TEXT, signature TEXT, mood TEXT, created_at INTEGER, updated_at INTEGER)`,
		`INSERT INTO users VALUES (1, 'sample', '', 'A', '', '', '', 'old', '', 1, 1)`); err != nil {
		t.Fatal(err)
	}
	for range 2 {
		if err = migrate(ctx, orm); err != nil {
			t.Fatal(err)
		}
	}
	s := &Server{orm: orm, store: &databaseStore{orm: orm}, now: time.Now, uploader: &fakeUploader{}}
	previous, err := s.GetMyProfile(ctx, &pb.GetMyProfileRequest{})
	if err != nil || previous.Profile.Background != nil || previous.Profile.Signature != "old" {
		t.Fatalf("before edit: %v %v", previous, err)
	}
	for _, change := range []*pb.ProfileBackground{{Palette: "blue", Pattern: "bubbles"}, {FileId: "background-file"}, {Palette: "default"}} {
		saved, err := s.UpdateProfile(ctx, &pb.UpdateProfileRequest{Background: change})
		if err != nil {
			t.Fatal(err)
		}
		visible, err := s.GetProfile(ctx, &pb.GetProfileRequest{UserId: 1})
		if err != nil || visible.Profile.BackgroundUpdatedAt < 1_000_000_000_000 || visible.Profile.Background.GetPalette() != change.Palette ||
			visible.Profile.Background.GetPattern() != change.Pattern || visible.Profile.Background.GetFileId() != change.FileId ||
			(visible.Profile.Background.GetPreviewUrl() != "") != (change.FileId != "") || saved.Profile.Signature != "old" {
			t.Fatalf("after edit: %v %v", visible, err)
		}
	}
}
