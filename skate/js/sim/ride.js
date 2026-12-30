// Wheels on the ground: rolling, pushing, carving, pumping, sliding, popping, manuals, stances and dropping in.
import { v3, quat, smooth, lerp } from '../core/math.js';
import { UP, clamp, damp, wrapAngle, yawOf, dirOf, turnAbout, angleAbout, bend, hermite, hermiteV, mode, shift, pick, balance, startBalance, ahead } from './mover.js';
import { air, launch, takeoff, bufferTrick } from './air.js';
import { lockNear } from './edges.js';
import { bail } from './foot.js';

const { dot, cross, norm, flat, mad } = v3;

/** What an axle stands on: height over the plane of the board, normal, material; or null. */
function axle(m, x, y, z, n, up, down) {
  const W = m.W, h = W.hit;
  if (!W.cast(x + n[0] * up, y + n[1] * up, z + n[2] * up, -n[0], -n[1], -n[2], up + down)) return null;
  const c = [h.nx, h.ny, h.nz];
  if (dot(c, n) < 0.35) return null;
  return { h: up - h.t, n: c, p: [h.x, h.y, h.z], mat: h.mat, face: [h.fx, h.fy, h.fz] };
}

/** Would the skater, let go now, be clear of the ground a moment later? */
function flies(m) {
  const { p, n, dir, v, T, W } = m, t = T.ride.stickLook;
  const x = p[0] + dir[0] * v * t, y = p[1] + dir[1] * v * t - T.g / 2 * t * t, z = p[2] + dir[2] * v * t;
  if (!W.cast(x + n[0] * 0.4, y + n[1] * 0.4, z + n[2] * 0.4, -n[0], -n[1], -n[2], 0.4 + T.ride.stick)) return true;
  return false;
}

/** Puts the board on the surface under m.p, facing along f. False when there is nothing to stand on. */
export function stand(m, f, dt) {
  const { T, S } = m, a = T.board.axle, n = m.n, p = m.p;
  let F = axle(m, p[0] + f[0] * a, p[1] + f[1] * a, p[2] + f[2] * a, n, 0.35, 0.15);
  let R = axle(m, p[0] - f[0] * a, p[1] - f[1] * a, p[2] - f[2] * a, n, 0.35, 0.15);
  let C = axle(m, p[0], p[1], p[2], n, 0.35, 0.15);
  // Something as high as a step is not rolled over: that is for the bump against it to settle.
  const step = c => c && c.h > 0.12 && dot(c.n, n) > 0.9; if (step(F)) F = null; if (step(R)) R = null; if (step(C)) C = null;
  const along = dot(f, m.dir) >= 0, lead = along ? F : R, rear = along ? R : F;
  // Does the ground bend away ahead? Then ask whether the skater leaves it.
  if (m.v > 0.3 && Math.abs(m.slip) < 0.8 && (!lead || dot(lead.n, m.dir) > 0.06 || (C && dot(C.n, m.dir) > 0.06))) {
    if (flies(m)) {
      const on = C && C.h > -0.02 && dot(C.n, n) > 0.985;
      if (!on) return false;
      m.p = C.p; return settle(m, C.n, f, C, dt); // still on the lip: carry on straight
    }
  }
  if (F && R) {
    let mid = v3.lerp(F.p, R.p, 0.5), dirF = norm(v3.sub(F.p, R.p));
    const nn = norm(flat(norm(v3.add(F.n, R.n)), dirF));
    if (C) { const up = dot(v3.sub(C.p, mid), nn); if (up > 0.06) mid = mad(mid, nn, up - 0.06); }
    m.p = mid; return settle(m, nn, dirF, C || F, dt);
  }
  const one = C || rear || lead; if (!one) return false;
  m.p = mad(p, n, one.h); return settle(m, C ? C.n : n, f, one, dt);
}

function settle(m, n, f, on, dt) {
  const S = m.S, old = m.n;
  // Turning of the surface under the wheels, + where it curves up ahead.
  const side = cross(old, m.dir), rise = -(dot(n, m.dir) - dot(old, m.dir)) / Math.max(dt, 1e-4);
  m.bendRate = damp(m.bendRate, clamp(rise, -40, 40), 22, dt);
  m.dir = norm(flat(turnAlong(m.dir, old, n), n));
  m.n = n; f = norm(flat(f, n));
  const q = quat.look(f, n);
  // A frame that swings faster than a curve can swing it is a joint or a corner: soften what is shown.
  const jump = v3.len(quat.toVec(quat.mul(q, quat.inv(m.q)))), fair = (Math.abs(m.v) * 1.1 + 5) * dt;
  if (jump > fair && jump < 1) { const e = quat.mul(q, quat.inv(m.q)), k = (jump - fair) / jump, d = quat.toVec(e); for (let i = 0; i < 3; i++) m.dr[i] -= d[i] * k; }
  m.q = q; m.mat = on.mat; void side;
  S.ground = { n, mat: on.mat, slope: Math.acos(clamp(n[1], -1, 1)), vert: false, wall: false };
  return true;
}
const turnAlong = (d, a, b) => dot(a, b) > 0.99999 ? d : quat.rot(quat.between(a, b), d);

