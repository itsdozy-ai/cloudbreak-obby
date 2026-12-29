#!/bin/sh
# Builds DozySkate.rbxl. Needs Rojo (cargo install rojo). With ACORN=<folder of a package that has acorn> it first turns ../js into Luau again.
set -e
cd "$(dirname "$0")"
[ -z "$ACORN" ] || { node tools/to-luau.mjs; node tools/bake-data.mjs; }
rojo build default.project.json --output DozySkate.rbxl
