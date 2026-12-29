// The other places to skate: a schoolyard, rooftops at night, and a concrete ditch. Built from the
// same ramps, rails and stairs as the park. x goes east, z goes south, metres.
import { Profile, straight, rounded, quarter, quarterRun, bankUp, bankDown, bankRun } from './curves.js';
import { Kit, inside, noise } from './shapes.js';
import { sin, cos, DEG, hyp, rng } from './dmath.js';
import { TINT, planter, bench, picnic } from './layout.js';
import { Vis } from './vis.js';
import { steelwork, guardRail, town, tree, bushMesh, turn, LEAF } from './decor.js';
import { skin } from './skin.js';
import { ART } from './textures.js';
import { MATERIALS, surfaces, withTrunks } from './index.js';

const skip = { skip: true }, solid = {}, grind = { grind: true }, STONE = [0.62, 0.62, 0.64];
const mix = (a, b, t) => a + (b - a) * t;

// ---------------------------------------------------------------- pieces
const rect = (x0, z0, x1, z1) => [[x0, z0], [x1, z0], [x1, z1], [x0, z1]];
/** An unseen wall that keeps everything in; the ground is filled up to its foot. n: the way in. */
function edgeWall(K, a, b, n, y = 0, high = 9) { const k = Math.max(1, Math.ceil(hyp(b[0] - a[0], b[1] - a[1]) / 1.8)); K.M.sheet(k, 1, (i, j) => ({ p: [mix(a[0], b[0], i / k), y + j * high, mix(a[1], b[1], i / k)], n, uv: [0, 0] }), { mat: 'fence', tag: 'fence' }); }
/** The side of a building under the edge of its roof. n: the way out. */
function cliff(K, a, b, n, y, tint, deep = 7) { const l = hyp(b[0] - a[0], b[1] - a[1]), k = Math.max(1, Math.ceil(l / 1.8)); K.M.sheet(k, 4, (i, j) => ({ p: [mix(a[0], b[0], i / k), y - deep + deep * j / 4, mix(a[1], b[1], i / k)], n, uv: [l * i / k, deep * j / 4] }), { mat: 'concrete', tint, tag: 'side' }); }
const ledge = (K, x0, z0, x1, z1, h, name, y = 0, o = {}) => K.prism({ shape: rect(x0, z0, x1, z1), y0: y, y1: y + h, name, mat: 'granite', tint: STONE, ...o });
const pad = (K, x0, z0, x1, z1, y, tint, h = 0.17) => ledge(K, x0, z0, x1, z1, h, 'Manual pad', y, { type: 'curb', mat: 'concrete', tint, topTint: tint });
const post = (K, x, z, r, h, y = 0, tag = 'pole') => K.prism({ shape: [0, 1, 2, 3, 4, 5].map(i => [x + r * cos(i * 60 * DEG), z + r * sin(i * 60 * DEG)]), y0: y, y1: y + h, name: tag, mat: 'post', grind: false });
/** A block to bump into, drawn by the decoration. */
const block = (K, x0, z0, x1, z1, y0, y1) => K.prism({ shape: rect(x0, z0, x1, z1), y0, y1, name: 'block', mat: 'post', grind: false });
function bar(K, a, b, h, y, name, o = {}) { const at = t => [mix(a[0], b[0], t), y + h, mix(a[1], b[1], t)]; K.rail({ pts: [at(0), at(1)], name, posts: [0.1, 0.5, 0.9].map(t => [at(t), y]), ...o }); }
/** A small ramp to jump from. It rises the way yaw points. */
function kicker(K, at, yaw, y = 0, w = 1.2, deg = 24, tint = TINT.sand, r = 2.6) { const k = new Profile(0, y); k.as(skip).flat(0.2); k.as(solid); k.bend(r, deg); k.up(y); k.as(skip).flat(k.a + 0.3); K.lanes({ at, yaw, lanes: [{ b0: -w, b1: w, p: k, tint, name: 'Kicker' }], tag: 'kicker', tint }); }
function pyramid(K, cx, cz, tx, tz, H, deg, y, tint, topTint = TINT.deck, name = 'Pyramid') {
  const p = new Profile(); bankUp(p, H, deg, 1.6); const run = p.a, X = tx + run, Z = tz + run, c = 0.25 + run, path = rounded([[cx + X, cz - Z, c], [cx + X, cz + Z, c], [cx - X, cz + Z, c], [cx - X, cz - Z, c]]), q = path.at(0.1);
  const side = inside([q.p[0] + q.n[0] * 0.05, q.p[1] + q.n[1] * 0.05], path.points(1)) ? 1 : -1; K.sweepProfile({ path, side, prof: p, name, tint, fine: 0.8, up: y });
  K.level(y + H, { dense: false, tint: topTint, tag: name, inBox: [cx - X, cz - Z, cx + X, cz + Z] }); return { X, Z, run };
}
/** A quarter pipe along a line, rising the way `to` points. */
const wallRamp = (K, a, b, to, H, R, deck, y, name, tint = TINT.ramp, deckTint = TINT.deck) => { const path = straight(a, b), n = path.at(0).n; return K.sweep({ path, side: n[0] * to[0] + n[1] * to[1] > 0 ? 1 : -1, H, R, deck, up: y, name, tint, deckTint, fine: 0.9 }); };
/** Two small curves facing each other, with platforms. */
function mini(K, at, yaw, w, R, H, half, y, name) {
  const run = quarterRun(R, H), deck = 1.5, q = new Profile(); quarter(q, R, H); const th = q.h, p = new Profile(-half - run - deck - 0.4, y), wood = { mat: 'skatelite' };
  p.as(skip).flat(-half - run - deck); p.as({ mat: 'wood' }).up(y + H); p.as(wood).flat(-half - run); p.h = -th; p.bend(R, 0); p.flat(half); { const s = new Profile(p.a, y); quarter(s, R, H); for (const k of s.parts) p.parts.push({ ...k, ...wood }); p.a = s.a; p.y = s.y; } p.flat(half + run + deck); p.as({ mat: 'wood' }).up(y); p.as(skip).flat(half + run + deck + 0.4);
  K.lanes({ at, yaw, lanes: [{ b0: -w, b1: w, p, wall: { mat: 'wood' } }], tag: name, mat: 'skatelite', wall: { mat: 'wood' } });
  for (const k of [-1, 1]) K.lip(name + ' coping', { at, yaw }, k * (half + run), y + H, -w, w, -k, th);
}
/** Saw cuts across a rectangle, about `s` apart. */
const saw = (x0, z0, x1, z1, s, shift = 0) => { const o = [], nx = Math.round((x1 - x0) / s), nz = Math.round((z1 - z0) / s); for (let i = 1; i < nx; i++) { const x = mix(x0, x1, i / nx) + shift; o.push([x, z0, x, z1]); } for (let i = 1; i < nz; i++) { const z = mix(z0, z1, i / nz) + shift; o.push([x0, z, x1, z]); } return o; };
const speckle = (tint, k0 = 0.90, seed = 7.7) => (x, y, z, i) => { const k = k0 + 0.17 * noise(i * 5.17 + 1.3, seed); return { tint: (typeof tint === 'function' ? tint(x, z) : tint).map(c => c * k) }; };
const start = () => { const zones = [], spawns = []; return { K: new Kit(), zones, spawns, info: { trees: [], bushes: [] }, zone: (name, box, about, heights) => zones.push({ name, box, about, heights }), spawn: (name, x, y, z, toX, toZ) => spawns.push({ name, pos: [x, y, z], yaw: Math.atan2(toX - x, toZ - z) }) }; };

