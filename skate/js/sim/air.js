// Off the ground: leaving lips, vert airs, spins, flips and grabs, and touching down again.
import { v3, quat, smooth, lerp } from '../core/math.js';
import { UP, clamp, damp, angleAbout, bend, hermite, hermiteV, mode, shift, pick, ahead, bodySign, deg, rad } from './mover.js';
import { faceAt, startManual, secondFoot, taps, pop } from './ride.js';
import { lockNear, hitWall } from './edges.js';
import { bail } from './foot.js';

const { dot, cross, norm, flat, mad } = v3;
const level = d => norm([d[0], 0, d[2]]);

/** Rolled off the end of what was under the wheels. power 0: no pop. */
export function launch(m, power, I) {
  if (!power && m.queue && m.n[1] > 0.85) { const q = m.queue; m.queue = null; return pop(m, q.none ? 0.3 : m.T.pop.flip, I, q.none ? null : q); } // a trick asked for just before the edge still counts
  const { T } = m, V = T.vert; m.lipPop = null; const wind = power && !I.special ? I.x : 0;
  m.vel = v3.mul(m.dir, m.v);
  if ((I.grind || m.want) && m.n[1] < 0.8 && lockNear(m, I, 0.5, true)) return;
  const e = m.n[1] < 0.8 && m.dir[1] > 0.15 && m.W.edgesNear(m.p, 0.5).find(e => e.edge.type === 'coping');
  if (m.dir[1] > 0.15 && m.n[1] < (e ? V.steep : V.steepBare)) {
    m.vel[1] += power ? lerp(T.pop.vertLow, T.pop.vertHigh, power) : 0;
    const plan = (I.y > 0.5 && spine(m, e)) || back(m, e);
    if (plan) return takeoff(m, { popped: power > 0, power, plan, windUp: wind });
  }
  if (power) m.vel[1] += Math.sqrt(2 * T.g * lerp(T.pop.low, T.pop.high, power)) * 0.8;
  if (m.v < T.ride.dropSpeed) m.vel = mad(m.vel, m.dir, T.ride.dropSpeed - m.v);
  takeoff(m, { popped: power > 0, power, windUp: wind });
}

/** From here on the skater flies (m.vel is set by the caller). */
export function takeoff(m, { popped = false, power = 0, plan = null, windUp = 0, hop = false, foot = null, quiet = false } = {}) {
  const { S, T } = m;
  // w: turning speed. yaw: turned so far. extra: turn still to come from the trick itself. want: the turn that lands straight.
  const F = m.fly = { t: 0, y0: m.p[1], top: m.p[1], from: [...m.p], w: 0, yaw: 0, extra: 0, used: false, want: null, plan, popped, glide: false, land: null, look: 0, upHeld: true, foot, side: 0 };
  if (m.next && Math.abs(windUp) > 0.25) { F.hush = true; windUp = 0; } // a flip asked for on the ground: the stick chose the trick
  if (popped && Math.abs(windUp) > 0.3) { F.w = -windUp * T.air.spinMax * T.air.windUp; F.used = true; }
  if (!plan) { for (let i = 0; i < 3; i++) m.dp[i] -= m.n[i] * 0.006; m.p = mad(m.p, m.n, 0.006); F.land = predict(m); } // a hair off the ground, so its rim is not in the way
  const L = F.land, drop = L ? m.p[1] - L.p[1] : 9;
  if (!popped && !plan && !quiet && L && L.t < 0.20 && dot(L.n, m.n) > 0.75 && S.mode !== 'air') F.glide = true;
  if (!popped && !plan && !hop && !quiet && drop > 0.09 && drop < 0.7 && L && L.t < 0.45 && L.n[1] > 0.9 && m.n[1] > 0.9) {
    m.rough += 1; // down a stair
    if (m.rough > (m.A.softFall ? 3.4 : 2.4) && m.v > 1.6) { S.vel = m.vel; m.fly = null; return bail(m, 'stairs'); }
  }
  if (m.queue && !m.queue.none && !m.next) m.next = { ...m.queue, t: S.time + 0.3 }; // asked for just under the lip: then above it
  S.push = null; S.revert = null; S.crouch = 0; m.charge = 0; m.queue = null; m.foot = null; m.sliding = false; m.offT = 0;
  if (m.slideOn) { m.slideOn = false; m.bus.emit('slide', { on: false }); }
  if (popped) { S.popT = 0; m.bus.emit('pop', { power, pos: [...S.pos], pop: S.pop }); }
  if (!F.glide) begin(m);
}
function begin(m) {
  const { S } = m, F = m.fly; F.glide = false; if (S.mode === 'air') S.modeT = 0; mode(m, 'air'); S.hold = null; S.drop = null;
  S.air = { t: 0, height: 0, peak: 0, body: 0, left: F.plan ? F.plan.tf : F.land ? F.land.t : 3 };
  S.ground = F.plan && F.plan.kind === 'vert' ? { n: m.n, mat: m.mat, slope: Math.acos(clamp(m.n[1], -1, 1)), vert: true, wall: false } : null;
}

