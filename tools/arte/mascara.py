#!/usr/bin/env python3
"""Writes <imagen>_mascara.png (white = the character) with rembg, for tools/blender/preparar.py.
    python3 tools/arte/mascara.py <imagen.png> [...]"""
import sys
from PIL import Image
from rembg import remove

for path in sys.argv[1:]:
    alpha = remove(Image.open(path).convert("RGB")).getchannel("A").point(lambda a: 255 if a > 128 else 0)
    alpha.save(path[:-4] + "_mascara.png")
    print("  máscara:", path[:-4] + "_mascara.png")
