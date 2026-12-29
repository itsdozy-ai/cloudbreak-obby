// All shader text. One big surface shader is cut to size with #defines, so a plain wall never pays
// for hair or skin. Light is linear; "E units": a white matt wall facing light of 1 looks like 1.
import { SKY_GLSL } from './sky.js';

export const MAX_BONES = 32, MAX_CONTACTS = 12, CASCADES = 3;

/** Numbers every shader shares, set once a frame. The order must match fillFrame in index.js. */
const FRAME = `
layout(std140) uniform Frame {
  mat4 u_vp;
  mat4 u_sm[${CASCADES}];   // world to each shadow map, 0..1
  vec4 u_eye;               // w: time
  vec4 u_sun;               // towards the sun
  vec4 u_sunCol;            // w: shadow strength
  vec4 u_sh[9];             // soft light of sky and ground
  vec4 u_smA;               // size of a shadow pixel in metres for each map; w: pixels across
  vec4 u_fog;               // density, start, thinning with height, most
  vec4 u_screen;            // width, height, size of a pixel at 1 m, wind
  vec4 u_ball;              // ball round all contacts
  vec4 u_con[${MAX_CONTACTS}]; // contact balls: xyz, radius
  vec4 u_right; vec4 u_upv; // camera axes, for sprites
};`;

const HEAD = `#version 300 es
precision highp float; precision highp int; precision highp sampler2D; precision highp samplerCube; precision highp sampler2DShadow;
`;

const SHADOW = `
uniform sampler2DShadow t_shadow;
float smTap(vec2 uv, float map, float z) { return texture(t_shadow, vec3((uv.x + map) / ${CASCADES}., uv.y, z)); }
// A round-ish soft filter: a tent 6 pixels wide, done in 9 reads that each blend 4 pixels.
float smWide(vec2 uv, float map, float z) {
  float n = u_smA.w; vec2 p = uv * n - .5, i = floor(p), s = p - i;
  vec2 a = 3. - 2. * s, c = 1. + 2. * s;
  vec2 u0 = (i - 1.5 + (2. - s) / a) / n, u1 = (i + .5 + (2. + s) / 5.) / n, u2 = (i + 2.5 + s / c) / n;
  return ((smTap(vec2(u0.x, u0.y), map, z) * a.x + smTap(vec2(u1.x, u0.y), map, z) * 5. + smTap(vec2(u2.x, u0.y), map, z) * c.x) * a.y
        + (smTap(vec2(u0.x, u1.y), map, z) * a.x + smTap(vec2(u1.x, u1.y), map, z) * 5. + smTap(vec2(u2.x, u1.y), map, z) * c.x) * 5.
        + (smTap(vec2(u0.x, u2.y), map, z) * a.x + smTap(vec2(u1.x, u2.y), map, z) * 5. + smTap(vec2(u2.x, u2.y), map, z) * c.x) * c.y) / 81.;
}
// The same, 4 pixels wide in 4 reads, for the far maps.
float smNarrow(vec2 uv, float map, float z) {
  float n = u_smA.w; vec2 p = uv * n - .5, i = floor(p), s = p - i, a = 3. - 2. * s, c = 1. + 2. * s;
  vec2 u0 = (i - .5 + (2. - s) / a) / n, u1 = (i + 1.5 + s / c) / n;
  return ((smTap(u0, map, z) * a.x + smTap(vec2(u1.x, u0.y), map, z) * c.x) * a.y + (smTap(vec2(u0.x, u1.y), map, z) * a.x + smTap(u1, map, z) * c.x) * c.y) / 16.;
}
// How much sun reaches p. n: true surface direction, used to step off the surface so it does not shade itself.
float sunAt(vec3 p, vec3 n, float nl) {
  float off = .35 + 1.75 * sqrt(max(0., 1. - nl * nl)), sum = 0., left = 1.;
  for (int i = 0; i < ${CASCADES}; i++) {
    vec3 c = (u_sm[i] * vec4(p + n * off * u_smA[i], 1.)).xyz;
    vec2 e = abs(c.xy - .5) * 2.; float m = max(e.x, e.y);
    if (m < .985 && c.z < 1. && c.z > -4.) {
      float w = left * (1. - smoothstep(.86, .98, m));
      sum += w * (i == 0 ? smWide(c.xy, 0., c.z) : i == 1 ? smWide(c.xy, 1., c.z) : smNarrow(c.xy, 2., c.z));
      left -= w; if (left < .01) break;
    }
  }
  return mix(1., sum + left, u_sunCol.w);
}`;