/** The board's front from the way of travel and the slip. */
const facing = m => v3.mul(turnAbout(m.dir, m.n, m.slip), m.S.travel);

/** How far it is to the next thing in this direction, for the board or the rider. */
function clearWay(m, d, far) { let t = far; for (const h of [0.3, 0.55, 1.0]) if (m.W.cast(m.p[0], m.p[1] + h, m.p[2], d[0], d[1], d[2], t)) t = m.W.hit.t; return t; }

export function ride(m, I, dt) {
  const { S, T, A } = m, R = T.ride, P = T.pop;
  if (m.guide) return follow(m, I, dt);
  const x = Math.abs(I.x) < 0.12 ? 0 : Math.sign(I.x) * Math.pow((Math.abs(I.x) - 0.12) / 0.88, 1.25), big = Math.hypot(I.x, I.y);
  const manual = S.mode === 'manual', stance = S.mode === 'stance', busy = manual || stance || !!m.foot;
  const level = m.n[1] > 0.95, steep = 1 - smooth(0.6, 0.9, m.n[1]);
  let y = I.y;

  // --- nearly still: turn on the spot towards the stick, then go
  if (m.v < 0.25 && level && !busy && Math.abs(m.slip) < 0.3 && S.travel < 0) { m.dir = v3.mul(m.dir, -1); S.travel = 1; }
  if (big < 0.3 || y > 0.3) m.away = m.away && big > 0.3 && y < 0.3;
  let pivot = 0;
  if (m.v < 0.9 && level && !busy && big > 0.35 && S.crouch < 0.2) {
    if (y < -0.3) { m.downT = (m.downT || 0) + dt; if (m.v < 0.12 && m.downT > 0.12) m.away = true; }
    if (y > -0.3 || m.away) {
      const err = wrapAngle(m.cam - Math.atan2(I.x, I.y) - yawOf(m.dir));
      if (Math.abs(err) > 0.5) m.pivoting = true; else if (Math.abs(err) < 0.02) m.pivoting = false;
      if (m.pivoting) pivot = clamp(err * 5, -R.kickturn, R.kickturn) * (1 - smooth(0.5, 0.9, m.v));
    }
  } else { m.pivoting = false; if (y > -0.3) m.downT = 0; }
  if (m.away && y < 0) y = big;
  if (m.v < 0.3 && y > 0.3 && !busy && m.W.cast(m.p[0] + m.n[0] * 0.1, m.p[1] + m.n[1] * 0.1, m.p[2] + m.n[2] * 0.1, m.dir[0], m.dir[1], m.dir[2], T.board.reach + 0.12) && dot([m.W.hit.fx, m.W.hit.fy, m.W.hit.fz], m.n) < 0.6) m.blocked = true;
  if (y > 0.3 && !busy && S.time - (m.bumpT || -9) < 0.8) m.blocked = true; // the board would fit under it, he does not
  // Nose against a wall: no use pushing. Turn the board to the freer side and go on along it.
  m.blockT = m.v > 0.9 ? 0 : m.blocked && m.v < 0.4 ? (m.blockT || 0) + dt : Math.max(0, (m.blockT || 0) - dt * 0.4); m.blocked = false;
  if (m.blockT > 0.3 && !m.turnAway && !busy && level) {
    const see = a => clearWay(m, turnAbout(m.dir, m.n, a), 6);
    const s = I.x ? -Math.sign(I.x) : see(1.2) + see(1.8) > see(-1.2) + see(-1.8) ? 1 : -1; m.turnAway = { t: 0, s }; m.blockT = 0;
  }
  if (m.turnAway) {
    const q = m.turnAway; q.t += dt; pivot = 0;
    if (!q.free) { pivot = q.s * 3.4; if (clearWay(m, m.dir, 1.5) >= 1.5 && q.t > 0.25 || q.t > 1.6) { q.free = q.t; m.bumpT = -9; } }
    if (busy || (q.free && q.t > q.free + 1.6) || big < 0.2) m.turnAway = null;
  }

  // --- brake, powerslide
  if (S.revert) m.noBrake = true; else if (I.y > -0.25) m.noBrake = false;
  const brake = y < -0.3 && !busy && !m.away && !m.noBrake ? smooth(0.3, 0.7, -y) : 0;
  S.brake = damp(S.brake, brake, 10, dt);
  let slipTo = 0, aside = 0;
  if (brake > 0.2 && Math.abs(x) > 0.3 && m.v > (m.sliding ? 0.8 : 2.4) && steep < 0.5) { aside = -Math.sign(x); m.sliding = true; }
  else m.sliding = false;
  // Rolling backwards on the flat with the stick up: turn the board around, as anyone would.
  if (S.travel < 0 && level && !busy && !m.sliding && y > 0.3 && m.v > 1 && S.crouch < 0.1) m.backT = (m.backT || 0) + dt; else if (!S.revert) m.backT = 0;
  if (A.revert && m.backT > R.revertAfter && !S.revert && !m.W.cast(m.p[0] + m.n[0] * 0.4, m.p[1] + m.n[1] * 0.4, m.p[2] + m.n[2] * 0.4, m.dir[0], m.dir[1], m.dir[2], 1 + m.v)) startRevert(m, 0);
  // On purpose: just after a landing pull the stick back, or press grind while still on the ramp.
  if (I.y > -0.2) m.backUp = S.time;
  if (S.land.t < R.revertIn && !S.revert && !busy && m.v > 1.2 && S.crouch < 0.2) {
    const flick = I.y < -0.55 && S.time - m.backUp < 0.2, button = m.n[1] < 0.96 && (I.pressed.grind || (m.taps.grind && S.time - m.taps.grind.t < 0.18 + S.land.t && m.landGrind));
    if (flick || button) { m.landGrind = false; startRevert(m, I.x); }
  }
  if (S.revert) {
    const r = S.revert, a = smooth(0, 1, r.t / r.dur); r.t = Math.min(r.dur, r.t + dt); const b = smooth(0, 1, r.t / r.dur);
    m.slip += (b - a) * Math.PI * r.dir; slipTo = null;
    if (r.t >= r.dur) { S.revert = null; m.backT = 0; S.travel = -S.travel; m.slip = wrapAngle(m.slip + Math.PI); }
  }
  if (slipTo !== null) m.slip = damp(m.slip, slipTo, 9, dt);
  S.slide = damp(S.slide, aside, 9, dt); if (!aside && Math.abs(S.slide) < 0.01) S.slide = 0; // the board swings sideways under the rider; the frame keeps facing the way of travel
  const slid = Math.min(1, Math.abs(Math.sin(m.slip)) + Math.abs(Math.sin(S.slide * 1.43)));
  if ((slid > 0.45 && m.v > 1.2 && !S.revert) !== !!m.slideOn) { m.slideOn = !m.slideOn; m.bus.emit('slide', { on: m.slideOn }); }
  S.slip = m.slip;

  // --- steering
  const steer = busy ? x * 0.35 : S.revert ? 0 : x;
  m.turn = damp(m.turn, -steer, R.turnQuick, dt);
  const press = clamp(m.load, 0.55, 2.4);
  let w = m.turn * Math.min(m.v / R.turnRadius, R.carveG * T.g * press / Math.max(m.v, 0.1));
  if (m.sliding) w *= 0.45;
  if (!level) w += m.turn * R.kickturn * (1 - smooth(0.4, 1.9, m.v));
  w += pivot;
  // On a wall the wheels hold only so much: past that the line falls towards the ground, as a ball's would.
  const lft = cross(m.n, m.dir), pull = -T.g * lft[1], hold = R.grip * Math.max(0, m.loadNow ?? 1) * T.g;
  const over = Math.sign(pull) * Math.max(0, Math.abs(pull) - hold) + pull * steep * (1 - smooth(0.4, 1.6, m.v));
  w += clamp(over / Math.max(m.v, 0.9), -7, 7);
  if (busy && stance) w = 0;
  m.dir = turnAbout(m.dir, m.n, w * dt); S.spin = w;
  S.lean = damp(S.lean, clamp(m.turn * S.travel * smooth(0.2, 2.5, m.v), -1, 1), 14, dt);
  if (Math.abs(m.turn) > 0.75 && m.v > 3.5) { m.carveT = (m.carveT || 0) + dt; if (m.carveT > 0.25 && !m.carved) { m.carved = true; m.bus.emit('carve', { hard: m.v > 5.5 }); } } else { m.carveT = 0; m.carved = false; }

  // --- speed
  let a = -T.g * m.dir[1];
  const rolling = (R.roll + R.drag * m.v * m.v) * (m.mat === 'grass' || m.mat === 'dirt' ? 14 : 1);
  const curve = Math.max(0, m.bendRate), room = 1 - smooth(R.pumpFade[0], R.pumpFade[1], m.v);
  // Legs: pressing the stick up just as the curve starts to press back is a well timed push.
  if (I.y > 0.5 && !((m.wasUp || 0) > 0.5)) m.legT = S.time; m.wasUp = I.y > 0.5 ? 1 : I.y < 0.3 ? 0 : m.wasUp;
  if (curve > 0.8 && !m.inCurve) { m.inCurve = true; m.curveT = S.time; } else if (curve < 0.3) m.inCurve = false;
  const timed = m.inCurve && S.time - m.legT < 0.7 ? 1 - smooth(0.12, 0.28, Math.abs(m.legT - m.curveT)) : 0;
  const work = R.pumpIdle + R.pumpStick * clamp(y, 0, 1) + R.pumpCrouch * S.crouch + R.pumpTimed * timed;
  if (!busy && curve > 0.2) a += m.v * curve * work * room;
  S.pump = damp(S.pump, curve > 0.4 && y > 0.2 ? clamp(curve / 3, 0, 1) : 0, 10, dt);
  a -= rolling + S.brake * R.footBrake * (1 - slid) + slid * (S.revert ? 0.25 : 1) * R.slideBrake * smooth(0, 1.5, m.v);
  if (manual) a -= 0.1; if (stance) a -= 4; if (m.foot) a -= 3;
  S.tuck = damp(S.tuck, smooth(6.5, 9, m.v) * (m.dir[1] < 0.2 ? 1 : 0.3), 4, dt);

  push(m, y, m.blockT > 0 || (m.turnAway && !m.turnAway.free) || busy || pivot || S.crouch > 0.05 || slid > 0.3 || S.revert || m.away && m.pivoting, dt);
  if (m.v < 0.06 && Math.abs(T.g * m.dir[1]) < 0.3 && m.pushing <= 0) { m.v = 0; a = 0; }
  const before = m.v; m.v += (a + m.pushing) * dt;
  if (m.v < 0) {
    if (Math.abs(m.dir[1]) < 0.03 || (before > 0 && m.dir[1] < -0.02)) m.v = 0; // brakes stop; they do not send anybody backwards
    else { m.v = -m.v; m.dir = v3.mul(m.dir, -1); S.travel = -S.travel; m.turn = -m.turn; }
  }
  m.v = Math.min(m.v, R.maxSpeed);

  // --- buttons
  if (buttons(m, I, dt, busy)) return;

  // --- move, minding walls, lips and drops
  if (!busy || manual) { if (dropIn(m)) return; }
  if (atLip(m, I, dt)) return;
  let step = m.v * dt;
  const wall = ahead2(m, step); if (S.mode === 'bail' || S.mode === 'air') return;
  if (wall !== null) step = Math.min(step, wall);
  const from = m.p; m.p = mad(m.p, m.dir, step);
  m.free = m.v; // what a free path would keep
  if (!stand(m, facing(m), dt)) { m.p = from; launch(m, m.lipPop ? m.lipPop.power : 0, I); if (m.fly) air(m, { ...I, pressed: {}, released: {} }, dt); return; }
  joints(m, from);
  body(m);
  if (S.mode === 'bail') return;
  const press2 = m.n[1] + m.v * m.bendRate / T.g; m.loadNow = Math.max(0, press2); m.load = damp(m.load, m.loadNow, 12, dt);
  if (S.land.t < 0.25) m.load += S.land.v * dt * 3;
  S.load = m.load;
  S.vel = v3.mul(m.dir, m.v); S.speed = m.v;
  if (manual && S.mode === 'manual') holdManual(m, I, dt); else if (stance && S.mode === 'stance') holdStance(m, I, dt);
  m.rough = Math.max(0, m.rough - dt * 1.3);
  // Somewhere good to come back to.
  if (S.mode === 'ride' && level && m.v > 0.5 && S.time - (m.safeT || -9) > 0.7) { m.safeT = S.time; m.safe.push({ t: S.time, p: [...m.p], yaw: yawOf(m.dir) }); if (m.safe.length > 8) m.safe.shift(); }
}

