// Small mesh builders. Pure: no window, no WebGL, so Node can use them too.
// Every builder returns {pos, nor, uv, index}: Float32Arrays, and a Uint32Array of triangles
// that go counter-clockwise seen from outside. uv is in metres unless `unit:true` (then 0..1),
// so one texture keeps the same size on every shape.
import { v3 } from '../core/math.js';

const pack = (pos, nor, uv, index) => ({ pos: new Float32Array(pos), nor: new Float32Array(nor), uv: new Float32Array(uv), index: new Uint32Array(index) });

/** A flat sheet w (x) by d (z), facing up, cut into nx by nz squares. height(x,z) can bend it. */
export function plane(w, d = w, nx = 1, nz = 1, { height = null, unit = false } = {}) {
  const pos = [], nor = [], uv = [], index = [];
  for (let j = 0; j <= nz; j++) for (let i = 0; i <= nx; i++) {
    const u = i / nx, v = j / nz, x = (u - 0.5) * w, z = (v - 0.5) * d;
    pos.push(x, height ? height(x, z) : 0, z); nor.push(0, 1, 0); uv.push(unit ? u : u * w, unit ? v : v * d);
  }
  for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) {
    const a = j * (nx + 1) + i, b = a + 1, c = a + nx + 1, e = c + 1;
    index.push(a, c, b, b, c, e);
  }
  const m = pack(pos, nor, uv, index);
  return height ? computeNormals(m) : m;
}

// The six faces of a cube: [direction out, across, up]
const FACES = [
  [[1, 0, 0], [0, 0, -1], [0, 1, 0]], [[-1, 0, 0], [0, 0, 1], [0, 1, 0]],
  [[0, 1, 0], [1, 0, 0], [0, 0, -1]], [[0, -1, 0], [1, 0, 0], [0, 0, 1]],
  [[0, 0, 1], [1, 0, 0], [0, 1, 0]], [[0, 0, -1], [-1, 0, 0], [0, 1, 0]],
];
const along = (axis, s) => Math.abs(axis[0]) * s[0] + Math.abs(axis[1]) * s[1] + Math.abs(axis[2]) * s[2];

/** size [x,y,z], middle at 0. */
export function box(size, { unit = false } = {}) {
  const pos = [], nor = [], uv = [], index = [], h = size.map(s => s / 2);
  for (const [n, a, b] of FACES) {
    const w = along(a, h), t = along(b, h), o = along(n, h), k = pos.length / 3;
    for (const [x, y] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) {
      for (let i = 0; i < 3; i++) { pos.push(n[i] * o + a[i] * x * w + b[i] * y * t); nor.push(n[i]); }
      uv.push(unit ? (x + 1) / 2 : (x + 1) * w, unit ? (1 - y) / 2 : (1 - y) * t);
    }
    index.push(k, k + 1, k + 2, k, k + 2, k + 3);
  }
  return pack(pos, nor, uv, index);
}

/** A box with round edges of radius r, `seg` steps round each quarter. */
export function roundedBox(size, r = 0.02, seg = 3, { unit = false } = {}) {
  const h = size.map(s => s / 2); r = Math.min(r, h[0], h[1], h[2]);
  // Places along one side: close together at the two rounded ends. As tangents, so steps are even.
  const steps = half => {
    const a = [], c = half - r;
    for (let i = 0; i <= seg; i++) a.push(-c - r * Math.tan((1 - i / seg) * Math.PI / 4));
    for (let i = 0; i <= seg; i++) a.push(c + r * Math.tan(i / seg * Math.PI / 4));
    return a;
  };
  const pos = [], nor = [], uv = [], index = [];
  for (const [n, a, b] of FACES) {
    const w = along(a, h), t = along(b, h), o = along(n, h), xs = steps(w), ys = steps(t), k = pos.length / 3, m = xs.length;
    for (const y of ys) for (const x of xs) {
      const q = [0, 1, 2].map(i => n[i] * o + a[i] * x + b[i] * y);
      const c = q.map((v, i) => Math.max(r - h[i], Math.min(h[i] - r, v)));
      let d = v3.norm(v3.sub(q, c)); if (!d[0] && !d[1] && !d[2]) d = n;
      pos.push(c[0] + d[0] * r, c[1] + d[1] * r, c[2] + d[2] * r); nor.push(...d);
      uv.push(unit ? (x + w) / (2 * w) : x + w, unit ? (t - y) / (2 * t) : t - y);
    }
    for (let j = 0; j < ys.length - 1; j++) for (let i = 0; i < m - 1; i++) {
      const p = k + j * m + i; index.push(p, p + 1, p + m + 1, p, p + m + 1, p + m);
    }
  }
  return pack(pos, nor, uv, index);
}

