// Collects every surface of the park as one skin. Points that meet become one point, and the
// builder always knows which edges are still open. Flat ground is made last: it fills whatever
// the ramps left open, so ramps and ground share the same points and nothing can crack.
import { CDT } from './cdt.js';
import { hyp } from './dmath.js';

const G = 2048, EK = 1048576; // weld grid per metre, edge key factor
export class Mesh {
  constructor() {
    this.ids = new Map(); this.P = []; // welded points: number -> x,y,z in a row
    this.vp = []; this.vn = []; this.vuv = []; this.vc = []; // corners: point, normal, uv, tint
    this.T = []; this.tm = []; this.tt = []; // triangles: 3 corners, material, tag
    this.open = new Map(); this.bad = []; this.mats = []; this.joints = []; this.seams = [];
  }
  mat(name) { let i = this.mats.indexOf(name); if (i < 0) i = this.mats.push(name) - 1; return i; }
  pid(x, y, z) {
    // The odd offsets keep round numbers away from the borders of the weld grid.
    const i = Math.floor(x * G + 0.3711) + 131072, j = Math.floor(y * G + 0.4177) + 32768, k = Math.floor(z * G + 0.3907) + 131072, key = (i * 262144 + k) * 65536 + j;
    let id = this.ids.get(key); if (id === undefined) { id = this.P.length / 3; this.ids.set(key, id); this.P.push(x, y, z); } return id;
  }
  p(id) { return [this.P[id * 3], this.P[id * 3 + 1], this.P[id * 3 + 2]]; }
  /** One corner. */
  v(pid, n, u, v, c) { const i = this.vp.push(pid) - 1; this.vn.push(n[0], n[1], n[2]); this.vuv.push(u, v); this.vc.push(c[0], c[1], c[2]); return i; }
  tri(a, b, c, mat, tag) {
    const A = this.vp[a], B = this.vp[b], C = this.vp[c]; if (A === B || B === C || C === A) return -1;
    const t = this.tm.length; this.T.push(a, b, c); this.tm.push(mat); this.tt.push(tag || null);
    this.edge(A, B, t); this.edge(B, C, t); this.edge(C, A, t); return t;
  }
  edge(a, b, t) {
    if (this.open.delete(b * EK + a)) return;
    const k = a * EK + b; if (this.open.has(k)) this.bad.push([this.p(a), this.p(b), this.tt[t], this.tt[this.open.get(k)]]); this.open.set(k, t);
  }
  /**
   * A curved sheet of (nu+1) x (nv+1) points. fn(i,j) gives {p, n, uv, c?}. Triangles face the same
   * way as the normals. Squares that have shrunk to a line or a point are left out.
   */
  sheet(nu, nv, fn, o) {
    const id = [], m = this.mat(o.mat), c0 = o.tint || [1, 1, 1];
    for (let j = 0; j <= nv; j++) for (let i = 0; i <= nu; i++) { const q = fn(i, j); id.push(this.v(this.pid(q.p[0], q.p[1], q.p[2]), q.n, q.uv[0], q.uv[1], q.c || c0)); }
    const w = nu + 1, P = this.P, vp = this.vp, vn = this.vn;
    const d2 = (a, b) => { a = vp[a] * 3; b = vp[b] * 3; const x = P[a] - P[b], y = P[a + 1] - P[b + 1], z = P[a + 2] - P[b + 2]; return x * x + y * y + z * z; };
    const side = (a, b, c) => { const A = vp[a] * 3, B = vp[b] * 3, C = vp[c] * 3, ux = P[B] - P[A], uy = P[B + 1] - P[A + 1], uz = P[B + 2] - P[A + 2], x = P[C] - P[A], y = P[C + 1] - P[A + 1], z = P[C + 2] - P[A + 2];
      return (uy * z - uz * y) * (vn[a * 3] + vn[b * 3] + vn[c * 3]) + (uz * x - ux * z) * (vn[a * 3 + 1] + vn[b * 3 + 1] + vn[c * 3 + 1]) + (ux * y - uy * x) * (vn[a * 3 + 2] + vn[b * 3 + 2] + vn[c * 3 + 2]); };
    let sum = 0; // one answer for the whole sheet
    for (let j = 0; j < nv; j++) for (let i = 0; i < nu; i++) { const a = id[j * w + i], b = id[j * w + i + 1], c = id[j * w + w + i + 1], d = id[j * w + w + i]; sum += side(a, b, c) + side(a, c, d); }
    const put = (a, b, c) => sum > 0 ? this.tri(a, b, c, m, o.tag) : this.tri(a, c, b, m, o.tag);
    for (let j = 0; j < nv; j++) for (let i = 0; i < nu; i++) {
      const a = id[j * w + i], b = id[j * w + i + 1], c = id[j * w + w + i + 1], d = id[j * w + w + i];
      if (d2(a, c) <= d2(b, d) + 1e-9) { put(a, b, c); put(a, c, d); } else { put(a, b, d); put(b, c, d); }
    }
    return id;
  }
  /** Splits an open edge at a point on it. Its triangle becomes two. */
  split(a, b, x, y, z) {
    const key = a * EK + b, t = this.open.get(key), m = this.pid(x, y, z); if (m === a || m === b) return m;
    const T = this.T, vp = this.vp, k = vp[T[t * 3]] === a && vp[T[t * 3 + 1]] === b ? 0 : vp[T[t * 3 + 1]] === a && vp[T[t * 3 + 2]] === b ? 1 : 2;
    const va = T[t * 3 + k], vb = T[t * 3 + (k + 1) % 3], vc = T[t * 3 + (k + 2) % 3], pa = this.p(a), pb = this.p(b);
    const f = hyp(x - pa[0], y - pa[1], z - pa[2]) / hyp(pb[0] - pa[0], pb[1] - pa[1], pb[2] - pa[2]), g = (arr, i, s) => arr[va * s + i] * (1 - f) + arr[vb * s + i] * f;
    let n = [g(this.vn, 0, 3), g(this.vn, 1, 3), g(this.vn, 2, 3)]; const l = hyp(...n); n = n.map(q => q / l);
    const vm = this.v(m, n, g(this.vuv, 0, 2), g(this.vuv, 1, 2), [g(this.vc, 0, 3), g(this.vc, 1, 3), g(this.vc, 2, 3)]);
    T[t * 3] = va; T[t * 3 + 1] = vm; T[t * 3 + 2] = vc;
    const t2 = this.tm.length; T.push(vm, vb, vc); this.tm.push(this.tm[t]); this.tt.push(this.tt[t]);
    this.open.delete(key); this.open.set(a * EK + m, t); this.open.set(m * EK + b, t2);
    const bc = b * EK + vp[vc]; if (this.open.get(bc) === t) this.open.set(bc, t2);
    return m;
  }
  /** The open edges for which `want(a,b)` holds, each turned round: that is how the filling must run. */
  gaps(want) { const out = []; for (const k of this.open.keys()) { const a = Math.floor(k / EK), b = k % EK; if (want(a, b)) out.push([b, a]); } return out; }