/** Pushing by itself while the stick is up. Sets m.pushing, the pull of the foot this moment (m/s^2). */
function push(m, y, no, dt) {
  const { S, T } = m, R = T.ride; m.pushing = 0;
  const goal = R.cruise * clamp((y - 0.2) / 0.6, 0.35, 1);
  if (S.push) {
    const p = S.push; p.t += dt; const s = p.t / p.dur;
    if (no) { S.push = null; return; }
    if (s > R.pushFrom && s < R.pushTo) {
      const k = (s - R.pushFrom) / (R.pushTo - R.pushFrom);
      if (!p.on) { p.on = true; const g = R.pushGain; p.gain = clamp(g[0] - g[1] * m.v, 0, g[2]) * clamp((goal + 0.5 - m.v) / 0.9, 0, 1); m.bus.emit('push', { foot: S.travel * -S.pop > 0 ? 'back' : 'front' }); }
      m.pushing = p.gain * Math.PI / 2 * Math.sin(Math.PI * k) / ((R.pushTo - R.pushFrom) * p.dur);
    }
    if (p.t >= p.dur) S.push = null;
    return;
  }
  m.restT = (m.restT || 0) + dt;
  const wait = m.v < 2.5 ? 0.02 : 0.02 + 0.35 * clamp((m.v - 2.5) / 2.5, 0, 1);
  if (no || y < 0.25 || Math.abs(m.dir[1]) > 0.2 || m.n[1] < 0.95 || m.v > goal - 0.35 || m.restT < wait || S.land.t < 0.35) return;
  m.restT = 0; S.push = { t: 0, dur: R.pushTime, foot: 'back' };
}

