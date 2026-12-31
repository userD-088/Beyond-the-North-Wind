#!/bin/sh
# Every rule check, side by side in several processes. Ends with an error if one of them fails.
cd "$(dirname "$0")/.." || exit 1
out=$(mktemp -d)
{
	for t in "years_test seed=42 years=4" "chains_test" "plan_test cutters=3" "plan_test cutters=2" "advice_test seed=0" "advice_test seed=1" "advice_test seed=2" annex_test great_test realm_test visit_test cozy_test save_test land_test texts_test files_test figures_test; do
		echo "run.tscn -- $t"
	done
	echo "hand.tscn -- test"
} | xargs -P "$(nproc)" -I{} sh -c 'godot --headless --path . res://tests/{} >"$1/$(echo "{}" | tr " =./" "____")" 2>&1' - "$out"
cat "$out"/* | grep -v -E "^$|Godot Engine|ALL GOOD|resources still in use|at: clear"
! grep -q -E "FAIL|SCRIPT ERROR" "$out"/*