/** Standing on its axis (+Y), middle at 0. r2 is the top radius. */
export function cylinder(r, height, seg = 24, { r2 = r, caps = true, rows = 1, unit = false } = {}) {
  const h = height / 2, slope = (r - r2) / height, pos = [], nor = [], uv = [], index = [];
  for (let j = 0; j <= rows; j++) for (let i = 0; i <= seg; i++) {
    const t = j / rows, a = i / seg * Math.PI * 2, R = r + (r2 - r) * t, n = v3.norm([Math.sin(a), slope, Math.cos(a)]);
    pos.push(Math.sin(a) * R, -h + height * t, Math.cos(a) * R); nor.push(...n);
    uv.push(unit ? i / seg : a * r, unit ? 1 - t : height * (1 - t));
  }
  for (let j = 0; j < rows; j++) for (let i = 0; i < seg; i++) { const a = j * (seg + 1) + i, b = a + seg + 1; index.push(a, a + 1, b + 1, a, b + 1, b); }
  if (caps) for (const [y, R, s] of [[-h, r, -1], [h, r2, 1]]) if (R > 1e-6) {
    const k = pos.length / 3; pos.push(0, y, 0); nor.push(0, s, 0); uv.push(unit ? 0.5 : 0, unit ? 0.5 : 0);
    for (let i = 0; i <= seg; i++) {
      const a = i / seg * Math.PI * 2, x = Math.sin(a), z = Math.cos(a);
      pos.push(x * R, y, z * R); nor.push(0, s, 0); uv.push(unit ? 0.5 + x / 2 : x * R, unit ? 0.5 + z / 2 : z * R);
      if (i < seg) s > 0 ? index.push(k, k + 1 + i, k + 2 + i) : index.push(k, k + 2 + i, k + 1 + i);
    }
  }
  return pack(pos, nor, uv, index);
}

/** A round tube along points [[x,y,z],..]. r is a number, or one per point. The frame is carried
 *  along the line without twisting, so stripes stay straight. */
export function tube(points, r = 0.025, seg = 10, { closed = false, caps = true, unit = false } = {}) {
  const n = points.length, rad = i => typeof r === 'number' ? r : r[i], pos = [], nor = [], uv = [], index = [];
  const dir = i => {
    const a = closed ? points[(i - 1 + n) % n] : points[Math.max(0, i - 1)], b = closed ? points[(i + 1) % n] : points[Math.min(n - 1, i + 1)];
    return v3.norm(v3.sub(b, a));
  };
  const last = closed ? n : n - 1;
  // carry a sideways direction along the line
  const side = []; let t0 = dir(0), s = v3.norm(v3.cross(Math.abs(t0[1]) < 0.95 ? [0, 1, 0] : [1, 0, 0], t0));
  for (let i = 0; i <= last; i++) { const t = dir(i % n); s = v3.norm(v3.flat(s, t)); side.push(s); }
  let fix = 0; // a closed line comes back turned: spread that turn over the whole length
  if (closed) { const t = dir(0), a = side[0], b = side[last]; fix = Math.atan2(v3.dot(v3.cross(b, a), t), v3.dot(a, b)); }
  let len = 0, total = 0;
  for (let i = 1; i <= last; i++) total += v3.dist(points[i % n], points[i - 1]);
  for (let i = 0; i <= last; i++) {
    const p = points[i % n], t = dir(i % n), R = rad(i % n); if (i) len += v3.dist(p, points[i - 1]);
    const x = side[i], y = v3.cross(t, x), turn = fix * i / last;
    for (let k = 0; k <= seg; k++) {
      const a = k / seg * Math.PI * 2 + turn, c = Math.cos(a), d = Math.sin(a), m = [x[0] * c + y[0] * d, x[1] * c + y[1] * d, x[2] * c + y[2] * d];
      pos.push(p[0] + m[0] * R, p[1] + m[1] * R, p[2] + m[2] * R); nor.push(...m);
      uv.push(unit ? k / seg : k / seg * Math.PI * 2 * R, unit ? len / total : len);
    }
  }
  const m = seg + 1;
  for (let i = 0; i < last; i++) for (let k = 0; k < seg; k++) { const a = i * m + k, b = a + m; index.push(a, a + 1, b + 1, a, b + 1, b); }
  if (caps && !closed) for (const end of [0, last]) {
    const t = v3.mul(dir(end), end ? 1 : -1), k = pos.length / 3, from = end * m;
    pos.push(...points[end]); nor.push(...t); uv.push(0, 0);
    for (let i = 0; i <= seg; i++) { pos.push(pos[(from + i) * 3], pos[(from + i) * 3 + 1], pos[(from + i) * 3 + 2]); nor.push(...t); uv.push(uv[(from + i) * 2], 0); }
    for (let i = 0; i < seg; i++) end ? index.push(k, k + 1 + i, k + 2 + i) : index.push(k, k + 2 + i, k + 1 + i);
  }
  return pack(pos, nor, uv, index);
}

