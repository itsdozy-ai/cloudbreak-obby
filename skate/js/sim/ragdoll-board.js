// The skateboard on its own after a bail: it rolls away on its wheels, tumbles, lands on its side or
// upside down, slides, and comes to rest.
//
//   LB = createLooseBoard({world, bus})
//   LB.start(p, q, v, w)      where the board is (its origin, as in the contract), its speed and spin
//   LB.from(pose, prev, dt, vel)  the same from two animated poses
//   LB.step(1/120, R?)        with the ragdoll R given, body and board push each other
//   LB.p, LB.q, LB.settled    also LB.roll (m/s on its wheels), LB.scrape (0..1), LB.v, LB.w, LB.lies
import { v3, quat, clamp } from '../core/math.js';
import { createSolver } from './ragdoll-solver.js';

const MID = [0, 0.074, 0];               // middle of the weight, above the board's origin
const WHEEL = 0.7, WOOD = 0.42, METAL = 0.32; // grip: wheels sideways, deck, trucks
const KICK = Math.tan(20 * Math.PI / 180);
const spots = [];
const spot = (x, y, z, r, grip, axle) => spots.push({ body: 0, at: v3.sub([x, y, z], MID), r, grip, axle });
for (const z of [-0.18, 0.18]) for (const x of [-0.078, 0.078]) spot(x, 0.027, z, 0.027, WHEEL, [1, 0, 0]);
for (const z of [-0.18, 0.18]) { spot(0, 0.052, z, 0.022, METAL); spot(-0.04, 0.045, z, 0.014, METAL); spot(0.04, 0.045, z, 0.014, METAL); }
for (const x of [-0.097, 0.097]) for (const z of [-0.22, -0.11, 0, 0.11, 0.22]) spot(x, 0.0975, z, 0.0078, WOOD); // the long edges
for (const x of [-0.055, 0, 0.055]) for (const z of [-0.09, 0, 0.09]) spot(x, 0.089, z, 0.016, WOOD);            // the middle
for (const e of [-1, 1]) for (const [x, z] of [[-0.09, 0.30], [0.09, 0.30], [-0.075, 0.355], [0.075, 0.355], [-0.032, 0.392], [0.032, 0.392], [0, 0.33]]) spot(x, 0.0975 + (z - 0.255) * KICK, z * e, 0.008, WOOD); // nose and tail

