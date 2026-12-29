// The building blocks every sound in the game is made of: noise, filters, ringing modes, plucked
// strings. Plain numbers in, plain numbers out: no browser needed, so Node and a worker can run it.
import { rng, TAU } from '../core/math.js';
export const SR = 44100;
export const N = sec => Math.max(1, Math.round(sec * SR));
export const buf = sec => new Float32Array(N(sec));
export const hz = midi => 440 * 2 ** ((midi - 69) / 12);

/** White noise, repeatable. */
export function noise(sec, seed = 1) { const r = rng(seed), o = buf(sec); for (let i = 0; i < o.length; i++) o[i] = r() * 2 - 1; return o; }
/** Rare sharp ticks, like grit: `rate` a second, sizes spread out so that a few are much larger. */
export function grit(sec, rate, seed = 1, spread = 3) {
  const r = rng(seed), o = buf(sec), n = Math.round(sec * rate);
  for (let i = 0; i < n; i++) o[r() * o.length | 0] += (r() < 0.5 ? -1 : 1) * r() ** spread;
  return o;
}

/** One second-order filter as five numbers. */
export function coef(type, f, q = 0.707, gain = 0, sr = SR) {
  const w = TAU * Math.min(f, sr * 0.49) / sr, c = Math.cos(w), s = Math.sin(w), al = s / (2 * q), A = 10 ** (gain / 40);
  let b0, b1, b2, a0 = 1 + al, a1 = -2 * c, a2 = 1 - al;
  if (type === 'lp') { b1 = 1 - c; b0 = b2 = b1 / 2; }
  else if (type === 'hp') { b1 = -1 - c; b0 = b2 = -b1 / 2; }
  else if (type === 'bp') { b0 = al; b1 = 0; b2 = -al; }
  else if (type === 'notch') { b0 = 1; b1 = -2 * c; b2 = 1; }
  else if (type === 'peak') { b0 = 1 + al * A; b1 = -2 * c; b2 = 1 - al * A; a0 = 1 + al / A; a2 = 1 - al / A; }
  else { // 'ls' lifts what is below f, 'hs' what is above
    const k = 2 * Math.sqrt(A) * al, d = type === 'ls' ? 1 : -1, p = A + 1, m = (A - 1) * d;
    b0 = A * (p - m * c + k); b2 = A * (p - m * c - k); b1 = 2 * d * A * (A - 1 - (A + 1) * c * d) ;
    a0 = p + m * c + k; a2 = p + m * c - k; a1 = -2 * d * (A - 1 + (A + 1) * c * d);
  }
  return [b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0];
}
/** Runs a filter over x in place. `loop`: x is a loop, so go round once first and the ends will meet. */
export function filt(x, type, f, q, gain, loop = false, sr = SR) {
  const [b0, b1, b2, a1, a2] = coef(type, f, q, gain, sr); let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
  for (let pass = loop ? 0 : 1; pass < 2; pass++) {
    const from = pass ? 0 : Math.max(0, x.length - SR), keep = pass;
    for (let i = from; i < x.length; i++) { const v = x[i], y = b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2; x2 = x1; x1 = v; y2 = y1; y1 = y; if (keep) x[i] = y; }
    if (!pass) { x1 = x[x.length - 1]; x2 = x[x.length - 2]; }
  }
  return x;
}
/** A filter whose frequency moves: f(t in seconds). */
export function sweep(x, type, f, q = 0.707) {
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0, c;
  for (let i = 0; i < x.length; i++) {
    if (i % 32 === 0) c = coef(type, f(i / SR), q);
    const v = x[i], y = c[0] * v + c[1] * x1 + c[2] * x2 - c[3] * y1 - c[4] * y2; x2 = x1; x1 = v; y2 = y1; y1 = y; x[i] = y;
  }
  return x;
}
/** Something struck, ringing at its own notes. modes: [hz, loudness, seconds to fall 60 dB]. */
export function ring(out, modes, at = 0, gain = 1, seed = 0, mixed = 0.6) {
  const r = rng(seed + 11), s0 = N(at) * (at > 0);
  for (const [f, a, t60] of modes) {
    if (f > SR * 0.46) continue;
    const d = Math.exp(-6.91 / (t60 * SR)), w = TAU * f / SR, c = Math.cos(w) * d, s = Math.sin(w) * d, ph = seed ? r() * mixed : 0;
    let re = Math.cos(ph) * a * gain, im = Math.sin(ph) * a * gain; const end = Math.min(out.length, s0 + N(t60 * 1.2));
    for (let i = s0; i < end; i++) { out[i] += im; const t = re * c - im * s; im = re * s + im * c; re = t; }
  }
  return out;
}
/** The same ringing body, but driven all the time by the sound x (scraping). Loops cleanly when x does. */
export function body(x, modes, dry = 0, loop = true) {
  const out = new Float32Array(x.length);
  for (const [f, a, t60] of modes) {
    const y = Float32Array.from(x); filt(y, 'bp', f, Math.max(0.5, f * t60 / 2.2), 0, loop);
    for (let i = 0; i < y.length; i++) out[i] += y[i] * a;
  }
  if (dry) for (let i = 0; i < x.length; i++) out[i] += x[i] * dry;
  return out;
}
/** Shapes loudness over time: g(seconds) for every sample. */
export function shape(x, g) { for (let i = 0; i < x.length; i++) x[i] *= g(i / SR); return x; }
/** Quick rise then a fall of 60 dB in `t60` seconds. */
export const hit = (a, t60) => t => (t < a ? t / a : 1) * Math.exp(-6.91 * Math.max(0, t - a) / t60);
export const add = (a, b, g = 1, at = 0) => { const s = Math.round(at * SR), n = Math.min(a.length - s, b.length); for (let i = 0; i < n; i++) a[i + s] += b[i] * g; return a; };
export const gain = (x, g) => { for (let i = 0; i < x.length; i++) x[i] *= g; return x; };
export const drive = (x, k, bias = 0) => { const z = Math.tanh(bias); for (let i = 0; i < x.length; i++) x[i] = Math.tanh(x[i] * k + bias) - z; return x; };
export const peak = x => { let m = 0; for (let i = 0; i < x.length; i++) { const a = Math.abs(x[i]); if (a > m) m = a; } return m; };
export const norm = (x, to = 0.9) => { const m = peak(x); return m ? gain(x, to / m) : x; };
/** Same loudness for loops, whatever they are made of. */
export const level = (x, rms = 0.12) => { let s = 0; for (let i = 0; i < x.length; i++) s += x[i] * x[i]; gain(x, rms / Math.sqrt(s / x.length || 1)); for (let i = 0; i < x.length; i++) if (Math.abs(x[i]) > 0.8) x[i] = Math.sign(x[i]) * (0.8 + 0.19 * Math.tanh((Math.abs(x[i]) - 0.8) / 0.19)); return x; };
/** Takes the click off both ends. */
export const fade = (x, a = 0.001, b = 0.01) => { const n = Math.min(x.length, N(a)), m = Math.min(x.length, N(b)); for (let i = 0; i < n; i++) x[i] *= i / n; for (let i = 0; i < m; i++) x[x.length - 1 - i] *= i / m; return x; };