// --- set flights over a lip

/** Time until dy under here on the way down; 0 when that height is never reached. */
const fallTime = (vy, dy, g) => { const q = vy * vy + 2 * g * dy; return q < 0 ? 0 : (vy + Math.sqrt(q)) / g; };

/** A flight from here to a face: up and down as gravity says, sideways along a soft curve that arrives flat on the wall. */
function planTo(m, F, kind, vT) {
  const { T } = m, g = T.g, tf = fallTime(m.vel[1], m.p[1] - F.p[1], g); if (!(tf > 0.04)) return null;
  const vy = m.vel[1] - g * tf, n = F.n, tan = level(F.tan);
  let v1;
  if (kind === 'deck') v1 = v3.mul(F.out, -clamp(-dot(m.vel, F.out), 1.6, 2.6));
  else { // flat on the wall: no part of the speed goes into it
    const b = -(vy * n[1] + vT * dot(tan, n)) / Math.max(0.3, dot(F.out, n)); v1 = v3.add(v3.mul(tan, vT), v3.mul(F.out, clamp(b, -1, 9)));
  }
  const v0 = [m.vel[0], 0, m.vel[2]], most = kind === 'vert' ? 1.7 / tf : 9, a = -dot(v0, F.out);
  if (a > most) { v0[0] += F.out[0] * (a - most); v0[2] += F.out[2] * (a - most); }
  return { kind, t: 0, tf, p0: [...m.p], vy: m.vel[1], v0, p1: F.p, v1, n0: [...m.n], n1: n, out: F.out, tan, mat: F.mat, vT, tall: smooth(0.35, 1.3, tf), drift: kind === 'vert' ? T.vert.drift * smooth(0.3, 1.2, tf) : 0 };
}

