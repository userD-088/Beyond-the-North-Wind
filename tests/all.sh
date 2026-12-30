#!/bin/sh
# Every rule check, side by side in several processes. Ends with an error if one of them fails.
cd "$(dirname "$0")/.." || exit 1
out=$(mktemp -d)
for t in land_test "plan_test cutters=3" "plan_test cutters=2" save_test cozy_test; do
	godot --headless --path . res://tests/run.tscn -- $t >"$out/$(echo "$t" | tr ' =' '__')" 2>&1 &
done
wait
cat "$out"/* | grep -v -E "^$|Godot Engine|ALL GOOD"
! grep -q -E "FAIL|ERROR" "$out"/*
