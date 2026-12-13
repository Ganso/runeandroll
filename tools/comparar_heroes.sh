#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
profile=$(mktemp -d)
trap 'rm -rf -- "$profile"' EXIT
export RR_TEST_PROFILE="$profile" XDG_DATA_HOME="$profile"
"${GODOT_BIN:-$HOME/bin/godot-4-fp}" --headless --path . --script tools/comparar_heroes.gd -- "$@"
