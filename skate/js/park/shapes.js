// The building blocks of the park: ramps swept along a curve, blocks made of side-by-side
// lanes, bowls dug into the ground, a pipe, ledges, rails. They all add to one skin (mesh.js)
// and write down the edges that can be ground on.
import { Mesh } from './mesh.js';
import { Path, STEP, quarterRun, rounded } from './curves.js';
import { sin, cos, acos, hyp, noise } from './dmath.js';

const EK = 1048576, E = 1e-4;
const norm = v => { const l = hyp(v[0], v[1], v[2]); return l > 1e-12 ? [v[0] / l, v[1] / l, v[2] / l] : null; };
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const mix = (a, b, t) => a + (b - a) * t;
export const COPING = 0.03, PROUD = 0.014; // pipe radius, and how far it stands out of deck and ramp

export class Kit {
  constructor() { this.M = new Mesh(); this.edges = []; this.tubes = []; this.copings = []; this.posts = []; this.skins = []; }

  // ---- edges -------------------------------------------------------------------------------
  /** pts: [{p, up, out}]. Long straight gaps are filled in so points are never over 0.45 m apart. */
  edge(type, name, pts, o = {}) {
    const P = [], U = [], O = [], n = pts.length;
    for (let i = 0; i < n; i++) {
      const a = pts[i], b = pts[i + 1]; P.push(a.p); U.push(a.up || [0, 1, 0]); O.push(a.out);
      if (!b) break;
      const l = hyp(b.p[0] - a.p[0], b.p[1] - a.p[1], b.p[2] - a.p[2]), k = Math.ceil(l / 0.45 - 1e-6);
      for (let j = 1; j < k; j++) { const t = j / k, m = (u, v) => norm([mix(u[0], v[0], t), mix(u[1], v[1], t), mix(u[2], v[2], t)]); P.push([mix(a.p[0], b.p[0], t), mix(a.p[1], b.p[1], t), mix(a.p[2], b.p[2], t)]); U.push(m(a.up || [0, 1, 0], b.up || [0, 1, 0])); O.push(m(a.out, b.out)); }
    }
    const e = { id: this.edges.length, name, type, pts: P, closed: !!o.closed, r: o.r || 0, up: U, out: O, mat: o.mat || 'concrete' };
    if (o.square) e.square = true;
    if (e.closed) { const a = P[0], b = P[P.length - 1]; if (hyp(a[0] - b[0], a[1] - b[1], a[2] - b[2]) < 1e-6) { P.pop(); U.pop(); O.pop(); } }
    this.edges.push(e); return e;
  }
  /** Steel pipe along the top of a ramp. lip: [{p (the corner), out:[x,z] towards the ramp, th: steepness there}] */
  coping(name, lip, o = {}) {
    const r = o.r || COPING, k = r - (o.proud || PROUD);
    const pts = lip.map(q => { const a = -k * sin(q.th) / (1 + cos(q.th)); return { p: [q.p[0] + q.out[0] * a, q.p[1] - k, q.p[2] + q.out[1] * a], up: [0, 1, 0], out: [q.out[0], 0, q.out[1]] }; });
    // Where the height changes the lip drifts away from the ramp's own direction, so take 'out' square to the pipe itself.
    const m = pts.length, ring = !!o.closed, gap = ring && hyp(pts[0].p[0] - pts[m - 1].p[0], pts[0].p[2] - pts[m - 1].p[2]) < 1e-6 ? 1 : 0; // a ring may name its first point twice
    pts.forEach((q, i) => {
      const a = pts[i ? i - 1 : ring ? m - 1 - gap : 0].p, b = pts[i < m - 1 ? i + 1 : ring ? gap : m - 1].p, x = b[0] - a[0], z = b[2] - a[2], l = hyp(x, z); if (l < 1e-6) return;
      const k = z * q.out[0] - x * q.out[2]; if (Math.abs(k) / l > 0.9) q.out = [z / l * Math.sign(k), 0, -x / l * Math.sign(k)];
    });
    const e = this.edge('coping', name, pts, { r, closed: o.closed, mat: o.mat || 'steel' });
    if (!o.hidden) this.copings.push({ pts, r, closed: !!o.closed });
    return e;
  }

