#!/usr/bin/env bash
set -euo pipefail

app=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$app"
exec "${FLUTTER:-flutter}" build ios "$@"
