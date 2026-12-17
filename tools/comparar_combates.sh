#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p build/932
for branch in {0..7}; do
  (
    export XDG_DATA_HOME="$(mktemp -d /tmp/rr-bench-XXXXXXXX)"
    "$HOME/bin/godot-4-fp" --headless --fixed-fps 10 --time-scale 12 --script tools/comparar_combates.gd -- "$branch" "${1:-9999}" --heroe=ulf >"build/932/branch-$branch.log" 2>&1
  ) &
done
wait
grep -h '^RUN,' build/932/branch-*.log >build/932/battles.csv
