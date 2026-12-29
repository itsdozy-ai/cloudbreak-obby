// Sine, cosine and friends made only from + - * / and sqrt. Browsers may give very slightly
// different answers for Math.sin; these are the same to the last bit everywhere, so the park
// has exactly the same points on every device and the baked shade always fits.
const P1 = 1.5707963267341256, P2 = 6.077100506506192e-11; // a quarter turn in two parts
function core(x) {
  const k = Math.round(x / 1.5707963267948966), r = (x - k * P1) - k * P2, q = r * r;
  const s = r * (1 - q / 6 * (1 - q / 20 * (1 - q / 42 * (1 - q / 72 * (1 - q / 110 * (1 - q / 156 * (1 - q / 210)))))));
  const c = 1 - q / 2 * (1 - q / 12 * (1 - q / 30 * (1 - q / 56 * (1 - q / 90 * (1 - q / 132 * (1 - q / 182 * (1 - q / 240)))))));
  return [k & 3, s, c];
}
export function sin(x) { const [k, s, c] = core(x); return k === 0 ? s : k === 1 ? c : k === 2 ? -s : -c; }
export function cos(x) { const [k, s, c] = core(x); return k === 0 ? c : k === 1 ? -s : k === 2 ? -c : s; }
export const tan = x => sin(x) / cos(x);
function atan(x) {
  let m = 1;
  for (let i = 0; i < 3; i++) { x = x / (1 + Math.sqrt(1 + x * x)); m *= 2; } // halve the angle three times, then a short series
  const q = x * x; let s = 0;
  for (let i = 19; i > 0; i -= 2) s = 1 / i - q * s;
  return m * x * s;
}
export function atan2(y, x) {
  if (x > 0) return atan(y / x);
  if (x < 0) return y >= 0 ? atan(y / x) + Math.PI : atan(y / x) - Math.PI;
  return y > 0 ? Math.PI / 2 : y < 0 ? -Math.PI / 2 : 0;
}
export const acos = x => atan2(Math.sqrt(Math.max(0, 1 - x * x)), x);
export const hyp = (a, b, c = 0) => Math.sqrt(a * a + b * b + c * c);
export const DEG = Math.PI / 180;
/** Repeatable random numbers. */
export { rng } from '../core/math.js';
/** Smooth noise over the plane, 0..1. */
const h2 = (i, j) => { let n = Math.imul(i, 374761393) + Math.imul(j, 668265263) | 0; n = Math.imul(n ^ n >>> 13, 1274126177); return ((n ^ n >>> 16) >>> 0) / 4294967296; };
export function noise(x, y) {
  const i = Math.floor(x), j = Math.floor(y); let u = x - i, v = y - j; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v);
  return (h2(i, j) * (1 - u) + h2(i + 1, j) * u) * (1 - v) + (h2(i, j + 1) * (1 - u) + h2(i + 1, j + 1) * u) * v;
}
