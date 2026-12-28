#!/bin/sh
# Publishes the committed Lakeside.rbxl. Needs a key that may publish to the game: the
# cloud session's proxy adds it, or set ROBLOX_KEY.
set -e
GAME=10794994253 PLACE=109202400354526 API=https://apis.roblox.com
cd "$(dirname "$0")"
git diff --quiet HEAD -- Lakeside.rbxl || { echo "Commit Lakeside.rbxl first."; exit 1; }
ask() { if [ -n "$ROBLOX_KEY" ]; then curl -s -m 60 -H "x-api-key: $ROBLOX_KEY" "$@"; else curl -s -m 60 "$@"; fi; }
ask "$API/cloud/v2/universes/$GAME" | grep -q "places/$PLACE" || { echo "The game was not found, or the key was refused. Nothing was sent."; exit 1; }
answer=$(ask -X PATCH "$API/assets/v1/assets/$PLACE" --form-string "request={\"assetId\": $PLACE, \"assetType\": \"Place\", \"published\": true}" -F "fileContent=@Lakeside.rbxl;type=application/octet-stream")
job=$(echo "$answer" | grep -oE 'operations/[A-Za-z0-9-]+' | head -1)
[ -n "$job" ] || { echo "$answer"; exit 1; }
for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do sleep 2; answer=$(ask "$API/assets/v1/$job"); echo "$answer" | grep -q '"done": *true' && break; done
echo "$answer"