/** Ollie, flip, footplant, manual. True when the skater has left the ground (or fallen). */
function buttons(m, I, dt, busy) {
  const { S, T } = m, P = T.pop, hit = I.pressed, let1 = I.released;
  if (busy && S.mode === 'manual' && hit.grind && S.hold.t < T.trick.twoTap) { const d2 = taps(m, 'manual') === 2 && pick(m, 'manual', I.dir, 2); if (d2 && d2 !== S.hold.def) { S.hold = { def: d2, t: S.hold.t }; m.bus.emit('manualStart', { def: d2 }); } return false; }
  if (I.ollie && !m.foot) { if (hit.ollie || m.charge > 0 || m.bufHeld) { m.charge += dt; m.bufHeld = false; } }
  if (m.queue) { m.queue.t -= dt; S.crouch = Math.max(S.crouch, damp(S.crouch, P.flip, 40, dt)); if (m.queue.t <= 0) { const q = m.queue; m.queue = null; return q.none ? pop(m, 0.3, I) : pop(m, Math.max(P.flip, smooth(0, P.charge, m.charge)), I, q); } return false; }
  if (m.foot) return footplant(m, I, dt);
  S.crouch = m.charge > 0 ? Math.max(S.crouch * (I.ollie ? 1 : 0.98), smooth(-0.02, P.charge, m.charge)) : damp(S.crouch, 0, 12, dt);
  if (m.lipPop) { m.lipPop.t -= dt; if (m.lipPop.t < 0) { const w = m.lipPop.power; m.lipPop = null; return pop(m, w, I); } return false; }
  if (let1.ollie && m.charge > 0) return pop(m, Math.max(P.tap, smooth(0, P.charge, m.charge)), I);
  if (!I.ollie && m.charge > 0) m.charge = 0;
  if (hit.flip) { m.queue = { t: Math.max(0, P.wind - m.charge), ...bufferTrick(m, 'flip', I) }; return false; }
  if (hit.grab || hit.special) {
    const def = (I.special || hit.special) && pick(m, 'special', I.dir);
    if (def) return special(m, def, I);
    if (hit.grab) {
      if (S.mode === 'stance' || (m.v < 0.7 && m.n[1] > 0.97)) return startStance(m, pick(m, 'stance', I.dir, taps(m, 'stance')), I);
      if (m.n[1] > 0.7) { const f = pick(m, 'foot', I.dir, taps(m, 'foot')); if (f) { if (S.mode === 'manual') endHold(m); m.foot = { def: f, t: 0, dur: 0.2 }; S.trick = { def: f, t: 0, dur: 0.75, p: 0, caught: false, hold: false, kind: 'foot' }; S.push = null; m.bus.emit('footplant', { def: f }); m.bus.emit('trick', { def: f, kind: 'foot' }); } }
    }
    return false;
  }
  if (hit.grind && !busy && m.n[1] > 0.9 && m.v > 0.6) startManual(m, I);
  return false;
}
/** How many quick taps this press makes. */
export function taps(m, name) { const t = m.S.time, k = m.taps[name]; const n = k && t - k.t < m.T.trick.twoTap ? k.n % 2 + 1 : 1; m.taps[name] = { t, n }; return n; }

