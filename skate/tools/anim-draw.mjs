// A small picture maker for checking the animation: draws a solid figure and the board from any side,
// many frames on one sheet, written as PNG. No browser needed.
import { deflateSync } from 'node:zlib';
import { writeFileSync, mkdirSync } from 'node:fs';
import { dirname } from 'node:path';
import { v3, quat } from '../js/core/math.js';
import { B, SOLE, ANKLE } from '../js/core/rig.js';
const crcT = Array.from({ length: 256 }, (_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xEDB88320 ^ n >>> 1 : n >>> 1; return n >>> 0; });
const crc = b => { let c = ~0; for (const x of b) c = crcT[(c ^ x) & 255] ^ c >>> 8; return ~c >>> 0; };
export function savePng(file, w, h, rgb) {
  const raw = Buffer.alloc((w * 3 + 1) * h); for (let y = 0; y < h; y++) Buffer.from(rgb.buffer, y * w * 3, w * 3).copy(raw, y * (w * 3 + 1) + 1);
  const part = (t, d) => { const b = Buffer.concat([Buffer.from(t), d]), o = Buffer.alloc(b.length + 8); o.writeUInt32BE(d.length); b.copy(o, 4); o.writeUInt32BE(crc(b), b.length + 4); return o; };
  const head = Buffer.alloc(13); head.writeUInt32BE(w); head.writeUInt32BE(h, 4); head[8] = 8; head[9] = 2;
  mkdirSync(dirname(file), { recursive: true });
  writeFileSync(file, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), part('IHDR', head), part('IDAT', deflateSync(raw)), part('IEND', Buffer.alloc(0))]));
}
const FONT = { A: '757', }; void FONT;
const GLYPH = '0:757575,1:262227,2:717477,3:717177'; void GLYPH;
const F = {}; // 3x5 letters, one number per row
'0 7 5 5 5 7|1 2 6 2 2 7|2 7 1 7 4 7|3 7 1 7 1 7|4 5 5 7 1 1|5 7 4 7 1 7|6 7 4 7 5 7|7 7 1 1 2 2|8 7 5 7 5 7|9 7 5 7 1 7|a 2 5 7 5 5|b 6 5 6 5 6|c 3 4 4 4 3|d 6 5 5 5 6|e 7 4 6 4 7|f 7 4 6 4 4|g 3 4 5 5 3|h 5 5 7 5 5|i 7 2 2 2 7|j 1 1 1 5 2|k 5 5 6 5 5|l 4 4 4 4 7|m 5 7 7 5 5|n 6 5 5 5 5|o 2 5 5 5 2|p 6 5 6 4 4|q 2 5 5 6 3|r 6 5 6 5 5|s 3 4 2 1 6|t 7 2 2 2 2|u 5 5 5 5 7|v 5 5 5 5 2|w 5 5 7 7 5|x 5 5 2 5 5|y 5 5 2 2 2|z 7 1 2 4 7|- 0 0 7 0 0|. 0 0 0 0 2|= 0 7 0 7 0'.split('|').forEach(s => { const a = s.split(' '); F[a[0]] = a.slice(1).map(Number); });

