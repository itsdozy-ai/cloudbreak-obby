// Off the board: falling, getting up, walking, jumping, climbing, and the board going to the hand and back under the feet.
import { v3, quat, smooth } from '../core/math.js';
import { UP, clamp, damp, wrapAngle, yawOf, dirOf, hermite, mode, board, shift, publish, ahead } from './mover.js';
import { takeoff } from './air.js';
import { startDrop, endHold } from './ride.js';

const { dot, cross, norm, flat, mad } = v3;

export function clear(m) {
  const { S } = m; if (S.hold && S.mode === 'manual') endHold(m);
  if (S.grind) m.bus.emit('grindEnd', { def: S.grind.def, t: S.grind.t, pos: [...S.pos] });
  if (S.lip) m.bus.emit('lipEnd', { def: S.hold && S.hold.def });
  if (m.slideOn) { m.slideOn = false; m.bus.emit('slide', { on: false }); }
  Object.assign(S, { air: null, trick: null, grind: null, hold: null, lip: null, push: null, drop: null, revert: null, wall: null, climb: null, ground: null, crouch: 0, brake: 0, tuck: 0, slip: 0, slide: 0, pump: 0, lean: 0, balance: 0, balanceV: 0, spin: 0, plan: null });
  Object.assign(m, { fly: null, guide: null, wall: null, queue: null, next: null, lipPop: null, want: null, foot: null, charge: 0, bufHeld: false, slip: 0, turn: 0, away: false, pivoting: false, sliding: false, rough: 0, bodyTo: 0, late: 0, backT: 0, noLock: 0.2 });
}

// --- falling

/** A fall. `on`: the surface it happened on. The lead runs the ragdoll and calls sim.getup(R.lying) when it lies still;
 *  meanwhile a plain sliding point is kept here, so the game also works without. */
