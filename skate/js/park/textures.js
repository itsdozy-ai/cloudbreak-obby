// Every picture in the park, drawn by code. Each function gives a canvas and is only called in
// the browser. All of them repeat without a seam unless they are a sheet of separate pictures.
import { rng } from '../core/math.js';

const TAU = Math.PI * 2;
function canvas(w, h = w) { const c = typeof document !== 'undefined' ? document.createElement('canvas') : new OffscreenCanvas(w, h); c.width = w; c.height = h; return c; }
/** Cloudy noise that repeats, n x n, about 0..1. */
function clouds(n, seed, base = 4, octaves = 4, keep = 0.55) {
  const r = rng(seed), out = new Float32Array(n * n); let amp = 1, sum = 0;
  for (let o = 0, f = base; o < octaves; o++, f *= 2) {
    const g = new Float32Array(f * f); for (let i = 0; i < f * f; i++) g[i] = r();
    for (let y = 0; y < n; y++) {
      const v = y / n * f, j = v | 0, b = v - j, w = b * b * (3 - 2 * b), j0 = j % f * f, j1 = (j + 1) % f * f;
      for (let x = 0; x < n; x++) { const u = x / n * f, i = u | 0, a = u - i, s = a * a * (3 - 2 * a), i1 = (i + 1) % f, p = g[j0 + i], q = g[j1 + i]; out[y * n + x] += amp * ((p + (g[j0 + i1] - p) * s) * (1 - w) + (q + (g[j1 + i1] - q) * s) * w); }
    }
    sum += amp; amp *= keep;
  }
  for (let i = 0; i < out.length; i++) out[i] /= sum; return out;
}
/** Fills a canvas pixel by pixel: fn(x, y, low, rand) gives [r,g,b] 0..255; low is cloudy noise made small and stretched. */
function paint(n, low, ln, seed, fn) {
  const c = canvas(n), g = c.getContext('2d'), im = g.createImageData(n, n), d = im.data, k = ln / n; let s = seed | 0;
  for (let y = 0; y < n; y++) {
    const v = y * k, j = v | 0, b = v - j, j0 = j * ln, j1 = (j + 1) % ln * ln;
    for (let x = 0; x < n; x++) {
      const u = x * k, i = u | 0, a = u - i, i1 = (i + 1) % ln, p = low[j0 + i], q = low[j1 + i], w = (p + (low[j0 + i1] - p) * a) * (1 - b) + (q + (low[j1 + i1] - q) * a) * b;
      s = Math.imul(s ^ s >>> 15, 0x2c1b3c6d) + 0x9E3779B9 | 0; const t = fn(x, y, w, (s >>> 8 & 1023) / 1023), o = (y * n + x) * 4; d[o] = t[0]; d[o + 1] = t[1]; d[o + 2] = t[2]; d[o + 3] = 255;
    }
  }
  g.putImageData(im, 0, 0); return c;
}
/** Draws the same thing nine times so that it also comes in over the edges. */
function wrapDraw(g, n, x, y, r, draw) { for (const i of [-1, 0, 1]) for (const j of [-1, 0, 1]) if (x + i * n > -r && x + i * n < n + r && y + j * n > -r && y + j * n < n + r) { g.save(); g.translate(x + i * n, y + j * n); draw(g); g.restore(); } }
/** Turns heights into a normal map. */
function bumps(n, h, strength) {
  const c = canvas(n), g = c.getContext('2d'), im = g.createImageData(n, n), d = im.data;
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
    const dx = (h[y * n + (x + 1) % n] - h[y * n + (x + n - 1) % n]) * strength, dy = (h[(y + 1) % n * n + x] - h[(y + n - 1) % n * n + x]) * strength, l = 127 / Math.sqrt(dx * dx + dy * dy + 1), o = (y * n + x) * 4;
    d[o] = 128 - dx * l; d[o + 1] = 128 + dy * l; d[o + 2] = 128 + l; d[o + 3] = 255;
  }
  g.putImageData(im, 0, 0); return c;
}

