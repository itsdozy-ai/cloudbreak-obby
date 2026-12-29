// Everything around the skating: rails and pipes as tubes, the timber under the wooden ramps,
// fence, lamps, bins, shade sails, trees, bushes, and the town beyond the fence.
import { rng, noise, hyp, sin, cos, DEG } from './dmath.js';
import { Vis } from './vis.js';
import { quarterRun } from './curves.js';

const STEEL = [0.70, 0.72, 0.74, 1], DARK = [0.24, 0.26, 0.28, 1], TIMBER = [0.86, 0.80, 0.72, 0.9];
const mix = (a, b, t) => a + (b - a) * t;

export function steelwork(V, K, info) {
  // Coping: only the part of the pipe that shows, from under the front over the top to the deck.
  for (const { pts, r, closed } of K.copings) {
    const m = 5, list = closed ? [...pts, pts[0]] : pts; let old = null, part = null;
    list.forEach((q, i) => {
      const at = V.part('steel', q.p[0], q.p[2]), ring = P => { const o = []; for (let j = 0; j < m; j++) { const a = (-50 + 190 * j / (m - 1)) * DEG, c = cos(a), s = sin(a), n = [q.out[0] * c, s, q.out[2] * c]; o.push(V.v(P, [q.p[0] + n[0] * r, q.p[1] + s * r, q.p[2] + n[2] * r], n, i, j / m, [0.80, 0.81, 0.82, 0.6 + 0.4 * Math.max(0, s)])); } return o; };
      if (old) { const b = ring(part), t = [q.p[0] - old.q.p[0], q.p[2] - old.q.p[2]], k = t[0] * q.out[2] - t[1] * q.out[0] < 0; for (let j = 0; j + 1 < m; j++) k ? part.index.push(old.id[j], old.id[j + 1], b[j + 1], old.id[j], b[j + 1], b[j]) : part.index.push(old.id[j], b[j + 1], old.id[j + 1], old.id[j], b[j], b[j + 1]); old = { q, id: b }; }
      if (part !== at) { part = at; old = { q, id: ring(at) }; }
    });
  }
  for (const t of K.tubes) {
    const flat = t.square || t.sides === 4, thin = t.r < 0.035 && !t.closed && t.pts.length < 40;
    V.tube('steel', t.pts, t.r, t.sides === 10 && t.pts.length > 30 ? 6 : t.sides, [...t.tint, 1], { closed: t.closed, square: flat });
    if (t.foot) V.tube('steel', [[t.pts[0][0], t.pts[0][1] + 0.001, t.pts[0][2]], [t.pts[0][0], t.pts[0][1] + 0.012, t.pts[0][2]]], 0.06, 8, [t.tint[0] * 0.8, t.tint[1] * 0.8, t.tint[2] * 0.8, 0.7]);
  }
  if (!info.vert) return; const guard = (a, b) => guardRail(V, K, a, b);
  const v = info.vert, x = v.half + v.R + 2.42, [vx, vz] = v.at; for (const k of [-1, 1]) { guard([vx + k * x, v.H, vz - v.w + 0.1], [vx + k * x, v.H, vz + v.w - 0.1]); for (const s of [-1, 1]) guard([vx + k * (v.half + v.R + 0.5), v.H, vz + s * (v.w - 0.08)], [vx + k * x, v.H, vz + s * (v.w - 0.08)]); }
  guard([30.4, 6, -38.9], [30.4, 6, -31.1]); for (const z of [-38.9, -31.1]) { guard([info.megaQuarter + 0.6, 6, z], [30.4, 6, z]); guard([-51.4, 12, z], [-48.7, 12, z]); } guard([-51.4, 12, -38.9], [-51.4, 12, -31.1]);
  const q = info.eastQ, P = q.path; for (const [s, d] of [[q, 4.82], [info.westQ, 4.52]]) { let a = null; for (let i = 0; i < s.us.length; i += 4) { const b = s.place(s.us[i], d, s.h(s.us[i])); if (a) guard(a, b); a = b; } const e = s.us[s.us.length - 1]; if (a) guard(a, s.place(e, d, s.h(e))); }
  guard([52.8, 3, 4.7], [52.8, 3, 9.1]);
}

