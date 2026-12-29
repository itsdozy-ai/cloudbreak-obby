// The sky: one small formula, written twice (here for the lighting numbers, below in GLSL for the
// picture), so what you see, what lights the park and what shines on steel always belong together.
import { clamp, v3 } from '../core/math.js';

/** sRGB 0..1 (or '#rrggbb') to linear light. */
export const toLinear = c => {
  if (typeof c === 'string') c = [1, 3, 5].map(i => parseInt(c.slice(i, i + 2), 16) / 255);
  return c.slice(0, 3).map(v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4));
};

// Colours here are linear light, not sRGB: they go above 1.
export const SKY = {
  zenith: [0.075, 0.265, 0.70],     // straight up
  horizon: [0.78, 0.86, 0.96],      // low, away from the sun
  warm: [2.1, 1.28, 0.60],         // low, around the sun
  glow: [2.3, 1.66, 0.74],          // haze shining round the sun
  ground: [0.36, 0.33, 0.29],       // how light the ground is, for light bouncing back up
  thick: 5.4,                       // how quickly the horizon colour gives way to the zenith
  bright: 1.0,                      // everything at once
  clouds: 0.47, cloudSoft: 0.30,    // how much of the sky is cloud 0..1, softness of the edges
  cloudLit: [2.1, 1.75, 1.42], cloudDark: [0.66, 0.70, 0.84], cloudSpeed: 1,
};

/** Light from direction d (one long) without clouds or the sun's disc. */
export function skyLight(s, sun, d) {
  const h = Math.max(d[1], 0), up = 1 - Math.exp(-h * s.thick), low = Math.exp(-h * 6.5), c = v3.dot(d, sun);
  const near = clamp(c * 0.5 + 0.5), w = near * near * near * low;
  const halo = 0.055 / Math.pow(1.045 - Math.min(c, 1), 1.0) * 0.42 * (0.35 + 0.65 * Math.exp(-h * 2.0)), out = [0, 0, 0];
  for (let i = 0; i < 3; i++) {
    let v = s.horizon[i] + (s.zenith[i] - s.horizon[i]) * up;
    v += (s.warm[i] - v) * w;
    out[i] = (v + s.glow[i] * halo) * s.bright;
  }
  return out;
}

export const SKY_GLSL = `
vec3 skyLight(vec3 d, vec3 sun) {
  float h = max(d.y, 0.), up = 1. - exp(-h * u_zenith.w), low = exp(-h * 6.5), c = dot(d, sun);
  float near = clamp(c * .5 + .5, 0., 1.);
  vec3 v = mix(u_horizon.rgb, u_zenith.rgb, up);
  v = mix(v, u_warm.rgb, near * near * near * low);
  float halo = .0231 / (1.045 - min(c, 1.)) * (.35 + .65 * exp(-h * 2.));
  return (v + u_glow.rgb * halo) * u_glow.w;
}`;

const half = (() => { // number to 16 bit float
  const f = new Float32Array(1), i = new Uint32Array(f.buffer);
  return v => { f[0] = clamp(v, 0, 65000); const e = (i[0] >> 23) - 112; return e <= 0 ? 0 : e << 10 | (i[0] >> 13 & 1023); };
})();

// Direction through the middle of a pixel of a cube face, as WebGL numbers them: +X -X +Y -Y +Z -Z
const cubeDir = (f, u, v) => v3.norm([[1, -v, -u], [-1, -v, u], [u, 1, v], [u, -1, -v], [u, -v, 1], [-u, -v, -1]][f]);

/** Works out everything the lighting needs from the sky and the sun:
 *  sh: 9 colours, soft light by surface direction; cube: levels of a small sky picture, each blurrier. */
