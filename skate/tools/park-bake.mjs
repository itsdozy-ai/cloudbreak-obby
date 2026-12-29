// Works out how much sky every point of the park can see, and writes it to js/park/shade.js (the other maps: shade-<map>.js).
// Run after changing the park or a map:  node tools/park-bake.mjs [map]
import { Worker, isMainThread, parentPort, workerData } from 'node:worker_threads';
import { writeFileSync } from 'node:fs';
import { cpus } from 'node:os';
import { layout } from '../js/park/layout.js';
import { MAPS } from '../js/park/maps.js';

const RAYS = 96, FAR = 9, FAR2 = 26; // rays a point; walls matter fully when near and hardly at FAR
async function geometry() { // same points and order as the game uses
  const src = await import('../js/park/skin.js'), map = isMainThread ? process.argv[2] : workerData.map, { K } = map ? MAPS.find(m => m.id === map).make() : layout(); return src.skin(K.M);
}
function tree(pos, idx) { // boxes in boxes
  const n = idx.length / 3, order = Uint32Array.from({ length: n }, (_, i) => i), c = new Float32Array(n * 3), lo = new Float32Array(n * 3), hi = new Float32Array(n * 3);
  for (let t = 0; t < n; t++) for (let k = 0; k < 3; k++) { const a = pos[idx[t * 3] * 3 + k], b = pos[idx[t * 3 + 1] * 3 + k], d = pos[idx[t * 3 + 2] * 3 + k]; lo[t * 3 + k] = Math.min(a, b, d); hi[t * 3 + k] = Math.max(a, b, d); c[t * 3 + k] = (a + b + d) / 3; }
  const box = [], kids = [];
  const make = (s, e) => {
    const id = kids.length; kids.push(null); const b = [1e9, 1e9, 1e9, -1e9, -1e9, -1e9]; for (let i = s; i < e; i++) for (let k = 0; k < 3; k++) { b[k] = Math.min(b[k], lo[order[i] * 3 + k]); b[k + 3] = Math.max(b[k + 3], hi[order[i] * 3 + k]); } box.push(...b);
    if (e - s <= 4) { kids[id] = [-1, s, e]; return id; } let ax = 0; for (let k = 1; k < 3; k++) if (b[k + 3] - b[k] > b[ax + 3] - b[ax]) ax = k; const part = order.subarray(s, e).slice().sort((p, q) => c[p * 3 + ax] - c[q * 3 + ax]); order.set(part, s); const m = (s + e) >> 1; const l = make(s, m), r = make(m, e); kids[id] = [l, r, 0]; return id;
  };
  make(0, n); return { box: Float32Array.from(box), kids: Int32Array.from(kids.flat()), order };
}
function shoot({ box, kids, order }, pos, idx, ox, oy, oz, dx, dy, dz, max) {
  const st = [0], ix = 1 / dx, iy = 1 / dy, iz = 1 / dz; let best = max;
  while (st.length) {
    const i = st.pop(), b = i * 6, a0 = (box[b] - ox) * ix, a1 = (box[b + 3] - ox) * ix, b0 = (box[b + 1] - oy) * iy, b1 = (box[b + 4] - oy) * iy, c0 = (box[b + 2] - oz) * iz, c1 = (box[b + 5] - oz) * iz;
    const n = Math.max(Math.min(a0, a1), Math.min(b0, b1), Math.min(c0, c1)), f = Math.min(Math.max(a0, a1), Math.max(b0, b1), Math.max(c0, c1)); if (f < 0 || n > f || n > best) continue;
    if (kids[i * 3] >= 0) { st.push(kids[i * 3], kids[i * 3 + 1]); continue; }
    for (let q = kids[i * 3 + 1]; q < kids[i * 3 + 2]; q++) {
      const t = order[q] * 3, A = idx[t] * 3, B = idx[t + 1] * 3, C = idx[t + 2] * 3, ex = pos[B] - pos[A], ey = pos[B + 1] - pos[A + 1], ez = pos[B + 2] - pos[A + 2], fx = pos[C] - pos[A], fy = pos[C + 1] - pos[A + 1], fz = pos[C + 2] - pos[A + 2];
      const px = dy * fz - dz * fy, py = dz * fx - dx * fz, pz = dx * fy - dy * fx, det = ex * px + ey * py + ez * pz; if (Math.abs(det) < 1e-12) continue; const inv = 1 / det, tx = ox - pos[A], ty = oy - pos[A + 1], tz = oz - pos[A + 2], u = (tx * px + ty * py + tz * pz) * inv; if (u < 0 || u > 1) continue;
      const qx = ty * ez - tz * ey, qy = tz * ex - tx * ez, qz = tx * ey - ty * ex, v = (dx * qx + dy * qy + dz * qz) * inv; if (v < 0 || u + v > 1) continue; const d = (fx * qx + fy * qy + fz * qz) * inv; if (d > 1e-4 && d < best) best = d;
    }
  }
  return best;
}
const S = await geometry(), count = S.pos.length / 3;
if (isMainThread) {
  const t0 = Date.now(), out = new Uint8Array(count), jobs = Math.max(1, cpus().length);
  await Promise.all(Array.from({ length: jobs }, (_, k) => new Promise((ok, no) => { const w = new Worker(new URL(import.meta.url), { workerData: { k, jobs, map: process.argv[2] } }); w.on('message', m => { for (let i = k, j = 0; i < count; i += jobs, j++) out[i] = m[j]; ok(); }); w.on('error', no); })));
  writeFileSync(new URL(`../js/park/shade${process.argv[2] ? '-' + process.argv[2] : ''}.js`, import.meta.url), `// Made by tools/park-bake.mjs: how much sky each point sees. Do not edit.\nexport const FITS = ${count}, SHADE = '${Buffer.from(out).toString('base64')}';\n`);
  console.log(`${count} points, ${RAYS} rays each, ${((Date.now() - t0) / 1000).toFixed(1)} s, mean ${(out.reduce((a, b) => a + b, 0) / count / 255).toFixed(3)}`);
} else {
  const { k, jobs } = workerData, hide = S.mats.indexOf('fence'), idx = []; for (let t = 0; t < S.mat.length; t++) if (S.mat[t] !== hide) idx.push(S.index[t * 3], S.index[t * 3 + 1], S.index[t * 3 + 2]); const ix = Uint32Array.from(idx), B = tree(S.pos, ix);
  // Pull every point a little into its own faces, so that corners do not look out through a wall.
  const mid = new Float32Array(count * 3), num = new Float32Array(count); for (let t = 0; t < S.index.length; t += 3) for (let c = 0; c < 3; c++) { const v = S.index[t + c]; for (let q = 0; q < 3; q++) for (let j = 0; j < 3; j++) mid[v * 3 + j] += S.pos[S.index[t + q] * 3 + j] / 3; num[v]++; }
  const out = new Uint8Array(Math.ceil((count - k) / jobs));
  for (let i = k, o = 0; i < count; i += jobs, o++) {
    const n = [S.nor[i * 3], S.nor[i * 3 + 1], S.nor[i * 3 + 2]], a = Math.abs(n[1]) < 0.9 ? [n[2], 0, -n[0]] : [0, -n[2], n[1]], l = Math.hypot(...a), T = a.map(q => q / l), U = [n[1] * T[2] - n[2] * T[1], n[2] * T[0] - n[0] * T[2], n[0] * T[1] - n[1] * T[0]];
    const m = [0, 1, 2].map(j => mid[i * 3 + j] / Math.max(1, num[i]) - S.pos[i * 3 + j]), ml = Math.hypot(...m) || 1, e = Math.min(0.04, ml * 0.3) / ml, P = [0, 1, 2].map(j => S.pos[i * 3 + j] + m[j] * e + n[j] * 0.012); let sum = 0; const spin = (i * 0.61803) % 1;
    for (let r = 0; r < RAYS; r++) { const u = (r + 0.5) / RAYS, w = (r * 0.6180339 + spin) % 1 * Math.PI * 2, s = Math.sqrt(u), c = Math.sqrt(1 - u), x = s * Math.cos(w), y = s * Math.sin(w), d = [0, 1, 2].map(j => T[j] * x + U[j] * y + n[j] * c + 1e-7); const t = shoot(B, S.pos, ix, ...P, ...d, FAR2); sum += t >= FAR2 ? 1 : Math.min(1, 0.10 + 0.9 * Math.pow(Math.min(1, t / FAR), 0.75)); }
    out[o] = Math.round(255 * Math.pow(Math.min(1, sum / RAYS), 0.92));
  }
  parentPort.postMessage(out);
}
