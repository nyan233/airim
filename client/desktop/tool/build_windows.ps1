$ErrorActionPreference = 'Stop'
$AppRoot = Split-Path $PSScriptRoot -Parent
Push-Location (Split-Path $AppRoot -Parent)
try {
  New-Item -ItemType Directory -Force "$AppRoot/native" | Out-Null
  $env:CGO_ENABLED = '1'
  $env:GOARCH = 'amd64'
  go build -trimpath '-ldflags=-s -w' -buildmode=c-shared -o "$AppRoot/native/airim.dll" ./cmd/airim-c
  if ($LASTEXITCODE -ne 0) { throw 'Go core build failed; install Go and MinGW-w64 gcc.' }
  Set-Location $AppRoot
  go -C .. build -trimpath '-ldflags=-s -w -H=windowsgui' -o "$AppRoot/native/airim-host.exe" ./cmd/airim-desktop
  if ($LASTEXITCODE -ne 0) { throw 'Go desktop host build failed.' }
  flutter build windows --release @args
  if ($LASTEXITCODE -ne 0) { throw 'Flutter build failed.' }
} finally { Pop-Location }
