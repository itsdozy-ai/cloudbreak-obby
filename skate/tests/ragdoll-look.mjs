// For looking at falls: tests/ragdoll-sheet.mjs draws sheets of pictures with it.
// A tiny software renderer: the park as shaded triangles, the skater as round limbs.
import { deflateSync } from 'node:zlib';
import { v3, quat } from '../js/core/math.js';
import { B, OFFSET, PARENT, COUNT, REST, newPose } from '../js/core/rig.js';

export function png(w, h, rgb) {
  const crcT = Array.from({ length: 256 }, (_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ n >>> 1 : n >>> 1; return n >>> 0; });
  const crc = b => { let c = 0xffffffff; for (const x of b) c = crcT[(c ^ x) & 255] ^ c >>> 8; return (c ^ 0xffffffff) >>> 0; };
  const chunk = (t, d) => { const o = Buffer.alloc(12 + d.length); o.writeUInt32BE(d.length); o.write(t, 4); d.copy(o, 8); o.writeUInt32BE(crc(o.subarray(4, 8 + d.length)), 8 + d.length); return o; };
  const raw = Buffer.alloc((w * 3 + 1) * h); for (let y = 0; y < h; y++) Buffer.from(rgb.buffer, y * w * 3, w * 3).copy(raw, y * (w * 3 + 1) + 1);
  const ih = Buffer.alloc(13); ih.writeUInt32BE(w); ih.writeUInt32BE(h, 4); ih[8] = 8; ih[9] = 2;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ih), chunk('IDAT', deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]);
}

