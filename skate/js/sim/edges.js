// Things to grind and stall on: rails, ledges, curbs and coping. And walls to ride.
import { v3, quat, lerp } from '../core/math.js';
import { UP, clamp, damp, angleAbout, mode, shift, shownTurn, pick, balance, startBalance, ahead, deg } from './mover.js';
import { takeoff, back, bufferTrick } from './air.js';
import { startDrop, endHold } from './ride.js';
import { bail } from './foot.js';

const { dot, cross, norm, flat, mad } = v3;
const isLip = d => /^(lip|plant)$/.test(d.family), isGrind = d => /^(grind|slide)$/.test(d.family);

/** Locks onto an edge close by, when it makes sense. riding: coming up a ramp on the wheels. auto: landed on a rail by chance. */
export function lockNear(m, I, reach, riding = false, auto = false) {
  const { S, T, A, W, p } = m, vel = m.vel, total = v3.len(vel), vh = Math.hypot(vel[0], vel[2]); let best = null;
  if (m.noLock > 0) return false;
  for (const e of W.edgesNear(p, reach || A.reach)) {
    const E = e.edge, coping = E.type === 'coping', dy = p[1] - e.p[1], at = W.edgeAt(E, e.u), vt = dot(vel, at.tan);
    const stall = coping && (Math.abs(vt) < 1.3 || Math.abs(vt) < 0.42 * total);
    if (coping ? vel[1] > 4.4 : vel[1] > 0.9 && !auto) continue;            // still going up
    if (!riding && (dy < -A.below || dy > 0.34 + Math.max(0, -vel[1]) * 0.04)) continue;
    const away = Math.hypot(p[0] - e.p[0], p[2] - e.p[2]); if (coping && !riding && m.fly && m.fly.plan && away > 0.45) continue;
    if (!stall) {
      if (Math.abs(vt) < 0.7 || Math.abs(vt) < 0.34 * vh) continue;
      if (!E.closed && (vt > 0 ? E.length - e.u : e.u) < 0.18) continue;    // already past the end
    }
    if (!best || e.d < best.e.d) best = { e, vt, stall };
  }
  if (!best) return false;
  const { e, vt, stall } = best, at = W.edgeAt(e.edge, e.u);
  const face = ahead(m), side = sideOf(m, e, at, norm(v3.mul(at.tan, dot(face, at.tan) < 0 ? -1 : 1)));
  const angle = deg(Math.acos(clamp(Math.abs(dot(norm(flat(face, UP)), at.tan)), 0, 1)));
  const more = { edge: e.edge, angle, side, approach: (side > 0) === (S.stance !== 'goofy') ? 'backside' : 'frontside' };
  const special = m.want && (stall ? isLip(m.want.def) : isGrind(m.want.def)) ? m.want.def : null;
  if (!special && !I.grind && !auto) return false;
  const def = special || pick(m, stall ? 'lip' : 'grind', I.dir, m.taps.grind ? m.taps.grind.n : 1, more);
  if (!def) return false; m.want = null;
  if (S.trick) { if (S.trick.kind === 'grab') S.trick.hold = false; else if (S.trick.p < A.caught) { if (m.level === 'real') return false; } if (!S.trick.caught && S.trick.kind !== 'grab') m.bus.emit('catch', { def: S.trick.def }); }
  return stall ? startLip(m, e, def) : startGrind(m, e, at, def, vt, side);
}
/** +1 when the edge is to the rider's left, seen from where the skater came. z: the way the frame will point. */
function sideOf(m, e, at, z) {
  const x = cross(UP, z), from = m.fly ? m.fly.from : m.p; let s = dot(v3.sub(e.p, from), x);
  if (Math.abs(s) < 0.12 || e.edge.type === 'coping') { const o = -dot(at.out, x); if (Math.abs(o) > 0.3) s = o; }
  return s >= 0 ? 1 : -1;
}
function leave(m) { // tidy up whatever was going on
  const { S } = m; if (S.hold) endHold(m); m.fly = null; m.guide = null; m.lipPop = null; m.queue = null; m.next = null; m.foot = null; m.charge = 0; m.bodyTo = 0;
  S.air = null; S.trick = null; S.push = null; S.drop = null; S.revert = null; S.crouch = 0; m.slip = 0; S.slip = 0; S.slide = 0;
}