export function bail(m, cause, on) {
  const { S } = m; if (S.mode === 'bail') return; if (m.boss && m.boss.never) return carryOn(m, cause, on);
  const u = m.n, vert = !!(m.fly && m.fly.plan && m.fly.plan.kind === 'vert') || (on && on.n && on.n[1] < 0.75) || (S.ground && S.ground.n && S.ground.n[1] < 0.75);
  const spin = v3.add(v3.mul(u, clamp((m.fly ? m.fly.w : S.spin) * 0.6, -8, 8)), v3.mul(cross(UP, S.vel), cause === 'wall' ? -0.25 : 0.35));
  const vel = [...S.vel], v = v3.len(vel); clear(m); S.walk = null;
  m.hurry = false; m.fallN = on && on.n ? [...on.n] : [...u]; m.vel = [...vel]; m.tracked = -9; if (!on) m.p = [...m.p];
  if (cause === 'wall') { const d = norm([vel[0], 0, vel[2]]); m.vel = mad(vel, d, -v * 1.12); }
  mode(m, 'bail'); board(m, 'loose');
  // On a ramp skaters drop to their knee pads and slide down.
  S.bail = { t: 0, cause, vel: [...m.vel], spin, knee: vert && cause !== 'slam', n: m.fallN };
  m.bus.emit('bail', { cause, v, pos: [...S.pos] });
}
/** With the power never to fall: he stays on the board and rolls on. */
function carryOn(m, cause, on) {
  const { S, W } = m, h = W.hit; if (S.mode === 'walk') return; const v = [...(on && on.n ? S.vel : m.vel)], k = cause === 'wall' ? 0.25 : 1, fast = Math.hypot(v[0], v[2]); m.yaw = yawOf(fast > 0.6 ? [v[0], 0, v[2]] : ahead(m)); clear(m);
  const p = m.p, ground = v[1] < 2 && W.cast(p[0], p[1] + 0.8, p[2], 0, -1, 0, 1.2) && h.ny > 0.3; m.wv = [v[0] * k, 0, v[2] * k]; m.vy = Math.max(0, v[1]); m.air = !ground; m.groundN = null;
  if (ground) { m.p = [h.x, h.y, h.z]; m.groundN = [h.nx, h.ny, h.nz]; m.mat = h.mat; } mount(m); S.land = { t: 0, v: 1, quality: 'sketchy' };
}
export function bailStep(m, I, dt) {
  const { S, T, W } = m, B = S.bail, h = W.hit; B.t += dt;
  if (S.time - m.tracked > 0.1) {
    const n = m.fallN; m.vel[1] -= T.g * dt; const q = mad(m.p, m.vel, dt);
    const d = v3.sub(q, m.p), l = v3.len(d);
    if (W.cast(q[0] + n[0] * 0.5, q[1] + n[1] * 0.5, q[2] + n[2] * 0.5, -n[0], -n[1], -n[2], 0.52) && h.ny > -0.2) {
      const k = [h.nx, h.ny, h.nz], into = dot(m.vel, k), to = [h.x, h.y, h.z]; if (v3.dist(to, q) > 0.08) { m.p = q; shift(m, to, m.q, null, 14); } else m.p = to; m.fallN = norm(v3.lerp(n, k, 0.5));
      if (into < 0) { m.vel = mad(m.vel, k, -into); const v = v3.len(m.vel), rub = (B.knee ? 0.30 : 0.62) * T.g * dt * clamp(k[1] + Math.abs(into) * 2, 0.1, 6); m.vel = v3.mul(m.vel, v > rub ? 1 - rub / v : 0); }
    } else if (l > 1e-6 && W.cast(m.p[0] + n[0] * 0.05, m.p[1] + n[1] * 0.05, m.p[2] + n[2] * 0.05, d[0] / l, d[1] / l, d[2] / l, l + 0.15)) {
      const k = [h.nx, h.ny, h.nz], into = dot(m.vel, k); if (into < 0) m.vel = mad(m.vel, k, -into * 1.2); if (k[1] > 0.3) { m.p = [h.x, h.y, h.z]; m.fallN = k; }
    } else { m.p = q; m.fallN = norm(v3.lerp(n, UP, 0.02)); }
    S.vel = [...m.vel]; S.speed = v3.len(m.vel);
    const go = flat(m.vel, m.fallN); if (v3.len(go) > 0.6) m.q = quat.slerp(m.q, quat.look(norm(go), m.fallN), clamp(dt * 9, 0, 1)); else m.q = quat.slerp(m.q, quat.look(flat(ahead(m), m.fallN), m.fallN), clamp(dt * 9, 0, 1));
    if (B.t > T.bail.longest || (B.t > 1.3 && S.speed < 0.35)) return getup(m);
  } else if (B.t > 9) return getup(m);
  if (B.t > T.bail.least && (I.pressed.board || I.pressed.ollie)) { m.hurry = I.pressed.board; getup(m); }
}
export function getup(m, lying) {
  const { S, W } = m; if (S.mode !== 'bail') return;
  let p = lying ? [...lying.pos] : [...m.p], yaw = lying ? lying.yaw : yawOf(ahead(m)); const h = W.hit;
  if (W.cast(p[0], p[1] + 0.8, p[2], 0, -1, 0, 3) && h.ny > 0.1) p = [h.x, h.y, h.z];
  S.bail = null; m.p = p; m.yaw = yaw; m.wv = [0, 0, 0]; m.vy = 0; m.n = [...UP]; m.q = quat.y(yaw); m.vel = [0, 0, 0]; S.vel = [0, 0, 0]; S.speed = 0;
  publish(m, 0, true); mode(m, 'getup'); S.walk = { speed: 0, yaw, air: false, run: false }; m.bus.emit('getup', { faceUp: lying ? lying.faceUp : true });
}
export function getupStep(m, I, dt) {
  const { S, T } = m; if (I.pressed.board) m.hurry = true; // the board comes at once: S.blink
  if (S.modeT > (m.hurry ? 0.08 : 0.45) && S.board === 'loose') { S.blink = m.hurry; board(m, 'fly'); }
  if (S.board === 'fly' && S.boardT > (S.blink ? 0.2 : 0.5)) { S.blink = false; board(m, 'hand'); m.bus.emit('boardHand', {}); }
  if (S.modeT > T.bail.getup * (m.hurry ? 0.75 : 1) && S.board === 'hand') { mode(m, 'walk'); m.steps = 0; if (m.hurry) { m.hurry = false; drop(m); } }
}