/** A guard rail along the back of a high platform. */
export function guardRail(V, K, a, b) {
    const l = hyp(b[0] - a[0], b[2] - a[2], b[1] - a[1]), n = Math.max(1, Math.round(l / 1.9)), at = (t, h) => [mix(a[0], b[0], t), mix(a[1], b[1], t) + h, mix(a[2], b[2], t)];
    for (const h of [0.36, 0.72, 1.07]) V.tube('steel', [at(0, h), at(1, h)], h > 1 ? 0.024 : 0.012, h > 1 ? 6 : 4, STEEL, { caps: false }); for (let i = 0; i <= n; i++) { V.tube('steel', [at(i / n, 0), at(i / n, 1.07)], 0.02, 5, STEEL, { caps: false }); K.posts.push({ a: at(i / n, 0), b: at(i / n, 1.07), r: 0.02 }); } K.posts.push({ a: at(0, 1.07), b: at(1, 1.07), r: 0.024 });
  }

/** Posts, joists and ribs under a wooden ramp, seen through its open sides. top(a): height of the surface. */
function frame(V, { at, yaw = 0, a0, a1, b0, b1, top, breaks, step = 1.2, rib = 2.4, steel = false }) {
  const A = [cos(yaw), sin(yaw)], B = [-A[1], A[0]], w = (a, b, y) => [at[0] + A[0] * a + B[0] * b, y, at[1] + A[1] * a + B[1] * b], mat = steel ? 'steel' : 'wood', col = steel ? DARK : TIMBER;
  // Points along the surface, close together where it is steep, and the way down from each.
  const line = []; const walk = (a, b, k) => { if (k && (Math.abs(top(b) - top(a)) > 0.16 || b - a > 0.3)) { walk(a, (a + b) / 2, k - 1); walk((a + b) / 2, b, k - 1); } else line.push([b, top(b)]); };
  line.push([breaks[0], top(breaks[0])]); for (let i = 0; i + 1 < breaks.length; i++) walk(breaks[i], breaks[i + 1], 7);
  const down = line.map((p, i) => { const q = line[Math.max(0, i - 1)], n = line[Math.min(line.length - 1, i + 1)], l = hyp(n[0] - q[0], n[1] - q[1]); return [(n[1] - q[1]) / l, -(n[0] - q[0]) / l]; }), off = (i, d) => [line[i][0] + down[i][0] * d, Math.max(0.005, line[i][1] + down[i][1] * d)];
  // The underside, dark plywood.
  const pt = V.part('wood', ...[w((a0 + a1) / 2, (b0 + b1) / 2, 0)].map(p => [p[0], p[2]])[0]); let prev = null;
  line.forEach((_, k) => { const [a, y] = off(k, 0.05), n = [A[0] * down[k][0], down[k][1], A[1] * down[k][0]], i = V.v(pt, w(a, b0, y), n, a, 0, [0.5, 0.42, 0.34, 0.45]), j = V.v(pt, w(a, b1, y), n, a, b1 - b0, [0.5, 0.42, 0.34, 0.45]); if (prev) pt.index.push(prev[0], i, j, prev[0], j, prev[1]); prev = [i, j]; });
  // Beams along the front and the back.
  const ribs = Math.max(1, Math.round((b1 - b0) / rib)); for (const a of [a0 + 0.02, a1 - 0.02]) { const h = top(a); if (h > 1) { V.box(mat, w(a, (b0 + b1) / 2, h - 0.12), [0.05, 0.2, b1 - b0], col, yaw, { open: true }); if (h > 2.4) for (let i = 0; i < ribs; i++) { const p = mix(b0, b1, i / ribs), q = mix(b0, b1, (i + 1) / ribs), up = i % 2; V.box(mat, w(a, (p + q) / 2, h * 0.5), [0.04, 0.1, q - p], col, yaw, { open: true }); if (i === 0 || i === ribs - 1) V.tube(mat, [w(a, up ? p : q, 0.1), w(a, up ? q : p, h - 0.3)], 0.045, 4, col, { caps: false }); } } }
  for (let r = 0; r <= ribs; r++) {
    const b = mix(b0 + 0.045, b1 - 0.045, r / ribs), edge = r === 0 || r === ribs, shade = edge ? 1 : 0.55, c = [...col.slice(0, 3), col[3] * shade];
    // The curved plywood rib right under the sheets.
    for (const s of edge ? [r ? 1 : -1] : [-1, 1]) { const n = [B[0] * s, 0, B[1] * s], bb = b + s * 0.045; let p = null; const g = V.part('wood', w(a0, b, 0)[0], w(a0, b, 0)[2]); for (let k = 0; k < line.length; k++) { const [a, y] = off(k, 0.022), [c2, lo] = off(k, 0.26), i = V.v(g, w(a, bb, y), n, a, y * 2, [0.92, 0.82, 0.68, shade]), j = V.v(g, w(c2, bb, lo), n, c2, lo * 2, [0.92, 0.82, 0.68, shade * 0.8]); if (p) s > 0 ? g.index.push(p[0], i, j, p[0], j, p[1]) : g.index.push(p[0], j, i, p[0], p[1], j); p = [i, j]; } }
    const n = Math.max(2, Math.round((a1 - a0) / step));
    for (let i = 0; i <= n; i++) {
      const a = mix(a0 + 0.05, a1 - 0.05, i / n), h = top(a) - 0.2; if (h < 0.25) continue; const m = w(a, b, h / 2); V.box(mat, m, steel ? [0.08, h, 0.08] : [0.09, h, 0.09], c, yaw, { open: true });
      if (i < n && edge) { const a2 = mix(a0 + 0.05, a1 - 0.05, (i + 1) / n), h2 = top(a2) - 0.2; for (let y = 0.9; y < Math.min(h, h2) - 0.3; y += steel ? 2.2 : 1.25) { V.box(mat, w((a + a2) / 2, b, y), [a2 - a, 0.1, 0.05], c, yaw, { open: true }); if (steel && i % 2 === 0) V.tube('steel', [w(a, b, y), w(a2, b, Math.min(y + 2.2, h2))], 0.03, 5, c, { caps: false }); } }
    }
  }
}
export function frames(V, info) {
  const under = (x0, z0, x1, z1) => V.quad('concrete', [[x0, 0, z0], [x1, 0, z0], [x1, 0, z1], [x0, 0, z1]], [0, 1, 0], [[x0, z0], [x1, z0], [x1, z1], [x0, z1]], [0.42, 0.38, 0.34, 0.5]), foot = (at, a0, a1, w) => under(at[0] + a0, at[1] - w, at[0] + a1, at[1] + w);
  const v = info.vert, back = v.half + v.R, tv = a => { const x = Math.abs(a); return x >= back - 1e-6 ? v.H : x <= v.half ? 0 : v.R - Math.sqrt(Math.max(0, v.R * v.R - (x - v.half) * (x - v.half))); };
  for (const k of [-1, 1]) { const o = [v.half + 0.7, v.half + 1.6, v.half + 2.3, v.half + 2.8, back - 0.12, back - 0.02, back + 0.001, back + 2.5].map(a => a * k); if (k < 0) o.reverse(); frame(V, { at: v.at, a0: o[0], a1: o[7], b0: -v.w, b1: v.w, top: tv, breaks: o, step: 1.0, rib: 2.8 }); }
  for (const k of [-1, 1]) under(Math.min(v.at[0] + k * v.half, v.at[0] + k * (back + 2.5)), v.at[1] - v.w, Math.max(v.at[0] + k * v.half, v.at[0] + k * (back + 2.5)), v.at[1] + v.w);
  const m = info.mini, mb = m.half + m.run, tm = a => { const x = Math.abs(a); return x >= mb ? m.H : x <= m.half ? 0 : m.R - Math.sqrt(m.R * m.R - (x - m.half) * (x - m.half)); };
  for (const k of [-1, 1]) { const o = [m.half + 0.7, m.half + 1.4, mb, mb + 1.3].map(a => a * k); if (k < 0) o.reverse(); frame(V, { at: m.at, a0: o[0], a1: o[3], b0: -m.w, b1: m.w, top: tm, breaks: o, step: 0.8, rib: 2.4 }); }
  for (const k of [-1, 1]) under(Math.min(m.at[0] + k * m.half, m.at[0] + k * (mb + 1.3)), m.at[1] - m.w, Math.max(m.at[0] + k * m.half, m.at[0] + k * (mb + 1.3)), m.at[1] + m.w);
  under(-51.5, -39, info.megaFoot, -31); under(info.megaKnuckle[0] - 1.2, -39, info.megaLand, -31); under(-25.5, -39, info.megaLip[0], -31); under(info.megaLip[0], -39, info.megaKnuckle[0] - 1.2, -34.6); under(22, -39, 30.5, -31);
  // The mega ramp stands on steel.
  const pts = info.megaProfile.parts.flatMap(p => p.pts), top = a => { let y = 0; for (let i = 0; i + 1 < pts.length; i++) { const p = pts[i], q = pts[i + 1]; if (q[0] - p[0] > 1e-6 && a >= p[0] - 1e-9 && a <= q[0] + 1e-9) y = Math.max(y, mix(p[1], q[1], (a - p[0]) / (q[0] - p[0]))); } return y; }, at = [0, -35];
  frame(V, { at, a0: -51.5, a1: info.megaFoot - 3.6, b0: -4, b1: 4, top, breaks: [-51.5, -48.5, -44, -40, info.megaFoot - 3.6], step: 2.4, rib: 4, steel: true });
  const [lx, ly] = info.megaLip, kx = info.megaKnuckle[0];
  frame(V, { at, a0: lx - 5.2, a1: lx, b0: -4, b1: 4, top, breaks: [lx - 5.2, lx], step: 1.3, rib: 2.7 }); frame(V, { at, a0: lx, a1: kx, b0: -4, b1: 0.4, top: a => mix(ly, info.megaKnuckle[1], (a - lx) / (kx - lx)), breaks: [lx, kx], step: 1.6, rib: 2.2 });
  frame(V, { at, a0: kx - 1.2, a1: info.megaLand - 3.2, b0: -4, b1: 4, top: a => a < kx ? mix(ly, info.megaKnuckle[1], (a - lx) / (kx - lx)) : top(a), breaks: [kx - 1.2, kx, info.megaLand - 3.2], step: 1.4, rib: 2.7 });
  frame(V, { at, a0: 24, a1: 30.5, b0: -4, b1: 4, top, breaks: [24, 25.5, 26.6, info.megaQuarter - 0.1, info.megaQuarter + 0.01, 30.5], step: 1.3, rib: 2.7 });
}

