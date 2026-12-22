#!/bin/sh
# Runs every scenario side by side. Each prints PASS or FAIL; the reach searches print what is missing.
cd "$(dirname "$0")/.." || exit 1
for scenario in movement turning enemies high_stomps lift_jump clicks_and_music pit lanterns jump_grace camera_view win_screen sounds animations controller touch pausing full_game; do
	timeout 60 godot --headless --fixed-fps 60 -s tests/rules_test.gd -- "$scenario" 2>&1 | grep -v '^Godot Engine\|^$\|at exit\|at: cleanup\|at: clear' &
done
for search in "1" "2 to_middle" "2 from_middle" "2 from_circle"; do
	set -- $search
	timeout 55 godot --headless -s tests/reach_test.gd -- "res://scenes/level_$1.tscn" $2 2>&1 | grep -v '^Godot Engine\|^$\|at exit\|at: cleanup\|at: clear' &
done
wait
