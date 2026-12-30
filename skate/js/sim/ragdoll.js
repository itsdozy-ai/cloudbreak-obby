// The skater as a falling body. Takes over from an animated pose at the speed that pose had, falls like a
// person (braces, rolls, goes loose), and hands back a full pose each frame.
//
//   R = createRagdoll({world, bus})
//   R.start(pose, vel, spin, {prev, dt, up, cause, tone, trip, legs})
//   R.step(1/120) ... R.pose(out) ... until R.settled, then R.lying says how the skater lies.
import { v3, quat, clamp, smooth } from '../core/math.js';
import { B, COUNT, PARENT, OFFSET, REST } from '../core/rig.js';
import { PARTS, P, KIND, MID, MASS, bodies, balls, joints, pairs, J } from './ragdoll-body.js';
import { createSolver } from './ragdoll-solver.js';
import { createMind, CAUSES } from './ragdoll-mind.js';
export { createLooseBoard } from './ragdoll-board.js';

const SLICES = 4;                    // slices of time in one step of 1/120 s
const BONE = PARTS.map(n => B[n]);   // the bone each part carries
const PART = REST.map((_, b) => BONE.indexOf(b)); // and back, -1 for bones that only follow
const HEAVY = MASS.reduce((a, b) => a + b, 0);
const SHARE = PARTS.map((_, i) => MASS[i] / HEAVY);
const LONGEST = 7;                   // seconds until it counts as settled whatever happens
const NOTFEET = balls.map((b, i) => [i, KIND[b.body]]).filter(([, k]) => k !== 'foot' && k !== 'hand').map(([i]) => i);
const TIPS = PARTS.map((_, p) => { let best = 0, far = -1; const j = joints.find(j => j.child === p); balls.forEach((b, i) => { if (b.body !== p) return; const d = j ? v3.dist(b.at, j.out) : 0; if (d > far) { far = d; best = i; } }); return best; });
// Hands and toes at rest: fingers half closed, thumb in, toes straight. Turns against the bone before.
const LOOSE = {};
for (const [s, k] of [['L', 1], ['R', -1]]) { LOOSE[B['fingers' + s]] = quat.z(-0.60 * k); LOOSE[B['thumb' + s]] = quat.mul(quat.y(-0.15 * k), quat.z(-0.25 * k)); LOOSE[B['toe' + s]] = quat.x(0.05); }

