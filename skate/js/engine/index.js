// The graphics engine: takes meshes, materials and a camera, and draws a sunny concrete park.
// Everything needed to draw is kept in plain memory as well; things on the graphics chip are made when
// first used and made again after the browser has thrown them away (each has the number `gen` it was made in).
import { v3, mat4 } from '../core/math.js';
import { fbm2, curls } from './noise.js';
import { computeNormals, tube } from './shapes.js';
import { SKY, bakeSky, toLinear } from './sky.js';
import { STEPS, createGovernor } from './quality.js';
import { createParticles } from './particles.js';
import { uploadTexture } from './textures.js';
import { startProgram, finishProgram, colorTarget, sceneTarget, chooseFormat, UNITS } from './gl.js';
import * as S from './shaders.js';

const FIXED = { low: { scale: 0.7, shadow: 1024, samples: 2, ratio: 1.5 }, mid: { scale: 0.85, shadow: 1536, samples: 4, ratio: 2 }, high: { scale: 1, shadow: 2048, samples: 4, ratio: 2 } };
const MOST_PIXELS = 3.7e6; // more than this is not worth its memory
const FRAME_SIZE = 188;    // numbers in the shared block, see FRAME in shaders.js
const ID = mat4.id();

export function createEngine(canvas, { quality = 'auto' } = {}) {
  const gl = canvas.getContext('webgl2', { antialias: false, alpha: false, depth: false, stencil: false, powerPreference: 'high-performance', desynchronized: false });
  if (!gl) throw new Error('This browser has no WebGL2.');

  let gen = 0, lost = false, ext = {}, fmt = null, frameNo = 0, nextId = 1;
  const programs = new Map(), nodes = [], bonesSeen = new Map();
  const E = { gl, canvas, quality, errors: [], onError: null, onLost: null, onRestored: null, stats: { calls: 0, tris: 0, shadowCalls: 0, shadowTris: 0, scale: 1, shadow: 0, ms: 0, frame: 16.7, width: 0, height: 0, samples: 0, hdr: true, programs: 0 } };
  const report = e => { E.errors.push(e); console.error('[engine]', e.message); if (E.onError) E.onError(e); };

  // ---- what the world looks like ---------------------------------------------------------------------
  const world = {
    sun: v3.norm([0.66, 0.40, 0.46]), sunLight: toLinear([1, 0.85, 0.65]).map(v => v * 4.9), shadow: 0.97,
    sky: { ...SKY }, disc: 34,
    fog: { density: 0.0042, start: 14, fall: 0.10, most: 0.85 },
    look: { exposure: 0.95, contrast: 1.46, shoulder: 0.96, saturation: 1.06, vignette: 0.32, bloom: 0.16, white: 10, shadows: [0.985, 1.0, 1.03], lights: [1.02, 1.0, 0.965] },
    shade: { near: 2.6, mid: 15, far: 62 }, wind: 1, dirty: true, sh: null, levels: null,
  };
  /** dir: towards the sun. color sRGB. intensity: brightness on a surface facing it. */
  E.sun = ({ dir, color, intensity, shadow } = {}) => {
    if (dir) world.sun = v3.norm(dir);
    if (color || intensity) { const c = color ? toLinear(color) : (m => world.sunLight.map(v => v / m))(Math.max(...world.sunLight)); world.sunLight = c.map(v => v * (intensity ?? Math.max(...world.sunLight) / Math.max(...c))); }
    if (shadow !== undefined) world.shadow = shadow;
    world.dirty = true; far.key = '';
  };
  /** Any of the values in SKY (sky.js); colours there are linear light. disc: brightness of the sun itself. */
  E.sky = (o = {}) => { const { disc, ...rest } = o; Object.assign(world.sky, rest); if (disc !== undefined) world.disc = disc; world.dirty = true; };
  E.fog = (o = {}) => Object.assign(world.fog, o);
  E.look = (o = {}) => Object.assign(world.look, o);
  E.shadows = (o = {}) => { Object.assign(world.shade, o); far.key = ''; };
  E.wind = v => { world.wind = v; };

  // ---- pictures, materials, meshes ---------------------------------------------------------------------
  const sourceTextures = new WeakMap();
  E.texture = (source, o = {}) => {
    if (!source) throw new Error('E.texture: no picture given');
    const t = { isTexture: true, source, ...o, gen: -1, id: null, w: 0, h: 0 };
    t.update = src => { if (src) t.source = src; if (t.id && t.gen === gen) gl.deleteTexture(t.id); t.id = null; t.gen = -1; };
    t.free = () => t.update();
    return t;
  };
  const asTexture = (src, srgb, more) => {
    if (!src) return null;
    if (src.isTexture) { if (src.srgb === undefined) src.srgb = srgb; return src; }
    let t = sourceTextures.get(src); if (!t) sourceTextures.set(src, t = E.texture(src, { srgb, ...more })); return t;
  };
  const texId = t => {
    if (t.gen !== gen) { try { t.id = uploadTexture(gl, t, ext); } catch (e) { report(e); t.id = grey(); } t.gen = gen; bound.fill(null); }
    return t.id;
  };
  let greyId = null, greyGen = -1;
  const grey = () => { if (greyGen !== gen) { greyId = uploadTexture(gl, { source: { w: 1, h: 1, data: new Uint8Array([128, 128, 128, 255]) }, srgb: false }, ext); greyGen = gen; } return greyId; };
  let curlTex = null;
  const defaultCurls = () => curlTex || (curlTex = E.texture(() => curls(512), { srgb: false, aniso: 4 }));

  const KINDS = { std: '', skin: 'SKINLIT', hair: 'HAIRLIT', foliage: 'LEAF', sky: '' };
  /** Everything a material can be told. Which of them matter depends on `kind`. */
  const base = {
    kind: 'std', color: [1, 1, 1], opacity: 1, map: null, normalMap: null, normalScale: 1, orm: null,
    emissive: [0, 0, 0], emissiveStrength: 1, emissiveMap: null,
    rough: 0.8, metal: 0, specular: 0.04, sheen: 0, reflect: 1,
    uvScale: [1, 1], uvOffset: [0, 0], alphaTest: 0, transparent: false, depthWrite: null, doubleSided: false, vertexColor: true,
    macro: 0, macroScale: 0.05, vary: 0, thin: 0, contact: true, farAverage: true,
    subsurface: null, scatter: 1, wind: 0, windHeight: 1, flutter: 0,
    shells: 0, length: 0.012, droop: 0.15, shellFrom: 0,
  };
  const perKind = {
    skin: { rough: 0.52, specular: 0.028, subsurface: [1, 0.60, 0.44] },
    hair: { rough: 0.6, sheen: 1, subsurface: [1, 0.72, 0.48], doubleSided: true },
    foliage: { rough: 0.62, scatter: 0.8, subsurface: [0.95, 1, 0.45], doubleSided: true, wind: 0.03, flutter: 0.004 },
  };
  E.material = (o = {}) => {
    const kind = o.kind || 'std'; if (!(kind in KINDS)) throw new Error(`E.material: unknown kind "${kind}"`);
    for (const k in o) if (!(k in base) && k !== 'name') console.warn(`[engine] material option "${k}" is not known`);
    const m = { ...base, ...perKind[kind], ...o, kind, id: nextId++ };
    m.set = more => { // numbers and colours may change at any time; pictures and switches rebuild the shader choice
      Object.assign(m, more);
      m.tex = [[UNITS.t_map, asTexture(m.map, true, m.alphaTest && !m.transparent ? { cutout: m.alphaTest } : {})], [UNITS.t_nor, asTexture(m.normalMap, false)], [UNITS.t_orm, asTexture(m.orm, false)], [UNITS.t_glow, asTexture(m.emissiveMap, true)]].filter(t => t[1]);
      if (m.shells) { m.tex = m.tex.filter(t => t[0]); m.tex.push([UNITS.t_map, m.map ? asTexture(m.map, false) : defaultCurls()]); }
      const cut = !!m.alphaTest && !!m.map && !m.shells;
      m.cutout = cut || !!m.shells || (!!m.thin && !m.transparent);
      m.defs = [KINDS[kind], (m.map || m.shells) && 'MAP', m.normalMap && !m.shells && 'NMAP', m.orm && 'ORM', m.emissiveMap && 'EMAP', m.cutout && !m.thin && !m.shells && 'CUT', m.transparent && 'BLEND', m.thin && 'THIN', m.shells && 'SHELL',
        m.doubleSided && (kind === 'std' || kind === 'skin') && 'FLIP', m.macro && 'MACRO', m.vary && 'VARY', (m.wind || m.flutter) && 'WIND'].filter(Boolean);
      if (cut && m.thin) m.defs.push('CUT');
      m.shadowDefs = [cut && 'CUT', m.shells && 'SHELL', (m.wind || m.flutter) && 'WIND'].filter(Boolean);
      const c = toLinear(m.color), g = toLinear(m.emissive), s = m.subsurface ? toLinear(m.subsurface) : [0, 0, 0];
      m.u = {
        u_color: [...c, m.opacity], u_surf: [m.rough, m.metal, m.normalScale, m.specular], u_glowC: [...g.map(v => v * m.emissiveStrength), m.alphaTest || 0.5],
        u_soft: [...s, m.scatter], u_more: [m.sheen, m.macro, m.macroScale, m.reflect], u_uvScale: [m.uvScale[0], m.uvScale[1] ?? m.uvScale[0], ...m.uvOffset],
        u_shell: [m.length, m.shells, m.droop, m.shellFrom], u_sway: [m.wind, m.windHeight, m.flutter, 0],
      };
      return m;
    };
    return m.set({});
  };

  const toBytes = (src, n) => { // colours and weights as bytes
    if (src instanceof Uint8Array || src instanceof Uint8ClampedArray) return src;
    const o = new Uint8Array(n * 4); for (let i = 0; i < o.length; i++) o[i] = Math.round(Math.max(0, Math.min(1, src[i])) * 255); return o;
  };
  E.mesh = d => {
    if (!d || !d.pos || !d.index) throw new Error('E.mesh needs pos and index');
    const n = d.pos.length / 3, m = { isMesh: true, id: nextId++, gen: -1, count: d.index.length, tris: d.index.length / 3, skinned: !!(d.joints && d.weights), n };
    for (const [k, w] of [['nor', 3], ['uv', 2], ['color', 4], ['joints', 4], ['weights', 4]]) if (d[k] && d[k].length !== n * w) throw new Error(`E.mesh: ${k} has ${d[k].length} numbers, expected ${n * w}`);
    let top = 0; for (let i = 0; i < d.index.length; i++) if (d.index[i] > top) top = d.index[i];
    if (top >= n) throw new Error(`E.mesh: index points at corner ${top} of ${n}`);
    m.index = n > 65535 ? Uint32Array.from(d.index) : Uint16Array.from(d.index);
    const stride = m.stride = m.skinned ? 24 : 16, buf = new ArrayBuffer(n * stride), f = new Float32Array(buf), u = new Uint32Array(buf), b = new Uint8Array(buf), q = stride / 4;
    m.rest = b;
    const color = d.color && toBytes(d.color, n);
    for (let i = 0; i < n; i++) {
      if (d.uv) { f[i * q + 1] = d.uv[i * 2]; f[i * q + 2] = d.uv[i * 2 + 1]; }
      for (let k = 0; k < 4; k++) b[i * stride + 12 + k] = color ? color[i * 4 + k] : 255;
      if (m.skinned) {
        let w = [0, 1, 2, 3].map(k => d.weights[i * 4 + k]), sum = w[0] + w[1] + w[2] + w[3] || 1, left = 255, big = 0; // bytes that add up to exactly 255
        w = w.map(v => Math.round(v / sum * 255)); for (let k = 0; k < 4; k++) { left -= w[k]; if (w[k] > w[big]) big = k; } w[big] += left;
        for (let k = 0; k < 4; k++) { b[i * stride + 16 + k] = d.joints[i * 4 + k]; b[i * stride + 20 + k] = w[k]; }
      }
    }
    const put = (pos, nor) => {
      m.pos = pos; const c = v => Math.round(Math.max(-1, Math.min(1, v)) * 511) & 1023;
      for (let i = 0; i < n; i++) u[i * q] = c(nor[i * 3]) | c(nor[i * 3 + 1]) << 10 | c(nor[i * 3 + 2]) << 20;
      const lo = m.lo = [1e9, 1e9, 1e9], hi = m.hi = [-1e9, -1e9, -1e9];
      for (let i = 0; i < n * 3; i++) { const k = i % 3, v = pos[i]; if (v < lo[k]) lo[k] = v; if (v > hi[k]) hi[k] = v; }
      if (m.skinned) { // a box for what each bone moves, so a moving body is still cut away correctly
        m.boxes = new Map();
        for (let i = 0; i < n; i++) for (let k = 0; k < 4; k++) if (b[i * stride + 20 + k] > 12) {
          const j = b[i * stride + 16 + k]; let x = m.boxes.get(j); if (!x) m.boxes.set(j, x = [1e9, 1e9, 1e9, -1e9, -1e9, -1e9]);
          for (let a = 0; a < 3; a++) { const v = pos[i * 3 + a]; if (v < x[a]) x[a] = v; if (v > x[a + 3]) x[a + 3] = v; }
        }
        m.boxes = [...m.boxes];
      }
    };
    put(Float32Array.from(d.pos), d.nor || computeNormals({ pos: d.pos, index: d.index }).nor);
    /** New places (and normals) for the same corners, for things that bend without bones. */
    m.update = ({ pos, nor }) => {
      put(pos, nor || computeNormals({ pos, index: m.index }).nor); m.version = (m.version || 0) + 1;
      if (m.gen === gen) { gl.bindVertexArray(null); gl.bindBuffer(gl.ARRAY_BUFFER, m.vPos); gl.bufferData(gl.ARRAY_BUFFER, m.pos, gl.DYNAMIC_DRAW); gl.bindBuffer(gl.ARRAY_BUFFER, m.vRest); gl.bufferData(gl.ARRAY_BUFFER, m.rest, gl.DYNAMIC_DRAW); }
    };
    m.free = () => { if (m.gen === gen) { gl.deleteBuffer(m.vPos); gl.deleteBuffer(m.vRest); gl.deleteBuffer(m.vIndex); if (m.vao) gl.deleteVertexArray(m.vao); } m.gen = -1; m.vao = null; };
    return m;
  };
  const meshBuffers = m => {
    const make = (target, data) => { const b = gl.createBuffer(); gl.bindBuffer(target, b); gl.bufferData(target, data, gl.STATIC_DRAW); return b; };
    gl.bindVertexArray(null); m.vPos = make(gl.ARRAY_BUFFER, m.pos); m.vRest = make(gl.ARRAY_BUFFER, m.rest); m.vIndex = make(gl.ELEMENT_ARRAY_BUFFER, m.index); m.vao = null; m.gen = gen;
  };
  const makeVao = (m, inst) => {
    const vao = gl.createVertexArray(), s = m.stride; gl.bindVertexArray(vao);
    const at = (loc, n, type, norm, off, whole) => { gl.enableVertexAttribArray(loc); whole ? gl.vertexAttribIPointer(loc, n, type, s, off) : gl.vertexAttribPointer(loc, n, type, norm, s, off); };
    gl.bindBuffer(gl.ARRAY_BUFFER, m.vPos); gl.enableVertexAttribArray(0); gl.vertexAttribPointer(0, 3, gl.FLOAT, false, 0, 0);
    gl.bindBuffer(gl.ARRAY_BUFFER, m.vRest); at(1, 4, gl.INT_2_10_10_10_REV, true, 0); at(2, 2, gl.FLOAT, false, 4); at(3, 4, gl.UNSIGNED_BYTE, true, 12);
    if (m.skinned) { at(4, 4, gl.UNSIGNED_BYTE, false, 16, true); at(5, 4, gl.UNSIGNED_BYTE, true, 20); }
    if (inst) { gl.bindBuffer(gl.ARRAY_BUFFER, inst); for (let i = 0; i < 4; i++) { gl.enableVertexAttribArray(6 + i); gl.vertexAttribPointer(6 + i, 4, gl.FLOAT, false, 64, i * 16); gl.vertexAttribDivisor(6 + i, 1); } }
    gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, m.vIndex); gl.bindVertexArray(null); return vao;
  };

  // ---- nodes -------------------------------------------------------------------------------------------
  const boxThrough = (m, lo, hi, out) => { // the upright box round a turned box, added to out
    for (let r = 0; r < 3; r++) {
      let a = m[12 + r], b = a;
      for (let c = 0; c < 3; c++) { const x = m[c * 4 + r] * lo[c], y = m[c * 4 + r] * hi[c]; if (x < y) { a += x; b += y; } else { a += y; b += x; } }
      if (a < out[r]) out[r] = a; if (b > out[r + 3]) out[r + 3] = b;
    }
  };
  E.add = (mesh, material, o = {}) => {
    if (!mesh || !mesh.isMesh) mesh = E.mesh(mesh);
    const node = { id: nextId++, mesh, material, matrix: o.matrix || mat4.id(), visible: true, bones: o.bones || null, tint: o.tint || null, castShadow: o.castShadow !== false, shadowOnly: !!o.shadowOnly, receiveShadow: o.receiveShadow !== false, order: o.order || 0, name: o.name || '',
      box: new Float32Array(6), last: new Float32Array(16).fill(NaN), moves: !!o.moves, seen: 0, inst: null, count: 0, gen: -1, vao: null, dist: 0 };
    /** Changes the copies: a Float32Array of 16 numbers each, and how many of them to show. */
    node.setInstances = (list, count = list.length / 16) => {
      node.count = count; node.last.fill(NaN); far.key = '';
      if (node.gen === gen && node.inst && node.inst.length === list.length) { gl.bindBuffer(gl.ARRAY_BUFFER, node.vInst); gl.bufferData(gl.ARRAY_BUFFER, list, gl.DYNAMIC_DRAW); } else dropNode(node);
      node.inst = list;
      const b = node.local = [1e9, 1e9, 1e9, -1e9, -1e9, -1e9]; for (let i = 0; i < count; i++) boxThrough(list.subarray(i * 16, i * 16 + 16), mesh.lo, mesh.hi, b);
    };
    node.remove = () => { const i = nodes.indexOf(node); if (i >= 0) nodes.splice(i, 1); dropNode(node); };
    if (o.instances) node.setInstances(o.instances);
    nodes.push(node); return node;
  };
  const dropNode = n => { if (n.gen === gen) { if (n.vao) gl.deleteVertexArray(n.vao); if (n.vInst) gl.deleteBuffer(n.vInst); } n.vao = n.vInst = null; n.gen = -1; };
  const place = n => { // the box a node fills in the world, only worked out when it moved
    const m = n.matrix, l = n.last, b = n.box; let same = l[0] === l[0];
    for (let i = 0; i < 16; i++) if (m[i] !== l[i]) { if (same && n.seen) n.moves = true; same = false; l[i] = m[i]; }
    if (same && !n.bones && n.version === n.mesh.version) return;
    n.version = n.mesh.version; n.seen++;
    b[0] = b[1] = b[2] = 1e9; b[3] = b[4] = b[5] = -1e9;
    if (n.bones && n.mesh.skinned) { const t = boneBox; t.fill(1e9, 0, 3); t.fill(-1e9, 3); for (const [j, x] of n.mesh.boxes) if (j * 16 + 16 <= n.bones.length) boxThrough(n.bones.subarray(j * 16, j * 16 + 16), x, [x[3], x[4], x[5]], t); boxThrough(m, t, [t[3], t[4], t[5]], b); }
    else if (n.inst) boxThrough(m, n.local, n.local.slice(3), b); else boxThrough(m, n.mesh.lo, n.mesh.hi, b);
    const g = (n.material.shells ? n.material.length : 0) + (n.material.wind || 0) * 2 + n.material.flutter * 2; for (let i = 0; i < 3; i++) { b[i] -= g; b[i + 3] += g; }
  };
  const boneBox = new Float32Array(6);

  // ---- programs and state ------------------------------------------------------------------------------
  const program = (key, vs, fs, defs) => {
    let p = programs.get(key);
    if (!p) { const d = fmt.hdr ? defs : [...defs, 'LOWRANGE']; if (!fmt.samples) d.push('NOA2C'); programs.set(key, p = startProgram(gl, vs, fs, d, key)); E.stats.programs = programs.size; }
    if (!p.ready) finishProgram(gl, p, report);
    return p;
  };
  const surfaceKey = n => { const m = n.material, s = n.mesh.skinned && n.bones ? '+SKIN' : ''; return m.defs.join('+') + s + (n.inst && !m.shells ? '+INST' : ''); };
  const shadowKey = n => { const m = n.material, s = n.mesh.skinned && n.bones ? '+SKIN' : ''; return m.shadowDefs.join('+') + s + (n.inst && !m.shells ? '+INST' : ''); };
  const surfaceProgram = n => { const k = surfaceKey(n); return program('surface ' + k, S.SURFACE_VS, S.SURFACE_FS, k.split('+').filter(Boolean)); };
  const shadowProgram = n => { const k = shadowKey(n); return program('shadow ' + k, S.SHADOW_VS, S.SHADOW_FS, k.split('+').filter(Boolean)); };

  const bound = new Array(16).fill(null);
  const bind = (unit, id, target = gl.TEXTURE_2D) => { if (bound[unit] === id) return; gl.activeTexture(gl.TEXTURE0 + unit); gl.bindTexture(target, id); bound[unit] = id; };
  let cullNow = null, a2cNow = null;
  const cull = on => { if (cullNow !== on) { on ? gl.enable(gl.CULL_FACE) : gl.disable(gl.CULL_FACE); cullNow = on; } };
  const a2c = on => { if (a2cNow !== on) { on ? gl.enable(gl.SAMPLE_ALPHA_TO_COVERAGE) : gl.disable(gl.SAMPLE_ALPHA_TO_COVERAGE); a2cNow = on; } };

  // ---- things made once per life of the context --------------------------------------------------------
  let R = null; // targets and shared buffers
  function build() {
    ext = { aniso: gl.getExtension('EXT_texture_filter_anisotropic'), parallel: gl.getExtension('KHR_parallel_shader_compile') };
    ext.maxAniso = ext.aniso ? gl.getParameter(ext.aniso.MAX_TEXTURE_MAX_ANISOTROPY_EXT) : 1;
    fmt = chooseFormat(gl, set.samples); programs.clear(); bound.fill(null); cullNow = a2cNow = null; far.key = ''; far.gen = -1; world.dirty = true;
    R = { frame: gl.createBuffer(), dust: gl.createBuffer(), empty: gl.createVertexArray() };
    gl.bindBuffer(gl.UNIFORM_BUFFER, R.frame); gl.bufferData(gl.UNIFORM_BUFFER, FRAME_SIZE * 4, gl.DYNAMIC_DRAW);
    R.dustVao = gl.createVertexArray(); gl.bindVertexArray(R.dustVao); gl.bindBuffer(gl.ARRAY_BUFFER, R.dust); gl.bufferData(gl.ARRAY_BUFFER, dust.data.byteLength, gl.DYNAMIC_DRAW);
    for (let i = 0; i < 4; i++) { gl.enableVertexAttribArray(i); gl.vertexAttribPointer(i, 4, gl.FLOAT, false, 64, i * 16); gl.vertexAttribDivisor(i, 1); }
    gl.bindVertexArray(null);
    E.stats.samples = fmt.samples; E.stats.hdr = fmt.hdr;
  }
  let noiseData = null;
  const noiseTex = E.texture(() => noiseData || (noiseData = (() => { // repeating noise: red broad, green fine, blue finest, alpha grit
    const n = 256, d = new Uint8Array(n * n * 4), c = v => Math.max(0, Math.min(255, Math.round((v * 0.72 + 0.5) * 255)));
    for (let y = 0, i = 0; y < n; y++) for (let x = 0; x < n; x++, i += 4) { const u = x / n, v = y / n; d[i] = c(fbm2(u * 5, v * 5, { seed: 3, octaves: 5, period: 5, gain: 0.55 })); d[i + 1] = c(fbm2(u * 9, v * 9, { seed: 21, octaves: 4, period: 9, gain: 0.6 })); d[i + 2] = c(fbm2(u * 24, v * 24, { seed: 40, octaves: 3, period: 24 })); d[i + 3] = c(fbm2(u * 64, v * 64, { seed: 60, octaves: 2, period: 64 })); }
    return { w: n, h: n, data: d };
  })()), { srgb: false, aniso: 1 });

  function lightFromSky() {
    if (world.dirty) { const b = bakeSky(world.sky, world.sun, world.sunLight); world.sh = b.sh; world.levels = b.levels; world.dirty = false; envGen = -1; }
    if (envGen === gen) return;
    if (R.env) gl.deleteTexture(R.env); R.env = gl.createTexture(); gl.activeTexture(gl.TEXTURE15); gl.bindTexture(gl.TEXTURE_CUBE_MAP, R.env); gl.pixelStorei(gl.UNPACK_ALIGNMENT, 1); gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, false); gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, false);
    world.levels.forEach((l, i) => { for (let f = 0; f < 6; f++) gl.texImage2D(gl.TEXTURE_CUBE_MAP_POSITIVE_X + f, i, gl.RGBA16F, l.n, l.n, 0, gl.RGBA, gl.HALF_FLOAT, l.data.subarray(f * l.n * l.n * 4, (f + 1) * l.n * l.n * 4)); });
    gl.texParameteri(gl.TEXTURE_CUBE_MAP, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR); gl.texParameteri(gl.TEXTURE_CUBE_MAP, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
    bound[UNITS.t_env] = null; envGen = gen;
  }
  let envGen = -1;

  // ---- size and quality --------------------------------------------------------------------------------
  const touch = typeof matchMedia === 'function' && matchMedia('(pointer: coarse)').matches;
  const software = (() => { const i = gl.getExtension('WEBGL_debug_renderer_info'); return /swiftshader|llvmpipe|software/i.test(i ? gl.getParameter(i.UNMASKED_RENDERER_WEBGL) : ''); })();
  let set = null, gov = null, sizeDirty = true;
  E.setQuality = q => {
    const old = set; E.quality = q in FIXED ? q : 'auto'; gov = null;
    if (E.quality !== 'auto') set = { ...FIXED[q] };
    else {
      const dense = (globalThis.devicePixelRatio || 1) >= 1.5, weak = (navigator.hardwareConcurrency || 4) <= 4 && (navigator.deviceMemory || 4) <= 3;
      gov = createGovernor({ step: software ? 2 : touch ? (weak ? 2 : 4) : 6, min: dense ? 0 : 2 });
      set = { ...STEPS[gov.step], samples: weak && touch ? 2 : 4, ratio: 2 };
    }
    if (old && old.samples !== set.samples && !lost) { freeTargets(); if (R && R.env) gl.deleteTexture(R.env); for (const p of programs.values()) gl.deleteProgram(p.id); R = null; } // built again before the next picture
    sizeDirty = true;
  };
  E.resize = () => { sizeDirty = true; };
  function freeTargets() { if (!R) return; for (const k of ['scene', 'flat']) if (R[k]) { R[k].free(); R[k] = null; } if (R.bloom) { R.bloom.forEach(b => b.free()); R.bloom = null; } if (R.shadow) { gl.deleteTexture(R.shadow.tex); gl.deleteFramebuffer(R.shadow.fbo); R.shadow = null; } }
  function fit() { // makes the canvas and the targets the right size; true when there is something to draw on
    if (sizeDirty) {
      sizeDirty = false; const r = Math.min(globalThis.devicePixelRatio || 1, set.ratio), w = Math.round((canvas.clientWidth || canvas.width) * r), h = Math.round((canvas.clientHeight || canvas.height) * r);
      if (w < 2 || h < 2) { sizeDirty = true; return false; }
      if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; }
    }
    const k = Math.min(set.scale, Math.sqrt(MOST_PIXELS / (canvas.width * canvas.height))), w = Math.max(8, Math.round(canvas.width * k)), h = Math.max(8, Math.round(canvas.height * k));
    if (!R.scene || R.scene.w !== w || R.scene.h !== h) {
      if (R.scene) { R.scene.free(); R.flat.free(); R.bloom.forEach(b => b.free()); }
      R.scene = sceneTarget(gl, w, h, fmt.format, fmt.samples); R.flat = colorTarget(gl, w, h, fmt.format); R.bloom = [];
      for (let i = 0, a = w >> 2, b = h >> 2; i < 5 && a > 3 && b > 3; i++, a >>= 1, b >>= 1) R.bloom.push(colorTarget(gl, a, b, fmt.bloom));
      bound.fill(null); E.stats.width = w; E.stats.height = h; E.stats.scale = +(w / canvas.width).toFixed(3);
    }
    const size = Math.min(set.shadow, Math.floor(gl.getParameter(gl.MAX_TEXTURE_SIZE) / S.CASCADES));
    if (!R.shadow || R.shadow.size !== size) {
      if (R.shadow) { gl.deleteTexture(R.shadow.tex); gl.deleteFramebuffer(R.shadow.fbo); }
      const tex = gl.createTexture(), fbo = gl.createFramebuffer(), T = gl.TEXTURE_2D; gl.activeTexture(gl.TEXTURE15); gl.bindTexture(T, tex);
      gl.texStorage2D(T, 1, gl.DEPTH_COMPONENT16, size * S.CASCADES, size);
      for (const [p, v] of [[gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE], [gl.TEXTURE_COMPARE_MODE, gl.COMPARE_REF_TO_TEXTURE], [gl.TEXTURE_COMPARE_FUNC, gl.LEQUAL]]) gl.texParameteri(T, p, v);
      gl.bindFramebuffer(gl.FRAMEBUFFER, fbo); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, T, tex, 0); gl.drawBuffers([gl.NONE]); gl.readBuffer(gl.NONE);
      if (gl.checkFramebufferStatus(gl.FRAMEBUFFER) !== gl.FRAMEBUFFER_COMPLETE) report(new Error('shadow target is not complete'));
      R.shadow = { tex, fbo, size }; bound.fill(null); far.key = ''; E.stats.shadow = size;
    }
    return true;
  }

  // ---- shadows -----------------------------------------------------------------------------------------
  const far = { key: '', gen: -1 }; // the far map is only drawn again when it has to be
  const maps = [0, 1, 2].map(() => ({ r: 1, c: [0, 0, 0], m: new Float32Array(16), zr: 1 }));
  const axes = { x: [1, 0, 0], y: [0, 1, 0], z: [0, 0, 1] };
  function aim(i, centre, r, zr, snap) { // points map i at a ball; moves only in whole shadow pixels so edges stand still
    const s = maps[i], px = 2 * r / R.shadow.size, k = snap || px, { x, y, z } = axes;
    const cx = Math.round(v3.dot(centre, x) / k) * k, cy = Math.round(v3.dot(centre, y) / k) * k, cz = Math.round(v3.dot(centre, z) / Math.max(k, 0.5)) * Math.max(k, 0.5), m = s.m;
    s.r = r; s.zr = zr; s.cx = cx; s.cy = cy; s.cz = cz;
    m[0] = x[0] / r; m[4] = x[1] / r; m[8] = x[2] / r; m[12] = -cx / r;
    m[1] = y[0] / r; m[5] = y[1] / r; m[9] = y[2] / r; m[13] = -cy / r;
    m[2] = -z[0] / zr; m[6] = -z[1] / zr; m[10] = -z[2] / zr; m[14] = cz / zr; m[3] = m[7] = m[11] = 0; m[15] = 1;
  }
  const inMap = (n, s) => { // could this node shade anything on the map?
    const b = n.box, c = [(b[0] + b[3]) / 2, (b[1] + b[4]) / 2, (b[2] + b[5]) / 2], h = [(b[3] - b[0]) / 2, (b[4] - b[1]) / 2, (b[5] - b[2]) / 2];
    const reach = a => Math.abs(a[0]) * h[0] + Math.abs(a[1]) * h[1] + Math.abs(a[2]) * h[2], { x, y, z } = axes;
    return Math.abs(v3.dot(c, x) - s.cx) < s.r + reach(x) && Math.abs(v3.dot(c, y) - s.cy) < s.r + reach(y) && v3.dot(c, z) + reach(z) > s.cz - s.zr;
  };
  const uploadBones = n => { // one buffer for each set of bones, however many meshes wear it
    let b = bonesSeen.get(n.bones);
    if (!b || b.gen !== gen) { b = { gen, id: gl.createBuffer(), frame: -1, data: new Float32Array(S.MAX_BONES * 16) }; bonesSeen.set(n.bones, b); }
    if (b.frame !== frameNo) { b.data.set(n.bones.length > b.data.length ? n.bones.subarray(0, b.data.length) : n.bones); gl.bindBuffer(gl.UNIFORM_BUFFER, b.id); gl.bufferData(gl.UNIFORM_BUFFER, b.data, gl.DYNAMIC_DRAW); b.frame = frameNo; }
    gl.bindBufferBase(gl.UNIFORM_BUFFER, 1, b.id);
  };
  const vaoOf = n => {
    const m = n.mesh; if (m.gen !== gen) meshBuffers(m);
    if (n.inst && !n.material.shells) {
      if (n.gen !== gen) { n.vInst = gl.createBuffer(); gl.bindVertexArray(null); gl.bindBuffer(gl.ARRAY_BUFFER, n.vInst); gl.bufferData(gl.ARRAY_BUFFER, n.inst, gl.DYNAMIC_DRAW); n.vao = makeVao(m, n.vInst); n.gen = gen; }
      return n.vao;
    }
    return m.vao || (m.vao = makeVao(m, null));
  };
  const drawNode = (n, copies) => {
    const m = n.mesh, type = m.index.BYTES_PER_ELEMENT === 4 ? gl.UNSIGNED_INT : gl.UNSIGNED_SHORT; gl.bindVertexArray(vaoOf(n));
    if (copies) gl.drawElementsInstanced(gl.TRIANGLES, m.count, type, 0, copies); else gl.drawElements(gl.TRIANGLES, m.count, type, 0);
    return m.tris * (copies || 1);
  };
  function aimMaps(cam) {
    const sh = world.shade, z = axes.z = world.sun, x = axes.x = v3.norm(v3.cross(Math.abs(z[1]) < 0.99 ? [0, 1, 0] : [1, 0, 0], z)); axes.y = v3.cross(z, x);
    const fwd = v3.norm(v3.sub(cam.at, cam.eye)), flat = v3.norm([fwd[0], 0, fwd[2]]);
    aim(0, cam.focus || cam.at, sh.near, 14); aim(1, v3.mad(cam.eye, fwd, sh.mid * 0.72), sh.mid, 45); aim(2, v3.mad(cam.eye, flat, sh.far * 0.55), sh.far, 160, sh.far / 6);
  }
  function drawShadows() {
    const size = R.shadow.size;
    let still = 0, sum = 0; for (const n of nodes) if (n.castShadow && n.visible && !n.moves && !n.bones) { still++; sum += n.id; }
    const s2 = maps[2], key = [s2.cx, s2.cy, s2.cz, s2.r, size, still, sum].map(v => +v.toFixed(2)).join(), drawFar = far.key !== key || far.gen !== gen; far.key = key; far.gen = gen;

    gl.bindFramebuffer(gl.FRAMEBUFFER, R.shadow.fbo); gl.enable(gl.SCISSOR_TEST); gl.enable(gl.POLYGON_OFFSET_FILL); gl.polygonOffset(1.6, 3); gl.enable(gl.DEPTH_TEST); gl.depthFunc(gl.LEQUAL); gl.depthMask(true); gl.disable(gl.BLEND); a2c(false);
    let calls = 0, tris = 0, prog = null;
    for (let i = 0; i < 3; i++) {
      if (i === 2 && !drawFar) continue;
      gl.viewport(i * size, 0, size, size); gl.scissor(i * size, 0, size, size); gl.clear(gl.DEPTH_BUFFER_BIT); prog = null;
      for (const n of nodes) {
        if (!n.castShadow || !n.visible || n.material.transparent && !n.material.alphaTest || n.material.kind === 'sky' || i === 2 && (n.moves || n.bones) || !inMap(n, maps[i])) continue;
        const p = shadowProgram(n), m = n.material; if (p.broken) continue;
        if (p !== prog) { prog = p; gl.useProgram(p.id); gl.uniformMatrix4fv(p.u.u_light, false, maps[i].m); }
        gl.uniformMatrix4fv(p.u.u_model, false, n.matrix);
        if (p.u.u_uvScale) gl.uniform4fv(p.u.u_uvScale, m.u.u_uvScale);
        if (p.u.t_map) { bind(UNITS.t_map, texId(m.tex.find(t => t[0] === UNITS.t_map)[1])); gl.uniform1f(p.u.u_cut, m.alphaTest * 0.8); }
        if (p.u.u_shell) gl.uniform4fv(p.u.u_shell, m.u.u_shell); if (p.u.u_sway) gl.uniform4fv(p.u.u_sway, m.u.u_sway);
        if (n.bones && n.mesh.skinned) uploadBones(n);
        cull(!m.doubleSided); tris += drawNode(n, n.inst && !m.shells ? n.count : 0); calls++;
      }
    }
    gl.disable(gl.SCISSOR_TEST); gl.disable(gl.POLYGON_OFFSET_FILL); E.stats.shadowCalls = calls; E.stats.shadowTris = tris;
  }

  // ---- one frame ---------------------------------------------------------------------------------------
  const F = new Float32Array(FRAME_SIZE), planes = new Float32Array(24), contacts = { n: 0, list: new Float32Array(S.MAX_CONTACTS * 4), ball: [0, -999, 0, 0] };
  /** Balls [x,y,z,radius, ...] (at most 12) that take sky light from what is just below them: feet, wheels, body. */
  E.contacts = (list, n = list ? list.length / 4 : 0) => {
    contacts.n = Math.min(n, S.MAX_CONTACTS); contacts.list.fill(0); if (!contacts.n) { contacts.ball[3] = 0; return; }
    const c = [0, 0, 0]; for (let i = 0; i < contacts.n * 4; i++) { contacts.list[i] = list[i]; if (i % 4 < 3) c[i % 4] += list[i] / contacts.n; }
    let r = 0; for (let i = 0; i < contacts.n; i++) r = Math.max(r, v3.dist(c, [list[i * 4], list[i * 4 + 1], list[i * 4 + 2]]) + list[i * 4 + 3] * 6);
    contacts.ball = [...c, r];
  };
  const dust = createParticles(); E.dust = dust;
  /** opts are kept as the default for every burst of this maker. */
  E.particles = (opts = {}) => ({ burst: (pos, vel, o) => dust.burst(pos, vel, { ...opts, ...o }), clear: dust.clear });

  function fillFrame(cam, view, vp, time, h) {
    F.set(vp, 0);
    for (let i = 0; i < 3; i++) { const m = maps[i].m, o = 16 + i * 16; for (let c = 0; c < 4; c++) { for (let r = 0; r < 3; r++) F[o + c * 4 + r] = m[c * 4 + r] * 0.5 + (c === 3 ? 0.5 : 0); F[o + c * 4 + 3] = c === 3 ? 1 : 0; } }
    F.set(cam.eye, 64); F[67] = time % 3600; F.set(world.sun, 68); F.set(world.sunLight, 72); F[75] = world.shadow;
    for (let i = 0; i < 9; i++) F.set(world.sh[i], 76 + i * 4);
    for (let i = 0; i < 3; i++) F[112 + i] = 2 * maps[i].r / R.shadow.size; F[115] = R.shadow.size;
    const f = world.fog; F[116] = f.density; F[117] = f.start; F[118] = f.fall; F[119] = f.most;
    F[120] = R.scene.w; F[121] = R.scene.h; F[122] = 2 * Math.tan((cam.fovY || 1) / 2) / h; F[123] = world.wind;
    F.set(contacts.ball, 124); F.set(contacts.list, 128);
    F[176] = view[0]; F[177] = view[4]; F[178] = view[8]; F[180] = view[1]; F[181] = view[5]; F[182] = view[9];
    gl.bindBuffer(gl.UNIFORM_BUFFER, R.frame); gl.bufferData(gl.UNIFORM_BUFFER, F, gl.DYNAMIC_DRAW); gl.bindBufferBase(gl.UNIFORM_BUFFER, 0, R.frame);
  }
  const setPlanes = m => { for (let i = 0; i < 6; i++) { const r = i >> 1, s = i & 1 ? -1 : 1; for (let c = 0; c < 4; c++) planes[i * 4 + c] = m[c * 4 + 3] + s * m[c * 4 + r]; } };
  const seen = b => { for (let i = 0; i < 24; i += 4) { const a = planes[i], c = planes[i + 1], d = planes[i + 2]; if (a * (a > 0 ? b[3] : b[0]) + c * (c > 0 ? b[4] : b[1]) + d * (d > 0 ? b[5] : b[2]) + planes[i + 3] < 0) return false; } return true; };
  const solid = [], glass = [];
  const bySolid = (a, b) => a.key - b.key || a.dist - b.dist, byGlass = (a, b) => a.order - b.order || b.dist - a.dist;
  const progNumber = new Map();

  function drawSurfaces(list) {
    let prog = null, mat = null; const st = E.stats;
    for (const n of list) {
      const p = n.prog, m = n.material; if (p.broken) continue;
      if (p !== prog) { prog = p; mat = null; gl.useProgram(p.id); }
      if (m !== mat) {
        mat = m; for (const k in m.u) if (p.u[k]) gl.uniform4fv(p.u[k], m.u[k]);
        if (p.u.u_thin) gl.uniform1f(p.u.u_thin, m.thin); if (p.u.u_vary) gl.uniform1f(p.u.u_vary, m.vary);
        for (const [unit, t] of m.tex) bind(unit, texId(t));
        cull(!m.doubleSided); a2c(m.cutout && !m.transparent && fmt.samples > 0);
        gl.depthMask(m.depthWrite ?? !m.transparent);
      }
      if (n.tint) { const t = toLinear(n.tint), c = m.u.u_color; gl.uniform4f(p.u.u_color, c[0] * t[0], c[1] * t[1], c[2] * t[2], c[3] * (n.tint[3] ?? 1)); mat = null; }
      gl.uniform4f(p.u.u_flags, n.receiveShadow ? 1 : 0, m.contact && contacts.n && !n.bones ? 1 : 0, m.farAverage && !(m.tex[0] && m.tex[0][1].cutout) ? 1 : 0, 0);
      gl.uniformMatrix4fv(p.u.u_model, false, n.matrix); if (n.bones && n.mesh.skinned) uploadBones(n);
      st.tris += drawNode(n, m.shells || (n.inst ? n.count : 0)); st.calls++;
    }
  }
  const full = (p, to, w, h) => { gl.bindFramebuffer(gl.FRAMEBUFFER, to); gl.viewport(0, 0, w, h); gl.useProgram(p.id); gl.bindVertexArray(R.empty); };

  let lastNow = 0; const vpNow = new Float32Array(16); let sizeNow = [1, 1];
  E.render = (cam, dt = 1 / 60, time = 0) => {
    if (lost || gl.isContextLost()) return false;
    const t0 = performance.now(); frameNo++;
    if (gov) { if (lastNow && gov.tick(t0 - lastNow)) Object.assign(set, STEPS[gov.step]); E.stats.frame = gov.frame; } else if (lastNow) E.stats.frame += (Math.min(250, t0 - lastNow) - E.stats.frame) * 0.05;
    lastNow = t0;
    if (!R) build(); if (!fit()) return false;
    lightFromSky(); dust.update(dt); bind(UNITS.t_noise, texId(noiseTex));
    const { w, h } = R.scene, fovY = cam.fovY || 1, view = mat4.view(cam.eye, cam.at, cam.up || [0, 1, 0]), vp = mat4.mul(mat4.perspective(fovY, canvas.width / canvas.height, cam.near || 0.08, cam.far || 400), view, vpNow);
    setPlanes(vp); sizeNow = [canvas.width, canvas.height];
    for (const n of nodes) if (n.visible) place(n);

    const st = E.stats; st.calls = st.tris = 0;
    aimMaps(cam); fillFrame(cam, view, vp, time, h); drawShadows();
    solid.length = glass.length = 0;
    for (const n of nodes) {
      if (!n.visible || n.shadowOnly || n.material.kind === 'sky' || !seen(n.box)) continue;
      const b = n.box; n.dist = Math.hypot(Math.max(b[0] - cam.eye[0], 0, cam.eye[0] - b[3]), Math.max(b[1] - cam.eye[1], 0, cam.eye[1] - b[4]), Math.max(b[2] - cam.eye[2], 0, cam.eye[2] - b[5]));
      n.prog = surfaceProgram(n); if (!progNumber.has(n.prog.name)) progNumber.set(n.prog.name, progNumber.size + 1);
      n.key = (n.material.cutout ? 1e9 : 0) + progNumber.get(n.prog.name) * 1e5 + n.material.id; (n.material.transparent ? glass : solid).push(n);
    }
    solid.sort(bySolid); glass.sort(byGlass);

    gl.bindFramebuffer(gl.FRAMEBUFFER, R.scene.fbo); gl.viewport(0, 0, w, h); gl.enable(gl.DEPTH_TEST); gl.depthFunc(gl.LEQUAL); gl.depthMask(true); gl.disable(gl.BLEND); gl.disable(gl.SCISSOR_TEST);
    gl.clearColor(0, 0, 0, 1); gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
    bind(UNITS.t_env, R.env, gl.TEXTURE_CUBE_MAP); bind(UNITS.t_shadow, R.shadow.tex);
    drawSurfaces(solid);

    a2c(false); cull(false); gl.depthMask(false);
    const sp = program('sky', S.FULL_VS, S.SKY_FS, []);
    if (!sp.broken) { // last of the solid things: only where nothing covers it
      const s = world.sky, u = sp.u; gl.useProgram(sp.id); gl.bindVertexArray(R.empty); gl.uniformMatrix4fv(u.u_ivp, false, mat4.inv(vp));
      gl.uniform4f(u.u_zenith, ...s.zenith, s.thick); gl.uniform4f(u.u_horizon, ...s.horizon, 0); gl.uniform4f(u.u_warm, ...s.warm, 0); gl.uniform4f(u.u_glow, ...s.glow, s.bright);
      gl.uniform4f(u.u_cloud, s.clouds, s.cloudSoft, 0, 0); gl.uniform4f(u.u_cloudLit, ...s.cloudLit, s.cloudSpeed); gl.uniform4f(u.u_cloudDark, ...s.cloudDark, 0);
      const m = Math.max(...world.sunLight); gl.uniform4f(u.u_disc, ...world.sunLight.map(v => v / m * world.disc), 0.99985);
      gl.drawArrays(gl.TRIANGLES, 0, 3); st.calls++; st.tris++;
    }
    gl.enable(gl.BLEND); gl.blendFuncSeparate(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA, gl.ONE, gl.ONE_MINUS_SRC_ALPHA);
    if (glass.length) drawSurfaces(glass);
    if (dust.count) {
      const p = program('dust', S.DUST_VS, S.DUST_FS, []);
      if (!p.broken) { gl.depthMask(false); cull(false); a2c(false); gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA); gl.bindBuffer(gl.ARRAY_BUFFER, R.dust); gl.bufferSubData(gl.ARRAY_BUFFER, 0, dust.data, 0, dust.count * 16); gl.useProgram(p.id); gl.bindVertexArray(R.dustVao); gl.drawArraysInstanced(gl.TRIANGLE_STRIP, 0, 4, dust.count); st.calls++; st.tris += dust.count * 2; }
    }
    gl.disable(gl.BLEND); gl.disable(gl.DEPTH_TEST); gl.depthMask(true); cull(false); a2c(false);

    // several samples to one, then glow, then film
    gl.bindFramebuffer(gl.READ_FRAMEBUFFER, R.scene.fbo); gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, R.flat.fbo); gl.blitFramebuffer(0, 0, w, h, 0, 0, w, h, gl.COLOR_BUFFER_BIT, gl.NEAREST);
    gl.invalidateFramebuffer(gl.READ_FRAMEBUFFER, [gl.COLOR_ATTACHMENT0, gl.DEPTH_ATTACHMENT]);
    bind(UNITS.t_src, null); bind(UNITS.t_bloom, null);
    const B = R.bloom, look = world.look, bright = program('bloom start', S.FULL_VS, S.BRIGHT_FS, []), blur = program('bloom blur', S.FULL_VS, S.BLUR_FS, []), film = program('film', S.FULL_VS, S.FILM_FS, []);
    if (look.bloom > 0 && B.length && !bright.broken && !blur.broken) {
      full(bright, B[0].fbo, B[0].w, B[0].h); bind(UNITS.t_src, R.flat.tex); gl.uniform4f(bright.u.u_px, 1 / w, 1 / h, 1.5, 3); gl.drawArrays(gl.TRIANGLES, 0, 3);
      const pass = (from, to, k) => { full(blur, to.fbo, to.w, to.h); bind(UNITS.t_src, from.tex); gl.uniform4f(blur.u.u_px, 1 / from.w, 1 / from.h, k, 0); gl.drawArrays(gl.TRIANGLES, 0, 3); st.calls++; };
      for (let i = 1; i < B.length; i++) pass(B[i - 1], B[i], 1);
      gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE); for (let i = B.length - 1; i > 0; i--) pass(B[i], B[i - 1], 1); gl.disable(gl.BLEND);
    }
    if (!film.broken) {
      full(film, null, canvas.width, canvas.height); bind(UNITS.t_src, R.flat.tex); bind(UNITS.t_bloom, B[0].tex);
      const a = look.contrast, d = look.shoulder, m0 = 0.18, m1 = 0.165, H = look.white, k = (H ** a - m0 ** a / m1) / (H ** (a * d) - m0 ** (a * d)), c = H ** a - H ** (a * d) * k; // the curve goes through middle grey and reaches white at `white`
      gl.uniform4f(film.u.u_px, 1 / w, 1 / h, st.scale < 0.97 ? 0.35 : 0, look.bloom / 2); gl.uniform4f(film.u.u_curve, a, d, k, c);
      gl.uniform4f(film.u.u_look, look.exposure, look.saturation, look.vignette, canvas.width / canvas.height); gl.uniform4f(film.u.u_tintLo, ...look.shadows, 0); gl.uniform4f(film.u.u_tintHi, ...look.lights, 0);
      gl.drawArrays(gl.TRIANGLES, 0, 3); st.calls += 2;
    }
    gl.bindVertexArray(null); st.ms += (performance.now() - t0 - st.ms) * 0.1;
    st.allCalls = st.calls + st.shadowCalls; st.allTris = st.tris + st.shadowTris;
    if (frameNo % 600 === 0) for (const [k, b] of bonesSeen) if (b.frame < frameNo - 300) { if (b.gen === gen) gl.deleteBuffer(b.id); bonesSeen.delete(k); }
    return true;
  };

  /** Where a point of the world is on the canvas, in page pixels from its top left; null when behind. */
  E.project = p => { const m = vpNow, k = m[3] * p[0] + m[7] * p[1] + m[11] * p[2] + m[15]; if (k <= 0) return null; const x = (m[0] * p[0] + m[4] * p[1] + m[8] * p[2] + m[12]) / k, y = (m[1] * p[0] + m[5] * p[1] + m[9] * p[2] + m[13]) / k; return [(x * 0.5 + 0.5) * canvas.clientWidth, (0.5 - y * 0.5) * canvas.clientHeight]; };
  E.line = (points, color = [1, 0.2, 0.2], width = 0.01) => {
    const mat = E.material({ color: [0, 0, 0], emissive: color, emissiveStrength: 1.5, rough: 1, reflect: 0, thin: width / 2, contact: false }), make = p => tube(p, width / 2, 5);
    const n = E.add(E.mesh(make(points)), mat, { castShadow: false, receiveShadow: false });
    n.set = p => { n.mesh.free(); n.mesh = E.mesh(make(p)); n.last.fill(NaN); }; return n;
  };
  /** Builds every shader and loads every picture now, a little at a time, so nothing stutters later. */
  E.prepare = async (progress = () => {}) => {
    if (lost) return; if (!R) build(); const jobs = [], wait = () => new Promise(r => setTimeout(r, 0));
    const begin = (key, vs, fs, defs) => { if (!programs.has(key)) { const d = fmt.hdr ? defs : [...defs, 'LOWRANGE']; if (!fmt.samples) d.push('NOA2C'); programs.set(key, startProgram(gl, vs, fs, d, key)); } };
    for (const n of nodes) {
      if (n.material.kind === 'sky') continue;
      let k = surfaceKey(n); begin('surface ' + k, S.SURFACE_VS, S.SURFACE_FS, k.split('+').filter(Boolean)); k = shadowKey(n); if (n.castShadow) begin('shadow ' + k, S.SHADOW_VS, S.SHADOW_FS, k.split('+').filter(Boolean));
      for (const [, t] of n.material.tex) if (!jobs.includes(t)) jobs.push(t);
    }
    begin('sky', S.FULL_VS, S.SKY_FS, []); begin('dust', S.DUST_VS, S.DUST_FS, []); begin('bloom start', S.FULL_VS, S.BRIGHT_FS, []); begin('bloom blur', S.FULL_VS, S.BLUR_FS, []); begin('film', S.FULL_VS, S.FILM_FS, []);
    let done = 0; const all = [...programs.values()], total = jobs.length + all.length + 1;
    for (const t of [noiseTex, ...jobs]) { if (lost) return; texId(t); progress(++done / total); await wait(); }
    for (const p of all) { if (lost) return; for (let i = 0; ext.parallel && !p.ready && i < 200 && !gl.getProgramParameter(p.id, ext.parallel.COMPLETION_STATUS_KHR); i++) await new Promise(r => setTimeout(r, 10)); if (!p.ready) finishProgram(gl, p, report); progress(++done / total); }
    E.stats.programs = programs.size;
  };
  E.check = () => { const l = []; for (let e; (e = gl.getError()) && l.length < 20;) l.push(e); return l; };
  E.nodes = nodes; E.world = world;

  canvas.addEventListener('webglcontextlost', e => { e.preventDefault(); lost = true; if (E.onLost) E.onLost(); });
  canvas.addEventListener('webglcontextrestored', () => { gen++; lost = false; R = null; bonesSeen.clear(); lastNow = 0; for (const n of nodes) { n.vao = n.vInst = null; } sizeDirty = true; if (E.onRestored) E.onRestored(); });
  if (typeof ResizeObserver === 'function') new ResizeObserver(() => { sizeDirty = true; }).observe(canvas);
  globalThis.addEventListener('resize', () => { sizeDirty = true; }); globalThis.addEventListener('orientationchange', () => { sizeDirty = true; setTimeout(() => { sizeDirty = true; }, 350); }); // iOS tells the new size late
  E.setQuality(quality);
  return E;
}
