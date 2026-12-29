// Collects everything that is only there to be looked at, sorted by material and by place, so
// that parts of the park behind the camera can be left out.
import { sin, cos, hyp } from './dmath.js';
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const unit = v => { const l = hyp(...v) || 1; return [v[0] / l, v[1] / l, v[2] / l]; };
const sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
/** How finely each material is cut into pieces (columns, rows over the park). Not named: one piece. */
export const CELLS = { concrete: [5, 3], granite: [2, 1], marks: [4, 2], art: [2, 1], steel: [3, 2], wood: [2, 1], grass: [2, 2], leaves: [3, 2], paint: [2, 2], skatelite: [3, 1] };

export class Vis {
  constructor() { this.parts = new Map(); }
  part(mat, x, z) {
    const c = CELLS[mat] || [1, 1], i = Math.max(0, Math.min(c[0] - 1, Math.floor((x + 56) / 112 * c[0]))), j = Math.max(0, Math.min(c[1] - 1, Math.floor((z + 41) / 82 * c[1]))), key = `${mat} ${i} ${j}`;
    let p = this.parts.get(key); if (!p) this.parts.set(key, p = { name: key, material: mat, pos: [], nor: [], uv: [], color: [], index: [] }); return p;
  }
  v(p, q, n, u, v, c) { const i = p.pos.length / 3; p.pos.push(q[0], q[1], q[2]); p.nor.push(n[0], n[1], n[2]); p.uv.push(u, v); p.color.push(...c.slice(0, 3).map(k => Math.max(0, Math.min(255, Math.round(k * 255)))), Math.round((c[3] ?? 1) * 255)); return i; }
  /** Four corners in a ring; seen from the side n points to. uv: four pairs. */
  quad(mat, q, n, uv, c, at) { const p = this.part(mat, ...(at || [q[0][0], q[0][2]])), i = q.map((a, k) => this.v(p, a, Array.isArray(n[0]) ? n[k] : n, uv[k][0], uv[k][1], Array.isArray(c[0]) ? c[k] : c)); const f = cross(sub(q[1], q[0]), sub(q[2], q[0])), m = Array.isArray(n[0]) ? n[0] : n; f[0] * m[0] + f[1] * m[1] + f[2] * m[2] > 0 ? p.index.push(i[0], i[1], i[2], i[0], i[2], i[3]) : p.index.push(i[0], i[2], i[1], i[0], i[3], i[2]); }
  /** A curved sheet: fn(u, v) gives a place; lifted off along its own normal, which looks the way `face` does. */
  sheet(mat, nu, nv, fn, { uv, c = [1, 1, 1], lift = 0, face, at }) {
    const p0 = fn(0.5, 0.5), p = this.part(mat, ...(at || [p0[0], p0[2]])), id = [], e = 1e-3;
    for (let j = 0; j <= nv; j++) for (let i = 0; i <= nu; i++) {
      const u = i / nu, v = j / nv, a = fn(u, v); let n = unit(cross(sub(fn(Math.min(1, u + e), v), fn(Math.max(0, u - e), v)), sub(fn(u, Math.min(1, v + e)), fn(u, Math.max(0, v - e))))); const f = typeof face === 'function' ? face(u, v) : face;
      if (n[0] * f[0] + n[1] * f[1] + n[2] * f[2] < 0) n = [-n[0], -n[1], -n[2]]; const t = uv(u, v); id.push(this.v(p, [a[0] + n[0] * lift, a[1] + n[1] * lift, a[2] + n[2] * lift], n, t[0], t[1], typeof c === 'function' ? c(u, v) : c));
    }
    const w = nu + 1, P = p.pos, N = p.nor, g = (A, i) => [A[i * 3], A[i * 3 + 1], A[i * 3 + 2]];
    for (let j = 0; j < nv; j++) for (let i = 0; i < nu; i++) { const a = id[j * w + i], b = id[j * w + i + 1], d = id[j * w + w + i + 1], h = id[j * w + w + i], m = cross(sub(g(P, d), g(P, a)), sub(g(P, h), g(P, b))), k = g(N, a), l = g(N, d); if (m[0] * (k[0] + l[0]) + m[1] * (k[1] + l[1]) + m[2] * (k[2] + l[2]) > 0) p.index.push(a, b, d, a, d, h); else p.index.push(a, d, b, a, h, d); }
  }
  /** A box: c the middle, s the size, three turned directions if wanted. */
  box(mat, c, s, col, yaw = 0, o = {}) {
    const X = o.X || [cos(yaw), 0, sin(yaw)], Z = o.Z || [-sin(yaw), 0, cos(yaw)], Y = o.Y || [0, 1, 0], at = (a, b, d) => [0, 1, 2].map(k => c[k] + X[k] * a * s[0] / 2 + Y[k] * b * s[1] / 2 + Z[k] * d * s[2] / 2), neg = v => v.map(k => -k), k = o.uv || 1, w = [c[0], c[2]];
    const f = (n, q, a, b) => this.quad(mat, q, n, [[0, 0], [a * k, 0], [a * k, b * k], [0, b * k]], col, w);
    f(Y, [at(-1, 1, -1), at(1, 1, -1), at(1, 1, 1), at(-1, 1, 1)], s[0], s[2]); if (!o.open) f(neg(Y), [at(-1, -1, -1), at(1, -1, -1), at(1, -1, 1), at(-1, -1, 1)], s[0], s[2]);
    f(Z, [at(-1, -1, 1), at(1, -1, 1), at(1, 1, 1), at(-1, 1, 1)], s[0], s[1]); f(neg(Z), [at(-1, -1, -1), at(1, -1, -1), at(1, 1, -1), at(-1, 1, -1)], s[0], s[1]);
    f(X, [at(1, -1, -1), at(1, -1, 1), at(1, 1, 1), at(1, 1, -1)], s[2], s[1]); f(neg(X), [at(-1, -1, -1), at(-1, -1, 1), at(-1, 1, 1), at(-1, 1, -1)], s[2], s[1]);
  }
  /** A bar between two points, square or many-sided. */
  bar(mat, a, b, r, sides, col) { this.tube(mat, [a, b], r, sides, col); }
  /** A tube along points, with round corners' normals and flat ends. r may be a list. */
  tube(mat, pts, r, sides, col, { closed = false, caps = true, square = false, uv = 1 } = {}) {
    const n = pts.length, p = this.part(mat, pts[n >> 1][0], pts[n >> 1][2]), R = i => Array.isArray(r) ? r[i] : r, rings = []; let ref = null, run = 0;
    for (let i = 0; i < n + (closed ? 1 : 0); i++) {
      const k = i % n, prev = pts[closed ? (k + n - 1) % n : Math.max(0, k - 1)], next = pts[closed ? (k + 1) % n : Math.min(n - 1, k + 1)], t = unit(sub(next, prev));
      if (!ref) { ref = Math.abs(t[1]) > 0.95 ? [1, 0, 0] : [0, 1, 0]; } let s = unit(cross(ref, t)); const w = unit(cross(t, s)); ref = w; if (i) run += hyp(...sub(pts[k], pts[(i - 1) % n]));
      // At a kink the ring leans over, so it must be a little wider to keep the tube's thickness.
      const d = unit(sub(pts[k], prev)), wide = i && i < n - 1 ? Math.min(1.5, 1 / Math.max(0.5, d[0] * t[0] + d[1] * t[1] + d[2] * t[2])) : 1;
      const ring = []; if (square) for (let j = 0; j < 4; j++) for (const h of [0, 1]) { const a = (j + h) * Math.PI / 2 + Math.PI / 4, m = (j + 0.5) * Math.PI / 2 + Math.PI / 4, x = cos(a) * 1.414, y = sin(a) * 1.414; ring.push(this.v(p, [0, 1, 2].map(q => pts[k][q] + (s[q] * x + w[q] * y * wide) * R(k)), [0, 1, 2].map(q => s[q] * cos(m) + w[q] * sin(m)), run * uv, j, col)); }
      else for (let j = 0; j <= sides; j++) { const a = j / sides * Math.PI * 2, x = cos(a), y = sin(a), m = [0, 1, 2].map(q => s[q] * x + w[q] * y); ring.push(this.v(p, [0, 1, 2].map(q => pts[k][q] + (s[q] * x + w[q] * y * wide) * R(k)), m, run * uv, j / sides, col)); }
      rings.push(ring);
    }
    for (let i = 0; i + 1 < rings.length; i++) for (let j = 0; j + 1 < rings[i].length; j += square ? 2 : 1) { const [a, b, c, d] = [rings[i][j], rings[i][j + 1], rings[i + 1][j + 1], rings[i + 1][j]]; p.index.push(a, c, b, a, d, c); }
    if (caps && !closed) for (const [k, s] of [[0, -1], [n - 1, 1]]) { const t = unit(sub(pts[Math.min(n - 1, k + 1)], pts[Math.max(0, k - 1)])).map(q => q * s), src = rings[k].filter((_, j) => square ? j % 2 === 0 : j < sides), o = src.map(i => this.v(p, p.pos.slice(i * 3, i * 3 + 3), t, 0, 0, col)); for (let j = 1; j + 1 < o.length; j++) s < 0 ? p.index.push(o[0], o[j], o[j + 1]) : p.index.push(o[0], o[j + 1], o[j]); }
  }
  chunks() { return [...this.parts.values()].filter(p => p.index.length).map(p => ({ ...p, pos: new Float32Array(p.pos), nor: new Float32Array(p.nor), uv: new Float32Array(p.uv), color: new Uint8Array(p.color), index: new Uint32Array(p.index) })); }
}
