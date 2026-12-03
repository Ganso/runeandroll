#!/usr/bin/env bash
# Unattended night batch (03-12-2026): runs on its own when the AI's session ends, strictly in series so the
# GPU and the CPU are never at full load at the same time (AGENTS.md: two sudden power-offs on 02/03-12-2026).
#   setsid nohup bash tools/lote_noche.sh > /var/tmp/runeandroll_lote.log 2>&1 &
set -u
cd "$(dirname "$0")/.."
G=tools/arte/generado
E=$G/evidencias
mkdir -p "$E"
say() { echo "[$(date +%H:%M:%S)] $*"; }
tg() { ~/.local/bin/send_telegram "$1" >/dev/null 2>&1 || true; }
tgf() { ~/bin/send_telegram_photo "$1" "$2" >/dev/null 2>&1 || true; }

say "1. Esperando a que termine la tanda de mallas de los héroes"
while pgrep -f "python3 -u tools/arte/comfy.py" >/dev/null; do sleep 15; done

say "2. Armas de los héroes (GPU)"
python3 -u tools/arte/comfy.py tools/arte/encargos/armas_heroes.json

say "3. Máscaras y preparación en Blender (CPU, con la GPU libre)"
for b in hildur_espalda theobald_espalda elowen_espalda_b; do
    python3 -c "
from PIL import Image, ImageOps
ImageOps.mirror(Image.open('$G/$b.png')).save('$G/${b}_espejo.png')"
done
carga_segura python3 tools/arte/mascara.py \
    $G/hildur_malla_entrada.png $G/theobald_malla_entrada.png $G/elowen_malla_entrada.png \
    $G/hildur_espalda_espejo.png $G/theobald_espalda_espejo.png $G/elowen_espalda_b_espejo.png \
    $G/espada_hildur_malla_entrada.png $G/escudo_hildur_malla_entrada.png \
    $G/baston_theobald_malla_entrada.png $G/arco_elowen_malla_entrada.png
for h in hildur theobald elowen; do
    back=$G/${h}_espalda_espejo.png
    [ $h = elowen ] && back=$G/elowen_espalda_b_espejo.png
    carga_segura blender -b -P tools/blender/preparar.py -- $G/${h}_malla.glb $G/${h}_malla_entrada.png $back \
        $G/${h}_prep.blend $E/$h 2>&1 | grep -E "LIMPIA|COLOR|Error|Traceback"
done
for a in espada_hildur escudo_hildur baston_theobald arco_elowen; do
    RR_EROSION=3 carga_segura blender -b -P tools/blender/preparar.py -- $G/${a}_malla.glb $G/${a}_malla_entrada.png - \
        $G/${a}_prep.blend $E/$a 2>&1 | grep -E "LIMPIA|Error|Traceback"
done
python3 - <<'EOF'
from PIL import Image
import os
E = "tools/arte/generado/evidencias"
rows = []
for h in ("hildur", "theobald", "elowen"):
    ims = [Image.open(f"{E}/{h}_{v}.png") for v in ("frente", "tres_cuartos", "perfil", "espalda") if os.path.exists(f"{E}/{h}_{v}.png")]
    rows.append(ims)
props = [Image.open(f"{E}/{a}_frente.png") for a in ("espada_hildur", "escudo_hildur", "baston_theobald", "arco_elowen") if os.path.exists(f"{E}/{a}_frente.png")]
w, h = 300, 450
s = Image.new("RGBA", (w * 4, h * (len(rows) + 1)), (232, 238, 226, 255))
for r, ims in enumerate(rows):
    for c, im in enumerate(ims):
        s.alpha_composite(im.resize((w, h)), (c * w, r * h))
for c, im in enumerate(props):
    s.alpha_composite(im.resize((w, h)), (c * w, len(rows) * h))
s.convert("RGB").save(f"{E}/heroes_3d.png")
EOF
tgf "$E/heroes_3d.png" "Lote nocturno: Hildur, Theobald y Elowen (con capucha y el halcón mirando a cámara) ya en 3D con el aspecto del juego (frente, 3/4, perfil y espalda), y sus armas: espada y escudo del sol, bastón con cristal y arco élfico. Siguiente, cuando vuelva: esqueleto y animaciones de cada uno."

say "4. Maqueta en Godot con la pradera y las casillas que brillan en los críticos"
carga_segura timeout 300 ~/bin/godot-4-fp --headless --path . --import >/dev/null 2>&1
for hh in 1280 1600; do
    carga_segura timeout 120 xvfb-run -a -s "-screen 0 1280x1800x24" ~/bin/godot-4-fp --path . --audio-driver Dummy \
        --resolution 720x$hh -- --enemigos=3 --captura=$E/maqueta_pradera_$hh.png --segundos=3.4 --semilla=3 2>&1 | grep -E -i "error|parse"
done
python3 -c "
from PIL import Image
a=Image.open('$E/maqueta_pradera_1280.png'); b=Image.open('$E/maqueta_pradera_1600.png')
s=Image.new('RGB',(a.width+b.width+20,max(a.height,b.height)),'white'); s.paste(a,(0,0)); s.paste(b,(a.width+20,0))
s.resize((s.width//2,s.height//2)).save('$E/maqueta_pradera.png')"
tgf "$E/maqueta_pradera.png" "Arena nueva: todos sobre la pradera (fondo hecho para el combate, anclado abajo, en 16:9 y 20:9)."
rm -f /var/tmp/maqueta_noche.avi
carga_segura timeout 900 xvfb-run -a -s "-screen 0 1280x1800x24" ~/bin/godot-4-fp --path . --audio-driver Dummy \
    --resolution 720x1280 --write-movie /var/tmp/maqueta_noche.avi --fixed-fps 30 --quit-after 1200 -- --semilla=6 2>&1 | grep -E -i "error|parse"
carga_segura ffmpeg -y -loglevel error -i /var/tmp/maqueta_noche.avi -vf "format=yuv420p" -c:v libx264 -crf 22 $E/maqueta_noche.mp4
tgf "$E/maqueta_noche.mp4" "Maqueta con la pradera y, en cada crítico, las casillas que lo causaron brillando en dorado mientras dura el efecto (la línea del 20 natural, la fila entera del Filo)."

say "5. Respaldo y commit"
bash tools/arte/respaldar.sh
git add -A
git commit -q -m "arte: pradera de combate, Elowen con capucha, héroes y armas en 3D; feat: casillas que brillan en los críticos

Lote nocturno automático (tools/lote_noche.sh), en serie y sin solapar GPU y CPU.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" && git push -q
tg "Lote nocturno de Rune & Roll terminado a las $(date +%H:%M): héroes y armas en 3D, pradera y brillo de críticos, con commit y push. El registro está en /var/tmp/runeandroll_lote.log."
say "Fin"