function special(m, def, I) {
  const f = def.family;
  if (f === 'manual') { startManual(m, I, def); return false; }
  if (f === 'freestyle' && m.v < 0.8) return startStance(m, def, I);
  if (/grind|slide|lip|plant$/.test(f) && f !== 'footplant') { m.want = { def, t: 1.4 }; return false; }
  if (f === 'footplant') { m.foot = { def, t: 0, dur: 0.2 }; m.S.trick = { def, t: 0, dur: 0.75, p: 0, caught: false, hold: false, kind: 'foot' }; m.bus.emit('footplant', { def }); m.bus.emit('trick', { def, kind: 'foot' }); return false; }
  m.queue = { t: m.T.pop.wind, def, kind: f === 'grab' ? 'grab' : 'flip', special: true }; return false;
}

/** Leaves the ground with a pop. power 0..1. */
export function pop(m, power, I, trick) {
  const { S, T } = m, P = T.pop; m.charge = 0;
  // Close under the lip of a ramp: wait for the lip, that is what the player means.
  if (!m.lipPop && m.n[1] < 0.72 && m.dir[1] > 0.25) {
    const e = lipAhead(m, 0.3 * m.v + 0.15);
    if (e && e.t < 0.3) { m.lipPop = { power, t: e.t + 0.12 }; if (trick) m.next = { ...trick, t: S.time + e.t + 0.2 }; return false; }
  }
  if (S.mode === 'manual' || S.mode === 'stance') endHold(m);
  const h = lerp(P.low, P.high, power), up = Math.sqrt(2 * T.g * h), n = m.n;
  const way = n[1] > 0.75 ? norm([n[0] * 0.45, n[1] * 0.45 + 0.55, n[2] * 0.45]) : norm([n[0], n[1] + 0.35, n[2]]);
  const k = n[1] > 0.75 ? up : up * 0.6;
  m.vel = mad(v3.mul(m.dir, m.v), way, k);
  // Popping up a slope adds to the climb, never doubles it.
  if (trick) m.next = { ...trick, t: S.time + 0.3 };
  takeoff(m, { popped: true, power, windUp: I.special ? 0 : I.x });
  return true;
}

// --- ramps from below and from the deck

/** The coping the skater is rolling up to: how far, and how soon. */
function lipAhead(m, reach) {
  let best = null;
  for (const e of m.W.edgesNear(m.p, reach + 0.2)) {
    if (e.edge.type !== 'coping') continue;
    const d = v3.sub(e.p, m.p), up = dot(d, m.dir);
    const side = Math.abs(dot(d, m.n)); if (side > 0.35 || up < -0.1) continue;
    // distance along the way of travel to the height of the lip
    const s = m.dir[1] > 0.1 ? d[1] / m.dir[1] : up; if (s > reach) continue;
    if (!best || s < best.d) best = { ...e, d: s, t: s / Math.max(m.v, 0.3) };
  }
  return best;
}

