#!/usr/bin/env python3
"""Builds the official Rune & Roll 0.9.7 presentation trailer (3840x2160 4K, 30fps, -14 LUFS).
Includes real Godot gameplay captures (1148x2040), GeeseBumps logo, and references to published GeeseBumps games.
"""
import json
import os
import re
import subprocess
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GODOT = os.path.expanduser("~/bin/godot-4-fp")
OUT_DIR = os.path.join(ROOT, "build", "video")
CLIPS_DIR = os.path.join(OUT_DIR, "clips_4k")
CARDS_DIR = os.path.join(OUT_DIR, "cards_4k")
OUT_MP4 = os.path.join(OUT_DIR, "runeandroll_trailer_097_4k.mp4")
SHEET_PNG = os.path.join(ROOT, "docs", "evidencias", "trailer_097_4k_hoja.png")

SERIF = os.path.join(ROOT, "assets", "ui", "fuente_serif.ttf")
SANS = os.path.join(ROOT, "assets", "ui", "fuente_sans.ttf")
MUSIC = os.path.join(ROOT, "assets", "audio", "musica", "batalla_epica_orquestal_v2.ogg")
RR_LOGO = os.path.join(ROOT, "assets", "marca", "logo.png")
GB_LOGO = os.path.join(ROOT, "assets", "ui", "geesebumps_logo.png")
GB_LOGO_HIRES = "/home/ganso/GusDatos/Codigo/GeeseBumps/Logo_Transparente.png"
BG_INN = os.path.join(ROOT, "assets", "fondos", "posada_musgoviejo.png")

CLIPS = [
    ("c1_boosters", 240, ["--heroe=ulf", "--potenciadores=1", "--auto=1", "--semilla=11", "--idioma=en"],
     "REAL D20 COMBAT", "IN A MATCH-3 RPG",
     ["Match gems above, roll real d20 dice below", "Trigger Edge, Blast & Fate Die boosters", "Every roll logged transparently on screen"]),
    ("c2_stages", 270, ["--nivel=1", "--auto=1", "--semilla=22", "--idioma=en"],
     "NO ADS · NO LIVES", "100% OFFLINE",
     ["Zero energy timers or paid boosters", "60 Combat Stages across 6 themed episodes", "Automatic HP relief if you ever get stuck"]),
    ("c3_hildur_boss", 270, ["--heroe=hildur", "--nivel_heroe=5", "--oleada=3", "--auto=1", "--semilla=33", "--idioma=en"],
     "4 HEROES · 16 RUNES", "EPIC BOSS FIGHTS",
     ["Unlock Lv. 3 subclass & Lv. 5 ultimate runes", "Paladin Smite, Lay Hands & Sun Aura", "Battle Boss Scratch & dungeon raiders"]),
    ("c4_theobald", 240, ["--heroe=theobald", "--nivel_heroe=5", "--oleada=2", "--auto=1", "--semilla=44", "--idioma=en"],
     "SPELLS, BOMBS", "& BOARD HAZARDS",
     ["Cast Magic Missile, Ward & Fireball", "Clear frost traps, cobwebs, and bombs", "Tactical cascades grant Momentum advantage"]),
    ("c5_elowen", 240, ["--heroe=elowen", "--nivel_heroe=5", "--forma=puente", "--auto=1", "--semilla=55", "--idioma=en"],
     "12 BOARD SHAPES", "60 COMBAT STAGES",
     ["Bridges, pillars, corners, shields & crosses", "Level up Fortitude or Might every run", "Choose target priority in multi-enemy fights"]),
    ("c6_story", 150, ["--mapa=1", "--idioma=en"],
     "STORY MODE CH. 1", "& 9-STEP TUTORIAL",
     ["Branching map of Oldmoss Forest", "Skill-check events, campfires & Brom's stall", "Learn cascades, bombs & 0 HP Death Saves"]),
    ("c7_pace", 150, ["--niveles=1", "--idioma=en"],
     "PLAY AT YOUR PACE", "TURN, CLOCK OR AUTO",
     ["Turn-based, Clock pace, or Auto-play", "Quick Guide (?) & long-press tooltips", "English & Spanish included"]),
]