/** Up over the lip and back down the same ramp (or on along it: round a bowl, over a hip). */
export function back(m, e) {
  const { T, p, vel, W } = m, D = T.vert.depth;
  if (!e) { // a lip nobody measured: up and down the wall just left
    const o = level(m.n), tan = cross(UP, o), vT = dot(vel, tan); let F = null;
    for (const d of [D, 0.45, 0.2]) { const s = vT * fallTime(vel[1], d, T.g); if ((F = faceAt(m, mad(p, tan, s), o, tan, d) || faceAt(m, p, o, tan, d))) break; }
    return F && planTo(m, F, 'vert', vT);
  }
  const E = e.edge, vT = dot(vel, level(W.edgeAt(E, e.u).tan));
  for (const d of [D, 0.42, 0.55, 0.2]) {
    let tf = fallTime(vel[1], d, T.g), u = e.u + vT * tf, F = null;
    for (let i = 0; i < 2; i++) { const q = W.edgeAt(E, u).p[1]; tf = fallTime(vel[1], p[1] - q + d, T.g) || tf * 0.6; u = e.u + vT * tf; }
    const past = E.closed ? 0 : u < 0 ? u : u > E.length ? u - E.length : 0, c = W.edgeAt(E, u), o = level(c.out);
    if (!past) F = faceAt(m, c.p, o, c.tan, d);
    else { // over the end of this coping: is there another wall to come down on?
      const t = [...c.tan], q = mad(c.p, t, past);
      const other = W.edgesNear(q, 1.4).find(k => k.edge.type === 'coping' && k.edge !== E && Math.abs(k.p[1] - q[1]) < 0.7);
      if (other) { const k = W.edgeAt(other.edge, clamp(other.u, 0.25, Math.max(0.25, other.edge.length - 0.25))); F = faceAt(m, k.p, level(k.out), dot(k.tan, t) < 0 ? v3.mul(k.tan, -1) : k.tan, d); }
      F = F || faceAt(m, q, o, t, d);
      if (!F) { const v = W.edgeAt(E, clamp(u, 0.35, E.length - 0.35)); F = faceAt(m, v.p, level(v.out), v.tan, d); if (F) return planTo(m, F, 'vert', clamp(vT, -0.6, 0.6)); }
    }
    const plan = F && planTo(m, F, 'vert', vT); if (plan) return plan;
  }
  return null;
}
/** Over the top to a ramp that falls away on the other side. */
function spine(m, e) {
  if (!e || m.vel[1] < 1.6) return null;
  const { W, T, p } = m, a = W.edgeAt(e.edge, e.u), o = level(a.out), tan = level(a.tan), vT = dot(m.vel, tan), half = T.vert.spine / 2;
  let best = null;
  for (const k of W.edgesNear(mad(mad(p, tan, vT * 2 * m.vel[1] / T.g), o, -half), half + 0.4)) {
    if (k.edge.type !== 'coping' || k.edge === e.edge) continue;
    const b = W.edgeAt(k.edge, k.u), o2 = level(b.out); if (dot(o2, o) > -0.4 || dot(v3.sub(k.p, p), o) > 0.1 || Math.abs(k.p[1] - p[1]) > 1) continue;
    if (!best || k.d < best.d) best = { d: k.d, lip: [...b.p], o2, tan: [...b.tan] };
  }
  if (!best) return null;
  const F = faceAt(m, best.lip, best.o2, dot(best.tan, tan) < 0 ? v3.mul(best.tan, -1) : best.tan, T.vert.depth + 0.1); return F && planTo(m, F, 'spine', vT);
}
/** Steered out onto the deck, while still going up or near the top. */
function toDeck(m) {
  const { W, T, p, fly } = m, P = fly.plan, o = P.out, h = W.hit, away = dot(v3.sub(p, P.p0), o) + T.vert.deck;
  if (!W.cast(p[0] - o[0] * away, p[1] + 0.6, p[2] - o[2] * away, 0, -1, 0, 8) || h.ny < 0.93 || Math.abs(h.y - P.p0[1]) > 0.35) return;
  const q = planTo(m, { p: [h.x, h.y, h.z], n: [h.nx, h.ny, h.nz], out: o, tan: P.tan, mat: h.mat }, 'deck', P.vT);
  if (q && q.tf > 0.2) { fly.plan = q; fly.want = null; m.S.ground = null; }
}

/** Follows the free path until it meets something. */
export function predict(m) {
  const { W, T } = m, h = W.hit, g = T.g, step = 0.06, v = [...m.vel]; let p = mad(m.p, m.n, 0.04);
  for (let t = 0; t < 4; t += step) {
    const q = [p[0] + v[0] * step, p[1] + v[1] * step - g / 2 * step * step, p[2] + v[2] * step], d = v3.sub(q, p), l = v3.len(d) || 1e-6;
    if (W.cast(p[0], p[1], p[2], d[0] / l, d[1] / l, d[2] / l, l)) {
      const k = h.t / l; if (!(h.ny < 0.2 && t < 0.03)) return { t: t + k * step, p: [h.x, h.y, h.z], n: [h.nx, h.ny, h.nz], v: [v[0], v[1] - g * k * step, v[2]], mat: h.mat };
    }
    p = q; v[1] -= g * step;
  }
  return null;
}

// --- one step of flight

