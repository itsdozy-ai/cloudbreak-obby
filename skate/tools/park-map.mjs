// Draws the park from above and writes it to js/park/map.js for the menus.
// Run after changing the park:  node tools/park-map.mjs
import { writeFileSync } from 'node:fs';
import { layout, EDGE, LOW, HIGH } from '../js/park/layout.js';
const { K, zones, spawns, info } = layout(), { M } = K, [x0, z0, x1, z1] = EDGE, n = v => +v.toFixed(1), EK = 1048576;
const line = (pts, closed) => 'M' + pts.map(p => `${n(p[0])} ${n(p[p.length - 1])}`).join('L') + (closed ? 'Z' : '');
/** Leaves out points that hardly change the line. */
const thin = (p, e = 0.06) => { if (p.length < 3) return p; const [a, b] = [p[0], p[p.length - 1]], dx = b[0] - a[0], dz = b[1] - a[1], l = Math.hypot(dx, dz); let k = 0, m = 0; p.forEach((q, i) => { const d = l ? Math.abs((q[0] - a[0]) * dz - (q[1] - a[1]) * dx) / l : Math.hypot(q[0] - a[0], q[1] - a[1]); if (d > m) { m = d; k = i; } }); return m > e ? [...thin(p.slice(0, k + 1), e).slice(0, -1), ...thin(p.slice(k), e)] : [a, b]; };
// Outlines: where a named shape stops. Every shape is the ring of edges between it and something else at ground or deck height.
const parts = new Map(), next = new Map();
for (let t = 0; t < M.tm.length; t++) { const tag = M.tt[t]; if (tag === 'fence') continue; for (let k = 0; k < 3; k++) { const a = M.vp[M.T[t * 3 + k]], b = M.vp[M.T[t * 3 + (k + 1) % 3]]; next.set(a * EK + b, tag); } }
for (const [k, tag] of next) { const a = Math.floor(k / EK), b = k % EK, o = next.get(b * EK + a); if (tag === 'ground' && o && o !== 'ground') { if (!parts.has(o)) parts.set(o, new Map()); parts.get(o).set(a, b); } }
const rings = tag => { const m = new Map(parts.get(tag)), out = []; while (m.size) { const s = m.keys().next().value, r = []; let p = s; while (m.has(p)) { const q = m.get(p); m.delete(p); const v = M.p(p); r.push([v[0], v[2]]); p = q; } if (r.length > 2) out.push(thin([...r, r[0]]).slice(0, -1)); } return out; };
const COLOR = { 'Pool coping': '#7cc4dc', 'Flow bowl coping': '#9fc3d8', 'Pocket bowl coping': '#9fc3d8', mega: '#c99a63', vert: '#c99a63', mini: '#c99a63', pump: '#5b7186', pipe: '#d5d7d8', volcano: '#cf6a4c', hip: '#dc9a78', pyramid: '#ecd0a6', plaza: '#c79a7e', wallride: '#c23a7c', 'Baby ledge': '#5a93b8', 'Manual pad': '#5a93b8', pads: '#eec684', kicker: '#eec684', 'Baby manual pad': '#eec684', 'Long ledge': '#77787d', 'West ledge': '#77787d', 'High ledge': '#b09078', 'Round planter': '#8fae5a' };
const quiet = new Set(['tree', 'pole', 'bin', 'bench leg', 'table leg', 'ground']), shapes = [];
for (const tag of parts.keys()) if (!quiet.has(tag)) for (const r of rings(tag)) shapes.push(`<path d="${line(r, true)}" fill="${COLOR[tag] || '#eceae4'}"/>`);
const box = (a, b, c, d, f) => `<path d="${line([[a, b], [c, b], [c, d], [a, d]], true)}" fill="${f}"/>`;
const extra = [box(-21.5, 15, -9.5, 37.5, '#d0a083'), box(-9.5, 15, 3.5, 37.5, '#dcb094')];
const steps = []; for (const [x, k, a, b] of [[-21.5, -1, 20.1, 25.1], [-9.5, -1, 20.1, 25.1], [3.5, 1, 20.1, 25.1], [-21.5, -1, 25.6, 30.4]]) for (let i = 0; i < (x > 0 ? 12 : x < -10 ? 8 : 5); i++) steps.push(line([[x + k * i * 0.34, a], [x + k * i * 0.34, b]]));
const rails = K.edges.filter(e => e.type === 'rail').map(e => line(thin(e.pts.map(p => [p[0], p[2]])))), lips = K.edges.filter(e => e.type === 'coping' && e.name !== 'Mega roll').map(e => line(thin(e.pts.map(p => [p[0], p[2]])), e.closed)), hips = K.edges.filter(e => e.type === 'ledge' && !e.closed && e.name !== 'Bench').map(e => line(thin(e.pts.map(p => [p[0], p[2]]))));
const svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${x0 - 1} ${z0 - 1} ${x1 - x0 + 2} ${z1 - z0 + 2}"><path d="${line([[x0, z0], [x1, z0], [x1, z1], [x0, z1]], true)}" fill="#a9a6a0"/>`
  + `<path d="${info.grassy.map(g => line(thin(g.map(p => [p[0], p[1]])), true)).join('')}" fill="#7f9a4c"/><g stroke="#4a4744" stroke-width=".18">${shapes.join('')}${extra.join('')}</g>`
  + `<path d="${steps.join('')}${hips.join('')}" fill="none" stroke="#5a5450" stroke-width=".16"/><path d="${lips.join('')}" fill="none" stroke="#fff" stroke-width=".3"/><path d="${rails.join('')}" fill="none" stroke="#d1382c" stroke-width=".3" stroke-linecap="round"/>`
  + info.trees.map(t => `<circle cx="${n(t[0])}" cy="${n(t[2])}" r="${n(1.7 * t[3])}" fill="${['#e2862c', '#ecc03c', '#c8402a', '#a9b048'][t[4]]}" opacity=".85"/>`).join('') + '</svg>';
const list = zones.map(z => ({ name: z.name, about: z.about, heights: z.heights, x: n((z.box[0] + z.box[3]) / 2), z: n((z.box[2] + z.box[5]) / 2), box: [z.box[0], z.box[2], z.box[3], z.box[5]].map(n) }));
writeFileSync(new URL('../js/park/map.js', import.meta.url), `// Made by tools/park-map.mjs. Do not edit.\n/** The park from above. svg: a picture whose units are metres (x to the right, z down), so a place in the world is a place on\n *  the map. zones: names with their middle. spawns: starting places. view: [x, z, width, height] of the picture. */\nexport const parkMap = () => MAP;\nconst MAP = ${JSON.stringify({ view: [x0 - 1, z0 - 1, x1 - x0 + 2, z1 - z0 + 2], zones: list, spawns: spawns.map(s => ({ name: s.name, x: n(s.pos[0]), z: n(s.pos[2]), yaw: +s.yaw.toFixed(3) })), svg })};\n`);
console.log('map.js', svg.length, 'letters,', list.length, 'zones');
