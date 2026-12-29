// Checks the park: no cracks, true normals, soft feet, edges on the metal, sensible starting places.
//   node tests/park.mjs
import { layout } from '../js/park/layout.js';
import { buildPark, parkMap } from '../js/park/index.js';
import * as D from '../js/park/dmath.js';
let bad = 0; const ok = (what, pass, more = '') => { console.log(`${pass ? 'ok  ' : 'FAIL'} ${what}${more !== '' ? '  ' + more : ''}`); if (!pass) bad++; };
const sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]], dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2], cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], len = a => Math.hypot(...a), deg = v => Math.acos(Math.max(-1, Math.min(1, v))) * 180 / Math.PI;

let worst = 0; for (let x = -9; x < 9; x += 0.0137) worst = Math.max(worst, Math.abs(D.sin(x) - Math.sin(x)), Math.abs(D.cos(x) - Math.cos(x)), Math.abs(D.atan2(x, 1.3) - Math.atan2(x, 1.3)), Math.abs(D.atan2(x, -0.7) - Math.atan2(x, -0.7))); ok('own sine and friends', worst < 1e-12, worst.toExponential(1));

const { K } = layout(), { M } = K, EK = 1048576;
ok('no edge used twice the same way', M.bad.length === 0, M.bad.length);
const open = [...M.open.keys()].filter(k => Math.abs(M.P[Math.floor(k / EK) * 3 + 1] - 9) > 1e-6 || Math.abs(M.P[k % EK * 3 + 1] - 9) > 1e-6); ok('skin is closed (only the top of the fence wall is open)', open.length === 0, open.length);

const t0 = performance.now(), P = buildPark(), ms = performance.now() - t0, S = P.solid, nt = S.index.length / 3, p = i => [S.pos[i * 3], S.pos[i * 3 + 1], S.pos[i * 3 + 2]], N = i => [S.nor[i * 3], S.nor[i * 3 + 1], S.nor[i * 3 + 2]];
ok('build time', ms < 4000, Math.round(ms) + ' ms');
const again = buildPark().solid; ok('the same every time', again.pos.length === S.pos.length && again.pos.every((v, i) => v === S.pos[i]) && again.index.every((v, i) => v === S.index[i]));
ok('numbers are numbers', [S.pos, S.nor].every(a => a.every(Number.isFinite)));

// Triangles: facing, size, and how far each corner's normal is from the flat face.
let flip = 0, sliver = 0, big = 0, bigAt = null; const hist = {};
const F = new Float32Array(nt * 3);
for (let t = 0; t < nt; t++) { const [a, b, c] = [0, 1, 2].map(k => S.index[t * 3 + k]), f = cross(sub(p(b), p(a)), sub(p(c), p(a))), l = len(f); if (l < 2e-7) { sliver++; continue; } const n = f.map(v => v / l); F.set(n, t * 3); const long = Math.max(len(sub(p(a), p(b))), len(sub(p(b), p(c))), len(sub(p(c), p(a)))), thin = l / long; for (const i of [a, b, c]) { const e = deg(dot(n, N(i))); if (e > 90) flip++; if (thin > 0.02 && e > big) { big = e; bigAt = [p(i), M.tt[t]]; } if (thin > 0.02 && e > 4.5) hist[M.tt[t]] = (hist[M.tt[t]] || 0) + 1; } }
ok('no face looks away from its normals', flip === 0, flip); ok('normals fit the faces (degrees)', big < 7, `${big.toFixed(2)} ${JSON.stringify(bigAt)} over 4.5: ${JSON.stringify(hist)}`);
ok('normals are one long', !Array.from({ length: S.nor.length / 3 }, (_, i) => len(N(i))).some(l => Math.abs(l - 1) > 1e-5));

// A small ray caster over a grid from above.
const cell = 1, grid = new Map(); for (let t = 0; t < nt; t++) { const q = [0, 1, 2].map(k => p(S.index[t * 3 + k])), xs = q.map(v => v[0]), zs = q.map(v => v[2]); for (let i = Math.floor(Math.min(...xs)); i <= Math.floor(Math.max(...xs)); i++) for (let j = Math.floor(Math.min(...zs)); j <= Math.floor(Math.max(...zs)); j++) { const k = i * 1000 + j; if (!grid.has(k)) grid.set(k, []); grid.get(k).push(t); } }
/** Straight down from (x, y, z): the first surface. */
const drop = (x, y, z) => { let best = null; for (const t of grid.get(Math.floor(x) * 1000 + Math.floor(z)) || []) { const n = [F[t * 3], F[t * 3 + 1], F[t * 3 + 2]]; if (n[1] < 1e-4) continue; const I = [0, 1, 2].map(k => S.index[t * 3 + k]), [a, b, c] = I.map(p), d = (b[0] - a[0]) * (c[2] - a[2]) - (b[2] - a[2]) * (c[0] - a[0]), u = ((x - a[0]) * (c[2] - a[2]) - (z - a[2]) * (c[0] - a[0])) / d, v = ((b[0] - a[0]) * (z - a[2]) - (b[2] - a[2]) * (x - a[0])) / d; if (u < -1e-9 || v < -1e-9 || u + v > 1 + 1e-9) continue; const h = a[1] + (b[1] - a[1]) * u + (c[1] - a[1]) * v; if (h > y + 1e-6 || best && best.y >= h) continue; const w = 1 - u - v, m = [0, 1, 2].map(k => N(I[0])[k] * w + N(I[1])[k] * u + N(I[2])[k] * v), l = len(m); best = { y: h, n: m.map(q => q / l), mat: S.mats[S.mat[t]], t }; } return best; };
ok('ground everywhere', (() => { let miss = 0; for (let x = -55.7; x < 56; x += 0.61) for (let z = -40.7; z < 41; z += 0.57) if (!drop(x, 20, z)) miss++; return miss === 0; })());

