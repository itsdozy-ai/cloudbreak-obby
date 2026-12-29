# Skatepark design and skateboarding physics: numbers for the game

Units: metres, seconds, m/s, degrees. Y up. g = 9.81.

**How far to trust each number**
- `[name]` = reported by that source (links at the bottom). This session's network blocked opening pages, so every sourced number was **read from search-result excerpts, not the full page**. Check the page before quoting one publicly.
- `(C)` = computed here from the geometry or physics shown.
- `(E)` = my estimate, to be tuned by eye. No source found.
- Feet converted at 0.3048.

---

## 1. Obstacles

### 1.1 Transition geometry (use one function for every ramp)
- Arc: `x = R·sin(a)`, `y = R·(1 − cos(a))`, for a = 0 to lip angle.
- Lip angle = `acos(1 − h/R)`; run = `sqrt(2Rh − h²)`. If h > R, add `h − R` of flat vertical wall.
- Most ramps are a constant-radius quarter circle, and height is usually 50–75% of radius when the ramp is not vert [halfpipe].
- Concrete rule of thumb: walls up to 1.2 m use R 1.5–2.1; taller walls R 1.8–2.7 [thesis].
- Speed to just reach the lip = `sqrt(2·g·h)`, no friction (C).

| Quarter pipe | Height | Radius | Lip angle (C) | Run (C) | Speed to reach lip (C) | Basis |
|---|---|---|---|---|---|---|
| Baby | 0.60 | 1.50 | 53° | 1.20 | 3.4 | 2 ft high, 5 ft radius plan [supersick] |
| Small | 0.90 | 1.83 | 60° | 1.58 | 4.2 | 3 ft high, 6 ft radius plan [supersick] |
| Medium | 1.20 | 2.10 | 65° | 1.90 | 4.9 | 1.2 m built with R 2.3 [skateboa]; 2.1 inside [thesis] range |
| Standard park | 1.50 | 2.30 | 70° | 2.16 | 5.4 | 1.5 m / R 2.3 [skateboa]; 1.5 m / R 2.1 [edge] |
| Big | 1.83 | 2.44 | 76° | 2.36 | 6.0 | 6 ft cut from an 8 ft transition [oceanbowl] |
| Near vert | 2.40 | 2.60 | 86° | 2.59 | 6.9 | (E) |
| Vert | 3.66 | 3.20 | 90° + 0.46 vert | 3.20 | 8.5 | 12 ft, R 10.5 ft, 1.5 ft vert [oceanbowl] |

