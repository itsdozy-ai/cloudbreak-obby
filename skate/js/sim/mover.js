// What all parts of the skating share: where the skater truly is, where the skater is shown, and small helpers.
//
// m.p, m.q are exact (wheels on the ground). S.pos, S.rot are what everybody sees: the same, plus a
// small leftover that fades away after a sudden change (touching down, locking onto a rail), so
// nothing on the screen ever jumps.
import { v3, quat, clamp, damp, wrapAngle, TAU, PI } from '../core/math.js';
import { TUNE } from './tune.js';

export const UP = [0, 1, 0];
export const deg = r => r * 180 / PI, rad = d => d * PI / 180;
export const yawOf = d => Math.atan2(d[0], d[2]);
export const dirOf = y => [Math.sin(y), 0, Math.cos(y)];
/** v turned by r about the axis n (one long). */
export function turnAbout(v, n, r) {
  const c = Math.cos(r), s = Math.sin(r), k = (n[0] * v[0] + n[1] * v[1] + n[2] * v[2]) * (1 - c);
  return [v[0] * c + (n[1] * v[2] - n[2] * v[1]) * s + n[0] * k, v[1] * c + (n[2] * v[0] - n[0] * v[2]) * s + n[1] * k, v[2] * c + (n[0] * v[1] - n[1] * v[0]) * s + n[2] * k];
}
/** The angle from a to b, both seen flat along n. + is a left turn about n. */
export function angleAbout(a, b, n) {
  const x = v3.flat(a, n), y = v3.flat(b, n), c = v3.cross(x, y);
  return Math.atan2(v3.dot(c, n), v3.dot(x, y));
}
/** From direction a towards b (both one long) by part t of the way; through `via` when they are opposite. */
export function bend(a, b, t, via = UP) {
  const d = v3.dot(a, b);
  if (d > 0.9995) return v3.norm(v3.lerp(a, b, t));
  if (d < -0.97) { const m = v3.norm(v3.flat(via, a)); return t < 0.5 ? bend(a, m, t * 2) : bend(m, b, t * 2 - 1); }
  const o = Math.acos(clamp(d, -1, 1)), s = Math.sin(o), p = Math.sin((1 - t) * o) / s, q = Math.sin(t * o) / s;
  return v3.norm([a[0] * p + b[0] * q, a[1] * p + b[1] * q, a[2] * p + b[2] * q]);
}
export const hermite = (a, va, b, vb, s, T) => {
  const s2 = s * s, s3 = s2 * s, h0 = 2 * s3 - 3 * s2 + 1, h1 = (s3 - 2 * s2 + s) * T, h2 = 3 * s2 - 2 * s3, h3 = (s3 - s2) * T;
  return [a[0] * h0 + va[0] * h1 + b[0] * h2 + vb[0] * h3, a[1] * h0 + va[1] * h1 + b[1] * h2 + vb[1] * h3, a[2] * h0 + va[2] * h1 + b[2] * h2 + vb[2] * h3];
};
export const hermiteV = (a, va, b, vb, s, T) => {
  const s2 = s * s, h0 = (6 * s2 - 6 * s) / T, h1 = 3 * s2 - 4 * s + 1, h3 = 3 * s2 - 2 * s;
  return [(a[0] - b[0]) * h0 + va[0] * h1 + vb[0] * h3, (a[1] - b[1]) * h0 + va[1] * h1 + vb[1] * h3, (a[2] - b[2]) * h0 + va[2] * h1 + vb[2] * h3];
};

export function newState() {
  return { time: 0, mode: 'ride', modeT: 0, pos: [0, 0, 0], rot: [0, 0, 0, 1], vel: [0, 0, 0], spin: 0, speed: 0, stance: 'regular', travel: 1, pop: -1,
    ground: null, crouch: 0, lean: 0, brake: 0, tuck: 0, push: null, load: 1, land: { t: 9, v: 0, quality: 'clean' }, popT: 9, air: null, trick: null,
    grind: null, balance: 0, balanceV: 0, hold: null, walk: null, board: 'feet', boardT: 9, blink: false, bail: null, special: 0,
    // more than the contract asks for
    slip: 0, slide: 0, pump: 0, lip: null, drop: null, revert: null, wall: null, climb: null, footT: 0, plan: null };
}

export function createMover({ world, bus, rules, spawns = [], bounds, joint = 3 }) {
  const S = newState();
  const m = {
    W: world, bus: bus || { emit() {} }, rules, spawns, bounds, S, T: TUNE, A: TUNE.assist.easy, level: 'easy', joint, boss: null, floor: 0, floats: false,
    p: [0, 0, 0], vel: [0, 0, 0], q: [0, 0, 0, 1], n: [0, 1, 0], dir: [0, 0, 1], v: 0, slip: 0, slipTo: 0, turn: 0,
    dp: [0, 0, 0], dpv: [0, 0, 0], dr: [0, 0, 0], drv: [0, 0, 0], soft: 15,
    load: 1, bendRate: 0, charge: 0, lipPop: null, want: null, safe: [], wedge: { p: [0, 0, 0], t: 0, n: 0, d: [0, 0, 0, 0, 0, 0, 0, 0] }, seed: 7, taps: {}, clock: 0, rough: 0, noLock: 0, cam: 0, loadNow: 1, legT: -9, curveT: -9, pushing: 0, mat: 'concrete', sway: 0,
  };
  m.rnd = () => { m.seed = Math.imul(m.seed, 48271) % 2147483647; return (m.seed & 2147483647) / 2147483647; };
  return m;
}