/** Steel-trowelled concrete, 4 x 4 m: clouds, faint arcs of the trowel, pin holes, a little sand. */
export function concrete() {
  const n = 1024, low = clouds(256, 11, 5, 5, 0.62), c = paint(n, low, 256, 77, (x, y, w, r) => { const v = 214 + (w - 0.5) * 74 + (r - 0.5) * 17; return [v, v * 0.994, v * 0.980]; }), g = c.getContext('2d'), r = rng(5);
  g.lineCap = 'round';
  for (let i = 0; i < 95; i++) { const x = r() * n, y = r() * n, R = 60 + r() * 110, a = r() * TAU, w = 0.5 + r() * 1.1, light = r() < 0.5; wrapDraw(g, n, x, y, R + 20, q => { q.strokeStyle = light ? 'rgba(255,255,255,0.035)' : 'rgba(70,62,54,0.024)'; for (let k = 0; k < 5; k++) { q.lineWidth = 1 + k * 2.2; q.beginPath(); q.arc(0, 0, R + k * 5, a, a + w); q.stroke(); } }); }
  for (let i = 0; i < 420; i++) { g.fillStyle = `rgba(60,54,48,${0.12 + r() * 0.35})`; g.beginPath(); g.arc(r() * n, r() * n, 0.5 + r() * r() * 1.9, 0, TAU); g.fill(); }
  for (let i = 0; i < 16; i++) { const x = r() * n, y = r() * n, R = 30 + r() * 80; wrapDraw(g, n, x, y, R, q => { const f = q.createRadialGradient(0, 0, R * 0.2, 0, 0, R); f.addColorStop(0, 'rgba(92,80,66,0.06)'); f.addColorStop(0.8, 'rgba(92,80,66,0.035)'); f.addColorStop(1, 'rgba(92,80,66,0)'); q.fillStyle = f; q.scale(1, 0.6 + r() * 0.3); q.beginPath(); q.arc(0, 0, R, 0, TAU); q.fill(); }); }
  return c;
}
export function concreteBumps() { const n = 512, h = clouds(n, 21, 10, 6, 0.72); return bumps(n, h, 2.6); }
/** Polished stone with dark and light specks, 1 x 1 m. */
export function granite() {
  const n = 512, low = clouds(128, 31, 6, 4), c = paint(n, low, 128, 5, (x, y, w, r) => { let v = 205 + (w - 0.5) * 40; if (r > 0.9) v += 42; else if (r < 0.16) v -= 70; else if (r < 0.3) v -= 24; return [v, v * 0.99, v * 0.985]; });
  const g = c.getContext('2d'), r = rng(8); for (let i = 0; i < 900; i++) { g.fillStyle = r() < 0.5 ? 'rgba(40,38,42,0.5)' : 'rgba(255,250,244,0.5)'; g.beginPath(); g.ellipse(r() * n, r() * n, 1 + r() * 2.2, 0.8 + r() * 1.2, r() * 3, 0, TAU); g.fill(); } return c;
}
/** Fine dark asphalt, 2 x 2 m. Bright enough here to take a colour from the corners. */
export function asphalt() { const low = clouds(128, 41, 6, 4); return paint(512, low, 128, 9, (x, y, w, r) => { const v = 188 + (w - 0.5) * 50 + (r > 0.86 ? 46 : r < 0.3 ? -46 : 0) + (r - 0.5) * 20; return [v, v, v]; }); }
/** Brown ramp sheets, one 1.22 x 2.44 m board to the half picture, with seams and rows of screws. */
export function skatelite() {
  const n = 512, low = clouds(128, 51, 4, 4), c = paint(n, low, 128, 13, (x, y, w, r) => { const v = 1 + (w - 0.5) * 0.22 + (r - 0.5) * 0.05 + Math.sin(y * 0.9 + w * 9) * 0.012; return [186 * v, 142 * v, 98 * v]; }), g = c.getContext('2d'), r = rng(3);
  for (let i = 0; i < 60; i++) { g.strokeStyle = r() < 0.65 ? 'rgba(40,28,20,0.10)' : 'rgba(255,226,190,0.12)'; g.lineWidth = 1 + r() * 4; const x = r() * n, y = r() * n, l = 60 + r() * 200; wrapDraw(g, n, x, y, 260, q => { q.beginPath(); q.moveTo(0, 0); q.quadraticCurveTo(r() * 14 - 7, l / 2, 4, l); q.stroke(); }); }
  g.fillStyle = 'rgba(38,24,16,0.85)'; for (const x of [0, 256]) g.fillRect(x, 0, 2, n); g.fillRect(0, 0, 256, 2); g.fillRect(256, 256, 256, 2);
  for (let x = 0; x < 2; x++) for (const dx of [9, 86, 170, 247]) for (let y = 14; y < n; y += 40) { g.fillStyle = 'rgba(44,32,26,0.8)'; g.beginPath(); g.arc(x * 256 + dx, y, 2.1, 0, TAU); g.fill(); g.fillStyle = 'rgba(214,206,196,0.7)'; g.beginPath(); g.arc(x * 256 + dx - 0.5, y - 0.5, 0.9, 0, TAU); g.fill(); }
  return c;
}
/** Planks, 1 x 1 m, four across, the grain along the first direction. */
export function wood() {
  const n = 512, low = clouds(128, 61, 4, 5), c = paint(n, low, 128, 17, (x, y, w, r) => { const p = y >> 7, k = 0.86 + (p * 37 % 7) / 7 * 0.2, q = Math.sin((y + w * 46 + p * 40) * 0.42) * 0.07 + (r - 0.5) * 0.09; const v = k + q; return [214 * v, 176 * v, 134 * v]; }), g = c.getContext('2d'), r = rng(4);
  for (let i = 0; i < 4; i++) { g.fillStyle = 'rgba(38,24,14,0.75)'; g.fillRect(0, i * 128, n, 4); g.fillStyle = 'rgba(255,235,205,0.25)'; g.fillRect(0, i * 128 + 4, n, 2); for (let k = 0; k < 2; k++) { const x = r() * n, y = i * 128 + 30 + r() * 70; g.fillStyle = 'rgba(80,46,24,0.55)'; g.beginPath(); g.ellipse(x, y, 9, 4.5, 0, 0, TAU); g.fill(); } } return c;
}
/** The band of small tiles under the pool's edge: one picture is 0.6 x 0.15 m. */
export function tile() {
  const c = canvas(256, 64), g = c.getContext('2d'), r = rng(6); g.fillStyle = '#b9c2c2'; g.fillRect(0, 0, 256, 64); const cols = ['#0f2c4a', '#123a60', '#0c2238', '#174b74', '#1b5d86'];
  for (let x = 0; x < 8; x++) for (let y = 0; y < 2; y++) { g.fillStyle = (x + y) % 4 === 0 ? '#5fb3c4' : cols[r() * 5 | 0]; g.fillRect(x * 32 + 1.5, y * 32 + 1.5, 29, 29); g.fillStyle = 'rgba(255,255,255,0.18)'; g.fillRect(x * 32 + 3, y * 32 + 3, 26, 5); } return c;
}
export function grass() {
  const n = 512, low = clouds(128, 71, 5, 4), c = paint(n, low, 128, 23, (x, y, w, r) => { const v = 0.72 + (w - 0.5) * 0.7 + (r - 0.5) * 0.35; return [118 * v + (w > 0.6 ? 20 : 0), 134 * v + 4, 62 * v]; }), g = c.getContext('2d'), r = rng(7);
  for (let i = 0; i < 4200; i++) { const x = r() * n, y = r() * n, l = 4 + r() * 9, a = -1.2 - r() * 0.8, v = r(); g.strokeStyle = v < 0.4 ? 'rgba(58,78,28,0.6)' : v < 0.85 ? 'rgba(152,166,80,0.55)' : 'rgba(196,172,92,0.6)'; g.lineWidth = 1.1; g.beginPath(); g.moveTo(x, y); g.lineTo(x + Math.cos(a) * l, y + Math.sin(a) * l); g.stroke(); }
  const leaf = ['#c8641e', '#d98f24', '#a53c1c', '#e0b030']; for (let i = 0; i < 46; i++) { g.fillStyle = leaf[r() * 4 | 0]; g.beginPath(); g.ellipse(r() * n, r() * n, 4.6, 2.8, r() * 3, 0, TAU); g.fill(); }
  return c;
}
/** Chain link: one picture is 0.4 x 0.4 m, four diamonds each way. */
export function fence() {
  const n = 256, c = canvas(n), g = c.getContext('2d'); g.clearRect(0, 0, n, n); g.lineWidth = 6; const s = n / 4;
  for (const [col, w] of [['rgba(92,98,102,1)', 6.5], ['rgba(196,202,206,1)', 2.6]]) { g.strokeStyle = col; g.lineWidth = w; g.beginPath(); for (let i = -5; i <= 9; i++) { g.moveTo(i * s, 0); g.lineTo(i * s + n, n); g.moveTo(i * s, 0); g.lineTo(i * s - n, n); } g.stroke(); } return c;
}
/** Four bunches of autumn leaves, to be cut out by their see-through edge. Colour comes from the corners. */
export function leaves() {
  const n = 512, c = canvas(n), g = c.getContext('2d'), r = rng(9);
  g.fillStyle = 'rgba(190,160,110,0.0)'; g.clearRect(0, 0, n, n);
  for (let q = 0; q < 4; q++) {
    const ox = (q % 2) * 256 + 128, oy = (q >> 1) * 256 + 128;
    g.strokeStyle = 'rgba(96,72,50,1)'; g.lineWidth = 3; for (let i = 0; i < 6; i++) { const a = r() * TAU; g.beginPath(); g.moveTo(ox, oy); g.quadraticCurveTo(ox + Math.cos(a) * 40, oy + Math.sin(a) * 40 + 10, ox + Math.cos(a) * 88, oy + Math.sin(a) * 88); g.stroke(); }
    for (let i = 0; i < 92; i++) {
      const a = r() * TAU, d = Math.sqrt(r()) * 98, x = ox + Math.cos(a) * d, y = oy + Math.sin(a) * d, s = 11 + r() * 9, v = 150 + r() * 105 | 0;
      g.save(); g.translate(x, y); g.rotate(r() * TAU); g.fillStyle = `rgb(${v},${v * (0.90 + r() * 0.1) | 0},${v * 0.86 | 0})`; g.beginPath(); // a small five-pointed leaf
      for (let k = 0; k <= 10; k++) { const b = -Math.PI / 2 + (k / 10 - 0.5) * 5.0, l = s * (k % 2 ? 1 : 0.58) * (1 - Math.abs(k - 5) * 0.05); g.lineTo(Math.cos(b) * l, Math.sin(b) * l); } g.closePath(); g.fill();
      g.strokeStyle = 'rgba(80,50,30,0.45)'; g.lineWidth = 1; g.beginPath(); g.moveTo(0, s * 0.5); g.lineTo(0, -s * 0.8); g.stroke(); g.restore();
    }
  }
  return c;
}

