// The lines the park is drawn with: plan curves (seen from above) made of straight pieces and
// exact arcs, and side-on profiles for ramps. Every point knows its true direction, so normals
// come from the curve itself and never from the triangles.
import { sin, cos, acos, atan2, hyp, DEG } from './dmath.js';

/** The furthest an arc turns between two points: under 4 degrees, so wheels never feel corners. */
export const STEP = 3.9 * DEG;

/** A plan curve. at(s) gives {p:[x,z], t:[x,z] along, n:[x,z] sideways (t turned from x towards z)}. */
export class Path {
  constructor(prims, closed) { this.prims = prims; this.closed = closed; this.len = 0; for (const q of prims) { q.s0 = this.len; this.len += q.len; } }
  at(s) {
    if (this.closed) { s %= this.len; if (s < 0) s += this.len; }
    let i = 0; while (i < this.prims.length - 1 && s > this.prims[i + 1].s0) i++;
    return this.on(this.prims[i], s - this.prims[i].s0);
  }
  on(q, d) {
    if (q.r === undefined) { const t = q.t; return { p: [q.a[0] + t[0] * d, q.a[1] + t[1] * d], t, n: [-t[1], t[0]], k: 0 }; }
    const a = q.a0 + d / q.r * q.dir, c = cos(a), s = sin(a);
    return { p: [q.c[0] + c * q.r, q.c[1] + s * q.r], t: [-s * q.dir, c * q.dir], n: [-c * q.dir, -s * q.dir], k: q.dir / q.r };
  }
  /** Distances along the curve: at every join, arcs in small steps, straight parts up to `max` apart. */
  samples(max = 0.8, step = STEP, arcMax = 0.6) {
    const out = [];
    for (const q of this.prims) {
      if (q.len < 1e-6) continue;
      const n = q.r === undefined ? Math.ceil(q.len / max - 1e-6) : Math.ceil(Math.max(q.len / q.r / step, q.len / arcMax) - 1e-6);
      for (let i = 0; i < n; i++) out.push(q.s0 + q.len * i / n);
    }
    if (!this.closed) out.push(this.len);
    return out;
  }
  points(max, step, arcMax) { return this.samples(max, step, arcMax).map(s => this.at(s).p); }
}
const line = (a, b) => { const l = hyp(b[0] - a[0], b[1] - a[1]); return { a, len: l, t: l > 1e-9 ? [(b[0] - a[0]) / l, (b[1] - a[1]) / l] : [1, 0] }; };
export const arc = (cx, cz, r, a0, a1) => ({ c: [cx, cz], r, a0, dir: a1 > a0 ? 1 : -1, len: Math.abs(a1 - a0) * r });
export const circle = (cx, cz, r) => new Path([arc(cx, cz, r, 0, Math.PI * 2)], true);
export const straight = (a, b) => new Path([line(a, b)], false);
/** Corners [x, z, radius] joined by straight lines, every corner rounded by an exact arc. */
export function rounded(pts, closed = true) {
  const n = pts.length, prims = [], cut = [];
  for (let i = 0; i < n; i++) {
    const p = pts[i], a = pts[(i + n - 1) % n], b = pts[(i + 1) % n], r = p[2] || 0;
    if (!closed && (i === 0 || i === n - 1) || !r) { cut.push(null); continue; }
    const u = line(p, a).t, v = line(p, b).t, d = u[0] * v[0] + u[1] * v[1], half = acos(Math.max(-1, Math.min(1, d))) / 2;
    if (half > Math.PI / 2 - 1e-4) { cut.push(null); continue; }
    const tan = sin(half) / cos(half), back = r / tan, m = line([0, 0], [u[0] + v[0], u[1] + v[1]]).t, h = r / sin(half);
    const c = [p[0] + m[0] * h, p[1] + m[1] * h], A = [p[0] + u[0] * back, p[1] + u[1] * back], B = [p[0] + v[0] * back, p[1] + v[1] * back];
    const a0 = atan2(A[1] - c[1], A[0] - c[0]); let da = atan2(B[1] - c[1], B[0] - c[0]) - a0;
    if (da > Math.PI) da -= 2 * Math.PI; if (da < -Math.PI) da += 2 * Math.PI;
    cut.push({ A, B, back, q: { c, r, a0, dir: da > 0 ? 1 : -1, len: Math.abs(da) * r } });
  }
  for (let i = 0; i < (closed ? n : n - 1); i++) {
    const j = (i + 1) % n, a = cut[i], b = cut[j], L = hyp(pts[j][0] - pts[i][0], pts[j][1] - pts[i][1]);
    if ((a ? a.back : 0) + (b ? b.back : 0) > L + 1e-6) throw new Error(`rounded: corners ${i} and ${j} overlap (${((a ? a.back : 0) + (b ? b.back : 0)).toFixed(2)} > ${L.toFixed(2)})`);
    if (a) prims.push(a.q);
    prims.push(line(a ? a.B : pts[i], b ? b.A : pts[j]));
  }
  if (!closed && cut[n - 1]) prims.push(cut[n - 1].q);
  return new Path(prims.filter(q => q.len > 1e-6), closed);
}

