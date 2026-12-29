// Bonelesses, no complies, bean plants, fastplants: one foot goes to the ground, he jumps off it, the board comes up
// with the other foot (or with the hand), and both feet get back on. First part rolling, second part in the air.
import { clamp, smooth, lerp } from '../core/math.js';
import { toward } from './figure.js';
import { hold } from './grabs.js';
import { flipping } from './air.js';

/** Which kind: the foot that steps off (0 front, 1 back), the hand and edge that hold the board. */
export function plantKind(def) {
  const id = def.id;
  if (/no-comply/.test(id)) return { off: 0 };
  if (/bean/.test(id)) return { off: 0, hand: 0, edge: 'nose', where: 0 };
  if (/fast/.test(id)) return { off: 1, hand: 1, edge: 'toe', where: 0.1 };
  return { off: 0, hand: 1, edge: 'toe', where: 0 };
}

/** Stepping off: k 0..1 while he still rolls. The planted shoe stays on its spot of the ground. */
export function stepOff(P, K, k) {
  const { off, hand, edge, where } = plantKind(K.def), go = smooth(0, 0.7, k), front = off === 0;
  toward(P, { hipH: hand === undefined ? 0.64 : 0.52, hipFwd: hand === undefined ? 22 : 36, chFwd: hand === undefined ? 26 : 52, hipX: -0.05, hipZ: front ? 0.08 : -0.08, fUp: -0.10, bUp: -0.10, fOut: 0.38, bOut: 0.36, bfZ: front ? -0.335 : -0.22, chYaw: -58 }, go);
  if (front) { P.ffOn = 0; Object.assign(P, { fpX: lerp(0.05, -0.20, go), fpY: lerp(0.197, 0.09, smooth(0.3, 0.9, k)) + 0.08 * Math.sin(Math.PI * Math.min(1, k / 0.8)), fpZ: lerp(0.15, 0.34, go), fpYaw: lerp(-64, -46, go), fpDown: 0 }); }
  else { P.bfOn = 0; Object.assign(P, { bpX: lerp(0.05, -0.18, go), bpY: lerp(0.197, 0.09, smooth(0.3, 0.9, k)) + 0.08 * Math.sin(Math.PI * Math.min(1, k / 0.8)), bpZ: lerp(-0.25, -0.26, go), bpYaw: -78, bpDown: 0 }); }
  if (hand !== undefined && k > 0.25) hold(K, hand, edge, where);
  if (hand === undefined) P.bdNose = 16 * smooth(0.6, 1, k); // the tail goes down as the weight leaves the front
  K.pin(off, k > 0.8, 0);
}

/** In the air: u 0..1 of the flight, mv the trick's turns. */
export function flyOff(P, K, mv, u) {
  const { off, hand, edge, where } = plantKind(K.def), front = off === 0, turns = mv.roll || mv.pitch || (mv.shuv || 0) !== (mv.body || 0);
  const back = u > 0.56, leg = smooth(0.02, 0.30, u) * (1 - smooth(0.42, 0.64, u));
  P.bdNose = (hand === undefined ? 34 : 14) * Math.sin(Math.PI * clamp(u / 0.62)); P.bdY += 0.10 * Math.sin(Math.PI * clamp(u / 0.8));
  P.hipH = Math.max(P.hipH, 0.60); P.ffRoll = 0;
  if (turns) { // the board does its own thing first
    const p = clamp(u / 0.66); if (p < 1) { flipping(P, K, { ...mv, foot: 'back' }, p); }
  } else if (front) { P.ffOn = back ? 1 : 0; P.bfOn = 1; P.bfZ = -0.30; } else { P.bfOn = back ? 1 : 0; P.ffOn = 1; }
  if (u < 0.66) { // the leg he jumped from: straight down behind the jump, then up and over onto the board
    const down = 1 - smooth(0.0, 0.34, u);
    if (front) { P.ffOn = back && !turns ? 1 : 0; Object.assign(P, { fpX: lerp(0.05, -0.24, Math.max(leg, down)), fpY: lerp(0.30, -0.06, down * 0.9) + 0.10 * leg, fpZ: lerp(0.20, 0.36, Math.max(leg, down)), fpYaw: -52, fpDown: 30 * down + 8 }); }
    else { P.bfOn = back && !turns ? 1 : 0; Object.assign(P, { bpX: lerp(0.05, -0.22, Math.max(leg, down)), bpY: lerp(0.30, -0.06, down * 0.9) + 0.08 * leg, bpZ: lerp(-0.24, -0.34, Math.max(leg, down)), bpYaw: -76, bpDown: 30 * down + 8 }); }
  }
  if (hand !== undefined) { toward(P, { chFwd: 42, hipFwd: 32, chYaw: -62 }, 0.8 * (1 - smooth(0.6, 0.75, u))); if (u < 0.62) hold(K, hand, edge, where); }
}