/** Riding up with the grind button held: stall, plant or grind on the coping. */
function atLip(m, I, dt) {
  if (!(I.grind || m.want) || m.n[1] > 0.8 || m.dir[1] < 0.12 || m.noLock > 0) return false;
  const e = lipAhead(m, 0.32); if (!e) return false;
  m.vel = v3.mul(m.dir, m.v);
  return lockNear(m, I, 0.5, true);
}

/** Rolling off a deck over the coping: tip in and ride the wall down. */
function dropIn(m) {
  const { A } = m;
  if (m.n[1] < 0.93 || m.v < 0.25 || m.v > A.dropMax) return false;
  for (const e of m.W.edgesNear(m.p, 0.34 + m.v * 0.012)) {
    if (e.edge.type !== 'coping' || Math.abs(e.p[1] - m.p[1]) > 0.12) continue;
    const at = m.W.edgeAt(e.edge, e.u), o = norm([at.out[0], 0, at.out[2]]), into = dot(o, m.dir);
    if (into < 0.4 || dot(v3.sub(e.p, m.p), o) < -0.02) continue;
    return startDrop(m, e.edge, e.u, { kind: 'drop-in' });
  }
  return false;
}

/** The ramp's face `depth` under a lip: a place, its normal and the way down. out: level, away from the wall. */
export function faceAt(m, lip, o, tan, depth, wide = 1.1) {
  const h = m.W.hit;
  if (!m.W.cast(lip[0] + o[0] * wide, lip[1] - depth, lip[2] + o[2] * wide, -o[0], 0, -o[2], wide + 0.6)) return null;
  const n = [h.nx, h.ny, h.nz]; if (n[1] > 0.88 || n[1] < -0.2 || dot(n, o) < 0.3) return null;
  return { p: [h.x, h.y, h.z], n, out: o, tan: [...tan], lip: [...lip], down: norm(flat([0, -1, 0], n)), mat: h.mat };
}
export function faceUnder(m, edge, u, depth, wide) {
  const at = m.W.edgeAt(edge, u), o = norm([at.out[0], 0, at.out[2]]);
  return dot(o, o) ? faceAt(m, at.p, o, at.tan, depth, wide) : null;
}

/** A set path over the coping and down the wall. turn: extra half turns wanted (0 or 1) or null for the natural way. */
export function startDrop(m, edge, u, { kind, fakie = false, soft = 15 } = {}) {
  const { S, T } = m, side = dot(m.W.edgeAt(edge, u).tan, m.dir) * m.v, depth = clamp(0.42 + m.v * 0.07, 0.42, 0.9);
  let F = null; for (const d of [depth, 0.5, 0.35, 0.25]) if ((F = faceUnder(m, edge, clamp(u + side * 0.3, 0.05, edge.closed ? 1e9 : edge.length - 0.05), d))) break;
  if (!F) return false;
  if (S.mode === 'manual' || S.mode === 'stance') endHold(m);
  const v1 = Math.sqrt(m.v * m.v + 2 * T.g * Math.max(0.1, m.p[1] - F.p[1])) * 0.95, slide = clamp(side, -v1 * 0.8, v1 * 0.8);
  const to = norm(v3.add(v3.mul(F.down, Math.sqrt(v1 * v1 - slide * slide)), v3.mul(norm(flat(F.tan, F.n)), slide)));
  const far = v3.dist(m.p, F.p), dur = clamp(far * 1.25 / ((m.v + v1) / 2), 0.2, 0.6);
  const end = quat.rot(quat.between(m.n, F.n), ahead(m));
  let yaw = angleAbout(end, v3.mul(to, fakie ? -1 : 1), F.n);
  if (S.travel < 0 && kind === 'drop-in') yaw = angleAbout(end, v3.mul(to, -1), F.n);
  if (Math.abs(yaw) > 3.0 && S.stance === 'goofy') yaw = Math.abs(yaw);
  m.guide = { t: 0, dur, p0: [...m.p], v0: v3.mul(m.dir, m.v), p1: F.p, v1: v3.mul(to, v1), n0: [...m.n], n1: F.n, yaw, mat: F.mat, done: 0 };
  m.soft = soft; m.charge = 0; S.push = null; m.slip = 0; m.turn = 0;
  S.drop = { t: 0, dur, kind }; mode(m, 'ride'); S.ground = { n: m.n, mat: F.mat, slope: 0, vert: false, wall: false };
  m.bus.emit('dropIn', { kind });
  return true;
}
function follow(m, I, dt) {
  const { S } = m, g = m.guide; g.t = Math.min(g.dur, g.t + dt); const s = g.t / g.dur, e = smooth(0, 1, s);
  const n = bend(g.n0, g.n1, e); m.p = hermite(g.p0, g.v0, g.p1, g.v1, s, g.dur); const vel = hermiteV(g.p0, g.v0, g.p1, g.v1, s, g.dur);
  m.q = quat.mul(quat.between(m.n, n), m.q);
  m.q = quat.norm(quat.mul(quat.axis(n, g.yaw * (e - g.done)), m.q)); g.done = e; m.n = n;
  S.vel = vel; m.v = S.speed = v3.len(vel); m.dir = norm(vel); S.spin = 0; S.drop = { ...S.drop, t: g.t }; m.load = S.load = damp(m.load, 0.5, 8, dt);
  if (I.ollie && I.pressed.ollie) m.bufHeld = true;
  if (g.t >= g.dur) {
    m.guide = null; S.drop = null; m.v = v3.len(g.v1); m.dir = norm(flat(g.v1, g.n1)); m.n = g.n1; m.bendRate = 0; m.loadNow = 0.5;
    const f = ahead(m); S.travel = dot(f, m.dir) >= 0 ? 1 : -1; m.slip = angleAbout(v3.mul(m.dir, S.travel), f, m.n);
    if (I.ollie) m.bufHeld = true;
    S.ground = { n: m.n, mat: g.mat, slope: Math.acos(clamp(m.n[1], -1, 1)), vert: false, wall: false };
  }
}

