#!/usr/bin/env python3
"""Updates the full description of the Google Play listing from docs/play/ficha.md, and nothing else.

    python3 tools/subir_ficha_play.py [--dry-run]

The title and the short description are read from Play and sent back as they are: they were changed
by hand for search on the 08-11-2026 (docs/play/ficha.md) and tools/subir_graficos_play.py still
carries the older ones. English (§2 of the file) goes to every English listing and Spanish (§3) to
every Spanish one.
"""
import os
import re
import sys

import subir_google_play as sgp

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def descriptions():
    text = open(os.path.join(ROOT, "docs", "play", "ficha.md"), encoding="utf-8").read()
    blocks = re.findall(r"### (?:Full description|Descripción completa)[^\n]*\n```text\n(.*?)\n```", text, re.S)
    return {"en": blocks[0].strip(), "es": blocks[1].strip()}


def main():
    desc = descriptions()
    for lang, d in desc.items():
        print("%s: %d caracteres" % (lang, len(d)))
        if len(d) > 4000:
            sys.exit("La descripción en %s pasa de 4000 caracteres." % lang)
    if "--dry-run" in sys.argv:
        return
    credentials = sgp.resolver_credenciales()[0]
    service = sgp.build("androidpublisher", "v3", credentials=credentials, cache_discovery=False)
    pkg = sgp.DEFAULT_PACKAGE
    edits = service.edits()
    edit_id = edits.insert(body={}, packageName=pkg).execute()["id"]
    try:
        for l in edits.listings().list(packageName=pkg, editId=edit_id).execute().get("listings", []):
            lang = l["language"]
            body = {"title": l["title"], "shortDescription": l["shortDescription"],
                    "fullDescription": desc["es" if lang.startswith("es") else "en"]}
            if l.get("video"):
                body["video"] = l["video"]
            edits.listings().update(packageName=pkg, editId=edit_id, language=lang, body=body).execute()
            print("%s: «%s» · «%s» · descripción actualizada" % (lang, l["title"], l["shortDescription"]))
        edits.commit(packageName=pkg, editId=edit_id).execute()
        print("Ficha confirmada.")
    except Exception:
        edits.delete(packageName=pkg, editId=edit_id).execute()
        raise


if __name__ == "__main__":
    main()
