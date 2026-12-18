module github.com/nyan233/airim/client

go 1.27.3

toolchain go1.27.4

require (
	github.com/boombuler/barcode v1.0.2
	github.com/coder/websocket v1.8.14
	github.com/eclipse/paho.mqtt.golang v1.4.3
	github.com/gdamore/tcell/v2 v2.8.1
	github.com/makiuchi-d/gozxing v0.1.1
	github.com/nyan233/airim/infra v0.0.0
	github.com/nyan233/airim/service/bot v0.0.0
	github.com/nyan233/airim/service/call v0.0.0
	github.com/nyan233/airim/service/contact v0.0.0
	github.com/nyan233/airim/service/group v0.0.0
	github.com/nyan233/airim/service/key v0.0.0
	github.com/nyan233/airim/service/media v0.0.0
	github.com/nyan233/airim/service/message v0.0.0
	github.com/nyan233/airim/service/timeline v0.0.0
	github.com/nyan233/airim/service/user v0.0.0
	github.com/nyan233/jjs-go v0.0.0-20261124175705-bdd2556bfda1
	github.com/rivo/uniseg v0.4.3
	golang.org/x/crypto v0.41.0
	golang.org/x/net v0.43.0
	golang.org/x/term v0.34.0
	google.golang.org/protobuf v1.36.8
)

require (
	github.com/gdamore/encoding v1.0.1 // indirect
	github.com/gorilla/websocket v1.5.3 // indirect
	github.com/lucasb-eyer/go-colorful v1.2.0 // indirect
	github.com/mattn/go-runewidth v0.0.16 // indirect
	github.com/twitchyliquid64/golang-asm v0.15.1 // indirect
	golang.org/x/sync v0.16.0 // indirect
	golang.org/x/sys v0.35.0 // indirect
	golang.org/x/text v0.28.0 // indirect
	golang.org/x/xerrors v0.0.0-20200804184101-5ec99f83aff1 // indirect
)

replace github.com/nyan233/airim/service/user => ../service/user

replace github.com/nyan233/airim/service/contact => ../service/contact

replace github.com/nyan233/airim/service/group => ../service/group

replace github.com/nyan233/airim/service/key => ../service/key

replace github.com/nyan233/airim/service/media => ../service/media

replace github.com/nyan233/airim/service/message => ../service/message

replace github.com/nyan233/airim/infra => ../infra

replace github.com/nyan233/airim/service/timeline => ../service/timeline

replace github.com/nyan233/airim/service/bot => ../service/bot

replace github.com/nyan233/airim/service/call => ../service/call
