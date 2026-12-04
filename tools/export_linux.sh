#!/usr/bin/env bash
# Compila Rune & Roll para Linux x86_64 (delegado en tools/export_escritorio.sh).
# Uso: ./tools/export_linux.sh   |   RUN=1 ./tools/export_linux.sh
set -euo pipefail
cd "$(dirname "$0")/.."
exec bash tools/export_escritorio.sh linux