// Roll down and up the curved walls: the path must be smooth, and the foot must meet the floor softly.
let jump = 0, jumpAt = '', foot = 0, footAt = ''; for (const s of K.skins) for (let i = 1; i < 14; i++) { const u = s.len * i / 14, D0 = s.depth(u); if (D0 < 0.4) continue; const n = Math.ceil(D0 / 0.02); let last = null; for (let k = 2; k <= n; k++) { const q = s.F(u, D0 * k / n), h = drop(q[0], q[1] + 0.05, q[2]); if (!h) continue; if (last && h.n[1] > 0.2) { const a = deg(dot(h.n, last)); if (a > jump) { jump = a; jumpAt = s.name; } } last = h.n; } const q = s.F(u, D0), e = 0.03, c = s.F(u, D0 - 0.2), dir = [q[0] - c[0], q[2] - c[2]], l = Math.hypot(...dir) || 1, g = drop(q[0] + dir[0] / l * e, q[1] + 0.05, q[2] + dir[1] / l * e), f = drop(q[0] - dir[0] / l * e, q[1] + 0.05, q[2] - dir[1] / l * e); if (g && f) { const a = deg(dot(g.n, f.n)); if (a > foot) { foot = a; footAt = s.name; } } }
ok('turn of the normal per 2 cm along the walls (degrees)', jump < 2.2, `${jump.toFixed(2)} ${jumpAt}`); ok('walls meet the floor softly (degrees)', foot < 3.2, `${foot.toFixed(2)} ${footAt}`);

// Edges.
let far = 0, farAt = '', gap = 0, frame = 0, spots = 0; const dist = (q, a, b) => { const d = sub(b, a), l = dot(d, d), t = l ? Math.max(0, Math.min(1, dot(sub(q, a), d) / l)) : 0; return len(sub(q, a.map((v, k) => v + d[k] * t))); };
const sharp = new Map(), seg = new Map(); for (let t = 0; t < nt; t++) for (let k = 0; k < 3; k++) { const a = M.vp[M.T[t * 3 + k]], b = M.vp[M.T[t * 3 + (k + 1) % 3]], key = Math.min(a, b) * EK + Math.max(a, b), o = seg.get(key); if (o === undefined) seg.set(key, t); else if (dot(F.subarray(t * 3, t * 3 + 3), F.subarray(o * 3, o * 3 + 3)) < 0.985) { const A = M.p(a), B = M.p(b); for (let x = Math.floor(Math.min(A[0], B[0]) - 0.1); x <= Math.floor(Math.max(A[0], B[0]) + 0.1); x++) for (let z = Math.floor(Math.min(A[2], B[2]) - 0.1); z <= Math.floor(Math.max(A[2], B[2]) + 0.1); z++) { const c = x * 1000 + z; if (!sharp.has(c)) sharp.set(c, []); sharp.get(c).push([A, B]); } } }
for (const e of P.edges) { for (let i = 0; i < e.pts.length; i++) { const q = e.pts[i], n = e.pts[i + 1] || (e.closed ? e.pts[0] : null); if (n) gap = Math.max(gap, len(sub(n, q))); const u = e.up[i], o = e.out[i]; frame = Math.max(frame, Math.abs(len(u) - 1), Math.abs(len(o) - 1), Math.abs(dot(u, o))); if (n) { const d = sub(n, q), l = len(d); frame = Math.max(frame, Math.abs(dot(d, o)) / l * 0.4); } if (e.type === 'rail') continue; let near = 9; for (const [a, b] of sharp.get(Math.floor(q[0]) * 1000 + Math.floor(q[2])) || []) near = Math.min(near, dist(q, a, b)); const want = e.r ? e.r * 1.05 : 0.0025; spots++; if (near - want > far) { far = near - want; farAt = e.name + ' ' + q.map(v => v.toFixed(2)); } } }
ok('edges lie on real corners', far <= 0, `${spots} points, ${(far * 1000).toFixed(1)} mm ${farAt}`); ok('edge points under half a metre apart', gap <= 0.5, gap.toFixed(3)); ok('edge up and out are square to each other', frame < 0.03, frame.toFixed(4));
ok('ledge edges look away from the block', P.edges.filter(e => e.type === 'ledge' || e.type === 'curb').every(e => { const i = e.pts.length >> 1, q = e.pts[i], o = e.out[i], u = e.up[i], at = s => drop(q[0] + o[0] * s, q[1] + 0.12, q[2] + o[2] * s); const a = at(-0.05), b = at(0.05); return a && b && a.y > q[1] - 0.06 && b.y < q[1] - 0.015; }));
ok('coping looks at the ramp', P.edges.filter(e => e.type === 'coping').every(e => { const i = e.pts.length >> 1, q = e.pts[i], o = e.out[i], a = drop(q[0] - o[0] * 0.06, q[1] + 0.2, q[2] - o[2] * 0.06), b = drop(q[0] + o[0] * 0.12, q[1] + 0.2, q[2] + o[2] * 0.12); return a && b && b.y < a.y - 0.04; }));

