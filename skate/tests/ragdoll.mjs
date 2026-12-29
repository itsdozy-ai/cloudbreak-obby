// Thousands of falls: node tests/ragdoll.mjs [how many]
// Uses the real park and world when they are there, and the small test park always.
import { existsSync } from 'node:fs';
import { v3, quat, rng } from '../js/core/math.js';
import { B, BONES, COUNT, PARENT, LENGTH, newPose } from '../js/core/rig.js';
import { createRagdoll } from '../js/sim/ragdoll.js';
import { joints, balls, PARTS } from '../js/sim/ragdoll-body.js';
import { CAUSES } from '../js/sim/ragdoll-mind.js';
import { createTestWorld, testPark } from './ragdoll-world.mjs';
import { posed } from './ragdoll-look.mjs';

const N = +process.argv[2] || 1500, DEG = 180 / Math.PI;
const NAMES = Object.keys(CAUSES);
const here = p => new URL(p, import.meta.url);
let makeWorld = createTestWorld; if (existsSync(here('../js/sim/world.js'))) makeWorld = (await import('../js/sim/world.js')).createWorld;
const parks = [['test park', testPark(), [-16, -16, 16, 15], null]];
if (existsSync(here('../js/park/index.js')) && !process.argv.includes('--small')) try { const p = (await import('../js/park/index.js')).buildPark(); parks.push(['real park', p.solid, p.bounds, p.edges]); } catch (e) { console.log('real park not ready:', e.message); }