  // ---- surfaces ----------------------------------------------------------------------------
  /** A sheet from a formula F(u,v)->[x,y,z]; normals are the formula's own slope. `face(u,v)` says roughly which way is out. */
  surf(us, vs, F, o) {
    const u0 = us[0], u1 = us[us.length - 1], v0 = vs[0], v1 = vs[vs.length - 1], sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
    const nrm = (u, v) => {
      for (const nudge of [0, 0.02, 0.1]) {
        const vv = mix(v, (v0 + v1) / 2, nudge), a = Math.max(u0, u - E), b = Math.min(u1, u + E), c = Math.max(v0, vv - E), d = Math.min(v1, vv + E);
        const n0 = cross(sub(F(o.wrap ? u + E : b, vv), F(o.wrap ? u - E : a, vv)), sub(F(u, d), F(u, c)));
        if (hyp(...n0) > 1e-13) { const n = norm(n0), f = o.face(u, vv); return n[0] * f[0] + n[1] * f[1] + n[2] * f[2] < 0 ? [-n[0], -n[1], -n[2]] : n; }
      }
      return norm(o.face(u, v));
    };
    const tex = o.tex || ((u, v) => [u, v]);
    return this.M.sheet(us.length - 1, vs.length - 1, (i, j) => ({ p: F(us[i], vs[j]), n: nrm(us[i], vs[j]), uv: tex(us[i], vs[j]) }), o);
  }
  /** Points between two points, never further apart than max. Leaves out the last one. */
  seg(a, b, max = 0.8) { const n = Math.max(1, Math.ceil(hyp(b[0] - a[0], b[1] - a[1], b[2] - a[2]) / max - 1e-6)), out = []; for (let i = 0; i < n; i++) out.push([mix(a[0], b[0], i / n), mix(a[1], b[1], i / n), mix(a[2], b[2], i / n)]); return out; }
  /** A flat face with the given corners (point numbers, in a ring) looking along n. */
  face(ids, n, o) {
    const flatUp = Math.abs(n[1]) > 0.9, u = flatUp ? [0, 0, n[1]] : norm(cross([0, 1, 0], n)), w = flatUp ? [1, 0, 0] : cross(n, u);
    const uv = p => [p[0] * u[0] + p[1] * u[1] + p[2] * u[2], p[0] * w[0] + p[1] * w[1] + p[2] * w[2]];
    ids = ids.filter((q, i) => q !== ids[(i + 1) % ids.length]); if (ids.length < 3) return;
    const c = ids.map(q => uv(this.M.p(q))); let area = 0; c.forEach((q, i) => { const r = c[(i + 1) % c.length]; area += q[0] * r[1] - q[1] * r[0]; });
    if (area < 0) { ids = [...ids].reverse(); c.reverse(); }
    const edges = ids.map((q, i) => [q, ids[(i + 1) % ids.length]]), extra = [], g = o.grid || 0;
    if (g) { // a few points inside, for the shade
      const lo = [Math.min(...c.map(q => q[0])), Math.min(...c.map(q => q[1]))], hi = [Math.max(...c.map(q => q[0])), Math.max(...c.map(q => q[1]))], p0 = this.M.p(ids[0]), d0 = p0[0] * n[0] + p0[1] * n[1] + p0[2] * n[2];
      for (let a = lo[0] + g / 2; a < hi[0]; a += g) for (let b = lo[1] + g / 2; b < hi[1]; b += g) if (c.every((q, i) => dist(a, b, q, c[(i + 1) % c.length]) > g * 0.35)) extra.push([a, b, u[0] * a + w[0] * b + n[0] * d0, u[1] * a + w[1] * b + n[1] * d0, u[2] * a + w[2] * b + n[2] * d0]);
    }
    return this.M.fill(edges, { uv: q => uv(this.M.p(q)), n: () => n, tex: p => { const q = uv(p); return flatUp ? [p[0], p[2]] : [q[0], q[1]]; }, extra, ...o });
  }

