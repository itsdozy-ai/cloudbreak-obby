// A figure is a flat list of numbers that says how the skater stands: hip height, where the chest faces,
// where the hands are, which spot of the deck each foot is on, how the board is turned.
// Angles in degrees, places in metres. Always a regular rider: left foot (f, front) at +Z, right foot (b, back) at -Z.
import { v3, quat } from '../core/math.js';
import { OFFSET, B, ANKLE } from '../core/rig.js';
import { DECK, RAD, footOnDeck } from './deck.js';

export const NEUTRAL = {
  hipH: 0.80, hipX: 0.0, hipZ: 0.0,          // hip joint above the deck; moved towards the heels (+X) and the nose (+Z)
  hipYaw: -76, hipFwd: 14, hipSide: 0,       // facing (-90 = square to the toe side), bent forward, leaning to his own right
  chYaw: -52, chFwd: 24, chSide: 3,
  lkYaw: -6, lkDown: 8, lkTilt: 0,           // where the eyes go
  // Hands from their shoulder: out to the side, up, forward of the chest. elb lifts the elbow, tw turns the palm down, fl bends the wrist.
  fOut: 0.27, fUp: -0.38, fFwd: 0.13, fElb: 0, fTw: 35, fFl: 8, fCurl: 28,
  bOut: 0.27, bUp: -0.38, bFwd: 0.10, bElb: 0, bTw: 35, bFl: 8, bCurl: 28,
  arm: 0.5,                                  // how much the arms tip with the chest
  // Feet on the deck: along it, across it, toes' direction, lift, heel raise, roll, knee out, 1 = on the deck.
  ffZ: 0.150, ffX: 0.0, ffYaw: -64, ffLift: 0, ffHeel: 0, ffRoll: 0, ffKnee: 4, ffOn: 1, ffToe: 0,
  bfZ: -0.245, bfX: 0.0, bfYaw: -86, bfLift: 0, bfHeel: 0, bfRoll: 0, bfKnee: 4, bfOn: 1, bfToe: 0,
  // Feet off the deck: the ankle in the rider's frame, and the shoe's direction, toes down, roll.
  fpX: 0.05, fpY: 0.195, fpZ: 0.150, fpYaw: -64, fpDown: 0, fpRoll: 0,
  bpX: 0.05, bpY: 0.195, bpZ: -0.245, bpYaw: -86, bpDown: 0, bpRoll: 0,
  bdX: 0, bdY: 0, bdZ: 0, bdYaw: 0, bdNose: 0, bdRoll: 0, bdPiv: 0.07, // the board: moved, turned left, nose up, heel edge up; bdPiv: height of the point it turns about
  bal: 0.5,                                  // hips move back by this much of the chest's reach, so the weight stays over the feet
  pitch: 0, bank: 0, twist: 0,               // the whole rider tipped nose-wards, to the heel side, turned left (about the point below)
  pivY: 0.6,
};
export const KEYS = Object.keys(NEUTRAL);

/** A whole figure from a few changed numbers. */
export const fig = (part, base = NEUTRAL) => ({ ...base, ...part });
/** out = a, moved t of the way to b. */
export function mix(a, b, t, out = {}) {
  if (t <= 0 && out === a) return a;
  for (let i = 0; i < KEYS.length; i++) { const k = KEYS[i]; out[k] = a[k] + (b[k] - a[k]) * t; }
  return out;
}
/** Adds t of a few numbers (a part list like {hipH:-0.1}) to a figure. */
export function nudge(P, part, t) { if (t) for (const k in part) P[k] += part[k] * t; return P; }
/** Moves only the named numbers of a figure towards the given ones. */
export function toward(P, part, t) { if (t > 0) for (const k in part) P[k] += (part[k] - P[k]) * t; return P; }

/** Key figures over time -> a smooth path through all of them. keys: [[time, {changes}], ...]; changes carry on to later keys. */
export function track(keys, base = NEUTRAL) {
  const t = [], K = []; let last = base;
  for (const [at, part] of keys) { last = part ? fig(part, last) : last; t.push(at); K.push(last); }
  // Slopes at the keys: none where a number turns back, so nothing overshoots.
  const S = K.map((k, i) => {
    const s = {}; for (const n of KEYS) {
      if (i === 0 || i === K.length - 1) { s[n] = 0; continue; }
      const a = (k[n] - K[i - 1][n]) / (t[i] - t[i - 1]), b = (K[i + 1][n] - k[n]) / (t[i + 1] - t[i]);
      s[n] = a * b <= 0 ? 0 : 2 * a * b / (a + b);
    } return s;
  });
  return (x, out = {}) => {
    const n = t.length - 1;
    if (x <= t[0]) return Object.assign(out, K[0]);
    if (x >= t[n]) return Object.assign(out, K[n]);
    let i = 0; while (x > t[i + 1]) i++;
    const h = t[i + 1] - t[i], u = (x - t[i]) / h, u2 = u * u, u3 = u2 * u;
    const a = 2 * u3 - 3 * u2 + 1, b = (u3 - 2 * u2 + u) * h, c = 3 * u2 - 2 * u3, d = (u3 - u2) * h, A = K[i], E = K[i + 1], s = S[i], e = S[i + 1];
    for (let j = 0; j < KEYS.length; j++) { const k = KEYS[j]; out[k] = A[k] * a + s[k] * b + E[k] * c + e[k] * d; }
    return out;
  };
}

