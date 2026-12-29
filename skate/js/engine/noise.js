// Noise for textures, clouds and hair. Pure: runs in Node. Coordinates are in cells: noise at whole
// numbers is a grid point. Give `period` (whole number of cells) and the pattern repeats without a seam.

const hash = (x, y, s) => { // three whole numbers to one mixed 32 bit number
  let h = Math.imul(x, 0x27d4eb2d) ^ Math.imul(y, 0x165667b1) ^ Math.imul(s + 1, 0x9e3779b1);
  h = Math.imul(h ^ h >>> 15, 0x85ebca6b); h = Math.imul(h ^ h >>> 13, 0xc2b2ae35); return (h ^ h >>> 16) >>> 0;
};
/** A steady random number 0..1 for a whole-number place. */
export const random2 = (x, y = 0, seed = 0) => hash(x | 0, y | 0, seed | 0) / 4294967296;
const wrap = (i, p) => p ? ((i % p) + p) % p : i;
const ease = t => t * t * t * (t * (t * 6 - 15) + 10);

/** Smoothly joined random values, 0..1. */
export function value2(x, y, seed = 0, period = 0) {
  const i = Math.floor(x), j = Math.floor(y), u = ease(x - i), v = ease(y - j);
  const a = wrap(i, period), b = wrap(i + 1, period), c = wrap(j, period), d = wrap(j + 1, period);
  const p = random2(a, c, seed), q = random2(b, c, seed), r = random2(a, d, seed), s = random2(b, d, seed);
  return p + (q - p) * u + (r - p) * v + (p - q - r + s) * u * v;
}

/** Gradient noise, about -1..1, no blocky look. */
export function grad2(x, y, seed = 0, period = 0) {
  const i = Math.floor(x), j = Math.floor(y), fx = x - i, fy = y - j, u = ease(fx), v = ease(fy);
  const g = (cx, cy, dx, dy) => { const a = hash(wrap(cx, period), wrap(cy, period), seed) * (Math.PI * 2 / 4294967296); return Math.cos(a) * dx + Math.sin(a) * dy; };
  const p = g(i, j, fx, fy), q = g(i + 1, j, fx - 1, fy), r = g(i, j + 1, fx, fy - 1), s = g(i + 1, j + 1, fx - 1, fy - 1);
  return (p + (q - p) * u + (r - p) * v + (p - q - r + s) * u * v) * 1.5;
}

/** Layers of gradient noise, each twice as fine. About -1..1. `ridge` makes sharp crests (cracks, veins). */
export function fbm2(x, y, { seed = 0, octaves = 5, gain = 0.5, period = 0, ridge = false } = {}) {
  let sum = 0, amp = 1, all = 0, f = 1;
  for (let o = 0; o < octaves; o++) {
    const n = grad2(x * f, y * f, seed + o * 17, period * f);
    sum += (ridge ? 1 - 2 * Math.abs(n) : n) * amp; all += amp; amp *= gain; f *= 2;
  }
  return sum / all;
}

/** Cells (stones, bubbles): distance to the nearest and the second nearest point, and a number for the cell. */
export function cell2(x, y, seed = 0, period = 0) {
  const i = Math.floor(x), j = Math.floor(y); let a = 9, b = 9, id = 0;
  for (let q = -1; q <= 1; q++) for (let p = -1; p <= 1; p++) {
    const cx = wrap(i + p, period), cy = wrap(j + q, period);
    const d = Math.hypot(i + p + random2(cx, cy, seed) - x, j + q + random2(cx, cy, seed + 1) - y);
    if (d < a) { b = a; a = d; id = random2(cx, cy, seed + 2); } else if (d < b) b = d;
  }
  return { near: a, second: b, id };
}

/** Fills a w by h picture of numbers: fn(u, v, x, y), u and v 0..1. */
export function field(w, h, fn) {
  const out = new Float32Array(w * h);
  for (let y = 0, i = 0; y < h; y++) for (let x = 0; x < w; x++) out[i++] = fn((x + 0.5) / w, (y + 0.5) / h, x, y);
  return out;
}

/** Turns heights into a normal map {w, h, data} for E.texture(.., {srgb:false}). strength: how many pixels
 *  high a height of 1 is. Red leans along +u, green along +v (down the picture), as the engine wants. */
