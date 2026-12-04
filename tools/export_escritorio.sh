#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_BIN:-$HOME/bin/godot-4-fp}"

mkdir -p build/dist/linux build/dist/windows

timeout 180 "$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --script tests/test_reglas.gd
"$GODOT" --headless --path . --script tests/test_expedicion.gd
"$GODOT" --headless --path . --script tests/test_formas.gd

echo "Exportando Linux..."
rm -rf build/dist/linux/* build/dist/runeandroll-linux.zip
"$GODOT" --headless --path . --export-release "Linux" build/dist/linux/RuneAndRoll.x86_64
[ -f build/dist/linux/RuneAndRoll.x86_64 ] || { echo "ERROR: falta binario Linux" >&2; exit 1; }
chmod +x build/dist/linux/RuneAndRoll.x86_64
(cd build/dist/linux && zip -rq ../runeandroll-linux.zip .)

echo "Exportando Windows Desktop..."
rm -rf build/dist/windows/* build/dist/runeandroll-windows.zip
"$GODOT" --headless --path . --export-release "Windows Desktop" build/dist/windows/RuneAndRoll.exe
[ -f build/dist/windows/RuneAndRoll.exe ] || { echo "ERROR: falta binario Windows" >&2; exit 1; }
(cd build/dist/windows && zip -rq ../runeandroll-windows.zip .)

echo "Exportando macOS..."
rm -f build/dist/runeandroll-macos.zip
"$GODOT" --headless --path . --export-release "macOS" build/dist/runeandroll-macos.zip
[ -f build/dist/runeandroll-macos.zip ] || { echo "ERROR: falta paquete macOS" >&2; exit 1; }

echo "Exportaciones de escritorio OK:"
ls -lh build/dist/runeandroll-linux.zip build/dist/runeandroll-windows.zip build/dist/runeandroll-macos.zip
