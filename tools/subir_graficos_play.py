#!/usr/bin/env python3
"""Sube textos (desde docs/play/ficha.md), icono, gráfico destacado y capturas de Rune & Roll
a Google Play Console mediante androidpublisher v3.

Uso:
    python3 tools/subir_graficos_play.py
    python3 tools/subir_graficos_play.py --solo-capturas
"""
import glob
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import subir_google_play as sgp

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
PLAY_DIR = os.path.join(ROOT, "docs", "play")
IMAGES = {
    "icon": os.path.join(PLAY_DIR, "icono_512.png"),
    "featureGraphic": os.path.join(PLAY_DIR, "grafico_destacado_1024x500.png"),
}


def load_listings():
    text = open(os.path.join(PLAY_DIR, "ficha.md"), encoding="utf-8").read()
    fulls = re.findall(r"### (?:Full description|Descripción completa)[^\n]*\n```text\n(.*?)\n```", text, re.S)
    return {
        "en-US": {
            "title": "Rune & Roll: Match-3 Dice RPG",
            "shortDescription": "A match-3 dungeon RPG where every line rolls a visible d20. Offline, no ads.",
            "fullDescription": fulls[0].strip(),
        },
        "es-ES": {
            "title": "Rune & Roll: RPG Match-3 Dado",
            "shortDescription": "Un match-3 de rol donde cada línea tira un d20 a la vista. Gratis y offline.",
            "fullDescription": fulls[1].strip(),
        },
    }


def main():
    solo_capturas = "--solo-capturas" in sys.argv
    listings = load_listings()
    credentials = sgp.resolver_credenciales()[0]
    service = sgp.build("androidpublisher", "v3", credentials=credentials, cache_discovery=False)
    pkg = sgp.DEFAULT_PACKAGE
    edits = service.edits()
    edit_id = edits.insert(body={}, packageName=pkg).execute()["id"]
    try:
        active_langs = [l["language"] for l in edits.listings().list(packageName=pkg, editId=edit_id).execute().get("listings", [])]
        for lang, data in listings.items():
            if solo_capturas and lang not in active_langs:
                continue
            if not solo_capturas:
                edits.listings().update(packageName=pkg, editId=edit_id, language=lang, body=data).execute()
                print(f"{lang}: ficha de texto actualizada.")
            for img_type, img_path in IMAGES.items():
                if not solo_capturas and os.path.exists(img_path):
                    edits.images().deleteall(packageName=pkg, editId=edit_id, language=lang, imageType=img_type).execute()
                    media = sgp.MediaFileUpload(img_path, mimetype="image/png", resumable=False)
                    edits.images().upload(packageName=pkg, editId=edit_id, language=lang, imageType=img_type, media_body=media).execute()
                    print(f"{lang}: {img_type} subido ({os.path.basename(img_path)}).")
            shots = sorted(glob.glob(os.path.join(PLAY_DIR, "capturas", "captura_*.png")))
            if shots:
                edits.images().deleteall(packageName=pkg, editId=edit_id, language=lang, imageType="phoneScreenshots").execute()
                for sp in shots:
                    media = sgp.MediaFileUpload(sp, mimetype="image/png", resumable=False)
                    edits.images().upload(packageName=pkg, editId=edit_id, language=lang, imageType="phoneScreenshots", media_body=media).execute()
                print(f"{lang}: {len(shots)} capturas subidas.")
        edits.commit(packageName=pkg, editId=edit_id).execute()
        print("Gráficos y ficha confirmados en Google Play.")
    except Exception:
        edits.delete(packageName=pkg, editId=edit_id).execute()
        raise


if __name__ == "__main__":
    main()
