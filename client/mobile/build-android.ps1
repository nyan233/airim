param([Parameter(Mandatory = $true)][string]$OutputDir)

$ErrorActionPreference = 'Stop'
$Ndk = $env:ANDROID_NDK_HOME
if (-not $Ndk) { $Ndk = $env:ANDROID_NDK_ROOT }
if (-not $Ndk) { throw 'Set ANDROID_NDK_HOME to the Android NDK directory.' }

$Client = Split-Path $PSScriptRoot -Parent
$Toolchain = Join-Path $Ndk 'toolchains/llvm/prebuilt/windows-x86_64/bin'
$env:CGO_ENABLED = '1'
$env:GOOS = 'android'
$env:GOFLAGS = (($env:GOFLAGS, '-buildvcs=false' | Where-Object { $_ }) -join ' ')

foreach ($Target in @(
  @{ Abi = 'arm64-v8a'; Arch = 'arm64'; Compiler = 'aarch64-linux-android24-clang.cmd' },
  @{ Abi = 'x86_64'; Arch = 'amd64'; Compiler = 'x86_64-linux-android24-clang.cmd' }
)) {
  $Compiler = Join-Path $Toolchain $Target.Compiler
  if (-not (Test-Path $Compiler)) { throw "Android compiler not found: $Compiler" }
  $Destination = Join-Path $OutputDir $Target.Abi
  New-Item -ItemType Directory -Path $Destination -Force | Out-Null
  $env:GOARCH = $Target.Arch
  $env:CC = $Compiler
  go -C $Client build -buildmode=c-shared '-ldflags=-extldflags=-Wl,-z,max-page-size=16384' -o (Join-Path $Destination 'libairim.so') ./cmd/airim-c
  if ($LASTEXITCODE -ne 0) { throw "Go Android core build failed for $($Target.Abi)." }
}
