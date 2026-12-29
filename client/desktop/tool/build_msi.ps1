$ErrorActionPreference = 'Stop'
$AppRoot = Split-Path $PSScriptRoot -Parent
$ReleaseDir = Join-Path $AppRoot 'build/windows/x64/runner/Release'
$OutputDir = Join-Path $AppRoot 'build/installers'
$VersionLine = Select-String -Path (Join-Path $AppRoot 'pubspec.yaml') -Pattern '^version:\s*(\d+\.\d+\.\d+)' | Select-Object -First 1
if (-not $VersionLine) { throw 'Version not found in pubspec.yaml.' }
$Version = $VersionLine.Matches[0].Groups[1].Value

if (-not (Test-Path (Join-Path $ReleaseDir 'airim_desktop.exe'))) {
  throw 'Windows Release build not found. Run tool/build_windows.ps1 first.'
}

$Wix = Get-Command wix -ErrorAction SilentlyContinue
if (-not $Wix) {
  throw 'WiX Toolset CLI not found. Install it with: dotnet tool install --global wix --version 6.0.2'
}

New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
$OutputFile = Join-Path $OutputDir "AirIM-$Version-x64.msi"
& $Wix.Source build -arch x64 -dcl high -d "ReleaseDir=$ReleaseDir" -d "AppVersion=$Version" -o $OutputFile (Join-Path $PSScriptRoot 'windows_installer.wxs')
if ($LASTEXITCODE -ne 0) { throw 'WiX MSI build failed.' }
Write-Output $OutputFile
