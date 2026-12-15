#!/usr/bin/env bash
# Runs every tests/test_*.gd headless. Exits non-zero on failure.
# Set GODOT to your Godot 4.7.2 executable, or put it in tools/godot/.
set -euo pipefail
cd "$(dirname "$0")"
GODOT="${GODOT:-tools/godot/Godot_v4.7.2-stable_linux.x86_64}"
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gprefix=test_ -gexit
