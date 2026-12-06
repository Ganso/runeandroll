#!/usr/bin/env python3
"""Validate localization parity and Spanish capitalization rules for textos/."""

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ES_PATH = ROOT / "textos" / "es.json"
EN_PATH = ROOT / "textos" / "en.json"


def main() -> int:
    es = json.loads(ES_PATH.read_text(encoding="utf-8"))
    en = json.loads(EN_PATH.read_text(encoding="utf-8"))

    missing_en = sorted(set(es.keys()) - set(en.keys()))
    missing_es = sorted(set(en.keys()) - set(es.keys()))
    if missing_en or missing_es:
        print(f"ERROR: Key mismatch. missing_en={missing_en}, missing_es={missing_es}")
        return 1

    for k, v in es.items():
        if not isinstance(v, str) or not v.strip():
            print(f"ERROR: Empty es key: {k}")
            return 1
        for m in re.finditer(r"[:.]\s+([a-záéíóúñ])", v):
            ch = m.group(1)
            # Allow lowercase after ':' only for numbers/units/lowercase identifiers if needed, none here.
            print(f"ERROR: Lowercase '{ch}' after punctuation in es[{k}]: {v}")
            return 1
        if k.startswith("runa_") and len(v) > 10:
            print(f"ERROR: Rune label too long (>10 chars) in es[{k}]: '{v}' ({len(v)})")
            return 1

    for k, v in en.items():
        if not isinstance(v, str) or not v.strip():
            print(f"ERROR: Empty en key: {k}")
            return 1
        if k.startswith("runa_") and len(v) > 10:
            print(f"ERROR: Rune label too long (>10 chars) in en[{k}]: '{v}' ({len(v)})")
            return 1

    print(f"TEXTOS OK: {len(es)} claves validadas en es.json y en.json")
    return 0


if __name__ == "__main__":
    sys.exit(main())
