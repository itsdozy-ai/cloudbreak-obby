// A small stand-in for js/sim/world.js with the same calls (ray, sphere), and a little test park:
// flat ground, quarter pipe, bank, stairs, ledge, rail, a corner of two walls.
import { v3 } from '../js/core/math.js';

export function createTestWorld(solid) {
  const { pos, index, mat, mats } = solid, n = index.length / 3, size = 1, grid = new Map();
  const tri = [];
  const key = (x, y, z) => (x + 512) * 1048576 + (y + 512) * 1024 + (z + 512);
  for (let i = 0; i < n; i++) {
    const c = [0, 1, 2].map(k => { const v = index[i * 3 + k] * 3; return [pos[v], pos[v + 1], pos[v + 2]]; });
    const f = v3.norm(v3.cross(v3.sub(c[1], c[0]), v3.sub(c[2], c[0])));
    tri.push({ a: c[0], b: c[1], c: c[2], f, mat: mats ? mats[mat[i]] : 'concrete' });
    const lo = [0, 1, 2].map(k => Math.floor((Math.min(c[0][k], c[1][k], c[2][k]) - 0.01) / size)), hi = [0, 1, 2].map(k => Math.floor((Math.max(c[0][k], c[1][k], c[2][k]) + 0.01) / size));
    for (let x = lo[0]; x <= hi[0]; x++) for (let y = lo[1]; y <= hi[1]; y++) for (let z = lo[2]; z <= hi[2]; z++) {
      const k = key(x, y, z); if (!grid.has(k)) grid.set(k, []); grid.get(k).push(i);
    }
  }
  const stamp = new Int32Array(n); let now = 0;
  const around = (lo, hi, fn) => {
    now++;
    for (let x = Math.floor(lo[0] / size); x <= Math.floor(hi[0] / size); x++) for (let y = Math.floor(lo[1] / size); y <= Math.floor(hi[1] / size); y++) for (let z = Math.floor(lo[2] / size); z <= Math.floor(hi[2] / size); z++) {
      const l = grid.get(key(x, y, z)); if (l) for (const i of l) if (stamp[i] !== now) { stamp[i] = now; fn(tri[i], i); }
    }
  };
  const closest = (p, a, b, c) => {
    const ab = v3.sub(b, a), ac = v3.sub(c, a), ap = v3.sub(p, a), d1 = v3.dot(ab, ap), d2 = v3.dot(ac, ap); if (d1 <= 0 && d2 <= 0) return a;
    const bp = v3.sub(p, b), d3 = v3.dot(ab, bp), d4 = v3.dot(ac, bp); if (d3 >= 0 && d4 <= d3) return b;
    const vc = d1 * d4 - d3 * d2; if (vc <= 0 && d1 >= 0 && d3 <= 0) return v3.mad(a, ab, d1 / (d1 - d3));
    const cp = v3.sub(p, c), d5 = v3.dot(ab, cp), d6 = v3.dot(ac, cp); if (d6 >= 0 && d5 <= d6) return c;
    const vb = d5 * d2 - d1 * d6; if (vb <= 0 && d2 >= 0 && d6 <= 0) return v3.mad(a, ac, d2 / (d2 - d6));
    const va = d3 * d6 - d5 * d4; if (va <= 0 && d4 - d3 >= 0 && d5 - d6 >= 0) return v3.mad(b, v3.sub(c, b), (d4 - d3) / (d4 - d3 + d5 - d6));
    const k = 1 / (va + vb + vc); return v3.add(a, v3.add(v3.mul(ab, vb * k), v3.mul(ac, vc * k)));
  };
  return {
    solid,
    sphere(c, r, hits) {
      let k = 0;
      around([c[0] - r, c[1] - r, c[2] - r], [c[0] + r, c[1] + r, c[2] + r], t => {
        const side = v3.dot(v3.sub(c, t.a), t.f); if (side < 0 || side > r) return; // only the front counts
        const q = closest(c, t.a, t.b, t.c), d = v3.sub(c, q), l = v3.len(d); if (l >= r) return;
        const h = hits[k] || (hits[k] = { n: [0, 0, 0], depth: 0, mat: null }); k++;
        const N = l > 1e-6 ? v3.mul(d, 1 / l) : t.f; h.n[0] = N[0]; h.n[1] = N[1]; h.n[2] = N[2]; h.depth = r - l; h.mat = t.mat;
      });
      return k;
    },
    ray(o, d, max) {
      let best = null, bt = max;
      const e = v3.mad(o, d, max), lo = [0, 1, 2].map(k => Math.min(o[k], e[k])), hi = [0, 1, 2].map(k => Math.max(o[k], e[k]));
      around(lo, hi, (t, i) => {
        const ab = v3.sub(t.b, t.a), ac = v3.sub(t.c, t.a), p = v3.cross(d, ac), det = v3.dot(ab, p); if (det < 1e-9) return; // front only
        const s = v3.sub(o, t.a), u = v3.dot(s, p) / det; if (u < 0 || u > 1) return;
        const q = v3.cross(s, ab), v = v3.dot(d, q) / det; if (v < 0 || u + v > 1) return;
        const tt = v3.dot(ac, q) / det; if (tt < 0 || tt > bt) return; bt = tt; best = { t: tt, p: v3.mad(o, d, tt), n: t.f, face: t.f, mat: t.mat, tri: i };
      });
      return best;
    },
  };
}