  // ---- lanes ---------------------------------------------------------------------------------
  /**
   * Side by side strips, each with its own profile, all running the same way. The walls between two
   * strips are filled in exactly. at: where a=0, b=0 is; yaw: turns the a direction from +X to +Z.
   * lanes: [{b0, b1, p: Profile, mat, tint, name}]. Profiles all start and end at the same places.
   * out: the profile of what the block stands on, if that is not flat ground.
   */
  lanes({ at, yaw = 0, lanes, mat = 'concrete', tint = [1, 1, 1], wall = {}, tag, out = null }) {
    const A = [cos(yaw), sin(yaw)], B = [-A[1], A[0]], M = this.M, w = (a, b, y) => [at[0] + A[0] * a + B[0] * b, y, at[1] + A[1] * a + B[1] * b];
    const last = p => { const q = p.parts[p.parts.length - 1].pts; return q[q.length - 1]; }, first = p => p.parts[0].pts[0];
    const s = first(lanes[0].p), e = last(lanes[0].p);
    const ground = out ? out.parts : [{ pts: [[s[0], s[1], 0, 1], [e[0], e[1], 0, 1]], skip: true }]; // what lies beside the block
    const all = [{ parts: ground.map(q => ({ ...q, pts: [...q.pts] })) }, ...lanes.map(l => ({ ...l, parts: l.p.parts.map(q => ({ ...q, pts: [...q.pts] })) })), { parts: ground.map(q => ({ ...q, pts: [...q.pts] })) }];
    // (Only pieces whose boxes touch are looked at.)
    const box = q => { if (q.n === q.pts.length) return q.box; const b = [1e9, 1e9, -1e9, -1e9]; for (const c of q.pts) { b[0] = Math.min(b[0], c[0]); b[1] = Math.min(b[1], c[1]); b[2] = Math.max(b[2], c[0]); b[3] = Math.max(b[3], c[1]); } q.n = q.pts.length; return q.box = b; }, touch = (p, q) => { const a = box(p), b = box(q); return a[0] < b[2] + 1e-4 && b[0] < a[2] + 1e-4 && a[1] < b[3] + 1e-4 && b[1] < a[3] + 1e-4; };
    // Give neighbours the same points wherever their straight pieces lie on each other.
    for (let again = true, guard = 0; again && guard < 500; guard++) {
      again = false;
      for (let i = 0; i + 1 < all.length; i++) for (const [X, Y] of [[all[i], all[i + 1]], [all[i + 1], all[i]]]) for (const part of X.parts) for (let k = 0; k + 1 < part.pts.length; k++) {
        const a = part.pts[k], b = part.pts[k + 1], l = hyp(b[0] - a[0], b[1] - a[1]); if (Math.abs(a[2] - b[2]) + Math.abs(a[3] - b[3]) > 1e-9) continue;
        let best = null;
        for (const q of Y.parts) if (touch(part, q)) for (const c of q.pts) { const t = ((c[0] - a[0]) * (b[0] - a[0]) + (c[1] - a[1]) * (b[1] - a[1])) / l, d = Math.abs((c[0] - a[0]) * (b[1] - a[1]) - (c[1] - a[1]) * (b[0] - a[0])) / l; if (d < 1e-6 && t > 1e-5 && t < l - 1e-5 && (!best || t < best.t)) best = { t, c }; }
        if (best) { part.pts.splice(k + 1, 0, [best.c[0], best.c[1], a[2], a[3]]); again = true; }
      }
    }
    // Where two profiles cross, both get a point there.
    for (let i = 0; i + 1 < all.length; i++) for (const P of all[i].parts) for (let k = 0; k + 1 < P.pts.length; k++) for (const Q of all[i + 1].parts) if (touch(P, Q)) for (let j = 0; j + 1 < Q.pts.length; j++) {
      const a = P.pts[k], b = P.pts[k + 1], c = Q.pts[j], d = Q.pts[j + 1], den = (b[0] - a[0]) * (d[1] - c[1]) - (b[1] - a[1]) * (d[0] - c[0]); if (Math.abs(den) < 1e-9) continue;
      const t = ((c[0] - a[0]) * (d[1] - c[1]) - (c[1] - a[1]) * (d[0] - c[0])) / den, u = ((c[0] - a[0]) * (b[1] - a[1]) - (c[1] - a[1]) * (b[0] - a[0])) / den, la = hyp(b[0] - a[0], b[1] - a[1]), lc = hyp(d[0] - c[0], d[1] - c[1]);
      if (t * la < 1e-5 || (1 - t) * la < 1e-5 || u * lc < 1e-5 || (1 - u) * lc < 1e-5) continue;
      const p = [mix(a[0], b[0], t), mix(a[1], b[1], t)], n = (e, f, w) => { const v = norm([mix(e[2], f[2], w), mix(e[3], f[3], w), 0]); return [v[0], v[1]]; };
      P.pts.splice(k + 1, 0, [...p, ...n(a, b, t)]); Q.pts.splice(j + 1, 0, [...p, ...n(c, d, u)]);
    }
    // The tops.
    for (const l of all.slice(1, -1)) {
      const nb = Math.max(1, Math.ceil((l.b1 - l.b0) / (l.fine || 0.9) - 1e-6)); let run = 0;
      for (const part of l.parts) {
        const len = [run]; for (let i = 1; i < part.pts.length; i++) len.push(run += hyp(part.pts[i][0] - part.pts[i - 1][0], part.pts[i][1] - part.pts[i - 1][1]));
        if (part.skip) continue;
        M.sheet(nb, part.pts.length - 1, (i, j) => { const q = part.pts[j], b = mix(l.b0, l.b1, i / nb); return { p: w(q[0], b, q[1]), n: [A[0] * q[2], q[3], A[1] * q[2]], uv: [part.flat ? (at[0] + b) : b, len[j]] }; }, { mat: part.mat || l.mat || mat, tint: part.tint || l.tint || tint, tag: tag || l.name });
      }
      // Edges to grind along the lane, both sides.
      let line = [];
      const flush = () => {
        if (line.length > 1) for (const [b, k] of [[l.b0, -1], [l.b1, 1]]) if (!l.only || l.only === k) this.edge(l.type || 'ledge', l.name || 'Ledge', line.map(q => ({ p: w(q[0], b, q[1]), up: [A[0] * q[2], q[3], A[1] * q[2]], out: [B[0] * k, 0, B[1] * k] })), { mat: l.emat });
        line = [];
      };
      for (const part of l.parts) { if (!part.grind) { flush(); continue; } for (const q of part.pts) { const z = line[line.length - 1]; if (z && hyp(z[0] - q[0], z[1] - q[1]) < 1e-6) { const n = norm([z[2] + q[2], z[3] + q[3], 0]); z[2] = n[0]; z[3] = n[1]; } else line.push([...q]); } }
      flush();
    }
    // The walls between.
    const flatten = l => { const out = []; for (const q of l.parts) for (const c of q.pts) { const z = out[out.length - 1]; if (!z || hyp(z[0] - c[0], z[1] - c[1]) > 1e-6) out.push(c); } return out; };
    for (let i = 0; i + 1 < all.length; i++) {
      const X = flatten(all[i]), Y = flatten(all[i + 1]), b = i === 0 ? all[1].b0 : all[i].b1; let x = 0, y = 0;
      while (x < X.length - 1 && y < Y.length - 1) {
        let hit = null; // the next point they share
        for (let p = x + 1; p < X.length && !hit; p++) for (let q = y + 1; q < Y.length; q++) if (hyp(X[p][0] - Y[q][0], X[p][1] - Y[q][1]) < 1e-5) { hit = [p, q]; break; }
        if (!hit) throw new Error(`lanes ${tag}: strips ${i - 1} and ${i} do not end together`);
        if (hit[0] - x > 1 || hit[1] - y > 1) {
          const loop = [...X.slice(x, hit[0] + 1), ...Y.slice(y + 1, hit[1]).reverse()]; let area = 0;
          loop.forEach((c, k) => { const d = loop[(k + 1) % loop.length]; area += c[0] * d[1] - c[1] * d[0]; });
          if (Math.abs(area) < 2e-3) { [x, y] = hit; continue; } // the same line with other points on it
          const k = area < 0 ? 1 : -1, high = all[area < 0 ? i : i + 1]; // the wall belongs to the higher strip and looks at the lower one
          this.face(loop.map(c => M.pid(...w(c[0], b, c[1]))), [B[0] * k, 0, B[1] * k], { mat: high.wall?.mat || wall.mat || mat, tint: high.wall?.tint || wall.tint || high.tint || tint, tag: tag || high.name, grid: 0.9 });
        }
        [x, y] = hit;
      }
    }
    return { w, A, B };
  }
  /** Coping or a steel corner across lanes: at the place (a, y) from b0 to b1. dir: +1 if the ramp lies towards +a. */
  lip(name, { at, yaw = 0 }, a, y, b0, b1, dir, th, o = {}) {
    const A = [cos(yaw), sin(yaw)], B = [-A[1], A[0]], w = b => [at[0] + A[0] * a + B[0] * b, y, at[1] + A[1] * a + B[1] * b], n = Math.ceil((b1 - b0) / 0.45), out = [A[0] * dir, A[1] * dir], lip = [];
    for (let i = 0; i <= n; i++) lip.push({ p: w(mix(b0, b1, i / n)), out, th });
    return o.sharp ? this.edge(o.type || 'ledge', name, lip.map(q => ({ p: q.p, out: [out[0], 0, out[1]] })), o) : this.coping(name, lip, o);
  }

