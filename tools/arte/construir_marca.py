#!/usr/bin/env python3
"""Construye los activos de marca y tienda de Rune & Roll a partir de los originales."""

from collections import deque
from pathlib import Path
from PIL import Image, ImageFilter

ORIG_DIR = Path("/home/ganso/GusDatos/Codigo/GeeseBumps/RuneAndRoll/originales")
ROOT = Path(__file__).resolve().parents[2]
MARCA_DIR = ROOT / "assets" / "marca"
PLAY_DIR = ROOT / "docs" / "play"

MARCA_DIR.mkdir(parents=True, exist_ok=True)
PLAY_DIR.mkdir(parents=True, exist_ok=True)


def extract_logo_rgba(src_path: Path) -> Image.Image:
    """Extrae el logotipo sobre fondo negro puro mediante flood-fill desde los bordes."""
    im = Image.open(src_path).convert("RGBA")
    w, h = im.size
    px = im.load()

    def is_bg(r: int, g: int, b: int) -> bool:
        return r < 22 and g < 22 and b < 22

    visited = bytearray(w * h)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            idx = y * w + x
            if not visited[idx] and is_bg(*px[x, y][:3]):
                visited[idx] = 1
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            idx = y * w + x
            if not visited[idx] and is_bg(*px[x, y][:3]):
                visited[idx] = 1
                q.append((x, y))

    while q:
        x, y = q.popleft()
        px[x, y] = (0, 0, 0, 0)
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h:
                idx = ny * w + nx
                if not visited[idx] and is_bg(*px[nx, ny][:3]):
                    visited[idx] = 1
                    q.append((nx, ny))

    # También limpia los huecos cerrados (como el interior de las O, R, &) si son negro puro.
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0 and r < 14 and g < 14 and b < 14:
                px[x, y] = (0, 0, 0, 0)

    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)
    return im


def cover_crop(im: Image.Image, tw: int, th: int, cx: float = 0.5, cy: float = 0.5) -> Image.Image:
    """Escala y recorta cubriendo exactamente tw x th."""
    w, h = im.size
    scale = max(tw / w, th / h)
    nw, nh = int(round(w * scale)), int(round(h * scale))
    resized = im.resize((nw, nh), Image.Resampling.LANCZOS)
    x0 = int(round((nw - tw) * cx))
    y0 = int(round((nh - th) * cy))
    x0 = max(0, min(nw - tw, x0))
    y0 = max(0, min(nh - th, y0))
    return resized.crop((x0, y0, x0 + tw, y0 + th))


def paste_logo_with_shadow(base: Image.Image, logo: Image.Image, box_w: int, cx: int, cy: int) -> Image.Image:
    lw, lh = logo.size
    scale = box_w / lw
    target = logo.resize((int(round(lw * scale)), int(round(lh * scale))), Image.Resampling.LANCZOS)
    tw, th = target.size
    x = cx - tw // 2
    y = cy - th // 2

    shadow = Image.new("RGBA", base.size, (0, 0, 0, 0))
    alpha = target.split()[3]
    dark = Image.new("RGBA", target.size, (8, 4, 16, 220))
    shadow.paste(dark, (x + 4, y + 6), alpha)
    shadow = shadow.filter(ImageFilter.GaussianBlur(10))

    out = Image.alpha_composite(base.convert("RGBA"), shadow)
    out.paste(target, (x, y), target)
    return out


def main() -> None:
    icono = Image.open(ORIG_DIR / "icono_original.png").convert("RGBA")
    icono_512 = icono.resize((512, 512), Image.Resampling.LANCZOS)
    icono_512.convert("RGB").save(PLAY_DIR / "icono_512.png", "PNG")
    icono_512.save(MARCA_DIR / "icono.png", "PNG")
    icono_512.save(
        MARCA_DIR / "icono.ico",
        format="ICO",
        sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
    )

    logo = extract_logo_rgba(ORIG_DIR / "logo_original.png")
    max_w = 620
    if logo.width > max_w:
        nh = int(round(logo.height * (max_w / logo.width)))
        logo_game = logo.resize((max_w, nh), Image.Resampling.LANCZOS)
    else:
        logo_game = logo
    logo_game.save(MARCA_DIR / "logo.png", "PNG")

    cartel = Image.open(ORIG_DIR / "cartel_original.png").convert("RGBA")

    # 1) Gráfico destacado Google Play: 1024x500
    fg = cover_crop(cartel, 1024, 500, cx=0.45, cy=0.35)
    fg = paste_logo_with_shadow(fg, logo, box_w=360, cx=690, cy=68)
    fg.convert("RGB").save(PLAY_DIR / "grafico_destacado_1024x500.png", "PNG")

    # 2) Portada Itch.io: 630x500
    cover = cover_crop(cartel, 630, 500, cx=0.45, cy=0.58)
    cover = paste_logo_with_shadow(cover, logo, box_w=360, cx=425, cy=92)
    cover.convert("RGB").save(PLAY_DIR / "itch_cover_630x500.png", "PNG")

    # 3) Banner Itch.io: 960x240
    banner = cover_crop(cartel, 960, 240, cx=0.5, cy=0.42)
    scrim = Image.new("RGBA", banner.size, (12, 8, 22, 105))
    banner = Image.alpha_composite(banner, scrim)
    banner = paste_logo_with_shadow(banner, logo, box_w=520, cx=480, cy=120)
    banner.convert("RGB").save(PLAY_DIR / "itch_banner_960x240.png", "PNG")

    print("OK marca construida en assets/marca/ y docs/play/")


if __name__ == "__main__":
    main()
