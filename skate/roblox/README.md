# SK8TE, the Roblox version

`./build.sh` makes `SK8TE.rbxl`, a new place to open in Roblox Studio and publish as its own private experience.

## What is in it

- **An opening** (`../js/play/intro.js`, `Intro`): up the wall, a big spin, S-turns, a stop, the board in his hand and a smile, then a cut to the title with PLAY, Maps, Boards, Tricks and Settings. It is skated by the real physics, not played from a recording, and a tap or any key skips it.
- **One screen for every device** (`Screen`): thumbs, mouse and keys, controllers and TVs, upright and wide.
- **Four maps** (`../js/park/maps.js`): Dozy Park, Sunny Side School, Neon Rooftops, The Ditch. The server fetches the models of all four; each player puts up the one they skate, so friends can be on different maps.
- **Flick controls** on touch, gamepad and keyboard (`Flick`, `Controls`), more than 280 named tricks, a ragdoll, and a board that teleports back when it is called.
- **Points open boards** (`../js/skater/decks.js`, `Locker`): every landed line counts for good. 14 boards to earn, and one that only the game's owner has.
- **Creator page**: never fall, fly, high jump, moon gravity, speed, slow motion, every board, bring everybody over. The server decides who the owner is (the account that owns the experience, or rank 255 of the group). Nobody else sees the page or can use it.
- **Music**: three lofi tracks written and synthesised by `tools/music.py`, one after another, with a switch in the settings.

## How it fits together

- `src/logic` and `src/data` are made from `../js` by `tools/to-luau.mjs` and `tools/bake-data.mjs`; do not edit them by hand.
- `src/client` draws, reads the controls and shows the score. `src/server` loads the models, keeps progress and passes poses on.
- Models: `tools/pack.mjs` makes them, `tools/upload.py` uploads them, `tools/to-game.mjs` tells the game what is where.
- Look at every picture inside a model before it is uploaded: no web addresses, no brands.
- Publishing: `tools/publish.py` puts `SK8TE.rbxl` into a private Roblox game that exists already. It refuses public games and Crazy Story, and does nothing until it is given the exact name of the game. `tests/publish.py` tries it on a pretend Roblox.

## Tests

| What | Command |
|---|---|
| Plays the built place, as a player and as the owner | `lune run tests/place.luau SK8TE.rbxl`, `lune run tests/place.luau SK8TE.rbxl - owner` |
| The same when nothing can be loaded at first | `lune run tests/place.luau SK8TE.rbxl - trouble` |
| The opening: no fall, the same at any speed, skipped at once | `node tests/intro.mjs` |
| Every flick, at every speed | `lune run tests/flick.luau` |
| Several servers and players: saving, friends | `lune run tests/friends.luau SK8TE.rbxl` |
| What testers found while skating stays mended | `node ../tests/found.mjs` |
| What testers found on the screens stays mended | `lune run tests/screen.luau SK8TE.rbxl` |
| Presses everything at random and looks for errors | `lune run tests/monkey.luau SK8TE.rbxl <seed> <minutes>` |
| Draws every page at ten screen sizes and looks for faults | `node tests/ui.mjs SK8TE.rbxl <folder>` |
| Skates like the browser version | `node tests/compare.mjs` |
| Trick names and points | `node ../tests/rules.mjs`, `node ../tests/rules-sim.mjs` |
| Every map: can be stood on, skated, not escaped | `node ../tests/maps.mjs school` (`roofs`, `ditch`) |
| Creator powers and calling the board | `node ../tests/powers.mjs` |
| Movement is smooth, picture by picture | `node ../tests/smooth.mjs -v`, `node ../tests/anim.mjs` |

"pool" in `compare.mjs` drifts apart by a few centimetres in the middle of a fall: both languages round the last digit of a sine differently, and a ragdoll magnifies that.

The skater's face is a real person's. It is not in this repository, and goes only into the private game.
