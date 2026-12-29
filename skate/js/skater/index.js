// The skater and his board: loads the model made by tools/skater and moves it to a pose.
import { mat4, quat, rng } from '../core/math.js';
import { REST, COUNT } from '../core/rig.js';
import { createBoard, DECK } from './board.js';

// His skin was filmed in bright sun; this takes that light back out, so that the sun here does not count twice.
const DEPTH = [0.86, 0.82, 0.78];

const picture = url => new Promise((ok, no) => { const i = new Image(); i.onload = () => ok(i); i.onerror = () => no(new Error('Missing picture ' + url)); i.src = url; });

/** A coarse copy of all the parts as one mesh: his shadow needs far fewer triangles than he does. Points in the same small cube become one. */
function coarse(parts, cell = 0.017) {
  const out = { pos: [], nor: [], joints: [], weights: [], index: [] };
  for (const m of parts) {
    const seen = new Map(), to = new Int32Array(m.pos.length / 3);
    for (let i = 0; i < to.length; i++) { const k = [0, 1, 2].map(a => Math.round(m.pos[i * 3 + a] / cell)).join(); let v = seen.get(k); if (v === undefined) { v = out.pos.length / 3; seen.set(k, v); for (let a = 0; a < 3; a++) { out.pos.push(m.pos[i * 3 + a]); out.nor.push(m.nor[i * 3 + a]); } for (let a = 0; a < 4; a++) { out.joints.push(m.joints[i * 4 + a]); out.weights.push(m.weights[i * 4 + a]); } } to[i] = v; }
    for (let t = 0; t < m.index.length; t += 3) { const a = to[m.index[t]], b = to[m.index[t + 1]], c = to[m.index[t + 2]]; if (a !== b && b !== c && a !== c) out.index.push(a, b, c); }
  }
  return { pos: new Float32Array(out.pos), nor: new Float32Array(out.nor), joints: new Uint8Array(out.joints), weights: new Uint8Array(out.weights), index: new Uint32Array(out.index) };
}

/** Fetches everything first; `onProgress` gets 0..1. */
export async function loadSkater(base = 'assets/', onProgress = () => {}) {
  let done = 0; const step = p => p.then(v => { onProgress(++done / 5); return v; });
  const bin = fetch(base + 'skater.bin').then(r => { if (!r.ok) throw new Error('Missing skater.bin'); return r.arrayBuffer(); });
  const [data, skin, hair, tee, denim] = await Promise.all([bin, picture(base + 'skater-skin.jpg'), picture(base + 'skater-hair.webp'), picture(base + 'skater-tee.jpg'), picture(base + 'skater-denim.jpg')].map(step));
  return { data, skin, hair, tee, denim };
}

export function createSkater(E, got) {
  const { data } = got, size = new Uint32Array(data, 0, 1)[0], info = JSON.parse(new TextDecoder().decode(new Uint8Array(data, 4, size))), at = 4 + size;
  const pic = (i, o = {}) => E.texture(i, { srgb: true, mip: true, aniso: 4, ...o });
  const skin = pic(got.skin), looks = {
    skin: { kind: 'skin', map: skin, color: DEPTH }, lid1: { kind: 'skin', map: skin, color: DEPTH }, lid2: { kind: 'skin', map: skin, color: DEPTH }, smile: { kind: 'skin', map: skin, color: DEPTH }, arm: { kind: 'skin', color: DEPTH },
    hair: { kind: 'hair', map: pic(got.hair), alphaTest: 0.42, rough: 0.8, sheen: 0.22, scatter: 0.35, color: [0.62, 0.62, 0.66] },
    tee: { map: pic(got.tee), color: [0.74, 0.76, 0.84], rough: 0.95, specular: 0.025, sheen: 0.04, doubleSided: true }, denim: { map: pic(got.denim, { repeat: true }), rough: 0.9, sheen: 0.1, doubleSided: true },
    shoe: { rough: 0.78 }, phones: { rough: 0.38, specular: 0.05 }, silver: { rough: 0.22, metal: 1 }, gold: { rough: 0.2, metal: 1 },
  };
  const bones = new Float32Array(16 * COUNT), nodes = {}, solid = [];
  for (const p of info.parts) {
    const F = (o, n, T = Float32Array) => new T(data, at + o, n), n = p.count;
    const raw = { pos: F(p.pos, n * 3), nor: F(p.nor, n * 3), uv: F(p.uv, n * 2), color: F(p.color, n * 4, Uint8Array), joints: F(p.joints, n * 4, Uint8Array), weights: F(p.weights, n * 4, Uint8Array), index: F(p.index, p.triangles * 3, Uint32Array) }, mesh = E.mesh(raw), casts = !/lid|silver|gold|hair|smile[123]/.test(p.material); if (casts) solid.push(raw);
    nodes[p.material] = E.add(mesh, E.material({ vertexColor: true, ...looks[p.material.replace(/smile\d/, 'smile')] }), { bones, moves: true, castShadow: false });
  }
  nodes.shadow = E.add(E.mesh(coarse(solid)), E.material({ doubleSided: true }), { bones, moves: true, shadowOnly: true });
  const smiles = [0, 1, 2, 3].map(i => nodes['smile' + i]).filter(Boolean); let grin = 0; const mouth = () => smiles.forEach((n, i) => { n.visible = i === grin; });
  nodes.lid1.visible = nodes.lid2.visible = false; mouth();
  const board = createBoard(E), chance = rng(5); let blink = 2, wheel = 0;

  return {
    nodes, board, bones,
    /** roll: how far the wheels have turned, in metres. shut: 0..1 closes the eyes (falls). */
    setPose(pose, dt = 0, roll = 0, shut = 0) {
      const v = new Float32Array(16);
      for (let i = 0; i < COUNT; i++) { const q = pose.q[i], r = quat.rot(q, REST[i]), p = pose.p[i]; mat4.trs([p[0] - r[0], p[1] - r[1], p[2] - r[2]], q, 1, v); bones.set(v, i * 16); }
      const B = pose.board; mat4.trs(B.p, B.q, 1, v); board.bones.set(v, 0); wheel = (wheel + roll / DECK.wheel) % (Math.PI * 2);
      let k = 1; for (const s of [1, -1]) for (let e = 0; e < 2; e++) { const q = quat.mul(B.q, quat.x(wheel)), c = [0, DECK.wheel, s * DECK.axle], a = quat.rot(B.q, c), b = quat.rot(q, c); mat4.trs([B.p[0] + a[0] - b[0], B.p[1] + a[1] - b[1], B.p[2] + a[2] - b[2]], q, 1, v); board.bones.set(v, 16 * k++); }
      blink -= dt; if (blink < -0.17) blink = 1.6 + chance() * 3.6;
      const c = shut > 0.6 ? 2 : shut > 0.3 ? 1 : blink > 0 ? 0 : blink > -0.045 ? 1 : blink > -0.115 ? 2 : 1;
      nodes.lid1.visible = c === 1; nodes.lid2.visible = c === 2;
    },
    show(on) { for (const n of Object.values(nodes)) n.visible = on; for (const n of board.nodes) n.visible = on; if (on) { nodes.lid1.visible = nodes.lid2.visible = false; mouth(); } },
    /** 0: his usual face, 1: a full smile. */
    smile(k) { const g = Math.min(smiles.length - 1, Math.round(k * 3)); if (g !== grin) { grin = Math.max(0, g); mouth(); } },
  };
}