// ---------------------------------------------------------------- pictures
/** Chain link between two points, with posts. */
function chain(V, a, b, n, y = 0, H = 3.2) {
  const l = hyp(b[0] - a[0], b[1] - a[1]), k = Math.max(1, Math.round(l / 3.2)), at = (t, h) => [mix(a[0], b[0], t), y + h, mix(a[1], b[1], t)], c = [0.55, 0.58, 0.60, 1];
  V.quad('fence', [at(0, 0.03), at(1, 0.03), at(1, H), at(0, H)], n, [[0, H], [l, H], [l, 0], [0, 0]].map(q => [q[0] * 2.5, q[1] * 2.5]), [1, 1, 1, 1], [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2]);
  for (let i = 0; i <= k; i++) V.tube('post', [at(i / k, 0), at(i / k, H + 0.06)], 0.032, 5, c); V.tube('post', [at(0, H), at(1, H)], 0.024, 5, c, { caps: false });
}
/** A painting on an upright wall: p the upper left corner as you look at it, d the way it runs, n the way it looks. */
function painting(V, name, p, d, w, h, n) { const b = ART[name].map(k => k / 1024), at = (u, v) => [p[0] + d[0] * u + n[0] * 0.012, p[1] - v, p[2] + d[2] * u + n[2] * 0.012]; V.quad('art', [at(0, 0), at(w, 0), at(w, h), at(0, h)], n, [[b[0], b[1]], [b[0] + b[2], b[1]], [b[0] + b[2], b[1] + b[3]], [b[0], b[1] + b[3]]], [1, 1, 1, 1]); }
/** Windows on one side of a building. o: the lower left corner, d along, n out. */
function windows(V, o, d, n, wide, high, { step = 2.6, floor = 3.2, w = 1.5, h = 1.7, sill = 0.9, lit = 0.25, dark = [0.18, 0.24, 0.30, 1], glow = [1, 0.80, 0.46, 1], r, frame = [0.92, 0.90, 0.86, 1] }) {
  const nx = Math.floor(wide / step), ny = Math.floor(high / floor), m = (wide - nx * step) / 2;
  for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) { const u = m + (i + 0.5) * step, y = o[1] + j * floor + sill, on = r() < lit, q = (g, e) => [[-w / 2 - g, -g], [w / 2 + g, -g], [w / 2 + g, h + g], [-w / 2 - g, h + g]].map(([a, b]) => [o[0] + d[0] * (u + a) + n[0] * e, y + b, o[2] + d[2] * (u + a) + n[2] * e]), uv = [[0, 0], [1, 0], [1, 1], [0, 1]]; if (frame) V.quad('town', q(0.09, 0.02), n, uv, frame); V.quad(on ? 'glow' : 'town', q(0, 0.035), n, uv, on ? glow : dark); }
}
/** A plain block building with windows all round. */
function building(V, x0, z0, x1, z1, y0, y1, col, o) {
  const top = o.top ?? y1; V.box('town', [(x0 + x1) / 2, (y0 + top) / 2, (z0 + z1) / 2], [x1 - x0, top - y0, z1 - z0], [...col, 1], 0, { open: true }); const w = { floor: 3.2, ...o };
  if (!o.sides || o.sides.includes('s')) windows(V, [x0, y0, z1], [1, 0, 0], [0, 0, 1], x1 - x0, y1 - y0, w); if (!o.sides || o.sides.includes('n')) windows(V, [x1, y0, z0], [-1, 0, 0], [0, 0, -1], x1 - x0, y1 - y0, w);
  if (!o.sides || o.sides.includes('e')) windows(V, [x1, y0, z1], [0, 0, -1], [1, 0, 0], z1 - z0, y1 - y0, w); if (!o.sides || o.sides.includes('w')) windows(V, [x0, y0, z0], [0, 0, 1], [-1, 0, 0], z1 - z0, y1 - y0, w);
}
function lamp(V, x, z, y, h = 5.4, arm = [1, 0], on = false) { const g = [0.20, 0.23, 0.25, 1]; V.tube('paint', [[x, y, z], [x, y + h, z]], [0.09, 0.05], 7, g); V.box('paint', [x + arm[0] * 0.55, y + h, z + arm[1] * 0.55], [arm[0] ? 1.3 : 0.08, 0.06, arm[1] ? 1.3 : 0.08], g); const c = [x + arm[0] * 1.15, y + h - 0.05, z + arm[1] * 1.15]; V.box('paint', c, [0.5, 0.10, 0.5], g); V.box(on ? 'glow' : 'paint', [c[0], c[1] - 0.06, c[2]], [0.4, 0.03, 0.4], [1, 0.93, 0.76, 1]); }
function plantsFor(info) {
  const out = [], near = [[], [], [], []], r = rng(11); for (const [x, y, z, s, k] of info.trees) near[k].push(...turn(x, y, z, r() * 6.28, s)); for (const [x, y, z] of info.planters || []) near[1].push(...turn(x, y - 0.05, z, r() * 6.28, 0.62, 0.66));
  const colors = info.leaf || LEAF; colors.forEach((color, k) => { if (!near[k].length) return; const t = tree(31 + k * 7, { color, crown: [2.6, 2.4, 2.5, 2.3][k], height: [6.6, 6.2, 7.0, 5.8][k], cards: 70 }), m = new Float32Array(near[k]); out.push({ name: `tree ${k}`, mesh: t.leaves, material: 'leaves', matrices: m }, { name: `trunk ${k}`, mesh: t.bark, material: 'bark', matrices: m }); });
  if (info.bushes.length) out.push({ name: 'bushes', mesh: bushMesh().chunks()[0], material: 'leaves', matrices: new Float32Array(info.bushes.flatMap(([x, y, z, s]) => turn(x, y, z, r() * 6.28, s))), castShadow: false });
  return out;
}

