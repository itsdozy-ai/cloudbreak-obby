// Every number that decides how skating feels, in one place. Metres, seconds, radians.
export const TUNE = {
  g: 9.81,
  board: { axle: 0.18, reach: 0.30 },   // axles from the middle; how far ahead of the middle the board bumps into things

  ride: {
    cruise: 5.4,          // pushes stop here
    pushTime: 0.84, pushFrom: 0.30, pushTo: 0.62, // one push, and the part of it with the foot on the ground (0..1)
    pushGain: [2.2, 0.277, 1.9], // speed won by one push = a - b * speed, at most c
    roll: 0.15, drag: 0.004,     // slowing down by itself: roll + drag * v^2
    footBrake: 3.6, slideBrake: 5.6,
    turnRadius: 1.15,     // tightest turn when slow
    carveG: 0.98,         // sideways pull a rider can hold, in g (more where the curve presses harder)
    turnQuick: 8.5,       // how fast the lean follows the stick
    kickturn: 4.4,        // turning on the back wheels when nearly stopped, rad/s
    grip: 0.9,            // wheels hold this much of the load sideways; beyond it gravity pulls the line down
    pumpIdle: 0.020, pumpStick: 0.095, pumpCrouch: 0.026, pumpTimed: 0.045, pumpFade: [9.2, 11.8], // energy from curves, and where it runs out
    maxSpeed: 25,
    stick: 0.05, stickLook: 0.11, // stay on the ground if the surface is at most this far under the free path, looked at this far ahead
    dropSpeed: 1.0,       // least speed off an edge, so that nobody hangs on it
    revertIn: 0.4,        // a revert on purpose must start this soon after landing
    revertAfter: 1.1,     // backwards on flat ground this long with the stick up: turn around
  },
  pop: { low: 0.35, high: 0.75, charge: 0.45, tap: 0.10, flip: 0.55, // heights; time to a full crouch; least crouch; crouch of a one-button trick
    coyote: 0.12, buffer: 0.15, wind: 0.075, grind: [0.28, 0.5], foot: 0.62, vertLow: 0.5, vertHigh: 1.55 }, // vert: extra speed up at the lip
  vert: {
    steep: 0.64, steepBare: 0.52, // lips steeper than this (up part of the normal) send the rider back down the ramp; bare: without coping
    depth: 0.30,          // touch down this far under the coping
    drift: 0.10,          // drifts this far into the ramp at the top
    upright: 0.38,        // how much the rider sits up at the top, 0..1
    spine: 2.6,           // widest top a spine transfer crosses
    deck: 0.85, flick: 0.7,
  },
  air: { spinMax: 8.9, spinVert: 10.4, spinTuck: 1.2, spinUp: 34, spinDown: 13, windUp: 0.45, // rad/s and rad/s^2
    lookEvery: 5 },
  trick: { short: 0.45, long: 0.70, tight: 0.36, caughtAt: 0.90, keep: 0.10, reach: 0.22, letGo: 0.16, twoTap: 0.28, wait: 0.35,
    bodyTurn: 0.36 }, // least time a whole turn of the body takes,
  grind: { rail: 0.10, coping: 0.11, ledge: 0.14, curb: 0.14, slide: 0.03, // friction
    pull: 15,             // how quickly the rider is drawn onto the edge
    least: 0.55, hopSide: 1.15, again: 0.28 },
  balance: { grow: 6, growT: 0.06, stick: 9.5, noise: 0.8, calm: 1.5, still: 0.35, start: 0.1 },
  lip: { least: 0.4, plant: 0.95, longest: 7, out: 0.5 },
  wall: { gravity: 0.42, longest: 1.15, least: 2.0, hopOut: 2.2, hopUp: 2.0 },
  walk: { speed: 1.9, run: 4.3, quick: 9, turn: 11, step: 0.46, climb: 1.95, climbTime: 0.8, jump: 0.55, steep: 0.62, slow: 0.7, radius: 0.24, drop: 0.24 },
  bail: { least: 0.6, longest: 4.2, getup: 1.25 },
  /** How much help. yaw: how far off straight a landing may be; pull: from how far a spin still held is eased to the nearest half turn;
   *  free: the same once the stick has been let go; pullT: how long before landing that starts while the stick is held;
   *  hop: steps up to this high are hopped up by themselves. */
  assist: {
    easy: { hop: 0.42, yaw: 1.40, free: 9, tilt: 1.35, impact: 12.5, caught: 0.45, hurry: 2.2, pull: 9, pullT: 0.40, reach: 0.80, below: 0.26, crash: 6.0, grow: 0.40, noise: 0.4, dropMax: 8, softFall: true, auto: true, revert: true },
    normal: { hop: 0.24, yaw: 0.98, free: 1.3, tilt: 1.0, impact: 10, caught: 0.68, hurry: 1.6, pull: 0.95, pullT: 0.26, reach: 0.58, below: 0.18, crash: 4.2, grow: 0.75, noise: 0.75, dropMax: 6.5, softFall: false, auto: true, revert: true },
    real: { hop: 0, yaw: 0.70, free: 0.5, tilt: 0.75, impact: 8.3, caught: 0.88, hurry: 1.25, pull: 0.45, pullT: 0.14, reach: 0.36, below: 0.12, crash: 3.4, grow: 1.15, noise: 1, dropMax: 3.4, softFall: false, auto: false, revert: false },
  },
};