export function yard(V, K, info, EDGE) {
  const [x0, z0, x1, z1] = EDGE, H = 3.2, r = rng(99);
  // Chain link: one stretched sheet a side, with posts and rails.
  for (const [a, b, n] of [[[x0, z0], [x1, z0], [0, 0, 1]], [[x1, z0], [x1, z1], [-1, 0, 0]], [[x1, z1], [x0, z1], [0, 0, -1]], [[x0, z1], [x0, z0], [1, 0, 0]]]) {
    const l = hyp(b[0] - a[0], b[1] - a[1]), k = Math.round(l / 3.2), at = (t, y) => [mix(a[0], b[0], t), y, mix(a[1], b[1], t)];
    V.quad('fence', [at(0, 0.03), at(1, 0.03), at(1, H), at(0, H)], n, [[0, H], [l, H], [l, 0], [0, 0]].map(q => [q[0] * 2.5, q[1] * 2.5]), [1, 1, 1, 1], [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2]);
    for (let i = 0; i < k; i++) V.tube('post', [at(i / k, 0), at(i / k, H + 0.06)], 0.032, 6, [0.55, 0.58, 0.60, 1]); V.tube('post', [at(0, H), at(1, H)], 0.024, 6, [0.55, 0.58, 0.60, 1], { caps: false });
  }
  for (const [x, z] of info.poles) { // tall lamps with two heads
    const g = [0.20, 0.23, 0.25, 1]; V.tube('paint', [[x, 0, z], [x, 3, z], [x, 8.2, z]], [0.10, 0.08, 0.055], 8, g); V.tube('paint', [[x, 0, z], [x, 0.25, z]], 0.16, 8, g); const a = z < -20 ? 0 : 0.3; V.box('paint', [x, 8.2, z], [1.7, 0.06, 0.06], g, a);
    for (const k of [-1, 1]) { const c = [x + k * 0.8 * cos(a), 8.16, z + k * 0.8 * sin(a)]; V.box('paint', c, [0.62, 0.10, 0.30], g, a); V.box('paint', [c[0], 8.10, c[2]], [0.52, 0.02, 0.22], [1, 0.97, 0.86, 1], a); }
  }
  for (const [x, z] of info.bins) { const g = [0.16, 0.33, 0.30, 1]; V.tube('paint', [[x, 0.05, z], [x, 0.86, z]], 0.28, 14, g); V.tube('paint', [[x, 0.84, z], [x, 0.90, z]], 0.30, 14, [0.10, 0.12, 0.13, 1]); V.tube('paint', [[x, 0.90, z], [x, 0.96, z]], [0.30, 0.12], 14, [0.12, 0.22, 0.21, 1]); V.tube('paint', [[x, 0, z], [x, 0.05, z]], 0.24, 12, [0.08, 0.08, 0.08, 1]); }
  // Shade sails: four corners at different heights, the cloth hanging between them, edges pulled in.
  info.sails.forEach((s, i) => { const cols = [[0.95, 0.62, 0.18, 1], [0.86, 0.30, 0.24, 1]][i]; const f = (u, v) => { const e = 0.10, bu = u + (0.5 - u) * e * Math.sin(Math.PI * v) * 1.6, bv = v + (0.5 - v) * e * Math.sin(Math.PI * u) * 1.6, p = [0, 1, 2].map(k => mix(mix(s[0][k], s[1][k], bu), mix(s[3][k], s[2][k], bu), bv)); p[1] -= 0.16 * Math.sin(Math.PI * u) * Math.sin(Math.PI * v); return p; }; V.sheet('cloth', 10, 10, f, { uv: () => [0, 0], face: [0, 1, 0], c: cols });
    for (const p of s) { V.tube('paint', [[p[0], 0, p[2]], [p[0], p[1] + 0.25, p[2]]], 0.055, 8, [0.86, 0.87, 0.88, 1]); } });
  // A drinking tap, a bike stand and a bulletin board by the bleachers, to make it feel used.
  for (let i = 0; i < 4; i++) { const x = 35.4 + i * 0.0, z = -31.0 - i * 0.7, b = []; for (let k = 0; k <= 8; k++) { const a = k / 8 * Math.PI; b.push([x + 0.35 * cos(a), 0.5 + 0.35 * sin(a), z]); } V.tube('steel', [[x + 0.35, 0, z], ...b, [x - 0.35, 0, z]], 0.024, 7, STEEL); }
}

