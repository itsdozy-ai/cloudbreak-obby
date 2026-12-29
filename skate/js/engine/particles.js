// Small soft sprites: concrete dust and sparks. All of them go out in one draw call.
import { toLinear } from './sky.js';
const MOST = 384;

export function createParticles() {
  const P = { count: 0, data: new Float32Array(MOST * 16) }, live = [];
  const look = {
    dust: { n: 8, size: 0.05, grow: 0.35, life: 0.8, spread: 0.5, alpha: 0.20, gravity: -0.25, drag: 3.2, color: [0.72, 0.68, 0.62] },
    spark: { n: 6, size: 0.0035, grow: 0, life: 0.35, spread: 1.6, alpha: 1, gravity: 9.8, drag: 0.6, color: [1, 0.68, 0.30] },
  };
  /** pos and vel [x,y,z]. opts: kind 'dust'|'spark', and any of the numbers above to change them. */
  P.burst = (pos, vel = [0, 0, 0], opts = {}) => {
    const kind = opts.kind || 'dust', o = { ...look[kind], ...opts }, c = toLinear(o.color), r = () => Math.random() * 2 - 1;
    for (let i = 0; i < o.n; i++) {
      if (live.length >= MOST) live.shift();
      const k = 0.6 + Math.random() * 0.8, s = o.spread;
      live.push({ kind: kind === 'spark' ? 1 : 0, x: pos[0], y: pos[1], z: pos[2], vx: vel[0] * k + r() * s, vy: vel[1] * k + Math.abs(r()) * s * 0.6, vz: vel[2] * k + r() * s,
        t: 0, life: o.life * k, size: o.size * k, grow: o.grow, alpha: o.alpha, g: o.gravity, drag: o.drag, c, turn: Math.random() * 6.28, spin: r() * 1.2, seed: Math.random(), floor: pos[1] - 0.02 });
    }
  };
  P.clear = () => { live.length = 0; P.count = 0; };
  P.update = dt => {
    let n = 0;
    for (let i = 0; i < live.length; i++) {
      const p = live[i]; p.t += dt; if (p.t >= p.life) continue;
      const k = Math.exp(-p.drag * dt); p.vx *= k; p.vy = p.vy * k - p.g * dt; p.vz *= k;
      p.x += p.vx * dt; p.y += p.vy * dt; p.z += p.vz * dt; p.turn += p.spin * dt;
      if (p.kind && p.y < p.floor) { p.y = p.floor; p.vy *= -0.35; }
      live[n++] = p;
      const f = p.t / p.life, o = (n - 1) * 16, d = P.data;
      d[o] = p.x; d[o + 1] = p.y; d[o + 2] = p.z; d[o + 3] = p.size + p.grow * Math.sqrt(f) * (p.kind ? 0 : 1);
      const L = 0.018; d[o + 4] = p.vx * L; d[o + 5] = p.vy * L; d[o + 6] = p.vz * L; d[o + 7] = p.turn;
      const heat = p.kind ? 6 * (1 - f) : 1; d[o + 8] = p.c[0] * heat; d[o + 9] = p.c[1] * heat * (p.kind ? 1 - f * 0.5 : 1); d[o + 10] = p.c[2] * heat * (p.kind ? 1 - f * 0.8 : 1);
      d[o + 11] = p.alpha * (p.kind ? 1 - f * f : Math.min(1, f * 12) * (1 - f) * (1 - f)); d[o + 12] = p.kind; d[o + 13] = p.seed;
    }
    live.length = n; P.count = n;
  };
  return P;
}
