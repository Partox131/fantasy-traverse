#!/usr/bin/env bash
# Runs every tests/test_*.gd headless. Exits non-zero on failure.
# Set GODOT to your Godot 4.7.2 executable, or put it in tools/godot/.
set -uo pipefail
cd "$(dirname "$0")"
GODOT="${GODOT:-tools/godot/Godot_v4.7.2-stable_linux.x86_64}"
LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT
"$GODOT" --headless --path . --import >/dev/null 2>&1
"$GODOT" --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gprefix=test_ -gexit 2>&1 | tee "$LOG"
status=${PIPESTATUS[0]}
# GUT skips a test script that fails to parse and still reports success,
# so any script error fails the run.
if grep -q "SCRIPT ERROR" "$LOG"; then
	echo "FAILED: script errors above (a test or core script did not load)."
	exit 1
fi
exit "$status"