// ---- plants ---------------------------------------------------------------------------------------------
export const LEAF = [[0.96, 0.52, 0.16], [0.98, 0.76, 0.22], [0.82, 0.24, 0.14], [0.70, 0.74, 0.28]];
/** One round bush of leaf cards. */
export function bushMesh() {
  const B = new Vis(), P = B.part('leaves', 0, 0); { const q = rng(5); for (let i = 0; i < 26; i++) { const a = q() * 6.28, e = q(), h = 0.12 + 0.62 * e, d = 0.52 * Math.sqrt(1 - e * 0.8) * (0.6 + 0.4 * q()), p = [cos(a) * d, h, sin(a) * d], n = [cos(a) * 0.7, 0.75, sin(a) * 0.7], s = 0.34 + q() * 0.12, t = q() * 3.14, X = [cos(t), 0.3 * (q() - 0.5), sin(t)], Y = [-sin(t) * 0.5, 0.85, cos(t) * 0.5], o = q() * 4 | 0, k = 0.75 + q() * 0.4, c = [0.44 * k, 0.56 * k, 0.24 * k, 0.45 + 0.55 * e], id = [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([g, w]) => B.v(P, p.map((v, j) => v + X[j] * g * s + Y[j] * w * s), n, (o % 2) * 0.5 + (g + 1) * 0.246 + 0.004, (o >> 1) * 0.5 + (w + 1) * 0.246 + 0.004, c)); P.index.push(id[0], id[1], id[2], id[0], id[2], id[3]); } }
  return B;
}
/** One tree: a trunk that forks, and leaf cards around the ends of its branches. */
export function tree(seed, { height = 6.4, crown = 2.5, cards = 92, card = 1.6, color, forks = 6 }) {
  const T = new Vis(), r = rng(seed), bark = [0.36, 0.29, 0.24, 1], tips = [], h0 = height * 0.36, lean = [(r() - 0.5) * 0.3, (r() - 0.5) * 0.3];
  const mid = [lean[0], h0, lean[1]], top = [lean[0] * 2.2, height * 0.74, lean[1] * 2.2]; T.tube('bark', [[0, -0.1, 0], [0.02, 0.35, 0], mid, top], [0.23, 0.155, 0.12, 0.035], 7, bark, { caps: false });
  for (let i = 0; i < forks; i++) { const a = i / forks * 6.28 + r() * 0.7, f = 0.1 + 0.8 * i / forks, s = [mix(mid[0], top[0], f), mix(mid[1], top[1], f), mix(mid[2], top[2], f)], l = crown * (0.75 - 0.25 * f) * (0.8 + r() * 0.4), e = [s[0] + cos(a) * l, s[1] + l * (0.55 + r() * 0.4), s[2] + sin(a) * l]; T.tube('bark', [s, [(s[0] + e[0]) / 2, (s[1] + e[1]) / 2 - 0.1, (s[2] + e[2]) / 2], e], [0.065, 0.045, 0.015], 5, bark, { caps: false }); tips.push(e); }
  // The crown is a heap of round lobes, so that it has bays and shadows like a real one.
  const c = [lean[0] * 1.5, height - crown * 1.05, lean[1] * 1.5], P = T.part('leaves', 0, 0), lobes = [[c[0], c[1] + crown * 0.50, c[2], crown * 0.60], [c[0], c[1] + crown * 0.05, c[2], crown * 0.55]], m = 6;
  for (let i = 0; i < m; i++) { const a = i / m * 6.28 + r() * 0.6, d = crown * (0.44 + r() * 0.12), h = crown * ((i % 2 ? 0.16 : -0.30) + (r() - 0.5) * 0.3); lobes.push([c[0] + cos(a) * d, c[1] + h, c[2] + sin(a) * d, crown * (0.46 + r() * 0.16)]); }
  for (let i = 0; i < cards; i++) {
    const L = lobes[i % lobes.length], y = 1 - 2 * r(), q = Math.sqrt(1 - y * y), a = r() * 6.283, d = L[3] * (0.62 + 0.38 * r()), p = [L[0] + cos(a) * q * d, L[1] + y * d * 0.85, L[2] + sin(a) * q * d];
    const v = [p[0] - c[0], p[1] - c[1], p[2] - c[2]], deep = hyp(...v) / crown, n = [v[0] * 0.5 + p[0] - L[0], v[1] * 0.5 + p[1] - L[1] + crown * 0.2, v[2] * 0.5 + p[2] - L[2]], l = hyp(...n) || 1, N = n.map(k => k / l), f = [N[0] + (r() - 0.5) * 1.4, N[1] + (r() - 0.5) * 1.4, N[2] + (r() - 0.5) * 1.4], fl = hyp(...f), F = f.map(k => k / fl);
    let U = Math.abs(F[1]) < 0.9 ? [F[2], 0, -F[0]] : [1, 0, 0]; const ul = hyp(...U); U = U.map(k => k / ul); const W = [F[1] * U[2] - F[2] * U[1], F[2] * U[0] - F[0] * U[2], F[0] * U[1] - F[1] * U[0]], t = r() * 6.28, s = card * (0.8 + r() * 0.45) / 2, X = U.map((k, j) => k * cos(t) + W[j] * sin(t)), Y = U.map((k, j) => W[j] * cos(t) - k * sin(t));
    const o = r() * 4 | 0, u0 = (o % 2) * 0.5, v0 = (o >> 1) * 0.5, k = 0.78 + r() * 0.36, hue = (r() - 0.5) * 0.18, shade = Math.max(0.30, Math.min(1, 0.16 + 0.62 * deep + 0.22 * (v[1] / crown + 0.4))), col = [color[0] * k, (color[1] + hue) * k, color[2] * k, shade], id = [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([g, h]) => T.v(P, p.map((v, j) => v + X[j] * g * s + Y[j] * h * s), N, u0 + (g + 1) * 0.246 + 0.004, v0 + (h + 1) * 0.246 + 0.004, col)); P.index.push(id[0], id[1], id[2], id[0], id[2], id[3]);
  }
  return Object.fromEntries(T.chunks().map(q => [q.material, q]));
}
export const turn = (x, y, z, a, s, sy = s) => [cos(a) * s, 0, -sin(a) * s, 0, 0, sy, 0, 0, sin(a) * s, 0, cos(a) * s, 0, x, y, z, 1];
export function plants(info, EDGE) {
  const out = [], [x0, z0, x1, z1] = EDGE, r = rng(7), near = [[], [], [], []], far = [[], []];
  for (const [x, y, z, s, k] of info.trees) near[k].push(...turn(x, y, z, r() * 6.28, s)); for (const [x, y, z, q] of info.planters) near[q > 1.5 ? 2 : 1].push(...turn(x, y - 0.05, z, r() * 6.28, 0.62, 0.66));
  // A row all round outside the fence, thinner where the view is best.
  const put = (x, z) => { const s = 0.95 + r() * 0.5; near[[0, 1, 0, 2, 1, 3][r() * 6 | 0]].push(...turn(x + (r() - 0.5) * 2.4, 0, z + (r() - 0.5) * 2, r() * 6.28, s, s * (0.95 + r() * 0.2))); };
  for (let x = x0 + 3; x < x1; x += 9.5) { put(x, z0 - 4.2); put(x + 4, z1 + 4.2); } for (let z = z0 + 5; z < z1; z += 10.5) { put(x0 - 4.4, z); put(x1 + 4.4, z + 3); }
  // Far trees: a cheap copy, many of them.
  for (let i = 0; i < 150; i++) { const a = i / 150 * 6.28 + r() * 0.03, d = 1.24 + r() * 1.3, x = cos(a) * 88 * d, z = sin(a) * 74 * d; const s = 1.0 + r() * 0.8; far[r() < 0.6 ? 0 : 1].push(...turn(x, 0, z, r() * 6.28, s)); }
  LEAF.forEach((color, k) => { if (!near[k].length) return; const t = tree(31 + k * 7, { color, crown: [2.6, 2.4, 2.5, 2.3][k], height: [6.6, 6.2, 7.0, 5.8][k] }), m = new Float32Array(near[k]); out.push({ name: `tree ${k}`, mesh: t.leaves, material: 'leaves', matrices: m }, { name: `trunk ${k}`, mesh: t.bark, material: 'bark', matrices: m }); });
  [[0.92, 0.55, 0.20], [0.66, 0.62, 0.26]].forEach((color, k) => { const t = tree(77 + k, { color, crown: 3.0, height: 5.6, cards: 22, card: 3.4, forks: 0 }); out.push({ name: `far tree ${k}`, mesh: t.leaves, material: 'leaves', matrices: new Float32Array(far[k]), castShadow: false }); });
  // Bushes along the beds.
  const B = bushMesh();
  const bush = []; for (let x = -32; x < 2.6; x += 0.95) bush.push(...turn(x, 0, -29.6 + (r() - 0.5) * 0.3, r() * 6.28, 0.9 + r() * 0.35)); for (let x = 35.4; x < 54; x += 1.0) bush.push(...turn(x, 0, -39.1 + (r() - 0.5) * 0.3, r() * 6.28, 0.95 + r() * 0.4)); for (let i = 0; i < 26; i++) { const a = i / 26 * 6.28; bush.push(...turn(37.4 + cos(a) * 8.2, 0, -5.2 + sin(a) * 1.3, r() * 6.28, 0.6 + r() * 0.4)); } for (let z = -28; z < 3; z += 1.0) bush.push(...turn(54.9, 0, z, r() * 6.28, 0.8 + r() * 0.3)); for (let i = 0; i < 14; i++) bush.push(...turn(-26 + r() * 13, 0, -13 + r() * 6.4, r() * 6.28, 0.6 + r() * 0.5));
  out.push({ name: 'bushes', mesh: B.chunks()[0], material: 'leaves', matrices: new Float32Array(bush), castShadow: false });
  return out;
}

