#!/usr/bin/env python3
"""Cuts the chosen gem renders out (rembg) and writes the game's gem textures to assets/gemas/.
    python3 tools/arte/gemas.py espada=gema_espada_c escudo=gema_escudo_a ...
Each gem: trimmed to its shape, centred in a square with a 6 % margin, 192 px (shown at ~70 px on a
720-wide screen; the margin of resolution is for 1080-wide phones and the selection bounce)."""
import os
import sys
from PIL import Image
from rembg import remove

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SIDE = 192
os.makedirs(os.path.join(ROOT, "assets", "gemas"), exist_ok=True)
for arg in sys.argv[1:]:
    kind, name = arg.split("=")
    im = remove(Image.open(os.path.join(ROOT, "tools", "arte", "generado", name + ".png")).convert("RGB"))
    im = im.crop(im.getchannel("A").point(lambda a: 255 if a > 20 else 0).getbbox())
    k = SIDE * 0.88 / max(im.size)
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    out = Image.new("RGBA", (SIDE, SIDE), (0, 0, 0, 0))
    out.alpha_composite(im, ((SIDE - im.width) // 2, (SIDE - im.height) // 2))
    out.save(os.path.join(ROOT, "assets", "gemas", kind + ".png"))
    print("  gema", kind, "<-", name, im.size)
