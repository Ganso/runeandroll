#!/usr/bin/env python3
"""Cuts the interface pieces out of their ComfyUI renders (rembg) and writes them to assets/ui/ at the size
the game draws them (with margin for 1080-wide phones). The board frame and the header plank are stretched
in Godot as NinePatchRect, so only their corners and borders matter.
    python3 tools/arte/interfaz.py"""
import os
from PIL import Image
from rembg import remove

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GEN = os.path.join(ROOT, "tools", "arte", "generado")
OUT = os.path.join(ROOT, "assets", "ui")
PIECES = {   # name in generado -> (name in assets/ui, longest side)
    "ui_marco_tablero": ("marco_tablero", 300), "ui_tablilla": ("tablilla", 531),
    "ui_runa_furia": ("runa_furia", 256), "ui_runa_temerario": ("runa_temerario", 256), "ui_runa_vacia": ("runa_vacia", 256),
    "icono_ataque": ("intencion_ataque", 128), "icono_escarcha": ("intencion_escarcha", 128),
    "icono_telarana": ("intencion_telarana", 128), "icono_bomba": ("intencion_bomba", 128),
    "icono_podredumbre": ("intencion_podredumbre", 128),
}
os.makedirs(OUT, exist_ok=True)
for src, (dst, side) in PIECES.items():
    im = remove(Image.open(os.path.join(GEN, src + ".png")).convert("RGB"))
    im = im.crop(im.getchannel("A").point(lambda a: 255 if a > 20 else 0).getbbox())
    k = side / max(im.size)
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    im.save(os.path.join(OUT, dst + ".png"))
    print("  ui", dst, im.size)
