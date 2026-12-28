# Detailed models

Python that makes the realistic people, cars, trees and street things. The game works without them: until they are uploaded, everything is built from plain parts.

## The people made of plain parts

`python clay.py out kyree damari mike raman officera officerb officerc neighbor driver` looks at the detailed people and works out which few hundred rounded parts come closest to each. It writes `course/crew/*.json`, which `course/people.luau` turns into the people the game uses until the detailed ones are uploaded. It needs `jax` too, and has to run again whenever the detailed people change.

## Making them

You need Python with `bpy`, `numpy`, `scipy`, `trimesh` and `pillow`, plus:

- MakeHuman's data folder (`MH_DATA`) and the `makehuman-data` Debian or Ubuntu package (`MH_EXTRAS`)
- the [Gazebo model library](https://github.com/osrf/gazebo_models)

```
python people.py out Kyree        # and Damari, Mike, Raman, OfficerA, OfficerB, OfficerC, Neighbor, Driver
python cars.py gazebo_models out
python town.py gazebo_models out
```

Each makes a `.glb` to upload and a `.json` that says where every piece belongs.

## Putting them in the game

1. Look at every picture first. `upload.py` stops at new ones and saves them, with faint writing brought out, in `out/look`. One of the free uniforms had its maker's web address in a corner, and that got the account banned for a day. When they are clean, `python upload.py --looked out ...` says so. Upload a pack or two at a time.
1. `python upload.py out kyree damari mike raman officera officerb officerc neighbor driver cars town`. The key needs the assets permission, read and write. `ROBLOX_USER` is the number of the account that owns the game. The models stay private to that account.
1. `python to_game.py out` writes `src/server/Packs.json`.
1. Build the game. `src/server/Models.luau` loads the packs when a server starts and swaps them in.

## How people move

The game places stiff pieces, one set per joint, so limbs end in balls that stay closed when they bend. Sitting down swaps in one seamless piece from the waist down (`sitting` in `figure.py`), which has to match `seated` in `src/client/Figure.luau`.

`motion.py` turns motion capture from [mocap.cs.cmu.edu](http://mocap.cs.cmu.edu) into `src/shared/Motions.luau`.

Credits are in the main README.