def run(cmd: list[str], capture: bool = False) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, cwd=ROOT, check=True, text=True, capture_output=capture)


def record_clips() -> None:
    os.makedirs(CLIPS_DIR, exist_ok=True)
    override_cfg = os.path.join(ROOT, "override.cfg")
    with open(override_cfg, "w", encoding="utf-8") as fh:
        fh.write("[display]\nwindow/size/window_width_override=1148\nwindow/size/window_height_override=2040\n")
    try:
        for name, frames, extra_args, *_ in CLIPS:
            avi = os.path.join(CLIPS_DIR, f"{name}.avi")
            if os.path.exists(avi) and os.path.getsize(avi) > 500_000:
                continue
            cmd = [
                "xvfb-run", "-a", "-s", "-screen 0 1400x2200x24",
                GODOT, "--path", ".", "--resolution", "1148x2040",
                "--write-movie", avi, "--fixed-fps", "30",
                "--quit-after", str(frames), "--audio-driver", "Dummy",
                "--",
            ] + extra_args
            print("Recording:", name)
            run(cmd)
    finally:
        if os.path.exists(override_cfg):
            os.remove(override_cfg)


def make_backdrop() -> Image.Image:
    bg = Image.open(BG_INN).convert("RGB").resize((3840, 2160), Image.Resampling.LANCZOS)
    bg = bg.filter(ImageFilter.GaussianBlur(radius=28))
    dark = Image.new("RGB", (3840, 2160), (14, 10, 22))
    return Image.blend(bg, dark, 0.72)


