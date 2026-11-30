#!/bin/sh
# Headless test suite: tools/run_tests.sh self cover part2 ...  (each name is the `--<name>test` flag)
# Prints one line per test: name, exit code, the TEST line, the count of SCRIPT ERRORs. Logs in $OUT (default /tmp/vi-tests).
# savetest writes to its own folder (never into the real saves); flighttest runs its own scene; landing starts the landing scene.
cd "$(dirname "$0")/.."
OUT=${OUT:-/tmp/vi-tests}
mkdir -p "$OUT"
for t in "$@"; do
	case $t in
		intro|exit|card) args="--${t}test" ;;
		save) rm -rf "$OUT/saves"; args="--savetest --save-on --save-dir=$OUT/saves --skipintro --start=fields --nospawn" ;;
		flight) args="" ;;
		landing) args="--start=pristani --landingtest" ;;
		bugreport) args="--start=jzd --bugreporttest" ;;
		*) args="--skipintro --${t}test" ;;
	esac
	if [ "$t" = flight ]; then
		timeout 900 godot --headless --fixed-fps 60 --path . res://scenes/tests/flight_test.tscn -- --flighttest > "$OUT/$t.log" 2>&1
	else
		timeout 900 godot --headless --path . -- $args > "$OUT/$t.log" 2>&1
	fi
	code=$?
	# flatpak's timeout leaves godot-bin running inside bwrap: kill a leftover of this test
	pkill -f "godot-bin.*--${t}test" 2>/dev/null
	echo "$t exit=$code | $(grep -E '^[A-Z0-9 ]*TEST' "$OUT/$t.log" | tail -1 | cut -c1-150) | SE=$(grep -c 'SCRIPT ERROR' "$OUT/$t.log")"
done
echo SUITE_END
