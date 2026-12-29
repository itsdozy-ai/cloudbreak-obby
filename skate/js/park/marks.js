// The life on the concrete: saw cuts, cracks, stains, fallen leaves, wheel streaks under the lips,
// wax along the ledges, and the paintings. All of it lies a few millimetres above the surface.
import { MARKS, ART } from './textures.js';
import { rng, noise, hyp, sin, cos } from './dmath.js';

const box = b => [b[0] / 1024, b[1] / 1024, b[2] / 1024, b[3] / 1024];
const LIFT = 0.004;

export function marks(V, K, info) {
  const { M } = K, r = rng(4242), W = [1, 1, 1], B = Object.fromEntries(Object.entries(MARKS).map(([k, v]) => [k, Array.isArray(v[0]) ? v.map(box) : box(v)]));
  // Which squares (0.5 m) of the flat ground are really ground.
  const n = 226, m = 166, map = new Uint8Array(n * m), gi = M.mats.indexOf('concrete');
  for (let t = 0; t < M.tm.length; t++) {
    if (M.tt[t] !== 'ground' || M.tm[t] !== gi) continue; const p = [0, 1, 2].map(k => M.vp[M.T[t * 3 + k]]).map(q => [(M.P[q * 3] + 56.5) * 2, (M.P[q * 3 + 2] + 41.5) * 2]);
    const x0 = Math.max(0, Math.ceil(Math.min(p[0][0], p[1][0], p[2][0]) - 0.5)), x1 = Math.min(n - 1, Math.floor(Math.max(p[0][0], p[1][0], p[2][0]) - 0.5)), y0 = Math.max(0, Math.ceil(Math.min(p[0][1], p[1][1], p[2][1]) - 0.5)), y1 = Math.min(m - 1, Math.floor(Math.max(p[0][1], p[1][1], p[2][1]) - 0.5));
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) { let s = 0; for (let k = 0; k < 3; k++) { const a = p[k], b = p[(k + 1) % 3]; s += (b[0] - a[0]) * (y + 0.5 - a[1]) - (b[1] - a[1]) * (x + 0.5 - a[0]) >= -1e-9 ? 1 : -1; } if (Math.abs(s) === 3) map[y * n + x] = 1; }
  }
  const free = (x, z, d) => { const i = (x + 56.5) * 2, j = (z + 41.5) * 2, k = Math.ceil(d * 2); for (let a = -k; a <= k; a++) for (let b = -k; b <= k; b++) if (a * a + b * b <= k * k + 1 && !map[Math.floor(j + b) * n + Math.floor(i + a)]) return false; return true; };
  const patch = (b, x, y, z, w, h, a, c = W, mat = 'marks', lift = LIFT) => { const s = sin(a), q = cos(a), at = (u, v) => [x + q * u * w / 2 - s * v * h / 2, y + lift, z + s * u * w / 2 + q * v * h / 2]; V.quad(mat, [at(-1, -1), at(1, -1), at(1, 1), at(-1, 1)], [0, 1, 0], [[b[0], b[1]], [b[0] + b[2], b[1]], [b[0] + b[2], b[1] + b[3]], [b[0], b[1] + b[3]]], c); };
  /** A thin strip along the ground from a to b. */
  const strip = (b, p, q, wide, long = 4) => { const d = [q[0] - p[0], q[2] - p[2]], l = hyp(...d), t = [d[0] / l, d[1] / l], u0 = r() * (1 - Math.min(1, l / long)), u1 = u0 + Math.min(1, l / long), w = wide / 2, y = p[1] + LIFT, e = 0.0; V.quad('marks', [[p[0] + t[1] * w - t[0] * e, y, p[2] - t[0] * w], [q[0] + t[1] * w, y, q[2] - t[0] * w], [q[0] - t[1] * w, y, q[2] + t[0] * w], [p[0] - t[1] * w, y, p[2] + t[0] * w]], [0, 1, 0], [[u0, b[1]], [u1, b[1]], [u1, b[1] + b[3]], [u0, b[1] + b[3]]], W); };
  const grassAt = (x, z) => info.grassy.some(g => { let c = false; for (let i = 0, j = g.length - 1; i < g.length; j = i++) if (g[i][1] > z !== g[j][1] > z && x < (g[j][0] - g[i][0]) * (z - g[i][1]) / (g[j][1] - g[i][1]) + g[i][0]) c = !c; return c; });
  for (const [a, b] of M.joints) { const p = M.p(a), q = M.p(b), x = (p[0] + q[0]) / 2, z = (p[2] + q[2]) / 2, l = hyp(q[0] - p[0], q[2] - p[2]); if (p[1] === 0 && !free(x, z, 0) && grassAt(x + (q[2] - p[2]) / l * 0.2, z - (q[0] - p[0]) / l * 0.2)) continue; strip(B.joint, p, q, 0.055); }
  for (const [a, b] of M.seams) { const p = M.p(a), q = M.p(b); strip(B.seam, p, q, 0.075); }
  // Scattered over open ground.
  const spots = (count, d, fn) => { for (let i = 0, g = 0; i < count && g < count * 12; g++) { const x = -54 + r() * 108, z = -39 + r() * 78; if (free(x, z, d)) { fn(x, z); i++; } } };
  spots(70, 1.0, (x, z) => { const s = 1.2 + r() * 1.6; patch(B.crack[r() * 4 | 0], x, 0, z, s, s, r() * 6.28); });
  spots(130, 1.0, (x, z) => { const s = 1.4 + r() * 2.2; patch(B.stain[r() * 2 | 0], x, 0, z, s, s * (0.6 + r() * 0.4), r() * 6.28); });
  spots(90, 1.5, (x, z) => patch(B.wheels[r() * 4 | 0], x, 0, z, 2.2 + r() * 2.4, 0.7 + r() * 0.6, (r() < 0.75 ? 0 : 1.57) + (r() - 0.5) * 0.7));
  // Leaves gather under trees and along the grass.
  for (const [x, , z] of info.trees) for (let i = 0; i < 7; i++) { const a = r() * 6.28, d = 1.2 + r() * 4.2, px = x + cos(a) * d, pz = z + sin(a) * d; if (free(px, pz, 0.5)) patch(B.leaf[i % 3 ? 1 : 0], px, 0, pz, 1.1, 1.1, r() * 6.28, W, 'marks', LIFT * 1.6); }
  spots(80, 0.6, (x, z) => patch(B.leaf[1], x, 0, z, 1.1, 1.1, r() * 6.28, W, 'marks', LIFT * 1.6));
  // On the curved walls: streaks below the lip, rust and dirt running down, and the joints between pours.
  for (const s of K.skins) {
    const f = (u, d) => s.F(s.closed ? (u % s.len + s.len) % s.len : Math.max(0, Math.min(s.len, u)), d), step = 2.3, face = [0, 1, 0], wood = s.mat === 'skatelite', far = 0.55;
    for (let u = step * 0.7; u < s.len - 1; u += step * (0.75 + r() * 0.6)) {
      const D = s.depth(u); if (D < 0.6) continue; const d0 = 0.12 + r() * 0.5, w = 1.5 + r() * 1.3, h = Math.min(0.5 + r() * 0.7, D - d0 - 0.05), b = B.wheels[r() * 4 | 0], a = Math.min(u, s.closed ? 1e9 : s.len - w); if (h < 0.3) continue;
      const mid = f(a + w / 2, d0 + h / 2), q = f(a + w / 2, D), out = [q[0] - f(a + w / 2, 0)[0], 0.6, q[2] - f(a + w / 2, 0)[2]];
      if (r() < 0.8) V.sheet('marks', 6, 5, (i, j) => f(a + i * w, Math.min(s.depth(a + i * w), d0 + j * h)), { uv: (i, j) => [b[0] + b[2] * i, b[1] + b[3] * j], lift: LIFT * 1.3, face: out });
    }
    const n = Math.max(1, Math.round(s.len / 2.6)); for (let i = 0; i < n; i++) { const u = s.len * i / n, w = s.len / n, D = s.depth(u + w / 2); if (D < 0.6 || s.depth(u) < 0.5 || s.depth(u + w) < 0.5) continue; const c = f(u + w / 2, 0), q = f(u + w / 2, D), h = Math.min(0.42, D * 0.4), b = r() < 0.5 ? B.drip : [B.drip[0] + B.drip[2], B.drip[1], -B.drip[2], B.drip[3]]; if (!wood) V.sheet('marks', 6, 3, (i, j) => f(u + i * w, j * h), { uv: (i, j) => [b[0] + b[2] * i, b[1] + b[3] * j], lift: LIFT, face: [q[0] - c[0], 0.6, q[2] - c[2]] }); }
    if (!wood) { const k = Math.max(1, Math.round(s.len / 3.4)); for (let i = s.closed ? 0 : 1; i < k; i++) { const u = s.len * i / k, D = s.depth(u); if (D < 0.6) continue; const c = f(u, 0), q = f(u, D); V.sheet('marks', 1, 9, (i, j) => f(u + (i - 0.5) * 0.07, j * D), { uv: (i, j) => [B.seam[0] + j * D / 5, B.seam[1] + B.seam[3] * i], lift: LIFT, face: [q[0] - c[0], 0.6, q[2] - c[2]] }); } }
  }
  // Wax and scrapes along everything that gets ground.
  for (const e of K.edges) {
    if (e.r || e.type === 'coping' || e.name === 'Hip bank top') continue; const soft = e.type === 'curb' ? 0.05 : 0.08, off = r(); let run = 0;
    for (let i = 0; i + 1 < e.pts.length + (e.closed ? 1 : 0); i++) {
      const j = (i + 1) % e.pts.length, p = e.pts[i], q = e.pts[j], l = hyp(q[0] - p[0], q[1] - p[1], q[2] - p[2]), u0 = (off + run / 4) % 1, u1 = u0 + l / 4; run += l; if (l < 1e-4) continue;
      const shift = (a, k, u, o) => a.map((v, c) => v + e.up[k][c] * u + e.out[k][c] * o), L = 0.0025;
      V.quad('marks', [shift(p, i, L, 0), shift(q, j, L, 0), shift(q, j, L, -soft), shift(p, i, L, -soft)], [e.up[i], e.up[j], e.up[j], e.up[i]], [[u0, B.wax[1]], [u1, B.wax[1]], [u1, B.wax[1] + B.wax[3]], [u0, B.wax[1] + B.wax[3]]], W);
      V.quad('marks', [shift(p, i, 0, L), shift(q, j, 0, L), shift(q, j, -soft * 0.8, L), shift(p, i, -soft * 0.8, L)], [e.out[i], e.out[j], e.out[j], e.out[i]], [[u0, B.scuff[1]], [u1, B.scuff[1]], [u1, B.scuff[1] + B.scuff[3]], [u0, B.scuff[1] + B.scuff[3]]], W);
    }
  }

  // ---- paintings ---------------------------------------------------------------------------------
  const A = Object.fromEntries(Object.entries(ART).map(([k, v]) => [k, box(v)])), T = n => [n[0] * LIFT, n[1] * LIFT, n[2] * LIFT];
  /** On an upright wall: p the upper left corner as you look at it, d the way it runs, n where it looks. */
  const wall = (mat, b, p, d, w, h, n) => { const o = T(n), k = Math.max(1, Math.round(w / 2.5)); for (let i = 0; i < k; i++) { const at = (u, v) => [p[0] + d[0] * u + o[0], p[1] - v + o[1], p[2] + d[2] * u + o[2]], u0 = w * i / k, u1 = w * (i + 1) / k, s0 = b[0] + b[2] * i / k, s1 = b[0] + b[2] * (i + 1) / k; V.quad(mat, [at(u0, 0), at(u1, 0), at(u1, h), at(u0, h)], n, [[s0, b[1]], [s1, b[1]], [s1, b[1] + b[3]], [s0, b[1] + b[3]]], [[1, 1, 1, 1], [1, 1, 1, 1], [1, 1, 1, 0.8], [1, 1, 1, 0.8]]); } };
  const { x0, x1, z, y0, y1 } = info.wallride, half = (x1 - x0) / 2, e = 0.004;
  wall('dozy', [e, e, 1 - 2 * e, 0.5 - 2 * e], [x1, y1 - 0.06, z], [-1, 0, 0], half, y1 - y0 - 0.1, [0, 0, -1]); wall('dozy', [e, 0.5 + e, 1 - 2 * e, 0.5 - 2 * e], [x1 - half, y1 - 0.06, z], [-1, 0, 0], half, y1 - y0 - 0.1, [0, 0, -1]);
  wall('art', A.skate, [1.6, 1.98, 15], [-1, 0, 0], 7.4, 1.85, [0, 0, -1]); wall('art', A.wave, [-10.4, 1.2, 15], [-1, 0, 0], 4.4, 1.1, [0, 0, -1]); wall('art', A.wave, [-14.8, 1.2, 15], [-1, 0, 0], 4.4, 1.1, [0, 0, -1]);
  const p = info.pipe; for (const k of [-1, 1]) wall('art', A.wave, [k > 0 ? p.X0 + p.F + 0.2 : p.X1 - p.F - 0.2, 2.75, p.cz + k * p.W], [k, 0, 0], p.X1 - p.X0 - 2 * p.F - 0.4, 2.1, [0, 0, k]);
  wall('art', A.cat, [-46.2, 1.32, 13.9], [-1, 0, 0], 1.15, 1.15, [0, 0, -1]); wall('art', A.bolt, [-48.0, 1.32, 13.9], [-1, 0, 0], 1.15, 1.15, [0, 0, -1]); wall('art', A.tape, [-49.8, 1.32, 13.9], [-1, 0, 0], 1.15, 1.15, [0, 0, -1]); wall('art', A.eye, [-51.6, 1.32, 13.9], [-1, 0, 0], 1.15, 1.15, [0, 0, -1]);
  wall('art', A.eye, [50.2, 2.3, 9.2], [1, 0, 0], 1.8, 1.8, [0, 0, 1]); wall('art', A.cat, [52.6, 2.4, 4.6], [-1, 0, 0], 1.9, 1.9, [0, 0, -1]);
  patch(A.sun, 0.4, 0, -9.0, 7, 7, 0.2, W, 'art', LIFT * 0.6);
  // Worn yellow paint on the first and last steps, and stripes by the pole jam.
  const Y = [0.96, 0.74, 0.20], w = B.white; for (const [x, y] of [[3.5 - 0.05, 2.08], [-9.5 + 0.05, 2.08], [-21.5 + 0.05, 1.28]]) patch(w, x, y, 22.6, 0.09, 4.9, 0, Y);
  patch(B.hazard, 39.8, 0, 22.6, 0.4, 1.4, 0);
}

