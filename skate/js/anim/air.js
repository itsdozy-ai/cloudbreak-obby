// In the air: the ollie, spins, flip tricks, shove-its, impossibles, late tricks.
import { v3, quat, clamp, smooth, lerp, PI } from '../core/math.js';
import { fig, mix, toward } from './figure.js';
import { DECK, RAD } from './deck.js';

const AIR = fig({ hipH: 0.62, hipYaw: -80, hipFwd: 26, chFwd: 27, chYaw: -56, chSide: 2, fOut: 0.40, fUp: -0.10, fFwd: 0.10, fElb: 0.15, bOut: 0.40, bUp: -0.08, bFwd: 0.02, bElb: 0.15, lkDown: 26, lkYaw: -10,
  ffZ: 0.19, bfZ: -0.28, ffYaw: -66, bfYaw: -86, bal: 0.42 });
const bump = x => x <= 0 || x >= 1 ? 0 : Math.sin(PI * x);

/** The shape of any jump: legs, trunk, arms, the board's nose. K.pop: the tail was snapped. */
export function flying(P, K) {
  const S = K.S, t = S.air?.t ?? S.modeT ?? 0, left = Math.max(0, S.air?.left ?? 0.3), T = Math.max(0.24, t + left), u = clamp(t / T);
  const peak = S.air?.peak ?? T * T * 1.23, big = smooth(0.12, 0.75, peak), pop = K.popped;
  mix(AIR, AIR, 1, P);
  // Knees: driven straight by the pop, pulled up to the chest, let down again to meet the ground.
  const tuck = lerp(0.68, pop ? 0.49 : 0.56, big), t1 = Math.min(0.42 * T, 0.30);
  const start = pop ? 0.60 + 0.16 * smooth(0, 0.10, t) : 0.66;
  P.hipH = lerp(lerp(start, tuck, smooth(pop ? 0.05 : 0, t1, t)), 0.74, smooth(Math.max(0.50, 1 - 0.42 / T), 0.985, u));
  const k = smooth(0.74, 0.46, P.hipH);
  P.hipFwd = 14 + 22 * k; P.chFwd = 16 + 24 * k;
  if (pop) {
    // The tail stays on the ground until the board has risen, so its angle follows the height; then the front foot levels it.
    const h = Math.max(0, S.air?.height ?? 0), max = lerp(24, 44, smooth(0.1, 0.8, peak));
    const flat = smooth(0.06, Math.min(0.27, 0.46 * T), t);
    P.bdNose = Math.min(Math.asin(clamp((h + 0.12) / 0.405, 0, 0.8)) / RAD, max) * smooth(-0.012, 0.03, t) * (1 - flat) - 6 * bump((u - 0.40) / 0.5) * big;
    // Front shoe: rolled onto its outer edge, dragged up the grip to the nose.
    const drag = smooth(0.015, 0.13, t), done = smooth(0.62, 0.95, u);
    P.ffZ = lerp(lerp(0.105, 0.265, drag), 0.18, done); P.ffRoll = -30 * bump((t + 0.01) / 0.24); P.ffYaw = lerp(-68, -60, drag);
    P.bfZ = lerp(-0.335, -0.27, smooth(0.1, 0.9 * T, t)); P.bfHeel = 30 * (1 - smooth(0.03, 0.14, t)) + 6 * (1 - done);
    P.ffKnee = 10 * k; P.bfKnee = 6 * k;
    // Arms swing up with the jump and spread at the top.
    const arms = smooth(0, 0.14, t) * (1 - smooth(0.6, 1, u) * 0.6);
    P.fUp = lerp(-0.34, 0.04, arms); P.bUp = lerp(-0.36, 0.08, arms); P.fOut = lerp(0.30, 0.41, arms); P.bOut = lerp(0.28, 0.43, arms); P.bFwd = lerp(0.1, -0.03, arms);
    P.hipZ = -0.02 + 0.05 * smooth(0.05, 0.2, t) * (1 - done);
  } else {
    P.ffZ = lerp(0.165, 0.18, u); P.bfZ = -0.25; P.fUp = -0.10; P.bUp = -0.12;
    P.bdNose = 5 * bump(u);
  }
  spinning(P, K, u, T);
  special(P, K, u);
  return P;
}