const SOFT = `
vec3 softLight(vec3 n) {
  return max(u_sh[0].rgb + u_sh[1].rgb * n.y + u_sh[2].rgb * n.z + u_sh[3].rgb * n.x + u_sh[4].rgb * (n.x * n.y) + u_sh[5].rgb * (n.y * n.z)
    + u_sh[6].rgb * (3. * n.z * n.z - 1.) + u_sh[7].rgb * (n.x * n.z) + u_sh[8].rgb * (n.x * n.x - n.y * n.y), vec3(.004));
}`;

// Colours are squeezed below 1 before the edges are smoothed, so a bright edge cannot win over
// everything (that is what makes thin bright rails look jagged). The last pass opens them again.
export const SQUEEZE = `
#ifdef LOWRANGE
vec3 squeeze(vec3 c) { c = min(max(c, 0.), vec3(40.)); return sqrt(c / (1. + max(c.r, max(c.g, c.b)))); }
vec3 unsqueeze(vec3 c) { c = min(c * c, vec3(.975)); return c / (1. - max(c.r, max(c.g, c.b))); }
#else
vec3 squeeze(vec3 c) { c = min(max(c, 0.), vec3(60.)); return c / (1. + max(c.r, max(c.g, c.b))); }
vec3 unsqueeze(vec3 c) { c = clamp(c, 0., .984); return c / (1. - max(c.r, max(c.g, c.b))); }
#endif
float grain(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(.06711056, .00583715)))); }`;

const BONES = `
layout(std140) uniform Bones { mat4 u_bone[${MAX_BONES}]; };`;

// Moves a corner to its place in the world: bones, copies, shells, wind. Used for the picture and for shadows.
const PLACE = `
layout(location=0) in vec3 a_pos;
layout(location=1) in vec4 a_nor;
layout(location=2) in vec2 a_uv;
layout(location=3) in vec4 a_col;
#ifdef SKIN
layout(location=4) in uvec4 a_joint;
layout(location=5) in vec4 a_weight;
${BONES}
#endif
#ifdef INST
layout(location=6) in mat4 a_inst;
#endif
uniform mat4 u_model;
uniform vec4 u_shell;     // hair: length in metres, number of shells, droop, first shell (0..1)
uniform vec4 u_sway;      // wind: metres of sway, height it is reached at, flutter
void place(out vec3 p, out vec3 n) {
  p = a_pos; n = a_nor.xyz;
#ifdef SKIN
  mat4 b = u_bone[a_joint.x] * a_weight.x + u_bone[a_joint.y] * a_weight.y + u_bone[a_joint.z] * a_weight.z + u_bone[a_joint.w] * a_weight.w;
  p = (b * vec4(p, 1.)).xyz; n = mat3(b) * n;
#endif
  mat4 m = u_model;
#ifdef INST
  m = m * a_inst;
#endif
  float tall = p.y;
  p = (m * vec4(p, 1.)).xyz;
  n = normalize(mat3(m) * (n / vec3(dot(m[0].xyz, m[0].xyz), dot(m[1].xyz, m[1].xyz), dot(m[2].xyz, m[2].xyz))));
#ifdef WIND
  float w = clamp(tall / u_sway.y, 0., 1.4), t = u_eye.w; w = w * w * u_sway.x * u_screen.w;
  float gust = sin(t * .9 + m[3].x * .21 + m[3].z * .17) * .5 + sin(t * 1.7 + m[3].x * .5 - m[3].z * .3) * .3 + .45;
  p += vec3(.8, 0., .6) * gust * w;
  p += n * sin(t * 5.3 + dot(p, vec3(7.1, 5.3, 6.7))) * u_sway.z * u_screen.w * (.4 + gust);
#endif
}`;

