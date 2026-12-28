# Cloudbreak Obby

A 24-stage Roblox obby that climbs a tower from a garden to the stratosphere, with a rap show floating alongside and a squirrel in a red biplane who wants you gone. Built for Xbox controllers and TVs first, and it also plays on PC and phones.

- Four zones: Garden, Toy Works, Furnace, Stratosphere. Each has five climbing stages and a boss level
- Captain Acorn, a squirrel in a flying cap and goggles. From stage 3 he circles you and fires slow lasers. Three hits send you back to your checkpoint
- Powers that unlock on the way up: Acorn Blaster (stage 3), Bubble Shield (7), Triple Acorns (13), Mirror Shield (19)
- A floating concert with a rapper, music and a crowd that grows as you climb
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
| Throw acorns (hold) | RT | Left click or F | On-screen button |
| Shield | LT | Q | On-screen button |
| Back to checkpoint | X | R | On-screen button |
| Menu | Y | M | On-screen button |

## Change it

- `src/shared/Config.luau`: music and its volume, sounds, the squirrel, bosses, powers, sky colours, saving
- `course/stages.luau`: the layout of every stage
- `course/extras.luau`: how the concert and the squirrel look
- `src/client`, `src/server`: the game code

You can also edit everything directly in Studio. To rebuild the place file from this code, install [Rojo](https://rojo.space) and [Lune](https://lune-org.github.io/docs), then run `./build.sh`. Rebuilding replaces the place file, so changes made only in Studio are lost.

The build also checks the course. It works out whether every jump is within reach, sends a bot through all 24 stages, plays all four boss fights, and plays a full game through the real scripts in a stand-in for the Roblox engine. None of that replaces playing it in Roblox.

## Music

"Coolin", "Fly High" and "Hot Flame" by JS aka The Best, courtesy of APM Music, from the Roblox Creator Store. Players can turn the music off in the menu.