// --- the board button

export function boardButton(m, I) {
  const { S } = m;
  if (S.mode === 'bail' || S.mode === 'getup') return;
  const quick = S.time - (m.asked ?? -9) < 0.75; m.asked = S.time; if (quick && S.mode !== 'walk' && m.got) return; // pressed again and again to get on: once on, he stays on
  m.got = S.mode === 'walk';
  if (S.mode === 'walk') { if (S.board === 'hand') drop(m); else if (S.board === 'loose') { S.blink = true; board(m, 'fly'); } return; }
  // stepping off: the tail is stepped on and the board jumps up into the hand
  const vel = m.fly ? [...m.vel] : [...S.vel], flying = !!m.fly || ['grind', 'lip', 'plant', 'wall'].includes(S.mode), k = Math.hypot(vel[0], vel[2]);
  const run = k > 0.05 ? v3.mul([vel[0], 0, vel[2]], Math.min(k * 0.85, 4.6) / k) : [0, 0, 0], face = flat(ahead(m), UP), dir = k > 0.8 ? run : v3.len(face) > 0.2 ? v3.mul(face, S.travel) : [-m.n[0], 0, -m.n[2]];
  const n = m.n; clear(m); m.yaw = yawOf(dir); m.wv = run; m.vy = flying ? vel[1] : Math.min(vel[1], 1.5); m.air = flying; m.fell = m.p[1]; m.n = [...UP]; m.steps = 0;
  shift(m, flying ? m.p : mad(m.p, n, n[1] < 0.6 ? 0.12 : 0), quat.y(m.yaw), null, S.travel < 0 ? 9 : 13); m.dpv = [0, 0, 0];
  mode(m, 'walk'); S.walk = { speed: Math.min(k, 4.6), yaw: m.yaw, air: flying, run: k > 2.5 }; board(m, 'hand'); m.bus.emit('boardHand', {}); void I;
}
function drop(m) { board(m, 'drop'); m.bus.emit('boardDown', {}); }

/** The board is under the feet: ride. */
function mount(m) {
  const { S } = m, d = dirOf(m.yaw), speed = Math.max(0, dot(m.wv, d)), air = m.air; S.walk = null; S.climb = null; board(m, 'feet'); m.n = [...UP]; S.travel = 1; S.pop = -1; m.q = quat.y(m.yaw); m.charge = 0;
  if (air) { m.vel = [m.wv[0], m.vy, m.wv[2]]; m.dir = d; m.v = speed; takeoff(m, { quiet: true }); m.bus.emit('dropIn', { kind: 'caveman' }); return; }
  // On a slope the board lies along it, not level.
  const n = m.groundN && m.groundN[1] > 0.3 ? [...m.groundN] : [...UP]; m.n = n; const along = norm(flat(d, n)); shift(m, m.p, quat.look(along, n), null, 12);
  m.dir = along; m.v = speed + 0.7; mode(m, 'ride'); S.modeT = 0; m.load = 1; m.loadNow = 1; S.ground = { n, mat: m.mat || 'concrete', slope: Math.acos(clamp(n[1], -1, 1)), vert: false, wall: false };
  // Put down on the coping, facing the ramp: drop in.
  for (const e of m.W.edgesNear(m.p, 0.55)) if (e.edge.type === 'coping' && Math.abs(e.p[1] - m.p[1]) < 0.15 && dot(m.W.edgeAt(e.edge, e.u).out, d) > 0.4 && startDrop(m, e.edge, e.u, { kind: 'drop-in' })) return;
}

