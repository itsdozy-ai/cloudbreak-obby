#!/bin/sh
# Rebuilds "Cloudbreak Obby.rbxl" and checks it. Needs Rojo and Lune:
#   cargo install rojo lune
set -e
cd "$(dirname "$0")"

lune run course/build-map.luau
rojo build default.project.json --output "Cloudbreak Obby.rbxl"

# Independent checks, run side by side.
pids=""
check() { lune run "$@" & pids="$pids $!"; }
check course/check-course.luau
check tests/play.luau "Cloudbreak Obby.rbxl"
check tests/fight.luau roam 6 12
check tests/fight.luau 18 24
check course/bot.luau 1 10
check course/bot.luau 11 16
check course/bot.luau 17 17 1 2
check course/bot.luau 17 17 3 4
check course/bot.luau 18 24
failed=0
for pid in $pids; do wait "$pid" || failed=1; done
[ "$failed" = 0 ] && echo "Built and checked: Cloudbreak Obby.rbxl" || { echo "Something failed, see above."; exit 1; }