export function air(m, I, dt) {
  const { S, T } = m, F = m.fly, g = T.g; F.t += dt;
  const from = m.p; let P = F.plan;
  if (P) {
    if (P.kind === 'vert' && I.y < 0.3) F.upHeld = false;
    if (P.kind === 'vert' && !F.upHeld && I.y > T.vert.flick && P.t < P.tf * 0.6) { F.upHeld = true; toDeck(m); P = F.plan; }
    const rest = Math.max(0, P.t + dt - P.tf); P.t = Math.min(P.tf, P.t + dt); m.rest = rest; const s = P.t / P.tf, q = hermite(P.p0, P.v0, P.p1, P.v1, s, P.tf), v = hermiteV(P.p0, P.v0, P.p1, P.v1, s, P.tf);
    const r = Math.sin(Math.PI * s), w = P.drift * r * r, wv = P.drift * Math.PI / P.tf * Math.sin(2 * Math.PI * s);
    q[0] += P.out[0] * w; q[2] += P.out[2] * w; v[0] += P.out[0] * wv; v[2] += P.out[2] * wv;
    q[1] = P.p0[1] + P.vy * P.t - g / 2 * P.t * P.t; v[1] = P.vy - g * P.t;
    m.p = q; m.vel = v;
  } else {
    m.p = [from[0] + m.vel[0] * dt, from[1] + m.vel[1] * dt - g / 2 * dt * dt, from[2] + m.vel[2] * dt]; m.vel = [m.vel[0], m.vel[1] - g * dt, m.vel[2]];
    if (--F.look <= 0) { F.land = predict(m); F.look = T.air.lookEvery; } else if (F.land) F.land.t -= dt;
  }
  const leftT = P ? P.tf - P.t : F.land ? Math.max(0, F.land.t) : 2;
  // --- up: turned bit by bit to match the ground it will meet
  const old = m.n; let n;
  if (P) {
    const s = P.t / P.tf; n = bend(P.n0, P.n1, smooth(0, 1, s));
    if (P.kind === 'vert') n = norm(v3.lerp(n, UP, T.vert.upright * P.tall * Math.sin(Math.PI * s) ** 2));
  } else {
    const L = F.land, to = L && L.n[1] > 0.3 ? L.n : UP, goal = F.t < 0.5 && leftT > 0.5 ? UP : to;
    n = bend(old, goal, clamp(dt * (leftT > 0.5 ? 3 : 1.8 / Math.max(0.05, leftT)), 0, 0.25));
  }
  m.q = quat.mul(quat.between(old, n), m.q); m.n = n;
  if (!F.glide) spins(m, I, dt, leftT);
  m.q = quat.norm(m.q);

  S.vel = m.vel; S.speed = v3.len(m.vel); S.lean = damp(S.lean, 0, 5, dt); m.turn = damp(m.turn, 0, 5, dt); S.brake = damp(S.brake, 0, 10, dt);
  m.load = damp(m.load, 0, 16, dt); S.load = m.load; m.loadNow = 0; m.bendRate = 0; m.slip = 0; S.slip = damp(S.slip, 0, 8, dt); S.slide = damp(S.slide, 0, 14, dt); S.pump = damp(S.pump, 0, 8, dt);
  F.top = Math.max(F.top, m.p[1]);
  const late = why => { F.popped = true; m.vel[1] = Math.max(m.vel[1], 0) + Math.sqrt(2 * g * T.pop.low * 1.2); S.popT = 0; F.look = 0; m.charge = 0; S.crouch = 0; m.bus.emit('pop', { power: 0.4, pos: [...S.pos], pop: S.pop }); };
  if (!F.glide) {
    Object.assign(S.air, { t: F.t, height: m.p[1] - F.y0, peak: F.top - F.y0, body: deg(F.yaw) * bodySign(S), left: leftT });
    if (P && P.kind === 'vert') S.ground = { n, mat: P.mat, slope: Math.acos(clamp(n[1], -1, 1)), vert: true, wall: false };
    S.tuck = damp(S.tuck, S.trick && S.trick.hold ? 1 : 0, 8, dt);
    tricks(m, I, dt, leftT);
    if (I.pressed.ollie) m.offT = S.time;
    if (I.released.ollie && S.time - (m.offT || -9) < 0.6 && leftT < T.pop.buffer) m.late = S.time;
    if (!F.popped && F.t < T.pop.coyote && I.released.ollie && !P) late();
  } else if (I.released.ollie || I.pressed.flip) { // popped just after the edge
    begin(m); late(); if (I.pressed.flip) m.next = { ...bufferTrick(m, 'flip', I), t: S.time + 0.3 };
  }
  // --- edges
  if ((I.grind || m.want) && m.noLock <= 0 && F.t > 0.04 && lockNear(m, I)) return;

  if (P) {
    if (P.t > 0.1 && leftT > 0.12 && blocked(m, from)) { F.plan = null; F.look = 0; return; }
    if (P.t >= P.tf) { m.p = [...P.p1]; touch(m, { n: P.n1, mat: P.mat, p: P.p1 }, I); if (!m.fly && S.mode !== 'bail') m.p = mad(m.p, m.dir, m.v * m.rest); }
    return;
  }
  meet(m, from, I, dt);
}
function blocked(m, a) {
  const d = v3.sub(m.p, a), l = v3.len(d); return l > 1e-5 && m.W.cast(a[0], a[1], a[2], d[0] / l, d[1] / l, d[2] / l, l + 0.02);
}

