# Lakeside

A story game for Roblox. Kyree, Damari, Mike and Raman are at the gazebo on the lake, playing spades. Then somebody's light comes on, three cops pull up with flashlights, and it turns into a run for the ride.

Works on Xbox, PlayStation, PC, phones and tablets.

## How a night goes

1. **Pick who you are.** The computer plays the other three.
2. **Walk to the gazebo and sit down.** The gold marker shows where.
3. **Play spades.** Real rules: partners, bidding, following suit, breaking spades. The one across from you is your partner.
4. **Run.** From the gazebo, round the big lake, past the pool and the clubhouse, up the street, through the playground and the basketball court, then over the road between the lakes to the front entrance. Trip once and the cops are right behind you. Trip again before you shake them and it is **Mission failed**.
5. **Get in the ride.** **Mission successful**, everybody daps up, and everybody yells.

After you get away once, you can skip straight to the run or just play spades.

## Controls

| | Controller | Keyboard and mouse | Touch |
|---|---|---|---|
| Walk | Left stick | WASD | Thumbstick |
| Sit down | X | E | Tap |
| Pick a card or a bid | Left stick, then A | Click | Tap |
| Change lanes, take a corner | Left stick or D-pad | A and D | Swipe sideways |
| Jump | A or stick up | Space or W | Swipe up |
| Slide | B or stick down | S | Swipe down |
| Menu, or skip ahead at the table | Y | M, or click | Tap |

## What is in here

- `course/`: builds the neighborhood, the people and the cars from code. `world.json` holds the survey: ground heights, buildings, trees, paths, lakes and the route.
- `course/crew/`: where every part of every person goes, made by `models/clay.py`.
- `models/`: makes the detailed people, cars, trees and street things. See `models/README.md`.
- `src/client/`: the story, the card table, the chase, animation, voices, music and menus.
- `src/server/`: the land, characters, saving, and loading the detailed models.
- `src/shared/`: `Config.luau` (names, voices, sounds, chase speed), `Lines.luau` (everything anybody says), `Spades.luau` (the rules and the computer players), `Songs.luau`, `Motions.luau` (motion-captured running and walking).
- `tests/`: a rules check for spades, a check that loads every scene once, and a small stand-in for the Roblox engine.

`./build.sh` rebuilds `Lakeside.rbxl`. To try it on a computer, open that file in [Roblox Studio](https://create.roblox.com).

## Credits

- Map data: [Overture Maps Foundation](https://overturemaps.org), © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) (ODbL).
- Ground, roof and tree heights: USGS 3D Elevation Program lidar.
- Bodies, clothes and hair start from [MakeHuman](https://github.com/makehumancommunity/makehuman) (CC0).
- Running and walking: the Carnegie Mellon University motion capture database, [mocap.cs.cmu.edu](http://mocap.cs.cmu.edu), created with funding from NSF EIA-0196217.
- Cars, playground, hydrant, mailbox, dumpster and stop sign: Nate Koenig, Ian Chen and Cole Biesemeyer, from the [Gazebo model library](https://github.com/osrf/gazebo_models), [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/). Resized, repainted, badges removed, and one car cut open for its door.
- Music from APM Music, and sounds from Pro Sound Effects, APM and Roblox, all licensed by Roblox for use in Roblox games.

The game is an original story. The officers, the neighbor and the driver are made up.
