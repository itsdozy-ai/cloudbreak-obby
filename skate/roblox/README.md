# Dozy Skate, the Roblox version

`./build.sh` makes `DozySkate.rbxl`, a new place to open in Roblox Studio and publish as its own private experience.

- `src/logic` and `src/data` are made from `../js` by `tools/to-luau.mjs` and `tools/bake-data.mjs`; do not edit them by hand.
- `src/client` draws, reads the controls and shows the score. `src/server` loads the models, keeps progress and passes poses on.
- Models: `tools/pack.mjs` makes them, `tools/upload.py` uploads them, `tools/to-game.mjs` tells the game what is where.
- Tests: `lune run tests/place.luau DozySkate.rbxl src/server/Packs.json` plays the built place, `node tests/compare.mjs` checks that it skates like the browser version.

The skater's face is a real person's. It is not in this repository, and goes only into the private game.
