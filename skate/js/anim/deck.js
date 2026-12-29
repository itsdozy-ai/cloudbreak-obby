// The shape of the skateboard, and how a foot or a hand sits on it.
// Everything here is in the board's own space: origin between the wheels on the ground, nose +Z.
import { v3, quat, PI } from '../core/math.js';
import { ANKLE, REST, B } from '../core/rig.js';

export const RAD = PI / 180;
export const DECK = { top: 0.105, under: 0.093, half: 0.105, kick: 0.255, tip: 0.405, slope: Math.tan(20 * RAD), truck: 0.18, wheel: 0.027, axle: 0.027, hanger: 0.045 };
/** Height of the grip tape at z, and of the wood underneath. */
export const deckTop = z => DECK.top + Math.max(0, Math.abs(z) - DECK.kick) * DECK.slope;
export const deckUnder = z => DECK.under + Math.max(0, Math.abs(z) - DECK.kick) * DECK.slope;

const MID = 0.055, BALL = 0.115; // how far the middle of the sole and the ball of the foot are ahead of the ankle
const HIGH = (z, side) => side > 0 ? deckTop(z) : -deckUnder(z);

/** Puts a foot on the deck. x,z: the middle of the sole. yaw: where the toes point (0 = nose, -90 = toe side).
 *  heel: heel raised by so many degrees, standing on the ball. roll: + lifts the foot's left edge.
 *  side: 1 on the grip tape, -1 on the underside. Writes the ankle to p and the turn of the foot to q. */
export function footOnDeck(p, q, x, z, yaw, lift = 0, heel = 0, roll = 0, side = 1) {
  const s = Math.sin(yaw * RAD), c = Math.cos(yaw * RAD);
  // Slope of the deck under the shoe, along the foot and across it, and the height that keeps every corner above the wood.
  const a = 0.09, b = 0.04;
  const f1 = HIGH(z + c * a, side), f0 = HIGH(z - c * a, side), l1 = HIGH(z - s * b, side), l0 = HIGH(z + s * b, side), m = HIGH(z, side);
  const sf = (f1 - f0) / (2 * a), sl = (l1 - l0) / (2 * b);
  const y = Math.max(m, (f1 + f0) / 2, (l1 + l0) / 2);
  const up = v3.norm([-(sf * s + sl * c), 1, -(sf * c - sl * s)]);
  let foot = quat.look([s, 0, c], up);
  if (side < 0) foot = quat.look([s, sf * -1, c], [up[0], -up[1], up[2]]);
  if (roll) foot = quat.mul(foot, quat.z(roll * RAD));
  // The ball of the foot stays where it is while the heel comes up.
  const flat = v3.add([x, y * side, z], quat.rot(foot, [0, lift, BALL - MID]));
  if (heel) foot = quat.mul(foot, quat.x(heel * RAD));
  const an = v3.add(flat, quat.rot(foot, [0, ANKLE, -BALL]));
  p[0] = an[0]; p[1] = an[1]; p[2] = an[2];
  q[0] = foot[0]; q[1] = foot[1]; q[2] = foot[2]; q[3] = foot[3];
}

// How the hand is built in the rest pose: where the fingers point and where the palm faces.
const FINGERS = v3.norm(v3.sub(REST[B.fingersL], REST[B.handL])), PALM = v3.norm(v3.flat([-0.79, -0.61, 0], FINGERS));
const restL = quat.inv(quat.basis(FINGERS, PALM, v3.cross(FINGERS, PALM)));
const mx = v => [-v[0], v[1], v[2]];
const restR = quat.inv(quat.basis(mx(FINGERS), mx(PALM), v3.cross(mx(FINGERS), mx(PALM))));
/** Turn of a hand whose fingers point along f with the palm facing n. */
export function handTurn(f, n, left) {
  f = v3.norm(f); n = v3.norm(v3.flat(n, f));
  return quat.mul(quat.basis(f, n, v3.cross(f, n)), left ? restL : restR);
}
/** A hand holding an edge of the board. edge: 'toe' 'heel' 'nose' 'tail'; at: metres along the board (across it for the ends).
 *  open: 0 fingers straight down past the edge, 1 hand comes in from the side. inside: the arm comes from above the deck (between the legs). */
export function handOnEdge(h, edge, at, left, { open = 0.35, inside = false } = {}) {
  let out, y, e;
  if (edge === 'nose' || edge === 'tail') { const s = edge === 'nose' ? 1 : -1; out = [0, 0, s]; y = deckTop(DECK.tip); e = [at, y, s * DECK.tip]; }
  else { const s = edge === 'heel' ? 1 : -1; out = [s, 0, 0]; y = deckTop(at); e = [s * DECK.half, y, at]; }
  // The wrist sits up and out from the edge; the fingers go round it and under. From between the legs: up and in, fingers hooked over.
  const o = inside ? -0.055 : 0.035 + 0.05 * open, f = inside ? 0.75 : -(0.12 + open), n = inside ? -0.4 : -1;
  h.p = [e[0] + out[0] * o, e[1] + (inside ? 0.045 : 0.075 - 0.05 * open), e[2] + out[2] * o];
  h.q = handTurn([out[0] * f, inside ? -0.6 : -1 + 0.6 * open, out[2] * f], [out[0] * n, inside ? -1 : -0.5 * open, out[2] * n], left);
}