// ================================================================ SUNNY SIDE SCHOOL
function school() {
  const g = start(), { K, info, zone, spawn } = g, E = [-44, -28, 44, 28], U = 1.5, e = -7, T = 0.34, A0 = -11, A1 = 1.5, yaw = Math.PI / 2, f = { at: [0, 0], yaw };
  const line = fn => { const p = new Profile(A0, U); p.as(skip).flat(p.a + 0.5); fn(p); p.as(skip).flat(A1); return p; }, down = (p, n, to) => { const s = (p.y - to) / n; for (let i = 0; i < n; i++) { p.up(i === n - 1 ? to : p.y - s); if (i < n - 1) p.flat(p.a + T); } };
  const slope = deg => line(p => { p.flat(e); p.as(solid); bankDown(p, 0, deg); }), stairs = () => line(p => { p.flat(e); p.as(solid); down(p, 10, 0); });
  const hubba = (over, end) => line(p => { p.flat(e - 1.1); p.as(grind).up(U + over); p.parts.at(-1).grind = false; p.flat(e).to(end, over).flat(end + 0.9); p.as(solid).up(0); });
  const double = line(p => { p.flat(e); p.as(solid); down(p, 5, 0.75); p.flat(p.a + 2.4); down(p, 5, 0); }), dock = line(p => { p.flat(e); p.as(solid).up(0); }), out = line(p => { p.flat(e - 1.2); p.as(grind).up(U + 0.36); p.parts.at(-1).grind = false; p.flat(e + 2.2); p.as(solid).up(0); });
  let th = 0; const curve = line(p => { p.flat(e); p.as({ tint: TINT.ramp }); const q = new Profile(); quarter(q, 2.2, U); th = q.h; p.h = -q.h; p.bend(2.2, 0); });
  const foot = e + 9 * T, brick = [0.74, 0.47, 0.38], row = [];
  let b = -44; const put = (w, p, name, tint, wall) => { row.push({ b0: b, b1: b += w, p, name, tint, wall: wall && { tint: wall } }); return b - w / 2; };
  put(10, slope(24), 'School banks', TINT.bank); put(0.5, hubba(0.42, foot), 'Hubba', TINT.granite, TINT.granite); const s1 = put(5, stairs(), 'Stairs', TINT.stairs); put(0.5, hubba(0.42, foot), 'Hubba', TINT.granite, TINT.granite);
  const c0 = b; put(10, curve, 'School quarter', TINT.ramp); const c1 = b; put(0.5, out, 'Out ledge', TINT.granite, TINT.granite); const s2 = put(8, double, 'Double set', TINT.stairs); put(0.5, hubba(0.42, e + 8 * T + 2.4), 'Hubba', TINT.granite, TINT.granite);
  put(12, slope(30), 'Steep bank', TINT.hip); put(0.5, hubba(0.38, e + 4.6), 'Long hubba', TINT.granite, TINT.granite); const s3 = put(8.5, stairs(), 'Stairs', TINT.stairs); put(0.5, hubba(0.42, foot), 'Hubba', TINT.granite, TINT.granite);
  const d0 = b; put(11.5, dock, 'Loading dock', brick); const d1 = b; put(44 - b, slope(24), 'School banks', TINT.bank);
  K.lanes({ ...f, tag: 'yard', tint: TINT.shell, lanes: row, out: slope(24) });
  K.lip('School quarter', f, e, U, c0, c1, 1, th); K.lip('Loading dock', f, e, U, d0, d1, 1, 0, { sharp: true });
  const hand = (x, foot, name, o = {}) => { const h = 0.66; K.rail({ pts: [[x, U + h, e - 0.45], [x, U + h, e], [x, h, foot], [x, h, foot + 0.45]], name, posts: [[[x, U + h, e - 0.25], U], [[x, h, foot + 0.25], 0]], ...o }); };
  hand(-s1, foot, '10 stair handrail'); hand(-s3, foot, '10 stair handrail', { square: true, tint: [0.95, 0.72, 0.2] });
  { const x = -s2, h = 0.66, a = e + 4 * T, c = a + 2.4, d = c + 4 * T; K.rail({ pts: [[x, U + h, e - 0.45], [x, U + h, e], [x, 0.75 + h, a], [x, 0.75 + h, c], [x, h, d], [x, h, d + 0.45]], name: '5 stair kinked rail', posts: [[[x, U + h, e - 0.25], U], [[x, 0.75 + h, a + 0.3], 0.75], [[x, 0.75 + h, c - 0.3], 0.75], [[x, h, d + 0.25], 0]], tint: [0.35, 0.60, 0.80] }); }
  // Down in the yard.
  wallRamp(K, [-34, 21.5], [6, 21.5], [0, 1], 1.5, 2.3, 4.6, 0, 'South quarter pipe'); wallRamp(K, [-38.4, 16], [-38.4, 2], [-1, 0], 1.2, 2.1, 4.2, 0, 'West quarter pipe', TINT.ramp, TINT.blue);
  picnic(K, -25, 6, 0, 0); picnic(K, -21.4, 6, 0, 0); picnic(K, 9, 14, 0, Math.PI / 2); kicker(K, [-30.6, 6], 0);
  ledge(K, -8, 5, 0, 5.6, 0.42, 'Yard ledge'); ledge(K, 20, 3.2, 28, 3.8, 0.55, 'High ledge', 0, { tint: [0.86, 0.72, 0.62], topTint: [0.86, 0.72, 0.62] }); pad(K, -8, 11, -2.4, 13.4, 0, TINT.blue); bar(K, [-22, 12], [-16, 12], 0.4, 0, 'Flat bar', { r: 0.03 }); bar(K, [30, 6], [35, 6], 0.34, 0, 'Square bar', { square: true, tint: [0.95, 0.72, 0.2] });
  pyramid(K, -12.5, 7.6, 0.9, 0.9, 0.6, 22, 0, TINT.bank);
  planter(K, info, [12.8, 4.8], 1.6, 0, 0.44); planter(K, info, [39.4, 6], 1.5, 0, 0.44);
  for (const x of [17, 40]) { post(K, x, 18.5, 0.09, 3.2); } info.hoops = [[17, 18.5, 1], [40, 18.5, -1]];
  // Up by the doors.
  ledge(K, -30, -18, -22, -17.4, 0.40, 'Bench ledge', U); ledge(K, 4, -15.4, 10, -14.8, 0.45, 'Bench ledge', U); pad(K, -12, -17, -6, -14.4, U, TINT.red); bar(K, [18, -16], [24, -16], 0.38, U, 'Upper flat bar', { r: 0.03 }); planter(K, info, [-17, -21], 1.6, U, 0.45); planter(K, info, [15, -21.4], 1.6, U, 0.45); bench(K, -36, -22, U, 0); bench(K, 31, -22, U, 0); kicker(K, [33.6, -16], Math.PI, U, 1.1, 20, TINT.blue);
  // Ground.
  edgeWall(K, [-44, -28], [44, -28], [0, 0, 1], U); for (const [x, n] of [[-44, 1], [44, -1]]) { const z1 = row[0].p.parts.filter(p => !p.skip).at(-1).pts.at(-1)[0], a = [[x, e], [x, -28]], c = [[x, 28], [x, z1]]; if (n < 0) { a.reverse(); c.reverse(); } edgeWall(K, ...a, [n, 0, 0], U); edgeWall(K, ...c, [n, 0, 0]); edgeWall(K, [x, e - 0.4], [x, z1 + 0.4], [n, 0, 0], -0.5); } edgeWall(K, [44, 28], [-44, 28], [0, 0, -1]);
  const court = (x, z) => x > 16 && x < 41 && z > 11 && z < 26, box = [[16, 11, 41, 11], [16, 26, 41, 26], [16, 11, 16, 26], [41, 11, 41, 26], [28.5, 11, 28.5, 26]];
  K.level(U, { cuts: saw(-44, -28, 44, e, 5.5, 0.21), slab: speckle([0.72, 0.60, 0.50]), tag: 'upper yard' }); K.level(0, { cuts: [...box, ...[-36.2, -27.3, -14.4, 2.3, 11.1].map(x => [x, -3, x, 28]), ...[1.4, 9.4, 16.6].map(z => [-44, z, 16, z]), [16, 1.4, 44, 1.4]], slab: (x, y, z, i) => court(x, z) ? { mat: 'asphalt', tint: [0.30, 0.46, 0.58] } : z > -4 && x > 11 ? { mat: 'asphalt', tint: [0.52, 0.52, 0.54] } : speckle([0.66, 0.64, 0.60])(x, y, z, i), tag: 'ground' });
  spawn('School doors', -4, U, -23, -4, -10); spawn('Ten stairs', 31, U, -17, 31, 0); spawn('Double set', 5, U, -18, 5, 0); spawn('Picnic tables', -34, 0, 6, -20, 6); spawn('Ball court', 28.5, 0, 24, 28.5, 10); spawn('South quarter pipe', -14, 0, 14, -14, 24);
  zone('School steps', [-34, 0, -8, 34, 3, -1], 'Two sets of ten stairs, a double set, hubbas and a loading dock to jump off.', '1.5 m'); zone('Lunch yard', [-44, 0, -1, 14, 2, 28], 'Picnic tables, ledges, a small pyramid and two quarter pipes.', '0.4 m to 1.5 m'); zone('Ball court', [16, 0, 1, 44, 2, 28], 'Smooth ground for flat tricks, with bars and a high ledge.', '0.34 m to 0.55 m'); zone('Front yard', [-44, 1.5, -28, 44, 3, -8], 'Speed up here for the stairs.', '0.17 m to 0.45 m');
  for (const [x, z, s, k] of [[-40, -10.6, 0.9, 0], [40, -10.6, 0.95, 1]]) { post(K, x, z, 0.17, 2.6, U, 'tree'); info.trees.push([x, U, z, s, k]); }
  for (let x = -52; x < 56; x += 11) info.trees.push([x, 0, 33.5, 1.05, (x + 60) % 3 | 0]); for (let z = -20; z < 30; z += 12) info.trees.push([-49.5, 0, z, 1.0, z & 1 ? 3 : 1], [49.5, 0, z + 4, 1.05, 2]); for (let x = -34; x < 36; x += 1.1) if (Math.abs(x) > 5) info.bushes.push([x, U, -28.6, 1]);
  info.leaf = [[0.52, 0.66, 0.24], [0.62, 0.70, 0.26], [0.42, 0.58, 0.22], [0.70, 0.70, 0.28]];
  const draw = V => {
    town(V, E); const r = rng(5); chain(V, [-44, 28], [44, 28], [0, 0, -1]); for (const [x, n] of [[-44, 1], [44, -1]]) { chain(V, [x, -7], [x, -28], [n, 0, 0], U); chain(V, [x, 28], [x, -2.6], [n, 0, 0]); chain(V, [x, -2.6], [x, -7], [n, 0, 0], 0.0, 4.2); }
    V.box('concrete', [0, U / 2 - 0.02, -34.4], [92, U, 12.8], [0.62, 0.60, 0.57, 1], 0, { open: true });
    building(V, -36, -41, 36, -29.2, U, U + 7.4, [0.66, 0.36, 0.27], { r, lit: 0.12, step: 3.2, w: 1.9, h: 1.9, floor: 3.5, sides: 'sew' }); V.box('town', [0, U + 7.6, -35.1], [73, 0.5, 12.8], [0.86, 0.82, 0.74, 1]); V.box('town', [0, U + 2.2, -28.4], [9.4, 4.4, 1.9], [0.86, 0.82, 0.74, 1]);
    for (const x of [-2.7, -0.9, 0.9, 2.7]) V.quad('town', [[x - 0.8, U, -27.43], [x + 0.8, U, -27.43], [x + 0.8, U + 2.7, -27.43], [x - 0.8, U + 2.7, -27.43]], [0, 0, 1], [[0, 0], [1, 0], [1, 1], [0, 1]], [0.20, 0.42, 0.46, 1]);
    painting(V, 'sun', [-21, U + 6.4, -29.16], [1, 0, 0], 5.6, 5.6, [0, 0, 1]); painting(V, 'skate', [15, U + 5.4, -29.16], [1, 0, 0], 13, 3.25, [0, 0, 1]);
    const y = 0.012, white = [0.93, 0.93, 0.90, 1], strip = (x0, z0, x1, z1) => V.quad('paint', [[x0, y, z0], [x1, y, z0], [x1, y, z1], [x0, y, z1]], [0, 1, 0], [[0, 0], [1, 0], [1, 1], [0, 1]], white); for (const z of [11.3, 25.7]) strip(16.3, z - 0.04, 40.7, z + 0.04); for (const x of [16.3, 28.5, 40.7]) strip(x - 0.04, 11.3, x + 0.04, 25.7); const ring = (cx, cz, q, a0, a1) => { for (let i = 0; i < 28; i++) { const a = mix(a0, a1, i / 28), b = mix(a0, a1, (i + 1) / 28), p = (t, d) => [cx + cos(t) * d, y, cz + sin(t) * d]; V.quad('paint', [p(a, q), p(b, q), p(b, q + 0.08), p(a, q + 0.08)], [0, 1, 0], [[0, 0], [1, 0], [1, 1], [0, 1]], white); } }; ring(28.5, 18.5, 1.8, 0, 6.2832); ring(17.8, 18.5, 5.6, -1.3, 1.3); ring(39.2, 18.5, 5.6, 1.84, 4.44);
    for (const [x, z, s] of info.hoops) { V.tube('paint', [[x, 0, z], [x, 3.3, z]], 0.08, 8, [0.24, 0.26, 0.30, 1]); V.box('paint', [x + s * 0.5, 3.2, z], [1.0, 0.07, 0.07], [0.24, 0.26, 0.30, 1]); V.box('paint', [x + s * 1.0, 3.4, z], [0.05, 1.1, 1.8], [0.94, 0.94, 0.92, 1]); const o = []; for (let i = 0; i < 14; i++) o.push([x + s * 1.28 + 0.23 * cos(i / 14 * 6.2832), 3.05, z + 0.23 * sin(i / 14 * 6.2832)]); V.tube('paint', o, 0.012, 5, [0.92, 0.36, 0.16, 1], { closed: true }); }
    guardRail(V, K, [-33.6, 1.5, 26], [5.6, 1.5, 26]); for (const [x, z] of [[-43, 24], [43, 9], [12, 27]]) lamp(V, x, z, 0, 6.5, [x > 0 ? -1 : 1, 0]);
  };
  return { ...g, EDGE: E, draw, light: { sun: { dir: [0.45, 0.62, 0.55], color: [1, 0.95, 0.85], intensity: 4.6 } }, look: { ClockTime: 9.6, GeographicLatitude: 28, Brightness: 2.7, ExposureCompensation: 0.05, Ambient: [84, 84, 92], OutdoorAmbient: [128, 132, 144], air: { Density: 0.24, Haze: 0.6, Glare: 0.1, Color: [205, 218, 232], Decay: [150, 175, 205] }, grade: { Contrast: 0.06, Saturation: 0.1, TintColor: [255, 252, 246] } } };
}

