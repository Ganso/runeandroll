#!/usr/bin/env python3
"""Generates 256x256 RGBA trap sprites (spiderweb and frost) for the match-3 board."""
import math
from PIL import Image, ImageDraw

SIZE = 256
C = SIZE // 2


def make_spiderweb(path: str) -> None:
    img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    shadow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    d = ImageDraw.Draw(img)

    spokes = 10
    rings = [26, 52, 80, 108]
    pts_by_ring = []
    for r in rings:
        ring_pts = []
        for i in range(spokes):
            ang = (2.0 * math.pi * i) / spokes + 0.15
            # Slight inward sag between spokes for realistic web tension
            x = C + r * math.cos(ang)
            y = C + r * math.sin(ang)
            ring_pts.append((x, y))
        pts_by_ring.append(ring_pts)

    # Radial spokes
    for i in range(spokes):
        ang = (2.0 * math.pi * i) / spokes + 0.15
        ex = C + 120 * math.cos(ang)
        ey = C + 120 * math.sin(ang)
        sd.line([(C + 2, C + 3), (ex + 2, ey + 3)], fill=(18, 16, 26, 170), width=6)
        d.line([(C, C), (ex, ey)], fill=(242, 245, 255, 225), width=4)

    # Concentric sagging strands
    for ring_pts in pts_by_ring:
        for i in range(spokes):
            p0 = ring_pts[i]
            p1 = ring_pts[(i + 1) % spokes]
            mx = (p0[0] + p1[0]) * 0.5
            my = (p0[1] + p1[1]) * 0.5
            # Pull midpoint slightly toward center
            mx = C + (mx - C) * 0.86
            my = C + (my - C) * 0.86
            sd.line([ (p0[0]+2, p0[1]+3), (mx+2, my+3), (p1[0]+2, p1[1]+3) ], fill=(18, 16, 26, 160), width=5)
            d.line([ p0, (mx, my), p1 ], fill=(245, 248, 255, 220), width=3)

    # Tiny center knot
    d.ellipse([C - 6, C - 6, C + 6, C + 6], fill=(255, 255, 255, 235))
    out = Image.alpha_composite(shadow, img)
    out.save(path)


def make_frost(path: str) -> None:
    img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Translucent icy frame
    d.rounded_rectangle([8, 8, SIZE - 8, SIZE - 8], radius=24, fill=(110, 205, 255, 75), outline=(200, 244, 255, 225), width=8)
    d.rounded_rectangle([18, 18, SIZE - 18, SIZE - 18], radius=18, outline=(140, 225, 255, 160), width=4)

    # 6-arm snowflake crystal in the center + 4 corner shards
    for cx, cy, r in [(C, C, 62), (44, 44, 24), (SIZE - 44, 44, 24), (44, SIZE - 44, 24), (SIZE - 44, SIZE - 44, 24)]:
        for i in range(6):
            ang = i * math.pi / 3.0
            ex = cx + r * math.cos(ang)
            ey = cy + r * math.sin(ang)
            d.line([(cx, cy), (ex, ey)], fill=(230, 250, 255, 210), width=4 if r > 30 else 3)
            # Side branches on main crystal
            if r > 30:
                bx = cx + r * 0.58 * math.cos(ang)
                by = cy + r * 0.58 * math.sin(ang)
                for s in (-1, 1):
                    bang = ang + s * 0.6
                    d.line([(bx, by), (bx + 18 * math.cos(bang), by + 18 * math.sin(bang))], fill=(215, 246, 255, 195), width=3)

    img.save(path)


if __name__ == "__main__":
    make_spiderweb("assets/ui/trampa_telarana.png")
    make_frost("assets/ui/trampa_escarcha.png")
    print("Generated trampa_telarana.png and trampa_escarcha.png")
