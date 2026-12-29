// Small vector, turn (quaternion) and matrix maths. Vectors are [x,y,z], turns [x,y,z,w],
// matrices are 16 numbers, column by column, ready for WebGL. Everything returns a new array
// unless it takes `out`.
export const PI = Math.PI, TAU = PI * 2;
export const clamp = (x, a = 0, b = 1) => x < a ? a : x > b ? b : x;
export const lerp = (a, b, t) => a + (b - a) * t;
export const smooth = (a, b, x) => { const t = clamp((x - a) / (b - a)); return t * t * (3 - 2 * t); };
/** Moves a towards b the same way at any frame rate. rate: higher is quicker (1/seconds). */
export const damp = (a, b, rate, dt) => b + (a - b) * Math.exp(-rate * dt);
export const wrapAngle = a => { a = (a + PI) % TAU; return a < 0 ? a + PI : a - PI; };
/** Repeatable random numbers. */
export const rng = seed => () => { seed = seed + 0x6D2B79F5 | 0; let t = Math.imul(seed ^ seed >>> 15, 1 | seed); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };

export const v3 = {
  add: (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]],
  sub: (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]],
  mul: (a, s) => [a[0] * s, a[1] * s, a[2] * s],
  mad: (a, b, s) => [a[0] + b[0] * s, a[1] + b[1] * s, a[2] + b[2] * s],
  dot: (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2],
  cross: (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]],
  len: a => Math.hypot(a[0], a[1], a[2]),
  dist: (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]),
  norm: a => { const l = Math.hypot(a[0], a[1], a[2]); return l > 1e-9 ? [a[0] / l, a[1] / l, a[2] / l] : [0, 0, 0]; },
  lerp: (a, b, t) => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t],
  /** The part of a that lies flat on the plane facing n (n is one long). */
  flat: (a, n) => { const d = v3.dot(a, n); return [a[0] - n[0] * d, a[1] - n[1] * d, a[2] - n[2] * d]; },
};

export const quat = {
  id: () => [0, 0, 0, 1],
  axis: (a, r) => { const s = Math.sin(r / 2); return [a[0] * s, a[1] * s, a[2] * s, Math.cos(r / 2)]; },
  x: r => [Math.sin(r / 2), 0, 0, Math.cos(r / 2)],
  y: r => [0, Math.sin(r / 2), 0, Math.cos(r / 2)],
  z: r => [0, 0, Math.sin(r / 2), Math.cos(r / 2)],
  /** Turn b first, then a. */
  mul: (a, b) => [
    a[3] * b[0] + a[0] * b[3] + a[1] * b[2] - a[2] * b[1],
    a[3] * b[1] - a[0] * b[2] + a[1] * b[3] + a[2] * b[0],
    a[3] * b[2] + a[0] * b[1] - a[1] * b[0] + a[2] * b[3],
    a[3] * b[3] - a[0] * b[0] - a[1] * b[1] - a[2] * b[2]],
  inv: q => [-q[0], -q[1], -q[2], q[3]],
  norm: q => { const l = Math.hypot(q[0], q[1], q[2], q[3]) || 1; return [q[0] / l, q[1] / l, q[2] / l, q[3] / l]; },
  rot: (q, v) => {
    const [x, y, z, w] = q, a = 2 * (y * v[2] - z * v[1]), b = 2 * (z * v[0] - x * v[2]), c = 2 * (x * v[1] - y * v[0]);
    return [v[0] + w * a + y * c - z * b, v[1] + w * b + z * a - x * c, v[2] + w * c + x * b - y * a];
  },
  slerp: (a, b, t) => {
    let d = a[0] * b[0] + a[1] * b[1] + a[2] * b[2] + a[3] * b[3], s = 1;
    if (d < 0) { d = -d; s = -1; }
    let p = 1 - t, q = t * s;
    if (d < 0.9995) { const o = Math.acos(d), n = Math.sin(o); p = Math.sin((1 - t) * o) / n; q = Math.sin(t * o) / n * s; }
    return quat.norm([a[0] * p + b[0] * q, a[1] * p + b[1] * q, a[2] * p + b[2] * q, a[3] * p + b[3] * q]);
  },
  /** The smallest turn that takes direction a to direction b (both one long). */
  between: (a, b) => {
    const d = v3.dot(a, b);
    if (d < -0.999999) { const n = v3.norm(Math.abs(a[0]) < 0.9 ? v3.cross(a, [1, 0, 0]) : v3.cross(a, [0, 1, 0])); return [n[0], n[1], n[2], 0]; }
    const c = v3.cross(a, b); return quat.norm([c[0], c[1], c[2], 1 + d]);
  },
  /** From three axes that are one long and at right angles: where +X, +Y and +Z go. */
  basis: (x, y, z) => {
    const t = x[0] + y[1] + z[2];
    if (t > 0) { const s = Math.sqrt(t + 1) * 2; return [(y[2] - z[1]) / s, (z[0] - x[2]) / s, (x[1] - y[0]) / s, s / 4]; }
    if (x[0] > y[1] && x[0] > z[2]) { const s = Math.sqrt(1 + x[0] - y[1] - z[2]) * 2; return [s / 4, (y[0] + x[1]) / s, (z[0] + x[2]) / s, (y[2] - z[1]) / s]; }
    if (y[1] > z[2]) { const s = Math.sqrt(1 + y[1] - x[0] - z[2]) * 2; return [(y[0] + x[1]) / s, s / 4, (z[1] + y[2]) / s, (z[0] - x[2]) / s]; }
    const s = Math.sqrt(1 + z[2] - x[0] - y[1]) * 2; return [(z[0] + x[2]) / s, (z[1] + y[2]) / s, s / 4, (x[1] - y[0]) / s];
  },
  /** Facing: +Z towards `fwd` as nearly as `up` (+Y, exact) allows. */
  look: (fwd, up) => { const y = v3.norm(up), x = v3.norm(v3.cross(y, fwd)); return quat.basis(x, y, v3.cross(x, y)); },
  /** As axis times angle, and back. */
  toVec: q => { if (q[3] < 0) q = [-q[0], -q[1], -q[2], -q[3]]; const s = Math.hypot(q[0], q[1], q[2]); if (s < 1e-9) return [0, 0, 0]; const a = 2 * Math.atan2(s, q[3]) / s; return [q[0] * a, q[1] * a, q[2] * a]; },
  fromVec: v => { const a = v3.len(v); return a < 1e-9 ? [0, 0, 0, 1] : quat.axis([v[0] / a, v[1] / a, v[2] / a], a); },
};

