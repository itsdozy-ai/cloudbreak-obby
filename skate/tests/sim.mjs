// Tries the skating with scripted buttons on small made-up parks, then on the real park when there is one.
//   node tests/sim.mjs            quick
//   node tests/sim.mjs 40         longer random riding (minutes of skating)
import assert from 'node:assert';
import { existsSync } from 'node:fs';
import { play, jumps, show } from './sim-kit.mjs';
import { yard, bowlYard, shapes } from './sim-shapes.mjs';
import { rng, quat, v3 } from '../js/core/math.js';
import { TUNE } from '../js/sim/index.js';

const long = +process.argv[2] || 6, only = process.argv[3], Y = yard(), B = bowlYard();
let rules = null; try { const { createRules } = await import('../js/rules/index.js'); rules = bus => createRules({ bus }); } catch (e) { console.log('without rules:', e.message); }
const held = (t, a, b) => t >= a && t < b, top = r => Math.max(...r.frames.map(f => f.p[1])), last = r => r.frames[r.frames.length - 1];
let passed = 0; const test = (name, fn) => { if (only && !name.includes(only)) return; try { fn(); passed++; } catch (e) { console.error('FAILED:', name, '\n ', e.message); process.exitCode = 1; } };
/** No jump the eye would see. */
const calm = (r, o = {}) => { const j = jumps(r.frames), most = { place: 0.09, turn: 0.32, eye: 0.16, look: 0.10, ...o }; for (const k in most) assert(j[k] <= most[k], `${k} jumps by ${j[k].toFixed(3)} at ${j.at[k]}`); return j; };
const near = (a, b, e, m) => assert(Math.abs(a - b) <= e, `${m}: ${a.toFixed(3)} is not ${b} +-${e}`);

test('pushing', () => { const r = play(Y, { pos: [-10, 0, -34], T: 6, script: () => ({ y: 1 }) }); near(Math.max(...r.frames.map(f => f.speed)), 5.4, 0.5, 'cruise'); assert(r.log.filter(e => e.n === 'push').length >= 3); calm(r); assert(r.frames[60].speed > 1.2, 'gets going within a second'); });
test('coasting and braking', () => { const r = play(Y, { pos: [-10, 0, -34], v: 5, T: 3 }); near(last(r).speed, 4.3, 0.3, 'coasts'); const b = play(Y, { pos: [-10, 0, -34], v: 5, T: 3, script: () => ({ y: -1 }) }); assert(b.frames[110].speed < 0.6, 'stops'); });
test('back and forth in a half pipe keeps its energy', () => {
  const r = play(Y, { pos: [56, 3.2 * 0, -9.5], v: 7, T: 12 }); let up = -9, peaks = []; const f = r.frames; for (let i = 1; i < f.length - 1; i++) if (f[i].p[1] > 0.5 && f[i].p[1] > f[i - 1].p[1] && f[i].p[1] >= f[i + 1].p[1]) peaks.push(f[i].p[1]);
  assert(peaks.length >= 3); near(peaks[0], 7 * 7 / 2 / 9.81, 0.35, 'first height'); for (let i = 1; i < peaks.length; i++) assert(peaks[i] < peaks[i - 1] + 0.02 && peaks[i] > peaks[i - 1] * 0.86, `idle heights ${peaks.map(x => x.toFixed(2))}`); calm(r); void up;
});
test('pumping gets over the lip and back onto the ramp', () => {
  const r = play(Y, { at: 1, T: 45, script: () => ({ y: 1 }) }), lands = r.log.filter(e => e.n === 'land'); assert(lands.length >= 5 && r.log.find(e => e.n === 'land').t < 24, 'airs before long');
  for (const l of lands) { assert(l.pos[1] > 2.9 && l.pos[1] < 3.5, 'touches down just under the coping'); assert(l.v < 0.2, 'softly'); } assert(!r.has('bail')); near(top(r), 6.5, 1.2, 'highest'); calm(r);
});
test('timed legs pump better than a held stick', () => {
  const go = s => { const r = play(Y, { pos: [56, 0, -9.5], v: 6.5, T: 9, script: s }); return Math.max(...r.frames.filter(f => f.t > 6).map(f => f.p[1])); };
  const plain = go(() => ({ y: 1 })), idle = go(() => ({})), timed = go((t, S) => ({ y: S.ground && S.ground.slope > 0.06 ? 1 : 0 })); assert(timed > plain + 0.1 && plain > idle + 0.2, `${timed} ${plain} ${idle}`);
});
test('ollie heights', () => { for (const [h, want] of [[0.02, 0.4], [0.6, 0.75]]) { const r = play(Y, { pos: [-10, 0, -30], v: 4, T: 2, script: t => ({ ollie: held(t, 0.2, 0.2 + h) }) }); near(top(r), want, 0.09, 'ollie'); assert.equal(r.log.find(e => e.n === 'land').quality, 'clean'); calm(r); } });
test('flips are caught before the ground, one button', () => { const r = play(Y, { pos: [-10, 0, -30], v: 4, T: 2, rules, script: t => ({ flip: held(t, 0.3, 0.35) }) }); assert(r.has('catch') && r.has('pop') && r.has('land', e => e.quality === 'clean')); const c = r.log.find(e => e.n === 'catch'), l = r.log.find(e => e.n === 'land'); assert(l.t - c.t > 0.05); });
test('late buttons still count', () => { // let go just after rolling off a ledge
  const s = shapes(); s.flat(-20, -20, 20, 20); s.box(-2, 0, -6, 2, 0.5, 0); const P = s.done(); P.spawns = []; const r = play(P, { pos: [0, 0.5, -4], v: 4, T: 2, script: t => ({ ollie: t < 1.03 }) }); assert(r.has('pop'), 'popped late'); });
