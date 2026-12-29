import assert from 'node:assert';
import { createWorld, edgeAt } from '../js/sim/world.js';
import { yard, shapes } from './sim-shapes.mjs';
import { rng } from '../js/core/math.js';
const w = yard(), W = createWorld(w.solid, w.edges);
const h = W.ray([1, 2, 1], [0, -1, 0], 10); assert(Math.abs(h.p[1]) < 1e-6 && h.n[1] > 0.999 && h.mat === 'concrete');
assert(!W.ray([1, -1, 1], [0, 1, 0], 10), 'backs do not count');
// every ray agrees with trying all triangles one by one
{
  const s = shapes(); const r = rng(3); for (let i = 0; i < 40; i++) { const x = r() * 8, y = r() * 4, z = r() * 8; s.box(x, y, z, x + r() + .1, y + r() + .1, z + r() + .1); }
  const q = s.done(), A = createWorld(q.solid), parts = []; for (let i = 0; i < q.solid.index.length; i += 3) parts.push(createWorld({ ...q.solid, index: q.solid.index.slice(i, i + 3), mat: q.solid.mat.slice(i / 3, i / 3 + 1) }));
  for (let i = 0; i < 400; i++) { const o = [r() * 9, r() * 5, r() * 9], d = [r() - .5, r() - .5, r() - .5], l = Math.hypot(...d); d.forEach((_, k) => d[k] /= l); let b = null; for (const p of parts) { const k = p.ray(o, d, 20); if (k && (!b || k.t < b.t)) b = k; } const a = A.ray(o, d, 20); assert(!a === !b && (!a || Math.abs(a.t - b.t) < 1e-6)); }
}
const hits = []; assert(W.sphere([1, 0.2, 1], 0.3, hits) === 1 && Math.abs(hits[0].depth - 0.1) < 1e-5 && hits[0].n[1] > 0.999);
assert(W.sphere([0.0001, 0.2, 10.0001], 0.3, hits) === 1, 'no false touches on seams');
const e = W.edgesNear([5.1, 0.6, 8], 0.5)[0]; assert(e.edge.id === 'L1b' === false && Math.abs(e.u - 3) < 1e-6); assert(edgeAt(e.edge, 3).p[1].toFixed(2) === '0.40');
// speed
const r = rng(1); let n = 200000, t0 = performance.now(); for (let i = 0; i < n; i++) W.cast(r() * 60 - 30, 1, r() * 60 - 30, 0, -1, 0, 3); const down = (performance.now() - t0) / n * 1e3;
t0 = performance.now(); for (let i = 0; i < n; i++) { const a = r() * 6.28; W.cast(r() * 60 - 30, 0.5, r() * 60 - 30, Math.sin(a), 0, Math.cos(a), 5); } const side = (performance.now() - t0) / n * 1e3;
console.log(`world ok: ${W.triangles} triangles, ${down.toFixed(2)} us a ray down, ${side.toFixed(2)} us a ray level`);
