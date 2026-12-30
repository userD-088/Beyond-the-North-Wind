#!/bin/sh
# The battle table, one process per level so it is done in seconds.
cd "$(dirname "$0")/.." || exit 1
for l in 0 1 2 3 4; do
	godot --headless --path . res://tests/run.tscn -- battle_test level=$l rounds="${1:-40}" 2>&1 | grep -E "won|ERROR|error" &
done
wait