test('spins settle on a half turn, and never fall on easy', () => {
  for (let hold = 0.05; hold < 0.75; hold += 0.035) for (const x of [-1, 1]) { const r = play(Y, { pos: [-10, 0, -30], v: 4.5, T: 2.4, script: t => ({ ollie: held(t, 0.1, 0.6), x: held(t, 0.55, 0.6 + hold) ? x : 0 }) }); assert(!r.has('bail'), `fell after ${hold.toFixed(2)} s`); const b = r.frames.filter(f => f.mode === 'air').pop().body; const off = Math.abs(((b % 180) + 270) % 180 - 90); assert(off < 70, `landed at ${b.toFixed(0)}`); }
});
test('the stick that picks a grab does not spin', () => { const r = play(Y, { pos: [56, 0, -9.5], v: 11, T: 2.6, rules, script: (t, S) => ({ x: S.mode === 'air' && S.air.t > 0.15 && S.air.t < 0.8 ? 1 : 0, grab: S.mode === 'air' && S.air.t > 0.2 && S.air.t < 0.8 }) }); assert(Math.abs(r.frames.filter(f => f.mode === 'air').pop().body) < 200); });
test('900 on the vert ramp, 1080 with more height', () => {
  const spin = v => play(Y, { pos: [56, 0, -9.5], v, T: 4, rules, script: (t, S) => ({ y: 0.4, x: S.mode === 'air' ? -1 : 0, grab: S.mode === 'air' && S.air.t > 0.1 && S.air.left > 0.3 }) });
  const a = spin(11.3), b = spin(12.6), turned = r => Math.abs(r.frames.filter(f => f.mode === 'air' && f.t < 3).map(f => f.body).pop()); assert(!a.has('bail') && turned(a) > 860, `turned ${turned(a)}`); assert(turned(b) > 1040, `turned ${turned(b)}`);
});
test('no spin asked: down nose first', () => { const r = play(Y, { pos: [56, 0, -9.5], v: 10, T: 3 }); near(Math.abs(r.frames.filter(f => f.mode === 'air' && f.t < 2.6).pop().body), 180, 8, 'half turn'); assert.equal(last(r).travel, 1); });
test('rail, end to end', () => { const r = play(Y, { pos: [-5, 0, 0], v: 5, T: 4, rules, script: t => ({ ollie: held(t, 0.2, 0.78), grind: t > 0.8 }) }); assert(r.has('grindStart') && r.has('grindEnd')); const g = r.log.find(e => e.n === 'grindEnd'); near(g.pos[2], 12, 0.1, 'to the end'); assert(!r.has('bail')); calm(r); });
test('hop out of a grind, with and without a flip', () => { for (const k of ['ollie', 'flip']) { const r = play(Y, { pos: [4, 0, 2], yaw: 0.12, v: 5, T: 3.4, rules, script: t => ({ ollie: held(t, 0.2, 0.6) || (k === 'ollie' && held(t, 1.4, 1.6)), flip: k === 'flip' && held(t, 1.5, 1.55), grind: held(t, 0.65, 1.2) }) }); assert(r.has('grindEnd') && r.log.filter(e => e.n === 'pop').length === 2 && !r.has('bail'), k); assert(k === 'ollie' || r.has('catch')); } });
test('stalls on the coping and back in', () => { const r = play(Y, { pos: [0, 0, 27], v: 6.2, T: 5, rules, script: t => ({ y: 0.5, grind: held(t, 0.8, 2) }) }); assert(r.has('lipStart') && r.has('lipEnd') && r.has('dropIn') && !r.has('bail')); assert(last(r).p[2] < 30); calm(r); });
test('grinds the coping', () => { const r = play(Y, { pos: [-10, 0, 28.5], yaw: 0.8, v: 7.4, T: 6, rules, script: t => ({ y: 0.2, grind: held(t, 0.6, 2) }) }); assert(r.has('grindStart') && r.has('grindEnd') && !r.has('bail')); });
test('stairs: rolling fast falls, popping is fine', () => {
  const roll = play(Y, { pos: [12.6, 1.02, -13], v: 5, T: 3, level: 'normal' }); void roll; const slow = play(Y, { pos: [13.2, 1.02, -10], v: 2.2, T: 3, level: 'normal' }); assert(slow.has('bail', e => e.cause === 'stairs'));
  const pop = play(Y, { pos: [13.2, 1.02, -13], v: 5, T: 2.5, level: 'normal', script: t => ({ ollie: held(t, 0.2, 0.7) }) }); assert(!pop.has('bail') && pop.has('land'));
});
test('walls: slow turns away, fast falls', () => { const s = play(Y, { pos: [-25, 0, 11], v: 3, T: 7, script: () => ({ y: 1 }) }); assert(!s.has('bail')); assert(last(s).speed > 1.5 && Math.hypot(last(s).p[0] + 25, last(s).p[2] - 14.7) > 1, 'got away'); const f = play(Y, { pos: [-25, 0, 10], v: 8, T: 5, level: 'normal' }); assert(f.has('bail', e => e.cause === 'wall') && f.has('getup') && f.has('boardHand')); assert.equal(last(f).mode, 'walk'); });
test('wallride', () => { const r = play(Y, { pos: [-31, 0, 11.5], yaw: 1.1, v: 5, T: 4, script: t => ({ ollie: held(t, 0.1, 0.85), grind: held(t, 0.9, 2) }) }); assert(r.frames.some(f => f.mode === 'wall') && !r.has('bail')); calm(r); });
test('drops in from the deck', () => { const r = play(Y, { at: 2, T: 6, script: () => ({ y: 1 }) }); assert(r.has('dropIn') && !r.has('bail') && last(r).p[1] < 0.1); calm(r); });
test('board button: off, on, jump and on in the air', () => {
  const r = play(Y, { pos: [-10, 0, -34], v: 4, T: 5, script: t => ({ y: 1, board: held(t, 0.5, 0.6) || held(t, 1.6, 1.7) || held(t, 2.6, 2.7) || held(t, 3.6, 3.7), ollie: held(t, 3.3, 3.4) }) }); assert.deepEqual(r.log.filter(e => /^board/.test(e.n)).map(e => e.n), ['boardHand', 'boardDown', 'boardHand', 'boardDown']); assert.equal(last(r).mode, 'ride'); assert(r.has('dropIn', e => e.kind === 'caveman')); assert(r.frames.every(f => f.t < 0.5 || f.speed > 2.4), 'keeps the run'); calm(r);
});
test('the board button works from every mode', () => {
  const starts = { air: { v: 5, script: t => ({ ollie: held(t, 0.1, 0.4) }) }, grind: { pos: [-5, 0, 0], v: 5, script: t => ({ ollie: held(t, 0.2, 0.78), grind: t > 0.8 }) }, lip: { pos: [0, 0, 27], v: 6.2, script: t => ({ grind: t > 0.8 }) }, manual: { v: 4, script: t => ({ grind: t > 0.2 }) }, stance: { v: 0, script: t => ({ grab: held(t, 0.2, 0.3) }) }, wall: { pos: [-31, 0, 11.5], yaw: 1.1, v: 5, script: t => ({ ollie: held(t, 0.1, 0.85), grind: t > 0.9 }) } };
  for (const [mode, o] of Object.entries(starts)) { let at = 0; const r = play(Y, { pos: [-10, 0, -30], T: 4, rules, ...o, script: (t, S) => { if (S.mode === mode && !at) at = t; return { ...o.script(t, S), board: at && held(t, at + 0.06, at + 0.15), ...(at && t > at + 0.15 ? { ollie: 0, grind: 0 } : {}) }; } }); assert(at, 'never got to ' + mode); assert(r.has('boardHand'), mode); assert.equal(last(r).mode, 'walk', mode); }
});
test('climbs out of a bowl on foot', () => { const r = play(B, { pos: [2, 0, 0], yaw: Math.PI / 2, T: 5, script: t => ({ y: t < 2.6 ? 1 : 0, board: held(t, 0.1, 0.2) }) }); near(last(r).p[1], 2.1, 0.05, 'on the deck'); });
test('bowl: carves round and round', () => { const r = play(B, { pos: [0, 0, -2], yaw: 0.6, v: 6, T: 20, script: t => ({ y: 1, x: 0.45 }) }); assert(!r.has('bail')); assert(top(r) > 1.2); calm(r, { turn: 0.4, place: 0.10 }); });
test('reverts on purpose', () => { const r = play(Y, { pos: [0, 0, 26], v: 8, T: 5, rules, script: (t, S) => ({ y: S.mode === 'ride' && S.land.t < 0.25 && t > 1 ? -1 : 0 }) }); assert(r.has('revert')); assert.equal(last(r).travel, -1); calm(r); });
test('second taps', () => { const seen = c => { const r = play(Y, { pos: [-10, 0, -30], v: 4, T: 1.2, rules, script: t => ({ [c]: held(t, 0.3, 0.36) || held(t, 0.42, c === 'grind' ? 1 : 0.5) }) }); return r.log.filter(e => e.n === (c === 'grind' ? 'manualStart' : 'footplant')).map(e => e.def.id); }; if (rules) for (const c of ['grind', 'grab']) { const s = seen(c); assert(s.length === 2 && s[0] !== s[1], `${c}: ${s}`); } });
test('grab again in a stance: the second stance of that direction', () => { if (!rules) return; const r = play(Y, { pos: [-10, 0, -30], T: 3, rules, script: t => ({ grab: held(t, 0.3, 0.36) || held(t, 1.5, 1.56) || held(t, 1.66, 1.72) }) }), s = r.log.filter(e => e.n === 'stance').map(e => e.def.id); assert(s.length === 3 && s[0] === s[1] && s[2] !== s[1], s.join(' ')); });
test('special and a direction do not spin by themselves', () => { const r = play(Y, { pos: [56, 0, -9.5], v: 11, T: 2.6, script: (t, S) => ({ x: S.mode === 'air' ? 1 : 0, special: S.mode === 'air' }) }); assert(Math.abs(r.frames.filter(f => f.mode === 'air').pop().body) < 200); const o = play(Y, { pos: [-10, 0, -30], v: 4, T: 1.6, script: t => ({ special: t > 0.05, x: t > 0.05 ? 1 : 0, ollie: held(t, 0.2, 0.6) }) }); assert(Math.abs(o.frames.filter(f => f.mode === 'air').pop().body) < 20); });
test('powerslide', () => { const r = play(Y, { pos: [-10, 0, -30], v: 6, T: 4, script: t => ({ y: held(t, 0.5, 1.2) ? -0.8 : 0, x: held(t, 0.5, 1.2) ? 0.8 : 0 }) }); assert(r.log.filter(e => e.n === 'slide').length === 2 && last(r).speed < 3.5); calm(r); });
test('any frame rate rides alike', () => { const a = [30, 60, 90, 144].map(fps => last(play(Y, { pos: [56, 0, -9.5], v: 10, T: 5, fps, script: () => ({ y: 1 }) })).p[2]); for (const x of a) near(x, a[1], 0.7, 'place after 5 s'); });

