module github.com/nyan233/airim/service/user

go 1.27.3

toolchain go1.27.4

require (
	github.com/nyan233/airim/infra v0.0.0
	github.com/nyan233/airim/service/group v0.0.0
	github.com/nyan233/airim/service/media v0.0.0
	github.com/nyan233/jjs-go v0.0.0-20261124175705-bdd2556bfda1
	github.com/nyan233/littlerpc v0.4.8-0.20261216045157-c46e8493aba1
	github.com/nyan233/sokv v0.0.0-20261211113428-86bb2139134f
	github.com/nyan233/sokv/sql v0.0.0-20261211113428-86bb2139134f
	golang.org/x/crypto v0.41.0
	google.golang.org/protobuf v1.36.8
)

require (
	github.com/beorn7/perks v1.0.1 // indirect
	github.com/cespare/xxhash/v2 v2.3.0 // indirect
	github.com/jackc/pgpassfile v1.0.0 // indirect
	github.com/jackc/pgservicefile v0.0.0-20240606120523-5a60cdf6a761 // indirect
	github.com/jackc/pgx/v5 v5.7.5 // indirect
	github.com/jackc/puddle/v2 v2.2.2 // indirect
	github.com/lafikl/consistent v0.0.0-20220512074542-bdd3606bfc3e // indirect
	github.com/lesismal/llib v1.2.5 // indirect
	github.com/lesismal/nbio v1.7.2 // indirect
	github.com/minio/blake2b-simd v0.0.0-20160723061019-3f5f724cb5b1 // indirect
	github.com/munnerz/goautoneg v0.0.0-20191010083416-a7dc8b61c822 // indirect
	github.com/pelletier/go-toml/v2 v2.3.1 // indirect
	github.com/pingcap/errors v0.11.5-0.20240311024730-e056997136bb // indirect
	github.com/pingcap/failpoint v0.0.0-20240528011301-b51a646c7c86 // indirect
	github.com/pingcap/log v1.1.0 // indirect
	github.com/pingcap/tidb/pkg/parser v0.0.0-20251126154744-e4e814fdc0af // indirect
	github.com/prometheus/client_golang v1.23.2 // indirect
	github.com/prometheus/client_model v0.6.2 // indirect
	github.com/prometheus/common v0.66.1 // indirect
	github.com/prometheus/procfs v0.16.1 // indirect
	github.com/twitchyliquid64/golang-asm v0.15.1 // indirect
	github.com/valkey-io/valkey-go v1.0.69 // indirect
	github.com/zbh255/bilog v0.3.4 // indirect
	go.uber.org/atomic v1.11.0 // indirect
	go.uber.org/multierr v1.11.0 // indirect
	go.uber.org/zap v1.27.0 // indirect
	go.yaml.in/yaml/v2 v2.4.2 // indirect
	golang.org/x/sync v0.16.0 // indirect
	golang.org/x/sys v0.35.0 // indirect
	golang.org/x/text v0.28.0 // indirect
	gopkg.in/natefinch/lumberjack.v2 v2.2.1 // indirect
)

replace github.com/nyan233/airim/infra => ../../infra

replace github.com/nyan233/airim/service/group => ../group

replace github.com/nyan233/airim/service/media => ../media