/** A tone with a moving pitch. f(t) in hertz, wave: 'sin', 'saw' or 'sq' (edges rounded, so it does not whistle). */
export function osc(sec, f, wave = 'sin', phase = 0) {
  const o = buf(sec); let p = phase;
  for (let i = 0; i < o.length; i++) {
    const w = f(i / SR) / SR; p += w; if (p >= 1) p -= 1;
    if (wave === 'sin') o[i] = Math.sin(TAU * p);
    else {
      const bl = t => t < w ? (t /= w, t + t - t * t - 1) : t > 1 - w ? (t = (t - 1) / w, t * t + t + t + 1) : 0;
      o[i] = wave === 'saw' ? 2 * p - 1 - bl(p) : (p < 0.5 ? 1 : -1) + bl(p) - bl((p + 0.5) % 1);
    }
  }
  return o;
}
/** A plucked string: a burst of noise going round and round, a little duller each time.
 *  bright 0..1, t60 seconds, pick: where it is plucked along the string (0..0.5). */
export function string(sec, f, { bright = 0.6, t60 = 3, pick = 0.18, seed = 1, sr = SR, soft = 0 } = {}) {
  const n = Math.round(sec * sr), o = new Float32Array(n), r = rng(seed), P = sr / f, S = 0.5 * (1 - bright) * 0.9 + 0.02;
  const len = Math.floor(P - S - 0.3), fr = P - S - len, ap = (1 - fr) / (1 + fr), line = new Float32Array(len), pk = Math.max(1, Math.round(len * pick));
  let lp = 0; const k = 0.12 + 0.88 * bright; for (let i = 0; i < len; i++) { lp += ((r() * 2 - 1) - lp) * k; line[i] = lp; }
  // A real pluck is strongest in its low notes: round the noise off above a few times the pitch.
  const c = 1 - Math.exp(-TAU * f * (.8 + 7 * bright * bright) / sr); lp = 0; for (let i = 0; i < len; i++) line[i] = lp += (line[i] - lp) * c;
  let mean = 0; for (let i = 0; i < len; i++) mean += line[i] / len; for (let i = 0; i < len; i++) line[i] -= mean;
  const src = Float32Array.from(line); for (let i = 0; i < len; i++) line[i] = src[i] - src[(i + len - pk) % len] * 0.9;
  if (soft) for (let j = 0; j < soft; j++) for (let i = 0; i < len; i++) line[i] = (line[i] + line[(i + 1) % len]) / 2;
  const g = 10 ** (-3 * P / sr / t60); let i0 = 0, last = 0, a1 = 0, b1 = 0;
  for (let i = 0; i < n; i++) {
    const v = line[i0]; o[i] = v; const m = v * (1 - S) + last * S; last = v;
    const y = ap * m + a1 - ap * b1; a1 = m; b1 = y; line[i0] = y * g; if (++i0 >= len) i0 = 0;
  }
  return o;
}
/** From twice the rate down to the normal one, without the top folding over. */
export function half(x) {
  filt(x, 'lp', 18500, 0.54, 0, false, SR * 2); filt(x, 'lp', 18500, 1.31, 0, false, SR * 2);
  const o = new Float32Array(x.length >> 1); for (let i = 0; i < o.length; i++) o[i] = x[2 * i]; return o;
}
/** The way a place answers: early echoes [seconds, loudness, side], then a tail that falls 60 dB in t60. */
export function room(sec, taps, t60, tail, bright = 5000, seed = 5) {
  return [0, 1].map(ch => {
    const o = noise(sec, seed + ch * 7); shape(o, t => tail * Math.min(1, t / 0.015) * Math.exp(-6.91 * t / t60));
    filt(o, 'lp', bright, 0.6); filt(o, 'hp', 160, 0.6);
    for (const [t, g, side] of taps) { const i = N(t + (ch ? side : -side) * 0.0003); if (i < o.length) o[i] += g * (1 + (ch ? side : -side) * 0.6); }
    return fade(o, 0, sec * 0.15);
  });
}