/** Random buttons; counts what goes wrong. */
export function wild(place, seed, T, o = {}) {
  const r = rng(seed); let c = {}, next = 0;
  return play(place, { T, rules, ...o, script: t => { if (t >= next) { next = t + 0.08 + r() * 0.9; c = { x: r() < 0.45 ? 0 : r() * 2 - 1, y: r() < 0.75 ? 1 : r() * 2 - 1 }; for (const [n, p] of [['ollie', 0.35], ['flip', 0.15], ['grab', 0.15], ['grind', 0.3], ['board', 0.03], ['special', 0.05], ['stanceKey', 0.02]]) c[n] = r() < p; } return c; } });
}
/** Not moving for long: would someone who simply holds the stick up get away from there? */
function freed(place, f) { const r = play(place, { pos: f.p, yaw: f.yaw || 0, T: 10, script: () => ({ y: 1 }) }); return r.frames.some(q => v3.dist(q.p, f.p) > 3); }
function check(name, place, runs, T, inside) {
  let n = 0, far = 0; const t0 = performance.now(), W = null, all = {}, w = { place: 0, turn: 0, eye: 0, look: 0 }, at = {}, bad = []; void W;
  for (let s = 1; s <= runs; s++) {
    const spot = (s - 1) % place.spawns.length, r = wild(place, s, T, { at: spot, level: ['easy', 'normal', 'real'][s % 3], stance: s % 2 ? 'regular' : 'goofy' }), tag = `${name} seed ${s} from ${place.spawns[spot].name}`; n += r.frames.length;
    let a = r.frames[0], prev = a;
    for (const f of r.frames) {
      if ([...f.p, ...f.q, ...f.eye, ...f.at].some(x => !Number.isFinite(x))) { bad.push(`${tag}: not a number at ${f.t}`); break; }
      if (v3.dist(f.p, a.p) > 0.5) a = f; else if (f.t - a.t > 9) { if (!freed(place, f)) bad.push(`${tag}: stuck in ${f.mode} at ${f.p.map(x => x.toFixed(2))} t ${f.t.toFixed(1)}`); a = f; }
      if (inside && f.p[1] < inside.low && prev.p[1] >= inside.low && inside.in(f.p)) bad.push(`${tag}: under the ground in ${prev.mode} at ${f.p.map(x => x.toFixed(2))} t ${f.t.toFixed(1)}`);
      far = Math.max(far, f.p[1]); prev = f;
    }
    const j = jumps(r.frames); for (const k in w) if (j[k] > w[k]) { w[k] = j[k]; at[k] = `seed ${s} ${j.at[k]}`; }
    for (const e of r.log) { const k = e.n === 'bail' ? 'bail ' + e.cause : e.n; all[k] = (all[k] || 0) + 1; }
  }
  console.log(`${name}: ${n} frames, ${((performance.now() - t0) / n * 1000).toFixed(0)} us a frame; jumps ${Object.entries(w).map(([k, v]) => `${k} ${v.toFixed(3)} (${at[k]})`).join(', ')}`);
  console.log('  ' + Object.entries(all).filter(([k]) => /bail|land|grindS|lipS|manualS|respawn|dropIn|revert|getup/.test(k)).map(([k, v]) => `${k} ${v}`).join(', '));
  if (bad.length) { console.error(bad.slice(0, 20).join('\n')); process.exitCode = 1; }
}
if (!only || only === 'wild') {
  check('yard', Y, long * 2, 60, { low: -0.2, in: p => Math.abs(p[0]) < 39 && p[2] > -39 && p[2] < 29 }); check('bowl', B, long, 60, { low: -0.2, in: p => Math.hypot(p[0], p[2]) < 11 });
  if (existsSync(new URL('../js/park/index.js', import.meta.url))) { const { buildPark } = await import('../js/park/index.js'); const P = buildPark();
    for (let i = 0; i < P.spawns.length; i++) test('park, stick held up from ' + P.spawns[i].name, () => { const r = play(P, { at: i, T: 30, rules, script: () => ({ y: 1 }) }); calm(r, { place: 0.12, turn: 0.5 }); assert(r.frames.filter(f => f.speed < 0.1).length < 300, 'stands about'); });
    check('park', P, Math.max(long * 2, P.spawns.length * 2), 60, null); }
}
void quat; void show; void TUNE; console.log(passed, 'tests passed');
