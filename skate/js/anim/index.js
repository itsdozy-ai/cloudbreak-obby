// The skater's movement. createAnimator().update(S, dt) turns the state of the simulation into a pose:
// 1. a movement (ride, air, grabs, grinds, holds, on foot) fills in a figure: numbers for hips, chest, hands, feet, board;
// 2. the figure becomes places and turns, is mirrored for goofy or nose tricks, and is smoothed over changes (blend.js);
// 3. breathing, small sway and springy hands are added, feet on the ground are pinned, and body.js solves the skeleton.
import { v3, quat, clamp, smooth, damp, TAU } from '../core/math.js';
import { newPose, COUNT, ANKLE, B, OFFSET, LENGTH } from '../core/rig.js';
import { RAD } from './deck.js';
import { newControls, mirror } from './controls.js';
import { NEUTRAL, build } from './figure.js';
import { Blend } from './blend.js';
import { solve } from './body.js';
import { rolling, pushing, braking, powerslide, dropping, walling } from './ride.js';
import { flying, flipping, near } from './air.js';
import { grabbing, GRABS } from './grabs.js';
import { grinding, GRINDS } from './grinds.js';
import { holding, HOLDS } from './holds.js';
import { tipOver } from './flipover.js';
import { onFoot, cheer, WALKS } from './walk.js';
import { stepOff, flyOff } from './footplants.js';
import { stage } from './stage.js';

const { add, sub, mul, len } = v3, rot = quat.rot, qm = quat.mul;
const LEG = LENGTH[B.shinL] + LENGTH[B.footL], BALL = 0.115, HALF = [0, 1, 0, 0];

