#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
godot --headless --import
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
tmp="$(mktemp -d)"
mkdir -p "$tmp/addons"
cp -r addons/block_code addons/studio_tests "$tmp/addons/"
cp orbit.tscn twilight.tscn icon.svg icon.svg.import "$tmp/"
sed 's@block_code/plugin.cfg")@block_code/plugin.cfg", "res://addons/studio_tests/plugin.cfg")@' project.godot > "$tmp/project.godot"
cd "$tmp"
godot --headless --import
godot --headless --editor orbit.tscn --quit-after 550 -- --studio-test >editor.log 2>&1 || { cat editor.log; exit 1; }
cat editor.log
grep -q 'STUDIO TESTS PASSED' editor.log
if grep -q 'ERROR:' editor.log; then exit 1; fi