  /**
   * Fills the inside of a set of directed edges (inside is on the side where a face looking along `n` runs
   * anticlockwise). o: {uv(pid)->[u,v] flat coordinates, n(x,y,z)->normal, extra: [[u,v,x,y,z]], cuts: [[a,b]] pids,
   * tex(p)->[s,t], slab(x,y,z,i)->{mat,tint} for each part between cuts, mat, tint, tag}
   */
  fill(edges, o) {
    const at = new Map(), list = []; let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
    const add = (pid, u, v) => { list.push([u, v, pid]); x0 = Math.min(x0, u); x1 = Math.max(x1, u); y0 = Math.min(y0, v); y1 = Math.max(y1, v); };
    for (const e of [...edges, ...(o.cuts || [])]) for (const q of e) if (!at.has(q)) { at.set(q, -1); const [u, v] = o.uv(q); add(q, u, v); }
    for (const e of o.extra || []) add(this.pid(e[2], e[3], e[4]), e[0], e[1]);
    const C = new CDT(x0, y0, x1, y1), back = [-1, -1, -1];
    for (const [u, v, pid] of list) { const i = C.add(u, v); at.set(pid, i); back.push(pid); }
    const barrier = new Set(), wall = new Set(), hard = new Set();
    for (const [a, b] of edges) { const i = at.get(a), j = at.get(b); C.force(i, j, () => { throw new Error(`fill ${o.tag}: a point lies on edge ${this.p(a)} - ${this.p(b)}`); }); barrier.add(i * EK + j); wall.add(j * EK + i); }
    for (const [a, b] of o.cuts || []) { let i = at.get(a); const j = at.get(b); const mark = (p, q) => { hard.add(p * EK + q); hard.add(q * EK + p); }; let last = i; C.force(i, j, (p, m) => { mark(p, m); last = m; }); mark(last, j); if (last !== i) hard.add(i * EK + j); }
    const n = C.V.length / 3, comp = new Int32Array(n).fill(-1), seen = new Uint8Array(n); let comps = 0; const seeds = [];
    for (let t = 0; t < n; t++) for (let k = 0; k < 3; k++) if (barrier.has(C.V[t * 3 + k] * EK + C.V[t * 3 + (k + 1) % 3])) { if (!seen[t]) { seen[t] = 1; seeds.push(t); } }
    while (seeds.length) {
      const s = seeds.pop(); if (comp[s] >= 0) continue; const c = comps++, st = [s]; comp[s] = c;
      while (st.length) {
        const t = st.pop();
        for (let k = 0; k < 3; k++) {
          const a = C.V[t * 3 + (k + 1) % 3], b = C.V[t * 3 + (k + 2) % 3], q = C.N[t * 3 + k], key = a * EK + b;
          if (a < 3) throw new Error(`fill ${o.tag}: leaks out`);
          if (barrier.has(key)) continue;
          if (wall.has(key)) { const p = this.p(back[a]); throw new Error(`fill ${o.tag}: leaks through ${p} - ${this.p(back[b])}`); }
          if (hard.has(key)) { if (comp[q] < 0) seeds.push(q); continue; }
          if (comp[q] < 0) { comp[q] = c; st.push(q); }
        }
      }
    }
    const made = new Map(), out = [], kind = [], plain = { mat: o.mat, tint: o.tint || [1, 1, 1] };
    for (let t = 0; t < n; t++) if (comp[t] >= 0 && !kind[comp[t]]) {
      const [a, b, c] = [0, 1, 2].map(k => this.p(back[C.V[t * 3 + k]])), q = o.slab ? o.slab((a[0] + b[0] + c[0]) / 3, (a[1] + b[1] + c[1]) / 3, (a[2] + b[2] + c[2]) / 3, comp[t]) : plain;
      kind[comp[t]] = { mat: this.mat(q.mat || o.mat), tint: q.tint || plain.tint };
    }
    const corner = (i, c) => { const k = i * 8192 + c; let v = made.get(k); if (v === undefined) { const pid = back[i], p = this.p(pid), uv = o.tex(p); v = this.v(pid, o.n(p[0], p[1], p[2]), uv[0], uv[1], kind[c].tint); made.set(k, v); } return v; };
    for (let t = 0; t < n; t++) if (comp[t] >= 0) out.push(this.tri(corner(C.V[t * 3], comp[t]), corner(C.V[t * 3 + 1], comp[t]), corner(C.V[t * 3 + 2], comp[t]), kind[comp[t]].mat, o.tag));
    // Saw cuts are the forced lines that have ground on both sides.
    if (o.joints) for (let t = 0; t < n; t++) if (comp[t] >= 0) for (let k = 0; k < 3; k++) { const a = C.V[t * 3 + (k + 1) % 3], b = C.V[t * 3 + (k + 2) % 3], q = C.N[t * 3 + k]; if (a < b && hard.has(a * EK + b) && comp[q] >= 0) this.joints.push([back[a], back[b]]); }
    return { tris: out, comps };
  }
}