/** Turning in the air: the stick spins, letting go settles onto the nearest half turn that will land straight. */
function spins(m, I, dt, leftT) {
  const { S, T, A } = m, F = m.fly, P = F.plan, K = T.air, u = m.n;
  // The stick that chose a grab or a flip does not spin the skater too, until it has been let go once.
  if (Math.abs(I.x) < 0.25) F.hush = false; else if (I.special && !((F.spun || 0) > 0.12 || Math.abs(F.w) > 3.5)) F.hush = true; // it is choosing a special
  const x = F.hush || Math.abs(I.x) < 0.25 ? 0 : (I.x - Math.sign(I.x) * 0.15) / 0.85, vert = P && P.kind === 'vert';
  // How far off is straight, once the frame has come round to the landing?
  const n1 = P ? P.n1 : F.land ? F.land.n : UP, v1 = P ? [P.v1[0], P.vy - T.g * P.tf, P.v1[2]] : F.land ? F.land.v : m.vel;
  const way = flat(v1, n1), f1 = quat.rot(quat.between(u, n1), ahead(m)); let c = null;
  if (x) { F.used = true; F.spun = (F.spun || 0) + dt; F.letGo = false; } else if (F.used) F.letGo = true;
  if (v3.len(way) > 0.6) {
    const off = angleAbout(f1, way, n1) - F.extra; let guess;
    if (x) guess = F.w * leftT * 0.92;
    else if (F.used) guess = F.w * leftT * 0.6;
    else if (vert && I.y > -0.5) { // no spin asked: come down nose first, turning the way the skater drifts
      if (!F.side) { const s = dot(cross(u, ahead(m)), v3.mul(P.tan, P.vT)); F.side = Math.abs(s) > 0.25 ? Math.sign(s) * S.travel : Math.abs(m.turn) > 0.1 ? Math.sign(m.turn) : S.stance === 'goofy' ? -1 : 1; }
      guess = (S.travel > 0 ? F.side * Math.PI : 0) - F.yaw;
    } else guess = -F.yaw * 0.5;
    let best = Infinity;
    for (let k = -8; k <= 8; k++) { const q = off + k * Math.PI, d = Math.abs(q - guess) - (F.want !== null && Math.abs(F.yaw + q - F.want) < 0.3 ? 0.4 : 0); if (d < best) { best = d; c = q; } }
    F.want = F.yaw + c;
    const miss = Math.abs(c - guess); if (x ? leftT > A.pullT || miss > A.pull : miss > A.free && F.used) c = null;
  }
  const most = (vert || (P && P.tf > 1.1) || F.top - F.y0 > 1.2 ? K.spinVert : K.spinMax) * (S.trick && S.trick.kind === 'grab' && S.trick.hold ? K.spinTuck : 1);
  let a;
  if (x && c === null) a = clamp((-x * most - F.w) * 14, -K.spinUp, K.spinUp);
  else if (c !== null) { const t = Math.max(0.05, leftT); a = clamp((6 * c - 4 * F.w * t) / (t * t), -60, 60); } // least effort, stopping just there
  else a = clamp(-F.w * 5, -K.spinDown, K.spinDown);
  F.w = clamp(F.w + a * dt, -most * 1.15, most * 1.15);
  turnBody(m, F.w * dt); S.spin = F.w;
}
function turnBody(m, r) { m.q = quat.mul(quat.axis(m.n, r), m.q); m.fly.yaw += r; }

// --- tricks

export const bufferTrick = (m, kind, I) => ({ kind, dir: I.dir, taps: I.taps || taps(m, kind), special: I.special });

