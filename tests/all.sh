#!/bin/sh
# Every rule check, side by side in several processes. Ends with an error if one of them fails.
cd "$(dirname "$0")/.." || exit 1
out=$(mktemp -d)
{
	for t in "years_test seed=42 years=4" "chains_test part=0" "chains_test part=1" "chains_test part=2" "chains_test part=3" "chains_test part=4" "chains_test part=5" "plan_test cutters=3" "plan_test cutters=2" "advice_test seed=0" "advice_test seed=1" "advice_test seed=2" "advice_test seed=3" annex_test build_test roads_test people_test books_test tree_test routes_test court_test abroad_test war_test crown_test faith_test siege_test "trial_test place=stone_head" "trial_test place=dragon_swamp" "trial_test place=stone_bird" "trial_test place=golden_mountain" great_test realm_test visit_test omens_test trek_test cozy_test track_test save_test land_test texts_test files_test figures_test; do
		echo "run.tscn -- $t"
	done
	echo "hand.tscn -- test"
} | xargs -P "$(nproc)" -I{} sh -c 'godot --headless --path . res://tests/{} >"$1/$(echo "{}" | tr " =./" "____")" 2>&1' - "$out"
cat "$out"/* | grep -v -E "^$|Godot Engine|ALL GOOD|resources still in use|at: clear"
! grep -q -E "FAIL|SCRIPT ERROR" "$out"/*