export const SURFACE_VS = HEAD + '//DEFINES\n' + FRAME + PLACE + `
uniform vec4 u_uvScale;   // xy scale, zw move
uniform float u_thin;
out vec3 v_wp; out vec3 v_nor; out vec2 v_uv; out vec4 v_col;
#ifdef THIN
out float v_cover;
#endif
#ifdef SHELL
out float v_shell;
#endif
#ifdef VARY
flat out float v_vary;
#endif
void main() {
  vec3 p, n; place(p, n);
#ifdef SHELL
  // The same skin drawn many times, each a little further out: together they look like hair.
  float s = u_shell.w + (1. - u_shell.w) * float(gl_InstanceID) / max(u_shell.y - 1., 1.);
  v_shell = s;
  p += normalize(n + vec3(0., -u_shell.z * s, 0.)) * (u_shell.x * s * a_col.a);
#endif
#ifdef THIN
  // Far wires and rails never get thinner than a pixel; they get see-through instead. No flicker.
  float want = distance(p, u_eye.xyz) * u_screen.z * .62;
  float r = max(u_thin, want); p += n * (r - u_thin); v_cover = u_thin / r;
#endif
#ifdef VARY
  vec3 o = u_model[3].xyz;
#ifdef INST
  o += a_inst[3].xyz;
#endif
  v_vary = fract(sin(dot(o.xz, vec2(12.71, 31.17))) * 437.585);
#endif
  v_wp = p; v_nor = n; v_uv = a_uv * u_uvScale.xy + u_uvScale.zw;
  vec3 c = a_col.rgb; v_col = vec4(c * (c * (c * .305306 + .682171) + .012523), a_col.a);
  gl_Position = u_vp * vec4(p, 1.);
}`;