function startGrind(m, e, at, def, vt, side) {
  const { S, T } = m, vh = Math.hypot(m.vel[0], m.vel[2]), z = v3.mul(at.tan, dot(ahead(m), at.tan) < 0 ? -1 : 1), q = quat.look(z, norm(flat(at.up, z)));
  const entry = angleAbout(z, ahead(m), at.up), was = shownTurn(m); leave(m);
  m.along = Math.sign(vt) * Math.min(lerp(Math.abs(vt), vh, 0.4), vh + 0.5); m.faces = dot(z, at.tan) < 0 ? -1 : 1;
  const vel = v3.mul(at.tan, m.along);
  shift(m, [...at.p], q, vel, T.grind.pull);
  m.dr = quat.toVec(quat.mul(quat.mul(was, quat.y(-entry)), quat.inv(q))); // the turn about the up is given by `entry`; only the tipping is softened here
  mode(m, 'grind'); S.travel = m.along * m.faces >= 0 ? 1 : -1;
  S.grind = { def, edge: e.edge, u: e.u, side, entry, balance: 0, t: 0 }; startBalance(m, clamp(entry * 0.15, -0.2, 0.2));
  m.n = norm(flat(at.up, z)); S.load = 1; S.vel = vel;
  S.ground = null; m.edgeMat = e.edge.mat || (e.edge.type === 'rail' || e.edge.type === 'coping' ? 'steel' : 'concrete');
  m.bus.emit('grindStart', { def, edge: e.edge, pos: [...at.p], mat: m.edgeMat });
  return true;
}
export function grind(m, I, dt) {
  const { S, T, A, W } = m, G = S.grind, E = G.edge, K = T.grind, at = W.edgeAt(E, G.u), dir = Math.sign(m.along) || 1; G.t += dt;
  const rub = (K[E.type] ?? 0.12) + (G.def.family === 'slide' ? K.slide : 0);
  m.along -= T.g * at.tan[1] * dt; m.along -= dir * Math.min(Math.abs(m.along), rub * T.g * Math.max(0.3, at.up[1]) * dt);
  if (I.pressed.grind && G.t < T.trick.twoTap && m.taps.grind.n === 2) { const d2 = pick(m, 'grind', I.dir, 2, { edge: E, angle: Math.abs(deg(G.entry)), side: G.side, approach: (G.side > 0) === (S.stance !== 'goofy') ? 'backside' : 'frontside' }); if (d2) G.def = d2; }
  const fell = balance(m, Math.abs(I.x) < 0.1 ? 0 : I.x, dt, G.t); G.balance = S.balance;
  let u = G.u + m.along * dt; const over = !E.closed && (u < 0 || u > E.length); if (E.closed) u = (u + E.length) % E.length;
  G.u = clamp(u, 0, E.length); const b = W.edgeAt(E, G.u), z = v3.mul(b.tan, m.faces);
  m.p = [...b.p]; m.n = norm(flat(b.up, z)); m.q = quat.look(z, m.n);
  const vel = v3.mul(b.tan, m.along); S.vel = vel; S.speed = Math.abs(m.along); S.travel = m.along * m.faces >= 0 ? 1 : -1; S.load = damp(S.load, 1, 8, dt); S.spin = 0; S.lean = damp(S.lean, S.balance * 0.5, 8, dt);
  // hop out
  if (I.ollie) m.charge += dt; S.crouch = m.charge > 0 ? clamp(m.charge / T.pop.charge, 0, 1) : damp(S.crouch, 0, 10, dt);
  if (I.pressed.flip) { m.next = { ...bufferTrick(m, 'flip', I), t: S.time + 0.35 }; return off(m, I, Math.max(0.4, S.crouch)); }
  if (I.released.ollie && m.charge > 0) return off(m, I, Math.max(0.15, S.crouch));
  if (over) return off(m, I, 0);
  if (fell) { if (A.softFall) { S.land = { t: 0, v: 1, quality: 'sketchy' }; return off(m, { ...I, x: 0 }, 0.05, true); } end(m); return bail(m, 'balance'); }
  if (Math.abs(m.along) < K.least && Math.abs(b.tan[1]) < 0.12) return off(m, I, 0, true);
}
function end(m) { const { S } = m, G = S.grind; if (!G) return; m.bus.emit('grindEnd', { def: G.def, t: G.t, pos: [...S.pos] }); S.grind = null; S.balance = 0; S.balanceV = 0; }
/** Leaves the edge: popped (power), pushed to a side, or simply because it ends. */
function off(m, I, power, step = false) {
  const { S, T, W } = m, G = S.grind, E = G.edge, at = W.edgeAt(E, G.u), dir = Math.sign(m.along) || 1, out = [at.out[0], 0, at.out[2]], next = m.next;
  end(m); m.noLock = T.grind.again; m.charge = 0; S.crouch = 0;
  const way = v3.mul(at.tan, dir), right = norm(cross(way, UP)), coping = E.type === 'coping', x = Math.abs(I.x) > 0.4 ? Math.sign(I.x) : 0;
  // Which side: the stick, else away from the solid, else back to where the skater came from.
  let to = x ? v3.mul(right, x) : dot(out, out) > 0.3 ? norm(out) : v3.mul(cross(UP, v3.mul(at.tan, m.faces)), -G.side);
  if (power || step) {
    if (coping && dot(to, out) > 0) { // back into the ramp
      m.n = [...UP]; m.dir = way; m.v = Math.abs(m.along);
      if (!power || step) { m.v = Math.max(m.v, 0.6); if (startDrop(m, E, G.u, { kind: 'drop-in' })) return; }
      m.vel = v3.add(v3.mul(at.tan, m.along), v3.mul(out, 0.6)); m.vel[1] += Math.sqrt(2 * T.g * lerp(...T.pop.grind, power));
      const plan = back(m, { edge: E, u: G.u }); if (plan) { takeoff(m, { popped: true, power, plan }); m.fly.used = true; m.next = next; return; }
    }
    const h = power ? lerp(...T.pop.grind, power) : 0.06;
    m.vel = mad(v3.mul(at.tan, m.along), to, coping ? 1.5 : T.grind.hopSide); m.vel[1] += Math.sqrt(2 * T.g * h);
  } else m.vel = v3.mul(at.tan, m.along);
  m.p = mad(at.p, UP, 0.015); m.v = v3.len(m.vel); m.dir = way;
  takeoff(m, { popped: power > 0.1, power, windUp: 0, quiet: true }); m.next = next;
}

