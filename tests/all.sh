#!/bin/sh
# Every rule check, side by side in several processes. Ends with an error if one of them fails.
cd "$(dirname "$0")/.." || exit 1
out=$(mktemp -d)
for t in texts_test files_test figures_test land_test "plan_test cutters=3" "plan_test cutters=2" "advice_test seed=0" "advice_test seed=1" "advice_test seed=2" save_test cozy_test; do
	godot --headless --path . res://tests/run.tscn -- $t >"$out/$(echo "$t" | tr ' =' '__')" 2>&1 &
done
godot --headless --path . res://tests/hand.tscn -- test >"$out/hand" 2>&1 &
wait
cat "$out"/* | grep -v -E "^$|Godot Engine|ALL GOOD"
! grep -q -E "FAIL|SCRIPT ERROR" "$out"/*