export const SURFACE_FS = HEAD + '//DEFINES\n' + FRAME + SHADOW + SOFT + SQUEEZE + `
in vec3 v_wp; in vec3 v_nor; in vec2 v_uv; in vec4 v_col;
#ifdef THIN
in float v_cover;
#endif
#ifdef SHELL
in float v_shell;
#endif
#ifdef VARY
flat in float v_vary;
uniform float u_vary;
#endif
layout(location=0) out vec4 o_col;
uniform vec4 u_color;     // rgb linear, a opacity
uniform vec4 u_surf;      // rough, metal, normal strength, plain-light reflectance
uniform vec4 u_glowC;     // light it gives off; w: alpha test level
uniform vec4 u_soft;      // skin, hair, leaves: colour that light takes on inside; w: how much
uniform vec4 u_more;      // sheen, world noise strength, world noise size, reflections
uniform vec4 u_flags;     // gets shadow, gets contact shade
#ifdef MAP
uniform sampler2D t_map;
#endif
#ifdef NMAP
uniform sampler2D t_nor;
#endif
#ifdef ORM
uniform sampler2D t_orm;
#endif
#ifdef EMAP
uniform sampler2D t_glow;
#endif
uniform sampler2D t_noise;
uniform samplerCube t_env;

const float PI = 3.14159265;
float D_ggx(float nh, float a2) { float d = nh * nh * (a2 - 1.) + 1.; return a2 / (PI * d * d); }
float V_ggx(float nl, float nv, float a) { return .5 / (mix(2. * nl * nv, nl + nv, a) + 1e-4); }

void main() {
  vec3 V = u_eye.xyz - v_wp; float dist = length(V); V /= dist;
  vec3 dx = dFdx(v_wp), dy = dFdy(v_wp), Ng = normalize(v_nor);
#ifdef FLIP
  if (!gl_FrontFacing) Ng = -Ng;
#endif
  vec3 base = u_color.rgb * v_col.rgb; float ao = v_col.a, alpha = u_color.a;
#ifdef VARY
  base *= 1. + (v_vary - .5) * u_vary * vec3(1.1, .8, .9);
#endif
#if defined(MAP) && !defined(SHELL)
  vec4 tx = texture(t_map, v_uv); base *= tx.rgb;
#if defined(CUT) || defined(BLEND)
  alpha *= tx.a;
#endif
#endif
  vec3 N = Ng; float rough = u_surf.x, metal = u_surf.y, thinness = 0.;

#ifdef SHELL
  // t_map here is the curl picture: height, lean x, lean y, tone
  vec4 curl = texture(t_map, v_uv);
  float grow = curl.r * smoothstep(.0, .35, ao), edge = max(fwidth(curl.r) * 1.2, .14);
  alpha = (v_shell <= 0. ? 1. : clamp((grow - v_shell) / edge + .5, 0., 1.) * (1. - v_shell * v_shell * .45)) * smoothstep(.02, .2, ao);
  if (alpha < .03) discard;
  ao = mix(.34, 1., v_shell * v_shell * .4 + v_shell * .6); // deep between the curls it is dark
  base *= .72 + .56 * curl.a;
#elif defined(CUT)
  { // Sharp edges near by; far away, where the holes are smaller than a pixel, the average instead.
    vec2 px = v_uv * vec2(textureSize(t_map, 0)); float many = max(length(dFdx(px)), length(dFdy(px)));
    float crisp = clamp((alpha - u_glowC.w) / max(fwidth(alpha), .0001) + .5, 0., 1.);
    alpha = mix(crisp, clamp(alpha * 1.15, 0., 1.), smoothstep(2.5, 7., many) * u_flags.z);
  }
#endif
#ifdef THIN
  alpha *= v_cover;
#endif
#if defined(CUT) || defined(THIN)
#if defined(NOA2C) && !defined(BLEND)
  if (alpha < .15 + .7 * grain(gl_FragCoord.xy)) discard;
#else
  if (alpha < .04) discard;
#endif
#endif

#ifdef MACRO
  { vec2 q = (v_wp.xz + v_wp.y * vec2(.37, .61)) * u_more.z; vec4 m = texture(t_noise, q), k = texture(t_noise, q * 5.3);
    float d = (m.r - .5) + (k.g - .5) * .5; base *= 1. + d * u_more.y * 1.5; rough = clamp(rough + d * u_more.y * .35, .05, 1.); }
#endif
#ifdef ORM
  vec3 orm = texture(t_orm, v_uv).rgb; ao *= orm.r; rough *= orm.g;
#ifdef SKINLIT
  thinness = orm.b;
#else
  metal *= orm.b;
#endif
#endif

  // Leaning the surface by a picture, without stored tangents: the pixel's own neighbours tell which way u and v run.
#if defined(NMAP) || defined(SHELL)
  {
#ifdef SHELL
    vec3 t = vec3(curl.gb * 2. - 1., 1.);
#else
    vec3 t = texture(t_nor, v_uv).xyz * 2. - 1.; t.xy *= 1.004;
    float len = clamp(length(t), .5, 1.); rough = sqrt(min(1., rough * rough + (1. - len) * 1.1 * u_surf.z)); // blurred bumps shine wider
#endif
    vec2 ux = dFdx(v_uv), uy = dFdy(v_uv); vec3 a = cross(dy, Ng), b = cross(Ng, dx);
    vec3 T = a * ux.x + b * uy.x, B = a * ux.y + b * uy.y; float k = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20));
    N = normalize((T * t.x + B * t.y) * k * u_surf.z + Ng * t.z);
  }
#endif
  { // Curves smaller than a pixel must not sparkle.
    vec3 p = dFdx(Ng), q = dFdy(Ng); rough = min(1., sqrt(sqrt(pow(max(rough, .045), 4.) + min((dot(p, p) + dot(q, q)) * .35, .2)))); }

  vec3 L = u_sun.xyz, H = normalize(L + V);
  float nl = dot(N, L), ngl = dot(Ng, L), nv = clamp(dot(N, V), .02, 1.), nh = clamp(dot(N, H), 0., 1.), vh = clamp(dot(V, H), 0., 1.);

  float sun = 1.;
#if defined(SKINLIT)
  // Where skin turns away from the sun it would shade itself; light really creeps round. Look a little further out.
  if (u_flags.x > 0. && ngl > -.45) sun = sunAt(v_wp + L * .016 * smoothstep(.35, -.1, ngl), Ng, max(ngl, 0.));
#elif defined(LEAF) || defined(HAIRLIT)
  if (u_flags.x > 0.) sun = sunAt(v_wp + L * .03, Ng, .7);
#else
  if (u_flags.x > 0. && ngl > 0.) sun = sunAt(v_wp, Ng, ngl);
  sun *= smoothstep(-.02, .1, ngl); // coarse curves: hide the step where triangles turn away
#endif

  // Soft dark under feet and wheels, where little sky gets in.
  if (u_flags.y > 0.) {
    vec3 d = u_ball.xyz - v_wp;
    if (dot(d, d) < u_ball.w * u_ball.w) {
      float open = 1.;
      for (int i = 0; i < ${MAX_CONTACTS}; i++) { vec3 c = u_con[i].xyz - v_wp; float r = u_con[i].w, q = dot(c, c) + 1e-6;
        open *= 1. - clamp((dot(Ng, c) * inversesqrt(q) * .8 + .2) * r * r / max(q, r * r), 0., 1.) * .85; }
      ao *= open;
    }
  }

  vec3 sunLight = u_sunCol.rgb, sky = softLight(N), col;
  vec3 R = reflect(-V, N); R = normalize(mix(R, N, rough * rough * .5));
  vec3 env = textureLod(t_env, R, rough * 5.).rgb * u_more.w;
  float specAo = clamp(pow(nv + ao, exp2(-14. * rough - 1.)) - 1. + ao, 0., 1.);

#if defined(SKINLIT)
  // Skin: light goes in, wanders and comes out redder. Each colour wraps round the shape by a different amount.
  vec3 wrap = u_soft.rgb * u_soft.w * .34, soft = clamp((vec3(mix(nl, ngl, .35)) + wrap) / (1. + wrap), 0., 1.);
  soft = pow(soft, 1. + wrap) / (1. + wrap * .6);
  vec3 lit = pow(vec3(sun), 1. / (1. + 1.1 * u_soft.rgb * u_soft.w)); // shadow edges glow warm
  vec3 redder = softLight(normalize(mix(N, Ng, .8)));
  vec3 fill = vec3(mix(sky.r, redder.r, .8), mix(sky.g, redder.g, .3), sky.b);
  vec3 shade = pow(vec3(ao), 1. - .45 * u_soft.rgb * u_soft.w); // creases stay warm, not grey
  col = base * (sunLight * soft * lit + fill * shade);
  // ears and nostrils: sun from behind shines through
  col += base * u_soft.rgb * sunLight * sun * thinness * 1.6 * pow(clamp(dot(-V, L) * .5 + .5, 0., 1.), 3.) * clamp(.4 - ngl, 0., 1.);
  float a1 = max(rough * rough * .55, .02), a2 = min(rough * rough * 1.7, 1.), snl = clamp(nl, 0., 1.);
  float F = u_surf.w + (1. - u_surf.w) * pow(1. - vh, 5.);
  float lobes = D_ggx(nh, a1 * a1) * .35 + D_ggx(nh, a2 * a2) * .65; // a thin oily shine on a wide soft one
  col += sunLight * sun * snl * PI * min(lobes * V_ggx(snl, nv, a2), 6.) * F;
  float Fe = u_surf.w + (max(1. - rough, u_surf.w) - u_surf.w) * .55 * pow(1. - nv, 5.);
  col += env * Fe * specAo;
#elif defined(HAIRLIT)
  float w = clamp((nl + .45) / 1.45, 0., 1.), rim = pow(1. - clamp(abs(dot(Ng, V)), 0., 1.), 3.);
  col = base * (sunLight * sun * w * w * mix(.5, 1., ao) + sky * ao);
  float through = pow(clamp(dot(-V, L), 0., 1.), 3.);
  col += (base * 1.6 + .03) * u_soft.rgb * sunLight * sun * u_soft.w * rim * (.2 + 2.6 * through) * ao; // edge lit by low sun
  float sh = pow(nh, mix(60., 8., rough)) * .5 + pow(nh, 5.) * .12;
  col += (sunLight * sun * clamp(nl + .2, 0., 1.) * sh + env * (.25 + rim)) * u_more.x * ao * vec3(1., .94, .88) * .12;
#elif defined(LEAF)
  float front = clamp((nl + .35) / 1.35, 0., 1.), back = clamp((-nl + .3) / 1.3, 0., 1.), look = pow(clamp(dot(-V, L), 0., 1.), 4.);
  col = base * (sunLight * sun * front * .85 + sky * ao);
  col += base * u_soft.rgb * u_soft.w * sunLight * sun * (back * (.55 + 1.4 * look) + look * .25) * mix(.45, 1., ao);
  float F = .04 + .96 * pow(1. - vh, 5.), a = rough * rough;
  col += sunLight * sun * clamp(abs(nl), 0., 1.) * PI * min(D_ggx(nh, a * a) * V_ggx(abs(nl), nv, a), 4.) * F * .6 + env * .03 * specAo;
#else
  float a = rough * rough; vec3 f0 = mix(vec3(u_surf.w), base, metal), diff = base * (1. - metal);
  float cl = clamp(nl, 0., 1.);
  // how much of an even sky a surface of this roughness throws back (a fitted curve), and what is lost between bumps put back
  vec4 r = rough * vec4(-1., -.0275, -.572, .022) + vec4(1., .0425, 1.04, -.04);
  float e = min(r.x * r.x, exp2(-9.28 * nv)) * r.x + r.y; vec2 ab = vec2(-1.04, 1.04) * e + r.zw;
  vec3 back = f0 * ab.x + ab.y, more = 1. + f0 * (1. / max(ab.x + ab.y, .2) - 1.);
  vec3 F = f0 + (1. - f0) * pow(1. - vh, 5.);
  vec3 warmAo = pow(vec3(ao), 1. - .28 * clamp(base * 1.4, 0., 1.)); // light bounces about in corners of bright stuff
  vec3 shine = sunLight * sun * cl * PI * min(D_ggx(nh, a * a) * V_ggx(cl, nv, a), 40.) * F * more + env * back * more * specAo;
  vec3 dull = diff * (sunLight * sun * cl + sky * warmAo);
  if (u_more.x > 0.) dull += u_more.x * base * pow(1. - nv, 3.) * (sky * ao + sunLight * sun * clamp(nl * .7 + .3, 0., 1.) * .6); // cloth fuzz
  col = dull + shine;
#ifdef BLEND
  alpha = clamp(alpha + max(shine.r, max(shine.g, shine.b)) * .6, 0., 1.); // a shine on glass is not see-through
#endif
#endif

  vec3 glow = u_glowC.rgb;
#ifdef EMAP
  glow *= texture(t_glow, v_uv).rgb;
#endif
  col += glow;

  // Haze takes the colour of the sky behind it.
  float hz = max(dist - u_fog.y, 0.) * u_fog.x * exp(-max(v_wp.y + u_eye.y, 0.) * .5 * u_fog.z);
  hz = min(1. - exp(-hz), u_fog.w);
  if (hz > .004) col = mix(col, textureLod(t_env, normalize(vec3(-V.x, max(-V.y, .02) + .04, -V.z)), 1.5).rgb, hz);

#if defined(CUT) || defined(THIN) || defined(BLEND)
  o_col = vec4(squeeze(col), alpha);
#else
  o_col = vec4(squeeze(col), 1.);
#endif
}`;