// --- on foot

const touches = [];
export function walk(m, I, dt) {
  const { S, T, W } = m, K = T.walk, h = W.hit;
  if (S.board === 'fly' && S.boardT > (S.blink ? 0.2 : 0.45)) { S.blink = false; board(m, 'hand'); m.bus.emit('boardHand', {}); }
  if (S.board === 'drop' && S.boardT > K.drop) return mount(m);
  if (S.climb) return climbing(m, dt);
  const big = Math.min(1, Math.hypot(I.x, I.y)), want = big > 0.15 ? m.cam - Math.atan2(I.x, I.y) : null, run = big > 0.75;
  let top = big < 0.15 ? 0 : run ? K.run * (big * 0.6 + 0.4) : K.speed * (0.4 + big * 0.8);
  if (S.board === 'drop') top = Math.max(top, v3.len(m.wv)); // keep running onto it
  const dir = want === null ? [0, 0, 0] : dirOf(want), g = m.air ? null : m.groundN;
  let slide = null;
  if (g && g[1] < K.steep) { // a steep wall: climb slowly, or slip down
    const down = norm([g[0], 0, g[2]]), up = -dot(dir, down); if (big > 0.15 && up > 0.2) top = Math.min(top, K.slow * clamp(g[1] / K.steep + 0.25, 0, 1)); else slide = v3.mul(down, 1.5);
    if (g[1] < 0.16) slide = v3.mul(down, 1.0);
  }
  const goal = slide ? v3.add(v3.mul(dir, top * 0.5), slide) : v3.mul(dir, top), rate = m.air ? 1.6 : S.modeT < 0.6 && big < 0.15 ? 3.5 : K.quick;
  for (const i of [0, 2]) m.wv[i] = damp(m.wv[i], goal[i], rate, dt);
  const speed = Math.hypot(m.wv[0], m.wv[2]);
  if (want !== null) m.yaw += clamp(wrapAngle(want - m.yaw) * K.turn * dt, -11 * dt, 11 * dt);
  // walls
  let p = [m.p[0] + m.wv[0] * dt, m.p[1], m.p[2] + m.wv[2] * dt], held = 0;
  for (const c of [K.step + K.radius, 1.45]) {
    const k = W.sphere([p[0], p[1] + c, p[2]], K.radius, touches);
    for (let i = 0; i < k; i++) { const t = touches[i], f = [t.n[0], 0, t.n[2]], l = Math.hypot(f[0], f[2]); if (t.n[1] > 0.6 || t.n[1] < -0.8 || l < 0.3) continue; const a = Math.min(t.depth / l, 0.06); p[0] += f[0] / l * a; p[2] += f[2] / l * a; const into = (m.wv[0] * f[0] + m.wv[2] * f[2]) / l; if (into < 0) { m.wv[0] -= f[0] / l * into; m.wv[2] -= f[2] / l * into; held = Math.max(held, -into); } }
  }
  // floor: looked for from well above a step, so that what he stands against is seen as a wall and never walked into
  const deep = m.air ? Math.max(0.02, -m.vy * dt + 0.02) : 0.32, high = K.step + 0.01;
  const floor = (x, z, lift) => W.cast(x, p[1] + lift, z, 0, -1, 0, lift + deep) && h.ny > 0.12;
  let found = floor(p[0], p[2], K.step + 0.4);
  if (found && h.y - p[1] > high) { // too high to step on: along it, or no further
    const dx = p[0] - m.p[0], dz = p[2] - m.p[2]; let way = null;
    for (const a of [0.8, -0.8, 1.45, -1.45]) { const c = Math.cos(a), s = Math.sin(a), x = m.p[0] + (dx * c + dz * s) * c, z = m.p[2] + (dz * c - dx * s) * c; found = floor(x, z, K.step + 0.4); if (!found || h.y - p[1] <= high) { way = [x, z]; break; } }
    if (way) { p[0] = way[0]; p[2] = way[1]; } else { p[0] = m.p[0]; p[2] = m.p[2]; found = floor(p[0], p[2], K.step + 0.4); if (found && h.y - p[1] > high && !floor(p[0], p[2], K.step)) found = floor(p[0], p[2], K.step + 0.4); } // the last: he is in it already, and comes out on top
    held = Math.max(held, speed); m.wv[0] = (p[0] - m.p[0]) / dt; m.wv[2] = (p[2] - m.p[2]) / dt;
  }
  const fy = h.y, fn = found ? [h.nx, h.ny, h.nz] : null, rise = found ? clamp(-(m.wv[0] * h.nx + m.wv[2] * h.nz) / h.ny, -6, 6) : 0; // rise: how fast the ground comes up under him
  if (m.air) {
    m.vy -= T.g * dt; p[1] += m.vy * dt; if (m.vy < -0.1) m.fell = Math.max(m.fell || -1e9, p[1]);
    if (found && m.vy - Math.max(0, rise) <= 0.3 && p[1] <= fy + 0.03) {
      const v = -m.vy; m.air = false; settle(m, p, fy); m.groundN = fn; m.vy = 0; if (v > 9.6 && fn[1] > 0.6) { S.vel = [m.wv[0], -v, m.wv[2]]; m.p = p; return bail(m, 'fall', { n: fn }); }
      S.land = { t: 0, v, quality: 'clean' }; m.bus.emit('footstep', { foot: 'L', run: true, mat: h.mat }); m.wv = v3.mul(m.wv, v > 5 ? 0.5 : 0.9);
    }
  } else if (found) { // small steps are eased, not jumped
    settle(m, p, fy); m.groundN = fn; m.mat = h.mat;
  } else { m.air = true; m.vy = 0; m.groundN = null; m.fell = p[1]; }
  if (!m.air && I.pressed.ollie && S.board !== 'drop') { m.air = true; m.vy = Math.sqrt(2 * T.g * K.jump) + clamp(rise, 0, 2.5); m.groundN = null; if (g && g[1] < K.steep) { m.wv[0] += g[0] * 1.5; m.wv[2] += g[2] * 1.5; } }
  // up onto things: hold the stick against them
  if (big > 0.5 && (held > 0.5 || (g && g[1] < 0.8) || (m.air && held > 0.2))) { m.pressT = (m.pressT || 0) + dt; if (m.pressT > 0.12 && climbUp(m, p, dir)) return; } else m.pressT = 0;
  m.p = p; m.q = quat.y(m.yaw);
  S.vel = [m.wv[0], m.air ? m.vy : 0, m.wv[2]]; S.speed = speed; S.load = m.load = damp(m.load, m.air ? 0 : 1, 12, dt);
  S.walk = { speed, yaw: m.yaw, air: !!m.air, run: speed > 2.6 }; S.ground = m.air ? null : { n: m.groundN || UP, mat: m.mat, slope: 0, vert: false, wall: false };
  if (!m.air && speed > 0.3) { m.steps = (m.steps || 0) + speed * dt / (speed > 2.6 ? 1.15 : 0.72); if (m.steps > 1) { m.steps -= 1; m.stepL = !m.stepL; m.bus.emit('footstep', { foot: m.stepL ? 'L' : 'R', run: speed > 2.6, mat: m.mat }); } }
}
/** Feet to the height of the floor; what is more than a crumb is eased for the eye. */
function settle(m, p, fy) { if (Math.abs(fy - p[1]) > 0.05) { m.p = [...p]; shift(m, [p[0], fy, p[2]], m.q, null, 16); m.dpv = [0, 0, 0]; } p[1] = fy; }
function climbUp(m, p, dir) {
  const { S, T, W } = m, K = T.walk, h = W.hit;
  for (const d of [0.4, 0.65, 0.95, 1.3]) {
    const x = p[0] + dir[0] * d, z = p[2] + dir[2] * d;
    if (!W.cast(x, p[1] + K.climb + 0.3, z, 0, -1, 0, K.climb + 0.3) || h.ny < 0.9) continue;
    const up = h.y - p[1], to = [h.x, h.y, h.z]; if (up < K.step * 0.8 || up > K.climb) continue;
    if (W.sphere([x, to[1] + 0.95, z], 0.2, touches)) continue; // no room to stand
    const dur = K.climbTime * clamp(0.45 + up * 0.5, 0.6, 1.4); S.climb = { t: 0, dur, up, from: [...p], to }; m.air = false; m.vy = 0; m.wv = [0, 0, 0]; m.p = p; m.pressT = 0; m.yaw = Math.atan2(dir[0], dir[2]); return true;
  }
  return false;
}
function climbing(m, dt) {
  const { S } = m, C = S.climb; C.t = Math.min(C.dur, C.t + dt); const s = C.t / C.dur, y = smooth(0, 0.72, s), a = smooth(0.45, 1, s);
  m.p = [C.from[0] + (C.to[0] - C.from[0]) * a, C.from[1] + C.up * y, C.from[2] + (C.to[2] - C.from[2]) * a];
  const q = quat.y(m.yaw); m.q = quat.slerp(m.q, q, clamp(dt * 10, 0, 1)); S.vel = [0, C.up / C.dur, 0]; S.speed = 0.6; S.walk = { speed: 0.3, yaw: m.yaw, air: false, run: false };
  if (C.t >= C.dur) { S.climb = null; m.groundN = [...UP]; m.air = false; m.p = [...C.to]; }
}

