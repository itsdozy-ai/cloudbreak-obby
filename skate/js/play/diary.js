// Everything the game knows, once a frame, as "path=number" words: finds the first thing that differs between two languages.
import { createPlay } from './index.js'; import { RUNS, buttons } from './script.js';
const walk = (v, path, out, deep) => {
  if (typeof v === 'number') { out.push(path + '=' + (Math.round(v * 1e6) / 1e6 || 0)); return; } if (typeof v === 'boolean' || typeof v === 'string') { out.push(path + '=' + v); return; }
  if (!v || typeof v !== 'object' || deep > 5) return; if (Array.isArray(v)) { v.forEach((x, i) => walk(x, path + '.' + i, out, deep + 1)); return; }
  for (const k of Object.keys(v)) if (!['def', 'edge', 'W', 'S', 'bus', 'rules'].includes(k)) walk(v[k], path + '.' + k, out, deep + 1);
};
export function diary(park, which, from, to) {
  const [, at, T, script] = RUNS[which], G = createPlay({ park }), was = {}, out = []; G.sim.set({ assists: 'normal' }); G.sim.respawn(at);
  for (let i = 0; i < T * 60 && i <= to; i++) { G.frame(1 / 60, buttons(script(G.S.time, G.S), was)); if (i >= from) { const l = []; walk(G.S, 'S', l, 0); walk(G.view, 'view', l, 0); walk(G.pose, 'pose', l, 0); walk(G.LB.p, 'LB', l, 0); walk(G.sim.m, 'm', l, 0); out.push(l); } }
  return out;
}