  /** Remembers a straight quarter pipe made of lanes, so that marks can be drawn on it. a: its foot, dir: which way it rises. */
  quarterSkin(name, { at, yaw = 0 }, a, dir, r, h, b0, b1, mat) {
    const A = [cos(yaw), sin(yaw)], B = [-A[1], A[0]], th = h >= r ? Math.PI / 2 : acos(1 - h / r), vert = Math.max(0, h - r);
    this.skins.push({ name, mat, len: b1 - b0, closed: false, depth: () => th * r + vert, F: (s, d) => { const q = d < vert ? [quarterRun(r, h), h - d] : (t => [r * sin(t), r * (1 - cos(t))])(Math.max(0, th - (d - vert) / r)), x = a + dir * q[0], b = b0 + s; return [at[0] + A[0] * x + B[0] * b, q[1], at[1] + A[1] * x + B[1] * b]; } });
  }

  // ---- ramps along a curve -------------------------------------------------------------------
  /**
   * A quarter pipe whose foot follows `path`. side: +1 if it rises towards the curve's n side, else -1.
   * H(s), R(s): height and radius along the curve. deck: how far back the platform goes (number or
   * function), or 0 to leave the top open for a flat fill. k0,k1: slanted ends that meet another ramp in a corner.
   */
  sweep({ path, side = 1, H, R, deck = 0, k0 = 0, k1 = 0, cap0 = true, cap1 = true, name, mat = 'concrete', tint = [1, 1, 1], deckTint = tint, coping = true, fine = 0.8, up = 0 }) {
    const M = this.M, us = path.samples(fine), h = typeof H === 'function' ? H : () => H, r = typeof R === 'function' ? R : () => R; if (path.closed) us.push(path.len);
    const q0 = path.prims[0], q1 = path.prims[path.prims.length - 1];
    const place = (s, d, y) => {
      const c = path.at(path.closed ? s : Math.max(0, Math.min(path.len, s))); let k = 0;
      if (k0 && s <= q0.len) k += k0 * (1 - s / q0.len); if (k1 && s >= q1.s0) k += k1 * (s - q1.s0) / q1.len;
      return [c.p[0] + (c.n[0] * side + c.t[0] * k) * d, y + up, c.p[1] + (c.n[1] * side + c.t[1] * k) * d];
    };
    const th = s => h(s) >= r(s) ? Math.PI / 2 : acos(1 - h(s) / r(s)), big = Math.max(...us.map(th)), rows = Math.ceil(big / STEP);
    const F = (s, v) => { const t = th(s) * v; return place(s, r(s) * sin(t), r(s) * (1 - cos(t))); };
    const vs = []; for (let i = 0; i <= rows; i++) vs.push(i / rows);
    const back = s => { const c = path.at(s); return [-c.n[0] * side, 0, -c.n[1] * side]; }, wrap = path.closed;
    const ids = [this.surf(us, vs, F, { face: s => { const b = back(s); return [b[0], 0.2, b[2]]; }, mat, tint, tag: name, wrap, tex: (s, v) => [s, v * th(s) * r(s)] })];
    const run = s => quarterRun(r(s), h(s)), n = us.length, ends = [[], []];
    const keep = (list, nv) => { for (let j = 0; j <= nv; j++) { ends[0].push(M.vp[list[j * n]]); ends[1].push(M.vp[list[j * n + n - 1]]); } };
    keep(ids[0], rows);
    if (us.some(s => h(s) > r(s) + 1e-6)) keep(this.surf(us, [0, 1, 2], (s, v) => place(s, run(s), mix(Math.min(h(s), r(s)), h(s), v / 2)), { face: back, mat, tint, tag: name, wrap, tex: (s, v) => [s, r(s) * Math.PI / 2 + v / 2 * (h(s) - r(s))] }), 2);
    if (deck) {
      const D = typeof deck === 'function' ? deck : () => deck, nd = 3;
      keep(this.surf(us, [0, 1, 2, 3], (s, v) => place(s, mix(run(s), D(s), v / nd), h(s)), { face: () => [0, 1, 0], mat, tint: deckTint, tag: name, wrap, tex: (s, v) => [s, mix(run(s), D(s), v / nd)] }), nd);
      const nb = Math.max(1, Math.ceil(Math.max(...us.map(h)) / 0.8)), bv = []; for (let i = 0; i <= nb; i++) bv.push(i);
      keep(this.surf(us, bv, (s, v) => place(s, D(s), h(s) * (1 - v / nb)), { face: s => { const b = back(s); return [-b[0], 0, -b[2]]; }, mat, tint, tag: name, wrap, tex: (s, v) => [s, h(s) * (1 - v / nb)] }), nb);
      if (!path.closed) [cap0 && 0, cap1 && path.len].forEach((s, e) => {
        if (s === false) return; const c = path.at(s), k = e ? 1 : -1, foot = this.seg(place(s, D(s), 0), place(s, 0, 0)).slice(1).map(p => M.pid(...p));
        this.face([...ends[e], ...foot], [c.t[0] * k, 0, c.t[1] * k], { mat, tint, tag: name, grid: 0.8 });
      });
    }
    let edge = null;
    if (coping) { const lip = us.filter(s => coping === true || coping(s)).map(s => { const c = path.at(s); return { p: place(s, run(s), h(s)), out: [-c.n[0] * side, -c.n[1] * side], th: th(s) }; }); edge = this.coping(name, lip, { closed: path.closed }); }
    this.skins.push({ name, mat, len: path.len, closed: path.closed, depth: s => th(s) * r(s) + Math.max(0, h(s) - r(s)), F: (s, d) => { const vert = Math.max(0, h(s) - r(s)); return d < vert ? place(s, run(s), h(s) - d) : F(s, 1 - (d - vert) / (th(s) * r(s))); } });
    return { us, F, place, run, h, r, th, ids: ids[0], edge, ends };
  }
  /**
   * The same, but with any profile (drawn from the foot, a = distance in from the path), the same all along.
   * Sharp corners between pieces of the profile stay sharp.
   */
  sweepProfile({ path, side = 1, prof, k0 = 0, k1 = 0, name, mat = 'concrete', tint = [1, 1, 1], fine = 0.8, up = 0 }) {
    const M = this.M, us = path.samples(fine), wrap = path.closed, q0 = path.prims[0], q1 = path.prims[path.prims.length - 1]; if (wrap) us.push(path.len);
    const place = (s, d, y) => { const c = path.at(wrap ? s : Math.min(path.len, s)); let k = 0; if (k0 && s <= q0.len) k += k0 * (1 - s / q0.len); if (k1 && s >= q1.s0) k += k1 * (s - q1.s0) / q1.len; return [c.p[0] + (c.n[0] * side + c.t[0] * k) * d, y + up, c.p[1] + (c.n[1] * side + c.t[1] * k) * d]; };
    let run = 0; const ends = [[], []], n = us.length; let top = null;
    for (const part of prof.parts) {
      const len = [run]; for (let i = 1; i < part.pts.length; i++) len.push(run += hyp(part.pts[i][0] - part.pts[i - 1][0], part.pts[i][1] - part.pts[i - 1][1]));
      if (part.skip) continue;
      const ids = M.sheet(n - 1, part.pts.length - 1, (i, j) => { const q = part.pts[j], c = path.at(us[i]); return { p: place(us[i], q[0], q[1]), n: [c.n[0] * side * q[2], q[3], c.n[1] * side * q[2]], uv: [us[i], len[j]] }; }, { mat: part.mat || mat, tint: part.tint || tint, tag: name });
      for (let j = 0; j < part.pts.length; j++) { ends[0].push(M.vp[ids[j * n]]); ends[1].push(M.vp[ids[j * n + n - 1]]); }
      top = part.pts[part.pts.length - 1];
    }
    const lip = us.map(s => { const c = path.at(s); return { p: place(s, top[0], top[1]), out: [-c.n[0] * side, 0, -c.n[1] * side] }; });
    return { us, place, ends, lip, th: prof.h };
  }

