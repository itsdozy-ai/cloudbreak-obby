// The skatepark. buildPark() gives everything the other parts need: what to draw, what to roll
// on, what to grind, where to start. See CONTRACT.md. Runs in Node too: textures are functions
// that are only called when the engine wants them.
import { layout, EDGE } from './layout.js';
import { Vis } from './vis.js';
import { marks, poolEdge } from './marks.js';
import { steelwork, frames, yard, plants, town } from './decor.js';
import { skin } from './skin.js';
import * as T from './textures.js';
import { SHADE, FITS } from './shade.js';
export { parkMap } from './map.js';

/** Things you can bump into but that are drawn another way (or not at all). */
const HIDDEN = new Set(['frame', 'fence', 'post']);

/** The baked shade: one letter pair... one byte per skin point, or null if it was made for another park. */
function shade(count) { if (FITS !== count) { console.warn('[park] shade was baked for another park; run tools/park-bake.mjs'); return null; } const s = atob(SHADE), out = new Uint8Array(count); for (let i = 0; i < count; i++) out[i] = s.charCodeAt(i); return out; }

export const MATERIALS = {
  concrete: { map: T.concrete, normalMap: T.concreteBumps, normalScale: 0.5, uvScale: [0.25, 0.25], rough: 0.74, specular: 0.04, macro: 0.10, macroScale: 0.045 },
  granite: { map: T.granite, uvScale: [1, 1], rough: 0.34, specular: 0.045, macro: 0.08, macroScale: 0.2 },
  asphalt: { map: T.asphalt, uvScale: [0.5, 0.5], rough: 0.86, macro: 0.16, macroScale: 0.08 },
  skatelite: { map: T.skatelite, uvScale: [0.41, 0.41], rough: 0.46, specular: 0.045, macro: 0.12, macroScale: 0.12 },
  wood: { map: T.wood, uvScale: [1, 1], rough: 0.74, macro: 0.12, macroScale: 0.3 },
  steel: { rough: 0.32, metal: 1 },
  post: { rough: 0.45, metal: 0.8, thin: 0.028 },
  tile: { map: T.tile, rough: 0.16, specular: 0.06 },
  grass: { map: T.grass, uvScale: [0.5, 0.5], rough: 0.95, macro: 0.22, macroScale: 0.06 },
  lawn: { map: T.grass, uvScale: [0.22, 0.22], rough: 0.95, macro: 0.35, macroScale: 0.02 },
  path: { map: T.concrete, uvScale: [0.25, 0.25], rough: 0.85, macro: 0.12 },
  road: { map: T.asphalt, uvScale: [0.4, 0.4], rough: 0.9, macro: 0.14 },
  marks: { map: T.marks, transparent: true, rough: 1, specular: 0, reflect: 0 },
  art: { map: T.muralArt, transparent: true, rough: 1, specular: 0, reflect: 0 },
  dozy: { map: T.muralDozy, rough: 0.6 },
  fence: { map: T.fence, transparent: true, doubleSided: true, rough: 0.9, specular: 0, reflect: 0.3 },
  cloth: { rough: 0.9, doubleSided: true, sheen: 0.3 },
  paint: { rough: 0.5 },
  town: { rough: 0.85 },
  tower: { map: T.windows, rough: 0.6 },
  hills: { rough: 1 },
  glow: { rough: 1, emissive: [1, 0.8, 0.6], emissiveStrength: 1.5 },
  bark: { rough: 0.95 },
  leaves: { kind: 'foliage', map: T.leaves, alphaTest: 0.45, vary: 0.25, subsurface: [1, 0.72, 0.30], scatter: 0.9, wind: 0.05, windHeight: 6, flutter: 0.012 },
};
/** Late afternoon light that suits the way the park is turned: the big painting and the ramps get the sun. */
export const LIGHT = { sun: { dir: [-0.62, 0.40, -0.52], color: [1, 0.85, 0.65], intensity: 4.9 } };

/** The trees in the planters stand on top of the riding surface, so their trunks are added to the solid afterwards. */
export function withTrunks(solid, list) {
  const pos = [], nor = [], index = [], at = solid.pos.length / 3, post = solid.mats.indexOf('post');
  for (const [x, y, z] of list) for (let i = 0; i < 6; i++) {
    const k = at + pos.length / 3, a = i * Math.PI / 3, b = a + Math.PI / 3; for (const [t, h] of [[a, -0.1], [b, -0.1], [b, 2.3], [a, 2.3]]) { pos.push(x + 0.15 * Math.cos(t), y + h, z + 0.15 * Math.sin(t)); nor.push(Math.cos(t), 0, Math.sin(t)); }
    index.push(k, k + 2, k + 1, k, k + 3, k + 2);
  }
  const join = (A, b) => { const o = new A.constructor(A.length + b.length); o.set(A); o.set(b, A.length); return o; };
  return { pos: join(solid.pos, pos), nor: join(solid.nor, nor), index: join(solid.index, index), mat: join(solid.mat, new Array(index.length / 3).fill(post)), mats: solid.mats };
}

/** The skateable surfaces are drawn with the very same triangles that the wheels roll on. ao: how much sky each point sees. */
export function surfaces(V, M, S, ao) {
  const nt = M.tm.length, parts = new Map();
  for (let t = 0; t < nt; t++) {
    const mat = M.mats[M.tm[t]]; if (HIDDEN.has(mat)) continue; const a = M.vp[M.T[t * 3]] * 3, b = M.vp[M.T[t * 3 + 1]] * 3, c = M.vp[M.T[t * 3 + 2]] * 3, p = V.part(mat, (M.P[a] + M.P[b] + M.P[c]) / 3, (M.P[a + 2] + M.P[b + 2] + M.P[c + 2]) / 3); let map = parts.get(p); if (!map) parts.set(p, map = new Map());
    for (let k = 0; k < 3; k++) {
      const v = M.T[t * 3 + k]; let i = map.get(v);
      if (i === undefined) { const q = M.vp[v] * 3, s = S.of[v]; i = p.pos.length / 3; map.set(v, i); p.pos.push(M.P[q], M.P[q + 1], M.P[q + 2]); p.nor.push(M.vn[v * 3], M.vn[v * 3 + 1], M.vn[v * 3 + 2]); p.uv.push(M.vuv[v * 2], M.vuv[v * 2 + 1]); for (let j = 0; j < 3; j++) p.color.push(Math.min(255, Math.max(0, M.vc[v * 3 + j] * 255 | 0))); p.color.push(ao ? ao[s] : 255); }
      p.index.push(i);
    }
  }
}

export function buildPark() {
  const { K, zones, spawns, info } = layout(), { M } = K, S = skin(M), V = new Vis(), ao = shade(S.pos.length / 3);
  surfaces(V, M, S, ao);
  poolEdge(V, info); marks(V, K, info); steelwork(V, K, info); frames(V, info); yard(V, K, info, EDGE); town(V, EDGE);
  const chunks = V.chunks(), flat = new Set(['marks', 'art', 'dozy', 'lawn', 'path', 'road', 'hills', 'tower', 'grass', 'fence']); for (const c of chunks) c.castShadow = !flat.has(c.material);
  return {
    chunks, instances: plants(info, EDGE), materials: MATERIALS, light: LIGHT,
    solid: withTrunks({ pos: S.pos, nor: S.nor, index: S.index, mat: S.mat, mats: S.mats }, info.planters),
    edges: K.edges, posts: K.posts, spawns, zones, bounds: [...EDGE], info,
  };
}
