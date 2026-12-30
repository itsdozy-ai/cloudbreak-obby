// What a movement decides before the skeleton is solved: where hips, chest, head, feet, hands and board go.
// All of it in the rider's frame. Written for a regular rider popping the tail (left foot at +Z,
// chest to -X) and mirrored afterwards.
import { quat } from '../core/math.js';
import { REST, B } from '../core/rig.js';

const spot = p => ({ p: [...p], q: [0, 0, 0, 1] });
const limb = p => ({ free: spot(p), held: spot([0, 0.2, 0]), on: 0, w: 0, grip: 0 });
/** foot/hand: [left, right]. free: place in the rider's frame. held: place on the board. on: 1 = held to the board. */
export function newControls() {
  return {
    hips: spot(REST[0]), chest: [0, 0, 0, 1], head: [0, 0, 0, 1], board: spot([0, 0, 0]),
    whole: spot([0, 0, 0]), // the rider and the board turned over as one piece (handplants, McTwists): first turned by q, then moved by p
    foot: [B.footL, B.footR].map(i => ({ ...limb(REST[i]), knee: 0, toe: 0, hang: 0, way: {} })),
    hand: [B.handL, B.handR].map(i => ({ ...limb(REST[i]), elbow: 0, twist: 30, flex: 0, curl: 25, turn: 0, plant: 0, way: { keep: true } })), // turn: 1 = free.q counts, 0 = the hand just follows the forearm
  };
}
const set = (q, a, b, c, d) => { q[0] = a; q[1] = b; q[2] = c; q[3] = d; };
/** Mirrors a place. A bone also swaps its own left and right when mirrored, so a mirror along Z ends with a half turn. */
function flip(s, x, z) {
  if (s.p) { s.p[0] *= x; s.p[2] *= z; }
  const q = s.q || s, [a, b, c, w] = q;
  if (x < 0 && z < 0) set(q, c, w, -a, -b);
  else if (x < 0) set(q, a, -b, -c, w);
  else if (z < 0) set(q, -c, w, -a, b);
}
/** x: -1 for goofy. z: -1 when the nose is popped. */
export function mirror(C, x, z) {
  if (x > 0 && z > 0) return C;
  flip(C.hips, x, z); flip(C.chest, x, z); flip(C.head, x, z);
  const q = C.board.q; C.board.p[0] *= x; C.board.p[2] *= z;
  set(q, q[0] * z, q[1] * x * z, q[2] * x, q[3]);
  const w = C.whole.q; C.whole.p[0] *= x; C.whole.p[2] *= z; set(w, w[0] * z, w[1] * x * z, w[2] * x, w[3]);
  for (const s of [C.foot, C.hand]) {
    for (const l of s) { flip(l.free, x, z); flip(l.held, x, z); }
    if (x * z < 0) { s.reverse(); const w = s[0].way; s[0].way = s[1].way; s[1].way = w; } // which way a knee points belongs to the leg, not to the order
  }
  return C;
}