/**
 * A side-on profile, drawn with a pen that moves and turns. `a` is along the ground, `y` up.
 * Pieces keep their own points with exact normals: a corner between two pieces is a real edge,
 * unless their directions agree, and then it is smooth.
 */
export class Profile {
  constructor(a = 0, y = 0) { this.a = a; this.y = y; this.h = 0; this.parts = []; this.part = null; }
  /** Names the next pieces: {skip, grind, mat, tint, ...}. */
  as(o) { this.o = o; return this; }
  _add(pts) { this.parts.push({ pts, ...(this.o || {}) }); const e = pts[pts.length - 1]; this.a = e[0]; this.y = e[1]; return this; }
  /** Straight to a point. Sets the pen's direction. */
  to(a, y, max = 0.8) {
    const da = a - this.a, dy = y - this.y, l = hyp(da, dy); if (l < 1e-7) return this;
    this.h = atan2(dy, da);
    const n = Math.max(1, Math.ceil(l / max - 1e-6)), nx = -dy / l, ny = da / l, p = [];
    for (let i = 0; i <= n; i++) p.push(i === n ? [a, y, nx, ny] : [this.a + da * i / n, this.y + dy * i / n, nx, ny]);
    return this._add(p);
  }
  /** Straight on for a length, or until a height. */
  go(l, max) { const h = this.h; this.to(this.a + cos(h) * l, this.y + sin(h) * l, max); this.h = h; return this; }
  goY(y, max) { const h = this.h; this.go((y - this.y) / sin(h), max); return this; }
  flat(a, max) { this.to(a, this.y, max); this.h = 0; return this; }
  up(y, max = 0.6) { return this.to(this.a, y, max); }
  turn(deg) { this.h = deg * DEG; return this; }
  /** Along an arc of radius r until the direction is `deg`. */
  bend(r, deg, step = STEP) {
    const h0 = this.h, h1 = deg * DEG, n = Math.max(1, Math.ceil(Math.abs(h1 - h0) / step - 1e-6)), k = h1 > h0 ? 1 : -1, p = [], a = this.a, y = this.y;
    if (Math.abs(h1 - h0) < 1e-9) return this;
    for (let i = 0; i <= n; i++) { const h = h0 + (h1 - h0) * i / n; p.push([a + k * r * (sin(h) - sin(h0)), y + k * r * (cos(h0) - cos(h)), -sin(h), cos(h)]); }
    this._add(p); this.h = h1; return this;
  }
}
/** Up a quarter pipe: radius r, height h. A higher ramp than its radius ends in straight vert. */
export function quarter(p, r, h) {
  if (h >= r - 1e-9) { p.h = 0; p.bend(r, 90); if (h > r + 1e-6) p.up(p.y + h - r, 0.3); p.h = Math.PI / 2; } else { p.h = 0; p.bend(r, acos(1 - h / r) / DEG); }
  return p;
}
export const quarterRun = (r, h) => h >= r ? r : Math.sqrt(r * r - (r - h) * (r - h));
/** Up a flat bank of `deg` to height y, with a soft start of radius r. */
export function bankUp(p, y, deg, r = 1.6) { p.h = 0; const d = r * (1 - cos(deg * DEG)); if (d > y - p.y) return p.bend(r, acos(1 - (y - p.y) / r) / DEG); return p.bend(r, deg).goY(y); }
/** Down a flat bank to height y, ending softly. */
export function bankDown(p, y, deg, r = 1.6) { p.h = -deg * DEG; const d = r * (1 - cos(deg * DEG)); return p.goY(y + d).bend(r, 0); }
export const bankRun = (h, deg, r = 1.6) => r * sin(deg * DEG) + (h - r * (1 - cos(deg * DEG))) / (sin(deg * DEG) / cos(deg * DEG));
