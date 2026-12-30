// Rolling: the stance, crouching, carving, pumping, pushing, braking, power slides, landing.
// K (made in index.js) holds the state already turned into "regular rider, tail end": K.ct 1 rolling nose first, -1 tail first;
// K.lean and K.bank + to his heels (+X); K.spin + turning left; K.look the direction of travel in degrees.
import { clamp, smooth, lerp, damp } from '../core/math.js';
import { fig, mix, nudge, toward, track } from './figure.js';

export const FORWARD = fig({});
export const BACKWARD = fig({ hipYaw: -100, chYaw: -122, lkYaw: -165, chSide: -3 });
/** Standing still on the board, relaxed. */
const STILL = { hipH: 0.865, hipFwd: 6, chFwd: 9, chYaw: -62, hipYaw: -80, fOut: 0.17, fUp: -0.49, fFwd: 0.10, bOut: 0.17, bUp: -0.49, bFwd: 0.09, lkYaw: -28, lkDown: 5, bfZ: -0.21 };
export const CROUCH = { hipH: 0.46, hipFwd: 34, chFwd: 45, chSide: 1, hipX: 0.01, bfZ: -0.335, bfHeel: 14, bfYaw: -88, ffZ: 0.105, ffYaw: -66, fOut: 0.26, fUp: -0.46, fFwd: 0.10, bOut: 0.24, bUp: -0.46, bFwd: 0.02, lkDown: 14 };
const TUCK = { hipH: 0.40, hipFwd: 48, chFwd: 74, chYaw: -48, fOut: 0.08, fUp: -0.10, fFwd: 0.42, bOut: 0.16, bUp: -0.12, bFwd: -0.34, bElb: 0.4, lkDown: -4, bfZ: -0.20, ffZ: 0.17, arm: 0.85 };
const FAST = { hipH: -0.05, chFwd: 5, hipFwd: 4, fOut: 0.03, bOut: 0.03, fUp: 0.04, bUp: 0.04 };
const TOE = { hipH: -0.09, chFwd: 10, hipFwd: 8, fUp: 0.20, fOut: 0.10, bUp: 0.10, bOut: 0.08, bFwd: -0.10, ffHeel: 5, bfHeel: 6 };
const HEEL = { hipH: -0.12, chFwd: 7, hipFwd: 12, hipX: 0.03, fFwd: 0.16, bFwd: 0.18, fUp: 0.16, bUp: 0.14, chYaw: 16 };
const LANDED = { hipFwd: 26, chFwd: 34, fOut: 0.12, bOut: 0.12, fUp: 0.05, bUp: 0.05, fFwd: 0.06, bFwd: 0.04, lkDown: 8 };

/** How deep the knees are after touching down: gives softly, stops, comes back up. */
export function landing(land) {
  if (!land || land.t > 1.4) return 0;
  // The speed of the fall itself is kept by his body (kick, in index.js): this starts softly, or it would count twice.
  const v = clamp(Math.abs(land.v || 0), 0.3, 8), depth = Math.min(0.40, 0.035 + 0.075 * v), t1 = 2.67 * depth / v;
  return depth * (land.t < t1 ? smooth(0, t1, land.t) : 1 - smooth(0, 0.30 + depth, land.t - t1));
}

export function rolling(P, K) {
  const S = K.S, back = K.back;
  mix(FORWARD, BACKWARD, back, P);
  const still = 1 - smooth(0.15, 1.2, K.speed), c0 = 1 - Math.pow(1 - clamp(S.crouch || 0), 1.7), tuck = clamp(S.tuck || 0);
  if (still) toward(P, STILL, still);
  P.lkYaw = lerp(K.look, P.lkYaw, still);
  nudge(P, FAST, smooth(4, 10, K.speed));
  // Curves press the rider down; he gives a little, and stands up against it when he pumps.
  const press = clamp((S.load ?? 1) - 1, -0.7, 3);
  P.hipH -= 0.05 * press; P.chFwd += 6 * press; P.hipFwd += 4 * press; P.fOut += 0.03 * press; P.bOut += 0.03 * press;
  if (tuck) toward(P, TUCK, smooth(0, 1, tuck));
  if (c0) {
    toward(P, CROUCH, c0);
    // Winds the shoulders up against the coming turn.
    P.chYaw += clamp(-K.lean, -1, 1) * 24 * c0;
    P.chYaw -= 44 * c0 * back; P.hipYaw -= 14 * c0 * back;
  }
  // Nearly stopped and turning fast: a kick turn, on the back wheels with the shoulders leading.
  const kick = K.M.kick = damp(K.M.kick || 0, smooth(1.0, 2.6, Math.abs(K.spin)) * (1 - smooth(1.6, 2.6, K.speed)) * (1 - c0), 13, K.dt); // the nose comes up, it does not click up
  if (kick > 0.002) { toward(P, { bfZ: -0.325, hipH: 0.70, chFwd: 26, fUp: -0.16, bUp: -0.14, fOut: 0.36, bOut: 0.36 }, kick); P.bdNose += 11 * kick; P.bdY += 0.034 * kick; P.hipZ -= 0.07 * kick; P.chYaw += clamp(K.spin * 9, -34, 34) * kick; P.lkYaw += clamp(K.spin * 14, -50, 50) * kick; }
  carve(P, K);
  const d = landing(S.land);
  if (d) {
    const k = d / 0.40; P.hipH -= d * (P.hipH - 0.33) / 0.47; nudge(P, LANDED, k);
    if (S.land.quality !== 'clean') wobble(P, S.land.quality === 'sketchy' ? 1 : 0.4, S.land.t);
  }
  return P;
}

