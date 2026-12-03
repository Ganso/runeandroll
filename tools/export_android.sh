#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_BIN:-$HOME/bin/godot-4-fp}"
SDK="${ANDROID_HOME:-$HOME/Android/Sdk}"
APK="${1:-build/dist/runeandroll-android.apk}"
mkdir -p "$(dirname "$APK")"

timeout 180 "$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --script tests/test_reglas.gd
"$GODOT" --headless --path . --export-debug "Android" "$APK" 2>&1 | grep -v "^$" | grep -E "ERROR|error|savepack|Export" || true
[ -f "$APK" ] || { echo "ERROR: no se ha generado $APK" >&2; exit 1; }

AAPT=$(ls -d "$SDK"/build-tools/*/aapt2 | sort -V | tail -1)
PERMS=$("$AAPT" dump permissions "$APK" | grep -c "uses-permission" || true)
if [ "$PERMS" != "0" ]; then
    "$AAPT" dump permissions "$APK" >&2
    echo "ERROR: el APK pide permisos; Rune & Roll es offline y no pide ninguno." >&2
    exit 1
fi
if ! "$AAPT" dump xmltree --file AndroidManifest.xml "$APK" | grep -E "allowBackup" | grep -qE "true|0xffffffff"; then
    echo "ERROR: el APK no permite allowBackup." >&2
    exit 1
fi
echo "APK OK: $APK ($(du -h "$APK" | cut -f1)), 0 permisos, allowBackup=true"