export const SHADOW_VS = HEAD + '//DEFINES\n' + FRAME + PLACE + `
uniform mat4 u_light;
uniform vec4 u_uvScale;
out vec2 v_uv;
void main() {
  vec3 p, n; place(p, n);
#ifdef SHELL
  p += n * (u_shell.x * .62 * a_col.a);
#endif
  v_uv = a_uv * u_uvScale.xy + u_uvScale.zw;
  gl_Position = u_light * vec4(p, 1.);
  gl_Position.z = max(gl_Position.z, -1.); // things nearer the sun than the map still shade
}`;

export const SHADOW_FS = HEAD + '//DEFINES\n' + `
in vec2 v_uv;
#ifdef CUT
uniform sampler2D t_map; uniform float u_cut;
#endif
void main() {
#ifdef CUT
  if (texture(t_map, v_uv).a < u_cut) discard;
#endif
}`;

// One big triangle over the whole screen.
export const FULL_VS = HEAD + `
out vec2 v_uv;
void main() { vec2 p = vec2(gl_VertexID == 1 ? 3. : -1., gl_VertexID == 2 ? 3. : -1.); v_uv = p * .5 + .5; gl_Position = vec4(p, 1., 1.); }`;

export const SKY_FS = HEAD + '//DEFINES\n' + FRAME + SQUEEZE + `
in vec2 v_uv;
layout(location=0) out vec4 o_col;
uniform mat4 u_ivp;
uniform sampler2D t_noise;
uniform vec4 u_zenith, u_horizon, u_warm, u_glow, u_cloud, u_cloudLit, u_cloudDark, u_disc;
${SKY_GLSL}
float puff(vec2 p) { float t = u_eye.w * u_cloudLit.w;
  return texture(t_noise, p * .055 + vec2(t * .0011, t * .0004)).r * .68 + texture(t_noise, p * .19 + vec2(t * .0019, t * .0011)).g * .24 + texture(t_noise, p * .71 + vec2(t * .003, 0.)).g * .08; }
void main() {
  vec4 q = u_ivp * vec4(v_uv * 2. - 1., 1., 1.); vec3 d = normalize(q.xyz / q.w - u_eye.xyz), sun = u_sun.xyz;
  vec3 col = skyLight(d, sun);
  float c = dot(d, sun);
  vec3 disc = u_disc.rgb * smoothstep(u_disc.w, u_disc.w + .00006, c);
  float show = smoothstep(.015, .2, d.y);
  if (show > 0. && u_cloud.x > 0.) {
    vec2 p = d.xz / (d.y + .16) * 1.6; // a flat layer that bends down at the edges
    vec2 s = sun.xz / (sun.y + .3) * .42;
    float n = puff(p), m = puff(p + s), cut = 1. - u_cloud.x;
    float body = smoothstep(cut, cut + u_cloud.y, n) * show;
    float lit = clamp((n - m) * 4.2 + .5, 0., 1.); // thinner towards the sun means lit from there
    vec3 cc = mix(u_cloudDark.rgb, u_cloudLit.rgb, lit) * u_glow.w;
    cc += u_glow.rgb * u_glow.w * pow(max(c, 0.), 12.) * (1.2 - body) * 1.1; // bright rim near the sun
    cc = mix(col, cc, smoothstep(.02, .3, d.y) * .75 + .2);
    col = mix(col, cc, body * .92); disc *= 1. - body * .95;
  }
  col += disc;
  if (d.y < 0.) col *= mix(1., .55, clamp(-d.y * 5., 0., 1.));
  o_col = vec4(squeeze(col), 1.);
}`;

