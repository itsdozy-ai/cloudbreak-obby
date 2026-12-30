// Is every movement smooth? Plays each trick at 60 pictures a second and looks for joints that jump: node tests/smooth.mjs [-v] [part/of] [only]
import { createPlay } from '../js/play/index.js';
import { buttons } from '../js/play/script.js';
import { yard } from './sim-shapes.mjs';
import { quat } from '../js/core/math.js';
import { BONES as NAMES, COUNT } from '../js/core/rig.js';
const V = process.argv.includes('-v'), [part, of] = (process.argv.find(a => /^\d+\/\d+$/.test(a)) || '0/1').split('/').map(Number), only = process.argv.slice(2).find(a => !/^(-v|\d+\/\d+)$/.test(a));
const STICK = { 0: [0, 0], 1: [0, 1], 2: [.7, .7], 3: [1, 0], 4: [.7, -.7], 5: [0, -1], 6: [-.7, -.7], 7: [-1, 0], 8: [-.7, .7] }, w = yard(), FPS = 60;
const park = { ...w, zones: w.zones || [], bounds: w.bounds }, all = [], pass = { on: 0 };
const angle = (a, b) => { const d = Math.abs(a[0] * b[0] + a[1] * b[1] + a[2] * b[2] + a[3] * b[3]); return 2 * Math.acos(Math.min(1, d)) * 57.3; };
/** What a joint does in one picture that it did not do in the one before: cm for places, degrees for bones. Places are looked at from the hips and
 *  in the world, and the smaller of the two counts: feet that stop on the ground while he sinks on are a landing, not a jump. */
