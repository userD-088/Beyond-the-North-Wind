#!/bin/sh
# The battle table. Every process takes a share of the valleys and fights all five battles in each, because making a valley takes longest.
cd "$(dirname "$0")/.." || exit 1
rounds="${1:-40}"
jobs=$(nproc)
share=$(((rounds + jobs - 1) / jobs))
for j in $(seq 0 $((jobs - 1))); do
	godot --headless --path . res://tests/run.tscn -- battle_test raw=1 from=$((j * share)) rounds=$share 2>&1 | grep -E "^raw|ERROR|error" &
done | awk '
	BEGIN { split("0 20 34 73 86", goal); split("open field, no order|hold|+ tower|+ palisade|+ chopped ice", name, "|") }
	$1 != "raw" { print; next }
	{ n[$2] += $3; w[$2] += $4; s[$2] += $5; f[$2] += $6; m[$2] += $7; r[$2] += $8 }
	END { for (i = 0; i < 5; i++) if (n[i]) printf "   %-24s %3d %% won of %d   (concept %d %%)   %.0f s, %.0f s under fire, %.1f men and %.1f riders fell\n",
		name[i + 1], 100 * w[i] / n[i] + 0.5, n[i], goal[i + 1], s[i] / n[i], f[i] / n[i], m[i] / n[i], r[i] / n[i] }'
