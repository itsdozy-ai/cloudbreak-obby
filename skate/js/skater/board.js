// The skateboard: a seven-ply popsicle deck, trucks and wheels, all shaped here. Nose +Z, wheels' lowest point y=0.
import { PI, TAU, clamp, smooth, rng } from '../core/math.js';
import { deckArt } from './decks.js';
export const DECK = { long: 0.81, half: 0.105, top: 0.105, kick: 0.255, angle: 20 * PI / 180, thick: 0.0115, axle: 0.18, wheel: 0.027 };
const D = DECK;
/** Height of the deck's top along the board, and across it (the sides curl up a little). */
export function deckTop(z, x = 0) {
  const s = Math.max(0, Math.abs(z) - D.kick), r = 0.045, a = clamp(s / r, 0, D.angle);
  const lift = s < r * D.angle ? r * (1 - Math.cos(a)) : r * (1 - Math.cos(D.angle)) + (s - r * D.angle) * Math.tan(D.angle);
  return D.top + lift + 0.0075 * (x / D.half) ** 2 * (1 - smooth(0.16, 0.30, Math.abs(z)) * 0.8);
}
/** Half the width at z: straight sides, round ends. */
export const deckHalf = z => { const e = D.long / 2, s = Math.abs(z), k = clamp((s - (e - 0.115)) / 0.115); return (D.half - 0.004 * smooth(0.12, 0.28, s)) * Math.sqrt(Math.max(0, 1 - k ** 2.35)); };

function sheet() { return { pos: [], nor: [], uv: [], color: [], index: [], joints: [], weights: [] }; }
function finish(m) { return { pos: new Float32Array(m.pos), nor: new Float32Array(m.nor), uv: new Float32Array(m.uv), color: new Uint8Array(m.color), joints: new Uint8Array(m.joints), weights: new Uint8Array(m.weights), index: new Uint32Array(m.index) }; }
function put(m, p, n, uv, c, shade = 1, bone = 0) { m.pos.push(...p); m.nor.push(...n); m.uv.push(...uv); m.color.push(c[0] * 255, c[1] * 255, c[2] * 255, shade * 255); m.joints.push(bone, 0, 0, 0); m.weights.push(255, 0, 0, 0); return m.pos.length / 3 - 1; }

