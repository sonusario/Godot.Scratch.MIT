#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
out="${1:-../dist}"
mkdir -p "$out"
out="$(cd "$out" && pwd)"
tmp="$(mktemp -d)"
zip -q -r "$tmp/Blocks-Studio-plugin.zip" addons/block_code
zip -q -r "$tmp/Blocks-Studio-starter.zip" addons/block_code project.godot orbit.tscn twilight.tscn icon.svg icon.svg.import docs/studio.png README.md LICENSE
zip -q -r "$tmp/Blocks-Studio-source.zip" addons scripts tests docs project.godot orbit.tscn twilight.tscn icon.svg icon.svg.import icon.png icon.png.import README.md LICENSE .gutconfig.json .gitignore
mv "$tmp/"*.zip "$out/"
rmdir "$tmp"