export const DUST_VS = HEAD + FRAME + SHADOW + SOFT + `
layout(location=0) in vec4 a_at;     // place, size
layout(location=1) in vec4 a_go;     // stretch direction and length, turn
layout(location=2) in vec4 a_tint;   // colour, how solid
layout(location=3) in vec4 a_kind;   // 0 dust, 1 spark; seed
out vec2 v_p; out vec4 v_c; out vec2 v_k;
void main() {
  vec2 q = vec2(gl_VertexID & 1, gl_VertexID >> 1) * 2. - 1.; vec3 r = u_right.xyz, u = u_upv.xyz, p = a_at.xyz;
  if (a_kind.x > .5) { // sparks are drawn out along the way they fly
    vec3 see = normalize(u_eye.xyz - p), g = a_go.xyz, s = normalize(cross(g, see) + 1e-5);
    float w = max(a_at.w, distance(p, u_eye.xyz) * u_screen.z * .7);
    p += s * q.x * w + g * q.y;
    v_c = vec4(a_tint.rgb * min(1., a_at.w / w), a_tint.a);
  } else {
    float a = a_go.w, c = cos(a), s = sin(a); vec2 t = vec2(q.x * c - q.y * s, q.x * s + q.y * c);
    p += (r * t.x + u * t.y) * a_at.w;
    float sun = sunAt(a_at.xyz + u_sun.xyz * .1, vec3(0., 1., 0.), 1.);
    float ahead = pow(max(dot(normalize(p - u_eye.xyz), u_sun.xyz), 0.), 6.); // dust glows when the sun is behind it
    v_c = vec4(a_tint.rgb * (u_sunCol.rgb * sun * (.38 + ahead * 1.2) + softLight(vec3(0., 1., 0.))), a_tint.a);
  }
  v_p = q; v_k = a_kind.xy; gl_Position = u_vp * vec4(p, 1.);
  if (a_kind.x < .5) { // stand a little nearer, so the flat sprite is not sliced by the ground it rolls over
    vec4 c = u_vp * vec4(p + normalize(u_eye.xyz - p) * min(a_at.w * .8, distance(p, u_eye.xyz) * .5), 1.); gl_Position.z = c.z / c.w * gl_Position.w;
  }
}`;
export const DUST_FS = HEAD + '//DEFINES\n' + SQUEEZE + `
in vec2 v_p; in vec4 v_c; in vec2 v_k;
layout(location=0) out vec4 o_col;
uniform sampler2D t_noise;
void main() {
  float d = dot(v_p, v_p); if (d > 1.) discard;
  float f = 1. - d; f *= f;
  if (v_k.x > .5) { o_col = vec4(squeeze(v_c.rgb * f * v_c.a * 3.), 0.); return; }
  float n = texture(t_noise, v_p * .11 + v_k.y).r; f *= smoothstep(.2, .75, n + f * .35);
  float a = f * v_c.a; o_col = vec4(squeeze(v_c.rgb) * a, a);
}`;