// --- bumping into things

/** Looks ahead for walls. Gives how far the board may go, or null when the way is free. */
/** With help on, a low step in the way is hopped onto, starting far enough away to be up in time. */
function hopUp(m, reach) {
  const { p, dir, W, T, A } = m, h = W.hit;
  if (!W.cast(p[0], p[1] + 0.05, p[2], dir[0], dir[1], dir[2], reach) || h.fy > 0.35 || dir[0] * h.fx + dir[2] * h.fz > -0.45) return false;
  const t = h.t, x = h.x + dir[0] * 0.06, y = h.y, z = h.z + dir[2] * 0.06;
  if (!W.cast(x, y + 0.6, z, 0, -1, 0, 0.65) || h.ny < 0.9) return false;
  const up = h.y - p[1]; if (up <= 0.03 || up > A.hop) return false;
  const vy = Math.sqrt(2 * T.g * (up + 0.1)), rise = (vy - Math.sqrt(vy * vy - 2 * T.g * up)) / T.g;
  if (t - T.board.reach > m.v * rise) return false;
  m.vel = v3.mul(dir, m.v * 0.94); m.vel[1] = vy; takeoff(m, { popped: false, hop: true }); return true;
}
function ahead2(m, step) {
  const { p, n, dir, W, T, S, A } = m, h = W.hit, near = T.board.reach + step, reach = near + (A.auto ? m.v * 0.2 : 0);
  if (A.auto && m.v > 1.2 && n[1] > 0.9 && hopUp(m, reach)) return null;
  if (m.v < 0.02 || !W.cast(p[0] + n[0] * 0.05, p[1] + n[1] * 0.05, p[2] + n[2] * 0.05, dir[0], dir[1], dir[2], reach)) return null;
  const f = [h.fx, h.fy, h.fz]; if (dot(f, n) > 0.6 || dot(f, dir) > -0.12 || h.t > near) return null;
  const free = Math.max(0, h.t - T.board.reach); m.blocked = true;
  against(m, norm(flat(f, n)), m.v > 0 ? 'wall' : '');
  return free;
}
/** Running into something whose face is f (flat on the ground): fall when fast, else slide along or stop. */
function against(m, f, cause) {
  const { S, A } = m, into = -dot(m.dir, f) * m.v; if (into <= 0) return;
  // A post or the end of a rail: slip past it on the free side.
  if (A.auto && into > 0.75 * m.v && S.time - (m.slipT || -9) > 0.6) {
    const l = cross(m.n, m.dir), free = s => !m.W.cast(m.p[0] + m.n[0] * 0.5, m.p[1] + m.n[1] * 0.5, m.p[2] + m.n[2] * 0.5, l[0] * Math.sign(s), l[1] * Math.sign(s), l[2] * Math.sign(s), 0.5) && !m.W.cast(m.p[0] + l[0] * s + m.n[0] * 0.5, m.p[1] + l[1] * s + m.n[1] * 0.5, m.p[2] + l[2] * s + m.n[2] * 0.5, m.dir[0], m.dir[1], m.dir[2], 0.9);
    const want = -Math.sign(S.lean * S.travel || m.p[0] * 7919 % 1 - 0.5) || 1, side = free(0.42 * -want) ? -want : free(0.42 * want) ? want : 0;
    if (side) { m.slipT = S.time; shift(m, mad(m.p, l, side * 0.06), m.q, null, 14); m.dir = turnAbout(m.dir, m.n, side * 0.3); m.v *= 0.93; return; }
  }
  if (into > A.crash) { S.vel = v3.mul(m.dir, m.v); return bail(m, cause || 'wall'); }
  const vel = mad(v3.mul(m.dir, m.v), f, into), v = v3.len(vel);
  if (into > 1.2) m.bus.emit('boardHit', { v: into, pos: [...m.p], mat: m.mat });
  if (v < 0.35) { m.bumpT = S.time; m.v = Math.min(m.v, 0.0) + 0.0; m.p = mad(m.p, f, 0.012); return; }
  const to = norm(vel), turn = angleAbout(m.dir, to, m.n);
  m.dir = to; m.v = v * 0.97; m.slip = wrapAngle(m.slip - turn); if (Math.abs(m.slip) > 1.5) m.slip = 0;
}
const touches = [];
/** The rider's body against posts, walls and rails. */
function body(m) {
  const { p, n, S } = m;
  for (const h of [0.5, 1.0]) {
    const c = mad(p, n, h), k = m.W.sphere(c, 0.2, touches);
    for (let i = 0; i < k; i++) {
      const t = touches[i], f = flat(t.n, n), l = v3.len(f); if (l < 0.75 || dot(t.n, n) > 0.55) continue;
      const g = v3.mul(f, 1 / l); m.p = mad(m.p, g, Math.min(t.depth, 0.03));
      against(m, g, 'wall'); if (S.mode === 'bail') return;
    }
  }
}
/** Clicks of the wheels over saw cuts, on a grid. */
function joints(m, a) {
  const j = m.joint, b = m.p; if (!j || m.n[1] < 0.97 || m.v < 0.8) return;
  for (const s of [0.18, -0.18]) { const x = m.dir[0] * s, z = m.dir[2] * s; if (Math.floor((a[0] + x) / j) !== Math.floor((b[0] + x) / j) || Math.floor((a[2] + z) / j) !== Math.floor((b[2] + z) / j)) m.bus.emit('joint', { v: m.v }); }
}

