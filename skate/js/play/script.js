// The same buttons pressed in the browser's language and in Roblox's, to see that both skate alike.
import { createPlay } from './index.js';
const held = (t, a, b) => t >= a && t < b, KEYS = ['ollie', 'flip', 'grab', 'grind', 'board', 'stanceKey', 'special', 'camera', 'respawn'];
/** [name, start, seconds, buttons at a time] */
export const RUNS = [
  ['push', 9, 6, () => ({ y: 1 })],
  ['ollie and flips', 14, 9, t => ({ y: t < 3 ? 1 : 0, ollie: held(t % 2, 0.6, 1.0), flip: held(t % 2, 1.2, 1.25), x: held(t % 2, 1.15, 1.3) ? -1 : 0 })],
  ['vert', 6, 14, (t, S) => ({ y: 1, x: S.mode === 'air' ? 1 : 0, grab: S.mode === 'air' && S.air.t > 0.1 && S.air.left > 0.3 })],
  ['mega', 0, 9, (t, S) => ({ y: 1, grab: S.mode === 'air' && S.air.t > 0.2 && S.air.left > 0.4 })],
  ['pool', 2, 12, t => ({ y: 1, x: 0.4 })],
  ['mini and lips', 7, 12, t => ({ y: 0.7, grind: held(t % 4, 1.5, 3) })],
  ['stairs', 13, 7, t => ({ y: 1, ollie: held(t, 1.2, 1.8), grind: t > 1.9 })],
  ['board button', 11, 8, t => ({ y: 1, board: held(t, 0.5, 0.6) || held(t, 2, 2.1) || held(t, 4, 4.1) || held(t, 5.4, 5.5), ollie: held(t, 5, 5.1) })],
  ['fall', 10, 7, t => ({ y: 1, ollie: held(t, 0.6, 1), x: held(t, 0.9, 3) ? 0.3 : 0, flip: held(t, 1.05, 3.6) })],
];
export function buttons(now, was) {
  const I = Object.assign({ x: 0, y: 0, cx: 0, cy: 0, pressed: {}, released: {} }, now);
  for (const k of KEYS) { I[k] = !!I[k]; I.pressed[k] = I[k] && !was[k]; I.released[k] = !I[k] && !!was[k]; was[k] = I[k]; }
  I.dir = Math.hypot(I.x, I.y) < 0.4 ? 0 : (Math.round(Math.atan2(I.x, I.y) / (Math.PI / 4)) + 8) % 8 + 1; return I;
}
export function record(park, which) {
  const [, at, T, script] = RUNS[which], G = createPlay({ park }), rows = [], says = [], was = {}; G.bus.on('*', (d, n) => { if (n !== '*') says.push(n === 'newTrick' ? 'newTrick:' + d.def.id : n); });
  G.sim.set({ assists: 'normal' }); G.sim.respawn(at);
  for (let i = 0; i < T * 60; i++) {
    const I = buttons(script(G.S.time, G.S), was);
    G.frame(1 / 60, I); const p = G.pose; if (i % 3 === 0) rows.push([G.S.mode, ...G.S.pos, ...p.p[0], ...p.p[5], ...p.q[5], ...p.board.p, ...p.board.q, ...G.view.eye]);
  }
  return { rows, says: says.join(' '), mode: '', score: G.rules.state ? G.rules.state.score || 0 : 0 };
}
