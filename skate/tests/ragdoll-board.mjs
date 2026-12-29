// The loose board: thousands of throws. Run by tests/ragdoll.mjs, or alone.
import { existsSync } from 'node:fs';
import { v3, quat, rng } from '../js/core/math.js';
import { createLooseBoard } from '../js/sim/ragdoll-board.js';
import { createTestWorld, testPark } from './ragdoll-world.mjs';
let makeWorld = createTestWorld; if (existsSync(new URL('../js/sim/world.js', import.meta.url))) makeWorld = (await import('../js/sim/world.js')).createWorld;
const W = makeWorld(testPark(), []), rand = rng(5), r = (a, b) => a + (b - a) * rand(), N = 1000;
let bad = 0, hits = 0, ms = 0, steps = 0, moving = 0, under = 0, deep = 0; const lies = {}, ts = [];
const LB = createLooseBoard({ world: W, bus: { emit: () => hits++ } });
for (let i = 0; i < N; i++) {
  let x, z, g; do { x = r(-28, 28); z = r(-28, 28); g = W.ray([x, 30, z], [0, -1, 0], 60); } while (!g);
  LB.start([x, g.p[1] + r(0.45, 2), z], quat.fromVec([r(-3, 3), r(-3, 3), r(-3, 3)]), [r(-7, 7), r(-3, 3), r(-7, 7)], [r(-15, 15), r(-15, 15), r(-15, 15)]);
  let k = 0; const t0 = performance.now(); while (!LB.settled && k++ < 120 * 25) { LB.step(1 / 120); steps++; } ms += performance.now() - t0;
  if (![...LB.p, ...LB.q].every(Number.isFinite)) bad++;
  if (LB.p[1] < -5) continue; // rolled off the edge of the small test ground
  ts.push(LB.t); if (!LB.settled) moving++; else lies[LB.lies] = (lies[LB.lies] || 0) + 1;
  const m = LB.solver.X, up = W.ray([m[0], m[1] + 0.3, m[2]], [0, -1, 0], 0.3); if (up && up.mat !== 'steel' && up.n[1] > 0.3) { under++; }
  const h = [], c = []; LB.solver.balls.forEach(b => { LB.solver.axis(0, b.at, c); const n = W.sphere([m[0] + c[0], m[1] + c[1], m[2] + c[2]], b.r, h); for (let e = 0; e < n; e++) deep = Math.max(deep, Math.min(h[e].depth, b.r * 1.6)); });
}
ts.sort((a, b) => a - b);
console.log(`loose board: ${N} throws; rests after ${ts[ts.length >> 1].toFixed(1)} s (half), ${ts[ts.length * 0.95 | 0].toFixed(1)} s (95%), still rolling after 25 s: ${moving}; lies: ${JSON.stringify(lies)}`);
console.log(`  under the ground ${under}, deepest rest ${(deep * 1000).toFixed(1)} mm, knocks per throw ${(hits / N).toFixed(1)}, cost ${(ms / steps * 1000).toFixed(0)} us a step`);
if (under) { console.log('  FAIL board under the ground'); bad += under; }
if (moving > N * 0.02) { console.log('  FAIL board does not come to rest'); bad++; }
void v3;
export default bad;