export function createRagdoll({ world, bus = null }) {
  const S = createSolver({ world, bodies, balls, joints, pairs });
  const grips = Float64Array.from(S.grip), M = createMind({ S, world });
  const off0 = REST.map(() => [0, 0, 0]), rel = REST.map(() => quat.id()), rel0 = REST.map(() => quat.id()), last = REST.map(() => quat.id());
  const mid = [0, 0, 0], vel = [0, 0, 0], quiet = { t: 0, x: new Float64Array(PARTS.length * 3) };
  let fade = 0, on = false, turn = 0, hitAt = -9, hitV = 0;
  const heard = new Float64Array(PARTS.length).fill(-9);

  const qOf = i => [S.Q[i * 4], S.Q[i * 4 + 1], S.Q[i * 4 + 2], S.Q[i * 4 + 3]];
  const xOf = i => [S.X[i * 3], S.X[i * 3 + 1], S.X[i * 3 + 2]];
  const offset = b => v3.mad(OFFSET[b], off0[b], fade);

  const R = {
    settled: false, root: [0, 0, 0], vel, t: 0, solver: S, mind: M,
    /** 0..1: how loudly clothes and pads rub over the ground. */
    get scrape() { return R.settled ? 0 : clamp(S.scrape / 6) * clamp(S.touching / 6); },
    /** What the skater is doing: 'flail' 'brace' 'curl' 'slide' 'loose' 'knees'. */
    get stage() { return M.stage; },
  };

  /** pose, prev: poses as in core/rig.js, dt apart. vel: speed of the skater. spin: rad/s about `up`, or a vector. */
  R.start = (pose, v = [0, 0, 0], spin = 0, o = {}) => {
    const why = { ...(CAUSES[o.cause] || CAUSES.slam) }; for (const k of ['tone', 'trip', 'legs', 'knees']) if (o[k] !== undefined) why[k] = o[k]; if (o.knee) why.knees = true;
    S.reset(); S.grip.set(grips);
    for (let i = 0; i < PARTS.length; i++) {
      const b = BONE[i], q = quat.norm(pose.q[b]), x = v3.add(pose.p[b], quat.rot(q, v3.sub(MID[i], REST[b])));
      S.Q.set(q, i * 4); S.X.set(x, i * 3);
    }
    // How this pose differs from a clean skeleton (a stretched arm, a raised shoulder): let go of slowly.
    fade = 1;
    for (let b = 0; b < COUNT; b++) {
      const a = PARENT[b]; last[b] = quat.norm(pose.q[b]); if (a < 0) continue;
      const iq = quat.inv(quat.norm(pose.q[a])); off0[b] = v3.sub(quat.rot(iq, v3.sub(pose.p[b], pose.p[a])), OFFSET[b]);
      const far = v3.len(off0[b]); if (far > 0.15) off0[b] = v3.mul(off0[b], 0.15 / far);
      if (PART[b] < 0) rel0[b] = rel[b] = quat.mul(iq, last[b]);
    }
    // Speeds: how each part moved between the two poses, on top of how the skater moves as a whole.
    const up = o.up || [0, 1, 0], w = typeof spin === 'number' ? v3.mul(up, spin) : spin;
    middle();
    const dt = o.dt || 1 / 60, was = o.prev && o.prev !== pose ? PARTS.map((_, i) => { const b = BONE[i], q = quat.norm(o.prev.q[b]); return { q, x: v3.add(o.prev.p[b], quat.rot(q, v3.sub(MID[i], REST[b]))) }; }) : null;
    let all = [0, 0, 0]; if (was) { was.forEach((e, i) => { all = v3.mad(all, v3.sub(xOf(i), e.x), MASS[i] / HEAVY / dt); }); }
    const flat = v3.flat(v, [0, 1, 0]), fl = v3.len(flat), way = fl > 0.5 ? v3.mul(flat, 1 / fl) : v3.norm(v3.flat(quat.rot(pose.q[0], [0, 0, 1]), [0, 1, 0]));
    const tip = v3.mul(v3.norm(v3.cross([0, 1, 0], way)), why.trip * clamp(0.75 + fl / 14, 0.75, 1.2));
    for (let i = 0; i < PARTS.length; i++) {
      const r = v3.sub(xOf(i), mid);
      let own, sw;
      if (was) {
        own = v3.sub(v3.mul(v3.sub(xOf(i), was[i].x), 1 / dt), all); sw = v3.mul(quat.toVec(quat.mul(qOf(i), quat.inv(was[i].q))), 1 / dt);
        const l = v3.len(own); if (l > 7) own = v3.mul(own, 7 / l); const m = v3.len(sw); if (m > 18) sw = v3.mul(sw, 18 / m);
      } else { own = v3.cross(w, r); sw = w; }
      let sp = v3.add(v3.add(v, own), v3.cross(tip, r)); sw = v3.add(sw, tip);
      const low = PARTS[i].startsWith('foot') ? 1 : PARTS[i].startsWith('shin') ? 0.7 : PARTS[i].startsWith('thigh') ? 0.3 : 0;
      if (low) sp = v3.mad(sp, way, why.legs * low);
      S.V.set(sp, i * 3); S.W.set(sw, i * 3);
    }
    S.openLimits(); collar(1); anchors();
    // Parts that start inside something (a hand in the ramp) are led out again.
    for (let i = 1; i < PARTS.length; i++) side(i);
    if (why.knees) balls.forEach((b, i) => { const n = PARTS[b.body]; if (/^(thigh|shin|foot)/.test(n)) S.grip[i] = 0.14; });
    R.settled = false; R.t = 0; on = true; quiet.t = 0; quiet.x.set(S.X); hitAt = -9; hitV = 0; heard.fill(-9); turn = 0;
    middle(); M.start(why, v3.len(v));
    R.root = pose.p[0].slice(); R.cause = o.cause || 'slam';
  };

  function middle() { // middle of the weight and its speed
    const X = S.X, V = S.V; let x = 0, y = 0, z = 0, u = 0, v = 0, w = 0;
    for (let i = 0; i < PARTS.length; i++) { const k = i * 3, m = SHARE[i]; x += X[k] * m; y += X[k + 1] * m; z += X[k + 2] * m; u += V[k] * m; v += V[k + 1] * m; w += V[k + 2] * m; }
    mid[0] = x; mid[1] = y; mid[2] = z; vel[0] = u; vel[1] = v; vel[2] = w;
  }
  /** Collar bones follow the arm a part of the way: up when it is lifted, forward when it reaches. */
  function collar(dt) {
    for (const [s, k] of [['L', 1], ['R', -1]]) {
      const c = B['clav' + s], d = [0, 0, 0]; S.axis(P['arm' + s], joints[J['arm' + s]].axis, d); S.back(P.chest, d, d);
      const lift = 0.42 * smooth(-0.35, 1, d[1]), ahead = 0.22 * d[2], to = quat.mul(quat.y(-ahead * k), quat.z(lift * k));
      rel[c] = quat.slerp(rel[c], to, 1 - Math.exp(-(dt === 1 ? 0 : 7) * dt));
    }
  }
  let grown = false; // the pose we started from has been let go of: only the arms' joints still move, with the collar bones
  function anchors() { // where the joints sit on their parents
    const same = grown && fade === 0; grown = fade === 0;
    for (let j = 0; j < joints.length; j++) {
      const n = joints[j], b = BONE[n.child], a = PARENT[b]; if (same && PART[a] >= 0) continue; let p;
      if (PART[a] >= 0) p = v3.sub(v3.add(REST[a], offset(b)), MID[n.parent]);
      else p = v3.sub(v3.add(v3.add(REST[PARENT[a]], offset(a)), quat.rot(rel[a], offset(b))), MID[n.parent]); // arm: over the collar bone
      S.anchors.set(p, j * 3);
    }
  }
  function side(i) {
    const j = joints.findIndex(n => n.child === i), n = joints[j], p = S.axis(n.parent, [S.anchors[j * 3], S.anchors[j * 3 + 1], S.anchors[j * 3 + 2]], [0, 0, 0]);
    S.checkSide(TIPS[i], S.X[n.parent * 3] + p[0], S.X[n.parent * 3 + 1] + p[1], S.X[n.parent * 3 + 2] + p[2]);
  }

  R.step = dt => {
    if (!on || R.settled) return;
    R.t += dt;
    fade = Math.max(0, 1 - R.t / 0.35); fade = fade * fade * (3 - 2 * fade); S.widen = fade;
    collar(dt); anchors(); middle();
    const speed = v3.len(vel);
    let bodyT = 9, anyT = 9, headT = 9;
    for (let s = 0; s < balls.length; s++) { const t = S.time - S.lastTouch[s]; if (t < anyT) anyT = t; }
    for (const s of NOTFEET) { const t = S.time - S.lastTouch[s]; if (t < bodyT) bodyT = t; if (t < headT && balls[s].body >= P.chest && balls[s].body <= P.head) headT = t; }
    M.think({ mid, vel, speed, bodyT, anyT, headT }, dt);
    turn = turn % (PARTS.length - 1) + 1; side(turn); S.freeStuck();
    // Nearly still and held up by the ground: take the last bit of movement out, so it does not twitch.
    const calm = S.touching > 2 ? smooth(1.0, 0.15, speed) * (M.knees ? 0.4 : smooth(0.1, 0.6, M.relax)) : 0, h = dt / SLICES;
    S.clearHit();
    for (let k = 0; k < SLICES; k++) { M.pull(h); S.slice(h, 0.03 + calm * 2.2, 0.25 + calm * 5); }
    report();
    // Settled: nothing has gone anywhere for a while.
    quiet.t += dt;
    if (quiet.t > 0.3) {
      let far = 0; for (let i = 0; i < PARTS.length * 3; i++) far = Math.max(far, Math.abs(S.X[i] - quiet.x[i]));
      quiet.x.set(S.X); quiet.t = 0;
      if ((far < 0.02 || M.done) && S.touching > 2) R.settled = true;
    }
    if (R.t > LONGEST || mid[1] < -60) R.settled = true;
    if (R.settled) { S.V.fill(0); S.W.fill(0); S.scrape = 0; }
  };

  function report() { // knocks loud enough to hear, not every bone of a tumble
    const H = S.hit; if (!bus || H.ball < 0 || H.v < 1.1) return;
    const part = balls[H.ball].body, t = R.t;
    if (t - heard[part] < 0.25 || (t - hitAt < 0.09 && H.v < hitV * 1.4)) return;
    heard[part] = t; hitAt = t; hitV = H.v;
    bus.emit('bodyHit', { v: H.v, pos: [...H.p], part: KIND[part], bone: PARTS[part], mat: H.mat });
  }

  /** Writes every bone into `out` (as newPose() in core/rig.js). The board in it is left alone. */
  R.pose = out => {
    for (let b = 0; b < COUNT; b++) {
      const a = PARENT[b], i = PART[b]; let q;
      if (i >= 0) q = qOf(i);
      else {
        if (LOOSE[b]) rel[b] = quat.slerp(LOOSE[b], rel0[b], fade);
        q = quat.mul(out.q[a], rel[b]);
      }
      const l = last[b]; if (q[0] * l[0] + q[1] * l[1] + q[2] * l[2] + q[3] * l[3] < 0) q = [-q[0], -q[1], -q[2], -q[3]]; // never the long way round
      last[b] = q; out.q[b] = q;
      if (a < 0) out.p[b] = v3.add(xOf(P.hips), quat.rot(q, v3.sub(REST[b], MID[P.hips]))); else out.p[b] = v3.add(out.p[a], quat.rot(out.q[a], offset(b)));
    }
    R.root = out.p[0]; return out;
  };

  /** How the skater lies. yaw: the way they will face when they get up (on the back: towards the feet;
   *  on the belly: towards the head). pos: on the ground below the hips. */
  Object.defineProperty(R, 'lying', { get() {
    const f = S.axis(P.chest, [0, 0, 1], [0, 0, 0]), g = S.axis(P.hips, [0, 0, 1], [0, 0, 0]), face = f[1] + g[1];
    const headward = v3.sub(xOf(P.chest), xOf(P.hips)), h = xOf(P.hips), hit = world.ray([h[0], h[1] + 0.1, h[2]], [0, -1, 0], 6);
    const faceUp = face > 0 && !M.knees, d = faceUp ? v3.mul(headward, -1) : headward, up = v3.norm(headward)[1];
    let yaw = Math.atan2(d[0], d[2]); if (Math.hypot(d[0], d[2]) < 0.12 || M.knees) yaw = Math.atan2(g[0], g[2]);
    return { pos: hit ? hit.p : [h[0], h[1] - 0.1, h[2]], n: hit ? hit.n : [0, 1, 0], yaw, faceUp, how: M.knees ? 'knees' : up > 0.75 ? 'sitting' : Math.abs(face) < 0.7 ? 'side' : faceUp ? 'back' : 'belly' };
  } });
  return R;
}