### 1.2 Coping, decks, flat
| Item | Value | Source |
|---|---|---|
| Steel coping outside diameter | 60.3 mm (2-3/8") | [rampsmith] [diyskate] |
| Coping / round rail range | 51–64 mm (2–2.5") | [tsp] |
| Sticks out past the transition | 9.5 mm (3/8") | [rampsmith] [diyskate] |
| Sticks up above the deck | 6.4 mm (1/4") | [rampsmith] [f2480] |
| Public-park guide, coping step | 3–4.8 mm | [purdue] |
| Pool coping reveal | 12.7 mm deep end, 9.5 mm mellow shallow end | [federal] |
| Pool coping block size | 0.30 long × 0.30 deep × 0.09 thick, rounded nose, 6 mm joints | (E) |
| Tile band under pool coping | 0.15 tall | (E) |
| Deck depth | 0.9–1.2 (3–4 ft) small ramps [supersick]; 0.91–1.07 typical deck width [tsp]; 1.5+ for bowls (E) | |
| Deck guard rail | 1.07 (42") | [f2334] |
| Flat between obstacles | ≥ 3.0 | [thesis] [framingham] |
| Clear run at each end of a ledge or handrail | 12.2 (40 ft); 3.0 each side of a ledge | [sps] |

Game note: collide with the coping as a separate 30 mm radius cylinder. Real stick-out is so small it barely shows, so exaggerate it to 12–15 mm visually (E).

### 1.3 Half-pipes
| | Height | Radius | Vert | Flat bottom | Width | Source |
|---|---|---|---|---|---|---|
| Mini ramp, small | 0.91 | 1.83 | 0 | 2.4 | 2.4–3.7 | [supersick] [xtreme] |
| Mini ramp, park | 1.2–1.5 | 2.4–3.0 | 0 | 2.4–3.0 | 7.3 | sizes [unitconv]; width [oceanbowl] |
| Mini ramp, big | 1.83 | 2.44 | 0 | 3.0 (E) | 7.3 | [oceanbowl] |
| Vert, typical range | 3.4–4.3 | 3.0–3.7 | 0.15–0.61 | 3.7–4.3 | – | [vertwiki] [grokvert] |
| Vert, Kona (2001) | 3.96 | 3.35 | 0.61 | 4.27 | 23.8 | [kona] |
| Vert, Ocean Bowl | 3.66 | 3.20 | 0.46 | – | 9.75 | [oceanbowl] |
| Vert, Tony Hawk's office | 4.11 | – | – | – | 21.9 | [rsWilkins] |

- Kona extras: 1.8 m channel (gap in the deck), roll-ins 1.2 and 1.8 m tall, 2.4 m escalator (sloping coping) [kona].
- **Vert ramp to build: h 3.96, R 3.35, vert 0.61, flat 4.27, width 20.**

### 1.4 Bowls and pools
| | Depth | Radius | Notes | Source |
|---|---|---|---|---|
| Bird-bath bowl | 1.22 | 2.13 | beginners | [oceanbowl] |
| Pool, shallow end | 1.52 | 2.13 | 6.1 wide | [oceanbowl] |
| Pool, deep end | 2.59 | 2.44 | 8.5 wide, about vert at the lip | [oceanbowl] |
| Vans Combi (Huntington) | 3.66 | 2.97 | ~0.7 vert (C) | [combi] |
| Venice Beach pool | 2.74 deep end | – | park 1,500 m² | [venice] |
| Venice snake run | starts 0.9, ends in 2.1 half-bowl | – | | [venice2] |
| Burnside big bowl | 2.7–3.0, ~6 across | – | 0.6 of block vert with pool coping | [burnside] |
| FDR bunker wall | 3.35, 18.3 long | – | 0.46 vert | [fdr] |
| Olympic park course | 1.5 to 3.2 | – | spines, hips, extensions | [parisTL] |
| Typical range | 0.9–3.7 | – | | [skateparkwiki] |

- Olympic field sizes, Tokyo: park 51 × 33, street 51 × 37 [ariake].
- Bowl corners in plan: radius 2.5–4.0, never less than the transition radius (E). Sweep the same arc around the corner so there is no seam.
- Shallow to deep: floor slopes 8–12° over 3–5 m (E).

### 1.5 Other transition features
| Feature | Dimensions | Source |
|---|---|---|
| Spine | two quarters back to back, h 1.2–1.8, R 2.1–2.4; two copings touching, ~0.13–0.18 total width | (E); smallest built 0.76–0.80 h [diyspine] [larslaj] |
| Hip | two banks or quarters meeting at 90–135° in plan; h 1.2–1.5 | shape [strayterms]; size (E) |
| Volcano | cone bank, h 0.9–1.2, base ⌀ 4.5–5.5, top ⌀ 1.0–1.2, small blend at the foot | (E) |
| Extension | +0.45 to +0.9 above the lip, 2.4–3.6 wide, blended sides | (E) |
| Roll-in | h 1.2–1.8 [kona]; convex top R 1.5, 35–45° face, concave foot R 2.4 (E) | |
| Pump rollers | h 0.3, crest spacing 3.0 (length:height 10:1) [parkitect]; spacing ≥ 3.0 [velosolutions]; range h 0.3–0.8, spacing 3–10 [uci] | cosine shape peaks at 17° (C) |
| Pump berm | radius 4, face 55°, height ≥ 1.3, track ≥ 2.0 wide | [velosolutions] (bike track, usable) |
| Full pipe | ⌀ 6.1 (Upland, 12.2 long) [upland]; ⌀ 7.3 (Louisville, largest) [gwrpipe] | |
| Cradle | biggest ~6.7 [cunningham]; build ⌀ 5.5, 30° past vertical (E) | |
| Mega ramp | starts at 19.8 or 24.4; gaps 18.3 or 21.3; quarter 8.23 tall, riders to 7.6 above it [slate]; built for 24.6 m/s (55 mph) [sdtimes] | quarter R ~8 (E) |

### 1.6 Street
| Feature | Dimensions | Source |
|---|---|---|
| Bank | 20–30° for flowing; 35–40° steep. Limits: 40° [rospa], 50° [thesis]; common 30–45° [ofstandard] | h 0.7–1.5 |
| Blend at bank foot | arc R 0.6–1.0 so wheels never hit a corner | (E) |
| Kicker | h 0.45, length 1.5, R 2.7, width 1.2, exit 32° | (E) |
| Funbox / pyramid | h 0.6–0.9, top 2.4 × 3.6, sides 20–25°; one vendor's is 0.9 × 2.55 × 6.0 | size [tiptiptap]; angles (E) |
| Euro gap | bank up to a raised landing: step 0.51 high [bowie]; 1.2–2.0 long, bank 18–22° (E) | |
| Manual pad | 0.15–0.20 high [backyards]; 2.4–3.6 long × 1.8–2.4 wide (E) | |
| Ledge | 0.30–0.46 high, 0.46 wide | [sps] |
| Ledges at a contest | 0.33 up to 0.76 | [slsNewark] |
| Ledge edge | 50 × 50 × 6 mm steel angle, 3–5 mm rounded | (E) |
| Hubba | 0.41 wide, 20° (max 25°); 0.46 from flat to ledge top, 0.56 at the ledge-to-flat end | [sps] |
| Flat rail | 0.36–0.40 high, 4.0 long, ⌀ 60 mm [tiptiptap]; contest 0.56 [slsNewark]; low learner 0.20–0.30 [backyards] | |
| Down rail | 0.75–0.90 above the stair line, ⌀ 48–60 mm, same slope as stairs, run-outs 0.3 past each end | (E) |
| Kinked rail | contest 0.61 high [slsNewark]; flat 1.2 → down 20° for 2.4 → flat 1.2 (E) | |
| Wallride | 1.2 high product [wallride]; build vertical wall 2.4 × 5, R 0.6 foot (E); record height 2.3 [wallridewr] | |

**Stairs.** Riser 0.17, tread 0.30 (E), slope 29.5° (C).

| Set | Drop | Length | Airtime (C) | Speed needed (C) | Landing speed (C) |
|---|---|---|---|---|---|
| 3 stair | 0.50 | 0.9 | 0.61 | 1.5 + margin | – |
| 5 stair | 0.85 | 1.5 | 0.70 | 2.2 | – |
| 7 stair | 1.19 | 2.1 | 0.77 | 2.7 | – |
| 10 stair | 1.70 | 3.0 | 0.85 | 3.5 | – |
| 12 stair | 2.04 | 3.6 | 0.91 | 4.0 | 6.7 down |
| Wallenberg (4 big steps) | 1.34 | 5.03 [wallenberg] | 0.79 | 6.3 | 5.6 down |
| Lyon 25 | 4.57 | 6.7 [lyon] | 1.22 | 5.5 | 9.7 down |

- Airtime uses take-off 2.2 m/s up. Real riders come in 1.5–2 m/s faster than the minimum (E).
- World Skate rule: biggest stair or gap 1.2–1.6 high, small sections under 0.8 [wsCert]. Olympic street surfaces reach about 2.5 [parisTL].
- El Toro has 20 stairs [fillow]; no reliable height found, ~3.4 (E). Leap of Faith height is disputed, 4.3 or 5.7 [jenkem]. Love Park: no measurements found.

### 1.7 Materials and how they look
| Material | Fact | Look (E unless sourced) |
|---|---|---|
| Concrete, hard steel trowel | 4,000 psi (27.6 MPa) mix [calpoly]; hard steel-trowel finish, no kinks across or up the wall [highlands] [tsp] | #B9B7B0, ±6% cloudy mottling, faint arc-shaped trowel swirls 0.3–0.6 m, roughness 0.35–0.5 |
| Saw-cut joints | grid ~2.4–3.7 m (8–12 ft) [rhinebeck], excerpt was fragmentary | 4 mm wide × 30 mm deep dark line. Flat only. Click sound per axle at `wheelbase / speed` |
| Pour (cold) joints in bowls | radial, one per 2.5–4 m of wall | slight colour change panel to panel, ±4% |
| Steel coping / rails | round pipe | bright worn top strip (metalness 1, roughness 0.2); rust brown underneath |
| Skatelite | 6 mm sheets, 1.22 × 2.44; natural tan, slate and others [skatelite] | tan-brown #8A6A48, satin 0.45, screw rows every 0.2 m, seams every 1.22/2.44 |
| Wax | – | dark, glossy, greasy strip along the top 5 cm of ledge edge, dirty grey-black, uneven |
| Grind wear | – | chipped edge, silver aluminium streaks along travel |
| Wheel marks | – | thin grey-black curved streaks, densest 0.3–1.0 m below coping and on carve lines |

---

## 2. The board
| Part | Value | Source |
|---|---|---|
| Deck length | 0.81 (32"); range 0.79–0.825 | [boardcoast] [tgm] |
| Deck width | 0.21 (8.25"); range 0.19–0.216 | [tgm] [fillowdeck] |
| Deck thickness | 11 mm, 7 plies | (E) |
| Nose / tail (from outer bolts) | 0.174 / 0.167. Nose is longer | [warehouse] |
| Nose and tail kick | 18–21° street; 18 flat, 24 steep; use **20**, curve radius 0.10–0.13 | [opensource] [freedom] |
| Concave | edges ~10 mm above centre | (E) |
| Wheelbase (inner bolts) | 0.362 (14.25"); range 0.343–0.381 | [boardcoast] |
| Axle to axle | 0.44, base board in the Delft model | [delft] |
| Truck height | 53.5–55 mm standard, 52 mid | [indy] |
| Hanger / axle | 149 mm / 216 mm (8.5") | [indy] |
| Truck weight | 0.34–0.40 kg each | [indy] |
| Wheels | ⌀ 52–54 mm, 32 mm wide, 99A | (E), usual street sizes |
| Whole board | 2.0–3.4 kg; use **2.5** | [weight] |
| Underside of deck off the ground | ~0.08; top ~0.09 | (C) truck + wheel radius |
| Tail touches ground at pitch | **~33–35°** | (C) tail tip 0.19 behind axle |
| Pitch inertia / roll inertia / yaw inertia | 0.12 / 0.008 / 0.12 kg·m² | (E) |

**Steering:** steer angle per axle δ: `tan δ = sin(lean) · tan(45°)`. About 1° steer per 1° lean on a 45° baseplate; 1.19 at 50°, 0.84 at 40° [skatewiki]. Turn radius = `0.44 / (2·tan δ)`.

| Deck lean | 5° | 8° | 10° | 15° | 20° | 25° |
|---|---|---|---|---|---|---|
| Turn radius (C) | 2.5 | 1.6 | 1.3 | 0.85 | 0.64 | 0.52 |

---

## 3. Motion

### 3.1 Speeds
| | m/s | Source |
|---|---|---|
| Street skaters observed | 2.7–5.8, mean 4.3 | [fang] |
| Longboard slow / typical / fast | 3.7 / 4.5 / 5.1 | [board] |
| Pushing flat out tops out | ~7.8 | [skatelike], a hobby model |
| Vert, bottom of a 3.96 ramp, no air | 8.8 | (C) |
| Vert, bottom, 2.0 / 3.0 air | 10.8 / 11.7 | (C) |
| Mega ramp design speed | 24.6 | [sdtimes] |
| Fastest (towed) | 33.3 | [danny] |

Targets: cruise 4.5, fast 7, pushing cap 7.8, transition cap 12, hard cap 25.

### 3.2 Pushing
| | Value | Source |
|---|---|---|
| Cadence while pushing | 0.5–1.25 Hz (30–75 a minute) at 2.2–3.9 m/s, rises with speed and slope | [crockett], second-hand |
| Longboard cadence, averaged with gliding | `f = 0.20·v − 0.42` → 0.32 / 0.48 / 0.60 Hz at 3.7 / 4.5 / 5.1 (units inferred) | [boardRG] |
| Speed gain per push | 1.9 at walking speed, 1.3 at 3.3, 0.4 at 6.5 m/s | [skatelike], a hobby model |
| Foot on the ground | 0.25–0.30 s; speed skating push-off is ~0.20 s | (E); [klap] |
| One push cycle | **0.90 s**: front foot turns forward 0–0.12; back foot swings down 0.12–0.27; contact 0.27–0.55; follow-through 0.55–0.72; foot back on tail 0.72–0.90 | (E) |

- Code: `gain = clamp(2.2 − 0.277·v, 0, 1.9)`, which fits the three points and reaches zero at 7.9 m/s (C). Apply it as a half-sine force across the 0.28 s contact, never as a jump in speed.
- During contact the ground foot must stay fixed to the ground (IK), moving back at −v relative to the board.
- Check: at 4.5 m/s and 0.48 pushes a second, a coast loss of 0.23 m/s² needs 0.48 m/s a push. That is the right order (C).

### 3.3 Slowing down
- Measured: ~0.2 m/s lost in ~1 s at ~3 m/s, giving **μ ≈ 0.02 in total** [pumping].
- Code: `a = 0.15 + 0.004·v²` (C, fits the 0.2 above; drag area ~0.5 m² (E)). Coasting from 6 m/s then lasts ~30 s and 84 m (C).
- Rough ground ×2; grass 3 m/s²; power slide 5–6 m/s² (E). Foot brake 2 m/s² (E).

### 3.4 Carving
- Body lean into the turn = `atan(v²/(g·r))`. Comfortable limit ~35° (E), so `r_min = v² / 6.87`:

| Speed | 2 | 3 | 4 | 5 | 6 | 8 | 10 |
|---|---|---|---|---|---|---|---|
| Tightest turn (C) | 0.64* | 1.3 | 2.3 | 3.6 | 5.2 | 9.3 | 14.6 |

  *limited by truck lean at low speed. Kick turns (front wheels up 5–10°, yaw 200–300°/s) go tighter (E).
- On a wall use the surface normal and v²/R load, not world gravity alone, so carving in bowls stays grippy.

### 3.5 Ollie
Measured or modelled facts:
- Airtime of the board: **0.36 ± 0.09 s** (floor sensors) [mdpi].
- Kickflip board height by video: 0.35 ± 0.13 m [mdpi].
- Average ollie height reported in a review: 0.645 m [review], excerpt fragmentary, probably skilled riders.
- Record: 1.143 m (45") [gwrollie]; 45.5" at a contest [etn]; unofficial 1.17 m [olliewiki].
- Tail impact (model): board pitch rate drops from 1,082 to 286°/s, upward speed goes from ~3 to 5 m/s, bounce 0.8 [delft].
- Simulated: front foot starts leaving at 0.046–0.095 s, tail hits at ~0.118–0.126 s [nakashima].
- Higher board goes with more **front-knee bend** (r = 0.85) and front ankle pulled up [apunts].

**Key point:** the board goes higher than the body. Body rise = g·T²/8: only 0.16 m for 0.36 s, 0.25 m for 0.45 s, 0.37 m for 0.55 s (C). The rest comes from tucking the knees. Animate the tuck; do not cheat gravity much.

| Level | Board height | Airtime | Body take-off speed (C) |
|---|---|---|---|
| Tap | 0.20 (E) | 0.36 | 1.8 |
| Average | 0.35–0.45 (E) | 0.45 | 2.2 |
| Good | 0.65 | 0.55 | 2.7 |
| Pro max | 0.95 (E) | 0.65 | 3.2 |
| Record | 1.14 | ~0.70 (E) | 3.4 |

**Timeline for a 0.50 s ollie** (E, built around the facts above; t = 0 is the tail hitting):

| Phase | Time | Board pitch | What happens |
|---|---|---|---|
| Crouch | −0.45 to −0.12 | 0 | hold as long as the button is held; full charge 0.45–0.60 |
| Extend | −0.12 to −0.05 | 0 | hips drive up, arms swing up |
| Pop | −0.05 to 0 | 0 → 33 | tail snaps down, front knee lifts, back leg straight |
| Lift-off | 0 to 0.02 | 33 | back foot leaves the tail |
| Slide | 0.02 to 0.12 | 33 → 38 → 25 | side of front shoe drags up to the nose |
| Level | 0.12 to 0.22 | 25 → 0 | front foot pushes nose forward, back knee tucks |
| Peak | 0.25 | 0 (−5 allowed) | both knees tucked, board touching the feet |
| Drop | 0.25 to 0.45 | 0 | legs extend to meet the ground |
| Land | 0.50 | 0 | four wheels together, or 20–30 ms apart |
| Absorb | 0.50 to 0.70 | 0 | knees bend 40° more |
| Recover | 0.70 to 1.00 | 0 | rise to riding stance |

### 3.6 Flips and spins
| | Value | Source |
|---|---|---|
| Quad flip on flat | 4 flips in 18 frames; at 30 fps (assumed) = 0.15 s a flip, 2,400°/s | [radrat], (C) |
| Fastest estimate | ~2,900°/s | [radrat] |
| Kickflip in a robot-board model | 26 rad/s = 1,490°/s, so 0.24 s a flip; ~0.25 s of free spin | [robotflip], (C) |
| Flip already started | board ~a quarter turned before the front foot leaves it | [braille] |

| Trick (E unless above) | Roll °/s | Yaw °/s | Starts → caught after pop |
|---|---|---|---|
| Kickflip / heelflip | 1,400 | 0 | 0.07 → 0.33 |
| Double flip | 2,200 | 0 | 0.06 → 0.39 |
| Pop shove-it 180 | 0 | 700 | 0.03 → 0.29 |
| 360 shove-it | 0 | 1,150 | 0.03 → 0.34 |
| Varial flip | 1,300 | 650 | 0.05 → 0.33 |
| 360 flip | 1,150 | 1,150 | 0.05 → 0.37 |
| Hardflip / inward heel | 1,250 | 650 | 0.06 → 0.35 |

- Scale the rates so the flip always ends by 65–70% of airtime, then lock the board to the feet over 0.04–0.06 s. Back foot catches first, front foot 20–40 ms later (E).
- Body spins on flat: 180 at 400°/s, 360 at 720°/s (E). Shoulders lead hips by 20–40°.

### 3.7 Air out of transition
Air height is measured from the lip. T = `2·sqrt(2h/g)`. Spin rates assume turning for 85% of the airtime (C):

| Air | Airtime | 360 | 540 | 720 | 900 | 1080 |
|---|---|---|---|---|---|---|
| 0.5 | 0.64 | 663 | – | – | – | – |
| 1.0 | 0.90 | 469 | 704 | – | – | – |
| 1.5 | 1.11 | 383 | 574 | 766 | – | – |
| 2.0 | 1.28 | 332 | 497 | 663 | 829 | – |
| 2.5 | 1.43 | 297 | 445 | 593 | **742** | 890 |
| 3.0 | 1.56 | 271 | 406 | 542 | 677 | **812** |

- Cap body spin at 850°/s tucked, 450°/s open (E). Tucking the limbs speeds up the spin, because angular momentum is conserved [pdx].
- Half-pipe air records: 3.35 m (Caballero, 1987) [caballero]. Guinness's "halfpipe" page shows 2.35 m [gwrhp], which conflicts. Mega ramp 7.77 m [sdtimes]. Normal vert airs 1.5–2.5 (E).
- Grabs: reach starts 0.10–0.15 s after leaving the lip, hand on by 0.25–0.30, hold through the peak, let go ≥ 0.25 s before landing (E). Grabs need ≥ 0.6 s of air.
- After leaving vert, push the skater 0.05–0.10 m/s back toward the wall so they land on the transition, not the deck (E).

### 3.8 Pumping
- Physics: standing up while the curve presses you down does work and turns into speed. Per kg: `ΔKE = (v²/r)·Δl`, with r = R − body height above the board and Δl = leg extension (C). Same idea as the variable-length pendulum model [pumping].
- Example: v = 6, r = 1.6, Δl = 0.3 → +6.8 J/kg, 6.0 → 7.0 m/s if perfect (C). Use **40% efficiency** (E): about +0.4 to 0.5 m/s per good pump.
- Crouch while coming down; stand up just before the flat; crouch again [snex]. Skilled riders follow the ideal timing more closely than beginners [pumping]. How-to guides disagree on the uphill half, so reward extending **anywhere the load is high** (lower 60% of the arc) and crouching where it is low (flat, near the lip).
- Timing window: full reward ±0.12 s, half to ±0.25 s (E). Holding crouch all the time gives nothing.

### 3.9 Grinds and slides
- No measured truck-on-rail friction found. One AI-written page says 0.1–0.3 for waxed steel [grokgrind], unverified.
- Use μ (E): waxed ledge or steel rail 0.12, coping 0.15, plain concrete ledge 0.30, board slides +0.05. Slowdown = μ·g·cos(slope).
- Entering a 4 m flat rail at 5.0 m/s: leave at 4.1 (μ 0.1), 3.6 (0.15), 3.1 (0.2) (C). Down rails steeper than atan(μ), about 7–9°, speed you up.
- Lock-on: approach angle ≤ 25–30° to the rail, truck centre within 0.12 m sideways and 0.15 m up/down, moving down or level (E).

### 3.10 Manuals
- Balance pitch 12–18°, front wheels 0.09–0.14 m up; tail scrapes at ~33–35° (C). Fail at < 3° (wheels touch down, harmless) or > 32° (tail scrape: brake 2 m/s², then loop out) (E).
- Unstable pendulum: `θ'' = k·θ + input + noise`, with k ≈ 9–11 s⁻² for a body 0.9–1.1 m above the axle (C, g/L).

### 3.11 Landing
- Peak force 4.52 ± 0.58 × body weight, ~40–50 ms after touching (0.457 m platform) [frederick]; kickflip 4.61 ± 1.19 [determan]; up to ~8 on an eight-stair handrail, 2.13 m [review]. Landing force is higher than take-off force [walsh].

| Drop | Down speed (C) | Bend 0.35 m: time, mean load (C) | Pose |
|---|---|---|---|
| 0.2 | 2.0 | 0.35 s, 1.6 g | small knee bend |
| 0.5 | 3.1 | 0.22 s, 2.4 g | normal |
| 1.0 | 4.4 | 0.16 s, 3.9 g | deep |
| 1.5 | 5.4 | 0.13 s, 5.3 g | very deep, hand may touch |
| 2.1 | 6.5 | bend 0.50 m: 0.15 s, 5.3 g | full squat |

- Code: crouch as a damped spring, frequency 2.2 Hz, damping 0.8, kicked by the landing speed **into the surface**. Max travel 0.50 m (E).
- Landing on a slope only counts speed into the surface, so a good transition landing feels soft. Forced bail when that speed exceeds 9 m/s (E).

---

## 4. Body poses

- For a 1.75 m skater. Knee, hip and elbow: 0 = straight. Ankle: + = toes up. Trunk: forward lean from upright. **All angles are (E)** except where a source is named: no study found gives a full table of joint angles.
- Regular stance: left foot forward, body side-on (yaw ~80–90° to travel), head turned to look where you go.
- Stance width 0.45–0.55. Front foot just behind the front bolts, back foot on the tail [manual].

| Phase | Front knee | Back knee | Hips | Front/back ankle | Trunk | Arms | Hips height above deck |
|---|---|---|---|---|---|---|---|
| Riding | 25 | 30 | 25 | 10 / 10 | 10 | 25–35° out, elbows 25, loose | 0.82 |
| Pushing: foot plants ahead of front leg | 45 | 20 | front 45, back 25 | 20 / 5 | 25, chest forward | opposite swing ±30 | 0.72 |
| Pushing: toe-off | 35 | 10 | back −20 | 10 / −35 | 30 | opposite arm forward | 0.78 |
| Crouch for ollie | 90 | 95 | 85 | 25 / 20, on ball of back foot | 35 | down and back | 0.48 |
| Pop | 55, rising | 15 | front 60, back 10 | 0 / −35 | 15 | swinging up | 0.88 |
| Slide | 95 | 45 | front 90, back 45 | shoe rolled in 40, toes up | 20 | 80–100° out | – |
| Peak | 105 | 95 | 100 / 90 | 15 / 10 (front toes up [apunts]) | 25 | 90° out | board 0.45–0.55 below hips |
| Catch, dropping | 50 | 50 | 45 | 0 / 0 | 15 | 70° out | – |
| Land, first touch | 35 | 35 | 35 | 5 / 5 | 15 | 60° out | 0.78 |
| Land, deepest | 85–110 | 90–110 | 85–100 | 25 / 25 | 35–40 | out and low | 0.40–0.50 |
| Pump, compressed | 95 | 95 | 90 | 25 / 25 | 30 | forward and low | 0.45 |
| Pump, extended | 20 | 20 | 15 | 5 / 5 | 5 | thrown up | 0.86 |
| 50-50 / 5-0 grind | 45 | 45 | 40 | 10 / 10 | 15 | 70° out, small corrections | 0.70 |
| Board / lip slide | 55 | 55 | 50 | 10 / 10 | 15, shoulders twisted 60–90 to hips | 80° out | 0.66 |
| Manual | 35 | 45 | 40 | 5 / 0 | 5–10 forward [manual], hips over back truck | 60–80° out, wobbling | 0.72 |
| Carve toe side | 45 | 50 | 45 | 25 / 25 | 20, chest into turn | lead arm points into turn | 0.70 |
| Carve heel side | 50 | 55 | 60 (sitting back) | −5 / −5 | 25 | arms forward to balance | 0.68 |
| Grab (indy, melon) | 110 | 110 | 110 | 10 / 10 | 45 | grabbing arm to edge, other up | – |

Rules that matter for looking real:
- Feet stay glued to the deck by IK whenever they are "on". Body leans at the ankles and hips, not as one stiff plank.
- Head and eyes lead. Look at the landing or next obstacle 0.4–0.6 s ahead (E). Order on spins: head, shoulders, hips, board.
- Always-on small motion: hips sway ±1 cm at 0.5–0.8 Hz, arms ±4° noise, knees react to cracks and bumps (E).
- "Frontside" = chest faces the wall or obstacle; "backside" = back faces it. On a wall a frontside carve is the heel-side turn, a backside carve the toe-side turn.
- When fully compressed at the bottom of a transition, add load: extra crouch ≈ 0.04 m per g above 1 (E).

**Bails** (choose by speed and height)

| Bail | When | Motion |
|---|---|---|
| Run out | forward speed < 4, drop < 1 m (E); "low speed, falling forward" [bail] | step off, 3–5 quick steps slowing at 3–4 m/s², arms windmill |
| Knee slide | on transition, pads on [bail] | both knees down, weight slightly back, hands up off the surface, shins flat, slide down (μ ~0.3 (E)), then stand up |
| Tuck and roll | faster falls [bail] | chin in, back round, roll shoulder to opposite hip, 0.6–0.8 s, arms in |
| Ragdoll | speed into ground > 9, head or back hits, rotation off by > 60° (E) | blend animation to physics over 0.10–0.15 s, keep weak muscle pull toward a tuck so it does not flop |

- Board keeps its own velocity plus spin and rolls away. "Bring board back" button: flies to hand in 0.35 s, then a 0.45 s drop-and-step-on (E).
- Real skaters' landing forces are lower when they land than when they bail to their feet [bailforce], so give bails a visible heavy knee bend.

---

## 5. Making it feel smooth

**What games did**
- *Skate* reads the stick 120 times a second [flickit] and runs physics at 60 Hz to match [blackwood].
- *Skate* (2025): FOV 50–120, default 65; framing high = shoulders, low = hips [eaAccess]. "Maintain Camera Distance" keeps distance fixed as FOV changes [eaHelp]. Real skate filmers shoot very low with a fisheye [tactics].
- *Tony Hawk*: camera and responsiveness treated as one thing; after leaving vert the camera swings to look down at the landing [jenkemOral]. Fun first, realism second [thpsWiki].
- THPS: grind and manual balance are separate meters [psn]; more time on the meter means more correcting [twinfinite].
- *Skater XL*: one stick per foot, no canned tricks [ps]. *Session*: no rail snap or hidden help [session]. Both are hard for new players, so for kids follow THPS help with Skate looks (my recommendation).

**Input help**

| Setting | Value | Source |
|---|---|---|
| Input buffer (ollie, flip, grind) | 0.12–0.15 s | 100–150 ms [gamejuice] |
| Late-ollie grace after rolling off an edge or lip | 0.10 s | 80–120 ms [gamejuice] |
| Grind button held early | up to 0.30 s before contact | (E) |
| Manual input before landing | up to 0.25 s before, 0.10 s after | (E) |
| Visible response to any press | ≤ 1 frame (crouch starts at once) | (E) |

**Landing forgiveness** (E). Board yaw from travel direction (treat 180° as fakie/switch, so error is 0–90°):

| Error | Result |
|---|---|
| 0–20° | clean: snap straight over 0.12 s, no speed loss |
| 20–40° | sketchy: wobble, arms out, −15% to −30% speed, short wheel slide |
| 40–55° | very sketchy: one-hand touch, −50% |
| > 55° | bail |

- Pitch or roll off the surface: fine < 20°, auto-corrected < 35°, bail > 45°.
- While dropping, turn the board toward the surface normal at up to 180°/s and pull yaw toward the nearest clean angle at 90°/s when no input is held.
- Landing part on the deck and part on the ramp: slide the skater to whichever side is nearer instead of hanging up.

**Balance meter** (E, on the pendulum of 3.10)
- Needle x from −1 to 1: `x'' = 6·x·(1 + 0.06·t) + 9·input + noise(±0.8)`, damping 1.5. Bail at |x| = 1.
- Start at x = ±0.10 with direction from entry error. First 0.4 s has no growth. Re-entering the same grind starts 25% harder.
- Drive the body with it: hips and arms lean with x, so players can read the skater and not only the bar.
- Kid mode: noise ×0.4, bail replaced by a soft step-off.

**Camera** (E unless sourced)

| | Riding | Vert air | Street gap |
|---|---|---|---|
| Distance behind | 3.4, to 4.4 at speed 10 | 5.0, pulls away from the wall | 4.0 |
| Height above ground | 1.3 (low mode 0.5) | above skater, looks down after the peak | 1.1 |
| FOV (vertical) | 58 → 68 at speed 10; low mode 75 | 65 | 62 |
| Look at | hips + 0.35 s of velocity ahead | landing spot | landing spot |

- Smoothing: `k = 1 − exp(−rate·dt)`, never a fixed lerp; rates of 5–12 are typical [camskill]. Use position 8, yaw 5, height 4, FOV 3, look-at 10.
- Follow **velocity direction**, not board yaw, or flips and slides shake the view. In the air freeze yaw following. Flip smoothly over 0.4 s for fakie, never spin.
- Do not copy small bumps into the camera. Landing: dip 0.04–0.10 m, back in 0.25 s. Roll into carves ≤ 3°. Shake only on bails.
- Sphere-cast 0.25 m against walls; pull in fast (rate 20), ease out slowly (rate 3).

**Simulation**
- Fixed step 1/120 s (matches a 120 Hz input read), draw with interpolation between the last two states.
- On ground: ray or sphere test per truck, average the normals, move along the surface tangent, keep |v| when the slope changes smoothly. This stops speed being lost on every mesh triangle.
- Use **exact arcs** for ramp collision (normals from the formula), not mesh triangles; mesh ≥ 24 segments per quarter for looks.
- Stick to the surface while the load `g·n.y ± v²/R` is above 0 (+ on concave curves, − on convex), plus snap 0.05 m for tiny gaps. Leave only at coping, kicker lip or a real edge.
- Speed kept on a kink: `cos(kink)`, but blend anything under 25° to no loss (E).
- Transition gravity 9.81 works for vert. For street, gravity ×1.0–1.15 falling only feels crisper (E); going higher looks fake.
- Animation: blend poses with 0.06–0.10 s for pops, 0.15–0.25 s for everything else; use springs on hips, arms and head so nothing stops dead (E).
- Sound sells speed: rolling pitch and volume follow speed; concrete vs wood vs steel; crack clicks; pop, catch and four-wheel slap on the exact frame.

---

## 6. Gaps
- Not found: Love Park, Hubba Hideout, Marginal Way sizes; measured grind friction; measured joint-angle tables; measured pop-to-catch times; measured vert speeds.
- The Skatepark Project guide (page text), World Skate certification PDF, Delft ollie paper and *Mechanical Optimization of Skateboard Pumping* are the best four to read in full once those sites are reachable.

## 7. Sources
Link definitions (view the raw file to read them as a list).

[halfpipe]: https://en.wikipedia.org/wiki/Half-pipe
[thesis]: https://www.theseus.fi/bitstream/handle/10024/98780/Teodor_Thesis_2015_final.pdf?sequence=1
[supersick]: https://www.supersickprinting.com/pages/how-to-build-a-mini-ramp
[skateboa]: https://skateboa.org/the-skatepark/
[edge]: https://www.kwinana.wa.gov.au/council/documents,-publications-and-forms/publications-and-forms-(all)/information-sheets-and-guides/2021/edge-skatepark-brochure
[oceanbowl]: https://oceancitymd.gov/oc/departments/recreation-parks/skate-park/layout/
[rampsmith]: https://rampsmith.com/
[diyskate]: https://diyskate.com/mini_03.html
[tsp]: https://static1.squarespace.com/static/5ebecf15da3f1d1078d5a551/t/682ab0e9105975117c944530/1747628280449/Best-Practices-Guide-4.0.pdf
[f2480]: https://pdfcoffee.com/in-ground-concrete-skatepark-standard-guide-for-pdf-free.html
[f2334]: https://cdn.standards.iteh.ai/samples/99913/e7d2b1cddea2492cac27baf42dc165a9/ASTM-F2334-18.pdf
[purdue]: https://apps.lib.purdue.edu/standards/uploads/Design%20considerations%20for%20skateparks1549819618774.pdf
[federal]: https://juicemagazine.com/home/the-story-of-the-federal-stone-pool-coping-family/
[framingham]: https://framinghammatters.blogspot.com/2015/08/elements-of-good-skatepark-design.html
[sps]: https://parents4sk8parks.org/pdf/SPS_visual_glossary_street_r1.pdf
[xtreme]: https://www.xtremeskater.com/ramp-plans/mini-ramp/
[unitconv]: https://www.unitconverty.com/sports/skateboard-ramp-dimensions.php
[vertwiki]: https://en.wikipedia.org/wiki/Vert_ramp
[grokvert]: https://grokipedia.com/page/Vert_ramp
[kona]: https://www.konaskatepark.com/kona-vert-ramp-history/
[rsWilkins]: https://www.rollingstone.com/culture/culture-features/jimmy-wilkins-profile-vert-skateboarding-olympics-1235074242/
[combi]: https://myskatespots.com/listing/vans-huntington-beach-skatepark/
[venice]: https://en.wikipedia.org/wiki/Venice_Beach_Skatepark
[venice2]: https://www.surfertoday.com/skateboarding/the-story-of-venice-beach-skatepark
[burnside]: http://burnsideproject.blogspot.com/
[fdr]: https://www.skateboarding.com/magazine-archive/fdr-skatepark
[parisTL]: https://www.olympic.sk/sites/default/files/field_media_file/2024-07/Paris%202024%20%E2%80%93%20Skateboarding%20Team%20Leaders%20Guide_July%202024.pdf
[skateparkwiki]: https://en.wikipedia.org/wiki/Skatepark
[ariake]: https://www.sports-tokyo-info.metro.tokyo.lg.jp/english/tokyoSportsFacilities/facility/13.html
[diyspine]: http://www.diyskate.com/micro_spine.html
[larslaj]: https://www.larslaj.com/product/spine--ramp/204
[strayterms]: https://www.strayrocket.com/skatepark-terminology/
[parkitect]: https://www.parkitect.ch/blog/how-to-build-a-backyard-dirt-pumptrack
[velosolutions]: https://velosolutions.com/velosolutions-pump-track-standards/
[uci]: https://manuals.plus/uci/pump-track-guide-manual.pdf
[upland]: https://www.concretedisciples.com/global-skatepark-directory/closed-skateparks/1970s-rip-skateparks/1970s-ca-skateparks-rip/the-pipeline-upland/
[gwrpipe]: https://www.guinnessworldrecords.com/world-records/106992-largest-full-pipe-in-a-skatepark
[cunningham]: https://skatethestates.com/biggest-skateparks-in-the-usa/
[slate]: https://slate.com/culture/2005/08/attack-of-the-nine-story-skateboard-ramp.html
[sdtimes]: https://timesofsandiego.com/sports/2015/10/16/way-to-go-monster-skateboard-ramp-in-cuyamacas-yields-world-record-air/
[rospa]: https://millbrook-pc.gov.uk/wp-content/uploads/2025/06/Skate_Park02-06-2025_08-16-47_SI0000281274.pdf
[ofstandard]: https://ofstandard.com/general/standard-dimensions-of-skateboard-park
[tiptiptap]: https://issuu.com/tiptiptap/docs/catalogue_skateparks_2022
[bowie]: https://cityofbowie.org/DocumentCenter/View/323/skateparkplans?bidId=
[backyards]: https://www.luckybackyards.com/blogs/how-to-design-a-backyard-skatepark-that-attracts-skaters
[slsNewark]: https://www.skateboarding.com/news/street-league-newark-course-preview
[wallride]: https://velosolutions.com/product/skills-wallride/
[wallridewr]: https://www.trucksandfins.com/en/obstacles/wallride/27
[wallenberg]: https://en.wikipedia.org/wiki/Wallenberg_Set
[lyon]: https://en.wikipedia.org/wiki/Lyon_25
[wsCert]: https://www.worldskate.org/images/Documents/2023/FINAL_World_Skate_-_Facility_Certification_Rules_Vesrion_1.0_-_October_2021_1.pdf
[fillow]: https://fillow.net/en/blog/top-20-most-iconic-skate-spots-world
[jenkem]: https://www.jenkemmag.com/home/2017/07/27/charted-skateboardings-iconic-spots/
[calpoly]: https://digitalcommons.calpoly.edu/cgi/viewcontent.cgi?article=1788&context=cmsp
[highlands]: https://highlandsnj.gov/wp-content/uploads/2023/04/2022-11-02-HighlandsNJ_100CD_BSE.pdf
[rhinebeck]: https://www.rhinebeckny.gov/uploads/3/9/4/4/39447425/2023_skate_park_phase_1_option_1.pdf
[skatelite]: https://www.surfacematter.co.uk/shop/skatelite-pro-2440-x-1220-sheets?variant=28538418381
[boardcoast]: https://www.boardcoast.com/skateboarding/what-is-wheelbase-on-a-skateboard/
[tgm]: https://tgmskateboards.com/pages/buyer-s-guide-decks
[fillowdeck]: https://fillow.net/en/guides/how-to-choose-a-skateboard-deck
[warehouse]: https://www.warehouseskateboards.com/help/Skateboard-Decks-Buying-Guide
[opensource]: https://shop.opensourceboards.com/blogs/blog/skateboard-design-tail-angle-and-radius
[freedom]: https://freedomskateshop.at/en-us/blogs/skate-tech/nose-tail-kick
[delft]: https://link.springer.com/article/10.1007/s12283-023-00448-y
[indy]: https://www.skatedeluxe.com/en/p/independent-149-stage-11-bar-standard-truck-flat-black-8-5_p147561
[weight]: https://skateboardsession.com/boards-and-parts/how-much-do-skateboards-weigh/
[skatewiki]: https://blog.skate.ch/en/wiki/achsenhoehen-geometrie
[fang]: https://transfersmagazine.org/magazine-article/issue-1/faster-than-walking-more-flexible-than-biking-skateboarding-as-a-real-mobility-mode/
[board]: https://pubmed.ncbi.nlm.nih.gov/25085605/
[boardRG]: https://www.researchgate.net/publication/264463468_Self-selected_speeds_and_metabolic_cost_of_longboard_skateboarding
[skatelike]: https://github.com/davidhernandeze/skatelike
[danny]: https://en.wikipedia.org/wiki/Danny_Way
[crockett]: https://github.com/k06a/homy/pull/603
[klap]: https://www.researchgate.net/publication/12585217_Push-off_mechanics_in_speed_skating_with_conventional_skates_and_klapskates
[pumping]: https://arxiv.org/html/2312.17671v2
[mdpi]: https://pmc.ncbi.nlm.nih.gov/articles/PMC13119854/
[review]: https://pmc.ncbi.nlm.nih.gov/articles/PMC11239769/
[gwrollie]: https://www.guinnessworldrecords.com/world-records/skateboarding-highest-ollie
[etn]: https://merryjane.com/?p=41233
[olliewiki]: https://en.wikipedia.org/wiki/Ollie_(skateboarding)
[nakashima]: https://www.researchgate.net/figure/Schematic-figure-to-explain-the-principle-of-the-Ollie-jump-a-Stage-1-The-rider_fig5_354369693
[apunts]: https://revista-apunts.com/en/3d-kinematic-analysis-of-the-ollie-maneuver-on-the-skateboard/
[radrat]: https://radratvideo.com/many-flips-possible-flat-5-6-7-skate-physics/
[robotflip]: https://github.com/Zzzzz2007-lmh/Controlling-A-Kickflip
[braille]: https://www.brailleskateboarding.com/blogs/learn-to-skate/kickflip-slow-motion-tutorial
[pdx]: https://www.pdxmonthly.com/news-and-city-life/2014/04/explaining-physics-with-skateboards-april-2014
[caballero]: https://en.wikipedia.org/wiki/Steve_Caballero
[gwrhp]: https://www.guinnessworldrecords.com/world-records/highest-air-on-a-skateboard-(halfpipe)
[snex]: https://www.snexplores.org/article/skateboard-pumping-math-physics
[grokgrind]: https://grokipedia.com/page/Grind_(skateboarding)
[frederick]: https://www.researchgate.net/publication/7021835_Biomechanics_of_Skateboarding_Kinetics_of_the_Ollie
[determan]: https://www.academia.edu/54426251/Kinetics_of_the_skateboarding_kick_flip
[walsh]: https://lida.sport-iat.de/svd/Record/4079577?lng=en
[manual]: https://www.surfertoday.com/skateboarding/how-to-manual-on-a-skateboard
[bail]: https://nollie.zone/skateboarding/falling-safe/
[bailforce]: https://www.researchgate.net/publication/254236995_High_impact_forces_in_skateboarding_landings_affected_by_landing_outcome
[flickit]: https://www.gamedeveloper.com/console/ea-s-blackwood-text-based-prototype-perfected-i-skate-i-s-control-scheme
[blackwood]: https://www.gamedeveloper.com/design/new-tricks-scott-blackwood-talks-i-skate-i-and-i-skate-2-i-
[eaAccess]: https://www.ea.com/able/resources/skate
[eaHelp]: https://help.ea.com/en/articles/skate/skate/settings-guide/
[tactics]: https://www.tactics.com/info/how-to-film-skateboarding-with-a-fisheye-lens
[jenkemOral]: https://www.jenkemmag.com/home/2017/01/13/the-oral-history-of-the-tony-hawks-pro-skater/
[thpsWiki]: https://en.wikipedia.org/wiki/Tony_Hawk's_Pro_Skater
[psn]: https://psnprofiles.com/guide/10893-tony-hawks-pro-skater-1-2-trophy-guide
[twinfinite]: https://twinfinite.net/guides/tony-hawk-pro-skater-12-how-to-manual-2020/
[ps]: https://blog.playstation.com/2020/07/28/a-closer-look-at-skater-xls-controls-out-today-on-ps4/
[session]: https://www.thegamer.com/session-interview-how-a-tiny-indie-studio-made-the-worlds-best-skateboarding-simulator/
[gamejuice]: https://www.gamejuice.co.uk/articles/coyote-time-input-buffering
[camskill]: https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/main/skills/disciplines/camera-systems/SKILL.md
