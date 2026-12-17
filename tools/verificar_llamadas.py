"""Detect dangling calls on the shared combat audio and effects nodes."""
from pathlib import Path
import re
import sys
errors = []
for node in ("sfx", "fx"):
    source = Path("scripts/ui", node + ".gd").read_text()
    defined = set(re.findall(r"^func (\w+)\(", source, re.M))
    for file in (Path("scripts/poc/maqueta_combate.gd"), Path("scripts/casual/juego.gd")):
        for i, line in enumerate(file.read_text().splitlines(), 1):
            for method in re.findall(r"\b" + node + r"\.(play_\w+|\w+)\(", line):
                if method not in defined and method not in {"add_child", "get_children", "queue_free", "get_node_or_null", "get_child_count"}:
                    errors.append(f"{file}:{i} {node}.{method}")
print("\n".join(errors) or "Audio y efectos verificados")
sys.exit(bool(errors))
