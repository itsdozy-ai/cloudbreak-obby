# How the parts fit together

A skateboarding game for the browser: phones first, also keyboard and controllers. One skater (the owner of the game, wearing headphones), one big skatepark, every trick. It should look like a real late afternoon at a real concrete park, and feel smooth: nothing snaps, pops or slides.

## Rules for everybody

- Everything is made here. No libraries, no engines, no code copied from anywhere, no downloaded models, pictures, sounds, music or fonts (system font stacks only). No real brand names or logos, and nothing copied from another game.
- Plain ES modules, no build step, no bundling. Pure modules (sim, anim, rules, park shapes) never touch `window`, `document` or WebGL when loaded, so Node can test them.
- Work only in your own folder and your own `tests/<part>*` and `tools/<part>*` files. Shared files in `js/core/` are fixed: ask in your report if one must change. Never commit. Temporary files go in /tmp/claude-0/s/337200548039/scratchpad/<part>/.
- 60 frames a second on a phone. No allocation-heavy work per frame where it is easy to avoid. The whole frame: under 150 draw calls and 350k triangles.
- Clear short names, comments that say why. Code is read by a beginner afterwards.
- Look at what you make: Playwright with Chromium is installed (`require('playwright')`, WebGL2 works in software with args `['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']`). Serve the folder with a tiny Node static server on a port of your own, never `file://`. Stop only processes you started.
- The game will run in a sandboxed page: no alert, no downloads, no fetch to other hosts, no service worker, storage may throw (use try/catch).

## Measures

Metres, seconds, radians, kilograms. Right-handed, **+Y up**. Everything that has a front faces **+Z**, its left is **+X**, its right is **-X**. A turn about +Y with a positive angle turns left. Vectors, turns (quaternions) and matrices as in `js/core/math.js`. Colours are written as sRGB 0..1; the engine converts.

## The rider's frame (used everywhere)