export function normalFromHeight(height, w, h, strength = 2, { repeat = true } = {}) {
  const data = new Uint8Array(w * h * 4), at = (x, y) => height[(repeat ? (y + h) % h : Math.max(0, Math.min(h - 1, y))) * w + (repeat ? (x + w) % w : Math.max(0, Math.min(w - 1, x)))];
  for (let y = 0, i = 0; y < h; y++) for (let x = 0; x < w; x++, i += 4) {
    const l = at(x - 1, y), r = at(x + 1, y), t = at(x, y - 1), b = at(x, y + 1); // round corners count half
    const dx = (r - l) * 0.25 + (at(x + 1, y - 1) + at(x + 1, y + 1) - at(x - 1, y - 1) - at(x - 1, y + 1)) * 0.125;
    const dy = (b - t) * 0.25 + (at(x - 1, y + 1) + at(x + 1, y + 1) - at(x - 1, y - 1) - at(x + 1, y - 1)) * 0.125;
    const nx = -dx * strength, ny = -dy * strength, k = 1 / Math.hypot(nx, ny, 1);
    data[i] = Math.round((nx * k * 0.5 + 0.5) * 255); data[i + 1] = Math.round((ny * k * 0.5 + 0.5) * 255); data[i + 2] = Math.round((k * 0.5 + 0.5) * 255); data[i + 3] = 255;
  }
  return { w, h, data };
}

/** The same from a grey canvas (brighter is higher). Browser only when called. */
export function normalFromCanvas(canvas, strength = 2, opts) {
  const { width: w, height: h } = canvas, px = canvas.getContext('2d').getImageData(0, 0, w, h).data, g = new Float32Array(w * h);
  for (let i = 0; i < g.length; i++) g[i] = (px[i * 4] + px[i * 4 + 1] + px[i * 4 + 2]) / 765;
  return normalFromHeight(g, w, h, strength, opts);
}

/** Tight curls for hair shells, repeating: red is how tall the hair is there, green and blue the lean of
 *  its surface, alpha a tone 0..1 per curl. Many small open rings are laid over each other. */
export function curls(size = 256, { seed = 7, count = 1500, ring = 0.017, thick = 0.0062 } = {}) {
  const top = new Float32Array(size * size), tone = new Float32Array(size * size).fill(0.5);
  let n = 0; const rnd = () => random2(n++, 0, seed);
  for (let k = 0; k < count; k++) {
    const cx = rnd() * size, cy = rnd() * size, R = ring * size * (0.55 + rnd() * 0.75), T = thick * size * (0.7 + rnd() * 0.6);
    const lift = 0.35 + 0.65 * Math.pow(k / count, 0.8), from = rnd() * 6.283, open = 3.6 + rnd() * 2.6, shade = rnd(), squash = 0.7 + rnd() * 0.3, reach = Math.ceil(R + T);
    for (let y = -reach; y <= reach; y++) for (let x = -reach; x <= reach; x++) {
      const px = Math.floor(cx) + x, py = Math.floor(cy) + y, dx = px + 0.5 - cx, dy = (py + 0.5 - cy) / squash, d = Math.abs(Math.hypot(dx, dy) - R);
      if (d > T) continue;
      let a = Math.atan2(dy, dx) - from; a -= Math.floor(a / 6.283) * 6.283; if (a > open) continue; // the ring is open and climbs
      const e = d / T, z = lift * (0.62 + 0.38 * a / open) * Math.sqrt(1 - e * e * 0.85), i = wrap(py, size) * size + wrap(px, size);
      if (z > top[i]) { top[i] = z; tone[i] = shade; }
    }
  }
  const nm = normalFromHeight(top, size, size, 5).data, data = new Uint8Array(size * size * 4);
  for (let i = 0; i < size * size; i++) { data[i * 4] = Math.round(Math.min(1, top[i]) * 255); data[i * 4 + 1] = nm[i * 4]; data[i * 4 + 2] = nm[i * 4 + 1]; data[i * 4 + 3] = Math.round(tone[i] * 255); }
  return { w: size, h: size, data };
}