function startTrick(m, q, leftT) {
  const { S, T } = m, K = T.trick; let def = q.def || (q.special && pick(m, 'special', q.dir)) || pick(m, q.kind, q.dir, q.taps); if (!def) return;
  // Not enough air for that much turning (a 900 off a kerb): the ordinary trick of that direction instead.
  if (Math.abs((def.move || {}).body || 0) / 360 * K.bodyTurn > leftT - 0.1) { q = { ...q, special: false }; def = pick(m, q.kind, q.dir, 1); if (!def || Math.abs((def.move || {}).body || 0) / 360 * K.bodyTurn > leftT - 0.1) return; }
  const v = def.move || {}, grab = def.family === 'grab', body = rad(v.body || 0) * bodySign(S);
  const turns = Math.max(Math.abs(v.roll || 0), Math.abs(v.shuv || 0) / 300, Math.abs(v.pitch || 0), 1);
  let dur = K.reach;
  if (!grab) {
    dur = v.dur || clamp(K.short + 0.11 * (turns - 1), K.short, K.long);
    if (Math.abs(v.body || 0) > 90) dur = Math.max(dur, Math.abs(v.body) / 360 * 0.52);
    dur = Math.max(K.tight * Math.max(1, turns * 0.62), Math.min(dur, (leftT - 0.1) * 0.92));
  }
  S.trick = { def, t: 0, dur, p: 0, caught: false, hold: grab, kind: grab ? 'grab' : v.late ? 'late' : 'flip', by: q.kind, special: !!q.special };
  m.bodyTo = body; m.bodyAt = 0; m.bodyP0 = 0; m.fly.extra = body; if (body) m.fly.used = true;
  m.startTime = S.time; m.bus.emit('trick', { def, kind: S.trick.kind, instead: !!q.instead });
}
function tricks(m, I, dt, leftT) {
  const { S, T, A } = m, K = T.trick, F = m.fly; let t = S.trick;
  if ((I.pressed.flip || I.pressed.grab || I.pressed.special) && Math.abs(I.x) > 0.25 && !((F.spun || 0) > 0.12 || Math.abs(F.w) > 3.5)) { F.hush = true; F.w *= 0.3; if (Math.abs(F.yaw) < 0.4) F.used = false; }
  if (I.pressed.grab && t && t.kind === 'foot' && S.time - (m.taps.foot ? m.taps.foot.t : -9) < K.twoTap) { secondFoot(m, I); return; }
  for (const kind of ['flip', 'grab']) if (I.pressed[kind]) {
    const q = bufferTrick(m, kind, I);
    if (t && t.by === kind && q.taps === 2 && t.p < 0.45 && S.time - m.startTime < K.twoTap && !q.special) { // the second trick of this direction instead
      const def = pick(m, kind, q.dir, 2), at = t.p; if (def && def.id !== t.def.id) { startTrick(m, { ...q, def, instead: true }, leftT); t = S.trick; if (t.kind !== 'grab') { t.p = at * 0.6; t.t = t.p * t.dur; } }
    } else m.next = { ...q, t: S.time + K.wait };
  }
  if (I.pressed.special && !I.pressed.flip && !I.pressed.grab) { const def = pick(m, 'special', I.dir); if (def) { if (/grind|slide|lip|^plant/.test(def.family)) m.want = { def, t: 1.2 }; else m.next = { kind: def.family === 'grab' ? 'grab' : 'flip', dir: I.dir, def, special: true, t: S.time + K.wait }; } }
  if (m.next) {
    if (S.time > m.next.t) m.next = null;
    else if (F.t > 0.03 && leftT > 0.16 && (!t || (t.kind === 'grab' ? !t.hold : t.caught) || t.kind === 'foot' && t.p > 0.6)) { const q = m.next; m.next = null; startTrick(m, q, leftT); t = S.trick; }
  }
  if (!t) return;
  t.t += dt;
  if (t.kind === 'grab') {
    const keep = t.special ? I.special || I.grab || t.t < 0.5 : I.grab || t.t < 0.24;
    if (t.hold && (!keep || (leftT < 0.15 && m.level !== 'real'))) t.hold = false;
    if (t.hold) { t.p = Math.min(1, t.p + dt / K.reach); if (t.p >= 1) t.caught = true; } else { t.p = Math.max(0, t.p - dt / K.letGo); if (t.p <= 0) S.trick = null; }
  } else if (t.kind === 'foot') {
    if (!F.whole) { F.whole = Math.max(0.25, leftT - 0.1); const b = rad((t.def.move || {}).body || 0) * bodySign(S); m.bodyTo = b; m.bodyAt = 0; m.bodyP0 = t.p; F.extra = b; if (b) F.used = true; }
    t.p = Math.min(1, t.p + dt * 0.75 / F.whole); if (t.p > 0.9 && !t.caught) { t.caught = true; t.end = t.t; m.bus.emit('catch', { def: t.def }); }
  } else {
    const need = (1 - t.p) * t.dur, have = leftT - 0.07, k = need > have ? clamp(need / Math.max(0.02, have), 1, A.hurry) : 1;
    t.p = Math.min(1, t.p + dt / t.dur * k);
    if (t.p >= K.caughtAt && !t.caught) { t.caught = true; t.end = t.t; m.bus.emit('catch', { def: t.def }); }
  }
  // the trick's own turn of the body
  if (m.bodyTo) { const at = m.bodyTo * smooth(m.bodyP0 + 0.02, 0.96, t.kind === 'grab' ? Math.min(1, t.t / 0.6) : t.p); if (Math.abs(at) > Math.abs(m.bodyAt)) { turnBody(m, at - m.bodyAt); m.bodyAt = at; F.extra = m.bodyTo - at; } }
  if (S.trick && t.kind !== 'grab' && t.p >= 1 && t.t - t.end > K.keep) S.trick = null;
  if (!S.trick) { m.bodyTo = 0; F.extra = 0; }
}