export function createAnimator() {
  const C = newControls(), blend = new Blend(), pose = newPose(), P = { ...NEUTRAL };
  // What is remembered from frame to frame.
  const M = { F: null, key: '', time: 0, half: false, pins: [null, null], turn: 0, bank: 0, look: 0, arms: [0, 1].map(() => ({ p: [0, 0, 0], v: [0, 0, 0] })), nod: 0, toes: [0, 0], swapped: false, walk: { phase: 0 }, old: null };
  const K = { S: null, dt: 0, time: 0, posts: [], pins: [null, null], M };
  // A movement asks for a foot (0 front, 1 back) to stay on its spot of the ground, with the heel raised by so much.
  K.pin = (i, on, heel = 0) => { K.pins[i] = on ? heel : null; };
  // Something to do once the figure is built: a hand takes hold of the board, or presses on something.
  K.post = fn => K.posts.push(fn);

  /** Reads the state into "regular rider, tail end" terms. */
  function read(S, dt) {
    K.S = S; K.dt = dt; K.time = M.time; K.posts.length = 0; K.part = ''; K.rate = 16; K.cut = false; K.spun = null; K.pins[0] = K.pins[1] = null;
    const foot = S.mode === 'walk' || S.mode === 'getup' || S.mode === 'bail';
    K.mx = S.stance === 'goofy' ? -1 : 1; K.mz = foot ? 1 : S.pop > 0 ? -1 : 1;
    if (S.mode === 'ride' && S.push) K.mz = S.travel < 0 ? -1 : 1; // he pushes with the foot that is behind
    const def = S.trick?.def || S.grind?.def || S.hold?.def; K.def = def;
    if (def?.id === 'anti-casper') K.mz = -K.mz;
    if (S.mode === 'lip' || (S.mode === 'plant' && def?.family !== 'footplant')) { K.mz = 1; if (S.travel < 0) K.mx = -K.mx; }
    const my = K.my = K.mx * K.mz;
    K.ct = S.travel * K.mz;
    // Tricks named for the nose have their turning written as it looks from outside; the others are mirrored with him.
    K.signY = K.mz < 0 && def && /^nollie|^gingersnap|^helipop|^ghetto-bird/.test(def.id) ? -1 : 1;
    K.speed = Math.abs(S.speed ?? len(S.vel));
    // How fast the frame itself is turning, measured, so carving leans follow what is really happening.
    let w = S.spin || 0;
    if (M.F && foot) { const m = quat.toVec(qm(quat.inv(M.F.q), S.rot))[1] / dt; if (Math.abs(m) < 25) w = m; }
    K.spin = w * my;
    M.turn = damp(M.turn, S.mode === 'air' ? 0 : clamp(w, -4, 4), foot ? 14 : 9, dt); K.turn = M.turn * my;
    K.lean = (S.lean || 0) * K.mx;
    // The sideways push he feels: turning at speed, and gravity across a slope. He leans so that it goes through his feet.
    let b = 0;
    if (S.mode === 'ride' || S.mode === 'manual') {
      const up = rot(quat.inv(S.rot), [0, 1, 0]);
      b = Math.atan2(up[0] * 0.8 + clamp(M.turn * K.speed * S.travel / 9.81, -0.7, 0.7), Math.max(0.7, S.load ?? 1)) / RAD;
      b = clamp(b + (S.lean || 0) * 5, -32, 32) * smooth(0.2, 1.5, K.speed);
    } else if (S.mode === 'wall') b = 24 * (S.wall?.side || 0); // on a wall he leans uphill
    M.bank = damp(M.bank, b, 9, dt); K.bank = M.bank * K.mx;
    // Which way he is going, seen from the frame.
    let look = K.ct > 0 ? 0 : 180;
    if (S.mode === 'air' || ((S.mode === 'ride' || S.mode === 'manual' || S.mode === 'wall') && K.speed > 0.6 && S.vel)) { const v = rot(quat.inv(S.rot), S.vel || [0, 0, 0]); look = Math.hypot(v[0], v[2]) > 0.8 ? Math.atan2(v[0] * K.mx, v[2] * K.mz) / RAD : S.mode === 'air' ? M.look : look; }
    K.back = 0.5 - 0.5 * Math.cos(look * RAD); // 0 rolling nose first, 1 tail first, between the two while the board slides round
    M.look = look; K.look = near(look, -75) + (Math.abs(look) < 1 ? -6 : Math.abs(look) > 179 ? 15 : 0);
    K.popped = S.air ? S.popT <= S.air.t + 0.09 : false;
  }

  /** Picks the movement, fills in the figure P, and names it: a new name means a new movement to blend into. */
  function move(S) {
    let key = S.mode;
    if (S.mode === 'bail' || S.mode === 'getup' || S.mode === 'walk') return onFoot(P, K);
    if (S.mode === 'ride' || S.mode === 'wall') {
      rolling(P, K);
      if (S.mode === 'wall') walling(P, K);
      if (S.drop) { dropping(P, K, S.drop); key += 'drop'; }
      if (S.push) { pushing(P, K); key += K.part; }
      else { if (S.brake > 0.03 && !S.slide && K.speed > 0.3) braking(P, K, smooth(0, 1, S.brake)); if (S.slide) powerslide(P, K, S.slide * 82 * K.my); }
      if (S.trick?.kind === 'foot') { stepOff(P, K, clamp(S.trick.t / 0.2)); key += 'foot'; }
      key += K.mz;
    } else if (S.mode === 'air') {
      flying(P, K);
      const tr = S.trick, mv = tr?.def?.move;
      if (tr && mv && tr.kind === 'foot') { const u = clamp(S.air.t / Math.max(0.35, S.air.t + S.air.left)); if (u < 0.75) { flyOff(P, K, mv, u); } key += 'foot' + (u < 0.66); }
      else if (tr && mv) {
        const hand = tr.kind === 'grab' ? tr.hold : !!(mv.hand || mv.hands) || (Math.abs(mv.body || 0) >= 540 && tr.def.id !== 'ollie-540'), first = hand && tr.kind !== 'grab' && mv.roll && !mv.boardOff ? 0.40 : 0;
        if (tr.kind !== 'grab' && !tr.caught && (!hand || tr.p < first) && (mv.roll || mv.pitch || mv.phases || (mv.shuv || 0) !== (mv.body || 0))) { flipping(P, K, mv, clamp(first ? tr.p / first : tr.p)); key += 'flip'; }
        else if (tr.kind === 'grab' && hand) { grabbing(P, K, tr); key += tr.def.id; }
        else if (hand && tr.p > first + 0.04 && tr.p < 0.86) { grabbing(P, K, { def: tr.def, t: (tr.p - first) * tr.dur, p: tr.p }); key += tr.def.id; }
        if (mv.invert) tipOver(P, K, mv, tr.p);
      }
      if (!tr || !mv?.invert) M.tip = null;
      if (S.modeT < 0.2) K.rate = 24;
    } else if (S.mode === 'grind') { grinding(P, K); key += S.grind?.def?.id; }
    else { holding(P, K); key += (S.hold?.def?.id || '') + K.part; }
    if (M.cheer !== undefined && S.mode === 'ride') { M.cheer += K.dt; if (M.cheer > 1.5 || S.crouch > 0.1) M.cheer = undefined; else cheer(P, M.cheer); }
    return key;
  }

  /** A board that has turned more than a quarter under him is the same board the other way round: the feet go to the ends
   *  as they are now, and only the drawing remembers that nose and tail have swapped. */
  function boardWay() {
    if (K.spun === null) { if (M.swapped) { M.half = !M.half; M.swapped = false; } return; }
    M.swapped = Math.abs(Math.round(K.spun / 180)) % 2 === 1;
    if (M.swapped) { P.bdYaw -= 180 * Math.sign(K.spun); P.bdNose = -P.bdNose; P.bdRoll = -P.bdRoll; }
  }

  /** The neck: a head turns quickly but never whips, and goes round the front of the body, not through the back. */
  function turnHead(dt) {
    const my = K.my, want = clamp(near(P.lkYaw, P.chYaw) - P.chYaw, -80, 80) * my, d = want - (M.neck ?? want), top = 620 * dt;
    M.neck = (M.neck ?? want) + clamp(d * (1 - Math.exp(-22 * dt)), -top, top); P.lkYaw = P.chYaw + M.neck * my;
  }

  function update(S, dt) {
    dt = clamp(dt || 1 / 60, 1 / 480, 0.1);
    M.time += dt; read(S, dt);
    const F = { p: S.pos, q: S.rot }, key = move(S), vel = S.vel || [0, 0, 0]; boardWay(); turnHead(dt);
    // Coming down from a handplant, up from a layback or off his back takes longer than a change of stance.
    if (M.off && M.time - M.off > 0.05) M.off = 0;
    if (M.was !== S.mode && /layback/.test(M.key)) blend.hips.ov = add(blend.hips.ov, [0, 3, 0]); // up first, then across: not through his own feet
    if (M.was !== S.mode) { M.slow = M.was === 'plant' || M.was === 'stance' || /layback/.test(M.key) ? 0.6 : 0; M.was = S.mode; M.over = rot(C.hips.q, [0, 1, 0])[1] < -0.3; }
    if (M.slow > 0) { M.slow -= dt; K.rate = Math.min(K.rate, 9); }
    M.hang = Math.max(M.slow > 0 && M.over ? M.slow / 0.3 : 0, (M.hang || 0) - dt / 0.3);
    for (const l of C.foot) { l.quick = M.slow > 0 ? (M.over ? 2.7 : 3.4) : 0; l.hang = M.hang; } for (const h of C.hand) h.quick = S.mode === 'plant' || M.slow > 0 ? 3.2 : 0; // upside down the hand takes hold of the board while he goes over, not at once
    build(P, C);
    for (const f of K.posts) f(C);
    mirror(C, K.mx, K.mz);
    if (M.half !== M.swapped) { C.board.q = qm(C.board.q, HALF); for (const l of [...C.foot, ...C.hand]) { l.held.p[0] *= -1; l.held.p[2] *= -1; l.held.q = qm(HALF, l.held.q); } }

    // Has the frame itself jumped (locking onto a rail, stepping off, being put somewhere else)?
    let jump = null, kick = null, cut = key !== M.key || K.cut;
    if (M.F) {
      const inv = quat.inv(F.q), g = { p: add(M.F.p, mul(M.F.v, dt)), q: qm(quat.fromVec(mul(M.F.w, dt)), M.F.q) };
      const d = sub(g.p, F.p), a = len(quat.toVec(qm(g.q, inv)));
      if (len(sub(M.F.p, F.p)) > 1.5 + len(M.F.v) * dt * 2) { blend.reset(); M.pins = [null, null]; M.F = null; } // put somewhere else: no blending
      else {
        if (cut ? len(d) > 0.004 || a > 0.01 : len(d) > 0.03 + 60 * dt * dt || a > 0.12 + 120 * dt * dt) jump = { r: qm(inv, g.q), m: rot(inv, d) };
        // The body keeps the speed and the turning the frame had when the movement changed: added now, and what the frame does from here on taken off again next time.
        const now = { v: mul(sub(F.p, M.F.p), 1 / dt), w: mul(quat.toVec(qm(F.q, quat.inv(M.F.q))), 1 / dt) }, cap = (v, m) => { const l = len(v); return l > m ? mul(v, m / l) : v; };
        if (cut && !M.fresh && M.F.now) { M.held = M.F.now; kick = { v: [0, 0, 0], w: [0, 0, 0] }; }
        else if (M.fresh && M.held && !jump) { kick = { v: rot(inv, mul(cap(sub(M.held.v, now.v), 7), K.popped ? 0.5 : 1)), w: rot(inv, cap(sub(M.held.w, now.w), 16)) }; M.held = null; }
        M.fresh = cut; F.now = jump ? M.F.now : now;
      }
    }
    M.key = key;
    blend.step(C, dt, { cut, rate: K.rate, jump, kick });
    for (const l of C.foot) if (l.hang > 0 && l.free.p[1] < 0.12) l.free.p[1] = 0.12; // coming round, not through the ground
    if (S.board === 'drop' && C.board.p[1] < 0) { const b = blend.board; b.o[1] = -b.raw[1]; b.ov[1] = -b.v[1]; C.board.p[1] = 0; } // thrown down: it stops on the ground
    life(S, dt, F, !!kick); pin(dt, F);

    C.air = S.mode === 'air'; solve(C, pose, dt);
    for (let i = 0; i < COUNT; i++) { pose.p[i] = add(F.p, rot(F.q, pose.p[i])); pose.q[i] = quat.norm(qm(F.q, pose.q[i])); }
    pose.board.p = add(F.p, rot(F.q, pose.board.p)); pose.board.q = quat.norm(qm(F.q, pose.board.q));
    M.F = { p: F.p.slice(), q: F.q.slice(), v: vel.slice(), w: rot(F.q, [0, S.spin || 0, 0]), now: F.now || null };
    return M.old ? leave(dt) : pose;
  }

  /** What never stops: breath, sway, hands that lag behind, a nod to the music. */
  function life(S, dt, F, kicked) {
    const t = M.time, vel = S.vel || [0, 0, 0];
    // Hands on springs: they keep their speed when the body stops or starts.
    if (M.vel && !kicked) { let dv = rot(quat.inv(F.q), sub(vel, M.vel)); const l = len(dv); if (l > 6) dv = mul(dv, 6 / l); for (const a of M.arms) a.v = sub(a.v, mul(dv, 0.34)); }
    M.vel = vel.slice();
    for (let i = 0; i < 2; i++) {
      const a = M.arms[i], h = C.hand[i], w = 13 + i, z = 0.55, n = Math.ceil(dt / 0.012), e = dt / n;
      for (let k = 0; k < n; k++) { a.v = add(a.v, mul(add(mul(a.p, -w * w), mul(a.v, -2 * z * w)), e)); a.p = add(a.p, mul(a.v, e)); }
      const l = len(a.p); if (l > 0.13) a.p = mul(a.p, 0.13 / l);
      const free = 1 - Math.max(h.w, h.plant || 0, h.turn), s = i * 1.7; // small, never the same on both sides
      h.free.p = add(h.free.p, mul(add(a.p, [0.0075 * (Math.sin(t * 1.31 + s) + 0.6 * Math.sin(t * 2.17 + 2 * s)), 0.0075 * (Math.sin(t * 1.07 + 1 + s) + 0.5 * Math.sin(t * 2.63 + s)), 0.0075 * Math.sin(t * 0.93 + 2 + s)]), free));
    }
    const ok = S.mode === 'plant' ? 0.4 : 1, breath = Math.sin(t * 1.9);
    C.hips.p = add(C.hips.p, [0.006 * ok * Math.sin(t * 3.4 + 0.4) * Math.sin(t * 0.7), 0.003 * ok * breath, 0.006 * ok * Math.sin(t * 2.3)]);
    C.chest = qm(quat.fromVec([0.010 * Math.sin(t * 1.23) * ok, 0.014 * Math.sin(t * 0.91 + 1) * ok, 0.010 * Math.sin(t * 1.57 + 2) * ok]), qm(C.chest, quat.x(-0.012 * breath)));
    C.head = qm(quat.fromVec([0.012 * Math.sin(t * 0.83), 0.030 * Math.sin(t * 0.47 + 1) + 0.012 * Math.sin(t * 1.9), 0]), C.head);
    // Headphones on: standing about, he nods along at a relaxed beat (92 a minute).
    const idle = (S.mode === 'ride' && !S.push && K.speed < 0.3 && !(S.crouch > 0.05)) || (S.mode === 'walk' && (S.walk?.speed || 0) < 0.2 && !S.walk?.air);
    M.nod = damp(M.nod, idle && S.modeT > 1.2 ? 1 : 0, 2, dt);
    if (M.nod > 0.01) {
      const beat = t * TAU * 92 / 60, n = Math.pow(0.5 + 0.5 * Math.cos(beat), 2) - 0.35;
      C.head = qm(C.head, quat.x(0.16 * n * M.nod)); C.chest = qm(C.chest, quat.x(0.022 * n * M.nod)); C.hips.p[1] -= 0.006 * (0.5 + 0.5 * Math.cos(beat)) * M.nod;
    }
  }

  /** Feet on the ground stay where they touched, whatever the body does. */
  function pin(dt, F) {
    const inv = quat.inv(F.q), swap = K.mx * K.mz < 0; let tread = null; M.step = M.next || [null, null]; M.next = [null, null];
    // Shown rolling on the spot (the trick book): the ground slides by under him instead.
    if (M.F) { const go = mul(K.S.vel || [0, 0, 0], dt); if (len(go) > 0.5 * dt && len(sub(F.p, M.F.p)) < 0.2 * len(go)) tread = [go[0], 0, go[2]]; }
    for (let i = 0; i < 2; i++) {
      const f = C.foot[i], heel = K.pins[swap ? 1 - i : i]; let n = M.pins[i]; if (heel === null) M.next[i] = f.w > 0 ? null : add(F.p, rot(F.q, add(f.free.p, rot(f.free.q, [0, -ANKLE, BALL]))));
      if (heel === null) { if (n) { M.pins[i] = null; blend.letGo(i, n.p, n.v, n.q); f.free.p = n.p.slice(); f.free.q = n.q.slice(); } continue; }
      if (n && tread) n.at = sub(n.at, tread);
      if (f.w > 0) continue;
      const q0 = f.free.q, z = rot(q0, [0, 0, 1]);
      if (!n) { // take the spot under the ball of the foot, as the foot is now
        const ball = add(f.free.p, rot(q0, [0, -ANKLE, BALL])); ball[1] = 0;
        n = M.pins[i] = { at: add(F.p, rot(F.q, ball)), face: qm(F.q, quat.y(Math.atan2(z[0], z[2]))), t: 0, y0: f.free.p[1], tilt: Math.asin(clamp(-z[1], -1, 1)), v: [0, 0, 0], p: f.free.p, q: q0, o: [0, 0, 0], ov: [0, 0, 0] };
        if (M.step && M.step[i]) { const v = mul(sub(n.at, M.step[i]), 1 / dt), l = Math.hypot(v[0], v[2]), c = l > 7 ? 7 / l : 1; if (l < 20) n.ov = [v[0] * c, 0, v[2] * c]; } // it comes down moving: a short slide, not a dead stop
      }
      if (n.t > 0) { const w = 30, e = Math.exp(-w * dt); for (const j of [0, 2]) { const u = n.ov[j] + w * n.o[j]; n.o[j] = (n.o[j] + u * dt) * e; n.ov[j] = (n.ov[j] - u * w * dt) * e; } }
      n.t += dt;
      const ball = rot(inv, sub(add(n.at, n.o), F.p)), k = smooth(0, 0.06, n.t), q = qm(qm(inv, n.face), quat.x(heel * RAD * k + n.tilt * (1 - k)));
      let p = add(ball, rot(q, [0, ANKLE, -BALL])); p[1] += (1 - k) * Math.max(0, n.y0 - p[1]);
      // The spot goes along with him before the leg is stretched out dead straight.
      const top = add(C.hips.p, rot(C.hips.q, OFFSET[i ? B.thighR : B.thighL])), d = sub(p, top), l = len(d), far = LEG * 0.95;
      if (l > far) { const m = mul(d, -(l - far) / l); m[1] = 0; p = add(p, m); n.at = add(n.at, rot(F.q, m)); }
      n.v = mul(sub(p, n.p), 1 / dt); n.p = p; n.q = q; f.free.p = p.slice(); f.free.q = q; f.plant = 1; f.toe = heel * k;
    }
    for (let i = 0; i < 2; i++) C.foot[i].toe = M.toes[i] += (C.foot[i].toe - M.toes[i]) * (1 - Math.exp(-32 * dt)); // toes bend, they do not click
  }

  /** After a fall: the whole body eases from the pose it lay in to the pose it should have. */
  function leave(dt) {
    const O = M.old; O.t += dt; const k = smooth(0, O.dur, O.t);
    if (k >= 1) { M.old = null; return pose; }
    for (let i = 0; i < COUNT; i++) { pose.p[i] = v3.lerp(O.pose.p[i], pose.p[i], k); pose.q[i] = quat.slerp(O.pose.q[i], pose.q[i], k); }
    return pose;
  }

  const book = { def: null, run: null, A: null, last: -1, pose: null };
  return {
    update,
    /** Put down somewhere else: nothing to come from. */
    elsewhere() { M.old = null; },
    from(old, dur = 0.45) { M.lay = v3.sub(old.p[2] || old.p[1], old.p[0]); M.old = { pose: { p: old.p.map(v => v.slice()), q: old.q.map(v => v.slice()) }, t: 0, dur }; },
    /** A big combo landed: fists up for a moment. */
    celebrate() { M.cheer = 0; },
    preview(def, t) {
      if (book.def !== def) { book.def = def; book.run = stage(def); book.last = -1; }
      const R = book.run, x = ((t % R.dur) + R.dur) % R.dur;
      if (x < book.last || book.last < 0) { book.A = createAnimator(); book.last = 0; book.pose = book.A.update(R.at(0), 1 / 60); }
      while (book.last < x - 1e-6) { const d = Math.min(1 / 60, x - book.last); book.last += d; book.pose = book.A.update(R.at(book.last), d); }
      return book.pose;
    },
    poses: { grabs: Object.keys(GRABS), grinds: Object.keys(GRINDS), holds: Object.keys(HOLDS), walk: WALKS },
    debug: { C, P, K, M, blend },
  };
}
