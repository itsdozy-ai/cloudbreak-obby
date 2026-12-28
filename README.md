# Cloudbreak Obby

A 36-stage Roblox obby that climbs through a galaxy night sky, with a hip hop show floating alongside and a squirrel in a red biplane who wants you gone. Built for Xbox controllers and TVs first, and it also plays on PC and phones.

- Six zones: Garden, The Block, Toy Works, Furnace, Stratosphere, Galaxy. Each has five climbing stages and a boss level
- Captain Acorn, a squirrel in a flying cap and goggles. From stage 3 he circles you and fires slow lasers. Three hits send you back to your checkpoint
- Gear that unlocks on the way up: the Draco (stage 3), Bubble Shield (7), Nova Burst (10), Double Draco (13), Mirror Shield (19), Gold Dracos (25), Drum Mags (31)
- Anime-style fights: comic words, shockwaves, combos, speed lines, name cards and chained explosions. Reduce Motion in Roblox's settings turns the shaking and flashing off
- A floating concert with a rapper, a DJ, breakdancers and a crowd that grows as you climb
- Nonstop shuffled music, over 100 songs. Every 45 minutes it moves to the next genre: old school hip hop, new jack swing, R&B, trap, lo-fi
- Moving platforms, conveyors, sweepers, pistons, crumbling and blinking platforms, bouncers
- Falling puts you straight back at your checkpoint, with no respawn wait
- Progress, best time and wins are saved, with a fastest-runs board at the start and finish

## Play it

1. Download `Cloudbreak Obby.rbxl` and open it in [Roblox Studio](https://create.roblox.com) on Windows or Mac.
2. Press **Play** to test. Studio's Controller Emulator lets you try the Xbox controls without a controller.
3. Use **File > Publish** to put it on your Roblox account. Only you can play it until you release it.

Saving and the leaderboard start working once the game is published.

## Controls

| | Xbox | Keyboard | Phone |
|---|---|---|---|
| Move | Left stick | WASD | Thumbstick |
| Jump | A | Space | Jump button |
| Look | Right stick | Mouse | Drag |
| Fire the Draco (hold) | RT | Left click or F | On-screen button |
| Nova Burst | RB | E | On-screen button |
| Shield | LT | Q | On-screen button |
| Back to checkpoint | X | R | On-screen button |
| Menu | Y | M | On-screen button |

## Change it

- `src/shared/Songs.luau`: every song, by genre
- `src/shared/Config.luau`: music volume, sounds, the Draco, the squirrel, bosses, powers, sky colours, saving
- `course/stages.luau`: the layout of every stage
- `course/extras.luau`: how the concert, the squirrel, the Draco and The Block look
- `src/client`, `src/server`: the game code

You can also edit everything directly in Studio. To rebuild the place file from this code, install [Rojo](https://rojo.space) and [Lune](https://lune-org.github.io/docs), then run `./build.sh`. Rebuilding replaces the place file, so changes made only in Studio are lost.

The build also checks the course. It works out whether every jump is within reach, sends a bot through all 36 stages, plays all six boss fights, listens to hours of the music in fast forward, and plays a full game through the real scripts in a stand-in for the Roblox engine. None of that replaces playing it in Roblox.

## Music

Every song is from APM Music on the Roblox Creator Store. The full list is in `src/shared/Songs.luau`. Players can skip a song or turn the music off in the menu.