  // ---- bowls -----------------------------------------------------------------------------------
  /**
   * A bowl dug into the ground at height `top`. rim: closed curve; floor(x,z): height of the bottom;
   * R(x,z): radius of the walls. rowsAt: extra points on the floor.
   */
  bowl({ rim, top = 0, floor, R, name, mat = 'concrete', tint, floorTint = tint, extra = [], fine = 0.7, tile = 0, edgeFrom = 0.6, edgeOpts = {} }) {
    const M = this.M, us = rim.samples(fine), mid = rim.at(0), poly = rim.points(1); us.push(rim.len);
    const side = inside([mid.p[0] + mid.n[0] * 0.05, mid.p[1] + mid.n[1] * 0.05], poly) ? 1 : -1;
    const at = s => { const c = rim.at(s), D = Math.max(0, top - floor(c.p[0], c.p[1])), r = R(c.p[0], c.p[1]); return { c, D, r, th: D >= r ? Math.PI / 2 : acos(1 - D / r), run: quarterRun(r, D) }; };
    const put = (c, d, g) => { const x = c.p[0] + c.n[0] * side * d, z = c.p[1] + c.n[1] * side * d; return [x, floor(x, z) + g, z]; };
    const F = (s, v) => { const q = at(s), t = q.th * (1 - v); return put(q.c, q.run - q.r * sin(t), q.r * (1 - cos(t))); };
    const big = Math.max(...us.map(s => at(s).th)), rows = Math.ceil(big / STEP), vs = []; for (let i = 0; i <= rows; i++) vs.push(i / rows);
    // Which way the wall looks if the floor were level. (A fixed direction goes wrong where the floor climbs steeply, as in the waterfall.)
    const face = (s, v) => { const q = at(s), t = q.th * (1 - v), c = q.c; return [c.n[0] * side * sin(t), cos(t) + 0.02, c.n[1] * side * sin(t)]; };
    if (us.some(s => at(s).D > at(s).r + 1e-6)) this.surf(us, [0, 1, 2, 3], (s, v) => { const q = at(s), g = Math.max(q.D, q.r); return put(q.c, 0, mix(q.D, Math.min(q.D, q.r), v / 3)); }, { face: s => { const c = rim.at(s); return [c.n[0] * side, 0, c.n[1] * side]; }, mat: tile ? 'tile' : mat, tint: tile ? [1, 1, 1] : tint, tag: name, wrap: true, tex: (s, v) => [s, mix(at(s).D, Math.min(at(s).D, at(s).r), v / 3)] });
    const ids = this.surf(us, vs, F, { face, mat, tint, tag: name, wrap: true, tex: (s, v) => [s, at(s).r * at(s).th * (1 - v)] });
    // The floor: whatever lies inside the lowest row, laid over the floor formula.
    const n = us.length; let ring = []; for (let i = 0; i < n - 1; i++) ring.push(M.vp[ids[rows * n + i]]);
    ring = ring.filter((q, i) => q !== ring[(i + ring.length - 1) % ring.length]);
    const flat = ring.map(q => { const p = M.p(q); return [p[2], p[0]]; }); let area = 0; flat.forEach((q, i) => { const r = flat[(i + 1) % flat.length]; area += q[0] * r[1] - q[1] * r[0]; });
    if (area < 0) { ring.reverse(); flat.reverse(); }
    const near = grid(flat.map((q, i) => [q, flat[(i + 1) % flat.length]]), 1), pts = extra.filter(([x, z]) => near(z, x, 0.16) && inside([z, x], flat)).map(([x, z]) => [z, x, x, floor(x, z), z]);
    const nf = (x, y, z) => norm([-(floor(x + E, z) - floor(x - E, z)) / (2 * E), 1, -(floor(x, z + E) - floor(x, z - E)) / (2 * E)]);
    M.fill(ring.map((q, i) => [q, ring[(i + 1) % ring.length]]), { uv: q => { const p = M.p(q); return [p[2], p[0]]; }, n: nf, tex: p => [p[0], p[2]], extra: pts, mat, tint: floorTint, tag: name });
    // Coping where it is deep enough; one piece all round, or the part that is.
    const deep = us.slice(0, -1).map(s => at(s).D >= edgeFrom), all = deep.every(Boolean); let lip = [];
    const one = s => { const q = at(s); return { p: [q.c.p[0], top, q.c.p[1]], out: [q.c.n[0] * side, q.c.n[1] * side], th: q.th }; };
    if (all) lip = us.slice(0, -1).map(one); else { const m = deep.length, i0 = deep.findIndex((d, i) => d && !deep[(i + m - 1) % m]); for (let i = 0; i < m && deep[(i0 + i) % m]; i++) lip.push(one(us[(i0 + i) % m])); }
    const e = this.coping(name, all ? [...lip, lip[0]] : lip, { closed: all, ...edgeOpts });
    this.skins.push({ name, mat, len: rim.len, closed: true, depth: s => { const q = at(s); return q.D < 0.5 ? 0 : q.th * q.r + Math.max(0, q.D - q.r); }, F: (s, d) => { const q = at(s), vert = Math.max(0, q.D - q.r); return d < vert ? put(q.c, 0, q.D - d) : F(s, (d - vert) / (q.th * q.r)); } });
    return { us, at, side, rim, F, put, lip, edge: e, all };
  }

