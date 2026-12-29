// A pretend run for one trick on flat ground: makes the state S the simulation would make.
// Used by the trick book (A.preview) and by the tests.
import { clamp, smooth, quat, PI } from '../core/math.js';

const G = 9.81;
export const blankState = () => ({
  time: 0, mode: 'ride', modeT: 0, pos: [0, 0, 0], rot: [0, 0, 0, 1], vel: [0, 0, 0], spin: 0, speed: 0, stance: 'regular', travel: 1, pop: -1,
  ground: { n: [0, 1, 0], mat: 'concrete', slope: 0, vert: false, wall: false }, crouch: 0, lean: 0, brake: 0, tuck: 0, push: null, load: 1,
  land: { t: 9, v: 0, quality: 'clean' }, popT: 9, air: null, trick: null, grind: null, balance: 0, balanceV: 0, hold: null, walk: null, board: 'feet', boardT: 9, bail: null, special: 0,
});
/** Which way he rolls and which end pops, from the trick's own name. */
export function startOf(def) {
  const id = def.id;
  if (/^nollie|^gingersnap|^helipop|^ghetto-bird/.test(id)) return { travel: 1, pop: 1 };
  if (/^fakie|cab|^caballerial/.test(id)) return { travel: -1, pop: -1 };
  if (/^switch/.test(id)) return { travel: -1, pop: 1 };
  return { travel: 1, pop: -1 };
}

/** def: a trick. opt: side (1 rail on his left), stance, balance(t), quality. Gives {dur, at(t) -> S}. */
export function stage(def, opt = {}) {
  const mv = def.move || {}, start = startOf(def), stance = opt.stance || 'regular', sx = stance === 'goofy' ? -1 : 1, v = opt.speed ?? 3.2;
  const fam = def.family, grind = fam === 'grind' || fam === 'slide', lip = fam === 'lip' || fam === 'plant', foot = fam === 'footplant', still = fam === 'manual' || fam === 'freestyle';
  const long = (fam === 'grab' || fam === 'air') && def.id !== 'ollie-airwalk';
  const T = opt.air || (long ? 1.35 : /triple/.test(def.id) ? 0.84 : /double|360|540|gazelle|big/.test(def.id) ? 0.72 : 0.62);
  const rideT = 0.45, pop = rideT + 0.45, body = -(mv.body ?? 0) * sx * PI / 180;
  const base = o => Object.assign(blankState(), { stance, ...start, speed: v, vel: [0, 0, 0] }, o);
  const spinOf = u => { const x = clamp((u - 0.04) / 0.86); return x * x * (3 - 2 * x) * 0.35 + x * 0.65; };
  const shown = opt.height ?? (long ? 0.42 : 1); // big airs are shown lower than they are, to stay in the picture
  const jump = (t, H) => { // t from the pop
    const vy = G * T / 2, y = (vy * t - G * t * t / 2) * shown, u = t / T;
    const S = base({ time: H, mode: 'air', modeT: t, popT: long && !opt.popped ? 9 : t, load: 0, ground: null });
    S.pos = [0, y, 0]; S.rot = quat.y(body * spinOf(u)); S.vel = [0, (vy - G * t) * shown, 0]; S.spin = body * (spinOf(u + 0.01) - spinOf(u - 0.01)) / (0.02 * T);
    S.air = { t, height: y, peak: vy * vy / 2 / G, body: (mv.body || 0) * spinOf(u), left: T - t };
    if (fam === 'grab') {
      if (t > 0.16 && t < T - 0.24) S.trick = { def, t: t - 0.16, dur: 0.22, p: clamp((t - 0.16) / 0.22), caught: t > 0.38, hold: true, kind: 'grab' };
    } else if (mv.roll !== undefined || long) {
      const s = mv.late ? 0.40 * T : long ? 0.06 : 0, d = mv.dur || (mv.late ? 0.40 * T : long ? T * 0.86 : T * 0.68), p = (t - s) / d;
      if (p < 1) S.trick = { def, t: Math.max(0, t - s), dur: d, p: clamp(p), caught: false, hold: false, kind: mv.late ? 'late' : 'flip' };
    }
    return S;
  };
  const landed = (t, H) => {
    const half = Math.round(Math.abs(mv.body || 0) / 180) % 2 === 1, S = base({ time: H, modeT: t, popT: t + T, land: { t, v: G * T / 2 * (long ? 0.7 : 1), quality: opt.quality || 'clean' } });
    S.rot = quat.y(body); if (half) S.travel = -S.travel;
    S.load = 1 + 1.6 * Math.exp(-t * 9) * smooth(0, 0.05, t); return S;
  };
  if (SCENES[def.id]) return SCENES[def.id](def, { base, start, sx, v });
  if (grind) {
    const side = (opt.side || (mv.approach === 'frontside' ? -1 : 1) * sx), hold = 1.7, y0 = 0.42, up = 0.44, g0 = pop + up, end = g0 + hold, off = 0.36;
    const fly = (t, q, vy, y, left, peak) => { const S = base({ time: t, mode: 'air', modeT: q, popT: q, load: 0, ground: null }), h = vy * q - G * q * q / 2; S.pos = [0, Math.max(0, y + h), 0]; S.vel = [0, vy - G * q, 0]; S.air = { t: q, height: h, peak, body: 0, left }; return S; };
    return { dur: end + 1.2, rail: { y: y0 }, start, at(t) {
      if (t < pop) return base({ time: t, crouch: clamp((t - rideT) / 0.42) });
      if (t < g0) return fly(t, t - pop, (y0 + G * up * up / 2) / up, 0, g0 - t, y0 + 0.08);
      if (t < end) { const q = t - g0, S = base({ time: t, mode: 'grind', modeT: q, popT: t - pop }); S.pos = [0, y0, 0]; S.balance = opt.balance?.(q) ?? 0.35 * Math.sin(q * 3.1) * smooth(0.1, 0.6, q); S.grind = { def, edge: null, u: 0, side, entry: 0, balance: S.balance, t: q }; return S; }
      if (t < end + off) return fly(t, t - end, G * off / 2 - y0 / off, y0, end + off - t, 0.03);
      const q = t - end - off; return base({ time: t, modeT: q, popT: q + off, land: { t: q, v: 2.7, quality: 'clean' } });
    } };
  }
  if (foot && mv.balance.includes('ground')) {
    const a = 0.7, off = 0.2, F = 0.72, tr = (t, p) => ({ def, t, dur: 0.75, p, caught: false, hold: false, kind: 'foot' });
    return { dur: a + off + F + 0.95, start, at(t) {
      if (t < a) return base({ time: t });
      if (t < a + off) return base({ time: t, crouch: smooth(0, off, t - a) * 0.8, trick: tr(t - a, 0.25 * (t - a) / off) });
      const q = t - a - off; if (q < F) { const S = jump(q * T / F, t); S.trick = tr(q + off, clamp(0.25 + 0.75 * q / 0.5)); return S; }
      return landed(q - F, t);
    } };
  }
  if (lip || foot || still) {
    const mode0 = fam === 'freestyle' ? 'stance' : '';
    const timed = mode0 === 'stance' && (mv.holds === false || mv.roll !== undefined || mv.shuv !== undefined), hold = timed ? 0.95 : fam === 'plant' ? 2.0 : foot ? 1.4 : 2.6, a = 0.6, mode = fam === 'plant' || foot ? 'plant' : fam === 'lip' ? 'lip' : fam === 'manual' ? 'manual' : 'stance';
    return { dur: a + hold + 0.9, start, lip, at(t) {
      const S = base({ time: t, speed: lip || foot || mode === 'stance' ? 0.6 : v });
      if (t > a && t < a + hold) { const q = t - a; S.mode = mode; S.modeT = q; S.hold = { def, t: q, dur: timed ? 0.95 : 0 }; S.balance = opt.balance?.(q) ?? 0.3 * Math.sin(q * 2.7) * smooth(0.2, 0.8, q); }
      else if (t >= a + hold) { S.modeT = t - a - hold; S.land = { t: S.modeT, v: 1.2, quality: 'clean' }; }
      return S;
    } };
  }
  return { dur: pop + T + 0.95, start, at(t) {
    if (t < pop) return base({ time: t, crouch: clamp((t - rideT) / 0.42) });
    return t < pop + T ? jump(t - pop, t) : landed(t - pop - T, t);
  } };
}