// --- back to a good place

export function respawn(m, i) {
  const { S } = m; clear(m); let s;
  if (i === undefined || i === null) { const old = m.safe.filter(q => S.time - q.t > 0.8); s = old.pop() || nearest(m); if (s.p) s = { pos: s.p, yaw: s.yaw }; m.safe = []; }
  else s = m.spawns[(i % m.spawns.length + m.spawns.length) % m.spawns.length];
  put(m, s || { pos: [0, 0, 0], yaw: 0 });
}
/** Stands him somewhere, on the board. */
export function put(m, s) {
  const { S, W } = m; clear(m);
  let p = [...s.pos], n = [...UP]; if (W.cast(p[0], p[1] + 1, p[2], 0, -1, 0, 4) && W.hit.ny > 0.8) { p = [W.hit.x, W.hit.y, W.hit.z]; n = [W.hit.nx, W.hit.ny, W.hit.nz]; m.mat = W.hit.mat; }
  m.p = p; m.n = n; m.dir = norm(flat(dirOf(s.yaw || 0), n)); m.v = 0; m.vel = [0, 0, 0]; m.q = quat.look(m.dir, n); m.bendRate = 0; m.load = 1; m.loadNow = 1; m.soft = 15;
  Object.assign(S, { vel: [0, 0, 0], speed: 0, travel: 1, pop: -1, walk: null, bail: null, load: 1, land: { t: 9, v: 0, quality: 'clean' }, popT: 9, ground: { n, mat: m.mat || 'concrete', slope: 0, vert: false, wall: false } });
  m.hurry = false; m.foot = null; mode(m, 'ride'); S.modeT = 0; board(m, 'feet'); publish(m, 0, true); m.jumped = true; m.bus.emit('respawn', { pos: [...p], yaw: s.yaw || 0 });
}
function nearest(m) { let b = null, d = Infinity; for (const s of m.spawns) { const q = v3.dist(s.pos, m.S.pos); if (q < d) { d = q; b = s; } } return b || { pos: [0, 0, 0], yaw: 0 }; }
