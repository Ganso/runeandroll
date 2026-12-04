#!/usr/bin/env bash
# Exporta el Android App Bundle (.aab) oficial para Google Play firmado con la clave de subida.
set -euo pipefail

cd "$(dirname "$0")/.."
AAB="build/runeandroll.aab"

GODOT="${GODOT_BIN:-$HOME/bin/godot-4-fp}"
KEYSTORE_PROP="$HOME/codigo/automatizaciones/claves/runeandroll-keystore.properties"
KEYSTORE_JKS="$HOME/codigo/automatizaciones/claves/runeandroll-upload.jks"

if [ ! -f "$KEYSTORE_PROP" ] || [ ! -f "$KEYSTORE_JKS" ]; then
    echo "ERROR: No se encuentran las credenciales de firma en $KEYSTORE_PROP / $KEYSTORE_JKS" >&2
    exit 1
fi

STORE_PASS=$(grep -E "^storePassword=" "$KEYSTORE_PROP" | cut -d= -f2)
KEY_ALIAS=$(grep -E "^keyAlias=" "$KEYSTORE_PROP" | cut -d= -f2)

export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$KEYSTORE_JKS"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="$KEY_ALIAS"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$STORE_PASS"

python3 tools/textos.py
"$GODOT" --headless --path . --script tests/test_reglas.gd
mkdir -p build
rm -f "$AAB"

echo "--> Exportando 'Android Play' en Godot..."
"$GODOT" --headless --path . --export-release "Android Play" "$AAB" 2>&1 | grep -v "^$" | grep -E "ERROR|error|Export|BUILD" || true

[ -f "$AAB" ] || { echo "ERROR: No se ha generado $AAB" >&2; exit 1; }

SIGNER=$(jarsigner -verify -verbose -certs "$AAB" | grep "CN=" | head -1 || true)
[ -n "$SIGNER" ] || { echo "ERROR: El AAB generado no está firmado." >&2; exit 1; }

echo "✓ AAB generado y firmado: $AAB ($(du -h "$AAB" | cut -f1))"
echo "  Firmado por: $SIGNER"