// --- manuals, stances, footplants

export function startManual(m, I, def) {
  const { S } = m; def = def || pick(m, 'manual', I.dir, taps(m, 'manual')); if (!def) return;
  if (S.hold && S.mode === 'manual') return;
  mode(m, 'manual'); S.hold = { def, t: 0 }; S.push = null; startBalance(m, S.lean * 0.2); m.manualBtn = true;
  m.bus.emit('manualStart', { def });
}
function holdManual(m, I, dt) {
  const { S, A } = m; S.hold.t += dt;
  const fell = balance(m, Math.abs(I.x) < 0.1 ? 0 : I.x, dt, S.hold.t);
  if (fell) {
    const hard = A === m.T.assist.real || (!A.softFall && m.v > 3.5 && m.rnd() < 0.5);
    endHold(m); if (hard) { S.vel = v3.mul(m.dir, m.v); return bail(m, 'manual'); } S.land = { t: 0, v: 0.5, quality: 'sketchy' }; m.v *= 0.85; return;
  }
  if ((!I.grind && S.hold.t > 0.25) || m.v < 0.35 || m.n[1] < 0.8) endHold(m);
}
export function endHold(m) {
  const { S } = m; if (!S.hold) return; const was = S.mode;
  if (was === 'manual') m.bus.emit('manualEnd', { def: S.hold.def, t: S.hold.t });
  S.hold = null; S.balance = 0; S.balanceV = 0; if (was === 'manual' || was === 'stance') mode(m, 'ride');
}
function startStance(m, def, I) {
  if (!def) return false; const { S } = m, v = def.move || {};
  const timed = v.holds === false || v.roll !== undefined || v.shuv !== undefined;
  S.push = null; mode(m, 'stance'); S.modeT = 0; S.hold = { def, t: 0, dur: timed ? 0.95 : 0 }; startBalance(m); m.stickT = 0; m.bus.emit('stance', { def }); return false;
}
function holdStance(m, I, dt) {
  const { S } = m, H = S.hold; H.t += dt;
  const fell = !H.dur && balance(m, Math.abs(I.x) < 0.1 ? 0 : I.x, dt, H.t, 0.6);
  m.stickT = I.y > 0.6 ? (m.stickT || 0) + dt : 0;
  if (fell || (H.dur && H.t > H.dur) || m.stickT > 0.3 || I.pressed.grind || I.pressed.ollie) { endHold(m); if (fell && m.level === 'real') { S.vel = [0, 0, 0]; bail(m, 'balance'); } }
}
/** A second quick press: the other footplant of that direction. */
export function secondFoot(m, I) {
  const { S } = m, t = S.trick; if (!t || t.kind !== 'foot' || taps(m, 'foot') !== 2) return; const d = pick(m, 'foot', I.dir, 2); if (!d || d === t.def) return;
  t.def = d; if (m.foot) m.foot.def = d; m.bus.emit('footplant', { def: d }); m.bus.emit('trick', { def: d, kind: 'foot' });
}
/** Swings the board round to roll the other way. x: the stick, for the side. */
function startRevert(m, x) { const S = m.S; S.revert = { t: 0, dur: 0.46, dir: Math.abs(x) > 0.3 ? -Math.sign(x) : S.stance === 'goofy' ? 1 : -1 }; m.bus.emit('revert', {}); }
/** One foot down, then a jump off it. */
function footplant(m, I, dt) {
  const { S, T } = m, f = m.foot; f.t += dt;
  if (I.pressed.grab) secondFoot(m, I); S.trick.t = f.t; S.trick.p = Math.min(0.25, f.t / S.trick.dur); S.crouch = damp(S.crouch, 0.8, 14, dt);
  if (f.t < f.dur) return false;
  m.foot = null; const up = Math.sqrt(2 * T.g * T.pop.foot); m.vel = mad(v3.mul(m.dir, m.v), norm([m.n[0] * 0.4, m.n[1] * 0.4 + 0.6, m.n[2] * 0.4]), up);
  takeoff(m, { popped: true, power: 0.8, foot: f.def }); if (m.fly && Math.abs(I.x) > 0.25) m.fly.hush = true; return true;
}