/** Where each picture lies on the sheet of marks: [x, y, w, h] in 1024ths. */
export const MARKS = {
  joint: [0, 2, 1024, 28], seam: [0, 34, 1024, 28], wax: [0, 68, 1024, 56], scuff: [0, 132, 1024, 56], wheels: [[0, 196, 512, 120], [512, 196, 512, 120], [0, 324, 512, 120], [512, 324, 512, 120]],
  crack: [[4, 452, 248, 248], [260, 452, 248, 248], [516, 452, 248, 248], [772, 452, 248, 248]], stain: [[4, 708, 248, 248], [260, 708, 248, 248]], leaf: [[516, 708, 248, 248], [772, 708, 248, 248]], white: [8, 968, 48, 48], hazard: [70, 966, 440, 52], drip: [520, 964, 500, 56],
};
/** Marks that lie over the concrete: saw cuts, cracks, wax, wheel streaks, stains, fallen leaves. */
export function marks() {
  const c = canvas(1024), g = c.getContext('2d'), r = rng(12); g.clearRect(0, 0, 1024, 1024); g.lineCap = 'round';
  const strip = ([x, y, w, h], fn) => { g.save(); g.beginPath(); g.rect(x, y, w, h); g.clip(); g.translate(x, y); fn(w, h); g.restore(); };
  strip(MARKS.joint, (w, h) => { let f = g.createLinearGradient(0, 0, 0, h); f.addColorStop(0, 'rgba(58,48,38,0)'); f.addColorStop(0.5, 'rgba(58,48,38,0.38)'); f.addColorStop(1, 'rgba(58,48,38,0)'); g.fillStyle = f; g.fillRect(0, 0, w, h); g.fillStyle = 'rgba(22,18,15,0.88)'; g.fillRect(0, h / 2 - 2, w, 4); g.fillStyle = 'rgba(255,248,236,0.35)'; g.fillRect(0, h / 2 + 2, w, 1.6); for (let i = 0; i < 60; i++) { g.fillStyle = 'rgba(40,34,28,0.4)'; g.beginPath(); g.ellipse(r() * w, h / 2 + (r() - 0.5) * 6, 2 + r() * 6, 1.5 + r() * 1.5, 0, 0, TAU); g.fill(); } });
  strip(MARKS.seam, (w, h) => { let f = g.createLinearGradient(0, 0, 0, h); f.addColorStop(0, 'rgba(52,44,36,0)'); f.addColorStop(0.5, 'rgba(52,44,36,0.30)'); f.addColorStop(1, 'rgba(52,44,36,0)'); g.fillStyle = f; g.fillRect(0, 0, w, h); g.strokeStyle = 'rgba(34,28,24,0.6)'; g.lineWidth = 2; g.beginPath(); for (let x = 0; x <= w; x += 16) g.lineTo(x, h / 2 + (r() - 0.5) * 2.4); g.stroke(); });
  const streaks = (w, h, n, dark, edge) => { for (let i = 0; i < n; i++) { const y = edge ? h * Math.pow(r(), 1.8) : r() * h, x = r() * w, l = 30 + r() * 220; g.strokeStyle = r() < 0.7 ? `rgba(24,21,20,${dark * (0.4 + r() * 0.6)})` : `rgba(226,222,214,${dark * 0.6})`; g.lineWidth = 1 + r() * 3.4; g.beginPath(); g.moveTo(x, y); g.lineTo(x + l, y + (r() - 0.5) * 3); g.stroke(); } };
  strip(MARKS.wax, (w, h) => { const f = g.createLinearGradient(0, 0, 0, h); f.addColorStop(0, 'rgba(26,22,20,0.80)'); f.addColorStop(0.35, 'rgba(34,29,26,0.55)'); f.addColorStop(1, 'rgba(40,34,30,0)'); g.fillStyle = f; g.fillRect(0, 0, w, h); streaks(w, h, 170, 0.5, true); });
  strip(MARKS.scuff, (w, h) => { const f = g.createLinearGradient(0, 0, 0, h); f.addColorStop(0, 'rgba(40,34,30,0.50)'); f.addColorStop(0.5, 'rgba(48,40,34,0.22)'); f.addColorStop(1, 'rgba(48,40,34,0)'); g.fillStyle = f; g.fillRect(0, 0, w, h); streaks(w, h, 120, 0.5, true); });
  MARKS.wheels.forEach((b, k) => strip(b, (w, h) => { for (let i = 0; i < 9; i++) { const y0 = 14 + r() * (h - 28), y1 = 14 + r() * (h - 28), a = 0.08 + r() * 0.17, x0 = r() * w * 0.4, x1 = w * (0.55 + r() * 0.42), m = (r() - 0.5) * 60; for (const o of [0, k % 2 ? 5 : 8]) { const f = g.createLinearGradient(x0, 0, x1, 0); f.addColorStop(0, 'rgba(24,22,22,0)'); f.addColorStop(0.25, `rgba(24,22,22,${a})`); f.addColorStop(0.7, `rgba(24,22,22,${a})`); f.addColorStop(1, 'rgba(24,22,22,0)'); g.strokeStyle = f; g.lineWidth = 2.4 + r() * 2; g.beginPath(); g.moveTo(x0, y0 + o); g.quadraticCurveTo((x0 + x1) / 2, (y0 + y1) / 2 + m + o, x1, y1 + o); g.stroke(); } } }));
  MARKS.crack.forEach((b, k) => strip(b, (w, h) => { const go = (x, y, a, l, t) => { for (let i = 0; i < l; i++) { const nx = x + Math.cos(a) * 7, ny = y + Math.sin(a) * 7; g.strokeStyle = 'rgba(30,24,20,0.72)'; g.lineWidth = t; g.beginPath(); g.moveTo(x, y); g.lineTo(nx, ny); g.stroke(); g.strokeStyle = 'rgba(255,250,240,0.16)'; g.lineWidth = 1; g.beginPath(); g.moveTo(x + 1.5, y + 1.5); g.lineTo(nx + 1.5, ny + 1.5); g.stroke(); x = nx; y = ny; a += (r() - 0.5) * 0.9; t *= 0.985; if (r() < 0.07 && t > 0.8) go(x, y, a + (r() < 0.5 ? 0.9 : -0.9), l * 0.3, t * 0.7); if (x < 6 || y < 6 || x > w - 6 || y > h - 6) return; } }; go(8, 40 + r() * (h - 80), (r() - 0.5) * 0.8, 40, 2.0 - k * 0.2); }));
  MARKS.stain.forEach((b, k) => strip(b, (w, h) => { for (let i = 0; i < 26; i++) { const x = w / 2 + (r() - 0.5) * w * 0.5, y = h / 2 + (r() - 0.5) * h * 0.5, R = 14 + r() * 46, f = g.createRadialGradient(x, y, 0, x, y, R), col = k ? '74,60,46' : '46,42,40'; f.addColorStop(0, `rgba(${col},0.055)`); f.addColorStop(0.7, `rgba(${col},0.04)`); f.addColorStop(1, `rgba(${col},0)`); g.fillStyle = f; g.beginPath(); g.arc(x, y, R, 0, TAU); g.fill(); } }));
  const cols = ['#c65a1c', '#dd8c22', '#9e3418', '#e6b535', '#b9471a', '#8a5a2a'];
  MARKS.leaf.forEach((b, k) => strip(b, (w, h) => { for (let i = 0; i < (k ? 15 : 34); i++) { const x = 14 + r() * (w - 28), y = 14 + r() * (h - 28), s = 6 + r() * 5; g.save(); g.translate(x, y); g.fillStyle = 'rgba(30,22,16,0.35)'; g.beginPath(); g.ellipse(2, 3, s, s * 0.7, 0, 0, TAU); g.fill(); g.rotate(r() * TAU); g.fillStyle = cols[r() * 6 | 0]; g.beginPath(); for (let q = 0; q <= 10; q++) { const a = (q / 10 - 0.5) * 5, l = s * (q % 2 ? 1.15 : 0.62); g.lineTo(Math.cos(a) * l, Math.sin(a) * l); } g.closePath(); g.fill(); g.strokeStyle = 'rgba(60,30,14,0.6)'; g.lineWidth = 1; g.beginPath(); g.moveTo(-s * 1.2, 0); g.lineTo(s, 0); g.stroke(); g.restore(); } }));
  g.fillStyle = '#ffffff'; g.fillRect(0, 962, 62, 62);
  strip([66, 962, 448, 62], (w, h) => { g.fillStyle = '#f2b61e'; g.fillRect(0, 0, w, h); g.fillStyle = '#1c1b1c'; for (let i = -2; i < 14; i += 1) { g.beginPath(); g.moveTo(i * 40, h); g.lineTo(i * 40 + 20, h); g.lineTo(i * 40 + 20 + h, 0); g.lineTo(i * 40 + h, 0); g.fill(); } });
  strip(MARKS.drip, (w, h) => { for (let i = 0; i < 70; i++) { const x = r() * w, l = h * (0.3 + r() * 0.7), f = g.createLinearGradient(0, 0, 0, l), rust = r() < 0.35; f.addColorStop(0, rust ? 'rgba(120,64,28,0.34)' : 'rgba(40,36,32,0.26)'); f.addColorStop(1, 'rgba(60,50,40,0)'); g.fillStyle = f; g.fillRect(x, 0, 2 + r() * 10, l); } });
  return c;
}

