# Cloudbreak Obby

A 48-stage Roblox obby with the look of a late-night cartoon. You climb from a quiet cul-de-sac to the edge of the galaxy, with a hip hop show floating alongside and the president of the homeowners' association trying to shut it down. Built for Xbox controllers and TVs first, and it also plays on PC and phones.

- Eight zones, each its own episode: Cloud Court, The Block, The Mall, Toy Works, The Dojo, Furnace, Stratosphere, Galaxy. Each has five climbing stages and a boss level
- Obstacles that belong where they are: patrolling gnomes, tire swings, sprinklers, runaway trash cans, spinning records, rolling doughnuts, boxing gloves, throwing stars, temple bells, fire chains, thunderclouds, flying saucers
- A story: Mr. Grumbley has snapped the Golden Record into eight pieces, and without it the stage comes down at sunrise. Every boss has a piece
- Kyree, Damari and Mike run the show and tell the story. Play as any of them (each is good at something different) or as your own avatar
- Mr. Grumbley on his flying lawnmower. From stage 3 he circles you, complains and fires slow lasers. Three hits send you back to your checkpoint
- A neighbour in every zone who has something to say about your run, title cards, captions and black ink outlines
- Gear that unlocks on the way up: the Draco (stage 3), Bubble Shield (7), Nova Burst (10), Double Draco (13), Mirror Shield (19), the Katana (25), Gold Dracos (31), Drum Mags (37)
- Anime-style fights: comic words, shockwaves, combos, speed lines, name cards and chained explosions. Reduce Motion in Roblox's settings turns the shaking and flashing off
- A floating concert with Kyree on the mic, Damari on the decks, Mike on the keys, breakdancers and a crowd that grows as you climb, on a stage that gets a new set in every zone
- Nonstop shuffled music, over 100 songs. Every 45 minutes it moves to the next genre: old school hip hop, new jack swing, R&B, trap, lo-fi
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
- `src/shared/Config.luau`: music volume, sounds, the Draco, Mr. Grumbley, bosses, powers, sky colours, saving
- `src/shared/Lines.luau`: the story, episode titles and everything anybody says
- `course/crew.luau`: how Kyree, Damari and Mike look
- `course/stages.luau`: the layout of every stage
- `course/looks.luau`: what the obstacles and platforms look like in each zone
- `course/extras.luau`: how the concert, Mr. Grumbley, the neighbours, the gear and the scenery look
- `src/client`, `src/server`: the game code

You can also edit everything directly in Studio. To rebuild the place file from this code, install [Rojo](https://rojo.space) and [Lune](https://lune-org.github.io/docs), then run `./build.sh`. Rebuilding replaces the place file, so changes made only in Studio are lost.

The build also checks the course. It works out whether every jump is within reach, sends a bot through all 48 stages, plays all eight boss fights, listens to hours of the music in fast forward, and plays a full game through the real scripts in a stand-in for the Roblox engine. None of that replaces playing it in Roblox.

## Music

Every song is from APM Music on the Roblox Creator Store. The full list is in `src/shared/Songs.luau`. Players can skip a song or turn the music off in the menu.
