#!/usr/bin/env bash
# Exporta Rune & Roll para escritorio (un .zip limpio por plataforma en build/dist/):
#   runeandroll-<version>-linux.zip    RuneAndRoll.x86_64
#   runeandroll-<version>-windows.zip  RuneAndRoll.exe
#   runeandroll-<version>-macos.zip    Rune & Roll.app (universal, sin notarizar)
# Además mantiene los alias build/dist/runeandroll-{linux,windows,macos}.zip.
#
# Uso:
#   ./tools/export_escritorio.sh                 # los tres
#   ./tools/export_escritorio.sh linux windows   # solo los indicados
#   RUN=1 ./tools/export_escritorio.sh linux     # compila Linux y lo arranca
set -euo pipefail
cd "$(dirname "$0")/.."

GODOT="${GODOT_BIN:-${GODOT_FP:-$HOME/bin/godot-4-fp}}"
VERSION="$(sed -n 's/^config\/version="\([^"]*\)"/\1/p' project.godot | head -1)"
VERSION="${VERSION:-0.7.0}"

TARGETS=("$@")
[ ${#TARGETS[@]} -eq 0 ] && TARGETS=(linux windows macos)

VERSION_FULL="$("$GODOT" --version | head -1)"
TEMPLATE_VERSION="$(echo "$VERSION_FULL" | cut -d. -f1-4)"
TEMPLATES="${GODOT_TEMPLATES:-$HOME/.local/share/godot/export_templates/$TEMPLATE_VERSION}"

declare -A NEED=(
	[linux]="linux_release.x86_64"
	[windows]="windows_release_x86_64.exe"
	[macos]="macos.zip"
)
missing=()
for t in "${TARGETS[@]}"; do
	if [ -z "${NEED[$t]:-}" ]; then
		echo "ERROR: destino desconocido «$t» (usa: linux, windows, macos)." >&2
		exit 1
	fi
	if [ ! -f "$TEMPLATES/${NEED[$t]}" ]; then
		missing+=("$t (${NEED[$t]})")
	fi
done
if [ ${#missing[@]} -gt 0 ]; then
	echo "ERROR: faltan plantillas de exportación en $TEMPLATES para: ${missing[*]}" >&2
	echo "Descarga Godot_v${TEMPLATE_VERSION/.stable/-stable}_export_templates.tpz y extrae 'templates/*' en \"$TEMPLATES\"." >&2
	exit 1
fi

mkdir -p build/dist
python3 tools/textos.py
timeout 300 "$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --script tests/test_reglas.gd
"$GODOT" --headless --path . --script tests/test_expedicion.gd
"$GODOT" --headless --path . --script tests/test_formas.gd

# Sincronizar versión del paquete macOS con project.godot.
sed -i -E "s/^application\/short_version=\"[^\"]*\"/application\/short_version=\"$VERSION\"/; s/^application\/version=\"[^\"]*\"/application\/version=\"$VERSION\"/" export_presets.cfg

for t in "${TARGETS[@]}"; do
	STAGE="$(mktemp -d)"
	ZIP="build/dist/runeandroll-$VERSION-$t.zip"
	ALIAS="build/dist/runeandroll-$t.zip"
	rm -f "$ZIP" "$ALIAS"
	case "$t" in
		linux)
			echo "Exportando Linux ($VERSION)..."
			timeout 600 "$GODOT" --headless --path . --export-release "Linux" "$STAGE/RuneAndRoll.x86_64"
			[ -s "$STAGE/RuneAndRoll.x86_64" ] || { echo "ERROR: falta binario Linux" >&2; rm -rf "$STAGE"; exit 1; }
			chmod +x "$STAGE/RuneAndRoll.x86_64"
			cp "$STAGE/RuneAndRoll.x86_64" "build/dist/runeandroll-$VERSION-linux.x86_64"
			(cd "$STAGE" && zip -q -9 "$OLDPWD/$ZIP" RuneAndRoll.x86_64)
			if [ "$(unzip -Z1 "$ZIP")" != "RuneAndRoll.x86_64" ]; then
				echo "ERROR: $ZIP contiene archivos inesperados" >&2; rm -rf "$STAGE"; exit 1
			fi
			;;
		windows)
			echo "Exportando Windows Desktop ($VERSION)..."
			timeout 600 "$GODOT" --headless --path . --export-release "Windows Desktop" "$STAGE/RuneAndRoll.exe"
			[ -s "$STAGE/RuneAndRoll.exe" ] || { echo "ERROR: falta binario Windows" >&2; rm -rf "$STAGE"; exit 1; }
			(cd "$STAGE" && zip -q -9 "$OLDPWD/$ZIP" RuneAndRoll.exe)
			if [ "$(unzip -Z1 "$ZIP")" != "RuneAndRoll.exe" ]; then
				echo "ERROR: $ZIP contiene archivos inesperados" >&2; rm -rf "$STAGE"; exit 1
			fi
			;;
		macos)
			echo "Exportando macOS ($VERSION)..."
			timeout 900 "$GODOT" --headless --path . --export-release "macOS" "$STAGE/runeandroll-macos.zip"
			[ -s "$STAGE/runeandroll-macos.zip" ] || { echo "ERROR: falta paquete macOS" >&2; rm -rf "$STAGE"; exit 1; }
			mv "$STAGE/runeandroll-macos.zip" "$ZIP"
			;;
	esac
	rm -rf "$STAGE"
	cp "$ZIP" "$ALIAS"
	echo "OK $t: $ZIP ($(du -h "$ZIP" | cut -f1)) · alias $ALIAS"
done

if [ "${RUN:-0}" = 1 ] && [ -x "build/dist/runeandroll-$VERSION-linux.x86_64" ]; then
	setsid "build/dist/runeandroll-$VERSION-linux.x86_64" >/dev/null 2>&1 < /dev/null &
	echo "Arrancado build/dist/runeandroll-$VERSION-linux.x86_64."
fi
