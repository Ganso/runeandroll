#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_BIN:-$HOME/bin/godot-4-fp}"
SDK="${ANDROID_HOME:-$HOME/Android/Sdk}"
APK="${1:-build/dist/runeandroll-android.apk}"
PRESET="${2:-Android}"
mkdir -p "$(dirname "$APK")"

timeout 180 "$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --script tests/test_reglas.gd
"$GODOT" --headless --path . --export-debug "$PRESET" "$APK" 2>&1 | grep -v "^$" | grep -E "ERROR|error|savepack|Export" || true
[ -f "$APK" ] || { echo "ERROR: no se ha generado $APK" >&2; exit 1; }

AAPT=$(ls -d "$SDK"/build-tools/*/aapt2 | sort -V | tail -1)
MANIFEST=$("$AAPT" dump permissions "$APK")
PERMS=$(echo "$MANIFEST" | grep "uses-permission" || true)
if [[ "$PERMS" != "uses-permission: name='android.permission.VIBRATE'" ]]; then
    "$AAPT" dump permissions "$APK" >&2
    echo "ERROR: Solo se admite el permiso de vibración." >&2
    exit 1
fi
if ! "$AAPT" dump xmltree --file AndroidManifest.xml "$APK" | grep -E "allowBackup" | grep -qE "true|0xffffffff"; then
    echo "ERROR: el APK no permite allowBackup." >&2
    exit 1
fi
echo "APK OK: $APK ($(du -h "$APK" | cut -f1)), solo VIBRATE, allowBackup=true"
