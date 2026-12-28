#!/bin/sh
# Rebuilds "Cloudbreak Obby.rbxl" and checks it. Needs Rojo and Lune:
#   cargo install rojo lune
set -e
cd "$(dirname "$0")"

lune run course/build-map.luau
rojo build default.project.json --output "Cloudbreak Obby.rbxl"

# Independent checks, run side by side.
pids=""
lune run course/check-course.luau & pids="$pids $!"
lune run tests/play.luau "Cloudbreak Obby.rbxl" & pids="$pids $!"
lune run course/bot.luau 1 9 & pids="$pids $!"
lune run course/bot.luau 10 14 & pids="$pids $!"
lune run course/bot.luau 15 15 & pids="$pids $!"
lune run course/bot.luau 16 20 & pids="$pids $!"
failed=0
for pid in $pids; do wait "$pid" || failed=1; done
[ "$failed" = 0 ] && echo "Built and checked: Cloudbreak Obby.rbxl" || { echo "Something failed, see above."; exit 1; }