/** Leaning into a turn: hips to the inside, trunk bent the other way at the waist, lead arm into the turn. */
export function carve(P, K) {
  const b = K.bank, k = Math.abs(b) / 24; if (k < 0.005) return;
  P.hipX += Math.sin(b * 0.01745) * (P.hipH + 0.05) * 0.85;
  nudge(P, b > 0 ? HEEL : TOE, Math.min(1.2, k));
  P.hipFwd -= b * 0.35; P.chFwd -= b * 0.30;
  P.bdRoll -= clamp(b * 0.13, -2.6, 2.6);
  P.chYaw += clamp(K.turn * 7, -16, 16); P.lkYaw += clamp(K.turn * 12, -28, 28);
}

/** Losing it for a moment: arms go round, hips swing, the board shivers. */
export function wobble(P, k, t) {
  const f = k * Math.exp(-2.6 * t) * smooth(0, 0.08, t), a = Math.sin(t * 15), b = Math.cos(t * 13);
  P.chSide += 13 * a * f; P.hipX += 0.045 * b * f; P.hipZ += 0.035 * a * f; P.chFwd += 9 * b * f; P.bdYaw += 6 * Math.sin(t * 19) * f;
  P.fUp += (0.42 + 0.20 * a) * f; P.bUp += (0.42 - 0.22 * a) * f; P.fOut += 0.16 * f; P.bOut += 0.18 * f; P.fFwd += 0.2 * b * f; P.bFwd -= 0.2 * b * f;
}

// One push, 0..1. The hands swing against the legs, the body sinks onto the front leg and rises off the back foot.
const PUSH = track([
  [0, {}],
  [0.14, { ffYaw: -24, ffZ: 0.135, hipYaw: -48, chYaw: -30, chFwd: 27, hipFwd: 18, hipH: 0.755, hipX: 0.00, hipZ: 0.07, bfOn: 0, bpX: -0.04, bpY: 0.30, bpZ: -0.20, bpYaw: -50, bpDown: 12, fFwd: 0.22, bFwd: 0.02, lkYaw: -3, ffKnee: 0 }],
  [0.30, { ffYaw: -10, hipYaw: -26, chYaw: -10, chFwd: 34, hipFwd: 24, hipH: 0.665, hipX: -0.055, hipZ: 0.09, bpX: -0.205, bpY: 0.092, bpZ: 0.26, bpYaw: -12, bpDown: -6, fFwd: 0.33, fUp: -0.31, fOut: 0.17, bFwd: -0.20, bUp: -0.40, bOut: 0.20 }],
  [0.46, { hipH: 0.685, hipZ: 0.11, chFwd: 37, bpZ: -0.10, bpDown: 0, fFwd: 0.12, bFwd: 0.10, fUp: -0.40, bUp: -0.42 }],
  [0.61, { hipH: 0.745, hipZ: 0.13, chFwd: 38, hipFwd: 30, hipYaw: -34, chYaw: -22, bpZ: -0.52, bpY: 0.15, bpDown: 38, bpX: -0.19, fFwd: -0.16, fOut: 0.25, fUp: -0.34, bFwd: 0.33, bUp: -0.27, bOut: 0.16 }],
  [0.74, { hipH: 0.785, hipZ: 0.11, chFwd: 34, bpX: -0.13, bpY: 0.33, bpZ: -0.60, bpDown: 48, bpYaw: -28, bFwd: 0.27, ffYaw: -16 }],
  [0.88, { hipH: 0.80, hipZ: 0.05, hipYaw: -60, chYaw: -42, chFwd: 28, hipFwd: 20, hipX: -0.01, ffYaw: -46, bpX: 0.03, bpY: 0.27, bpZ: -0.30, bpYaw: -74, bpDown: 10, fFwd: 0.04, fUp: -0.33, bFwd: 0.14, bUp: -0.33 }],
  [1, { ...FORWARD, bfOn: 1 }],
]);
const Q = {};
const SWING = (PUSH(0.295, {}).bpZ - PUSH(0.285, {}).bpZ) / 0.01; // how fast the foot comes forward at the end
export function pushing(P, K) {
  const { t, dur } = K.S.push, s = clamp(t / (dur || 0.9));
  PUSH(s, Q);
  // Just before it lands the foot already swings back with the ground, so that it is not stopped dead.
  const wait = (0.295 - s) * (dur || 0.9), T = 0.13; if (wait > 0 && wait < T) Q.bpZ += (0.8 * K.speed + SWING / (dur || 0.9)) * wait * (1 - wait / T) ** 2 * K.ct;
  const in0 = smooth(0, 0.10, s) * (1 - smooth(0.93, 1, s)), v = K.speed;
  mix(P, Q, in0, P); // the ends run into the riding stance he is really in
  P.bfOn = s > 0.075 && s < 0.90 ? 0 : 1; P.ffOn = 1;
  // The foot stays on one spot of the ground while it is down. At speed it cannot stay down as long.
  const down = Math.min(0.31, 0.80 / Math.max(0.5, v) / (dur || 0.9));
  K.pin(1, s > 0.295 && s < 0.30 + down, smooth(0.45, 1, (s - 0.30) / down) * 42);
  K.part = s < 0.295 ? 'push1' : s < 0.30 + down ? 'push2' : 'push3';
  if (v < 1) P.hipZ -= 0.02;
}