export function createLooseBoard({ world, bus = null }) {
  const S = createSolver({ world, bodies: [{ mass: 2.7, along: 0.013, across: 0.115, axis: [0, 0, 1], reach: 0.41 }], balls: spots, bounce: 0.34 });
  S.rolling = 0.028;
  const was = new Float64Array(7), SLICES = 4; let on = false, wait = 0, hitAt = -9, hitV = 0;
  const LB = {
    p: [0, 0, 0], q: [0, 0, 0, 1], v: [0, 0, 0], w: [0, 0, 0], settled: true, roll: 0, scrape: 0, t: 0, solver: S,
    /** How it lies: 'wheels', 'upside' down, or 'side' (primo). */
    get lies() { const u = quat.rot(LB.q, [0, 1, 0])[1]; return u > 0.6 ? 'wheels' : u < -0.6 ? 'upside' : 'side'; },
  };
  const read = () => {
    LB.q = [S.Q[0], S.Q[1], S.Q[2], S.Q[3]]; LB.p = v3.sub([S.X[0], S.X[1], S.X[2]], quat.rot(LB.q, MID));
    for (let k = 0; k < 3; k++) { LB.v[k] = S.V[k]; LB.w[k] = S.W[k]; }
  };
  /** v: speed of the board's middle, w: spin as a vector (rad/s, in the world). */
  LB.start = (p, q, v = [0, 0, 0], w = [0, 0, 0]) => {
    S.reset(); q = quat.norm(q); S.Q.set(q); S.X.set(v3.add(p, quat.rot(q, MID))); S.V.set(v); S.W.set(w);
    LB.settled = false; LB.t = 0; LB.roll = LB.scrape = 0; on = true; wait = 0; hitAt = -9; hitV = 0; was.fill(1e9); read();
  };
  /** Starts from the board of an animated pose; its speed comes from the pose dt before, kept near the skater's speed vel. */
  LB.from = (pose, prev, dt, vel = [0, 0, 0]) => {
    const a = pose.board; let v = vel, w = [0, 0, 0];
    if (prev && prev !== pose) {
      const b = prev.board, mid = o => v3.add(o.p, quat.rot(o.q, MID)); v = v3.mul(v3.sub(mid(a), mid(b)), 1 / dt); w = v3.mul(quat.toVec(quat.mul(a.q, quat.inv(b.q))), 1 / dt);
      const off = v3.sub(v, vel), l = v3.len(off), m = v3.len(w); if (l > 5) v = v3.mad(vel, off, 5 / l); if (m > 30) w = v3.mul(w, 30 / m);
    }
    LB.start(a.p, a.q, v, w);
  };
  LB.step = (dt, R = null) => {
    if (!on) return;
    if (LB.settled) { if (R && !R.settled && meets(R)) { LB.settled = false; wait = 0; } else return; }
    LB.t += dt; S.clearHit(); const h = dt / SLICES;
    for (let k = 0; k < SLICES; k++) { if (R && !R.settled) meets(R); S.slice(h, 0.02, 0.15); }
    read();
    let wheels = 0; for (let i = 0; i < 4; i++) if (S.press[i] > 0) wheels++;
    const ahead = quat.rot(LB.q, [0, 0, 1]);
    LB.roll = wheels > 1 ? Math.abs(v3.dot(LB.v, ahead)) : 0; LB.scrape = wheels > 1 && S.touching - wheels < 1 ? clamp(S.scrape / 5) * 0.7 : S.touching ? clamp(S.scrape / 4) : 0;
    const H = S.hit;
    if (bus && H.ball >= 0 && H.v > 0.7 && (LB.t - hitAt > 0.07 || H.v > hitV * 1.5)) { hitAt = LB.t; hitV = H.v; bus.emit('boardHit', { v: H.v, pos: [...H.p], mat: H.mat || 'concrete', part: H.ball < 4 ? 'wheel' : H.ball < 10 ? 'truck' : 'deck' }); }
    // At rest: nothing has moved for a third of a second.
    wait += dt;
    if (wait > 0.33) {
      wait = 0; let far = 0; for (let k = 0; k < 3; k++) far = Math.max(far, Math.abs(S.X[k] - was[k])); let turn = 0; for (let k = 0; k < 4; k++) turn = Math.max(turn, Math.abs(S.Q[k] - was[3 + k]));
      if (far < 0.004 && turn < 0.008 && S.touching) { LB.settled = true; LB.roll = LB.scrape = 0; S.V.fill(0); S.W.fill(0); }
      for (let k = 0; k < 3; k++) was[k] = S.X[k]; for (let k = 0; k < 4; k++) was[3 + k] = S.Q[k];
    }
    if (S.X[1] < -60) LB.settled = true;
  };
  // Body against board: the board counts as a flat box, the body as its balls. Both get the same knock.
  const c = [0, 0, 0], r = [0, 0, 0], d = [0, 0, 0], n = [0, 0, 0], close = [];
  function meets(R) {
    const B = R.solver, X = B.X, x0 = S.X[0], x1 = S.X[1], x2 = S.X[2], balls = B.balls; let met = false, some = false;
    for (let i = 0; i < B.n; i++) { const k = i * 3, is = !(Math.abs(X[k] - x0) > 0.9 || Math.abs(X[k + 1] - x1) > 0.9 || Math.abs(X[k + 2] - x2) > 0.9); close[i] = is; if (is) some = true; }
    if (!some) return false; // the board has gone its own way
    for (let s = 0; s < balls.length; s++) {
      const b = balls[s], i = b.body; if (close[i] === false) continue;
      const i3 = i * 3; B.axis(i, b.at, r); c[0] = X[i3] + r[0] - x0; c[1] = X[i3 + 1] + r[1] - x1; c[2] = X[i3 + 2] + r[2] - x2;
      S.back(0, c, d); // the ball as the board sees it
      const x = clamp(d[0], -0.097, 0.097), z = clamp(d[2], -0.40, 0.40), top = 0.0985 - MID[1] + Math.max(0, Math.abs(z) - 0.255) * KICK, y = clamp(d[1], top - 0.03, top + 0.006);
      n[0] = d[0] - x; n[1] = d[1] - y; n[2] = d[2] - z; const l = Math.hypot(n[0], n[1], n[2]); if (l >= b.r || l < 1e-5) continue;
      n[0] /= l; n[1] /= l; n[2] /= l; S.axis(0, n, n); S.axis(0, [x, y, z], d); // from board to body; the spot on the board
      const rb = [r[0] - n[0] * b.r, r[1] - n[1] * b.r, r[2] - n[2] * b.r], apart = B.speedAt(i, rb, n) - S.speedAt(0, d, n), want = Math.min(1.2, (b.r - l) * 12) - apart;
      if (want <= 0) continue;
      const k = want / (B.giveAt(i, rb, n) + S.giveAt(0, d, n));
      B.knock(i, rb, n, k); S.knock(0, d, n, -k); met = true;
    }
    return met;
  }
  return LB;
}