// ================================================================ NEON ROOFTOPS
function rooftops() {
  const g = start(), { K, info, zone, spawn } = g, E = [-42, -30, 42, 30], tar = [0.40, 0.41, 0.46], side = [0.36, 0.30, 0.32];
  const roofs = { west: [-42, -30, -14, 30, 2.4], pool: [-10, -30, 16, 4, 1.4], box: [-10, 8, 16, 30, 0.7], east: [20, -30, 42, 30, 0] };
  // Bridges first: a smooth slope over the gap, thin underneath.
  const bridge = (yaw, a0, y0, a1, y1, b0, b1) => { // along +a, down from y0 to y1
    const H = y0 - y1, L = a1 - a0, r = 1.4; let lo = 1, hi = 60; for (let i = 0; i < 50; i++) { const d = (lo + hi) / 2, run = 2 * r * sin(d * DEG) + (H - 2 * r * (1 - cos(d * DEG))) / (sin(d * DEG) / cos(d * DEG)); if (run > L) lo = d; else hi = d; }
    const p = new Profile(a0 - 0.8, y0); p.as(skip).flat(a0); p.as({ mat: 'wood' }); p.h = 0; p.bend(r, -lo); p.goY(y1 + r * (1 - cos(lo * DEG))); p.bend(r, 0); p.a = a1; p.parts.at(-1).pts.at(-1)[0] = a1; p.parts.at(-1).pts.at(-1)[1] = y1; p.y = y1; p.as(skip).flat(a1 + 0.8);
    const u = new Profile(a0 - 0.8, y0); u.as(skip).flat(a0); u.as(solid).up(y0 - 0.35).to(a1, y1 - 0.35).up(y1); u.as(skip).flat(a1 + 0.8);
    K.lanes({ at: [0, 0], yaw, lanes: [{ b0, b1, p, mat: 'wood', tint: [0.86, 0.80, 0.72], name: 'Bridge' }], out: u, tag: 'bridge', mat: 'wood', tint: [0.6, 0.55, 0.5] });
  };
  bridge(0, -14, 2.4, -10, 1.4, -17, -13.6); bridge(0, -14, 2.4, -10, 0.7, 17, 20.4); bridge(0, 16, 1.4, 20, 0, -7, -3.6); bridge(0, 16, 0.7, 20, 0, 21, 24.4); bridge(Math.PI / 2, 4, 1.4, 8, 0.7, -13.4, -10); // the last one runs south; b is -x
  const open = { west: { e: [[-17, -13.6], [17, 20.4]] }, pool: { w: [[-17, -13.6]], e: [[-7, -3.6]], s: [[10, 13.4]] }, box: { w: [[17, 20.4]], e: [[21, 24.4]], n: [[10, 13.4]] }, east: { w: [[-7, -3.6], [21, 24.4]] } };
  for (const k in roofs) {
    const [x0, z0, x1, z1, y] = roofs[k], S = { n: [[x0, z0], [x1, z0], [0, 0, -1], z0 === E[1]], s: [[x0, z1], [x1, z1], [0, 0, 1], z1 === E[3]], w: [[x0, z0], [x0, z1], [-1, 0, 0], x0 === E[0]], e: [[x1, z0], [x1, z1], [1, 0, 0], x1 === E[2]] };
    for (const s in S) { const [a, b, n, out] = S[s]; if (out) { edgeWall(K, a, b, n.map(q => -q), y, 12); continue; } const along = s === 'n' || s === 's' ? 0 : 1, at = v => along ? [a[0], v] : [v, a[1]]; let from = a[along]; for (const [p, q] of [...(open[k][s] || []), [b[along], 0]]) { if (p - from > 1e-6) cliff(K, at(from), at(p), n, y, side); from = q; } }
  }
  // West roof: the highest.
  { const y = 2.4; wallRamp(K, [-37, 20], [-37, -20], [-1, 0], 1.8, 2.4, 4.6, y, 'Roof quarter pipe'); pyramid(K, -26.5, 3, 1.5, 1.2, 0.8, 22, y, TINT.blue, [0.5, 0.62, 0.72], 'Skylight pyramid'); kicker(K, [-17.8, -4], 0, y, 1.5, 28, TINT.red, 4.2); kicker(K, [-17.8, 9.5], 0, y, 1.5, 28, TINT.red, 4.2);
    ledge(K, -30, -13, -23, -12.3, 0.42, 'Vent ledge', y); bar(K, [-29, 14], [-22, 14], 0.42, y, 'Roof bar', { r: 0.03, tint: [0.98, 0.35, 0.62] }); ledge(K, -20.4, 21, -19.7, 27.4, 0.36, 'Brick ledge', y, { tint: [0.6, 0.36, 0.3], topTint: [0.6, 0.36, 0.3] }); block(K, -33, -29.4, -25, -24, y, y + 3); block(K, -31, 24, -27.4, 27.6, y, y + 1.5); }
  // The pool.
  { const y = 1.4, rim = rounded([[-7, -27, 3.6], [12.6, -27, 3.6], [12.6, -11.6, 3.6], [-7, -11.6, 3.6]]), soft = x => { const t = Math.max(0, Math.min(1, (x + 1) / 7)); return 0.0 - 0.9 * t * t * (3 - 2 * t); }, extra = []; for (let x = -6; x < 12; x += 0.9) for (let z = -26; z < -12; z += 0.9) extra.push([x + 0.011, z + 0.013]);
    K.bowl({ rim, top: y, floor: x => soft(x), R: x => 2.0 + 0.4 * (-soft(x) / 0.9), name: 'Pool coping', tint: TINT.pool, floorTint: TINT.poolFloor, extra, edgeOpts: { r: 0.04, proud: 0.02 } });
    pad(K, -5, -5, 0.4, -2.4, y, TINT.red); ledge(K, 3, -8.4, 9, -7.8, 0.4, 'Pool bench', y, { tint: [0.86, 0.80, 0.72], topTint: [0.86, 0.80, 0.72] }); kicker(K, [-3.4, 0.6], Math.PI / 2, y, 1.4, 18, TINT.sand); }
  // The box roof.
  { const y = 0.7, H = 0.7, cx = 2.6, cz = 18; pyramid(K, cx, cz, 2.2, 1.5, H, 20, y, TINT.bank, TINT.deck, 'Funbox'); const h = 0.4, q = y + H + h; K.rail({ pts: [[cx - 4.4, y + h, cz], [cx - 2.2, q, cz], [cx + 2.2, q, cz], [cx + 4.4, y + h, cz]], name: 'Funbox rail', posts: [[[cx - 1.9, q, cz], y + H], [[cx + 1.9, q, cz], y + H]], tint: [0.30, 0.85, 0.80] }); ledge(K, -8.4, 11, -7.7, 15.6, 0.4, 'Box ledge', y); ledge(K, 5, 26.6, 13, 27.3, 0.5, 'Box ledge', y); }
  // East roof: a mini ramp and a street end.
  { mini(K, [31, -19], 0, 6, 2.2, 1.5, 1.9, 0, 'Roof mini'); wallRamp(K, [37.4, -8], [37.4, 14], [1, 0], 1.5, 2.3, 4.2, 0, 'Edge quarter pipe'); ledge(K, 24, 3, 31, 3.7, 0.45, 'Neon ledge', 0, { tint: [0.5, 0.42, 0.62], topTint: [0.5, 0.42, 0.62] }); pad(K, 25, 10, 31, 12.6, 0, TINT.blue); bar(K, [25, 17.4], [31, 17.4], 0.36, 0, 'Roof bar', { square: true, tint: [0.98, 0.78, 0.25] }); ledge(K, 33.4, 26, 40, 26.8, 0.55, 'Vent ledge'); block(K, 22, 27.2, 26, 29.6, 0, 2.4); }
  const cut = (k, s) => saw(...roofs[k].slice(0, 4), s, 0.17); K.level(2.4, { cuts: cut('west', 7), slab: speckle(tar), tag: 'west roof' }); K.level(1.4, { cuts: cut('pool', 6.5), slab: speckle([0.62, 0.56, 0.52]), tag: 'pool roof' }); K.level(0.7, { cuts: cut('box', 5.5), slab: speckle([0.44, 0.44, 0.50]), tag: 'box roof' }); K.level(0, { cuts: cut('east', 6), slab: speckle([0.42, 0.43, 0.46]), tag: 'east roof' });
  spawn('High roof', -33, 2.4, -7, -14, -4); spawn('Rooftop pool', 3, 1.4, -9.8, 3, -20); spawn('Funbox roof', -8, 0.7, 18, 4, 18); spawn('Roof mini ramp', 31, 0, -19, 36, -19); spawn('East roof', 22.5, 0, 14, 32, 11); spawn('Skylight', -26.5, 2.4, -8, -26.5, 6);
  zone('High Roof', [-42, 2.4, -30, -14, 6, 30], 'The top. A long quarter pipe, a skylight pyramid, and two kickers to fly over the alley.', '1.8 m'); zone('Rooftop Pool', [-10, 0, -30, 16, 4, 4], 'Somebody let the water out. Carve it.', '1.4 m to 2.3 m'); zone('Funbox Roof', [-10, 0.7, 8, 16, 3, 30], 'A box with a rail over the top.', '0.7 m'); zone('East Roof', [20, 0, -30, 42, 4, 30], 'A mini ramp at one end, ledges and bars at the other.', '1.5 m');
  info.lights = []; const glowAt = (x, y, z, c, range = 46, bright = 1.6) => info.lights.push({ pos: [x, y, z], color: c, range, bright });
  const draw = V => {
    const r = rng(77), PINK = [1, 0.28, 0.62, 1], TEAL = [0.20, 0.95, 0.85, 1], GOLD = [1, 0.74, 0.28, 1], VIOLET = [0.62, 0.40, 1, 1], night = { lit: 0.42, dark: [0.09, 0.10, 0.17, 1], frame: null };
    for (const k in roofs) { const [x0, z0, x1, z1, y] = roofs[k]; building(V, x0 + 0.02, z0 + 0.02, x1 - 0.02, z1 - 0.02, -24, y - 0.4, [0.30, 0.25, 0.28], { r, ...night, step: 3.4, top: y - 5 }); }
    V.quad('road', [[-420, -24, -420], [420, -24, -420], [420, -24, 420], [-420, -24, 420]], [0, 1, 0], [[-160, -160], [160, -160], [160, 160], [-160, 160]], [0.16, 0.16, 0.22, 1]);
    for (const [x, z, n, l] of [[-12, 0, 0, 60], [18, 0, 0, 60], [3, 6, 1, 26]]) for (let i = -4; i < 5; i++) V.box('glow', [x + (n ? i * l / 9 : 0), -23.9, z + (n ? 0 : i * l / 9)], n ? [1.6, 0.04, 0.14] : [0.14, 0.04, 1.6], [1, 0.85, 0.5, 1]);
    // Low walls round the outside, with a glowing line on top.
    const wall = (a, b, y, c) => { const l = hyp(b[0] - a[0], b[1] - a[1]), m = [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2], x = a[1] === b[1]; V.box('concrete', [m[0], y + 0.42, m[1]], x ? [l, 0.9, 0.3] : [0.3, 0.9, l], [0.42, 0.34, 0.36, 1]); V.box('glow', [m[0], y + 0.90, m[1]], x ? [l, 0.05, 0.07] : [0.07, 0.05, l], c); };
    wall([-42.2, -30], [-42.2, 30], 2.4, PINK); wall([-42, -30.2], [-14, -30.2], 2.4, PINK); wall([-42, 30.2], [-14, 30.2], 2.4, PINK); wall([-10, -30.2], [16, -30.2], 1.4, TEAL); wall([-10, 30.2], [16, 30.2], 0.7, GOLD); wall([20, -30.2], [42, -30.2], 0, VIOLET); wall([20, 30.2], [42, 30.2], 0, VIOLET); wall([42.2, -30], [42.2, 30], 0, VIOLET);
    // The town around, and its lit windows.
    for (let i = 0; i < 58; i++) { const a = i / 58 * 6.2832 + r() * 0.08, near = i % 2, D = near ? 74 + r() * 26 : 120 + r() * 90, w = 13 + r() * 13, d = 13 + r() * 10, x = cos(a) * D * 1.12, z = sin(a) * D, top = (near ? -2 : 10) + r() * (near ? 14 : 34), c = 0.7 + r() * 0.5; building(V, x - w / 2, z - d / 2, x + w / 2, z + d / 2, -24, top, [0.20 * c, 0.19 * c, 0.28 * c], { r, ...night, lit: 0.36, step: near ? 3.2 : 4.6, floor: near ? 3.4 : 5, w: near ? 1.5 : 2.4, h: near ? 1.7 : 2.6, glow: [[1, 0.80, 0.46, 1], [1, 0.90, 0.70, 1], [0.60, 0.85, 1, 1]][r() * 3 | 0], sides: (x > 0 ? 'w' : 'e') + (z > 0 ? 'n' : 's') }); if (r() < 0.22) V.box('glow', [x, top + 0.4, z], [w * 0.8, 0.3, d * 0.8], [PINK, TEAL, VIOLET][r() * 3 | 0]); V.box('town', [x, top + 0.05, z], [w + 0.4, 0.3, d + 0.4], [0.14, 0.13, 0.18, 1]); }
    // A stair house, a cooling unit, a water tank, a sign, lamps and strings of lights.
    V.box('concrete', [-29, 3.9, -26.7], [8, 3, 5.4], [0.52, 0.36, 0.32, 1]); V.box('town', [-29, 5.45, -26.7], [8.4, 0.16, 5.8], [0.2, 0.2, 0.24, 1]); V.quad('town', [[-30, 2.4, -23.98], [-28.8, 2.4, -23.98], [-28.8, 4.6, -23.98], [-30, 4.6, -23.98]], [0, 0, 1], [[0, 0], [1, 0], [1, 1], [0, 1]], [0.24, 0.42, 0.44, 1]); V.box('glow', [-29.4, 4.8, -23.9], [0.7, 0.14, 0.12], GOLD); painting(V, 'cat', [-27.9, 4.9, -23.98], [1, 0, 0], 2.2, 2.2, [0, 0, 1]); glowAt(-29.4, 5, -22.6, [255, 196, 120], 40);
    const unit = (x, y, z, w, h, d) => { V.box('paint', [x, y + h / 2, z], [w, h, d], [0.66, 0.68, 0.70, 1]); V.tube('paint', [[x, y + h, z], [x, y + h + 0.12, z]], Math.min(w, d) * 0.36, 14, [0.25, 0.27, 0.30, 1]); for (let i = 0; i < 5; i++) V.box('paint', [x, y + 0.25 + i * (h - 0.4) / 5, z + d / 2 + 0.01], [w * 0.84, 0.05, 0.03], [0.34, 0.36, 0.40, 1]); }; unit(-29.2, 2.4, 25.8, 3.6, 1.5, 3.6); unit(24, 0, 28.4, 4, 2.4, 2.4);
    const tank = (x, y, z) => { for (const [a, b] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) V.tube('paint', [[x + a * 1.3, y, z + b * 1.3], [x + a * 1.1, y + 3, z + b * 1.1]], 0.08, 6, [0.3, 0.26, 0.24, 1]); V.tube('wood', [[x, y + 3, z], [x, y + 6.2, z]], 1.8, 16, [0.70, 0.52, 0.40, 1]); V.tube('town', [[x, y + 6.2, z], [x, y + 7.4, z]], [2.0, 0.05], 16, [0.32, 0.28, 0.30, 1]); }; tank(-47.5, -1, -20); tank(47.6, -3, 18);
    const word = (x, y, z, s, c) => { const S = { S: [[[1, 1.8], [0.8, 2], [0.2, 2], [0, 1.8], [0, 1.2], [0.2, 1], [0.8, 1], [1, 0.8], [1, 0.2], [0.8, 0], [0.2, 0], [0, 0.2]]], K: [[[0, 0], [0, 2]], [[1, 2], [0.05, 0.95], [1, 0]]], 8: [[[0.25, 1.05], [0.05, 1.3], [0.05, 1.75], [0.25, 2], [0.75, 2], [0.95, 1.75], [0.95, 1.3], [0.75, 1.05], [0.25, 1.05], [0, 0.8], [0, 0.25], [0.25, 0], [0.75, 0], [1, 0.25], [1, 0.8], [0.75, 1.05]]], T: [[[0, 2], [1, 2]], [[0.5, 2], [0.5, 0]]], E: [[[1, 2], [0, 2], [0, 0], [1, 0]], [[0, 1], [0.8, 1]]] }; [...'SK8TE'].forEach((q, i) => { for (const l of S[q]) V.tube('glow', l.map(([a, b]) => [x + (i * 1.45 + a) * s, y + b * s, z]), 0.05 * s, 6, c[i % c.length]); }); };
    word(-5.6, 4.6, -30.6, 2.6, [PINK, GOLD, TEAL]); for (const x of [-6, 13.4]) V.tube('paint', [[x, 1.4, -30.8], [x, 9.8, -30.8]], 0.09, 6, [0.3, 0.3, 0.34, 1]); V.box('paint', [3.7, 4.3, -30.8], [19.8, 0.1, 0.1], [0.3, 0.3, 0.34, 1]); glowAt(3, 6.6, -27, [255, 120, 180], 60, 2);
    const string = (a, b, n) => { const at = t => [mix(a[0], b[0], t), mix(a[1], b[1], t) - 0.7 * 4 * t * (1 - t), mix(a[2], b[2], t)], pts = []; for (let i = 0; i <= 10; i++) pts.push(at(i / 10)); V.tube('paint', pts, 0.012, 4, [0.1, 0.1, 0.12, 1], { caps: false }); for (let i = 1; i < n; i++) { const p = at(i / n); V.box('glow', [p[0], p[1] - 0.07, p[2]], [0.09, 0.11, 0.09], GOLD); } };
    const poles = [[-9.4, 1.4, 3.4], [15.4, 1.4, 3.4], [15.4, 1.4, -29.4], [-9.4, 1.4, -29.4]].map(([x, y, z]) => { V.tube('paint', [[x, y, z], [x, y + 4.4, z]], 0.05, 6, [0.24, 0.24, 0.28, 1]); return [x, y + 4.4, z]; }); for (let i = 0; i < 4; i++) string(poles[i], poles[(i + 1) % 4], 16); string(poles[0], poles[2], 22); glowAt(3, 4.6, -6, [255, 190, 110], 55); glowAt(3, 4.4, -19, [120, 230, 225], 50);
    for (const [x, y, z, a] of [[-41.4, 2.4, 0, [1, 0]], [-15, 2.4, 28, [-1, 0]], [15.2, 0.7, 28.6, [-1, 0]], [-9.2, 0.7, 9, [1, 0]], [41.4, 0, 18, [-1, 0]], [21, 0, -28.6, [1, 0]], [21, 0, 5, [1, 0]]]) { lamp(V, x, z, y, 5, a, true); glowAt(x + a[0] * 1.15, y + 4.7, z, [255, 214, 160], 52, 1.7); }
  };
  for (const [x, y, z] of [[-41.4, 2.4, 0], [-15, 2.4, 28], [15.2, 0.7, 28.6], [-9.2, 0.7, 9], [41.4, 0, 18], [21, 0, -28.6], [21, 0, 5], [-9.4, 1.4, 3.4], [15.4, 1.4, 3.4], [15.4, 1.4, -29.4], [-9.4, 1.4, -29.4]]) post(K, x, z, 0.08, 3, y);
  return { ...g, EDGE: E, low: -2.6, draw, light: { sun: { dir: [-0.4, 0.55, 0.35], color: [0.55, 0.62, 1], intensity: 1.5 } }, look: { ClockTime: 21.2, GeographicLatitude: 24, Brightness: 1.6, ExposureCompensation: 0.45, Ambient: [74, 66, 104], OutdoorAmbient: [92, 84, 134], air: { Density: 0.30, Haze: 1.4, Glare: 0, Color: [92, 74, 130], Decay: [48, 36, 84] }, grade: { Contrast: 0.08, Saturation: 0.16, TintColor: [246, 240, 255] } } };
}