export const mat4 = {
  id: () => new Float32Array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]),
  /** Move p, turn q, size s (a number or [x,y,z]). */
  trs: (p, q = [0, 0, 0, 1], s = 1, out = new Float32Array(16)) => {
    const [x, y, z, w] = q, [a, b, c] = typeof s === 'number' ? [s, s, s] : s;
    out[0] = (1 - 2 * (y * y + z * z)) * a; out[1] = 2 * (x * y + z * w) * a; out[2] = 2 * (x * z - y * w) * a; out[3] = 0;
    out[4] = 2 * (x * y - z * w) * b; out[5] = (1 - 2 * (x * x + z * z)) * b; out[6] = 2 * (y * z + x * w) * b; out[7] = 0;
    out[8] = 2 * (x * z + y * w) * c; out[9] = 2 * (y * z - x * w) * c; out[10] = (1 - 2 * (x * x + y * y)) * c; out[11] = 0;
    out[12] = p[0]; out[13] = p[1]; out[14] = p[2]; out[15] = 1; return out;
  },
  mul: (a, b, out = new Float32Array(16)) => {
    for (let c = 0; c < 16; c += 4) { const x = b[c], y = b[c + 1], z = b[c + 2], w = b[c + 3]; for (let r = 0; r < 4; r++) out[c + r] = a[r] * x + a[4 + r] * y + a[8 + r] * z + a[12 + r] * w; }
    return out; // out must not be a or b
  },
  point: (m, v) => [m[0] * v[0] + m[4] * v[1] + m[8] * v[2] + m[12], m[1] * v[0] + m[5] * v[1] + m[9] * v[2] + m[13], m[2] * v[0] + m[6] * v[1] + m[10] * v[2] + m[14]],
  inv: (m, o = new Float32Array(16)) => {
    const [a, b, c, d, e, f, g, h, i, j, k, l, n, p, q, r] = m;
    const A = a * f - b * e, B = a * g - c * e, C = a * h - d * e, D = b * g - c * f, E = b * h - d * f, F = c * h - d * g;
    const G = i * p - j * n, H = i * q - k * n, I = i * r - l * n, J = j * q - k * p, K = j * r - l * p, L = k * r - l * q;
    const t = 1 / (A * L - B * K + C * J + D * I - E * H + F * G);
    o.set([(f * L - g * K + h * J) * t, (c * K - b * L - d * J) * t, (p * F - q * E + r * D) * t, (k * E - j * F - l * D) * t,
      (g * I - e * L - h * H) * t, (a * L - c * I + d * H) * t, (q * C - n * F - r * B) * t, (i * F - k * C + l * B) * t,
      (e * K - f * I + h * G) * t, (b * I - a * K - d * G) * t, (n * E - p * C + r * A) * t, (j * C - i * E - l * A) * t,
      (f * H - e * J - g * G) * t, (a * J - b * H + c * G) * t, (p * B - n * D - q * A) * t, (i * D - j * B + k * A) * t]);
    return o;
  },
  perspective: (fovY, aspect, near, far) => { const f = 1 / Math.tan(fovY / 2), d = 1 / (near - far); return new Float32Array([f / aspect, 0, 0, 0, 0, f, 0, 0, 0, 0, (far + near) * d, -1, 0, 0, 2 * far * near * d, 0]); },
  ortho: (l, r, b, t, n, f) => new Float32Array([2 / (r - l), 0, 0, 0, 0, 2 / (t - b), 0, 0, 0, 0, -2 / (f - n), 0, -(r + l) / (r - l), -(t + b) / (t - b), -(f + n) / (f - n), 1]),
  /** View matrix (world to camera). The camera looks down its own -Z. */
  view: (eye, at, up = [0, 1, 0]) => {
    const z = v3.norm(v3.sub(eye, at)), x = v3.norm(v3.cross(up, z)), y = v3.cross(z, x);
    return new Float32Array([x[0], y[0], z[0], 0, x[1], y[1], z[1], 0, x[2], y[2], z[2], 0, -v3.dot(x, eye), -v3.dot(y, eye), -v3.dot(z, eye), 1]);
  },
};
