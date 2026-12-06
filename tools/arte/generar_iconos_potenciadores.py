#!/usr/bin/env python3
"""Generate crisp, unmistakable RGBA graphic icons for the 4 board power-ups:
- potenciador_filo_h.png (horizontal electric cyan double blade)
- potenciador_filo_v.png (vertical golden-amber double blade)
- potenciador_estallido.png (3x3 crimson-orange 8-point blast star)
- potenciador_destino.png (arcane violet & gold d20 emblem with '20')
"""
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "assets" / "ui"
BACKUP_DIR = Path.home() / "GusDatos" / "Codigo" / "GeeseBumps" / "RuneAndRoll" / "originales" / "ui"
SS = 512
FINAL = 256
C = SS // 2


def _add_glow(base: Image.Image, radius: int = 14) -> Image.Image:
    glow = base.filter(ImageFilter.GaussianBlur(radius))
    out = Image.new("RGBA", base.size, (0, 0, 0, 0))
    out.alpha_composite(glow)
    out.alpha_composite(base)
    return out


def _save(img: Image.Image, name: str) -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    BACKUP_DIR.mkdir(parents=True, exist_ok=True)
    final_img = img.resize((FINAL, FINAL), Image.Resampling.LANCZOS)
    final_img.save(OUT_DIR / name)
    img.save(BACKUP_DIR / name)
    print(f"OK {name}: {OUT_DIR / name}")