// First bloom step: average 4 blocks, keep what is brighter than the wall in sunshine.
export const BRIGHT_FS = HEAD + '//DEFINES\n' + SQUEEZE + `
in vec2 v_uv; layout(location=0) out vec4 o_col; uniform sampler2D t_src; uniform vec4 u_px; // pixel size, start, softness
void main() {
  vec3 c = vec3(0.);
  for (int i = 0; i < 4; i++) { vec3 s = unsqueeze(texture(t_src, v_uv + u_px.xy * (vec2(i & 1, i >> 1) * 2. - 1.)).rgb); float m = max(s.r, max(s.g, s.b)); c += min(s, vec3(12.)) * smoothstep(u_px.z, u_px.z + u_px.w, m) / (1. + m * .15); }
  o_col = vec4(c * .25, 1.);
}`;
export const BLUR_FS = HEAD + `
in vec2 v_uv; layout(location=0) out vec4 o_col; uniform sampler2D t_src; uniform vec4 u_px; // xy step, z strength
void main() {
  vec3 c = texture(t_src, v_uv).rgb * 4.;
  c += (texture(t_src, v_uv + u_px.xy).rgb + texture(t_src, v_uv - u_px.xy).rgb + texture(t_src, v_uv + u_px.xy * vec2(1., -1.)).rgb + texture(t_src, v_uv - u_px.xy * vec2(1., -1.)).rgb);
  c += 2. * (texture(t_src, v_uv + vec2(u_px.x * 1.5, 0.)).rgb + texture(t_src, v_uv - vec2(u_px.x * 1.5, 0.)).rgb + texture(t_src, v_uv + vec2(0., u_px.y * 1.5)).rgb + texture(t_src, v_uv - vec2(0., u_px.y * 1.5)).rgb);
  o_col = vec4(c / 16. * u_px.z, 1.);
}`;

