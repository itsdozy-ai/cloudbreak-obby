// Putting the board onto something (a rail, coping, two wheels, its tail tip) and the rider over it; and what a balance meter does to a body.
import { v3, quat, clamp, smooth, lerp } from '../core/math.js';
import { boardTurn } from './figure.js';
import { DECK, deckTop, deckUnder, footOnDeck } from './deck.js';

/** Points of the board that can rest on an edge, in the board's own space. */
export const REST_ON = {
  'both-trucks': [0, 0.036, 0], 'back-truck': [0, 0.036, -DECK.truck], 'front-truck': [0, 0.036, DECK.truck],
  middle: [0, DECK.under, 0], nose: [0, deckUnder(0.325), 0.325], tail: [0, deckUnder(-0.325), -0.325],
  blunt: [0, 0.070, -0.262], noseblunt: [0, 0.070, 0.262], 'upside-down': [0, DECK.top, 0],
  wheels: [0, 0, 0], 'back-wheels': [0, 0, -DECK.truck], 'front-wheels': [0, 0, DECK.truck],
  tailtip: [0, deckTop(-0.405), -0.405],
};

/** Turns the board (yaw + left, nose + up, roll + heel edge up) with point c resting at `at`, and moves the body so
 *  it stands over the feet. w: share of the weight on the front foot. pull: how far the hips come back over the contact. */
export function seat(P, c, yaw, nose, roll, { at = [0, 0, 0], w = 0.5, pull = 0.5 } = {}) {
  const q = boardTurn(yaw, nose, roll), piv = [0, P.bdPiv, 0], r = v3.add(at, v3.sub(quat.rot(q, v3.sub(piv, c)), piv));
  P.bdYaw = yaw; P.bdNose = nose; P.bdRoll = roll; P.bdX = r[0]; P.bdY = r[1]; P.bdZ = r[2];
  const o = v3.sub(at, quat.rot(q, c)), up = quat.rot(q, [0, 1, 0])[1];
  const point = z => v3.add(o, quat.rot(q, [0, up >= 0 ? deckTop(z) : deckUnder(z), z])), b = v3.lerp(point(P.bfZ), point(P.ffZ), w);
  P.hipH += b[1] - DECK.top; P.hipX += lerp(b[0], at[0], pull); P.hipZ += lerp(b[2], at[2], pull);
}
/** Turns the rider with the board: hips most of the way, shoulders less, so the chest opens towards the way he slides. */
export function twistWith(P, yaw, hips = 0.86, chest = 0.42) { P.hipYaw += yaw * hips; P.chYaw += yaw * chest; }

/** Feet standing on the underside of a board that is upside down. */
export function feetUnder(K, front, back) {
  K.post(C => { for (const [i, f] of [[0, front], [1, back]]) if (f) { const l = C.foot[i]; footOnDeck(l.held.p, l.held.q, f.x || 0, f.z, -f.yaw, 0, 0, 0, -1); l.on = 1; } });
}
/** The place in the rider's frame of a point of the board, once the figure is built. */
export const onBoard = (C, p) => v3.add(C.board.p, quat.rot(C.board.q, p));

/** S.balance, -1..1: the hips go one way, the shoulders fight it, and close to falling the arms go round. axis 'x' sideways, 'z' along the board. */
export function balancing(P, K, axis = 'x', b = clamp(K.S.balance || 0, -1.1, 1.1) * (axis === 'x' ? K.mx : K.mz)) {
  const a = Math.abs(b), wild = smooth(0.40, 0.95, a), t = K.time, s = Math.sign(b);
  if (axis === 'x') { P.hipX += 0.085 * b; P.chFwd -= 11 * b; P.hipFwd -= 4 * b; }
  else { P.hipZ += 0.085 * b; P.chSide -= 13 * b; P.hipSide -= 4 * b; P.bdNose -= 5 * b; }
  P.lkTilt += 5 * b;
  // The arm on the high side goes up, the other presses down.
  P.fUp += 0.14 * s * a; P.bUp -= 0.14 * s * a; P.fOut += 0.05 * a; P.bOut += 0.05 * a;
  if (wild) {
    const w = 12.5; // arms like windmills
    P.fUp += wild * (0.12 + 0.24 * Math.sin(t * w)); P.fFwd += wild * 0.22 * Math.cos(t * w); P.bUp += wild * (0.12 + 0.24 * Math.sin(t * w + 2.4)); P.bFwd += wild * 0.22 * Math.cos(t * w + 2.4);
    P.hipH -= 0.05 * wild; P.chSide += 5 * wild * Math.sin(t * 9.0); P.hipZ += 0.02 * wild * Math.sin(t * 8.1);
  }
}

