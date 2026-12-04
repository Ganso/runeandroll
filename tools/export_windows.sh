#!/usr/bin/env bash
# Compila Rune & Roll para Windows x86_64 (delegado en tools/export_escritorio.sh).
# Uso: ./tools/export_windows.sh
set -euo pipefail
cd "$(dirname "$0")/.."
exec bash tools/export_escritorio.sh windows