def make_filo_h() -> Image.Image:
    img = Image.new("RGBA", (SS, SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Outer dark outline double-headed horizontal energy blade
    pts = [
        (26, C),
        (134, C - 96),
        (134, C - 40),
        (SS - 134, C - 40),
        (SS - 134, C - 96),
        (SS - 26, C),
        (SS - 134, C + 96),
        (SS - 134, C + 40),
        (134, C + 40),
        (134, C + 96),
    ]
    d.polygon(pts, fill=(14, 24, 42, 240), outline=(8, 12, 24, 255), width=18)
    # Inner electric cyan body
    inner = [
        (50, C),
        (146, C - 76),
        (146, C - 28),
        (SS - 146, C - 28),
        (SS - 146, C - 76),
        (SS - 50, C),
        (SS - 146, C + 76),
        (SS - 146, C + 28),
        (146, C + 28),
        (146, C + 76),
    ]
    d.polygon(inner, fill=(45, 225, 255, 255))
    # Bright white-cyan core streak
    core = [
        (82, C),
        (156, C - 34),
        (156, C - 12),
        (SS - 156, C - 12),
        (SS - 156, C - 34),
        (SS - 82, C),
        (SS - 156, C + 34),
        (SS - 156, C + 12),
        (156, C + 12),
        (156, C + 34),
    ]
    d.polygon(core, fill=(225, 252, 255, 255))
    return _add_glow(img, 12)


def make_filo_v() -> Image.Image:
    return make_filo_h().rotate(90)


def make_filo_v_amber() -> Image.Image:
    # Distinct golden-amber vertical blade so H vs V are unmistakable at a glance
    img = Image.new("RGBA", (SS, SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pts = [
        (C, 26),
        (C + 96, 134),
        (C + 40, 134),
        (C + 40, SS - 134),
        (C + 96, SS - 134),
        (C, SS - 26),
        (C - 96, SS - 134),
        (C - 40, SS - 134),
        (C - 40, 134),
        (C - 96, 134),
    ]
    d.polygon(pts, fill=(44, 24, 10, 240), outline=(22, 10, 4, 255), width=18)
    inner = [
        (C, 50),
        (C + 76, 146),
        (C + 28, 146),
        (C + 28, SS - 146),
        (C + 76, SS - 146),
        (C, SS - 50),
        (C - 76, SS - 146),
        (C - 28, SS - 146),
        (C - 28, 146),
        (C - 76, 146),
    ]
    d.polygon(inner, fill=(255, 200, 45, 255))
    core = [
        (C, 82),
        (C + 34, 156),
        (C + 12, 156),
        (C + 12, SS - 156),
        (C + 34, SS - 156),
        (C, SS - 82),
        (C - 34, SS - 156),
        (C - 12, SS - 156),
        (C - 12, 156),
        (C - 34, 156),
    ]
    d.polygon(core, fill=(255, 248, 205, 255))
    return _add_glow(img, 12)


def make_estallido() -> Image.Image:
    img = Image.new("RGBA", (SS, SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # 8-point burst star
    outer_pts = []
    inner_pts = []
    for i in range(16):
        ang = -math.pi / 2 + i * math.pi / 8
        is_major = (i % 2 == 0)
        is_cardinal = (i % 4 == 0)
        r = (224 if is_cardinal else 182) if is_major else 92
        outer_pts.append((C + math.cos(ang) * r, C + math.sin(ang) * r))
        r_in = (202 if is_cardinal else 160) if is_major else 76
        inner_pts.append((C + math.cos(ang) * r_in, C + math.sin(ang) * r_in))

    d.polygon(outer_pts, fill=(38, 10, 12, 245), outline=(18, 4, 6, 255), width=16)
    d.polygon(inner_pts, fill=(255, 92, 34, 255))
    # Bright golden-yellow inner flare
    core_pts = []
    for i in range(16):
        ang = -math.pi / 2 + i * math.pi / 8
        r = (128 if i % 4 == 0 else 96) if i % 2 == 0 else 48
        core_pts.append((C + math.cos(ang) * r, C + math.sin(ang) * r))
    d.polygon(core_pts, fill=(255, 224, 78, 255))
    d.ellipse((C - 42, C - 42, C + 42, C + 42), fill=(255, 250, 220, 255))
    return _add_glow(img, 14)


def make_destino() -> Image.Image:
    img = Image.new("RGBA", (SS, SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Hexagonal d20 silhouette
    r_hex = 206
    hex_pts = [(C + math.cos(-math.pi / 2 + i * math.pi / 3) * r_hex,
                C + math.sin(-math.pi / 2 + i * math.pi / 3) * r_hex) for i in range(6)]
    d.polygon(hex_pts, fill=(34, 16, 62, 245), outline=(255, 212, 74, 255), width=14)

    # Inner triangle face of the d20
    r_tri = 128
    tri_pts = [(C + math.cos(-math.pi / 2 + i * 2 * math.pi / 3) * r_tri,
                C + math.sin(-math.pi / 2 + i * 2 * math.pi / 3) * r_tri + 12) for i in range(3)]
    d.polygon(tri_pts, fill=(118, 54, 198, 255), outline=(255, 220, 96, 255), width=9)

    # Facet lines connecting hex vertices to inner triangle
    for i in range(3):
        d.line([hex_pts[i * 2], tri_pts[i]], fill=(240, 194, 78, 220), width=7)
        d.line([hex_pts[(i * 2 + 1) % 6], tri_pts[i]], fill=(240, 194, 78, 200), width=6)
        d.line([hex_pts[(i * 2 + 1) % 6], tri_pts[(i + 1) % 3]], fill=(240, 194, 78, 200), width=6)

    # Crisp '20' centered inside the main triangle
    font_path = ROOT / "assets" / "ui" / "fuente_serif.ttf"
    try:
        font = ImageFont.truetype(str(font_path), 86)
    except Exception:
        font = ImageFont.load_default()
    bbox = d.textbbox((0, 0), "20", font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    tx = C - tw / 2 - bbox[0]
    ty = C + 12 - th / 2 - bbox[1]
    d.text((tx, ty), "20", font=font, fill=(255, 244, 180, 255), stroke_width=6, stroke_fill=(24, 10, 44, 255))
    return _add_glow(img, 10)


def main() -> None:
    _save(make_filo_h(), "potenciador_filo_h.png")
    _save(make_filo_v_amber(), "potenciador_filo_v.png")
    _save(make_estallido(), "potenciador_estallido.png")
    _save(make_destino(), "potenciador_destino.png")


if __name__ == "__main__":
    main()