// ================================================================ THE DITCH
function ditch() {
  const g = start(), { K, info, zone, spawn } = g, E = [-62, -22, 62, 22], D = -2.4, MS = [4.6, 5.1, 4.7, 5.2, 4.8, 4.6], yaw = Math.PI / 2, f = { at: [0, 0], yaw }, A = 13;
  const RB = { 28: 1.6, 32: 2.5, 36: 2.0 }, run = { b: deg => bankRun(-D, deg, RB[deg]), q: r => quarterRun(r, -D) };
  let M = MS[0]; // half the width of the bottom, a little different in each stretch
  const line = (L, R) => { const p = new Profile(-A, 0); p.as(skip).flat(-A + 0.6); L(p); p.as({ tint: TINT.pipe }).flat(M, 1.4); R(p); p.as(skip).flat(A); return p; };
  const downBank = deg => p => { p.flat(-M - run.b(deg)); p.as(solid); bankDown(p, D, deg, RB[deg]); }, upBank = deg => p => { p.as(solid); bankUp(p, 0, deg, RB[deg]); }, downQ = r => p => { p.flat(-M - run.q(r)); p.as({ tint: TINT.ramp }); const q = new Profile(); quarter(q, r, -D); p.h = -q.h; p.bend(r, 0); }, upQ = r => p => { p.as({ tint: TINT.ramp }); p.h = 0; const q = new Profile(p.a, D); quarter(q, r, -D); for (const k of q.parts) p.parts.push({ ...k, tint: TINT.ramp }); p.a = q.a; p.y = 0; };
  const steps = s => p => { const n = 6, t = 0.62; if (s < 0) { p.flat(-M - (n - 1) * t); p.as(solid); for (let i = 0; i < n; i++) { p.up(i === n - 1 ? D : p.y + D / n); if (i < n - 1) p.flat(p.a + t); } } else { p.as(solid); for (let i = 0; i < n; i++) { p.up(i === n - 1 ? 0 : p.y - D / n); if (i < n - 1) p.flat(p.a + t); } } };
  // b is -x: from the east end to the west end.
  const rows = [[-62, -36, downBank(28), upBank(28), 28, 28], [-36, -14, downQ(2.6), upQ(2.6), 'q', 'q'], [-14, 6, downBank(36), upBank(36), 36, 36], [6, 14, steps(-1), upBank(28), 's', 28], [14, 38, downBank(32), upQ(2.8), 32, 'r'], [38, 62, downBank(28), upBank(28), 28, 28]], R = { q: 2.6, r: 2.8 };
  const lanes = rows.map(([b0, b1, L, Q], i) => (M = MS[i], { b0, b1, p: line(L, Q), name: 'Ditch', fine: 1.4, tint: [TINT.bank, TINT.ramp, TINT.hip, TINT.stairs, TINT.bank, TINT.bank][i] }));
  M = MS[0]; K.lanes({ ...f, tag: 'ditch', tint: TINT.shell, lanes, out: line(rows[0][2], rows[0][3]) });
  for (const [i, [b0, b1, , , l, r]] of rows.entries()) for (const [k, s] of [[l, -1], [r, 1]]) { M = MS[i]; if (k === 's') continue; const curved = typeof k === 'string', a = M + (curved ? run.q(R[k]) : run.b(k)), th = curved ? (() => { const q = new Profile(); quarter(q, R[k], -D); return q.h; })() : 0; K.lip(curved ? 'Ditch coping' : 'Ditch edge', f, s * a, 0, b0 + 0.02, b1 - 0.02, -s, th, curved ? {} : { sharp: true }); }
  M = MS[0];
  // On the bottom. The floor is one piece, so these just stand on it.
  const B = D, high = 3.6; for (const z of [-2.6, 2.6]) block(K, -24.6, z - 0.45, -23.4, z + 0.45, B, high);
  pad(K, 40, -1.2, 46, 1.2, B, TINT.red); bar(K, [28, 0], [34, 0], 0.42, B, 'Ditch bar', { r: 0.03, tint: [0.95, 0.72, 0.2] }); ledge(K, 17, -0.35, 23, 0.35, 0.42, 'Ditch ledge', B); pyramid(K, 4, 0, 0.8, 0.8, 0.65, 24, B, TINT.red, TINT.sand, 'Ditch hump'); kicker(K, [-8.5, 0], Math.PI, B, 1.4, 22); ledge(K, -20.4, -0.6, -14.6, 0.6, 0.5, 'Barrier', B, { mat: 'concrete', tint: [0.86, 0.80, 0.70], topTint: [0.86, 0.80, 0.70] }); pad(K, -38, -1.4, -32, 1.4, B, TINT.blue, 0.22); bar(K, [-50, 1.2], [-44, 1.2], 0.36, B, 'Ditch bar', { square: true });
  // Up on the banks.
  ledge(K, 30, -17.6, 40, -17, 0.42, 'Kerb ledge'); ledge(K, -6, 17, 4, 17.6, 0.5, 'Kerb ledge', 0, { tint: [0.86, 0.72, 0.62], topTint: [0.86, 0.72, 0.62] }); bar(K, [-34, -17.4], [-27, -17.4], 0.4, 0, 'Bank bar', { r: 0.03, tint: [0.35, 0.60, 0.80] }); pad(K, -50, 15.6, -44, 18, 0, TINT.sand); wallRamp(K, [57, -20], [57, -14], [1, 0], 1.5, 2.3, 4.4, 0, 'End quarter'); wallRamp(K, [-57, 14], [-57, 20], [-1, 0], 1.5, 2.3, 4.4, 0, 'End quarter'); kicker(K, [14, -13.6 - 1.6], Math.PI / 2, 0, 1.5, 16); picnic(K, 24, 18, 0, 0.1);
  for (const [z, n] of [[-22, 1], [22, -1]]) { const p = [[-62, z], [62, z]]; if (n < 0) p.reverse(); edgeWall(K, ...p, [0, 0, n]); }
  for (const [x, n] of [[-62, 1], [62, -1]]) { const rim = M + run.b(28), N = [[x, -rim], [x, -22]], S = [[x, 22], [x, rim]]; if (n < 0) { N.reverse(); S.reverse(); } edgeWall(K, ...N, [n, 0, 0]); edgeWall(K, ...S, [n, 0, 0]); edgeWall(K, [x, -rim - 0.5], [x, rim + 0.5], [n, 0, 0], D - 0.7, 12); }
  K.level(0, { cuts: [...[-51, -40.3, -29.2, -19.7, 9.3, 21.4, 32.6, 45.2].flatMap(x => [[x, -22, x, -A + 0.0], [x, A, x, 22]])], slab: speckle([0.70, 0.62, 0.52]), tag: 'ground' });
  spawn('Ditch, west end', -58, D, 0, -40, 0); spawn('Curved walls', 25, D, 3, 25, -6); spawn('Under the bridge', -30, D, 0, -18, 0); spawn('Steps', -10, 0, -16, -10, 0); spawn('North bank', 48, 0, -16, 30, -16); spawn('South bank', -30, 0, 17, -10, 17.3);
  zone('The Ditch', [-62, D, -10, 62, 1, 10], 'A dry canal, longer than a football field. Carve from bank to bank and see how far one push takes you.', '2.4 m'); zone('Curved Walls', [14, D, -8, 36, 1, 8], 'Here the banks turn into real quarter pipes.', '2.4 m'); zone('North Bank', [-62, 0, -22, 62, 2, -10], 'Ledges, a bar and a kicker into the ditch.', '0.4 m'); zone('South Bank', [-62, 0, 10, 62, 2, 22], 'Long kerbs, a pad and a table.', '0.5 m');
  for (const [x, z, k] of [[-60, -30, 0], [-41, -33, 1], [-18, -31, 3], [12, -34, 0], [36, -31, 1], [60, -33, 3], [-52, 31, 1], [-27, 34, 0], [2, 32, 3], [29, 35, 1], [52, 31, 0]]) info.trees.push([x, 0, z, 0.9, k]); const r0 = rng(3); for (let i = 0; i < 70; i++) { const s = i % 2 ? 1 : -1; info.bushes.push([-64 + r0() * 128, 0, s * (24 + r0() * 16), 0.7 + r0() * 0.7]); } info.leaf = [[0.60, 0.60, 0.26], [0.72, 0.62, 0.26], [0.5, 0.5, 0.25], [0.66, 0.54, 0.24]];
  const draw = V => {
    const r = rng(21), SAND = [0.92, 0.72, 0.50, 1], F = 420, flat = (a, b, c, d, y, col, mat = 'path') => V.quad(mat, [[a, y, b], [c, y, b], [c, y, d], [a, y, d]], [0, 1, 0], [[a, b], [c, b], [c, d], [a, d]], col, [0, 0]); flat(-F, -F, F, -22, 0, SAND); flat(-F, 22, F, F, 0, SAND); flat(-F, -22, -62.4, 22, 0, SAND); flat(62.4, -22, F, 22, 0, SAND);
    for (const z of [-22, 22]) chain(V, [-62, z], [62, z], [0, 0, z < 0 ? 1 : -1]); for (const [x, n] of [[-62, 1], [62, -1]]) { chain(V, [x, -22], [x, -8.6], [n, 0, 0]); chain(V, [x, 8.6], [x, 22], [n, 0, 0]);
      V.box('concrete', [x - n * 0.5, 0.55, 0], [1.0, 6.3, 19.4], [0.72, 0.66, 0.58, 1]); const o = []; for (let i = 0; i <= 24; i++) o.push([x + n * 0.03, D + 1.95 + 1.8 * sin(i / 24 * 6.2832), 1.8 * cos(i / 24 * 6.2832)]); const P = V.part('town', x, 0), mid = V.v(P, [x + n * 0.03, D + 1.95, 0], [n, 0, 0], 0, 0, [0.05, 0.05, 0.06, 1]), id = o.map(q => V.v(P, q, [n, 0, 0], 0, 0, [0.05, 0.05, 0.06, 1])); for (let i = 0; i < 24; i++) n > 0 ? P.index.push(mid, id[i + 1], id[i]) : P.index.push(mid, id[i], id[i + 1]); V.tube('concrete', o.slice(0, 24).map(q => [q[0] + n * 0.1, q[1], q[2]]), 0.16, 8, [0.62, 0.58, 0.52, 1], { closed: true }); for (let i = -4; i <= 4; i++) V.tube('steel', [[x + n * 0.12, D + 0.2, i * 0.38], [x + n * 0.12, D + 1.95 + Math.sqrt(Math.max(0, 3.2 - (i * 0.38) ** 2)), i * 0.38]], 0.03, 5, [0.30, 0.26, 0.24, 1], { caps: false }); painting(V, n > 0 ? 'eye' : 'bolt', [x + n * 0.02, 3.2, n > 0 ? 8.6 : -8.6], [0, 0, -n], 3, 3, [n, 0, 0]); painting(V, n > 0 ? 'tape' : 'cat', [x + n * 0.02, 3.2, n > 0 ? -5.4 : 5.4], [0, 0, -n], 3, 3, [n, 0, 0]); }
    // A road bridge across, on two pillars.
    for (const z of [-2.6, 2.6]) { V.box('concrete', [-24, (B + high) / 2, z], [1.2, high - B, 0.9], [0.80, 0.74, 0.66, 1]); } V.box('concrete', [-24, high + 0.35, 0], [7.4, 0.7, 60], [0.78, 0.72, 0.64, 1]); for (const k of [-1, 1]) V.box('concrete', [-24 + k * 3.55, high + 1.1, 0], [0.3, 0.9, 60], [0.84, 0.78, 0.70, 1]); V.box('road', [-24, high + 0.72, 0], [6.6, 0.04, 60], [0.34, 0.34, 0.36, 1]); painting(V, 'skate', [-20.44, high + 1.5, 7], [0, 0, -1], 14, 1.0, [1, 0, 0]); painting(V, 'wave', [-27.56, high + 1.5, -7], [0, 0, 1], 14, 1.0, [-1, 0, 0]);
    // Sheds, power poles and hills.
    for (const [x, z, w, d, h, c] of [[-40, -56, 36, 20, 9, [0.72, 0.52, 0.40]], [4, -60, 30, 22, 7, [0.60, 0.62, 0.62]], [44, -54, 32, 18, 10, [0.78, 0.66, 0.46]], [-20, 58, 40, 20, 8, [0.56, 0.60, 0.58]], [34, 60, 34, 22, 11, [0.74, 0.48, 0.38]]]) { V.box('town', [x, h / 2, z], [w, h, d], [...c, 1], 0, { open: true }); V.box('town', [x, h + 0.2, z], [w + 0.6, 0.4, d + 0.6], [c[0] * 0.7, c[1] * 0.7, c[2] * 0.7, 1]); const s = z < 0 ? 1 : -1, zz = z + s * (d / 2 + 0.03); for (let i = -1; i <= 1; i++) V.quad('town', [[x + i * w * 0.3 - 2.2, 0, zz], [x + i * w * 0.3 + 2.2, 0, zz], [x + i * w * 0.3 + 2.2, 4.4, zz], [x + i * w * 0.3 - 2.2, 4.4, zz]], [0, 0, s], [[0, 0], [1, 0], [1, 1], [0, 1]], [c[0] * 0.55, c[1] * 0.55, c[2] * 0.6, 1]); }
    let old = null; for (let x = -90; x <= 90; x += 30) { const z = -27, w = [0.36, 0.27, 0.21, 1]; V.tube('town', [[x, 0, z], [x, 9.4, z]], [0.15, 0.10], 7, w); V.box('town', [x, 8.7, z], [0.12, 0.14, 2.4], w); const tops = [-1.05, 0, 1.05].map(k => [x, 8.86, z + k]); if (old) tops.forEach((p, i) => { const a = old[i], pts = []; for (let k = 0; k <= 8; k++) { const t = k / 8; pts.push([mix(a[0], p[0], t), 8.86 - 3.6 * t * (1 - t), p[2]]); } V.tube('town', pts, 0.012, 3, [0.12, 0.12, 0.12, 1], { caps: false }); }); old = tops; }
    const H = V.part('hills', 0, 0), n = 72; for (let i = 0; i <= n; i++) { const a = i / n * 6.283185, w = i % n, h = 22 + 46 * noise(w * 0.35, 4.4) + 18 * noise(w * 0.9, 9), k = 0.8 + 0.3 * noise(w * 0.6, 1); for (const [q, y] of [[380, -2], [450, h]]) V.v(H, [Math.cos(a) * q, y, Math.sin(a) * q], [-Math.cos(a) * 0.6, 0.8, -Math.sin(a) * 0.6], i, y / 20, [0.80 * k, 0.50 * k, 0.36 * k, 1]); if (i) { const b = i * 2; H.index.push(b - 2, b - 1, b + 1, b - 2, b + 1, b); } } void r;
  };
  return { ...g, EDGE: E, draw, light: { sun: { dir: [-0.80, 0.26, 0.42], color: [1, 0.70, 0.44], intensity: 4.6 } }, look: { ClockTime: 17.55, GeographicLatitude: 20, Brightness: 2.5, ExposureCompensation: 0.12, Ambient: [88, 74, 84], OutdoorAmbient: [128, 108, 118], air: { Density: 0.31, Haze: 1.9, Glare: 0.45, Color: [226, 176, 140], Decay: [232, 128, 88] }, grade: { Contrast: 0.08, Saturation: 0.12, TintColor: [255, 246, 236] } } };
}