/** Foot brake: the back shoe drags flat on the ground beside the tail. */
export function braking(P, K, w) {
  toward(P, { hipH: 0.70, hipYaw: -46, chYaw: -30, hipFwd: 14, chFwd: 16, hipX: -0.03, hipZ: 0.02, ffYaw: -28, ffZ: 0.15, fOut: 0.34, fUp: -0.22, bOut: 0.36, bUp: -0.20, bFwd: 0.02, fFwd: 0.14, lkDown: 12,
    bpX: -0.20, bpY: 0.10, bpZ: -0.02, bpYaw: -14, bpDown: -5 }, w);
  if (w > 0.35) P.bfOn = 0;
  P.bpY += 0.004 * Math.sin(K.time * 60) * w; P.hipH += 0.006 * Math.sin(K.time * 23) * w;
}

/** Power slide: the board turned across the way he rolls (yaw: how far, + left), hips sat back against the slide. */
export function powerslide(P, K, yaw) {
  const k = clamp(Math.abs(yaw) / 80), s = Math.sign(yaw) || 1;
  P.bdYaw += yaw; P.hipYaw += yaw * 0.85; P.chYaw += yaw * 0.45;
  // Away from the way he is going: that is behind the board's leading side.
  toward(P, { hipH: 0.60, fOut: 0.40, bOut: 0.42, fUp: -0.08, bUp: -0.06, fFwd: 0.12, bFwd: 0.10 }, k);
  P.hipZ -= (s * K.ct > 0 ? 0.16 : 0.36) * k * K.ct; P.hipFwd += (s > 0 ? 18 : 6) * k; P.chFwd += (s > 0 ? 14 : 4) * k; P.lkDown += 4 * k;
  P.bdRoll += -s * 3 * k * K.ct; P.bdYaw += 2.0 * Math.sin(K.time * 41) * k;
}

/** Over the coping: from standing on the tail (or rolling off the deck) the front foot stamps the nose down, all the
 *  weight goes over it, and he sinks and stands up into the wall. drop: {t, dur, kind}. */
export function dropping(P, K, drop) {
  const s = clamp(drop.t / drop.dur), on = smooth(0, 0.25, s) * (1 - smooth(0.75, 1, s)), way = K.back > 0.5 ? -1 : 1;
  toward(P, { hipH: 0.56, hipFwd: 28, chFwd: 36, fOut: 0.38, bOut: 0.38, fUp: -0.06, bUp: 0.0, fFwd: 0.14 }, on);
  if (drop.kind === 'stairs') { P.bdNose += 9; P.bdY += 0.03; P.hipZ -= 0.10; P.bfZ = -0.31; return; } // front wheels held up, the back ones clatter down
  P.hipZ += 0.10 * on * way; P.chSide -= 9 * on * way; P.lkDown += 14 * on;
  if (drop.wait) { // standing on the tail at the edge, board sticking out over the ramp, front shoe ready on the bolts
    const w = 1 - smooth(0.0, 0.3, s); toward(P, { hipH: 0.80, bfZ: -0.345, ffZ: 0.15, chFwd: 18, hipFwd: 10, ffKnee: 10, lkDown: 34 }, w);
    P.bdNose += 17 * w; P.bdY += 0.055 * w; P.hipZ -= 0.24 * w;
  }
}

/** Rolling along a wall: low, knees soft, arms wide. The lean uphill comes from carve(). */
export function walling(P, K) {
  toward(P, { hipH: 0.55, hipFwd: 28, chFwd: 32, fOut: 0.42, bOut: 0.42, fUp: 0.0, bUp: 0.04 }, 0.9);
}
