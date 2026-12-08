"""Compare the Casual port against the pinned Notrunner checkout."""
import argparse
import json
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT.parent / "notrunner"
REVISION = "d7c689923e2c9f364e5edbbffd9956fe47b55416"
GODOT = Path.home() / "bin/godot-4-fp"
PROBE = """extends SceneTree

func _initialize() -> void:
	for n: int in [1,2,3,4,5,6,7,8,9,10,11,12,15,16,18,21,26,30,31,36,45,46,56,100,1000,2000]:
		var definition := M3Levels.generate(n)
		print("PARITY ", JSON.stringify(definition))
		for attempt in 3:
			var seed := M3Levels.attempt_seed(n, attempt)
			var board := M3Board.from_level(definition, seed)
			var rng := RandomNumberGenerator.new()
			rng.seed = seed
			print("PARITY ", JSON.stringify(board.to_dict()))
			for move in 20:
				var choice := M3Bot.choose(board, rng)
				if choice.is_empty() or board.state != "jugando":
					break
				var result := board.tap(choice.tap) if choice.has("tap") else board.swap(choice.swap[0], choice.swap[1])
				print("PARITY ", JSON.stringify([choice, result, board.to_dict()]))
	quit()
"""


def trace(project, script, env, prefix):
    result = subprocess.run(
        [GODOT, "--headless", "--path", project, "--script", script],
        capture_output=True, text=True, check=True, timeout=90, env=env,
    )
    if "ERROR:" in result.stderr:
        raise SystemExit(result.stderr)
    return [line for line in result.stdout.splitlines() if line.startswith(prefix)]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--calibrar", action="store_true", help="Compare 160 complete games instead of move traces")
    args = parser.parse_args()
    revision = subprocess.check_output(["git", "-C", SOURCE, "rev-parse", "HEAD"], text=True).strip()
    if revision != REVISION:
        raise SystemExit(f"Use Notrunner revision {REVISION} for the comparison")
    subprocess.run(
        ["git", "-C", SOURCE, "diff", "--quiet", "HEAD", "--", "scripts/sim/m3", "data/m3*.json"],
        check=True,
    )
    with tempfile.TemporaryDirectory(prefix="casual-parity-") as directory:
        folder = Path(directory)
        original = folder / "original.gd"
        port = folder / "casual.gd"
        probe = (ROOT / "tools/calibrar_casual.gd").read_text().replace("Casual", "M3") if args.calibrar else PROBE
        prefix = ("RESULT ", "SUMMARY ") if args.calibrar else "PARITY "
        original.write_text(probe)
        # Compare inherited rules using the original geometry. The live game
        # deliberately rotates this one shape.
        shapes = json.loads((SOURCE / "data/m3_formas.json").read_text())
        rows = json.dumps(shapes["corazon"]["filas"])
        # Verify the original tracks with the intentional level 3 and early-star
        # corrections restored to their source values in this probe only.
        original_fixed = json.loads((SOURCE / "data/m3_niveles_fijos.json").read_text())["lista"]
        original_presets = {level["n"]: level["preset"] for level in original_fixed if level["n"] == 3}
        original_stars = {level["n"]: level.get("estrellas") for level in original_fixed}
        setup = [f'\tCasualData.shapes()["corazon"].filas = {rows}']
        for n, preset in original_presets.items():
            setup.append(f"\tCasualLevels.fixed()[{n}].preset = {json.dumps(preset)}")
        for n in (1, 2, 4, 5, 7):
            if original_stars[n] is None:
                setup.append(f'\tCasualLevels.fixed()[{n}].erase("estrellas")')
            else:
                setup.append(f"\tCasualLevels.fixed()[{n}].estrellas = {json.dumps(original_stars[n])}")
        port_probe = probe.replace("M3", "Casual")
        port.write_text(port_probe.replace(
            "func _initialize() -> void:\n",
            "func _initialize() -> void:\n" + "\n".join(setup) + "\n",
            1,
        ))
        env = dict(os.environ, XDG_DATA_HOME=str(folder / "data"), XDG_CONFIG_HOME=str(folder / "config"))
        expected = trace(SOURCE, original, env, prefix)
        actual = trace(ROOT, port, env, prefix)
        if not expected or expected != actual:
            for index, (first, second) in enumerate(zip(expected, actual)):
                if first != second:
                    raise SystemExit(f"First divergence at record {index + 1}")
            raise SystemExit(f"Different trace lengths: {len(expected)} and {len(actual)}")
        print(f"Casual parity: {len(actual)} identical records")
        if args.calibrar:
            print(actual[-1])


if __name__ == "__main__":
    main()