`S.pos` + `S.rot`. Origin: on the surface, under the middle of the board. +Y: up out of the surface (in the air: the rider's own up). +Z: towards the rider's **natural front foot** (left foot if `stance` is `regular`, right if `goofy`). It is along the board when nothing is being done.

- `S.travel` is +1 when rolling towards +Z, -1 when rolling towards -Z.
- `S.pop` is the end that gets popped: -1 the tail end (-Z), +1 the nose end (+Z).
- Together: travel +1 pop -1 is normal; +1 +1 is **nollie**; -1 -1 is **fakie**; -1 +1 is **switch**.
- Regular rider: chest faces the rider's right (-X). Toe side is -X, heel side is +X. Goofy: the mirror image in X.
- Animation and trick numbers are written once, for a regular rider popping the tail, then mirrored: in Z when `S.pop` is +1, in X when goofy.
- Backside turn for a regular rider = turn right = **negative** angle about +Y. Kickflip = toe edge (-X) comes up and over towards the shins = **negative** angle about +Z.

The board's own origin is the middle, at the level of the wheels' lowest point; nose +Z. Board: 0.81 long, 0.21 wide, deck top 0.105 above the origin, wheelbase 0.36 (axles at z +-0.18, wheels 0.054 across), nose and tail kick up from z = +-0.255 at 20 degrees.

## Trick data

One entry: `{id, name, aka, family, difficulty, how, by, year, source, move}`. `move` by family:

- **flip, basic, air, freestyle flips**: `{roll, shuv, body, pitch, late, foot, dur?}`. `roll` full turns, + kickflip, - heelflip. `shuv` degrees the board yaws over the ground, + backside, - frontside. `body` degrees the rider turns, same signs. `pitch` end over end turns (+1 impossible, wraps round the back foot; -1 forward/dolphin). `foot` front, back or both.
- **grab**: `{hand:'front'|'back'|'both', edge:'toe'|'heel'|'nose'|'tail', where:-1..1, through:'none'|'between-legs'|'behind-back-leg'|'round-front-leg', tweak:'words', boardOff:bool, body}`; plus `pose` (a named tweak that animation knows).
- **grind, slide**: `{contact:'both-trucks'|'front-truck'|'back-truck'|'middle'|'nose'|'tail'|'upside-down'|'edge', angle, pitch, tilt, over:'near'|'far'|null, approach}`. `angle` degrees between board and rail seen from above, `pitch` nose up +, `tilt` roll.
- **lip, plant, manual, footplant, freestyle stances**: `{balance, board, hands, feet, holds}`, plus `pose` (a named pose that animation knows).

## The state `S` (made by sim, read by everybody, changed by nobody else)

```
S = {
  time, mode, modeT,          // mode: 'ride' 'air' 'grind' 'manual' 'lip' 'plant' 'stance' 'wall' 'walk' 'bail' 'getup'; modeT: seconds in it
  pos, rot, vel, spin,        // spin: rad/s about the rider's up
  speed, stance, travel, pop,
  ground: {n:[..], mat:'concrete', slope, vert:bool, wall:bool} | null,   // vert: air above a ramp's lip that comes back down the same ramp
  crouch,                     // 0..1 how loaded the pop is while the ollie button is held
  lean,                       // -1..1 carving, + leans towards the rider's left (+X)
  brake, tuck,                // 0..1
  push: {t, dur} | null,      // one push: t runs 0..dur
  load,                       // how hard the ground presses, in g, smoothed (1 standing, more in curves and landings, 0 in the air)
  land: {t, v, quality},      // seconds since landing, speed into the ground, 'clean' 'ok' 'sketchy'
  popT,                       // seconds since the last pop
  air: {t, height, peak, body, left} | null,   // height over the takeoff; body: degrees turned so far (+ backside); left: seconds to touchdown, predicted
  trick: {def, t, dur, p, caught, hold, kind} | null,  // the trick in the air right now. p: 0..1 progress of a flip. hold: a grab is held. kind 'flip'|'grab'|'late'
  grind: {def, edge, u, side, entry, balance, t} | null,  // side: +1 rail edge is to the rider's left; entry: yaw of the frame before locking on
  balance, balanceV,          // -1..1 for grind, manual, lip, stance; falls over at +-1
  hold: {def, t} | null,      // manual, lip, plant or freestyle stance being held
  walk: {speed, yaw, air, run} | null,
  board: 'feet'|'hand'|'loose'|'fly'|'drop',   // where the skateboard is
  boardT,                     // seconds since that changed
  bail: {t, cause, vel, spin} | null,
  special,                    // 0..1, copied from rules
}
```

In 'grind' the frame's +Z runs along the rail (sign as in `travel`), its origin is where the board meets the rail; animation turns and tips the board by `grind.def.move`. In 'lip' and 'plant' the origin is on the coping, +Y straight up, +Z away from the ramp over the deck. In 'walk' the origin is between the feet and +Z is where the skater faces.

## Input `I` (made by ui each frame, read by sim, rules and camera)

```
I = { x, y,            // move stick; x + is right on the screen, y + is up / forward
      cx, cy,          // look stick or drag, already in radians this frame
      ollie, flip, grab, grind, board, stanceKey, special, camera, pause, respawn,   // true while held
      pressed:{...}, released:{...},   // same names, true for one frame
      dir }            // 0 none, 1 up, 2 up-right, 3 right, ... 8 up-left (from x,y)
```
Buttons: **ollie** hold to crouch, let go to pop (longer hold, higher pop). **flip** in the air: flip trick by direction; on the ground: pops by itself and does it. **grab** in the air: hold for a grab by direction; on the ground: no complies, bonelesses and other footplants by direction; standing nearly still: freestyle stances. **grind** near an edge in the air: locks on, direction picks the grind; on flat ground: manual (up/none), nose manual (down) and variants; at a lip: lip tricks and plants by direction. **board**: riding or fallen or board loose: the skateboard goes to the hand and the skater is on foot; on foot: puts it down and steps on. Works at any time, from any mode. **stanceKey**: switches which end pops (nollie/switch). Tapping flip or grab twice quickly gives the second trick of that direction. **special**: with a full meter, plus a direction: a signature trick.

## Parts and what each one gives

**engine** (`js/engine/index.js`)
```
createEngine(canvas, {quality:'auto'|'low'|'mid'|'high'}) -> E
E.texture(source, {repeat, srgb, mip, aniso}) // source: canvas, image, ImageBitmap or {w,h,data:Uint8Array RGBA}
E.material({kind:'std'|'skin'|'hair'|'foliage'|'sky', color, map, normalMap, orm, emissive, rough, metal, uvScale:[..], alphaTest, doubleSided, vertexColor, transparent, ...})
E.mesh({pos, nor, uv?, color?, joints?, weights?, index})  // Float32Arrays; joints Uint8 x4, weights Uint8 or Float x4; color Uint8 RGBA, r,g,b tint and a = baked shade (occlusion)
E.add(mesh, material, {matrix?, bones?, castShadow=true, receiveShadow=true, instances?:Float32Array of matrices}) -> node {matrix, visible, bones, tint, remove()}
E.sun({dir, color, intensity}); E.sky({...}); E.fog({...})
E.line(points, color, width) optional helper for debug
E.particles({...}) small soft sprites (dust, sparks): .burst(pos, vel, opts)
E.render({eye, at, up, fovY, near, far}, dt, time); E.resize(); E.stats
```
**park** (`js/park/index.js`)
```
buildPark() -> { chunks:[{name, pos, nor, uv, color, index, material:'concrete'|'steel'|...}], instances:[{name, mesh, material, matrices}],
  materials:{name:{...engine material settings, with textures as functions that draw to a canvas: ()=>canvas}},
  solid:{pos:Float32Array, nor:Float32Array (smooth, per corner), index:Uint32Array, mat:Uint8Array per triangle, mats:['concrete',...]},
  edges:[{id, name, type:'rail'|'ledge'|'coping'|'curb', pts:[[x,y,z],..], closed, r (tube radius, 0 for a square edge), up:[..] per point, out:[..] per point (away from the solid side; for coping: towards the ramp)}],
  spawns:[{name, pos, yaw}], zones:[{name, box, about, heights}], bounds:[minx,minz,maxx,maxz], update?(t,dt) }
```
`buildPark` runs in Node too (textures are functions, not called).

**sim** (`js/sim/index.js`)
```
createWorld(solid, edges) -> W    // W.ray(o, d, max) -> {t, p, n, face, mat}|null (n smooth, face: flat normal)
                                  // W.sphere(c, r, hits) -> number of touches: {n, depth, mat} for balls (ragdoll, camera)
                                  // W.edgesNear(p, r)
createSim({world:W, spawns, bus, rules}) -> sim   // sim.state is S. sim.step(I, camYaw, dt) runs at a fixed 1/120
sim.respawn(i), sim.set({stance, assists}), sim.bail(cause)
createCamera({world:W}) -> cam; cam.update(S, I, dt, pose) -> {eye, at, up, fovY, near, far}; cam.yaw
```
**ragdoll** (`js/sim/ragdoll.js`)
```
createRagdoll({world:W, bus}) -> R; R.start(pose, vel, spin, opts) (pose of this frame and of the one before give each part its speed)
R.step(dt); R.pose(outPose); R.settled; R.root (hips position); R.lying -> {pos, yaw, faceUp}
createLooseBoard({world:W, bus}) -> LB; LB.start(p, q, v, w); LB.step(dt); LB.p, LB.q, LB.settled
```
**anim** (`js/anim/index.js`)
```
createAnimator() -> A; A.update(S, dt) -> pose (as newPose in js/core/rig.js, the board included, in the world)
A.from(pose) start blending out of this pose (used after the ragdoll); A.preview(def, t) -> pose for the trick book, no S needed; A.poses (names it knows)
```
Bone turns are away from the rest pose in `js/core/rig.js`: in the rest pose every turn is [0,0,0,1].

**rules** (`js/rules/index.js`)
```
createRules({bus}) -> G
G.pick({context:'flip'|'grab'|'grind'|'manual'|'lip'|'foot'|'stance'|'special', dir, taps, S, edge, angle}) -> trick def | null
G.slots, G.setSlot(context, dir, bank, id), G.tricks (all), G.byId, G.skaters, G.hawk
G.update(S, dt); G.hud -> {combo:[{name, points}], base, mult, score, best, special, message}; G.challenges; G.save()/G.load()
```
**ui** (`js/ui/index.js`): `createInput(root) -> In; In.update(dt) -> I`, `createUi({root, bus, rules, input, onAction}) -> U; U.update(S, dt)`; menus, trick book, legends, touch controls, how to play, settings.
**audio** (`js/audio/index.js`): `createAudio({bus}) -> A; A.start() (from a tap), A.update(S, dt), A.music.{next,prev,toggle,title}, A.volume({sfx,music})`.
**skater** (`js/skater/index.js`): the character model and board model; `createSkater(E) -> {setPose(pose), ...}`.
**main** (`js/main.js`): puts it together.

## Messages on the bus

`push {foot}` · `pop {power, pos, pop}` · `trick {def, kind}` · `catch {def}` · `land {quality, v, mat, pos, airT}` · `grindStart {def, edge, pos, mat}` · `grindEnd {def, t, pos}` · `manualStart` · `manualEnd` · `lipStart {def}` · `lipEnd` · `stance {def}` · `footplant {def}` · `carve {hard}` · `slide {on}` (powerslide) · `joint {v}` (a wheel crosses a saw cut) · `bail {cause, v, pos}` · `bodyHit {v, pos, part}` · `boardHit {v, pos, mat}` · `boardHand` · `boardDown` · `footstep {foot, run, mat}` · `getup` · `respawn` · `zone {name}` · `combo {names, points, mult}` · `comboLost` · `special {on}` · `challenge {id, name}` · `newTrick {def}` · `ui {what}` (menu clicks) · `track {title}`