// ================================================================
/** One map with its soft shadows, for the browser. */
export async function openMap(id) { const { SHADE, FITS } = await import(`./shade-${id}.js`), s = atob(SHADE); return buildMap(id, S => FITS === S.pos.length / 3 ? Uint8Array.from(s, c => c.charCodeAt(0)) : null); }
export const MAPS = [
  { id: 'school', name: 'Sunny Side School', about: 'Stairs, hubbas, picnic tables and a ball court, early in the morning.', make: school },
  { id: 'roofs', name: 'Neon Rooftops', about: 'Four roofs at night with gaps between them, and an empty pool.', make: rooftops },
  { id: 'ditch', name: 'The Ditch', about: 'A dry concrete canal at sunset. Bank to bank, end to end.', make: ditch },
];
/** Everything about one map, as buildPark gives it. ao(solid): how much sky each point sees, if somebody works it out. */
export function buildMap(id, ao = () => null) {
  const what = MAPS.find(m => m.id === id), g = what.make(), { K, info, zones, spawns } = g, { M } = K, S = skin(M), V = new Vis();
  surfaces(V, M, S, ao(S)); steelwork(V, K, info); g.draw(V);
  const chunks = V.chunks(), flat = new Set(['art', 'lawn', 'path', 'road', 'hills', 'fence', 'glow']); for (const c of chunks) c.castShadow = !flat.has(c.material);
  return { id, name: what.name, about: what.about, chunks, instances: plantsFor(info), materials: MATERIALS, light: g.light, look: g.look, lights: info.lights || [], solid: withTrunks({ pos: S.pos, nor: S.nor, index: S.index, mat: S.mat, mats: S.mats }, info.planters || []), edges: K.edges, posts: K.posts, spawns, zones, bounds: [...g.EDGE], low: g.low, info, bad: M.bad };
}