// ---- Murals. The letters are drawn here as fat strokes along our own lines; no font is used.
/** Strokes for each letter in a box about 100 wide and 100 high. m = move, l = line, q = curve. */
const LETTER = {
  D: [['m', 24, 14], ['l', 22, 86], ['q', 88, 92, 86, 50], ['q', 84, 10, 24, 14]],
  O: [['m', 50, 12], ['q', 12, 12, 13, 50], ['q', 14, 90, 52, 88], ['q', 90, 86, 88, 48], ['q', 86, 11, 50, 12]],
  Z: [['m', 14, 18], ['q', 50, 10, 86, 16], ['q', 48, 46, 16, 84], ['q', 54, 78, 96, 88]],
  Y: [['m', 16, 14], ['q', 22, 46, 52, 48], ['m', 88, 12], ['q', 76, 52, 44, 92]],
  S: [['m', 84, 22], ['q', 60, 6, 32, 14], ['q', 8, 28, 30, 44], ['l', 68, 56], ['q', 96, 72, 66, 86], ['q', 40, 94, 14, 78]],
  K: [['m', 20, 12], ['l', 24, 90], ['m', 82, 12], ['q', 60, 40, 28, 52], ['q', 60, 60, 88, 90]],
  A: [['m', 12, 90], ['l', 46, 12], ['l', 86, 90], ['m', 30, 62], ['l', 72, 62]],
  T: [['m', 8, 20], ['q', 50, 10, 94, 18], ['m', 52, 18], ['l', 48, 90]],
  E: [['m', 82, 16], ['l', 24, 14], ['l', 22, 86], ['l', 86, 88], ['m', 26, 50], ['l', 72, 50]],
};
function trace(g, ch) { g.beginPath(); for (const [k, ...a] of LETTER[ch]) k === 'm' ? g.moveTo(...a) : k === 'l' ? g.lineTo(...a) : g.quadraticCurveTo(...a); }
/** One word in layers: deep shadow, white edge, dark line, colour fade, shine. places: [letter, x, y, scale x, scale y, turn, skew]. */
function piece(g, places, { fat, colors, deep, line = '#14101c', edge = '#ffffff', depth = [14, 16], glow }) {
  const each = fn => places.forEach(([ch, x, y, sx, sy, a, k], i) => { g.save(); g.translate(x, y); g.rotate(a); g.transform(1, 0, k, 1, 0, 0); g.scale(sx, sy); g.translate(-50, -50); fn(ch, i, (sx + sy) / 2); g.restore(); });
  g.lineCap = 'round'; g.lineJoin = 'round';
  if (glow) { g.strokeStyle = glow; each((ch, i, s) => { trace(g, ch); g.lineWidth = fat + 46 / s; g.stroke(); }); }
  const n = 14; for (let k = n; k >= 0; k--) { g.save(); g.translate(depth[0] * k / n, depth[1] * k / n); g.strokeStyle = k > n - 2 ? line : deep; each((ch, i, s) => { trace(g, ch); g.lineWidth = fat + 15 / s; g.stroke(); }); g.restore(); }
  each((ch, i, s) => {
    trace(g, ch); g.strokeStyle = edge; g.lineWidth = fat + 17 / s; g.stroke(); trace(g, ch); g.strokeStyle = line; g.lineWidth = fat + 9 / s; g.stroke();
    const f = g.createLinearGradient(0, -fat / 2, 0, 100 + fat / 2), c = colors[i % colors.length]; c.forEach((q, j) => f.addColorStop(j / (c.length - 1), q)); trace(g, ch); g.strokeStyle = f; g.lineWidth = fat; g.stroke();
    g.save(); g.translate(-fat * 0.16, -fat * 0.2); trace(g, ch); g.strokeStyle = 'rgba(255,255,255,0.42)'; g.lineWidth = fat * 0.13; g.setLineDash([38, 26, 9, 30]); g.stroke(); g.restore();
    g.fillStyle = 'rgba(255,255,255,0.85)'; const p = LETTER[ch][0]; for (const [dx, dy, q] of [[-fat * 0.2, -fat * 0.16, fat * 0.13], [fat * 0.1, -fat * 0.24, fat * 0.06]]) { g.beginPath(); g.ellipse(p[1] + dx, p[2] + dy, q, q * 0.75, -0.5, 0, TAU); g.fill(); }
  });
}
function star(g, x, y, r, n, inner, a = 0) { g.beginPath(); for (let i = 0; i < n * 2; i++) { const q = i % 2 ? r * inner : r, b = a + i / n * Math.PI; g.lineTo(x + Math.cos(b) * q, y + Math.sin(b) * q); } g.closePath(); }
function drips(g, r, x0, x1, y, col, n, max) { g.fillStyle = col; for (let i = 0; i < n; i++) { const x = x0 + r() * (x1 - x0), l = 14 + r() * max, w = 3 + r() * 4; g.fillRect(x - w / 2, y, w, l); g.beginPath(); g.arc(x, y + l, w * 0.8, 0, TAU); g.fill(); } }

