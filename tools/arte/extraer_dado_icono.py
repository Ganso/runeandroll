#!/usr/bin/env python3
"""Extracts/renders the golden faceted d20 from assets/marca/icono.png onto a transparent 256x256 PNG."""
import os
import shutil
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "assets", "marca", "icono.png")
OUT = os.path.join(ROOT, "assets", "ui", "dado_carga.png")
NAS = os.path.expanduser("~/GusDatos/Codigo/GeeseBumps/RuneAndRoll/originales/ui/dado_carga.png")


def main() -> None:
    im = Image.open(SRC).convert("RGBA")
    w, h = im.size
    cx, cy = w * 0.5, h * 0.512
    # Exact outer silhouette of the golden d20 in icono.png (6-vertex hexagon).
    rx = w * 0.214
    ry_top = h * 0.246
    ry_mid = h * 0.124
    pts = [
        (cx, cy - ry_top),
        (cx + rx, cy - ry_mid),
        (cx + rx, cy + ry_mid),
        (cx, cy + ry_top),
        (cx - rx, cy + ry_mid),
        (cx - rx, cy - ry_mid),
    ]
    mask = Image.new("L", (w, h), 0)
    draw = ImageDraw.Draw(mask)
    draw.polygon(pts, fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(radius=1.0))

    cut = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    cut.paste(im, (0, 0), mask)
    bbox = cut.getbbox()
    cropped = cut.crop(bbox)
    # Pad slightly and resize to 256x256 with aspect preserved.
    side = max(cropped.size) + 16
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    sq.paste(cropped, ((side - cropped.width) // 2, (side - cropped.height) // 2))
    out_im = sq.resize((256, 256), Image.Resampling.LANCZOS)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    out_im.save(OUT, optimize=True)
    os.makedirs(os.path.dirname(NAS), exist_ok=True)
    shutil.copy2(OUT, NAS)
    print("OK:", OUT, out_im.size)


if __name__ == "__main__":
    main()