/** Turning in the air: head first, then shoulders, hips and board last; arms in for fast spins, open again to stop. */
export function spinning(P, K, u, T) {
  const sp = K.spin, open = 1 - smooth(Math.max(0.55, 1 - 0.34 / T), 0.97, u), tight = smooth(5, 11, Math.abs(sp));
  if (Math.abs(sp) > 0.2) {
    P.chYaw += clamp(sp * 5.5, -34, 34) * (open - 0.35 * (1 - open)); P.hipYaw += clamp(sp * 2.2, -13, 13) * open;
    const s = tight * open;
    if (s) { const left = sp > 0; toward(P, left ? { fOut: 0.20, fUp: -0.16, fFwd: 0.22, bOut: 0.10, bUp: -0.20, bFwd: 0.30 } : { bOut: 0.20, bUp: -0.16, bFwd: 0.20, fOut: 0.10, fUp: -0.20, fFwd: 0.30 }, s * 0.75); P.hipH -= 0.03 * s; }
  }
  // Eyes lead the spin, then find the landing.
  const lead = clamp(sp * 11, -78, 78), spot = smooth(0.55, 0.8, u);
  P.lkYaw = lerp(clamp(P.chYaw + 40 + lead, P.chYaw - 74, P.chYaw + 74), clamp(near(K.look, P.chYaw), P.chYaw - 76, P.chYaw + 76), Math.max(spot, 1 - smooth(0.5, 2, Math.abs(sp))));
  P.lkDown = lerp(P.lkDown, 34, spot * smooth(0.3, 1.2, K.S.air?.peak ?? 0));
}
/** The same direction written so it is within half a turn of another. */
export const near = (a, b) => a - Math.round((a - b) / 360) * 360;

function special(P, K, u) {
  const id = K.S.trick?.def?.id || '';
  if (id === 'ollie-nosebone') toward(P, { bdNose: -14, hipZ: -0.10, ffZ: 0.22, hipH: 0.60, chFwd: 34, bdZ: 0.10, bdY: 0.05 }, bump((u - 0.18) / 0.7));
  if (id === 'one-foot-ollie') {
    const w = smooth(0.24, 0.42, u) * (1 - smooth(0.62, 0.8, u));
    if (u > 0.26 && u < 0.72) P.ffOn = 0;
    Object.assign(P, { fpX: lerp(0.05, -0.04, w), fpY: lerp(0.24, 0.33, w), fpZ: lerp(0.2, 0.56, w), fpYaw: lerp(-62, -30, w), fpDown: 18 * w }); P.bdNose += 5 * w;
  }
}