/** Changes the mode, telling nobody: the callers send their own messages. */
export function mode(m, name) { const S = m.S; if (S.mode === name) return; S.mode = name; S.modeT = 0; }
export function board(m, where) { const S = m.S; if (S.board === where) return; S.board = where; S.boardT = 0; }

/** Moves the exact place and frame suddenly while the shown ones carry on from where they were.
 *  vel: the speed after the change (the one before is m.vel); left out, only the place is softened. */
export function shift(m, p, q, vel, soft = 15) {
  const now = shownTurn(m);
  for (let i = 0; i < 3; i++) { m.dp[i] += m.p[i] - p[i]; if (vel) m.dpv[i] += m.vel[i] - vel[i]; }
  m.dr = quat.toVec(quat.mul(now, quat.inv(q))); m.drv = [0, 0, 0]; m.p = p; m.q = q; m.soft = soft;
}
export const shownTurn = m => Math.abs(m.dr[0]) + Math.abs(m.dr[1]) + Math.abs(m.dr[2]) > 1e-6 ? quat.mul(quat.fromVec(m.dr), m.q) : m.q;
const settle = (x, v, w, e, dt) => { for (let i = 0; i < 3; i++) { const j = v[i] + w * x[i]; x[i] = (x[i] + j * dt) * e; v[i] = (v[i] - w * j * dt) * e; } };
/** Shown = exact + leftover; the leftover is a spring that settles without swinging. */
export function publish(m, dt, hard) {
  const S = m.S, w = m.soft;
  if (hard) { m.dp = [0, 0, 0]; m.dpv = [0, 0, 0]; m.dr = [0, 0, 0]; m.drv = [0, 0, 0]; }
  const e = Math.exp(-w * dt);
  settle(m.dp, m.dpv, w, e, dt); settle(m.dr, m.drv, w, e, dt);
  S.pos = [m.p[0] + m.dp[0], m.p[1] + m.dp[1], m.p[2] + m.dp[2]];
  S.rot = quat.norm(shownTurn(m));
}

/** Which way the board points (+Z of the frame) and its left. */
export const ahead = m => quat.rot(m.q, [0, 0, 1]);
export const left = m => quat.rot(m.q, [1, 0, 0]);
/** + backside degrees as an angle about the rider's up. */
export const bodySign = S => -(S.stance === 'goofy' ? -1 : 1) * (S.pop > 0 ? -1 : 1);

/** Asks the rules for a trick. Works (with plain stand-ins) when there are no rules, as in the tests. */
export function pick(m, context, dir, taps = 1, more = {}) {
  let def = null;
  if (m.rules && m.rules.pick) { try { def = m.rules.pick({ context, dir, taps, S: m.S, ...more }); } catch (e) { if (!m.told) { m.told = true; console.error('[sim] pick', e); } } return def || null; }
  return SPARE[context] ? { ...SPARE[context] } : null;
}
const SPARE = {
  flip: { id: 'kickflip', name: 'Kickflip', family: 'flip', move: { roll: 1, shuv: 0, body: 0, pitch: 0, late: false, foot: 'front' } },
  grab: { id: 'indy', name: 'Indy', family: 'grab', move: { hand: 'back', edge: 'toe', where: 0, through: 'none', body: 0 } },
  grind: { id: '50-50', name: '50-50', family: 'grind', move: { contact: 'both-trucks', angle: 0, pitch: 0, tilt: 0 } },
  manual: { id: 'manual', name: 'Manual', family: 'manual', move: { holds: true } },
  lip: { id: 'rock', name: 'Rock to Fakie', family: 'lip', move: { holds: true } },
  foot: { id: 'boneless', name: 'Boneless', family: 'footplant', move: { holds: false } },
  stance: { id: 'casper', name: 'Casper', family: 'freestyle', move: { holds: true } },
};

/** One step of the balance needle. Gives true when it falls over. */
export function balance(m, stick, dt, t, hard = 1) {
  const S = m.S, B = m.T.balance, A = m.A, g = Math.min(1, t / B.still);
  S.balanceV += (B.grow * A.grow * g * S.balance * (1 + B.growT * t) + B.stick * stick + B.noise * 6 * A.noise * g * hard * m.sway - B.calm * S.balanceV) * dt;
  m.sway = damp(m.sway || 0, (m.rnd() * 2 - 1) * 3, 3, dt);
  S.balance += S.balanceV * dt;
  if (Math.abs(S.balance) < 1) return false;
  S.balance = clamp(S.balance, -1, 1); return true;
}
export function startBalance(m, lean = 0) { const S = m.S; m.sway = 0; S.balance = clamp(lean, -0.3, 0.3) || (m.rnd() < 0.5 ? -1 : 1) * m.T.balance.start; S.balanceV = 0; }

export const near = (a, b) => wrapAngle(a - b);
export { clamp, damp, wrapAngle, TAU, PI };
