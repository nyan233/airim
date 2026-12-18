module github.com/nyan233/airim/service/call

go 1.27.3

toolchain go1.27.4

require (
	github.com/alicebob/miniredis/v2 v2.35.0
	github.com/nyan233/airim/infra v0.0.0
	github.com/nyan233/airim/service/contact v0.0.0
	github.com/nyan233/airim/service/message v0.0.0
	github.com/nyan233/airim/service/user v0.0.0
	github.com/nyan233/jjs-go v0.0.0-20261124175705-bdd2556bfda1
	github.com/nyan233/littlerpc v0.4.8-0.20261216045157-c46e8493aba1
	github.com/valkey-io/valkey-go v1.0.69
	google.golang.org/protobuf v1.36.8
)

require (
	github.com/beorn7/perks v1.0.1 // indirect
	github.com/cespare/xxhash/v2 v2.3.0 // indirect
	github.com/lafikl/consistent v0.0.0-20220512074542-bdd3606bfc3e // indirect
	github.com/lesismal/llib v1.2.5 // indirect
	github.com/lesismal/nbio v1.7.2 // indirect
	github.com/minio/blake2b-simd v0.0.0-20160723061019-3f5f724cb5b1 // indirect
	github.com/munnerz/goautoneg v0.0.0-20191010083416-a7dc8b61c822 // indirect
	github.com/prometheus/client_golang v1.23.2 // indirect
	github.com/prometheus/client_model v0.6.2 // indirect
	github.com/prometheus/common v0.66.1 // indirect
	github.com/prometheus/procfs v0.16.1 // indirect
	github.com/twitchyliquid64/golang-asm v0.15.1 // indirect
	github.com/yuin/gopher-lua v1.1.1 // indirect
	github.com/zbh255/bilog v0.3.4 // indirect
	go.yaml.in/yaml/v2 v2.4.2 // indirect
	golang.org/x/crypto v0.41.0 // indirect
	golang.org/x/sys v0.35.0 // indirect
)

replace github.com/nyan233/airim/infra => ../../infra

replace github.com/nyan233/airim/service/contact => ../contact

replace github.com/nyan233/airim/service/user => ../user

replace github.com/nyan233/airim/service/group => ../group

replace github.com/nyan233/airim/service/media => ../media

replace github.com/nyan233/airim/service/key => ../key

replace github.com/nyan233/airim/service/message => ../message