// Paths of the shoes while the board turns under them, by the progress of the flip. Offsets from where the foot waits:
// x across (+ heel side), y up, z along, yaw, toes down. "kick": the toes slide off the heel edge by the nose. "heel": the heel goes off the toe edge.
const PATH = {
  kick: [[0, 0, 0, 0.02, 0, 0], [0.13, 0.035, 0.0, 0.10, 6, -8], [0.27, 0.17, 0.0, 0.17, 26, 30], [0.44, 0.12, 0.05, 0.10, 16, 22], [0.70, 0.02, 0.03, 0.02, 0, 6], [1, 0, 0, 0, 0, 0]],
  heel: [[0, 0, 0, 0.02, 0, 0], [0.13, -0.05, 0.0, 0.09, 0, -10], [0.27, -0.20, 0.02, 0.15, -10, -26], [0.44, -0.12, 0.06, 0.09, -6, -14], [0.70, -0.02, 0.03, 0.02, 0, 0], [1, 0, 0, 0, 0, 0]],
  away: [[0, 0, 0, 0, 0, 0], [0.2, 0.05, 0.05, 0.05, 4, 6], [0.5, 0.05, 0.08, 0.05, 4, 10], [1, 0, 0, 0, 0, 0]],
  scoopBack: [[0, 0, 0, 0, 0, 14], [0.12, 0.10, -0.04, -0.02, 10, 24], [0.28, 0.19, 0.0, 0.0, 16, 26], [0.5, 0.09, 0.04, 0, 8, 14], [0.75, 0.02, 0.02, 0, 0, 5], [1, 0, 0, 0, 0, 0]],
  scoopFront: [[0, 0, 0, 0, 0, 14], [0.12, -0.10, -0.04, -0.02, -8, 20], [0.28, -0.17, 0.0, 0.02, -10, 16], [0.5, -0.08, 0.04, 0.01, -4, 10], [0.75, -0.02, 0.02, 0, 0, 5], [1, 0, 0, 0, 0, 0]],
};
function along(path, p) {
  let i = 0; while (i < path.length - 2 && p > path[i + 1][0]) i++;
  const at = j => path[clamp(j, 0, path.length - 1)], a = at(i), b = at(i + 1), h = b[0] - a[0], u = clamp((p - a[0]) / h), o = [];
  const sl = (j, n) => j <= 0 || j >= path.length - 1 ? 0 : (path[j + 1][n] - path[j - 1][n]) / (path[j + 1][0] - path[j - 1][0]);
  for (let n = 1; n < 6; n++) { const u2 = u * u, u3 = u2 * u; o.push(a[n] * (2 * u3 - 3 * u2 + 1) + sl(i, n) * h * (u3 - 2 * u2 + u) + b[n] * (3 * u2 - 2 * u3) + sl(i + 1, n) * h * (u3 - u2)); }
  return o;
}

/** Phases of a trick as [{roll,shuv,body,pitch}], shares of p. */
function amount(mv, p, name) {
  if (!mv.phases) return (mv[name] || 0) * spinCurve(p);
  const n = mv.phases.length; let s = 0;
  mv.phases.forEach((f, i) => { s += (f[name] || 0) * spinCurve(clamp(p * n - i)); });
  return s;
}
const spinCurve = p => { // speeds up over the first fifth, slows a little over the last
  const x = clamp((p - 0.02) / 0.93), v = 1 / (1 - 0.10 - 0.05), a = 0.20, b = 0.90;
  return x < a ? v * x * x / (2 * a) : x < b ? v * (x - a / 2) : 1 - v * (1 - x) * (1 - x) / (2 * (1 - b));
};