/** The big DOZY painting, 2048 x 512, cut in two halves that lie one above the other. */
export function muralDozy() {
  const c = canvas(1024), g = c.getContext('2d');
  for (let half = 0; half < 2; half++) {
    g.save(); g.beginPath(); g.rect(0, half * 512, 1024, 512); g.clip(); g.translate(-1024 * half, 512 * half); const r = rng(40);
    let f = g.createLinearGradient(0, 0, 0, 512); f.addColorStop(0, '#2b1a57'); f.addColorStop(0.4, '#c23a7c'); f.addColorStop(0.72, '#ff8b3d'); f.addColorStop(1, '#ffd166'); g.fillStyle = f; g.fillRect(0, 0, 2048, 512);
    g.fillStyle = 'rgba(255,238,170,0.95)'; g.beginPath(); g.arc(1500, 330, 150, 0, TAU); g.fill(); g.fillStyle = '#ff8b3d'; for (let i = 0; i < 6; i++) g.fillRect(1330, 300 + i * 28, 340, 5 + i * 2.6); // a striped sun
    for (let i = 0; i < 90; i++) { g.fillStyle = `rgba(255,255,255,${0.3 + r() * 0.6})`; star(g, r() * 2048, r() * 190, 2 + r() * 5, 4, 0.3); g.fill(); }
    for (const [col, y, a, k] of [['#5b2a86', 400, 34, 0.006], ['#33206b', 440, 26, 0.009]]) { g.fillStyle = col; g.beginPath(); g.moveTo(0, 512); for (let x = 0; x <= 2048; x += 16) g.lineTo(x, y + Math.sin(x * k + y) * a + Math.sin(x * k * 2.7) * a * 0.4); g.lineTo(2048, 512); g.fill(); }
    g.save(); g.globalAlpha = 0.9; for (const [x, y, s, col] of [[250, 250, 210, '#22d1c3'], [830, 230, 240, '#ffd166'], [1290, 280, 210, '#4cc9f0'], [1800, 240, 230, '#f72585']]) { g.fillStyle = col; g.beginPath(); for (let i = 0; i < 9; i++) { const a = i / 9 * TAU, q = s * (0.55 + r() * 0.12); g.moveTo(x, y); g.arc(x + Math.cos(a) * q * 0.75, y + Math.sin(a) * q * 0.5, s * 0.34, 0, TAU); } g.fill(); } g.restore(); // paint clouds
    const cy = ['#eafffb', '#4ff0dc', '#0fa3b1', '#0b5d8a'], pk = ['#fff3f8', '#ff9ecb', '#f72585', '#8a1378'], ye = ['#fffbe0', '#ffe15a', '#ff9f1c', '#e8470b'], li = ['#f6ffe0', '#c6f432', '#5fcf3d', '#10805a'];
    piece(g, [['D', 330, 254, 3.75, 3.7, -0.05, -0.04], ['O', 770, 262, 3.5, 3.45, 0.04, 0], ['Z', 1210, 250, 3.75, 3.6, -0.03, -0.08], ['Y', 1660, 260, 3.8, 3.75, 0.05, 0.02]], { fat: 27, colors: [cy, pk, ye, li], deep: '#241046', depth: [26, 24], glow: 'rgba(255,255,255,0.20)' });
    // An arrow flying out of the last letter, a crown over the first, headphones on the O.
    g.lineJoin = 'round'; g.strokeStyle = '#14101c'; g.lineWidth = 14; g.fillStyle = '#c6f432'; g.beginPath(); g.moveTo(1800, 420); g.quadraticCurveTo(1900, 440, 1930, 350); g.lineTo(1890, 350); g.lineTo(1960, 262); g.lineTo(2020, 356); g.lineTo(1980, 356); g.quadraticCurveTo(1950, 480, 1810, 462); g.closePath(); g.stroke(); g.fill();
    g.save(); g.translate(250, 48); g.rotate(-0.12); g.fillStyle = '#ffd166'; g.lineWidth = 11; g.beginPath(); g.moveTo(-70, 40); g.lineTo(-84, -26); g.lineTo(-38, 6); g.lineTo(0, -40); g.lineTo(38, 6); g.lineTo(84, -26); g.lineTo(70, 40); g.closePath(); g.stroke(); g.fill(); g.restore();
    for (const [w, col] of [[42, '#14101c'], [26, '#f8f9fa']]) { g.strokeStyle = col; g.lineWidth = w; g.beginPath(); g.arc(770, 262, 212, -Math.PI + 0.22, -0.22); g.stroke(); }
    for (const x of [560, 980]) { g.fillStyle = '#14101c'; g.beginPath(); g.ellipse(x, 262, 50, 78, 0, 0, TAU); g.fill(); g.fillStyle = '#ff4d6d'; g.beginPath(); g.ellipse(x, 262, 38, 66, 0, 0, TAU); g.fill(); g.fillStyle = 'rgba(255,255,255,0.5)'; g.beginPath(); g.ellipse(x - 12, 236, 9, 22, 0.2, 0, TAU); g.fill(); }
    drips(g, r, 200, 480, 430, '#0b5d8a', 7, 50); drips(g, r, 1060, 1380, 424, '#e8470b', 8, 54); g.fillStyle = '#ffffff'; for (let i = 0; i < 9; i++) { star(g, 120 + i * 226 + r() * 60, 50 + r() * 60, 15 + r() * 12, 4, 0.22); g.fill(); }
    for (let i = 0; i < 260; i++) { g.fillStyle = ['#ffffff', '#22d1c3', '#f72585', '#ffd166'][r() * 4 | 0]; g.globalAlpha = 0.55; g.beginPath(); g.arc(r() * 2048, r() * 512, 0.8 + r() * r() * 5, 0, TAU); g.fill(); } g.globalAlpha = 1; g.restore();
  }
  weather(g, 1024, 1024); return c;
}
/** Makes fresh paint look a few summers old. */
function weather(g, w, h) { const r = rng(77); for (let i = 0; i < 500; i++) { g.fillStyle = `rgba(178,170,158,${0.05 + r() * 0.22})`; g.beginPath(); g.ellipse(r() * w, r() * h, 1 + r() * r() * 9, 1 + r() * r() * 5, r() * 3, 0, TAU); g.fill(); } for (let i = 0; i < 60; i++) { g.fillStyle = 'rgba(50,40,34,0.05)'; g.fillRect(r() * w, 0, 2 + r() * 14, h); } }