/** Blocks of pool coping and the tile band below them. */
export function poolEdge(V, info) {
  const { rim, side } = info.pool, n = Math.round(rim.len / 0.31), sec = [];
  // Section of a block: x is out over the pool, y is up. The front is rounded.
  sec.push([-0.30, -0.004, 0, 1], [-0.29, 0.010, 0, 1], [-0.02, 0.012, 0, 1]); for (let i = 0; i <= 6; i++) { const a = i / 6 * 3.14; sec.push([-0.008 + 0.036 * sin(a), -0.026 + 0.038 * cos(a), sin(a), cos(a)]); } sec.push([-0.002, -0.066, 0, -1]);
  for (let i = 0; i < n; i++) {
    const s0 = rim.len * i / n + 0.004, s1 = rim.len * (i + 1) / n - 0.004, g = 0.80 + 0.14 * noise(i * 1.7, 3.1), c = [g, g * 0.985, g * 0.95, 1], a = rim.at(s0), b = rim.at(s1), p = V.part('concrete', a.p[0], a.p[1]), id = [a, b].map(q => sec.map(([x, y, nx, ny], j) => V.v(p, [q.p[0] + q.n[0] * side * x, y, q.p[1] + q.n[1] * side * x], [q.n[0] * side * nx, ny, q.n[1] * side * nx], j * 0.05 + i, q === a ? 0 : 0.3, y < -0.03 ? [...c.slice(0, 3), 0.7] : c)));
    for (let j = 0; j + 1 < sec.length; j++) { const [q, u, v, w] = [id[0][j], id[1][j], id[1][j + 1], id[0][j + 1]]; side > 0 ? p.index.push(q, v, u, q, w, v) : p.index.push(q, u, v, q, v, w); }
  }
  const s = info.pool, F = info.poolSkin; for (let i = 0; i < 24; i++) { const u0 = rim.len * i / 24, w = rim.len / 24; V.sheet('tile', 10, 3, (u, v) => F((u0 + u * w) % rim.len, 0.05 + v * 0.16), { uv: (u, v) => [Math.round(rim.len / 0.6) * (i + u) / 24, v], lift: 0.005, face: (u, v) => { const c = rim.at((u0 + u * w) % rim.len); return [c.n[0] * side, 0.1, c.n[1] * side]; }, c: [1, 1, 1, 0.9], at: [-44, -20] }); }
}
