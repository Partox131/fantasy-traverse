#!/usr/bin/env bash
# Exports the Windows build to build/FantasyTraverse-windows.zip.
# Needs Godot 4.7.2 (GODOT, default tools/godot/) and its Windows export template installed.
set -euo pipefail
cd "$(dirname "$0")"
GODOT="${GODOT:-tools/godot/Godot_v4.7.2-stable_linux.x86_64}"
rm -rf build && mkdir -p build/windows
"$GODOT" --headless --path . --import >/dev/null 2>&1
"$GODOT" --headless --path . --export-release "Windows" build/windows/FantasyTraverse.exe
test -s build/windows/FantasyTraverse.exe
(cd build/windows && zip -q ../FantasyTraverse-windows.zip FantasyTraverse.exe)
echo "Built build/FantasyTraverse-windows.zip"
