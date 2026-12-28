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
check tests/music.luau
check tests/fight.luau roam 6 12
check tests/fight.luau 18 24
check tests/fight.luau 30 36
check course/bot.luau 1 16
check course/bot.luau 17 22
for tries in "1 1" "2 2" "3 3" "4 4"; do check course/bot.luau 23 23 $tries; done
check course/bot.luau 24 30
check course/bot.luau 31 36
failed=0
for pid in $pids; do wait "$pid" || failed=1; done
[ "$failed" = 0 ] && echo "Built and checked: Cloudbreak Obby.rbxl" || { echo "Something failed, see above."; exit 1; }
