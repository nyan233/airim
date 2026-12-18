package user

import (
	"context"
	"errors"
	"fmt"
	"net/url"
	"os"
	"strings"
	"sync/atomic"
	"time"

	database "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/metrics"
	"github.com/nyan233/airim/infra/rpc"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	permission "github.com/nyan233/airim/infra/service/permission/client"
	storage "github.com/nyan233/airim/infra/service/storage/client"
	storagepb "github.com/nyan233/airim/infra/service/storage/client/pb"
	"github.com/nyan233/airim/infra/session"
	group "github.com/nyan233/airim/service/group/client"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
)

const (
	defaultSessionTTL = 30 * 24 * time.Hour
	defaultStorageURL = "http://localhost:8081"
	maxAvatarBytes    = 5 << 20
	maxAvatarURLBytes = 2048
)

var (
	// ErrInvalidArgument reports a request rejected before touching storage.
	ErrInvalidArgument = errors.New("invalid argument")
	// ErrNotFound reports a missing user record.
	ErrNotFound = errors.New("not found")
	// ErrUnauthenticated reports a missing, invalid or expired session token.
	ErrUnauthenticated = errors.New("unauthenticated")
	// ErrConflict reports a uniqueness conflict such as a duplicate account.
	ErrConflict = errors.New("conflict")
)

type avatarUploader interface {
	ApplyUpload(context.Context, *storagepb.ApplyUploadRequest) (*storagepb.ApplyUploadResponse, error)
}

type serverConfig struct {
	sessionTTL        time.Duration
	storageApplyToken string
	avatarBase        *url.URL
	maxAvatarBytes    int64
}

// Server implements the user RPC methods. Create it with NewFromEnv or the
// package-internal constructor used by tests.
type Server struct {
	permissions    *permission.Client
	setSession     func(context.Context, *session.Session, time.Duration) (string, error)
	revokeSession  func(context.Context, string) error
	closeSessions  func()
	discoveryKey   []byte
	contactIssuer  string
	qrTTL          time.Duration
	store          Store
	orm            *database.ORM
	mqtt           *mqtt.Client
	groups         *group.Client
	mqttURL        string
	uploader       avatarUploader
	config         serverConfig
	now            func() time.Time
	sessionsIssued atomic.Uint64
	loginRejected  atomic.Uint64
}

func newServer(store Store, uploader avatarUploader, config serverConfig) *Server {
	return &Server{store: store, uploader: uploader, config: config, now: time.Now}
}

// NewFromEnv builds the production server from environment variables, applies
// the PostgreSQL schema and returns the handler ready for
// Serve.
func NewFromEnv(ctx context.Context) (_ *Server, err error) {
	sessionTTL, err := sessionTTLFromEnv()
	if err != nil {
		return nil, err
	}
	avatarBase, err := storageBaseURL(os.Getenv("AIRIM_STORAGE_PUBLIC_URL"))
	if err != nil {
		return nil, err
	}
	config := serverConfig{
		sessionTTL:        sessionTTL,
		storageApplyToken: os.Getenv("AIRIM_STORAGE_APPLY_TOKEN"),
		avatarBase:        avatarBase,
		maxAvatarBytes:    maxAvatarBytes,
	}
	orm, err := database.Open(ctx)
	if err != nil {
		return nil, err
	}
	defer func() {
		if err != nil {
			_ = orm.Close()
		}
	}()
	mqttURL := os.Getenv("AIRIM_MQTT_PUBLIC_URL")
	if mqttURL != "" {
		endpoint, err := url.Parse(mqttURL)
		if err != nil || endpoint.Hostname() == "" || endpoint.User != nil || endpoint.Fragment != "" ||
			(endpoint.Scheme != "ws" && endpoint.Scheme != "wss") {
			return nil, fmt.Errorf("AIRIM_MQTT_PUBLIC_URL must be a ws or wss URL")
		}
	}
	if err := migrate(ctx, orm); err != nil {
		return nil, fmt.Errorf("migrate user schema: %w", err)
	}
	store := &databaseStore{orm: orm}
	// An empty address uses on-demand service discovery.
	uploader := storage.NewClient(os.Getenv("AIRIM_STORAGE_ADDR"))
	server := newServer(store, uploader, config)
	server.orm = orm
	// Minimal installations without a permission service use the IM default.
	if _, err := rpc.Port("permission", "rpc"); err == nil {
		server.permissions = permission.NewClient(os.Getenv("AIRIM_PERMISSION_ADDR"))
	}
	if err := server.initDiscovery(ctx); err != nil {
		return nil, err
	}
	sessions, err := session.Open()
	if err != nil {
		return nil, err
	}
	server.setSession = func(ctx context.Context, v *session.Session, ttl time.Duration) (string, error) {
		return session.Set(ctx, sessions, v, ttl)
	}
	server.revokeSession = func(ctx context.Context, digest string) error {
		return session.RevokeHash(ctx, sessions, digest)
	}
	server.closeSessions = sessions.Close
	server.mqttURL = mqttURL
	server.mqtt = mqtt.NewClient(os.Getenv("AIRIM_MQTT_ADDR"))
	server.groups = group.NewClient(os.Getenv("AIRIM_GROUP_ADDR"))
	metrics.Register(ctx,
		metrics.Counter("user_sessions_issued_total", "Session tokens issued after registration or login.", func() float64 { return float64(server.sessionsIssued.Load()) }),
		metrics.Counter("user_login_rejected_total", "Logins rejected for invalid credentials.", func() float64 { return float64(server.loginRejected.Load()) }),
	)
	return server, nil
}

func (s *Server) Close() {
	s.closeSessions()
	_ = s.orm.Close()
}

func sessionTTLFromEnv() (time.Duration, error) {
	raw := os.Getenv("AIRIM_SESSION_TTL")
	if raw == "" {
		return defaultSessionTTL, nil
	}
	ttl, err := time.ParseDuration(raw)
	if err != nil || ttl < time.Second {
		return 0, fmt.Errorf("invalid AIRIM_SESSION_TTL %q", raw)
	}
	return ttl, nil
}

func storageBaseURL(raw string) (*url.URL, error) {
	if raw == "" {
		raw = defaultStorageURL
	}
	base, err := url.Parse(raw)
	if err != nil || base.Hostname() == "" || (base.Scheme != "http" && base.Scheme != "https") ||
		base.User != nil || base.RawQuery != "" || base.ForceQuery || base.Fragment != "" {
		return nil, fmt.Errorf("AIRIM_STORAGE_PUBLIC_URL must be an HTTP or HTTPS base URL")
	}
	base.Path = trimTrailingSlash(base.Path)
	return base, nil
}

func trimTrailingSlash(value string) string {
	for len(value) > 0 && value[len(value)-1] == '/' {
		value = value[:len(value)-1]
	}
	return value
}

func (s *Server) toProfile(user *model.User) *pb.Profile {
	return &pb.Profile{
		Id:        user.Id,
		IsBot:     strings.HasPrefix(user.Account, "bot:"),
		Name:      user.Name,
		AvatarUrl: user.AvatarUrl,
		Gender:    user.Gender,
		Signature: user.Signature,
		Mood:      user.Mood,
		CreatedAt: user.CreatedAt,
		UpdatedAt: user.UpdatedAt,
	}
}
