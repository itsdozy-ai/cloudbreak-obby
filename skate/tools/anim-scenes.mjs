// Scenes that are not tricks, for the frame sheets and the tests: rolling about, pushing, falling off, walking.
import { quat, clamp, smooth, PI } from '../js/core/math.js';
import { newPose, OFFSET, PARENT, COUNT, B } from '../js/core/rig.js';
import { blankState } from '../js/anim/stage.js';

const scene = (dur, make) => (stance = 'regular', A) => ({ dur, stance, at: t => Object.assign(blankState(), { stance, time: t, modeT: t }, make(t, stance === 'goofy' ? -1 : 1, A)) });
const rolling = v => ({ speed: v, vel: [0, 0, v], pos: [0, 0, 0] });
const onFoot = (t, v, more = {}) => ({ mode: 'walk', modeT: t + 1, board: 'hand', boardT: 9, speed: v, vel: [0, 0, v], pos: [0, 0, v * t], walk: { speed: v, yaw: 0, air: false, run: v > 2.6 }, ...more });
/** A stiff body lying on the ground, head towards `head` (+1: +Z), on its back or front. */
function lying(faceUp, head) {
  const p = newPose(), q = quat.x((head > 0 ? PI / 2 : -PI / 2)), at = [0, 0.13, 0], face = quat.rot(q, [0, 0, 1])[1] > 0; const r = face === faceUp ? q : quat.mul(q, quat.y(PI));
  for (let i = 0; i < COUNT; i++) { p.q[i] = r.slice(); const o = i === B.hips ? null : quat.rot(r, OFFSET[i]); p.p[i] = o ? p.p[PARENT[i]].map((x, k) => x + o[k]) : at.slice(); }
  return p;
}
const getup = faceUp => (stance, A) => { let begun = false; return { dur: 2.2, stance, at(t) { // he always gets up facing +Z
  if (!begun) { begun = true; A.from(lying(faceUp, faceUp ? -1 : 1)); }
  const S = Object.assign(blankState(), { stance, time: t, speed: 0 });
  if (t < 1.25) return Object.assign(S, { mode: 'getup', modeT: t, walk: { speed: 0, yaw: 0, air: false }, board: t < 0.45 ? 'loose' : t < 0.95 ? 'fly' : 'hand', boardT: t < 0.45 ? t : t < 0.95 ? t - 0.45 : t - 0.95 });
  return Object.assign(S, onFoot(t, 0), { modeT: t - 1.25, pos: [0, 0, 0], board: 'hand', boardT: t - 0.95 });
} }; };

export const SCENES = {
  still: scene(6, () => rolling(0)), roll: scene(2, () => rolling(4)), fast: scene(2, () => ({ ...rolling(9), tuck: 1 })), fakie: scene(2, () => ({ ...rolling(4), travel: -1, vel: [0, 0, -4] })), nollie: scene(2, () => ({ ...rolling(4), pop: 1 })), switch: scene(2, () => ({ ...rolling(4), travel: -1, vel: [0, 0, -4], pop: 1 })),
  push: scene(2.4, t => { const u = (t - 0.3) % 0.95; return { ...rolling(2.6), pos: [0, 0, 2.6 * t], push: t > 0.3 && u < 0.84 ? { t: u, dur: 0.84 } : null }; }),
  brake: scene(2, t => ({ ...rolling(3 - t), brake: smooth(0.4, 0.8, t) * (1 - smooth(1.5, 1.8, t)) })),
  carve: scene(4, t => { const w = 1.5 * Math.sin(t * 1.8); return { ...rolling(4.5), spin: w, lean: w / 2, rot: quat.y(-1.5 / 1.8 * Math.cos(t * 1.8)), vel: quat.rot(quat.y(-1.5 / 1.8 * Math.cos(t * 1.8)), [0, 0, 4.5]) }; }),
  crouch: scene(1.6, t => ({ ...rolling(4), crouch: clamp((t - 0.3) / 0.45) })),
  sketchy: scene(2, t => ({ ...rolling(4), land: { t, v: 4.5, quality: 'sketchy' }, load: 1 + 2 * Math.exp(-6 * t) })), hard: scene(2, t => ({ ...rolling(4), land: { t, v: 7.5, quality: 'clean' }, load: 1 + 3 * Math.exp(-6 * t) })),
  cheer: scene(2, (t, s, A) => { if (t === 0) A.celebrate(); return rolling(3); }),
  stand: scene(6, t => onFoot(t, 0, { pos: [0, 0, 0] })), walk: scene(2.4, t => onFoot(t, 1.7)), run: scene(1.8, t => onFoot(t, 4.3)),
  start: scene(3, t => { const v = 4.3 * smooth(0.5, 1.2, t) * (1 - smooth(2, 2.5, t)), n = 60; let z = 0; for (let i = 0; i < n; i++) { const q = t * (i + 0.5) / n; z += 4.3 * smooth(0.5, 1.2, q) * (1 - smooth(2, 2.5, q)) * t / n; } return onFoot(t, v, { pos: [0, 0, z] }); }),
  jump: scene(2.2, t => { const q = t - 0.6, vy = 3.28, F = 2 * vy / 9.81; return q > 0 && q < F ? onFoot(t, 3, { vel: [0, vy - 9.81 * q, 3], pos: [0, vy * q - 4.905 * q * q, 3 * t], walk: { speed: 3, yaw: 0, air: true, run: true } }) : onFoot(t, 3); }),
  'to-hand': scene(1.9, t => t < 0.5 ? rolling(0) : onFoot(t, 0, { modeT: t - 0.5, boardT: t - 0.5, pos: [0, 0, 0] })),
  'to-feet': scene(1.9, t => t < 0.6 ? onFoot(t, 0, { pos: [0, 0, 0] }) : t < 0.84 ? onFoot(t, 0, { board: 'drop', boardT: t - 0.6, pos: [0, 0, 0] }) : { ...rolling(0.7), modeT: t - 0.84, boardT: t - 0.84 }),
  'run-on': scene(1.9, t => t < 0.6 ? onFoot(t, 3.6) : t < 0.84 ? onFoot(t, 3.6, { board: 'drop', boardT: t - 0.6 }) : { ...rolling(4), pos: [0, 0, 3.6 * 0.84 + 4 * (t - 0.84)], modeT: t - 0.84, boardT: t - 0.84 }),
  catch: scene(1.6, t => onFoot(t, 0, { board: t < 0.4 ? 'loose' : t < 0.85 ? 'fly' : 'hand', boardT: t < 0.4 ? t : t < 0.85 ? t - 0.4 : t - 0.85, pos: [0, 0, 0] })),
  climb: scene(2.2, t => { const c = clamp((t - 0.5) / 0.8), y = 1.0 * smooth(0, 0.72, c), a = 0.6 * smooth(0.45, 1, c); return onFoot(t, c > 0 && c < 1 ? 0.3 : 0, { pos: [0, y, a], climb: c > 0 && c < 1 ? { t: c * 0.8, dur: 0.8, up: 1.0, from: [0, 0, 0], to: [0, 1.0, 0.6] } : null }); }),
  'get-up-back': getup(true), 'get-up-front': getup(false),
};