let bad = 0; const fail = (what, i) => { bad++; if (bad < 25) console.log('  FAIL', what, 'fall', i); };
for (const [name, solid, bounds, edges] of parks) {
  const W = makeWorld(solid, edges || []), rand = rng(7), r = (a, b) => a + (b - a) * rand();
  const inside = c => { // is this point below the park? (nothing overhangs by more than a rail or a coping)
    const h = W.ray([c[0], c[1] + 0.35, c[2]], [0, -1, 0], 0.35); if (h && W.ray(c, [0, 1, 0], h.p[1] - c[1])) return 0; // under a bench, not in it
    return h && h.n[1] > 0.3 && !/steel/.test(h.mat) ? h.p[1] - c[1] : 0; };
  const S0 = { t: [], gap: 0, len: 0, jump: 0, limit: [], capped: 0, deep: 0, deepEnd: 0, lost: 0, hits: 0, flick: 0, whip: {}, move: 0, still: 0 };
  let steps = 0, ms = 0, worst = 0;
  const bus = { emit: () => S0.hits++ }, R = createRagdoll({ world: W, bus }), out = newPose(), old = newPose();
  for (let i = 0; i < N; i++) {
    let x, z, g; do { x = r(bounds[0], bounds[2]); z = r(bounds[1], bounds[3]); g = W.ray([x, 30, z], [0, -1, 0], 60); } while (!g);
    const n = g.n, h = rand() < 0.5 ? r(0.9, 1.1) : r(0.9, 4), turn = quat.mul(quat.between([0, 1, 0], v3.norm(v3.lerp([0, 1, 0], n, 0.9))), quat.mul(quat.y(r(-3.1, 3.1)), rand() < 0.35 ? quat.fromVec([r(-3, 3), r(-3, 3), r(-3, 3)]) : quat.fromVec([r(-0.5, 0.5), 0, r(-0.5, 0.5)])));
    const up = quat.rot(turn, [0, 1, 0]), high = up[1] < 0.6 ? h + 0.4 : h;
    const bends = () => ({ spine: [r(-10, 35), r(-15, 15), r(-12, 12)], chest: [r(-10, 30), r(-20, 20), r(-12, 12)], neck: [r(-20, 25), r(-30, 30), 0], armL: [r(-120, 30), r(-30, 30), r(-30, 80)], armR: [r(-120, 30), r(-30, 30), r(-80, 30)], foreL: [r(-110, 0), 0, 0], foreR: [r(-110, 0), 0, 0], thighL: [r(-100, 10), 0, r(-5, 35)], thighR: [r(-100, 10), 0, r(-35, 5)], shinL: [r(0, 120), 0, 0], shinR: [r(0, 120), 0, 0], footL: [r(-20, 30), 0, 0], footR: [r(-20, 30), 0, 0] });
    const b = bends(), pose = posed([g.p[0] + n[0] * 0.2, g.p[1] + high, g.p[2] + n[2] * 0.2], turn, b);
    const cause = NAMES[Math.floor(rand() * NAMES.length)], speed = rand() < 0.15 ? r(12, 20) : r(0, 9), v = v3.mul(v3.norm([r(-1, 1), r(-0.6, 0.35), r(-1, 1)]), speed);
    let prev = null; if (rand() < 0.6) { const c = {}; for (const k in b) c[k] = b[k].map(a => a + r(-9, 9)); prev = posed(v3.mad(pose.p[0], v, -1 / 60), quat.mul(turn, quat.fromVec([r(-0.1, 0.1), r(-0.1, 0.1), r(-0.1, 0.1)])), c); }
    R.start(pose, v, r(-9, 9), { cause, prev, dt: 1 / 60, up });
    R.pose(out); for (let k = 0; k < COUNT; k++) S0.jump = Math.max(S0.jump, v3.dist(out.p[k], pose.p[k]));
    const S = R.solver; let k = 0;
    while (!R.settled && k++ < 1200) {
      const t0 = performance.now(); R.step(1 / 120); const d = performance.now() - t0; ms += d; steps++; if (i > 50) worst = Math.max(worst, d);
      for (let j = 0; j < joints.length; j++) S0.gap = Math.max(S0.gap, S.gap(j));
      if (k % 2) continue;
      for (let q = 0; q < COUNT; q++) { old.p[q] = out.p[q].slice(); old.q[q] = out.q[q].slice(); }
      R.pose(out);
      for (let q = 0; q < COUNT; q++) {
        if (!out.p[q].every(Number.isFinite) || !out.q[q].every(Number.isFinite)) { fail('not a number ' + BONES[q], i); k = 9999; break; }
        const a = PARENT[q]; if (a >= 0 && R.t > 0.36) S0.len = Math.max(S0.len, Math.abs(v3.dist(out.p[q], out.p[a]) - LENGTH[q]));
        const dq = quat.mul(out.q[q], quat.inv(old.q[q])), an = 2 * Math.asin(Math.min(1, Math.hypot(dq[0], dq[1], dq[2]))) * DEG; if (k > 2) { S0.flick = Math.max(S0.flick, an); if (an > 85 && process.argv.includes('--why')) console.log('  whip', i, cause, R.t.toFixed(3), BONES[q], an.toFixed(0), 'speed', v3.len(v).toFixed(0), 'widen', R.solver.widen.toFixed(2)); if (an > 45) S0.whip[BONES[q]] = (S0.whip[BONES[q]] || 0) + 1; }
        if (k > 2) S0.move = Math.max(S0.move, v3.dist(out.p[q], old.p[q]));
      }
      if (k > 60 && k % 10 === 0) for (const q of [B.hips, B.chest, B.head, B.shinL, B.shinR, B.handL, B.handR]) if (inside(out.p[q]) > 0) S0.deep++;
    }
    S0.t.push(R.t); if (R.t >= 7) {
      S0.capped++;
      if (process.argv.includes('--why')) console.log('  cap', i, cause, 'at', R.root.map(v => v.toFixed(2)).join(), R.lying.how);
    }
    // how it ended
    for (let j = 0; j < joints.length; j++) {
      const L = joints[j].lim, m = [...S.bend(j)]; let o = 0;
      if (joints[j].box) for (let a = 0; a < 2; a++) o = Math.max(o, L[a * 2] - m[a], m[a] - L[a * 2 + 1]);
      else { const a = m[0] / (m[0] > 0 ? L[1] : -L[0]), c = m[1] / (m[1] > 0 ? L[3] : -L[2]), e = Math.pow(a ** 4 + c ** 4, 0.25); if (e > 1) o = Math.hypot(m[0], m[1]) * (1 - 1 / e); }
      o = Math.max(o, L[4] - m[2], m[2] - L[5]); S0.limit.push([o * DEG, joints[j].name, i, cause]);
    }
    const hits = [];
    for (let s = 0; s < balls.length; s++) {
      const q = balls[s].body, a = S.axis(q, balls[s].at, [0, 0, 0]), c = [S.X[q * 3] + a[0], S.X[q * 3 + 1] + a[1], S.X[q * 3 + 2] + a[2]];
      if (inside(c) > 0) { S0.lost++; fail('under the ground: ' + PARTS[q] + ' ' + cause + ' at ' + c.map(v => v.toFixed(2)), i); }
      const m = W.sphere(c, balls[s].r, hits); for (let e = 0; e < m; e++) if (hits[e].depth < balls[s].r * 1.5) if (hits[e].depth > S0.deepEnd) { S0.deepEnd = hits[e].depth; S0.deepWhat = [i, cause, PARTS[q], c.map(v => v.toFixed(2)).join(), hits[e].n.map(v => v.toFixed(2)).join(), balls[s].r, R.t.toFixed(1)].join(' '); }
    }
    const y = R.lying; if (!Number.isFinite(y.yaw) || !y.pos) fail('lying', i);
  }
  S0.t.sort((a, b) => a - b); S0.limit.sort((a, b) => b[0] - a[0]);
  const q = p => S0.t[Math.floor(p * (N - 1))].toFixed(2);
  console.log(`${name}: ${N} falls, ${(solid.index.length / 3)} triangles`);
  console.log(`  time to lie still: half ${q(0.5)} s, 95% ${q(0.95)} s, longest ${q(1)} s, stopped by the cap ${S0.capped}`);
  console.log(`  joints apart, worst ${(S0.gap * 1000).toFixed(1)} mm in the solver, ${(S0.len * 1000).toFixed(3)} mm in the pose; first pose differs ${(S0.jump * 1000).toFixed(3)} mm`);
  console.log(`  past a limit at the end: ${S0.limit.slice(0, 4).map(l => l[0].toFixed(1) + '° ' + l[1]).join(', ')}; bones turn at most ${S0.flick.toFixed(0)}° and move ${(S0.move * 100).toFixed(0)} cm in 1/60 s; quicker than 45° in a frame: ${Object.entries(S0.whip).map(e => e.join(' ')).join(', ') || 'none'}`);
  console.log(`  parts below the ground: ${S0.lost} at the end, ${S0.deep} looks while falling; deepest rest ${(S0.deepEnd * 1000).toFixed(1)} mm (${S0.deepWhat}); knocks per fall ${(S0.hits / N).toFixed(1)}`);
  console.log(`  cost: ${(ms / steps * 1000).toFixed(0)} us a step, worst ${worst.toFixed(2)} ms`);
  if (S0.limit[0][0] > 6) fail(`limit ${S0.limit[0]}`, S0.limit[0][2]);
  if (S0.len > 0.001) fail('bone length', 0); if (S0.capped > N * 0.01) fail('too many never settle', 0); if (S0.jump > 0.002) fail('jump at the start', 0);
}
{ // the same start gives the same fall
  const W = makeWorld(testPark(), []), run = () => { const R = createRagdoll({ world: W }); R.start(posed([0, 1.4, 0], quat.y(1), { thighL: [-40, 0, 0] }), [2, 1, 5], 3, { cause: 'hang' }); while (!R.settled) R.step(1 / 120); return JSON.stringify(R.pose(newPose()).p); };
  if (run() !== run()) fail('not repeatable', 0); else console.log('repeatable: yes');
}
if (existsSync(here('./ragdoll-board.mjs'))) bad += (await import('./ragdoll-board.mjs')).default;
console.log(bad ? `${bad} problems` : 'all good'); process.exitCode = bad ? 1 : 0;