// --- meeting the ground or a wall

function meet(m, from, I, dt) {
  const { S, T, W, p } = m, F = m.fly, h = W.hit, U = F.land && F.land.n[1] > 0.3 && F.land.t < 0.4 ? F.land.n : m.n[1] > 0.4 ? m.n : UP;
  // walls and steps first
  const vh = [m.vel[0], 0, m.vel[2]], vl = v3.len(vh);
  if (vl > 0.3 && F.t > 0.03) {
    const d = v3.mul(vh, 1 / vl);
    for (const up of [0.10, 0.75]) if (W.cast(p[0] + m.n[0] * up - d[0] * 0.1, p[1] + m.n[1] * up, p[2] + m.n[2] * up - d[2] * 0.1, d[0], 0, d[2], 0.38 + vl * dt) && h.fy < 0.45 && h.ny < 0.5) {
      const f = [h.fx, h.fy, h.fz], hp = [h.x, h.y, h.z], hh = [h.nx, h.ny, h.nz];
      if (up < 0.2 && F.land && F.land.t < 0.12 && F.land.n[1] > 0.3 && dot(hh, F.land.n) > 0.5) continue; // the ramp it is about to land on
      if (up < 0.2) { // just short of the top of a ledge: feet pull the board up onto it
        const top = W.cast(hp[0] + d[0] * 0.08, p[1] + 0.6, hp[2] + d[2] * 0.08, 0, -1, 0, 0.7) && h.ny > 0.8 ? h.y - p[1] : 9;
        if (top < 0.03 + m.A.below && -dot(f, d) > 0.3) { const v = [m.vel[0], Math.max(m.vel[1], 0.5), m.vel[2]]; shift(m, [p[0], p[1] + Math.max(0, top) + 0.03, p[2]], m.q, v, 18); m.vel = v; F.look = 0; return; }
      }
      if (hitWall(m, hh, hp, I)) return;
      break;
    }
  }
  // the floor: the middle and both axles
  if (F.t < 0.1 && dot(m.vel, U) > 0.6) return;
  const f = ahead(m), a = T.board.axle; let best = null;
  for (const s of [0, a, -a]) {
    if (s && dot(f, m.vel) * s < 0 && F.t < 0.4 && !F.popped) continue; // rolling off something: the axle behind just comes along
    const x = p[0] + f[0] * s, y = p[1] + f[1] * s, z = p[2] + f[2] * s;
    if (!W.cast(x + U[0] * 0.4, y + U[1] * 0.4, z + U[2] * 0.4, -U[0], -U[1], -U[2], 0.4)) continue;
    const n = [h.nx, h.ny, h.nz]; if (dot(n, U) < 0.35 || dot(m.vel, n) > 0.25) continue;
    const hit = { h: 0.4 - h.t, n, s, mat: h.mat, p: [h.x - f[0] * s, h.y - f[1] * s, h.z - f[2] * s] };
    if (s === 0) { best = hit; break; }
    if (hit.h > 0.05 && (!best || hit.h > best.h)) best = hit;
  }
  if (!best) { // fast things can pass between two looks
    if (F.glide || !blocked(m, from)) return; const n = [h.nx, h.ny, h.nz]; if (n[1] < 0.3) { if (F.t > 0.05) hitWall(m, n, [h.x, h.y, h.z], I); return; } best = { n, mat: h.mat, p: [h.x, h.y, h.z], s: 0, h: 0 };
  }
  if (best.s) { // one axle caught the edge: slide the board onto whatever that is
    const q = mad(best.p, f, best.s); best.p = W.cast(q[0] + U[0] * 0.4, q[1] + U[1] * 0.4, q[2] + U[2] * 0.4, -U[0], -U[1], -U[2], 0.5) ? [h.x, h.y, h.z] : q;
  }
  if (!F.glide && F.t > 0.1) { // onto a rail without asking
    const e = W.edgesNear(best.p, 0.16).find(e => e.edge.type === 'rail');
    if (e) { if (m.A.auto && lockNear(m, I, 0.5, false, true)) return; if (!m.A.auto) { S.vel = m.vel; return bail(m, 'rail'); } }
  }
  touch(m, best, I);
}