export class Sheet {
  constructor(cols, rows, w = 260, h = 200) { Object.assign(this, { cols, rows, w, h, W: cols * w, H: rows * h }); this.rgb = new Uint8Array(this.W * this.H * 3).fill(150); this.z = new Float32Array(this.W * this.H).fill(1e9); }
  view(col, row, eye, at, fov = 0.7) {
    const f = v3.norm(v3.sub(at, eye)), r = v3.norm(v3.cross(f, [0, 1, 0])), u = v3.cross(r, f), k = this.h / 2 / Math.tan(fov / 2);
    this.cam = { eye, f, r, u, k, x0: col * this.w, y0: row * this.h };
    for (let y = 0; y < this.h - 2; y++) for (let x = 0; x < this.w - 2; x++) { const o = (this.cam.y0 + y) * this.W + this.cam.x0 + x; this.rgb[o * 3] = 190; this.rgb[o * 3 + 1] = 205; this.rgb[o * 3 + 2] = 220; }
  }
  put(x, y, z, c, l) { if (x < 0 || y < 0 || x >= this.w - 2 || y >= this.h - 2) return; const o = (this.cam.y0 + y) * this.W + this.cam.x0 + x; if (z >= this.z[o]) return; this.z[o] = z; for (let k = 0; k < 3; k++) this.rgb[o * 3 + k] = Math.min(255, c[k] * l); }
  cs(p) { const c = this.cam, d = v3.sub(p, c.eye); return [v3.dot(d, c.r), v3.dot(d, c.u), v3.dot(d, c.f)]; }
  ball(p, r, col) {
    const c = this.cam, q = this.cs(p); if (q[2] < 0.2) return; const s = c.k / q[2], cx = this.w / 2 + q[0] * s, cy = this.h / 2 - q[1] * s, R = r * s;
    for (let y = Math.ceil(cy - R); y <= cy + R; y++) for (let x = Math.ceil(cx - R); x <= cx + R; x++) {
      const a = (x - cx) / R, b = (cy - y) / R, d = 1 - a * a - b * b; if (d < 0) continue; const n = Math.sqrt(d);
      const up = b * c.u[1] - n * c.f[1]; this.put(x, y, q[2] - n * r, col, 0.55 + 0.3 * up + 0.2 * n);
    }
  }
  stick(a, b, ra, rb, col) { const n = Math.max(2, Math.ceil(v3.dist(a, b) / 0.008)); for (let i = 0; i <= n; i++) this.ball(v3.lerp(a, b, i / n), ra + (rb - ra) * i / n, col); }
  tri(a, b, c, base, check) {
    const n = v3.norm(v3.cross(v3.sub(b, a), v3.sub(c, a))); let poly = [a, b, c].map(p => [this.cs(p), p]);
    const cl = []; for (let i = 0; i < poly.length; i++) { const A = poly[i], C = poly[(i + 1) % poly.length], ia = A[0][2] > 0.2, ic = C[0][2] > 0.2; if (ia) cl.push(A); if (ia !== ic) { const t = (0.2 - A[0][2]) / (C[0][2] - A[0][2]); cl.push([v3.lerp(A[0], C[0], t), v3.lerp(A[1], C[1], t)]); } }
    const k = this.cam.k, l = 0.62 + 0.3 * n[1] + 0.12 * n[0] + 0.08 * n[2];
    for (let i = 1; i + 1 < cl.length; i++) {
      const P = [cl[0], cl[i], cl[i + 1]].map(([q, p]) => ({ x: this.w / 2 + q[0] / q[2] * k, y: this.h / 2 - q[1] / q[2] * k, i: 1 / q[2], p }));
      const [A, C, D] = P, ar = (C.x - A.x) * (D.y - A.y) - (D.x - A.x) * (C.y - A.y); if (Math.abs(ar) < 1e-6) continue;
      const x0 = Math.max(0, Math.ceil(Math.min(A.x, C.x, D.x))), x1 = Math.min(this.w - 3, Math.max(A.x, C.x, D.x)), y0 = Math.max(0, Math.ceil(Math.min(A.y, C.y, D.y))), y1 = Math.min(this.h - 3, Math.max(A.y, C.y, D.y));
      for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
        const v = ((x - A.x) * (D.y - A.y) - (D.x - A.x) * (y - A.y)) / ar, w = ((C.x - A.x) * (y - A.y) - (x - A.x) * (C.y - A.y)) / ar, u = 1 - v - w; if (u < 0 || v < 0 || w < 0) continue;
        const iz = u * A.i + v * C.i + w * D.i, m = g => (u * A.i * A.p[g] + v * C.i * C.p[g] + w * D.i * D.p[g]) / iz, X = m(0), Y = m(1), Z = m(2);
        const q = (Math.floor(X * 2 + 1e-4) + Math.floor(Y * 2 + 1e-4) + Math.floor(Z * 2 + 1e-4)) & 1; this.put(x, y, 1 / iz, base, l * (check && q ? 0.9 : 1));
      }
    }
  }
  park(solid, near, r = 9) { const { pos, index, mat } = solid; for (let i = 0; i < index.length; i += 3) { const p = [0, 1, 2].map(k => { const v = index[i + k] * 3; return [pos[v], pos[v + 1], pos[v + 2]]; }); const lo = [0, 2].every(k => Math.min(...p.map(q => q[k])) < near[k] + r && Math.max(...p.map(q => q[k])) > near[k] - r); if (lo) this.tri(...p, mat[i / 3] === 1 ? [120, 130, 150] : [178, 174, 166], true); } }
  skater(pose) {
    const p = pose.p, q = pose.q, at = (b, r) => v3.add(p[B[b]], quat.rot(q[B[b]], v3.sub(r, REST[B[b]]))), shirt = [215, 215, 210], pants = [60, 75, 110], skin = [190, 135, 100], shoe = [240, 240, 240];
    this.stick(at('hips', [0.08, 0.95, 0]), at('hips', [-0.08, 0.95, 0]), 0.10, 0.10, pants);
    this.stick(p[B.hips], p[B.spine], 0.11, 0.11, pants); this.stick(at('spine', [0.05, 1.12, 0]), at('spine', [-0.05, 1.12, 0]), 0.1, 0.1, shirt); this.stick(at('chest', [0.07, 1.30, 0]), at('chest', [-0.07, 1.30, 0]), 0.11, 0.11, shirt); this.stick(at('chest', [0.1, 1.40, 0]), at('chest', [-0.1, 1.40, 0]), 0.09, 0.09, shirt);
    this.ball(at('chest', [0, 1.38, 0.09]), 0.035, [200, 60, 50]); // a red dot on the chest: front
    this.stick(p[B.neck], p[B.head], 0.055, 0.055, skin); this.ball(at('head', [0, 1.70, -0.005]), 0.10, [40, 32, 30]); this.stick(at('head', [0, 1.70, 0.025]), at('head', [0, 1.63, 0.045]), 0.085, 0.06, skin); this.ball(at('head', [0, 1.665, 0.115]), 0.016, skin);
    this.ball(at('head', [0.09, 1.675, 0]), 0.035, [230, 90, 30]); this.ball(at('head', [-0.09, 1.675, 0]), 0.035, [230, 90, 30]);
    for (const s of ['L', 'R']) {
      const d = s === 'L' ? 1 : 0.72, k = s === 'L' ? 1 : -1, t = c => c.map(x => x * d);
      this.stick(p[B['clav' + s]], p[B['arm' + s]], 0.06, 0.06, shirt); this.stick(p[B['arm' + s]], p[B['fore' + s]], 0.053, 0.042, t(shirt)); this.stick(p[B['fore' + s]], p[B['hand' + s]], 0.042, 0.03, t(skin));
      this.stick(p[B['hand' + s]], p[B['fingers' + s]], 0.03, 0.03, t(skin)); this.stick(p[B['fingers' + s]], at('fingers' + s, [REST[B['fingers' + s]][0] + 0.045 * k, REST[B['fingers' + s]][1] - 0.058, 0.01]), 0.024, 0.014, t(skin)); this.stick(p[B['hand' + s]], p[B['thumb' + s]], 0.018, 0.012, t(skin));
      this.stick(p[B['thigh' + s]], p[B['shin' + s]], 0.085, 0.06, t(pants)); this.stick(p[B['shin' + s]], p[B['foot' + s]], 0.06, 0.043, t(pants));
      const f = REST[B['foot' + s]]; this.stick(at('foot' + s, [f[0], 0.043, f[2] - 0.04]), at('foot' + s, [f[0] + 0.01 * k, 0.04, f[2] + 0.12]), 0.043, 0.038, t(shoe)); this.stick(p[B['toe' + s]], at('toe' + s, [f[0] + 0.01 * k, 0.034, f[2] + 0.16]), 0.036, 0.034, t([220, 60, 60]));
    }
  }
  board({ p, q }) { const at = v => v3.add(p, quat.rot(q, v)); for (let x = -0.09; x <= 0.091; x += 0.018) { const e = 0.255, t = 0.405 - Math.abs(x) * 0.7; this.stick(at([x, 0.098, -e]), at([x, 0.098, e]), 0.008, 0.008, [150, 100, 60]); this.stick(at([x, 0.098, e]), at([x, 0.098 + (t - e) * 0.36, t]), 0.008, 0.008, [170, 110, 60]); this.stick(at([x, 0.098, -e]), at([x, 0.098 + (t - e) * 0.36, -t]), 0.008, 0.008, [120, 80, 50]); } for (const z of [-0.18, 0.18]) { this.stick(at([-0.08, 0.04, z]), at([0.08, 0.04, z]), 0.012, 0.012, [150, 150, 160]); for (const x of [-0.085, 0.085]) this.stick(at([x - 0.012, 0.027, z]), at([x + 0.012, 0.027, z]), 0.027, 0.027, [240, 235, 215]); } }
  png() { return png(this.W, this.H, this.rgb); }
}