// Starting places.
let sp = true; for (const s of P.spawns) for (const [dx, dz] of [[0, 0], [0.5, 0], [-0.5, 0], [0, 0.5], [0, -0.5]]) { const h = drop(s.pos[0] + dx, s.pos[1] + 0.3, s.pos[2] + dz); if (!h || Math.abs(h.y - s.pos[1]) > 0.002 || h.n[1] < 0.9999) { sp = false; console.log('   ', s.name, h && h.y, s.pos); } } ok('starting places are on flat ground', sp && P.spawns.length >= 10, P.spawns.length);
ok('zones have words and heights', P.zones.length >= 18 && P.zones.every(z => z.about.length > 30 && z.heights), P.zones.length);
const m = parkMap(); ok('map', m && m.svg.length > 2000 && m.zones.length === P.zones.length, m && m.svg.length);
ok('shade is baked for this park', P.chunks.some(c => c.material === 'concrete' && c.color.some((v, i) => i % 4 === 3 && v < 150)));

// What it costs to draw.
let tris = 0; for (const c of P.chunks) tris += c.index.length / 3; for (const i of P.instances) tris += i.mesh.index.length / 3 * i.matrices.length / 16; ok('draw calls', P.chunks.length + P.instances.length < 90, P.chunks.length + P.instances.length); ok('triangles', tris < 180000, tris);
ok('every chunk has a material and good numbers', [...P.chunks, ...P.instances.map(i => ({ ...i.mesh, material: i.material }))].every(c => P.materials[c.material] && c.pos.every(Number.isFinite) && c.nor.every(Number.isFinite) && c.uv.every(Number.isFinite)));

// The pump track must be smooth to ride all the way round: no step along any wheel line.
{ const { path, at, half, len } = P.info.pump; let step = 0; for (const w of [-0.8, 0, 0.5, 0.9]) { let last = null; for (let s = 0; s <= len; s += 0.05) { const q = at(s, w * half, 0), h = drop(q[0], 5, q[2]); if (last !== null) step = Math.max(step, Math.abs(h.y - last)); last = h.y; } } ok('pump track has no steps (rise per 5 cm)', step < 0.045, step.toFixed(3)); }

// The mega ramp must be possible. Roll down the tower with the losses from research/park-and-physics.md 3.3, then fly from the lip.
const [lx, ly] = P.info.megaLip, [kx] = P.info.megaKnuckle, land = v => { let x = lx, y = ly, vx = v * Math.cos(27 * Math.PI / 180), vy = v * Math.sin(27 * Math.PI / 180), h; do { x += vx / 500; vy -= 9.81 / 500; y += vy / 500; h = drop(x, 30, -33); } while (y > h.y); return { past: x - kx, hit: Math.atan2(-vy, vx) * 180 / Math.PI - deg(h.n[1]), down: h.y < 2.9 }; };
let e2 = 0, was = null; for (let x = -49.6; x < lx - 0.02; x += 0.02) { const h = drop(x, 30, -33).y; if (was !== null) { const ds = Math.hypot(0.02, h - was); e2 = Math.max(0, e2 - 2 * 9.81 * (h - was) - 2 * (0.15 + 0.004 * e2) * ds); } was = h; }
const v0 = Math.sqrt(e2); for (const f of [0.97, 1, 1.03]) { const r = land(v0 * f); ok(`mega gap at ${(v0 * f).toFixed(1)} m/s (${f === 1 ? 'just rolling in' : Math.round(f * 100) + ' %'})`, r.past > 0.5 && r.down && r.hit < 35, `lands ${r.past.toFixed(1)} m past the knuckle, ${r.hit.toFixed(0)} degrees to the slope`); }
for (const f of [0.8, 0.9]) console.log(`     (for the report: at ${(v0 * f).toFixed(1)} m/s the jump ends ${land(v0 * f).past.toFixed(1)} m from the knuckle)`);
console.log(bad ? `${bad} FAILED` : 'all good', `| solid ${nt} triangles, ${S.pos.length / 3} points, ${P.edges.length} edges (${P.edges.reduce((a, e) => a + e.pts.length, 0)} points)`); process.exit(bad ? 1 : 0);