function watch(name, G) {
  let a = null, b = null; const found = [];
  return { name, found, look(when) {
    const p = G.pose, h = p.p[0], c = { p: p.p.slice(0, COUNT).map(q => [q[0] - h[0], q[1] - h[1], q[2] - h[2]]), q: p.q.slice(0, COUNT).map(q => [...q]), b: { p: [p.board.p[0] - h[0], p.board.p[1] - h[1], p.board.p[2] - h[2]], q: [...p.board.q] }, h: [...h], mode: G.S.mode };
    if (a && G.S.mode !== 'bail' && a.mode !== 'bail' && b.mode !== 'bail') {
      for (let i = 0; i <= COUNT; i++) {
        const [x, y, z] = i < COUNT ? [a.p[i], b.p[i], c.p[i]] : [a.b.p, b.b.p, c.b.p], [X, Y, Z] = i < COUNT ? [a.q[i], b.q[i], c.q[i]] : [a.b.q, b.b.q, c.b.q];
        const by = [0, 1, 2].map(k => z[k] - 2 * y[k] + x[k]), hip = [0, 1, 2].map(k => c.h[k] - 2 * b.h[k] + a.h[k]), cm = 100 * Math.min(Math.hypot(...by), Math.hypot(...by.map((v, k) => v + hip[k]))), want = quat.mul(quat.mul(Y, [-X[0], -X[1], -X[2], X[3]]), Y), deg = angle(want, Z);
        if (process.env.TRACE === (i < COUNT ? NAMES[i] : 'board')) console.log(when.toFixed(2), c.mode, 'moved', (100 * Math.hypot(z[0] - y[0], z[1] - y[1], z[2] - y[2])).toFixed(1), 'by', z.map((v, k) => (100 * (v - y[k])).toFixed(1)).join(' '), 'turned', angle(Y, Z).toFixed(0));
        found.push({ cm, deg, joint: i < COUNT ? NAMES[i] : 'board', at: when, mode: c.mode, trick: G.S.air && G.S.air.trick ? G.S.air.trick.def ? G.S.air.trick.def.id : G.S.air.trick.id : '', name });
      }
    }
    a = b; b = c;
  } };
}
let serial = 0;
function run(name, setup, T, script) {
  if (only && !name.includes(only)) return; if (serial++ % of !== part) return;
  const G = createPlay({ park }), was = {}, W = watch(name, G), m = G.sim.m; G.sim.set({ assists: 'easy', stance: setup.stance || 'regular' }); G.sim.respawn(setup.spawn || 0);
  if (setup.pos) m.p = [...setup.pos]; if (setup.yaw !== undefined) { const s = Math.sin(setup.yaw / 2), c = Math.cos(setup.yaw / 2); m.q = [0, s, 0, c]; m.dir = [Math.sin(setup.yaw), 0, Math.cos(setup.yaw)]; }
  if (setup.v) { m.v = setup.v; if (setup.travel < 0) m.dir = m.dir.map(x => -x); G.S.travel = setup.travel || 1; G.S.pop = setup.pop || -1; G.S.vel = m.dir.map(x => x * setup.v); }
  for (let i = 0; i < 20; i++) G.frame(1 / FPS, buttons({}, was));
  for (let i = 0; i < T * FPS; i++) { G.frame(1 / FPS, buttons(script(i / FPS, G.S) || {}, was)); W.look(i / FPS); }
  all.push(W);
}
const held = (t, a, b) => t >= a && t < b, dir = d => ({ x: STICK[d][0], y: STICK[d][1] });
for (const [pre, o] of [['', {}], ['fakie ', { travel: -1 }], ['nollie ', { pop: 1 }], ['goofy ', { stance: 'goofy' }]]) {
  for (let d = 0; d <= 8; d++) for (const taps of [1, 2]) run(`${pre}flip ${d} x${taps}`, { v: 5, ...o }, 2, t => held(t, 0.1, 0.5) ? { ollie: true } : held(t, 0.52, 0.57) || taps > 1 && held(t, 0.62, 0.67) ? { flip: true, ...dir(d) } : {});
  for (let d = 0; d <= 8; d++) run(`${pre}grab ${d}`, { pos: [56, 0, -9.5], yaw: o.travel === -1 ? Math.PI : 0, v: 11, ...o }, 4, (t, S) => S.mode === 'ride' && t < 1.2 ? { ollie: true } : S.mode === 'air' && S.air.t > 0.12 && S.air.left > 0.35 ? { grab: true, ...dir(d) } : {});
  for (const side of [1, -1]) for (let d = 0; d <= 8; d++) for (const taps of [1, 2]) run(`${pre}grind ${side > 0 ? 'R' : 'L'} ${d} x${taps}`, { pos: [-5 + side * 0.75, 0, 2.2], yaw: -side * 0.14 + (o.travel === -1 ? Math.PI : 0), v: 5.5, ...o }, 2.6, (t, S) => S.mode === 'grind' ? { grind: true } : held(t, 0.02, 0.3) ? { ollie: true } : t < 1.4 && t > 0.4 && !(taps > 1 && held(t, 0.44, 0.48)) ? { grind: true, ...dir(d) } : {});
}
run('spin right', { v: 5 }, 2, t => held(t, 0.1, 0.5) ? { ollie: true } : t < 1.2 ? { x: 1 } : {}); run('spin left', { v: 5 }, 2, t => held(t, 0.1, 0.5) ? { ollie: true } : t < 1.2 ? { x: -1 } : {});
run('push and turn', { v: 1 }, 8, t => ({ y: 1, x: Math.sin(t * 2) })); run('stop and go', { v: 5 }, 8, t => ({ y: t % 4 < 2 ? -1 : 1 })); run('powerslide', { v: 7 }, 4, t => ({ y: -1, x: t < 1.5 ? 1 : 0 }));
run('manual', { v: 5 }, 5, t => held(t, 0.3, 0.4) ? { y: -1, grind: true } : { grind: t < 3 && t > 0.3, y: -0.3 }); run('board in hand and back', { v: 4 }, 9, t => ({ board: held(t, 0.5, 0.6) || held(t, 4, 4.1), y: 1, x: held(t, 2, 3) ? 1 : 0 })); run('walk, run, jump', { v: 0 }, 9, t => ({ board: held(t, 0.3, 0.4), y: t < 6 ? 1 : 0, special: held(t, 3, 6), ollie: held(t, 2, 2.1) || held(t, 4.5, 4.6) })); run('switch stance', { v: 4 }, 3, t => ({ stanceKey: held(t, 0.5, 0.6) })); run('fakie half pipe', { pos: [56, 0, -9.5], yaw: 0, v: 7 }, 12, () => ({ y: 1 })); run('grind and lips on the half pipe', { pos: [56, 0, -9.5], yaw: 0, v: 8 }, 10, t => ({ y: 1, grind: t % 3 > 1 }));
// Each trick's worst moment.
const worst = all.map(W => { const cm = W.found.reduce((x, y) => y.cm > x.cm ? y : x, { cm: 0 }), deg = W.found.reduce((x, y) => y.deg > x.deg ? y : x, { deg: 0 }); return { name: W.name, cm, deg, n: W.found.filter(f => f.cm > 8 || f.deg > 40).length }; });
const line = f => `${f.joint} at ${f.at.toFixed(2)} s in ${f.mode} ${f.trick}`;
if (process.send) process.send(worst); else {
  const by = {}; for (const W of all) for (const f of W.found) if (f.cm > 8 || f.deg > 40) { const k = `${f.mode} ${f.joint}`; (by[k] ||= { n: 0, cm: 0, deg: 0 }).n++; by[k].cm = Math.max(by[k].cm, f.cm); by[k].deg = Math.max(by[k].deg, f.deg); }
  if (V) { for (const w of worst.sort((a, b) => b.cm.cm - a.cm.cm).slice(0, 25)) console.log(w.name.padEnd(26), `${w.cm.cm.toFixed(1)} cm`, line(w.cm), '|', `${w.deg.deg.toFixed(0)} deg`, line(w.deg)); console.log(by); }
  console.log(all.length, 'runs,', worst.filter(w => w.n).length, 'with a jump, in all', worst.reduce((s, w) => s + w.n, 0), '; worst', Math.max(...worst.map(w => w.cm.cm)).toFixed(1), 'cm', Math.max(...worst.map(w => w.deg.deg)).toFixed(0), 'deg');
}