/** A pose from bends in degrees: hips place and turn, then {spine:[x,y,z] ...} turns against the bone before. */
export function posed(at, turn, bends = {}) {
  const out = newPose(), D = Math.PI / 180;
  for (let b = 0; b < COUNT; b++) {
    const n = Object.keys(B)[b], e = bends[n] || [0, 0, 0], r = quat.mul(quat.z(e[2] * D), quat.mul(quat.y(e[1] * D), quat.x(e[0] * D))), a = PARENT[b];
    if (a < 0) { out.p[b] = [...at]; out.q[b] = quat.mul(turn, r); } else { out.q[b] = quat.mul(out.q[a], r); out.p[b] = v3.add(out.p[a], quat.rot(out.q[a], OFFSET[b])); }
  }
  return out;
}
/** Riding: sideways on the board, knees bent, arms a bit out. at: board place, frame: rider's turn. */
export function riding(at, frame, crouch = 1) {
  const c = crouch, pose = posed([0, 0, 0], quat.mul(frame, quat.y(-Math.PI / 2)), {
    hips: [12 * c, 0, 0], spine: [16 * c, 14, 0], chest: [10 * c, 14, 0], neck: [-10, 25, 0], head: [-10, 25, 0],
    armL: [-20, 0, 25], armR: [-10, 0, -20], foreL: [-30, 0, 0], foreR: [-40, 0, 0],
    thighL: [-52 * c, 0, 20], thighR: [-52 * c, 0, -20], shinL: [72 * c, 0, 0], shinR: [72 * c, 0, 0], footL: [-32 * c, 0, -20], footR: [-32 * c, 0, 20] });
  const up = quat.rot(frame, [0, 1, 0]), low = Math.min(...['footL', 'footR'].map(f => v3.dot(pose.p[B[f]], up))) - 0.09;
  const mid = v3.lerp(pose.p[B.footL], pose.p[B.footR], 0.5), off = v3.sub(v3.mad(at, up, 0.105 - low), v3.flat(mid, up));
  pose.p = pose.p.map(p => v3.add(p, off)); pose.board.p = [...at]; pose.board.q = [...frame]; return pose;
}