export function testPark() {
  const pos = [], index = [], mat = [], mats = ['concrete', 'steel'];
  const quad = (a, b, c, d, m = 0) => { const k = pos.length / 3; pos.push(...a, ...b, ...c, ...d); index.push(k, k + 1, k + 2, k, k + 2, k + 3); mat.push(m, m); };
  const box = (lo, hi, m = 0) => {
    const [a, b, c] = lo, [x, y, z] = hi;
    quad([a, y, z], [x, y, z], [x, y, c], [a, y, c], m); quad([a, b, z], [x, b, z], [x, y, z], [a, y, z], m); quad([x, b, c], [a, b, c], [a, y, c], [x, y, c], m);
    quad([x, b, z], [x, b, c], [x, y, c], [x, y, z], m); quad([a, b, c], [a, b, z], [a, y, z], [a, y, c], m);
  };
  quad([-30, 0, 30], [30, 0, 30], [30, 0, -30], [-30, 0, -30]);
  // quarter pipe at z=10..13, x -8..8, 2.6 high, radius 2.6, deck behind it
  const R = 2.6, N = 14;
  for (let i = 0; i < N; i++) { const a = i / N * Math.PI / 2, b = (i + 1) / N * Math.PI / 2, p = t => [10 + Math.sin(t) * R, R - Math.cos(t) * R]; const [z0, y0] = p(a), [z1, y1] = p(b); quad([8, y0, z0], [-8, y0, z0], [-8, y1, z1], [8, y1, z1]); }
  quad([-8, R, 16], [8, R, 16], [8, R, 10 + R], [-8, R, 10 + R]);
  // bank at z=-10..-12.5, 1.4 high, 30 degrees
  quad([-8, 0, -10], [8, 0, -10], [8, 1.44, -12.5], [-8, 1.44, -12.5]); quad([-8, 1.44, -12.5], [8, 1.44, -12.5], [8, 1.44, -16], [-8, 1.44, -16]);
  // their sides and backs, so that nothing can crawl in underneath
  for (const k of [1, -1]) {
    const wall = (a, b, c, d) => k > 0 ? quad(a, b, c, d) : quad(d, c, b, a), x = 8 * k;
    for (let i = 0; i < N; i++) { const p = t => [10 + Math.sin(t) * R, R - Math.cos(t) * R], [z0, y0] = p(i / N * Math.PI / 2), [z1, y1] = p((i + 1) / N * Math.PI / 2); wall([x, -0.2, z1], [x, -0.2, z0], [x, y0, z0], [x, y1, z1]); }
    wall([x, -0.2, 16], [x, -0.2, 10 + R], [x, R, 10 + R], [x, R, 16]);
    wall([x, -0.2, -10], [x, -0.2, -12.5], [x, 1.44, -12.5], [x, 0, -10]); wall([x, -0.2, -12.5], [x, -0.2, -16], [x, 1.44, -16], [x, 1.44, -12.5]);
  }
  quad([-8, 0, 16], [8, 0, 16], [8, R, 16], [-8, R, 16]); quad([8, 0, -16], [-8, 0, -16], [-8, 1.44, -16], [8, 1.44, -16]);
  // stairs at x=12: going down towards +z, 6 steps, with a rail
  for (let i = 0; i < 6; i++) box([12, 0, -4 - 0.32 * (6 - i) - 0.0], [16, 0.16 * (6 - i), -4 - 0.32 * (5 - i)]);
  box([12, 0, -12], [16, 0.96, -5.92]);
  const rail = (a, b, r) => { const d = v3.norm(v3.sub(b, a)), u = v3.norm(v3.cross(d, [0, 1, 0])), w = v3.cross(u, d); for (let i = 0; i < 8; i++) { const c = t => { const g = t / 8 * Math.PI * 2; return v3.add(v3.mul(u, Math.cos(g) * r), v3.mul(w, Math.sin(g) * r)); }; quad(v3.add(a, c(i)), v3.add(a, c(i + 1)), v3.add(b, c(i + 1)), v3.add(b, c(i)), 1); } };
  rail([14, 1.45, -6.0], [14, 0.45, -3.8], 0.025);
  rail([-4, 0.4, -3], [-4, 0.4, 3], 0.025);
  box([4, 0, -3], [5, 0.45, 3]); // ledge
  // corner
  box([-20, 0, -20], [-19.6, 3, -10]); box([-20, 0, -20.4], [-10, 3, -20]);
  return { pos: new Float32Array(pos), index: new Uint32Array(index), mat: new Uint8Array(mat), mats };
}