const Y = [0, 1, 0];
/** Turn that faces `yaw`, then bends `fwd` forward and `side` to the right. */
export const facing = (yaw, fwd, side) => quat.mul(quat.y(yaw * RAD), quat.mul(quat.x(fwd * RAD), quat.z(side * RAD)));
/** Board turn from its three angles. */
export const boardTurn = (yaw, nose, roll) => quat.mul(quat.y(yaw * RAD), quat.mul(quat.x(-nose * RAD), quat.z(roll * RAD)));

/** Writes the figure into the controls. */
export function build(P, C) {
  const bq = boardTurn(P.bdYaw, P.bdNose, P.bdRoll), piv = [0, P.bdPiv, 0];
  C.board.q = bq;
  C.board.p = v3.sub([P.bdX, P.bdY + P.bdPiv, P.bdZ], quat.rot(bq, piv));

  C.whole.p = [0, 0, 0]; C.whole.q = [0, 0, 0, 1];

  const hq = facing(P.hipYaw, P.hipFwd, P.hipSide);
  // The chest bends the way the hips face, and twists about the bent spine.
  const cq = quat.mul(quat.mul(quat.y(P.hipYaw * RAD), quat.mul(quat.x(P.chFwd * RAD), quat.z(P.chSide * RAD))), quat.y((P.chYaw - P.hipYaw) * RAD));
  const reach = v3.add(quat.rot(hq, OFFSET[B.spine]), quat.rot(cq, [0, 0.36, 0]));
  C.hips.p = [P.hipX - reach[0] * P.bal, DECK.top + P.hipH, P.hipZ - reach[2] * P.bal];
  C.hips.q = hq; C.chest = cq;
  C.head = facing(P.lkYaw, P.lkDown, P.lkTilt);

  const sh = v3.add(C.hips.p, v3.add(quat.rot(hq, OFFSET[B.spine]), quat.rot(quat.slerp(hq, cq, 0.5), OFFSET[B.chest])));
  const aq = quat.slerp(quat.y(P.chYaw * RAD), cq, P.arm);
  for (let i = 0; i < 2; i++) {
    const s = i ? -1 : 1, h = C.hand[i], o = i ? P.bOut : P.fOut, u = i ? P.bUp : P.fUp, f = i ? P.bFwd : P.fFwd;
    const j = v3.add(sh, quat.rot(cq, [s * 0.185, 0.185, -0.005]));
    h.free.p = v3.add(j, quat.rot(aq, [s * o, u, f]));
    h.elbow = i ? P.bElb : P.fElb; h.twist = i ? P.bTw : P.fTw; h.flex = i ? P.bFl : P.fFl; h.curl = i ? P.bCurl : P.fCurl;
    h.on = 0; h.turn = 0; h.plant = 0;
    const l = C.foot[i];
    if (i) {
      footOnDeck(l.held.p, l.held.q, P.bfX, P.bfZ, P.bfYaw, P.bfLift, P.bfHeel, P.bfRoll);
      l.free.p = [P.bpX, P.bpY, P.bpZ]; l.free.q = facing(P.bpYaw, P.bpDown, P.bpRoll); l.on = P.bfOn; l.knee = P.bfKnee; l.toe = P.bfHeel + P.bfToe;
    } else {
      footOnDeck(l.held.p, l.held.q, P.ffX, P.ffZ, P.ffYaw, P.ffLift, P.ffHeel, P.ffRoll);
      l.free.p = [P.fpX, P.fpY, P.fpZ]; l.free.q = facing(P.fpYaw, P.fpDown, P.fpRoll); l.on = P.ffOn; l.knee = P.ffKnee; l.toe = P.ffHeel + P.ffToe;
    }
    l.plant = 0;
  }
  if (P.pitch || P.bank || P.twist) {
    const q = quat.mul(quat.y(P.twist * RAD), quat.mul(quat.x(P.pitch * RAD), quat.z(-P.bank * RAD)));
    tip(C, q, [0, P.pivY, 0], P.tipAll);
  }
  return C;
}
/** Turns everything over as one piece: q about the point `from` (as built), which then sits at `to`. */
export const over = (C, q, from, to = from) => { C.whole.q = q; C.whole.p = v3.sub(to, quat.rot(q, from)); };
/** Turns the body (and all it holds) as one about a point. */
export function tip(C, q, at, board = true) {
  const go = s => { s.p = v3.add(at, quat.rot(q, v3.sub(s.p, at))); s.q = quat.mul(q, s.q); };
  go(C.hips); C.chest = quat.mul(q, C.chest); C.head = quat.mul(q, C.head);
  for (let i = 0; i < 2; i++) { go(C.foot[i].free); go(C.hand[i].free); }
  if (board) go(C.board);
}
void Y; void ANKLE;
