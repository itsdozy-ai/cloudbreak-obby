// What only the owner of the game can do: never fall, jump higher, float, ride faster, fly.
import { v3, quat } from '../core/math.js';
import { UP, clamp, damp, wrapAngle, dirOf, yawOf, mode, board, ahead } from './mover.js';
import { takeoff } from './air.js'; import { clear } from './foot.js';
import { TUNE } from './tune.js';

export const NO_POWERS = { never: false, fly: false, high: false, moon: false, fast: false };
/** The numbers and the help that go with a set of powers. */
export function tuned(p) {
  if (!p.high && !p.moon && !p.fast) return TUNE; const k = (p.high ? 3 : 1) * (p.moon ? 2 : 1), q = TUNE.pop;
  return { ...TUNE, g: p.moon ? TUNE.g * 0.32 : TUNE.g, pop: { ...q, low: q.low * k, high: q.high * k, vertLow: q.vertLow * (p.high ? 2.4 : 1), vertHigh: q.vertHigh * (p.high ? 2.4 : 1) }, ride: p.fast ? { ...TUNE.ride, cruise: 11, pushGain: [4.8, 0.30, 3.4] } : TUNE.ride };
}
export const helped = (p, level) => p.never ? { ...TUNE.assist.easy, yaw: 9, tilt: 9, impact: 1e6, caught: 0, hurry: 4, crash: 1e6, grow: 0.12, noise: 0.1, dropMax: 1e6, softFall: true } : TUNE.assist[level];

/** Flies over the park on the board: the stick goes where the camera looks, ollie goes up, grind goes down. */
export function flying(m, I, dt) {
  const { S } = m; if (S.mode !== 'ride' || m.fly || S.board !== 'feet') { m.yaw = yawOf(ahead(m)); clear(m); S.walk = null; S.climb = null; mode(m, 'ride'); board(m, 'feet'); m.air = false; m.wv = [m.vel[0], 0, m.vel[2]]; m.vy = 0; m.lean = 0; }
  if (!m.floats) { m.floats = true; m.yaw = yawOf(ahead(m)); m.wv = [S.vel[0], 0, S.vel[2]]; m.vy = 0; m.lean = 0; }
  const big = Math.min(1, Math.hypot(I.x, I.y)), go = big > 0.12 ? m.cam - Math.atan2(I.x, I.y) : null, d = go === null ? [0, 0, 0] : dirOf(go), top = (I.special ? 32 : 13) * big;
  for (const i of [0, 2]) m.wv[i] = damp(m.wv[i], d[i] * top, 3.2, dt); m.vy = damp(m.vy, ((I.ollie ? 1 : 0) - (I.grind ? 1 : 0)) * (I.special ? 16 : 7.5), 5, dt);
  const turn = go === null ? 0 : wrapAngle(go - m.yaw); m.yaw += clamp(turn * 5 * dt, -5 * dt, 5 * dt); m.lean = damp(m.lean, clamp(turn, -0.45, 0.45), 6, dt);
  const b = m.bounds || [-1e4, -1e4, 1e4, 1e4]; m.p = [clamp(m.p[0] + m.wv[0] * dt, b[0], b[2]), clamp(m.p[1] + m.vy * dt, m.floor + 0.3, m.floor + 90), clamp(m.p[2] + m.wv[2] * dt, b[1], b[3])];
  m.vel = [m.wv[0], m.vy, m.wv[2]]; m.n = [...UP]; m.dir = dirOf(m.yaw); m.v = v3.dot(m.wv, m.dir); m.q = quat.y(m.yaw); m.load = 1; m.loadNow = 1; m.jumped = true;
  Object.assign(S, { vel: [...m.vel], speed: Math.hypot(m.wv[0], m.wv[2]), travel: 1, lean: m.lean, crouch: damp(S.crouch, 0.25 + 0.3 * Math.min(1, big), 5, dt), ground: { n: [...UP], mat: 'air', slope: 0, vert: false, wall: false } });
}
/** Lets go: he falls from where he is. */
export function land(m) { m.floats = false; m.S.ground = null; m.vel = [m.wv[0], m.vy, m.wv[2]]; takeoff(m, { quiet: true }); }