/** Wheels meet the ground: is it a landing or a fall? */
export function touch(m, hit, I) {
  const { S, T, A } = m, F = m.fly, n = hit.n, v = m.vel, vn = Math.max(0, -dot(v, n)), vt = mad(v, n, -dot(v, n)), speed = v3.len(vt);
  const f = norm(flat(quat.rot(quat.between(m.n, n), ahead(m)), n)), quiet = F.glide, t = S.trick;
  let travel = S.travel, miss = 0;
  if (speed > 0.25) { travel = dot(f, vt) >= 0 ? 1 : -1; miss = Math.acos(clamp(Math.abs(dot(f, vt)) / speed, 0, 1)); }
  const tilt = Math.acos(clamp(dot(m.n, n), -1, 1)), flip = t && (t.kind === 'flip' || t.kind === 'late');
  if (!quiet) {
    let cause = null;
    if (flip && t.p < A.caught) cause = 'uncaught';
    else if (t && t.kind === 'grab' && t.hold && m.level === 'real') cause = 'grab';
    else if (miss > A.yaw && speed > 1.6 && !(F.letGo && m.level === 'easy')) cause = 'sideways';
    else if (tilt > A.tilt) cause = 'tilt';
    else if (vn > A.impact) cause = 'slam';
    if (cause) { S.vel = v; m.p = mad(hit.p, n, 0.03); return bail(m, cause, { n, mat: hit.mat }); }
  }
  m.fly = null; m.n = n; m.mat = hit.mat;
  shift(m, [...hit.p], quat.look(f, n), null, 20); m.dpv = [0, 0, 0]; { const d = dot(m.dp, n); if (d < 0) m.dp = mad(m.dp, n, -d); } // never shown under the ground
  m.dir = speed > 0.05 ? v3.mul(vt, 1 / speed) : v3.mul(f, travel); S.travel = travel;
  m.slip = angleAbout(v3.mul(m.dir, travel), f, n); m.v = speed * (quiet || miss < 0.36 ? 1 : lerp(0.92, 0.55, smooth(0.36, 1.1, miss)));
  S.ground = { n, mat: hit.mat, slope: Math.acos(clamp(n[1], -1, 1)), vert: false, wall: false };
  m.bendRate = 0; m.loadNow = 1; m.backT = 0;
  S.vel = v3.mul(m.dir, m.v); S.speed = m.v; S.spin = 0;
  if (quiet) { if (vn > 1.2) m.load += vn * 0.3; return; }
  const late = flip && !t.caught;
  const quality = late || miss > 0.62 || vn > 8 || tilt > 0.8 ? 'sketchy' : miss > 0.30 || vn > 6 ? 'ok' : 'clean';
  if (late) m.bus.emit('catch', { def: t.def });
  S.land = { t: 0, v: vn, quality }; S.air = null; S.trick = null; m.next = null; m.bodyTo = 0;
  if (quality === 'sketchy') m.v *= 0.86;
  mode(m, 'ride'); m.load += vn * 0.35;
  m.bus.emit('land', { quality, v: vn, mat: hit.mat, pos: [...hit.p], airT: F.t });
  m.landGrind = I.grind && n[1] < 0.96;
  if (I.grind && n[1] > 0.9 && m.v > 0.8) startManual(m, I);
  else if (m.late && S.time - m.late < T.pop.buffer + 0.05) { m.late = 0; m.queue = { t: 0.05, none: true }; }
  if (I.ollie) m.bufHeld = true;
}
