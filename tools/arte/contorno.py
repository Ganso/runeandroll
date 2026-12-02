#!/usr/bin/env python3
"""Black outline around the whole silhouette of a sprite (only the outside edge, never inside lines).
The same thing the game does with a shader; this one is for evidence pictures and baked sprites.
    python3 tools/arte/contorno.py <entrada.png> <salida.png> [grosor_px=6] [fondo=#e8eee2|-]"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

src, dst = sys.argv[1], sys.argv[2]
width = int(sys.argv[3]) if len(sys.argv) > 3 else 6
bg = sys.argv[4] if len(sys.argv) > 4 else "-"
im = Image.open(src).convert("RGBA")
a = np.array(im)[:, :, 3] > 24
yy, xx = np.mgrid[-width:width + 1, -width:width + 1]
ring = ndimage.binary_dilation(a, structure=(xx * xx + yy * yy) <= width * width)
out = np.zeros((im.height, im.width, 4), dtype=np.uint8)
out[ring] = (12, 9, 16, 255)
base = Image.fromarray(out)
base.alpha_composite(im)
if bg != "-":
    canvas = Image.new("RGBA", base.size, bg)
    canvas.alpha_composite(base)
    base = canvas.convert("RGB")
base.save(dst)