  // ---- blocks ------------------------------------------------------------------------------------
  /**
   * A block standing on a flat level. shape: corners [x,z] or a closed Path. grind: true, or a function
   * (i) saying which sides can be ground (of a curved one: whether to make the edge at all).
   */
  prism({ shape, y0 = 0, y1, name = 'Ledge', type = 'ledge', mat = 'concrete', tint = [1, 1, 1], topMat = mat, topTint = tint, grind = true, open = false, minEdge = 0.55 }) {
    const M = this.M, nv = Math.max(1, Math.ceil((y1 - y0) / 0.6 - 1e-6)), ring = [];
    if (shape instanceof Path) {
      const us = shape.samples(0.8); us.push(shape.len); const vs = []; for (let i = 0; i <= nv; i++) vs.push(i);
      const m = shape.at(0), k = inside([m.p[0] + m.n[0] * 0.02, m.p[1] + m.n[1] * 0.02], shape.points(0.5)) ? -1 : 1;
      const ids = this.surf(us, vs, (s, v) => { const c = shape.at(s); return [c.p[0], mix(y0, y1, v / nv), c.p[1]]; }, { face: s => { const c = shape.at(s); return [c.n[0] * k, 0, c.n[1] * k]; }, mat, tint, tag: name, wrap: true, tex: (s, v) => [s, mix(y0, y1, v / nv)] });
      for (let i = 0; i < us.length - 1; i++) ring.push(M.vp[ids[nv * us.length + i]]);
      if (grind) this.edge(type, name, us.map(s => { const c = shape.at(s); return { p: [c.p[0], y1, c.p[1]], out: [c.n[0] * k, 0, c.n[1] * k] }; }), { closed: true, mat: topMat });
    } else {
      const c = shape.length; let area = 0; shape.forEach((p, i) => { const q = shape[(i + 1) % c]; area += p[1] * q[0] - p[0] * q[1]; }); const k = area > 0 ? 1 : -1;
      shape.forEach((p, i) => {
        const q = shape[(i + 1) % c], l = hyp(q[0] - p[0], q[1] - p[1]), t = [(q[0] - p[0]) / l, (q[1] - p[1]) / l], n = [-t[1] * k, 0, t[0] * k], nu = Math.max(1, Math.ceil(l / 0.8 - 1e-6));
        const ids = M.sheet(nu, nv, (a, b) => ({ p: [mix(p[0], q[0], a / nu), mix(y0, y1, b / nv), mix(p[1], q[1], a / nu)], n, uv: [l * a / nu, mix(y0, y1, b / nv)] }), { mat, tint, tag: name });
        for (let a = 0; a < nu; a++) ring.push(M.vp[ids[nv * (nu + 1) + a]]);
        if (grind && (grind === true || grind(i)) && l >= minEdge) this.edge(type, name, [{ p: [p[0], y1, p[1]], out: n }, { p: [q[0], y1, q[1]], out: n }], { mat: topMat });
      });
    }
    if (!open) this.face(ring, [0, 1, 0], { mat: topMat, tint: topTint, tag: name, grid: 1.2 });
    return ring;
  }
  /** A closed box in the air or half in the ground (bench tops, tables). c: middle of the bottom, size [x,y,z]. */
  box({ c, size, yaw = 0, name = 'Bench', mat = 'wood', tint = [1, 1, 1], grind = false, type = 'ledge', underside = true }) {
    const A = [cos(yaw), sin(yaw)], B = [-A[1], A[0]], [sx, sy, sz] = size, w = (a, b, y) => [c[0] + A[0] * a + B[0] * b, c[1] + y, c[2] + A[1] * a + B[1] * b], M = this.M;
    const quad = (p, u, v, n, lu, lv) => { const nu = Math.max(1, Math.ceil(lu / 0.9)), nv = Math.max(1, Math.ceil(lv / 0.9)); M.sheet(nu, nv, (i, j) => ({ p: [0, 1, 2].map(k => p[k] + u[k] * lu * i / nu + v[k] * lv * j / nv), n, uv: [lu * i / nu, lv * j / nv] }), { mat, tint, tag: name }); };
    const X = [A[0], 0, A[1]], Z = [B[0], 0, B[1]], Y = [0, 1, 0], neg = v => [-v[0], -v[1], -v[2]];
    quad(w(-sx / 2, -sz / 2, sy), X, Z, Y, sx, sz); if (underside) quad(w(-sx / 2, -sz / 2, 0), X, Z, neg(Y), sx, sz);
    quad(w(-sx / 2, sz / 2, 0), X, Y, Z, sx, sy); quad(w(-sx / 2, -sz / 2, 0), X, Y, neg(Z), sx, sy); quad(w(sx / 2, -sz / 2, 0), Z, Y, X, sz, sy); quad(w(-sx / 2, -sz / 2, 0), Z, Y, neg(X), sz, sy);
    if (grind) { for (const k of [-1, 1]) this.edge(type, name, [-1, 1].map(e => ({ p: w(e * sx / 2, k * sz / 2, sy), out: [Z[0] * k, 0, Z[2] * k] })), { mat }); }
  }
  /** A rail. pts: [x,y,z] of the middle of the tube; bent ones just have many points. posts: how far along they stand, with the ground height under them. */
  rail({ pts, r = 0.025, name = 'Rail', square = false, posts = [], tint = [0.62, 0.64, 0.67], closed = false }) {
    const n = pts.length, dir = i => norm([0, 1, 2].map(k => pts[Math.min(n - 1, i + 1)][k] - pts[Math.max(0, i - 1)][k]));
    const list = pts.map((p, i) => { const t = dir(i), out = norm([-t[2], 0, t[0]]) || [1, 0, 0]; return { p, out, up: norm(cross(t, out).map(q => -q)) }; });
    for (const q of list) if (q.up[1] < 0) q.up = q.up.map(k => -k);
    this.edge('rail', name, list, { r, mat: 'steel', square, closed });
    this.tubes.push({ pts, r, mat: 'steel', sides: square ? 4 : 10, tint, closed, square });
    for (const [p, y] of posts) { this.posts.push({ a: [p[0], y, p[2]], b: [p[0], p[1] - r * 0.5, p[2]], r: 0.022 }); this.tubes.push({ pts: [[p[0], y, p[2]], [p[0], p[1] - r * 0.5, p[2]]], r: 0.022, mat: 'steel', sides: 8, tint, foot: true }); }
  }