/** Spins an outline [[radius, y],..] (from the bottom up) round +Y. Corners sharper than `crease`
 *  degrees stay hard. */
export function lathe(outline, seg = 24, { crease = 40, unit = false } = {}) {
  const pos = [], nor = [], uv = [], index = [], rows = [];
  const edge = i => { const a = outline[i], b = outline[i + 1]; const x = b[1] - a[1], y = a[0] - b[0], l = Math.hypot(x, y) || 1; return [x / l, y / l]; };
  let len = 0; const cos = Math.cos(crease * Math.PI / 180);
  for (let i = 0; i < outline.length; i++) {
    const [R, y] = outline[i]; if (i) len += Math.hypot(R - outline[i - 1][0], y - outline[i - 1][1]);
    const a = i ? edge(i - 1) : null, b = i < outline.length - 1 ? edge(i) : null;
    if (a && b && a[0] * b[0] + a[1] * b[1] < cos) rows.push([R, y, a, len, false], [R, y, b, len, true]);
    else { const n = a && b ? [a[0] + b[0], a[1] + b[1]] : a || b, l = Math.hypot(...n) || 1; rows.push([R, y, [n[0] / l, n[1] / l], len, i > 0 ? null : true]); }
  }
  for (const [R, y, n, l] of rows) for (let k = 0; k <= seg; k++) {
    const a = k / seg * Math.PI * 2, s = Math.sin(a), c = Math.cos(a);
    pos.push(s * R, y, c * R); nor.push(s * n[0], n[1], c * n[0]); uv.push(unit ? k / seg : a * R, unit ? 1 - l / len : len - l);
  }
  const m = seg + 1;
  for (let j = 0; j < rows.length - 1; j++) {
    if (rows[j + 1][4] === true) continue; // the two rows of a hard corner share a place
    for (let k = 0; k < seg; k++) {
      const a = j * m + k, b = a + m;
      if (rows[j][0] > 1e-6) index.push(a, a + 1, b + 1);
      if (rows[j + 1][0] > 1e-6) index.push(a, b + 1, b);
    }
  }
  return pack(pos, nor, uv, index);
}

export function sphere(r = 1, seg = 32, rings = Math.max(3, seg >> 1), { unit = false } = {}) {
  const pos = [], nor = [], uv = [], index = [], m = seg + 1;
  for (let j = 0; j <= rings; j++) for (let i = 0; i <= seg; i++) {
    const b = j / rings * Math.PI, a = i / seg * Math.PI * 2, n = [Math.sin(b) * Math.sin(a), Math.cos(b), Math.sin(b) * Math.cos(a)];
    pos.push(n[0] * r, n[1] * r, n[2] * r); nor.push(...n); uv.push(unit ? i / seg : a * r, unit ? j / rings : b * r);
  }
  for (let j = 0; j < rings; j++) for (let i = 0; i < seg; i++) {
    const a = j * m + i, b = a + m;
    if (j) index.push(a, b, a + 1);
    if (j < rings - 1) index.push(a + 1, b, b + 1);
  }
  return pack(pos, nor, uv, index);
}

/** New smooth normals from the triangles, wide corners counting more. weld: corners in the same place
 *  share one normal even when they are separate (uv seams). Changes the mesh and returns it. */
export function computeNormals(mesh, { weld = false } = {}) {
  const { pos, index } = mesh, n = pos.length / 3, out = new Float32Array(pos.length);
  let same = null;
  if (weld) {
    const seen = new Map(); same = new Uint32Array(n);
    for (let i = 0; i < n; i++) {
      const k = Math.round(pos[i * 3] * 1e4) + ',' + Math.round(pos[i * 3 + 1] * 1e4) + ',' + Math.round(pos[i * 3 + 2] * 1e4);
      if (!seen.has(k)) seen.set(k, i); same[i] = seen.get(k);
    }
  }
  const P = i => [pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]];
  for (let t = 0; t < index.length; t += 3) {
    const v = [index[t], index[t + 1], index[t + 2]], p = v.map(P), f = v3.norm(v3.cross(v3.sub(p[1], p[0]), v3.sub(p[2], p[0])));
    for (let c = 0; c < 3; c++) {
      const a = v3.norm(v3.sub(p[(c + 1) % 3], p[c])), b = v3.norm(v3.sub(p[(c + 2) % 3], p[c]));
      const w = Math.acos(Math.max(-1, Math.min(1, v3.dot(a, b)))), i = same ? same[v[c]] : v[c];
      out[i * 3] += f[0] * w; out[i * 3 + 1] += f[1] * w; out[i * 3 + 2] += f[2] * w;
    }
  }
  for (let i = 0; i < n; i++) {
    const s = same ? same[i] : i; if (s !== i) { out[i * 3] = out[s * 3]; out[i * 3 + 1] = out[s * 3 + 1]; out[i * 3 + 2] = out[s * 3 + 2]; continue; }
    const l = Math.hypot(out[i * 3], out[i * 3 + 1], out[i * 3 + 2]) || 1;
    out[i * 3] /= l; out[i * 3 + 1] /= l; out[i * 3 + 2] /= l;
  }
  mesh.nor = out; return mesh;
}