// --- stalls and plants on the lip

function startLip(m, e, def) {
  const { S } = m, at = m.W.edgeAt(e.edge, e.u), o = norm([at.out[0], 0, at.out[2]]); if (!dot(o, o)) return false;
  const z = v3.mul(o, -1), q = quat.look(z, UP), entry = angleAbout(z, flat(ahead(m), UP), UP), plant = def.family === 'plant'; leave(m);
  shift(m, [...at.p], q, [0, 0, 0], 13); m.n = [...UP]; m.dir = o; m.v = 0; S.travel = 1; S.ground = null; S.vel = [0, 0, 0]; S.speed = 0; S.spin = 0;
  mode(m, plant ? 'plant' : 'lip'); S.hold = { def, t: 0 }; S.lip = { edge: e.edge, u: e.u, entry }; startBalance(m);
  m.bus.emit('lipStart', { def, pos: [...at.p] });
  return true;
}
export function lip(m, I, dt) {
  const { S, T, A } = m, L = T.lip, H = S.hold; H.t += dt;
  if (I.pressed.grind && H.t < T.trick.twoTap && m.taps.grind.n === 2) { const d2 = pick(m, 'lip', I.dir, 2, { edge: S.lip.edge }); if (d2) { H.def = d2; mode(m, d2.family === 'plant' ? 'plant' : 'lip'); } } S.load = damp(S.load, 1, 8, dt);
  const plant = S.mode === 'plant', fell = balance(m, Math.abs(I.x) < 0.1 ? 0 : I.x, dt, H.t, 0.7);
  const done = H.t > (plant ? L.plant : L.least) && !(I.grind || I.special) || H.t > (plant ? 3.2 : L.longest) || I.pressed.ollie || I.y < -0.6 && H.t > L.least;
  if (!done && !fell) return;
  const G = S.lip, def = H.def, fakie = !plant && (/fakie/.test(def.id) || (I.y < -0.5 && !/rock-and-roll|sally|turn/.test(def.id)));
  m.bus.emit('lipEnd', { def, t: H.t }); S.hold = null; S.lip = null; S.balance = 0; S.balanceV = 0; m.noLock = 0.5;
  if (fell && !A.softFall) { S.vel = v3.mul(m.dir, 1.2); return bail(m, 'balance', { n: m.n }); }
  m.v = L.out; m.dir = norm(m.dir); mode(m, 'ride');
  if (!startDrop(m, G.edge, G.u, { kind: 'lip-out', fakie })) { m.vel = v3.mul(m.dir, 1.4); m.vel[1] = 1; takeoff(m, { quiet: true }); }
}

// --- walls