/** A flip, shove-it, impossible... on top of the jump. p: 0..1. */
export function flipping(P, K, mv, p) {
  const roll = mv.roll || 0, shuv = K.signY * (mv.shuv || 0), pitch = mv.pitch || 0; // shuv: + = tail scooped behind him
  const anyRoll = roll || mv.phases?.some(f => f.roll), anyPitch = pitch || mv.phases?.some(f => f.pitch);
  // What the board turns more than the rider does (the frame turns with him).
  const rel = -(amount(mv, p, 'shuv') - amount(mv, p, 'body')) * K.signY;
  const wait = bump(p), hold = Math.pow(wait, 0.6), clear = anyRoll || anyPitch ? 0.175 : Math.abs(rel) > 0 || shuv ? 0.10 : 0.10;
  P.hipH = Math.max(P.hipH, lerp(P.hipH, anyRoll || anyPitch ? 0.70 : 0.64, hold));
  P.bdY -= 0.045 * hold; P.bdYaw += rel; K.spun = rel + (mv.phases && mv.pitch ? 360 * amount(mv, p, 'pitch') : 0); P.bdRoll += -360 * amount(mv, p, 'roll'); P.bdNose += 360 * amount(mv, p, 'pitch');
  const wrap = Math.abs(pitch) >= 1 && !mv.phases;
  const steep = roll && Math.sign(roll) === -Math.sign(shuv) && Math.abs(shuv) === 180 && !mv.body ? 1 : 0; // hardflips and inward heels stand up
  P.bdNose += steep * 48 * bump(clamp(p * 1.25)) ;
  toward(P, { lkDown: 48, lkYaw: P.chYaw + 14 }, 0.8 * smooth(0.02, 0.2, p) * (1 - smooth(0.7, 1, p)));
  // The feet wait above the board, knees up and apart, and come down on the bolts.
  const front = mv.foot !== 'back' && mv.foot !== 'none', up = DECK.top + 0.092 + clear * hold + P.bdY + (steep ? 0.05 * hold : 0);
  const f = along(PATH[!front || !anyRoll ? 'away' : roll < 0 ? 'heel' : 'kick'], p);
  const dir = shuv - K.signY * (mv.body || 0) * 0.5;
  const b = along(PATH[mv.foot === 'back' && roll ? (roll > 0 ? 'kick' : 'heel') : dir > 0 ? 'scoopBack' : dir < 0 ? 'scoopFront' : 'away'], p);
  const spread = 0.05 * hold * (steep ? 1.8 : 1);
  P.fpX = 0.052 + f[0]; P.fpY = up + f[1]; P.fpZ = 0.17 + spread + f[2]; P.fpYaw = -62 + f[3]; P.fpDown = f[4]; P.fpRoll = 0;
  P.bpX = 0.052 + b[0]; P.bpY = up + b[1] + 0.02 * hold; P.bpZ = -0.25 - spread * 0.5 + b[2]; P.bpYaw = -86 + b[3]; P.bpDown = b[4]; P.bpRoll = 0;
  P.ffKnee += 10 * hold; P.bfKnee += 10 * hold;
  P.ffOn = p > 0.955 ? 1 : 0; P.bfOn = p > 0.93 ? 1 : 0; // both leave at once: a foot that waits is dragged down by the tail first
  if (wrap) impossible(P, K, pitch, p);
}

/** The board stands up and goes once round the foot, touching it all the way. */
function impossible(P, K, pitch, p) {
  const back = pitch > 0, a = 360 * spinCurve(p) * pitch, w = smooth(0.0, 0.12, p) * (1 - smooth(0.86, 0.97, p));
  const z0 = back ? -0.27 : 0.23;
  // The foot turns to point more along the board, its leg just outside the plane the board turns in.
  const F = { x: 0.045, y: P.bpY, z: z0 }, fx = back ? { bpX: 0.135, bpZ: z0 - 0.05, bpYaw: -58, bpDown: 34 } : { fpX: 0.135, fpZ: z0 - 0.02, fpYaw: -62, fpDown: 28 };
  P.bdNose = a; toward(P, fx, w); if (back) P.bfOn = p > 0.93 || p < 0.04 ? 1 : 0; else P.ffOn = p > 0.93 || p < 0.04 ? 1 : 0;
  const q = quat.x(-a * RAD), touch = lerp(z0, back ? -0.08 : 0.08, smooth(0.05, 0.5, p)) * (1 - smooth(0.5, 0.95, p)) + z0 * smooth(0.5, 0.95, p);
  const o = v3.sub([0, F.y - 0.075, F.z + 0.02], quat.rot(q, [0, DECK.top + 0.045, touch])); // where the board's origin has to be
  const c = v3.add(o, quat.rot(q, [0, P.bdPiv, 0]));
  P.bdX = lerp(P.bdX, -0.03, w); P.bdY = lerp(P.bdY, c[1] - P.bdPiv, w); P.bdZ = lerp(P.bdZ, c[2], w);
  if (back) toward(P, { fpY: P.fpY + 0.10, fpZ: 0.34, fpX: 0.10, hipH: 0.74 }, w); else toward(P, { bpY: P.bpY + 0.10, bpZ: -0.40, bpX: 0.10, hipH: 0.74 }, w);
}