// ---- the town ----------------------------------------------------------------------------------------------
export function town(V, EDGE) {
  const [x0, z0, x1, z1] = EDGE, r = rng(1234), F = 420, at = [0, 0];
  const flat = (mat, a, b, c, d, y, col, k = 1) => V.quad(mat, [[a, y, b], [c, y, b], [c, y, d], [a, y, d]], [0, 1, 0], [[a * k, b * k], [c * k, b * k], [c * k, d * k], [a * k, d * k]], col, at);
  // Grass right behind the fence, a path, then streets and lawns out to the horizon.
  const p = 2.2, s = 9.5, w = 7; // path, street offset, street width
  const ring = (mat, i, o, y, col) => { flat(mat, x0 - o, z0 - o, x1 + o, z0 - i, y, col); flat(mat, x0 - o, z1 + i, x1 + o, z1 + o, y, col); flat(mat, x0 - o, z0 - i, x0 - i, z1 + i, y, col); flat(mat, x1 + i, z0 - i, x1 + o, z1 + i, y, col); };
  ring('lawn', 0, 1.2, 0, [1, 1, 1, 1]); ring('path', 1.2, 1.2 + p, 0, [0.80, 0.77, 0.73, 1]); ring('lawn', 1.2 + p, s, 0, [1, 1, 1, 1]); ring('road', s, s + w, -0.02, [0.36, 0.36, 0.38, 1]); ring('path', s + w, s + w + 2, 0.02, [0.78, 0.76, 0.72, 1]); ring('lawn', s + w + 2, F, 0, [1, 0.98, 0.9, 1]);
  for (let x = x0 - 6; x < x1 + 6; x += 5) for (const z of [z0 - s - w / 2, z1 + s + w / 2]) flat('road', x, z - 0.07, x + 2.2, z + 0.07, -0.008, [0.92, 0.90, 0.84, 1]);
  // Houses: walls, a pitched roof, windows, a door. Late sun, so some windows glow.
  const house = (x, z, yaw, k) => {
    const A = [cos(yaw), 0, sin(yaw)], B = [-A[2], 0, A[0]], sx = 8 + r() * 4, sz = 7 + r() * 2, h = r() < 0.45 ? 5.6 : 3.2, rh = 2.2 + r() * 1.2, wall = [[0.88, 0.82, 0.72], [0.78, 0.50, 0.40], [0.72, 0.78, 0.80], [0.90, 0.88, 0.84], [0.84, 0.70, 0.50], [0.60, 0.68, 0.60]][r() * 6 | 0], roof = [[0.36, 0.26, 0.24], [0.30, 0.32, 0.36], [0.48, 0.28, 0.22]][r() * 3 | 0], c = [...wall, 1], P = (a, y, b) => [x + A[0] * a + B[0] * b, y, z + A[2] * a + B[2] * b];
    V.box('town', [x, h / 2, z], [sx, h, sz], c, yaw, { open: true }); const o = 0.5, u = [[0, 0], [1, 0], [1, 1], [0, 1]], l = hyp(sz / 2 + o, rh);
    for (const q of [-1, 1]) V.quad('town', [P(-sx / 2 - o, h - 0.1, q * (sz / 2 + o)), P(sx / 2 + o, h - 0.1, q * (sz / 2 + o)), P(sx / 2 + o, h + rh, 0), P(-sx / 2 - o, h + rh, 0)], [B[0] * q * rh / l, (sz / 2 + o) / l, B[2] * q * rh / l], u, [...roof, 1], [x, z]);
    for (const q of [-1, 1]) { const g = V.part('town', x, z), n = [A[0] * q, 0, A[2] * q], i = [P(q * sx / 2, h - 0.1, -sz / 2), P(q * sx / 2, h - 0.1, sz / 2), P(q * sx / 2, h + rh - 0.35, 0)].map(v => V.v(g, v, n, 0, 0, c)); q > 0 ? g.index.push(i[0], i[2], i[1]) : g.index.push(i[0], i[1], i[2]); }
    for (let y = 1.6; y < h; y += 2.7) for (let i = -1; i <= 1; i++) { const lit = r() < 0.3, col = lit ? [1, 0.80, 0.46, 1] : [0.20, 0.27, 0.34, 1], a = i * sx * 0.3, e = sz / 2 + 0.03; if (i === 0 && y < 2) { V.quad('town', [P(a - 0.55, 0, e), P(a + 0.55, 0, e), P(a + 0.55, 2.2, e), P(a - 0.55, 2.2, e)], [B[0], 0, B[2]], u, [0.42, 0.24, 0.16, 1], [x, z]); continue; } V.quad('town', [P(a - 0.72, y - 0.62, e), P(a + 0.72, y - 0.62, e), P(a + 0.72, y + 0.72, e), P(a - 0.72, y + 0.72, e)], [B[0], 0, B[2]], u, [0.95, 0.94, 0.90, 1], [x, z]); V.quad('town', [P(a - 0.62, y - 0.52, e + 0.02), P(a + 0.62, y - 0.52, e + 0.02), P(a + 0.62, y + 0.62, e + 0.02), P(a - 0.62, y + 0.62, e + 0.02)], [B[0], 0, B[2]], u, col, [x, z]); }
    V.box('town', P(sx * 0.28, h + rh * 0.7, -sz * 0.12), [0.7, 1.7, 0.7], [0.56, 0.34, 0.28, 1], yaw);
  };
  const d = s + w + 9; for (let x = x0 - 4; x < x1 + 8; x += 15.5) { house(x + r() * 2, z0 - d, 0, 0); house(x + r() * 2, z1 + d, Math.PI, 0); } for (let z = z0 + 4; z < z1; z += 16) { house(x0 - d, z + r() * 2, -Math.PI / 2, 0); house(x1 + d, z + r() * 2, Math.PI / 2, 0); }
  // Skyline: plain towers with rows of windows painted by the texture, and hills behind.
  for (let i = 0; i < 54; i++) { const a = -2.5 + i / 54 * 2.4 + (r() - 0.5) * 0.03, D = 300 + r() * 90, bump = Math.exp(-Math.pow((i - 34) / 10, 2)), h = 9 + r() * 13 + bump * (12 + r() * 32), w = 11 + r() * 13, g = 0.62 + r() * 0.24, c = [g, g * 0.97, g * 0.98, 1], x = Math.cos(a) * D, z = Math.sin(a) * D; const yaw = a + (r() - 0.5) * 0.5; V.box('tower', [x, h / 2, z], [w, h, w], c, yaw, { open: true, uv: 1 / 12 }); if (r() < 0.4) V.box('tower', [x, h + 3, z], [w * 0.5, 6, w * 0.5], c, yaw, { open: true, uv: 1 / 12 }); }
  const H = V.part('hills', 0, 0), n = 72; for (let i = 0; i <= n; i++) { const a = i / n * Math.PI * 2, h = 16 + 34 * noise(i * 0.35 % (n * 0.35), 4.4) + 16 * noise(i * 0.9, 9), D = 405, k = 0.8 + 0.3 * noise(i * 0.6, 1); const wrap = i % n; for (const [q, y] of [[D, -2], [D + 60, h * (wrap ? 1 : 1)]]) V.v(H, [Math.cos(a) * q, y, Math.sin(a) * q], [-Math.cos(a) * 0.6, 0.8, -Math.sin(a) * 0.6], i, y / 20, [0.62 * k, 0.56 * k, 0.36 * k, 1]); if (i) { const b = i * 2; H.index.push(b - 2, b - 1, b + 1, b - 2, b + 1, b); } }
}