// --- moves that are not a jump: each shown on a small scene of its own
const G2 = G / 2;
/** Walks or stands, then puts the board under the feet in the air and lands rolling. run: speed on foot. ledge: height he jumps from. */
const jumpOn = (run, ledge) => (def, { base, start }) => {
  const a = 1.0, up = 0.10, d = 0.24, vy = 2.4, F = (vy + Math.sqrt(vy * vy + 2 * G * ledge)) / G, end = a + F;
  return { dur: end + 1.1, start, ledge, at(t) {
    const q = t - a, y = ledge + vy * q - G2 * q * q, walk = { speed: run, yaw: 0, air: false, run: run > 2.5 };
    if (t < a) return base({ time: t, mode: 'walk', modeT: t + 2, pos: [0, ledge, 0], speed: run, vel: [0, 0, run], walk, board: 'hand', boardT: 9 });
    if (t < end) {
      const S = base({ time: t, pos: [0, Math.max(0, y), 0], vel: [0, vy - G * q, run], speed: run, load: 0, ground: null });
      if (q < up + d) return Object.assign(S, { mode: 'walk', modeT: q, walk: { ...walk, air: true }, board: q < up ? 'hand' : 'drop', boardT: q < up ? 9 : q - up });
      return Object.assign(S, { mode: 'air', modeT: q - up - d, air: { t: q - up - d, height: y - ledge, peak: 0.2, body: 0, left: end - t } });
    }
    return base({ time: t, modeT: t - end, speed: Math.max(1, run), land: { t: t - end, v: 3 + ledge * 1.5, quality: 'clean' }, load: 1 + 1.6 * Math.exp(-(t - end) * 9) });
  } };
};
const SCENES = {
  powerslide: (def, { base, start, sx }) => ({ dur: 2.8, start, at(t) { const k = smooth(0.6, 0.85, t) * (1 - smooth(1.6, 1.95, t)); return base({ time: t, modeT: t, vel: [0, 0, 3.4 - t * 0.5], speed: 3.4 - t * 0.5, brake: k, slide: -k * sx }); } }),
  revert: (def, { base, start, sx }) => ({ dur: 2.4, start, at(t) { const r = clamp((t - 0.8) / 0.46), a = -sx * Math.PI * r * r * (3 - 2 * r); return base({ time: t, modeT: t, vel: [0, 0, 3], rot: quat.y(a), travel: r >= 1 ? -1 : 1, slip: r >= 1 ? 0 : a, revert: r > 0 && r < 1 ? { t: t - 0.8, dur: 0.46, dir: -sx } : null }); } }),
  kickturn: (def, { base, start, sx }) => ({ dur: 2.6, start, at(t) { const r = clamp((t - 0.7) / 0.75), e = r * r * (3 - 2 * r), w = r > 0 && r < 1 ? Math.PI / 0.75 * 6 * r * (1 - r) : 0; return base({ time: t, modeT: t, speed: 0.7, vel: [0, 0, 0], rot: quat.y(-sx * Math.PI * e), spin: -sx * w }); } }),
  'drop-in': (def, { base, start }) => { const a = 1.1, d = 0.5, k = 64 * PI / 180; return { dur: a + d + 0.9, start, lip: true, at(t) {
    const s = clamp((t - a) / d), e = s * s * (3 - 2 * s), after = Math.max(0, t - a - d), run = 0.62 * e + after * 0.5, y = -Math.sin(k * e) * run - 0.02, z = Math.cos(k * e) * run * 0.6;
    return base({ time: t, modeT: t, pos: [0, y, -0.30 - z], rot: quat.mul(quat.y(PI), quat.x(k * e)), speed: s * 3, vel: [0, -2 * s, -1 * s], load: 1, drop: s < 1 ? { t: s * d, dur: d, kind: 'drop-in', wait: true } : null, land: s >= 1 ? { t: after, v: 1.5, quality: 'clean' } : { t: 9, v: 0, quality: 'clean' } });
  } }; },
  wallride: (def, { base, start }) => { const a = 0.6, up = 0.26, w = 1.0, dn = 0.30, turned = f => quat.z(f * PI / 2); return { dur: a + up + w + dn + 0.9, start, at(t) {
    const q = t - a, y = 0.25 + 0.55 * Math.sin(PI * clamp((q - up * 0.5) / (w + up)));
    if (q < 0) return base({ time: t, modeT: t, crouch: clamp((t - 0.2) / 0.35) });
    if (q < up) return base({ time: t, mode: 'air', modeT: q, popT: q, pos: [0, y * q / up, 0], rot: turned(smooth(0, up, q)), vel: [0, 1.5, 3], load: 0, ground: null, air: { t: q, height: y * q / up, peak: 0.3, body: 0, left: up - q } });
    if (q < up + w) return base({ time: t, mode: 'wall', modeT: q - up, pos: [0, y, 0], rot: turned(1), vel: [0, 0, 3], load: 0.8, wall: { t: q - up, side: 1 } });
    const k = q - up - w; if (k < dn) return base({ time: t, mode: 'air', modeT: k, popT: 9, pos: [0, 0.3 * (1 - (k / dn) ** 2), 0], rot: turned(1 - smooth(0, dn, k)), vel: [0, -1.5, 3], load: 0, ground: null, air: { t: k, height: 0, peak: 0, body: 0, left: dn - k } });
    return base({ time: t, modeT: k - dn, land: { t: k - dn, v: 2.4, quality: 'clean' } });
  } }; },
  'acid-drop': (def, { base, start }) => { const a = 0.6, h = 0.9, F = Math.sqrt(2 * h / G); return { dur: a + F + 1.1, start, ledge: h, at(t) { const q = t - a; if (q < 0) return base({ time: t, modeT: t, pos: [0, h, 0] });
    if (q < F) return base({ time: t, mode: 'air', modeT: q, pos: [0, h - G2 * q * q, 0], vel: [0, -G * q, 3], load: 0, ground: null, air: { t: q, height: -G2 * q * q, peak: 0, body: 0, left: F - q } });
    return base({ time: t, modeT: q - F, land: { t: q - F, v: G * F, quality: 'clean' } }); } }; },
  firecracker: (def, { base, start }) => ({ dur: 2.4, start, at(t) { const n = clamp((t - 0.6) / 0.16, 0, 5), i = Math.floor(n), f = n - i, y = 0.17 * 5 - 0.17 * (i + f * f); return base({ time: t, modeT: t, pos: [0, y, 0], load: n > 0 && n < 5 ? 1.6 * f : 1, drop: n > 0 && n < 5 ? { t: 0.4, dur: 1, kind: 'stairs' } : null, land: n >= 5 ? { t: t - 1.4, v: 1.6, quality: 'clean' } : { t: 9, v: 0, quality: 'clean' } }); } }),
  'bomb-drop': jumpOn(0, 0.9), caveman: jumpOn(3.2, 0),
};