// The film: exposure, curve, colour, soft dark corners, and out to the screen as sRGB.
export const FILM_FS = HEAD + '//DEFINES\n' + SQUEEZE + `
in vec2 v_uv; layout(location=0) out vec4 o_col;
uniform sampler2D t_src, t_bloom;
uniform vec4 u_px;      // pixel size of the picture, sharpen, bloom
uniform vec4 u_curve;   // contrast, shoulder, b, c
uniform vec4 u_look;    // exposure, saturation, vignette, width/height
uniform vec4 u_tintLo, u_tintHi;
void main() {
  vec3 c = texture(t_src, v_uv).rgb;
  if (u_px.z > 0.) { // a drawn-smaller picture gets a little of its bite back, never past its neighbours
    vec3 l = texture(t_src, v_uv - vec2(u_px.x, 0.)).rgb, r = texture(t_src, v_uv + vec2(u_px.x, 0.)).rgb, d = texture(t_src, v_uv - vec2(0., u_px.y)).rgb, u = texture(t_src, v_uv + vec2(0., u_px.y)).rgb;
    vec3 lo = min(c, min(min(l, r), min(d, u))), hi = max(c, max(max(l, r), max(d, u)));
    c = clamp(c + (c - (l + r + d + u) * .25) * u_px.z, lo, hi);
  }
  c = unsqueeze(c) + texture(t_bloom, v_uv).rgb * u_px.w;
  vec2 q = (v_uv - .5) * vec2(min(u_look.w, 1.6), 1.); c *= u_look.x * (1. - u_look.z * smoothstep(.15, 1.1, dot(q, q) * 1.6));
  // very bright colours lean towards white, as on film
  float g = dot(c, vec3(.2126, .7152, .0722)); c = mix(c, vec3(g), .06 + .22 * smoothstep(1., 9., g)); c = max(mix(vec3(g), c, u_look.y), 0.);
  vec3 x = pow(c, vec3(u_curve.x)); c = x / (pow(x, vec3(u_curve.y)) * u_curve.z + u_curve.w);
  c = clamp(c, 0., 1.); g = dot(c, vec3(.2126, .7152, .0722));
  c *= mix(u_tintLo.rgb, u_tintHi.rgb, smoothstep(0., .8, g));
  c = clamp(c, 0., 1.); c = mix(c * 12.92, 1.055 * pow(c, vec3(1. / 2.4)) - .055, step(.0031308, c));
  o_col = vec4(c + (grain(gl_FragCoord.xy) - .5) / 255., 1.);
}`;