  // ---- flat ground ---------------------------------------------------------------------------------
  /**
   * Fills everything still open at height y (inBox: only what lies in [x0,z0,x1,z1]).
   * cuts: saw cut lines [x0,z0,x1,z1]; slab(x,y,z,i) gives each piece its look; dense: false for small tops.
   */
  level(y, { cuts = [], slab, mat = 'concrete', tint, tag = 'ground', dense = true, inBox = null } = {}) {
    const M = this.M, tol = 0.035;
    const ok = q => Math.abs(M.P[q * 3 + 1] - y) < 1e-5 && (!inBox || M.P[q * 3] > inBox[0] && M.P[q * 3] < inBox[2] && M.P[q * 3 + 2] > inBox[1] && M.P[q * 3 + 2] < inBox[3]);
    const lines = cuts.map(([a, b, c, d]) => { const l = hyp(c - a, d - b); return { a: [a, b], t: [(c - a) / l, (d - b) / l], l, hits: [] }; });
    let open = M.gaps((a, b) => ok(a) && ok(b));
    for (const L of lines) {
      const more = [], [ax, az] = L.a, [tx, tz] = L.t, P = M.P, off = q => (P[q * 3 + 2] - az) * tx - (P[q * 3] - ax) * tz, along = q => (P[q * 3] - ax) * tx + (P[q * 3 + 2] - az) * tz;
      for (const e of open) {
        const b = e[0], a = e[1], da = off(a), db = off(b); // the ramp has this edge as a -> b
        if (da > tol && db > tol || da < -tol && db < -tol) continue;
        const ta = along(a), tb = along(b), na = Math.abs(da) < tol, nb = Math.abs(db) < tol;
        if (na && ta > -tol && ta < L.l + tol) L.hits.push([ta, a]); if (nb && tb > -tol && tb < L.l + tol) L.hits.push([tb, b]);
        if (na || nb) continue;
        const k = da / (da - db), t = mix(ta, tb, k); if (t < -1e-6 || t > L.l + 1e-6) continue;
        const A = M.p(a), B = M.p(b), m = M.split(a, b, mix(A[0], B[0], k), y, mix(A[2], B[2], k)); L.hits.push([t, m]); if (m !== a && m !== b) { e[0] = m; more.push([b, m]); }
      }
      if (more.length) open = open.concat(more);
    }
    for (const [b, a] of open) { const t = M.open.get(a * EK + b); let soft = true; for (let k = 0; k < 3; k++) { const v = M.T[t * 3 + k]; if ((M.vp[v] === a || M.vp[v] === b) && M.vn[v * 3 + 1] < 0.999) soft = false; } if (soft) M.seams.push([a, b]); } // where a ramp rolls smoothly out of the ground
    const edges = open, solid = new Set(edges.flatMap(([a, b]) => [a * EK + b, b * EK + a])), pieces = [];
    lines.forEach((L, i) => lines.forEach((K, j) => {
      if (j <= i) return; const den = L.t[0] * K.t[1] - L.t[1] * K.t[0]; if (Math.abs(den) < 1e-6) return;
      const dx = K.a[0] - L.a[0], dz = K.a[1] - L.a[1], t = (dx * K.t[1] - dz * K.t[0]) / den, u = (dx * L.t[1] - dz * L.t[0]) / den; if (t < -1e-6 || u < -1e-6 || t > L.l + 1e-6 || u > K.l + 1e-6) return;
      const a = L.hits.find(h => Math.abs(h[0] - t) < 0.06), b = K.hits.find(h => Math.abs(h[0] - u) < 0.06), q = a ? a[1] : b ? b[1] : M.pid(L.a[0] + L.t[0] * t, y, L.a[1] + L.t[1] * t);
      if (!a) L.hits.push([t, q]); if (!b) K.hits.push([u, q]);
    }));
    for (const L of lines) {
      for (const [t, x, z] of [[0, L.a[0], L.a[1]], [L.l, L.a[0] + L.t[0] * L.l, L.a[1] + L.t[1] * L.l]]) if (!L.hits.some(h => Math.abs(h[0] - t) < 0.06)) L.hits.push([t, M.pid(x, y, z)]);
      const h = L.hits.sort((a, b) => a[0] - b[0] || a[1] - b[1]).filter((q, i, l) => !i || q[1] !== l[i - 1][1]);
      for (let i = 0; i + 1 < h.length; i++) { const a = h[i][1], b = h[i + 1][1]; if (a === b || solid.has(a * EK + b)) continue; const s = this.seg(M.p(a), M.p(b), 1.7).slice(1).map(p => M.pid(...p)); let l = a; for (const q of [...s, b]) { if (l !== q) pieces.push([l, q]); l = q; } }
    }
    const extra = [];
    if (dense) {
      const seg = edges.map(([a, b]) => [[M.P[a * 3 + 2], M.P[a * 3]], [M.P[b * 3 + 2], M.P[b * 3]]]), near = grid(seg, 2), nearCut = grid(pieces.map(([a, b]) => [[M.P[a * 3 + 2], M.P[a * 3]], [M.P[b * 3 + 2], M.P[b * 3]]]), 2);
      let x0 = 1e9, x1 = -1e9, z0 = 1e9, z1 = -1e9; for (const [a] of edges) { x0 = Math.min(x0, M.P[a * 3]); x1 = Math.max(x1, M.P[a * 3]); z0 = Math.min(z0, M.P[a * 3 + 2]); z1 = Math.max(z1, M.P[a * 3 + 2]); }
      const put = (x, z, s) => { if (x > x0 && x < x1 && z > z0 && z < z1 && near(z, x, s * 0.45) && nearCut(z, x, s * 0.3)) extra.push([z, x, x, y, z]); };
      const big = 1.8; for (let x = Math.floor(x0 / big) * big + 0.013; x < x1 + big; x += big) for (let z = Math.floor(z0 / big) * big + 0.017; z < z1 + big; z += big) {
        if (near(z, x, 2.0)) { put(x, z, big); continue; } // open ground: one point is enough
        const s = 0.6; for (let i = -1; i <= 1; i++) for (let j = -1; j <= 1; j++) { const px = x + i * s, pz = z + j * s; if (!near(pz, px, 0.62) || (i === 0 && j === 0)) put(px, pz, s); }
      }
    }
    return M.fill(edges, { uv: q => [M.P[q * 3 + 2], M.P[q * 3]], n: () => [0, 1, 0], tex: p => [p[0], p[2]], extra, cuts: pieces, joints: true, slab, mat, tint, tag });
  }
}