export function bakeSky(s, sun, sunLight, size = 32) {
  const faces = (n, fn) => { const a = new Float32Array(6 * n * n * 3); let i = 0; for (let f = 0; f < 6; f++) for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) { const c = fn(cubeDir(f, (x + 0.5) / n * 2 - 1, (y + 0.5) / n * 2 - 1)); a[i++] = c[0]; a[i++] = c[1]; a[i++] = c[2]; } return a; };
  const cloudy = d => { // clouds only as an even veil here
    const c = skyLight(s, sun, d), k = s.clouds * 0.45 * clamp(d[1] * 5);
    return c.map((v, i) => v + ((s.cloudLit[i] + s.cloudDark[i]) * 0.5 * s.bright - v) * k);
  };
  const solid = n => { const t = []; for (let f = 0; f < 6; f++) for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) { const u = (x + 0.5) / n * 2 - 1, v = (y + 0.5) / n * 2 - 1; t.push([cubeDir(f, u, v), 4 / (n * n) / Math.pow(1 + u * u + v * v, 1.5)]); } return t; };
  // light falling on the ground, which it then sends back up
  const small = solid(12), fall = [0, 0, 0];
  for (const [d, w] of small) if (d[1] > 0) { const c = cloudy(d); for (let i = 0; i < 3; i++) fall[i] += c[i] * d[1] * w / Math.PI; }
  const ground = fall.map((v, i) => (v + sunLight[i] * Math.max(sun[1], 0) * 0.55) * s.ground[i]);
  const all = d => { if (d[1] >= 0) return cloudy(d); const k = clamp(-d[1] * 6), c = cloudy([d[0], 0, d[2]]); return c.map((v, i) => v * 0.7 + (ground[i] - v * 0.7) * k); };

  // Soft light: nine numbers per colour (spherical harmonics to the second order), already blurred
  // by the way a matt surface gathers light.
  const sh = Array.from({ length: 9 }, () => [0, 0, 0]);
  for (const [d, w] of small) {
    const c = all(d), [x, y, z] = d, b = [0.282095, 0.488603 * y, 0.488603 * z, 0.488603 * x, 1.092548 * x * y, 1.092548 * y * z, 0.315392 * (3 * z * z - 1), 1.092548 * x * z, 0.546274 * (x * x - y * y)];
    const a = [1, 2 / 3, 2 / 3, 2 / 3, 0.22, 0.22, 0.22, 0.22, 0.22], norm = [0.282095, 0.488603, 0.488603, 0.488603, 1.092548, 1.092548, 0.315392, 1.092548, 0.546274];
    for (let k = 0; k < 9; k++) for (let i = 0; i < 3; i++) sh[k][i] += c[i] * b[k] * w * a[k] * norm[k];
  }

  // The picture for reflections. Level 0 sharp, last level nearly even.
  const levels = [{ n: size, data: faces(size, all) }], from = solid(16).map(([d, w]) => [d, w, all(d)]), last = Math.log2(size);
  for (let l = 1; l <= last; l++) {
    const n = size >> l, rough = l / last, a = Math.max(rough * rough, 0.02), p = 2 / (a * a) * 0.5; // width of the shine
    levels.push({ n, data: faces(n, r => {
      let R = 0, G = 0, B = 0, W = 1e-9;
      for (let i = 0; i < from.length; i++) { const q = from[i], c = q[0][0] * r[0] + q[0][1] * r[1] + q[0][2] * r[2]; if (c <= 0) continue; const k = q[1] * Math.pow(c, p); R += q[2][0] * k; G += q[2][1] * k; B += q[2][2] * k; W += k; }
      return [R / W, G / W, B / W];
    }) });
  }
  for (const l of levels) { // ready for a 16 bit float texture
    const m = l.n * l.n * 6, h = new Uint16Array(m * 4);
    for (let i = 0; i < m; i++) { h[i * 4] = half(l.data[i * 3]); h[i * 4 + 1] = half(l.data[i * 3 + 1]); h[i * 4 + 2] = half(l.data[i * 3 + 2]); h[i * 4 + 3] = 15360; }
    l.data = h;
  }
  return { sh, levels, ground };
}