def build_side_overlay(name: str, h1: str, h2: str, bullets: list[str]) -> str:
    os.makedirs(CARDS_DIR, exist_ok=True)
    out = os.path.join(CARDS_DIR, f"{name}.png")
    base = make_backdrop()
    draw = ImageDraw.Draw(base)

    # Small Rune & Roll logo top-right
    rr = Image.open(RR_LOGO).convert("RGBA")
    rw = 840
    rh = int(rr.height * (rw / rr.width))
    rr = rr.resize((rw, rh), Image.Resampling.LANCZOS)
    base.paste(rr, (1920 + (1800 - rw) // 2, 144), rr)

    # Gold divider
    draw.rounded_rectangle([1920, 500, 3640, 508], radius=4, fill=(238, 188, 72))

    f_h1 = ImageFont.truetype(SERIF, 116)
    f_h2 = ImageFont.truetype(SERIF, 108)
    f_bul = ImageFont.truetype(SANS, 68)
    f_foot = ImageFont.truetype(SANS, 52)

    draw.text((1920, 590), h1, font=f_h1, fill=(255, 226, 130))
    draw.text((1920, 740), h2, font=f_h2, fill=(115, 232, 168))

    y = 980
    for b in bullets:
        draw.ellipse([1928, y + 28, 1956, y + 56], fill=(238, 188, 72))
        draw.text((1996, y), b, font=f_bul, fill=(242, 238, 228))
        y += 164

    draw.rounded_rectangle([1920, 1820, 3640, 1826], radius=2, fill=(110, 90, 52))
    draw.text((1920, 1876), "Free · Offline · Zero Ads · geese-bumps.itch.io/runeandroll", font=f_foot, fill=(195, 202, 220))

    base.save(out)
    return out


def build_outro() -> str:
    os.makedirs(CARDS_DIR, exist_ok=True)
    out = os.path.join(CARDS_DIR, "outro.png")
    base = make_backdrop()
    draw = ImageDraw.Draw(base)

    # Top Rune & Roll logo + CTA
    rr = Image.open(RR_LOGO).convert("RGBA")
    rw = 1160
    rh = int(rr.height * (rw / rr.width))
    rr = rr.resize((rw, rh), Image.Resampling.LANCZOS)
    base.paste(rr, ((3840 - rw) // 2, 104), rr)

    f_cta = ImageFont.truetype(SERIF, 88)
    f_sub = ImageFont.truetype(SANS, 56)
    f_card_t = ImageFont.truetype(SERIF, 60)
    f_card_s = ImageFont.truetype(SANS, 44)

    cta = "FREE ON GOOGLE PLAY, ITCH.IO & WEB"
    w_cta = draw.textlength(cta, font=f_cta)
    draw.text(((3840 - w_cta) / 2, 612), cta, font=f_cta, fill=(255, 226, 130))

    sub = "Zero Ads · Zero Lives · Zero Energy Timers · 100% Offline"
    w_sub = draw.textlength(sub, font=f_sub)
    draw.text(((3840 - w_sub) / 2, 736), sub, font=f_sub, fill=(130, 236, 174))

    # Bottom GeeseBumps Showcase Card: Centered Logo + Notrunner & PhotoHacks screenshots
    draw.rounded_rectangle([240, 890, 3600, 2010], radius=48, fill=(20, 15, 32), outline=(232, 182, 72), width=6)

    use_hires = os.path.exists(GB_LOGO_HIRES)
    gb_raw = Image.open(GB_LOGO_HIRES if use_hires else GB_LOGO).convert("RGBA")
    if use_hires:
        bbox = gb_raw.getbbox()
        gb = gb_raw.crop(bbox) if bbox else gb_raw
    else:
        px = gb_raw.load()
        xs, ys = [], []
        for yy in range(gb_raw.height):
            for xx in range(gb_raw.width):
                r, g, b, a = px[xx, yy]
                if a > 20 and (r < 245 or g < 245 or b < 245):
                    xs.append(xx)
                    ys.append(yy)
        gb = gb_raw.crop((min(xs), min(ys), max(xs) + 1, max(ys) + 1)) if xs else gb_raw
    box_x0, box_y0, box_x1, box_y1 = 330, 990, 990, 1730
    pad = 56
    max_w = (box_x1 - box_x0) - pad * 2
    max_h = (box_y1 - box_y0) - pad * 2
    sc = min(max_w / gb.width, max_h / gb.height)
    gw, gh = int(round(gb.width * sc)), int(round(gb.height * sc))
    gb = gb.resize((gw, gh), Image.Resampling.LANCZOS)
    draw.rounded_rectangle([box_x0, box_y0, box_x1, box_y1], radius=40, fill=(255, 255, 255))
    paste_x = box_x0 + ((box_x1 - box_x0) - gw) // 2
    paste_y = box_y0 + ((box_y1 - box_y0) - gh) // 2
    base.paste(gb, (paste_x, paste_y), gb)
    draw.text((390, 1784), "geese-bumps.itch.io", font=f_card_t, fill=(130, 236, 174))

    draw.text((1090, 944), "More Free & Ethical Games by GeeseBumps", font=f_card_t, fill=(255, 224, 130))

    cards = [
        (1090, "/home/ganso/codigo/notrunner/build/tienda/banner_1920x1080.png",
         "Notrunner", "Cyberpunk Idle RPG · geese-bumps.itch.io/notrunner"),
        (2350, "/home/ganso/codigo/afotando/build/itch_capturas/pantallas/02_menu_arcade.png",
         "PhotoHacks", "Photography Sim · geese-bumps.itch.io/photohacks"),
    ]
    for cx, img_path, title_txt, sub_txt in cards:
        tw, th = 1120, 630
        cy = 1050
        draw.rounded_rectangle([cx - 8, cy - 8, cx + tw + 8, cy + th + 8], radius=28, fill=(40, 32, 58), outline=(210, 170, 80), width=4)
        shot = Image.open(img_path).convert("RGB").resize((tw, th), Image.Resampling.LANCZOS)
        base.paste(shot, (cx, cy))
        draw.text((cx, cy + th + 32), title_txt, font=f_card_t, fill=(255, 226, 130))
        draw.text((cx, cy + th + 108), sub_txt, font=f_card_s, fill=(210, 215, 230))

    base.save(out)
    return out


def compose_video() -> None:
    seg_files = []
    for name, frames, _args, h1, h2, bullets in CLIPS:
        avi = os.path.join(CLIPS_DIR, f"{name}.avi")
        card = build_side_overlay(name, h1, h2, bullets)
        seg = os.path.join(OUT_DIR, f"seg_4k_{name}.mp4")
        dur = frames / 30.0
        # Place 1148x2040 portrait gameplay cleanly at x=300, y=60 on top of 3840x2160 4K card
        filt = (
            "[1:v]scale=1148:2040:flags=lanczos,setsar=1[fg];"
            "[0:v][fg]overlay=300:60:shortest=1,format=yuv420p[v]"
        )
        run([
            "ffmpeg", "-y", "-loop", "1", "-t", f"{dur:.2f}", "-i", card,
            "-i", avi, "-filter_complex", filt, "-map", "[v]",
            "-r", "30", "-c:v", "libx264", "-preset", "medium", "-crf", "18", "-pix_fmt", "yuv420p",
            seg
        ])
        seg_files.append(seg)

    outro_png = build_outro()
    outro_seg = os.path.join(OUT_DIR, "seg_4k_outro.mp4")
    run([
        "ffmpeg", "-y", "-loop", "1", "-t", "7.0", "-i", outro_png,
        "-vf", "fade=t=in:st=0:d=0.4,fade=t=out:st=6.3:d=0.7,setsar=1,format=yuv420p",
        "-r", "30", "-c:v", "libx264", "-preset", "medium", "-crf", "18", "-pix_fmt", "yuv420p",
        outro_seg
    ])
    seg_files.append(outro_seg)

    concat_txt = os.path.join(OUT_DIR, "concat_4k.txt")
    with open(concat_txt, "w", encoding="utf-8") as fh:
        for s in seg_files:
            fh.write(f"file '{s}'\n")

    silent_mp4 = os.path.join(OUT_DIR, "silent_4k.mp4")
    run(["ffmpeg", "-y", "-f", "concat", "-safe", "0", "-i", concat_txt, "-c", "copy", silent_mp4])

    total_dur = float(run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "default=nw=1:nk=1", silent_mp4], capture=True).stdout.strip())

    # Two-pass loudnorm to -14 LUFS with peak <= -1.0 dBFS
    raw_aud = os.path.join(OUT_DIR, "audio_cut.wav")
    run([
        "ffmpeg", "-y", "-stream_loop", "-1", "-i", MUSIC, "-t", f"{total_dur:.2f}",
        "-af", f"afade=t=in:st=0:d=0.8,afade=t=out:st={max(0.5, total_dur - 1.5):.2f}:d=1.5",
        "-ar", "48000", "-ac", "2", raw_aud
    ])

    p1 = subprocess.run([
        "ffmpeg", "-y", "-i", raw_aud,
        "-af", "loudnorm=I=-14:TP=-1.0:LRA=11:print_format=json",
        "-f", "null", "-"
    ], cwd=ROOT, text=True, capture_output=True)
    m = re.search(r"\{[^{}]+\}", p1.stderr, re.S)
    stats = json.loads(m.group(0))
    ln_filter = (
        f"loudnorm=I=-14:TP=-1.0:LRA=11:linear=true"
        f":measured_I={stats['input_i']}:measured_TP={stats['input_tp']}"
        f":measured_LRA={stats['input_lra']}:measured_thresh={stats['input_thresh']}"
        f":offset={stats['target_offset']},alimiter=limit=-1.0dB"
    )
    norm_aud = os.path.join(OUT_DIR, "audio_norm.m4a")
    run(["ffmpeg", "-y", "-i", raw_aud, "-af", ln_filter, "-c:a", "aac", "-b:a", "192k", norm_aud])

    run(["ffmpeg", "-y", "-i", silent_mp4, "-i", norm_aud, "-c:v", "copy", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", "-shortest", OUT_MP4])

    # Generate 3x3 contact sheet for visual verification
    os.makedirs(os.path.dirname(SHEET_PNG), exist_ok=True)
    run([
        "ffmpeg", "-y", "-i", OUT_MP4,
        "-vf", f"fps=9/{max(1.0, total_dur):.2f},scale=960:540,tile=3x3",
        "-frames:v", "1", SHEET_PNG
    ])

    print("Trailer ready:", OUT_MP4, "size MB:", round(os.path.getsize(OUT_MP4) / 1e6, 2))


def main() -> None:
    record_clips()
    compose_video()


if __name__ == "__main__":
    main()