const SKIN = [0.62, 0.42, 0.30], L = [0.95, 0.55, 0.25], R = [0.25, 0.60, 0.95], TOP = [0.72, 0.74, 0.70], PANT = [0.45, 0.45, 0.5];
const half = (a, b) => a.map((x, i) => (x + b[i]) / 2);
export class Sheet {
  constructor(cols, rows, cell = 200) { this.cols = cols; this.cell = cell; this.w = cols * cell; this.h = rows * cell; this.rgb = new Uint8Array(this.w * this.h * 3).fill(226); this.n = 0; }
  /** Draws one frame in the next cell. view: {yaw, pitch, at, size (metres across the cell)}. prop(draw) may add rails and so on. */
  frame(pose, view, label = '', prop) {
    const c = this.cell, X0 = (this.n % this.cols) * c, Y0 = (this.n / this.cols | 0) * c; this.n++;
    if (Y0 + c > this.h) return;
    const z = new Float32Array(c * c).fill(1e9), sc = c / view.size;
    const cy = Math.cos(view.yaw), sy = Math.sin(view.yaw), cp = Math.cos(view.pitch), sp = Math.sin(view.pitch);
    const back = [sy * cp, sp, cy * cp], right = [cy, 0, -sy], up = v3.cross(back, right), at = view.at || [0, 0.75, 0], light = v3.norm(v3.add(v3.mul(back, 0.7), [0.35, 0.9, 0.1]));
    const px = (x, y, d, col, k) => { const i = y * c + x; if (d < z[i]) { z[i] = d; const o = ((Y0 + y) * this.w + X0 + x) * 3; for (let n = 0; n < 3; n++) this.rgb[o + n] = Math.max(0, Math.min(255, col[n] * k * 255)); } };
    const ball = (p, r, col) => {
      const q = v3.sub(p, at), x = v3.dot(q, right) * sc + c / 2, y = c / 2 - v3.dot(q, up) * sc, d = -v3.dot(q, back), R = r * sc;
      for (let j = Math.max(0, Math.ceil(y - R)); j <= Math.min(c - 1, y + R); j++) for (let i = Math.max(0, Math.ceil(x - R)); i <= Math.min(c - 1, x + R); i++) {
        const u = (i - x) / R, v = (y - j) / R, w = 1 - u * u - v * v; if (w < 0) continue; const e = Math.sqrt(w);
        const n = [0, 1, 2].map(k => right[k] * u + up[k] * v + back[k] * e);
        px(i, j, d - e * r, col, 0.42 + 0.68 * Math.max(0, v3.dot(n, light)));
      }
    };
    const cap = (a, b, r0, r1, col) => { const n = Math.max(2, Math.ceil(v3.dist(a, b) / (Math.min(r0, r1) * 0.35))); for (let i = 0; i <= n; i++) ball(v3.lerp(a, b, i / n), r0 + (r1 - r0) * i / n, col); };
    const quad = (a, b, d, e, col) => {
      const nn = v3.norm(v3.cross(v3.sub(b, a), v3.sub(e, a))), k = 0.5 + 0.55 * Math.abs(v3.dot(nn, light));
      const n = Math.ceil(Math.max(v3.dist(a, b), v3.dist(e, d)) * sc * 1.5), m = Math.ceil(Math.max(v3.dist(a, e), v3.dist(b, d)) * sc * 1.5);
      for (let i = 0; i <= n; i++) for (let j = 0; j <= m; j++) { const p = v3.lerp(v3.lerp(a, b, i / n), v3.lerp(e, d, i / n), j / m), q = v3.sub(p, at), x = Math.round(v3.dot(q, right) * sc + c / 2), y = Math.round(c / 2 - v3.dot(q, up) * sc); if (x >= 0 && y >= 0 && x < c && y < c) px(x, y, -v3.dot(q, back), typeof col === 'function' ? col(p) : col, k); }
    };
    const D = { ball, cap, quad };
    // Ground with metre lines every half metre.
    const g = view.ground === undefined ? 0 : view.ground;
    if (g !== null) quad([-2.5, g, -2.5], [2.5, g, -2.5], [2.5, g, 2.5], [-2.5, g, 2.5], p => { const f = q => Math.abs(q * 2 - Math.round(q * 2)) < 0.03; return f(p[0]) || f(p[2] - (view.scroll || 0)) ? [0.55, 0.57, 0.6] : [0.74, 0.74, 0.72]; });
    if (prop) prop(D);
    const P = pose.p, Q = pose.q, at2 = (b, o) => v3.add(P[b], quat.rot(Q[b], o));
    // Body
    cap(at2(B.hips, [0.075, -0.03, 0]), at2(B.hips, [-0.075, -0.03, 0]), 0.095, 0.095, PANT);
    cap(P[B.spine], P[B.chest], 0.115, 0.125, TOP);
    cap(at2(B.chest, [0.09, 0.02, 0.01]), at2(B.chest, [0.10, 0.14, 0]), 0.085, 0.075, half(TOP, L)); cap(at2(B.chest, [-0.09, 0.02, 0.01]), at2(B.chest, [-0.10, 0.14, 0]), 0.085, 0.075, half(TOP, R));
    cap(at2(B.chest, [0, 0, 0.03]), at2(B.chest, [0, 0.16, 0.03]), 0.10, 0.09, TOP);
    cap(P[B.neck], P[B.head], 0.05, 0.05, SKIN);
    ball(at2(B.head, [0, 0.10, 0.01]), 0.095, SKIN); ball(at2(B.head, [0, 0.135, -0.005]), 0.095, [0.12, 0.1, 0.1]); ball(at2(B.head, [0, 0.085, 0.105]), 0.022, SKIN); ball(at2(B.head, [0, 0.05, 0.03]), 0.07, SKIN);
    for (const s of [1, -1]) { ball(at2(B.head, [s * 0.095, 0.10, 0]), 0.035, s > 0 ? L : R); ball(at2(B.head, [s * 0.035, 0.115, 0.09]), 0.013, [0, 0, 0]); }
    for (const [S, col] of [['L', L], ['R', R]]) {
      cap(P[B['thigh' + S]], P[B['shin' + S]], 0.082, 0.056, half(col, PANT)); cap(P[B['shin' + S]], P[B['foot' + S]], 0.056, 0.040, half(col, PANT));
      const f = B['foot' + S], t = B['toe' + S];
      cap(at2(f, [0, -ANKLE + 0.035, SOLE.heel + 0.035]), at2(f, [0, -ANKLE + 0.035, 0.10]), 0.035, 0.038, col); cap(at2(f, [0, -ANKLE + 0.02, 0.10]), at2(t, [0, -0.01, 0.055]), 0.036, 0.03, col); cap(P[f], at2(f, [0, -0.03, 0.06]), 0.042, 0.035, col);
      cap(P[B['clav' + S]], P[B['arm' + S]], 0.05, 0.055, half(TOP, col)); cap(P[B['arm' + S]], P[B['fore' + S]], 0.048, 0.038, half(col, SKIN)); cap(P[B['fore' + S]], P[B['hand' + S]], 0.037, 0.026, SKIN);
      const h = B['hand' + S], n = B['fingers' + S], th = B['thumb' + S];
      cap(P[h], P[n], 0.028, 0.026, col); cap(P[n], at2(n, S === 'L' ? [0.05, -0.065, 0.005] : [-0.05, -0.065, 0.005]), 0.02, 0.012, col); cap(P[th], at2(th, S === 'L' ? [0.02, -0.045, 0.02] : [-0.02, -0.045, 0.02]), 0.012, 0.009, half(col, [1, 1, 1]));
    }
    // Board: grip black, underside red, nose end marked white
    { const brd = pose.board;
    const bp = (x, y, zz) => v3.add(brd.p, quat.rot(brd.q, [x, y, zz])), K = 0.255, up20 = 0.15 * 0.364;
    const st = [[-0.405, up20, 0.055], [-0.36, up20 * 0.7, 0.095], [-K, 0, 0.105], [K, 0, 0.105], [0.36, up20 * 0.7, 0.095], [0.405, up20, 0.055]];
    for (let i = 0; i < 5; i++) for (const [y, col] of [[0.105, i === 4 ? [0.5, 0.5, 0.5] : [0.13, 0.13, 0.14]], [0.092, i === 4 ? [1, 0.8, 0.3] : [0.85, 0.2, 0.2]]]) { const [a, b] = [st[i], st[i + 1]]; quad(bp(-a[2], y + a[1], a[0]), bp(a[2], y + a[1], a[0]), bp(b[2], y + b[1], b[0]), bp(-b[2], y + b[1], b[0]), col); }
    for (const s of [1, -1]) { cap(bp(-0.07, 0.05, s * 0.18), bp(0.07, 0.05, s * 0.18), 0.015, 0.015, [0.6, 0.6, 0.62]); for (const e of [1, -1]) cap(bp(e * 0.075, 0.027, s * 0.18), bp(e * 0.097, 0.027, s * 0.18), 0.027, 0.027, [0.95, 0.95, 0.9]); }
    }
    let x = X0 + 4; for (const ch of String(label).toLowerCase()) { const G = F[ch]; if (G) for (let r = 0; r < 5; r++) for (let q = 0; q < 3; q++) if (G[r] >> 2 - q & 1) for (let a = 0; a < 4; a++) { const o = ((Y0 + 4 + r * 2 + (a >> 1)) * this.w + x + q * 2 + (a & 1)) * 3; this.rgb[o] = this.rgb[o + 1] = this.rgb[o + 2] = 10; } x += 8; }
    for (let i = 0; i < c; i++) for (const o of [(Y0 * this.w + X0 + i) * 3, ((Y0 + i) * this.w + X0) * 3]) this.rgb[o] = this.rgb[o + 1] = this.rgb[o + 2] = 150;
  }
  save(file) { savePng(file, this.w, this.h, this.rgb); }
}
/** Usual cameras. The rider rolls towards +Z with the chest to -X. */
export const VIEW = {
  chest: { yaw: -Math.PI / 2, pitch: 0.12, size: 2.1 },  // from the toe side: he rolls to the left of the picture... towards +Z
  back: { yaw: Math.PI / 2, pitch: 0.12, size: 2.1 },
  front: { yaw: 0, pitch: 0.12, size: 2.1 },
  three: { yaw: -0.75, pitch: 0.28, size: 2.1 },
  rear: { yaw: 2.4, pitch: 0.3, size: 2.1 },
  top: { yaw: -1.57, pitch: 1.4, size: 2.1 },
};