/** Flying into something upright: ride it, hop up it, bounce off or fall. Gives true when the flight has changed. */
export function hitWall(m, n, at, I) {
  const { S, T, A, W } = m, f = norm([n[0], 0, n[2]]), v = m.vel, into = -dot(v, f), K = T.wall; if (into < 0.05) return false;
  const along = flat([v[0], 0, v[2]], f), run = v3.len(along);
  if ((I.grind || I.ollie) && Math.abs(n[1]) < 0.25 && m.noLock <= 0) {
    if (run > K.least && into < run * 1.9) return startWall(m, f, at, along, run, into);
    const h = W.hit; // straight into a low wall: up and over
    if (into > 1.2 && W.cast(at[0] - f[0] * 0.1, m.p[1] + 1.3, at[2] - f[2] * 0.1, 0, -1, 0, 1.3) && h.ny > 0.85) {
      const up = h.y - m.p[1]; m.vel = v3.add(along, v3.mul(f, -Math.max(1.3, into * 0.5))); m.vel[1] = Math.sqrt(2 * T.g * (up + 0.16)); m.p = mad(m.p, f, 0.06); m.fly.look = 0; m.fly.land = null; m.noLock = 0.3; S.popT = 0; m.bus.emit('wall', { kind: 'wallie' }); return true;
    }
  }
  if (into > A.crash + 0.6) { S.vel = v; return bail(m, 'wall'), true; }
  if (into > 1) m.bus.emit('boardHit', { v: into, pos: [...at], mat: W.hit.mat });
  m.vel = mad(v, f, into * 1.12); const gap = dot(v3.sub(m.p, at), f); if (gap < 0.3) shift(m, mad(m.p, f, Math.min(0.12, 0.3 - gap)), m.q, null, 18);
  if (m.fly) { m.fly.plan = null; m.fly.look = 0; } return true;
}
function startWall(m, n, at, along, run, into) {
  const { S } = m, z0 = v3.mul(along, 1 / run), face = ahead(m), s = dot(face, z0) < 0 ? -1 : 1, vy = m.vel[1]; leave(m);
  m.wall = { t: 0, n, z: z0, v: Math.min(run + into * 0.25, run * 1.25), vy: clamp(vy + 0.8, -1.5, 2.6), s };
  const q = quat.look(v3.mul(z0, s), n), p = [at[0], Math.max(at[1], m.p[1]), at[2]];
  shift(m, p, q, v3.add(v3.mul(z0, m.wall.v), [0, m.wall.vy, 0]), 13); m.n = n; S.travel = s; mode(m, 'wall');
  S.wall = { t: 0, side: dot(cross(UP, v3.mul(z0, s)), n) < 0 ? 1 : -1 }; S.ground = { n, mat: m.W.hit.mat, slope: Math.PI / 2, vert: false, wall: true };
  m.bus.emit('wall', { kind: 'wallride' }); return true;
}
export function wall(m, I, dt) {
  const { S, T, W } = m, w = m.wall, K = T.wall, h = W.hit; w.t += dt; S.wall.t = w.t; w.vy -= T.g * K.gravity * dt; w.v = Math.max(0, w.v - 0.7 * dt);
  let vel = v3.mul(w.z, w.v); vel[1] = w.vy; const q = mad(m.p, vel, dt); let gone = true;
  if (W.cast(q[0] + w.n[0] * 0.4, q[1], q[2] + w.n[2] * 0.4, -w.n[0], 0, -w.n[2], 0.6) && Math.abs(h.ny) < 0.35) {
    const n = norm([h.nx, 0, h.nz]); if (dot(n, w.n) > 0.7) { gone = false; m.p = [h.x, h.y, h.z]; w.z = norm(flat(turn(w.z, w.n, n), n)); w.n = n; }
  }
  if (gone) m.p = q;
  m.n = w.n; m.q = quat.look(norm(v3.mul(v3.add(v3.mul(w.z, w.v), [0, w.vy * 0.6, 0]), w.s)), w.n); S.ground.n = w.n;
  S.vel = vel; S.speed = v3.len(vel); S.load = damp(S.load, 0.8, 10, dt); S.spin = 0;
  if (I.ollie) m.charge += dt; S.crouch = clamp(m.charge / T.pop.charge, 0, 1);
  const pop = I.released.ollie && w.t > 0.08 || I.pressed.flip, floor = w.vy < 0 && W.cast(m.p[0] + w.n[0] * 0.2, m.p[1], m.p[2] + w.n[2] * 0.2, 0, -1, 0, 0.16 - w.vy * 0.06);
  if (!gone && !pop && !floor && w.t < K.longest && w.v > 0.8) return;
  if (I.pressed.flip) m.next = { ...bufferTrick(m, 'flip', I), t: S.time + 0.3 };
  const next = m.next, out = pop ? K.hopOut : 1.1; m.vel = mad(vel, w.n, out); if (pop) m.vel[1] = Math.max(0, m.vel[1]) + K.hopUp; else m.vel[1] = Math.max(m.vel[1], -1.5) + 0.5;
  shift(m, mad(m.p, w.n, 0.1), m.q, null, 14); m.wall = null; S.wall = null; m.v = w.v; m.dir = w.z; m.noLock = 0.35;
  takeoff(m, { popped: pop, power: 0.5, quiet: true }); m.next = next;
}
const turn = (d, a, b) => dot(a, b) > 0.99999 ? d : quat.rot(quat.between(a, b), d);
