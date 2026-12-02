#!/usr/bin/env python3
"""Copies a character's rendered frames into the game, cropped to the box that holds every frame of every
animation (plus a margin for the outline shader), so no animation shifts against another and the empty
margins of the 900×900 renders stop costing memory and repository space (docs/INTERFAZ.md §5).
    python3 tools/arte/empaquetar_sprites.py tools/arte/generado/sprites/ulf assets/personajes/ulf"""
import glob
import os
import shutil
import sys
from PIL import Image

src, dst = sys.argv[1], sys.argv[2]
MARGIN = 28
frames = sorted(glob.glob(os.path.join(src, "*", "*.png")))
box = None
for f in frames:
    b = Image.open(f).getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
    if b:
        box = b if box is None else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
w0, h0 = Image.open(frames[0]).size
box = (max(0, box[0] - MARGIN), max(0, box[1] - MARGIN), min(w0, box[2] + MARGIN), min(h0, box[3] + MARGIN))
if os.path.isdir(dst):
    shutil.rmtree(dst)
before = after = 0
for f in frames:
    rel = os.path.relpath(f, src)
    out = os.path.join(dst, rel)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    Image.open(f).crop(box).save(out, optimize=True)
    before += os.path.getsize(f)
    after += os.path.getsize(out)
print("caja", box, "fotogramas", len(frames), "MB %.1f -> %.1f" % (before / 1e6, after / 1e6))
