#!/bin/sh
# Rebuilds Lakeside.rbxl. Needs Rojo and Lune:
#   cargo install rojo lune
set -e
cd "$(dirname "$0")"

lune run course/build-map.luau
rojo build default.project.json --output Lakeside.rbxl
lune run tests/spades.luau
echo "Built: Lakeside.rbxl"
