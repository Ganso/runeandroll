#!/usr/bin/env bash
# Keep automated runs away from the player's saves.
set -euo pipefail
cd "$(dirname "$0")/.."
profile=$(mktemp -d)
trap 'rm -rf -- "$profile"' EXIT
export XDG_DATA_HOME="$profile"
for test_script in tests/test_*.gd; do
    "${GODOT_BIN:-$HOME/bin/godot-4-fp}" --headless --path . --script "$test_script"
done