/** Moves, turns and scales a mesh by a matrix (16 numbers). Returns a new one. */
export function transform(mesh, m) {
  const pos = new Float32Array(mesh.pos.length), nor = mesh.nor && new Float32Array(mesh.nor.length), { pos: p, nor: q } = mesh;
  const s = [0, 4, 8].map(c => m[c] * m[c] + m[c + 1] * m[c + 1] + m[c + 2] * m[c + 2]); // uneven scales: divide normals by it
  for (let i = 0; i < p.length; i += 3) for (let r = 0; r < 3; r++) {
    pos[i + r] = m[r] * p[i] + m[4 + r] * p[i + 1] + m[8 + r] * p[i + 2] + m[12 + r];
    if (nor) nor[i + r] = m[r] * q[i] / s[0] + m[4 + r] * q[i + 1] / s[1] + m[8 + r] * q[i + 2] / s[2];
  }
  if (nor) for (let i = 0; i < nor.length; i += 3) { const l = Math.hypot(nor[i], nor[i + 1], nor[i + 2]) || 1; nor[i] /= l; nor[i + 1] /= l; nor[i + 2] /= l; }
  let index = mesh.index; // a mirror image turns triangles inside out: turn them back
  const det = m[0] * (m[5] * m[10] - m[6] * m[9]) - m[4] * (m[1] * m[10] - m[2] * m[9]) + m[8] * (m[1] * m[6] - m[2] * m[5]);
  if (det < 0) { index = index.slice(); for (let i = 0; i < index.length; i += 3) { const t = index[i]; index[i] = index[i + 1]; index[i + 1] = t; } }
  return { ...mesh, pos, nor, index };
}

/** One colour for every corner: rgb 0..1 as sRGB, shade is the baked light (1 open, 0 dark). */
export function paint(mesh, rgb = [1, 1, 1], shade = 1) {
  const n = mesh.pos.length / 3, color = new Uint8Array(n * 4), c = [...rgb.slice(0, 3), shade].map(x => Math.round(Math.max(0, Math.min(1, x)) * 255));
  for (let i = 0; i < n * 4; i++) color[i] = c[i & 3];
  return { ...mesh, color };
}

/** Several meshes as one. What only some of them have is filled in (white colour, bone 0). */
export function merge(list) {
  list = list.filter(Boolean);
  const n = list.reduce((s, m) => s + m.pos.length / 3, 0), has = k => list.some(m => m[k]);
  const out = { pos: new Float32Array(n * 3), nor: new Float32Array(n * 3), index: new Uint32Array(list.reduce((s, m) => s + m.index.length, 0)) };
  if (has('uv')) out.uv = new Float32Array(n * 2);
  if (has('color')) out.color = new Uint8Array(n * 4).fill(255);
  if (has('joints')) { out.joints = new Uint8Array(n * 4); out.weights = new Float32Array(n * 4); }
  let v = 0, t = 0;
  for (const m of list) {
    const c = m.pos.length / 3;
    out.pos.set(m.pos, v * 3); if (m.nor) out.nor.set(m.nor, v * 3);
    if (m.uv) out.uv.set(m.uv, v * 2); if (m.color) out.color.set(m.color, v * 4);
    if (out.joints) {
      if (m.joints) { out.joints.set(m.joints, v * 4); const k = m.weights instanceof Uint8Array ? 1 / 255 : 1; for (let i = 0; i < c * 4; i++) out.weights[v * 4 + i] = m.weights[i] * k; }
      else for (let i = 0; i < c; i++) out.weights[(v + i) * 4] = 1;
    }
    for (let i = 0; i < m.index.length; i++) out.index[t + i] = m.index[i] + v;
    v += c; t += m.index.length;
  }
  return out;
}