export const ART = { skate: [0, 0, 1024, 256], wave: [0, 256, 1024, 256], sun: [2, 514, 508, 508], bolt: [514, 514, 252, 252], cat: [770, 514, 252, 252], tape: [514, 770, 252, 252], eye: [770, 770, 252, 252] };
/** SKATE lettering, a long wave, a round floor painting and four small characters. */
export function muralArt() {
  const c = canvas(1024), g = c.getContext('2d'), r = rng(50), at = ([x, y, w, h], fn) => { g.save(); g.beginPath(); g.rect(x - 2, y - 2, w + 4, h + 4); g.clip(); g.translate(x, y); fn(w, h); g.restore(); }; g.clearRect(0, 0, 1024, 1024);
  at(ART.skate, (w, h) => {
    const f = g.createLinearGradient(0, 0, w, h); f.addColorStop(0, '#0b3c5d'); f.addColorStop(0.5, '#1d7874'); f.addColorStop(1, '#0b3c5d'); g.fillStyle = f; g.fillRect(-4, -4, w + 8, h + 8);
    for (let i = 0; i < 13; i++) { g.fillStyle = i % 2 ? 'rgba(255,255,255,0.10)' : 'rgba(255,209,102,0.22)'; g.beginPath(); g.moveTo(i * 88 - 40, h); g.lineTo(i * 88 + 4, h); g.lineTo(i * 88 + 100, 0); g.lineTo(i * 88 + 56, 0); g.fill(); }
    const a = ['#fffbe0', '#ffe15a', '#ff9f1c', '#e8470b'], b = ['#fff3f8', '#ff9ecb', '#f72585', '#8a1378']; piece(g, [['S', 150, 128, 1.72, 1.72, -0.06, 0], ['K', 328, 126, 1.72, 1.76, 0.03, 0], ['A', 508, 130, 1.76, 1.72, -0.02, 0], ['T', 690, 126, 1.72, 1.76, 0.04, 0], ['E', 866, 130, 1.68, 1.72, -0.04, 0]], { fat: 23, colors: [a, b], deep: '#0a2239', depth: [12, 11] }); drips(g, r, 80, 950, 214, '#e8470b', 6, 24);
  });
  at(ART.wave, (w, h) => { const f = g.createLinearGradient(0, 0, 0, h); f.addColorStop(0, '#ffd9a0'); f.addColorStop(1, '#ff9a76'); g.fillStyle = f; g.fillRect(-4, -4, w + 8, h + 8); g.fillStyle = '#fff1c9'; g.beginPath(); g.arc(760, 96, 62, 0, TAU); g.fill();
    ['#ffb35c', '#f2694a', '#c93c5d', '#7b2d6b', '#3b1f5b'].forEach((col, i) => { g.fillStyle = col; g.beginPath(); g.moveTo(-4, h + 4); for (let x = -4; x <= w + 4; x += 8) { const t = x / w * TAU; g.lineTo(x, 92 + i * 34 + Math.sin(t * (2 + i % 3) + i * 1.7) * (26 - i * 3) + Math.sin(t * 5 + i) * 6); } g.lineTo(w + 4, h + 4); g.fill(); g.strokeStyle = 'rgba(255,255,255,0.35)'; g.lineWidth = 2.5; g.stroke(); });
    g.strokeStyle = '#2a1840'; g.lineWidth = 4; for (let i = 0; i < 7; i++) { const x = 90 + i * 60, y = 40 + Math.sin(i * 2) * 20; g.beginPath(); g.moveTo(x - 13, y - 5); g.quadraticCurveTo(x - 4, y - 9, x, y); g.quadraticCurveTo(x + 4, y - 9, x + 13, y - 5); g.stroke(); } });
  at(ART.sun, (w, h) => { const m = w / 2; for (let i = 0; i < 24; i++) { g.fillStyle = i % 2 ? '#f2694a' : '#ffc857'; g.beginPath(); g.moveTo(m, m); g.arc(m, m, m - 4, i / 24 * TAU, (i + 1) / 24 * TAU); g.fill(); } for (const [q, col] of [[0.74, '#fdf3df'], [0.70, '#1f8a8a'], [0.52, '#fdf3df'], [0.48, '#e94f64'], [0.27, '#fdf3df'], [0.23, '#ffc857']]) { g.fillStyle = col; g.beginPath(); g.arc(m, m, m * q, 0, TAU); g.fill(); } g.fillStyle = '#fdf3df'; for (let i = 0; i < 12; i++) { const a = i / 12 * TAU; star(g, m + Math.cos(a) * m * 0.61, m + Math.sin(a) * m * 0.61, 13, 4, 0.35, a); g.fill(); } g.globalCompositeOperation = 'destination-out'; for (let i = 0; i < 300; i++) { g.globalAlpha = 0.15 + r() * 0.5; g.beginPath(); g.ellipse(r() * w, r() * h, 1 + r() * r() * 12, 1 + r() * r() * 5, r() * 3, 0, TAU); g.fill(); } g.globalAlpha = 1; g.globalCompositeOperation = 'source-over'; });
  const ink = '#17121f'; g.lineJoin = g.lineCap = 'round';
  at(ART.bolt, (w, h) => { g.fillStyle = '#ffe15a'; g.strokeStyle = ink; g.lineWidth = 13; g.beginPath(); [[150, 14], [52, 142], [112, 142], [84, 238], [204, 98], [136, 98], [186, 14]].forEach(p => g.lineTo(...p)); g.closePath(); g.stroke(); g.fill(); g.fillStyle = 'rgba(255,255,255,0.6)'; g.beginPath(); [[146, 34], [84, 122], [100, 122], [160, 34]].forEach(p => g.lineTo(...p)); g.fill(); });
  at(ART.cat, (w, h) => { g.fillStyle = '#ff9f1c'; g.strokeStyle = ink; g.lineWidth = 11; g.beginPath(); g.moveTo(44, 26); g.lineTo(96, 64); g.quadraticCurveTo(126, 56, 156, 64); g.lineTo(208, 26); g.quadraticCurveTo(232, 110, 214, 166); g.quadraticCurveTo(180, 232, 126, 230); g.quadraticCurveTo(70, 232, 38, 166); g.quadraticCurveTo(20, 110, 44, 26); g.stroke(); g.fill(); g.fillStyle = '#fff'; for (const x of [86, 166]) { g.beginPath(); g.ellipse(x, 128, 23, 27, 0, 0, TAU); g.fill(); g.stroke(); } g.fillStyle = ink; for (const x of [92, 160]) { g.beginPath(); g.arc(x, 132, 10, 0, TAU); g.fill(); } g.beginPath(); g.moveTo(116, 164); g.lineTo(136, 164); g.lineTo(126, 176); g.fill(); g.lineWidth = 6; g.beginPath(); g.moveTo(96, 184); g.quadraticCurveTo(126, 214, 156, 184); g.stroke(); });
  at(ART.tape, (w, h) => { g.fillStyle = '#22d1c3'; g.strokeStyle = ink; g.lineWidth = 11; g.beginPath(); g.rect(16, 50, 220, 152); g.stroke(); g.fill(); g.fillStyle = '#fdf3df'; g.fillRect(34, 70, 184, 82); g.fillStyle = '#f72585'; g.fillRect(34, 70, 184, 18); g.fillStyle = ink; g.fillRect(66, 100, 120, 40); for (const x of [90, 162]) { g.fillStyle = '#fdf3df'; g.beginPath(); g.arc(x, 120, 14, 0, TAU); g.fill(); g.fillStyle = ink; star(g, x, 120, 11, 6, 0.6); g.fill(); } g.fillStyle = ink; g.beginPath(); g.moveTo(66, 202); g.lineTo(80, 168); g.lineTo(172, 168); g.lineTo(186, 202); g.fill(); });
  at(ART.eye, (w, h) => { g.strokeStyle = ink; g.lineWidth = 11; g.fillStyle = '#e94f64'; for (let i = 0; i < 9; i++) { const a = i / 9 * TAU; g.beginPath(); g.ellipse(126 + Math.cos(a) * 74, 126 + Math.sin(a) * 74, 38, 24, a, 0, TAU); g.stroke(); g.fill(); } g.fillStyle = '#ffe15a'; g.beginPath(); g.arc(126, 126, 56, 0, TAU); g.stroke(); g.fill(); g.fillStyle = ink; g.beginPath(); g.arc(108, 118, 7, 0, TAU); g.arc(146, 118, 7, 0, TAU); g.fill(); g.lineWidth = 7; g.beginPath(); g.arc(126, 128, 26, 0.3, Math.PI - 0.3); g.stroke(); });
  weather(g, 1024, 506); return c;
}
/** Rows of windows for the far towers: one picture is 12 x 12 m. */
export function windows() { const c = canvas(128), g = c.getContext('2d'), r = rng(15); g.fillStyle = '#c9c4bd'; g.fillRect(0, 0, 128, 128); for (let y = 0; y < 4; y++) for (let x = 0; x < 6; x++) { g.fillStyle = r() < 0.14 ? '#ffd992' : ['#5d6f80', '#6b7d8c', '#54636f'][r() * 3 | 0]; g.fillRect(x * 21.3 + 4, y * 32 + 7, 14, 19); } return c; }