/** Distance from a point to a line piece, in the plane. */
export function dist(x, y, a, b) { const dx = b[0] - a[0], dy = b[1] - a[1], l = dx * dx + dy * dy, t = l ? Math.max(0, Math.min(1, ((x - a[0]) * dx + (y - a[1]) * dy) / l)) : 0; return hyp(x - a[0] - dx * t, y - a[1] - dy * t); }
/** Is the point inside the ring of corners? */
export function inside(p, ring) { let c = false; for (let i = 0, j = ring.length - 1; i < ring.length; j = i++) { const a = ring[i], b = ring[j]; if (a[1] > p[1] !== b[1] > p[1] && p[0] < (b[0] - a[0]) * (p[1] - a[1]) / (b[1] - a[1]) + a[0]) c = !c; } return c; }
/** Sorts line pieces into squares; the answer tells whether a point is at least d away from all of them (d up to the square size). */
export function grid(segs, size) {
  const g = new Map(), key = (i, j) => i * 4096 + j;
  for (const s of segs) { const [a, b] = s, i0 = Math.floor(Math.min(a[0], b[0]) / size), i1 = Math.floor(Math.max(a[0], b[0]) / size), j0 = Math.floor(Math.min(a[1], b[1]) / size), j1 = Math.floor(Math.max(a[1], b[1]) / size); for (let i = i0; i <= i1; i++) for (let j = j0; j <= j1; j++) { const k = key(i, j); if (!g.has(k)) g.set(k, []); g.get(k).push(s); } }
  return (x, y, d) => { const i = Math.floor(x / size), j = Math.floor(y / size); for (let a = -1; a <= 1; a++) for (let b = -1; b <= 1; b++) for (const s of g.get(key(i + a, j + b)) || []) if (dist(x, y, s[0], s[1]) < d) return false; return true; };
}
export { noise, rounded };