export function deck() {
  const m = sheet(), nz = 48, nx = 8, half = D.long / 2;
  // ends closer together where the outline turns quickly
  const Z = Array.from({ length: nz + 1 }, (_, i) => half * Math.sin((i / nz * 2 - 1) * PI / 2) * 0.35 + half * (i / nz * 2 - 1) * 0.65);
  for (const side of [1, -1]) { // top, bottom
    const start = m.pos.length / 3;
    Z.forEach(z => { for (let j = 0; j <= nx; j++) {
      const w = deckHalf(z) - 0.0015, x = (j / nx * 2 - 1) * w, y = deckTop(z, x), e = 0.002, dz = (deckTop(z + e, x) - deckTop(z - e, x)) / (2 * e), dx = (deckTop(z, x + e) - deckTop(z, x - e)) / (2 * e), l = Math.hypot(dx, 1, dz);
      put(m, [x, side > 0 ? y : y - D.thick, z], [-dx / l * side, side / l, -dz / l * side], [(x / (2 * D.half) + 0.5) * 0.48 + (side > 0 ? 0.01 : 0.51), 0.5 - z / D.long * 0.98], [1, 1, 1], side > 0 ? 1 : 0.55 + 0.45 * smooth(0.2, 0.38, Math.abs(z)));
    } });
    for (let i = 0; i < nz; i++) for (let j = 0; j < nx; j++) { const a = start + i * (nx + 1) + j, b = a + 1, c = a + nx + 1, d = c + 1; side > 0 ? m.index.push(a, c, b, b, c, d) : m.index.push(a, b, c, b, d, c); }
  }
  // The edge, showing the plies.
  const ring = []; // the colours are in the first rows of the picture
  for (let i = 0; i <= nz; i++) ring.push([1, Z[i]]); for (let i = nz; i >= 0; i--) ring.push([-1, Z[i]]);
  for (let p = 0; p < 7; p++) { const start = m.pos.length / 3; ring.forEach(([s, z]) => { for (const q of [p, p + 1]) { const e = 0.003, w = deckHalf(z), sl = Math.abs(z) > half - 1e-4 ? 0 : (deckHalf(z + e) - deckHalf(z - e)) / (2 * e), n = Math.abs(z) > half - 0.004 ? [0, 0, Math.sign(z)] : (l => [s / l, 0, -sl / l])(Math.hypot(1, sl)); put(m, [s * w, deckTop(z, w) - D.thick * q / 7, z], n, [(p + 0.5) * 73 / 512, 4 / 1024], [1, 1, 1], 0.95); } });
    for (let i = 0; i + 1 < ring.length; i++) { const a = start + i * 2; m.index.push(a, a + 2, a + 1, a + 1, a + 2, a + 3); } }
  return finish(m);
}
/** A round thing along the x axis: list of [x, radius]. */
function spin(m, c, prof, col, bone, sides = 18, shade = 1) {
  const start = m.pos.length / 3, n = prof.length;
  prof.forEach(([x, r, own], i) => { const a = prof[Math.max(0, i - 1)], b = prof[Math.min(n - 1, i + 1)], dx = b[0] - a[0], dr = b[1] - a[1], l = Math.hypot(dx, dr) || 1; for (let k = 0; k <= sides; k++) { const t = k / sides * TAU; put(m, [c[0] + x, c[1] + Math.cos(t) * r, c[2] + Math.sin(t) * r], [-dr / l, Math.cos(t) * dx / l, Math.sin(t) * dx / l], [k / sides, i / n], own || col, shade, bone); } });
  for (let i = 0; i + 1 < n; i++) for (let k = 0; k < sides; k++) { const a = start + i * (sides + 1) + k, b = a + sides + 1; m.index.push(a, a + 1, b, a + 1, b + 1, b); }
}
function block(m, c, h, col, tilt = 0, shade = 1) {
  const ct = Math.cos(tilt), st = Math.sin(tilt), R = v => [v[0], v[1] * ct - v[2] * st, v[1] * st + v[2] * ct];
  for (let a = 0; a < 3; a++) for (const s of [1, -1]) { const u = (a + 1) % 3, w = (a + 2) % 3, n = [0, 0, 0]; n[a] = s; const id = [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([p, q]) => { const v = [0, 0, 0]; v[a] = s * h[a]; v[u] = p * h[u]; v[w] = q * h[w]; const r = R(v); return put(m, [c[0] + r[0], c[1] + r[1], c[2] + r[2]], R(n), [0, 0], col, shade); }); s > 0 ? m.index.push(id[0], id[1], id[2], id[0], id[2], id[3]) : m.index.push(id[0], id[2], id[1], id[0], id[3], id[2]); }
}
export function trucks() {
  const m = sheet(), steel = [.78, .79, .80], dark = [.30, .31, .33];
  for (const s of [1, -1]) { const z = s * D.axle, under = D.top - D.thick;
    block(m, [0, under - 0.004, z - s * 0.004], [0.027, 0.004, 0.040], steel, 0, .6);
    block(m, [0, under - 0.019, z - s * 0.012], [0.011, 0.015, 0.012], steel, s * 0.5, .6); block(m, [0, 0.050, z + s * 0.004], [0.017, 0.012, 0.011], steel, s * 0.35, .7);
    spin(m, [0, D.wheel + 0.004, z], [[-0.066, 0.0085], [-0.060, 0.0100], [-0.030, 0.0125], [0, 0.0150], [0.030, 0.0125], [0.060, 0.0100], [0.066, 0.0085]], steel, 0, 12, .8); spin(m, [0, D.wheel, z], [[-0.104, 0.0001], [-0.104, 0.0040], [0.104, 0.0040], [0.104, 0.0001]], dark, 0, 8);
    for (const x of [-0.021, 0.021]) for (const dz of [-0.027, 0.027]) block(m, [x, D.top + 0.0010, z + dz], [0.0036, 0.0008, 0.0036], x > 0 && dz * s > 0 ? [.35, .8, .62] : [.62, .63, .65]);
  } return finish(m);
}
export function wheels() {
  const m = sheet(); let b = 1;
  for (const s of [1, -1]) for (const x of [1, -1]) { const c = [x * 0.082, D.wheel, s * D.axle], R = D.wheel, w = [.93, .90, .82], core = [.40, .83, .66];
    spin(m, c, [[-0.0155, 0.0001, [.7, .7, .72]], [-0.0155, 0.0105, [.7, .7, .72]], [-0.0158, 0.0112, core], [-0.0160, 0.0185, core], [-0.0162, 0.0192], [-0.0160, 0.0225], [-0.0125, 0.0262], [-0.0085, R], [0.0085, R], [0.0125, 0.0262], [0.0160, 0.0225], [0.0162, 0.0192], [0.0160, 0.0185, core], [0.0158, 0.0112, core], [0.0155, 0.0105, [.7, .7, .72]], [0.0155, 0.0001, [.7, .7, .72]]], w, b++, 20); }
  return finish(m);
}
export function createBoard(E, design = 'dozy') {
  const map = E.texture(deckArt(design), { srgb: true, mip: true, aniso: 4 }), bones = new Float32Array(16 * 5);
  const add = (shape, mat) => E.add(E.mesh(shape), E.material(mat), { bones, moves: true });
  return { bones, nodes: [add(deck(), { map, rough: .82, specular: .035, vertexColor: true }), add(trucks(), { rough: .32, metal: .9, vertexColor: true }), add(wheels(), { rough: .42, specular: .05, vertexColor: true })] };
}
