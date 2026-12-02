#!/usr/bin/env bash
# Copies the full-resolution originals (tools/arte/generado/: ComfyUI pictures, Hunyuan3D meshes,
# Blender renders and .blend files, all outside git) to the NAS, so nothing generated is ever lost.
# Never deletes on the NAS. comfy.py calls it after every batch.
#   bash tools/arte/respaldar.sh
set -euo pipefail
cd "$(dirname "$0")/../.."
DEST="$HOME/GusDatos/Codigo/GeeseBumps/RuneAndRoll/originales"
if ! ls "$HOME/GusDatos" >/dev/null 2>&1; then
    echo "AVISO: el NAS no responde; los originales siguen solo en tools/arte/generado/." >&2
    exit 0
fi
mkdir -p "$DEST/arte"
# CIFS keeps no POSIX permissions or owners: copy contents and times only.
rsync -rt --size-only tools/arte/generado/ "$DEST/arte/"
echo "Originales respaldados en $DEST ($(du -sh "$DEST" | cut -f1))."
