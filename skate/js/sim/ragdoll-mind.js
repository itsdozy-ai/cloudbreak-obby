// What the falling person tries to do. Muscles are limited, so the crash always wins in the end:
//   in the air     look for the ground, tuck the chin, reach for the ground with the hands
//   after the hit  curl up, cover the head, roll with it
//   then           go loose, keep only a little stiffness, lie still
// A knee slide is the exception: the skater wants it, stays up on the knee pads and leans back.
import { v3, quat, clamp, smooth, damp, rng, PI } from '../core/math.js';
import { P, J, joints } from './ragdoll-body.js';

const DEG = PI / 180, THICK = 0.035; // how much a joint resists being whipped about, for its strength
/** Shapes the body aims for, in degrees. back: spine bent forward, neck: chin down, hip/knee: [one leg, other leg]. */
const SHAPE = {
  flail: { back: 8, neck: 5, hip: [48, 18], spread: 14, knee: [62, 40], foot: 12, elbow: 38 },
  front: { back: -4, neck: -34, hip: [22, 8], spread: 9, knee: [38, 20], foot: 20, elbow: 26 },
  behind: { back: 42, neck: 40, hip: [58, 42], spread: 12, knee: [66, 48], foot: 0, elbow: 24 },
  side: { back: 24, neck: 10, hip: [55, 34], spread: 8, knee: [72, 48], foot: 8, elbow: 40 },
  feet: { back: 22, neck: 8, hip: [46, 34], spread: 11, knee: [50, 38], foot: -8, elbow: 34 },
  curl: { back: 52, neck: 42, hip: [96, 78], spread: 6, knee: [104, 88], foot: 12, elbow: 112 },
  slide: { back: 26, neck: 26, hip: [48, 26], spread: 12, knee: [58, 34], foot: 12, elbow: 62 },
  loose: { back: 10, neck: 6, hip: [24, 12], spread: 12, knee: [32, 18], foot: 22, elbow: 34 },
  sit: { back: 22, neck: 20, hip: [62, 58], spread: 14, knee: [138, 136], foot: 42, elbow: 40 }, // back on the heels, done
  kneel: { back: 2, neck: 10, hip: [6, 2], spread: 13, knee: [114, 110], foot: 40, elbow: 48 },
};
const KEYS = Object.keys(SHAPE.loose);

/** How each kind of bail starts. tone: how much the skater still controls (0 knocked out .. 1).
 *  trip: how quickly the fall tips the body over, rad/s, + head first the way it was going.
 *  legs: speed the feet get compared to the body, along the way it was going (+ they shoot ahead). */
export const CAUSES = {
  slam: { tone: 0.8, trip: 1.0, legs: 0 },        // plain hard fall
  slide: { tone: 0.9, trip: -1.8, legs: 1.0 },    // the wheels slide out: down on the hip
  hang: { tone: 0.75, trip: 3.0, legs: -0.6 },    // hung up on the coping, or the board stopped dead: pitched forward
  shoot: { tone: 0.85, trip: -3.0, legs: 1.2 },   // the board shoots out: falls backwards
  air: { tone: 1, trip: 0, legs: 0 },             // jumps away from the board
  knees: { tone: 1, trip: 0, legs: 0, knees: true }, // knee slide on purpose
  out: { tone: 0.12, trip: 1, legs: 0 },          // knocked out
};
// The names the riding simulation uses, as one of the above.
Object.assign(CAUSES, {
  stairs: CAUSES.hang, rail: CAUSES.hang, uncaught: CAUSES.shoot, sideways: CAUSES.hang, tilt: CAUSES.slam, grab: CAUSES.slam,
  balance: CAUSES.slam, wall: { tone: 0.7, trip: -0.8, legs: 0 }, manual: CAUSES.shoot, fall: CAUSES.slam, asked: CAUSES.air,
});

export function createMind({ S, world }) {
  const M = { t: 0, tone: 1, stage: 'brace', knees: false, hitT: -1, base: 1, relax: 0, still: 0, aim: null };
  const now = { ...SHAPE.loose, hip: [0, 0], knee: [0, 0] };
  const nj = joints.length, want = new Float64Array(nj * 3), force = new Float64Array(nj);
  const from = joints.map(j => j.parent), to = joints.map(j => j.child), thick = joints.map(j => j.most * (j.child === P.neck || j.child === P.head ? 0.12 : THICK));
  const a = [0, 0, 0];
  let rand = rng(1), swap = 0, reach = 0, whirl = 0, wild = [0, 0, 0, 0], look = 0, uprightWant = null, steadyMost = 0, away = 0, lost = 0, stopped = 0, high = 9, onFeet = 0; // high: middle of the body over the ground

  M.start = o => {
    const seed = Math.round((S.X[0] * 73 + S.X[2] * 131 + S.V[0] * 977 + S.V[2] * 577 + S.V[1] * 311) * 100) | 0;
    rand = rng(seed); swap = rand() < 0.5 ? 0 : 1; wild = [rand(), rand(), rand(), rand()];
    M.t = 0; stopped = 0; onFeet = 0; high = 9; M.hitT = -1; M.base = M.tone = o.tone; M.knees = !!o.knees; M.relax = 0; M.still = 0; M.stage = 'brace'; M.aim = null; reach = 0; whirl = wild[0] * 6; look = 0; steadyMost = 0; away = 0; lost = 0;
    // begin from the bend the body has now, so that no muscle jerks at the start
    now.back = read('spine')[0] + S.bend(J.chest)[0] / DEG; now.neck = read('neck')[0] + S.bend(J.head)[0] / DEG;
    now.hip = [read('thighL')[0], read('thighR')[0]]; now.knee = [read('shinL')[0], read('shinR')[0]]; if (swap) { now.hip.reverse(); now.knee.reverse(); }
    now.foot = read('footL')[0]; now.elbow = (read('foreL')[0] + S.bend(J.foreR)[0] / DEG) / 2; now.spread = 10;
  };
  const read = n => { const v = S.bend(J[n]); return [v[0] / DEG, v[1] / DEG, v[2] / DEG]; };

  const q4 = i => [S.Q[i * 4], S.Q[i * 4 + 1], S.Q[i * 4 + 2], S.Q[i * 4 + 3]];
  /** Asks joint j to turn its part towards world turn `to`. */
  const turnTo = (j, to, quick, share) => {
    const e = quat.toVec(quat.mul(to, quat.inv(q4(joints[j].child))));
    set(j, e, quick, share);
  };
  const set = (j, e, quick, share) => {
    let k = quick; const l = v3.len(e) * k; if (l > 14) k *= 14 / l;
    want[j * 3] = e[0] * k; want[j * 3 + 1] = e[1] * k; want[j * 3 + 2] = e[2] * k; force[j] = joints[j].most * share;
  };
  /** Asks joint j to point its part in world direction d; the twist is left alone. */
  const pointTo = (j, d, quick, share) => {
    const n = joints[j]; S.axis(n.child, n.axis, a);
    const x = v3.cross(a, d), s = v3.len(x), an = Math.atan2(s, v3.dot(a, d));
    set(j, s > 1e-6 ? v3.mul(x, an / s) : [0, 0, 0], quick, share);
  };
  /** The turn a joint has when bent f degrees about u, s about w and twisted t. */
  const bent = (j, f, s = 0, t = 0) => {
    const n = joints[j], v = [n.u[0] * f * DEG + n.w[0] * s * DEG, n.u[1] * f * DEG + n.w[1] * s * DEG, n.u[2] * f * DEG + n.w[2] * s * DEG];
    return quat.mul(q4(n.parent), quat.mul(quat.mul(quat.fromVec(v), quat.axis(n.centre, t * DEG)), n.ref));
  };

  /** Once per step: looks around and sets a goal for every joint. info: {mid, vel, speed, and how long ago something, anything but hands and feet, and head or chest touched} */
  M.think = (info, dt) => {
    M.t += dt; const t = M.t, { mid, vel, speed } = info;
    const up = S.axis(P.chest, [0, 1, 0], [0, 0, 0]), front = S.axis(P.chest, [0, 0, 1], [0, 0, 0]);
    // Where will the body meet the park? Looked up every few steps.
    if (look-- <= 0) {
      look = 3; let g = null, d;
      if (speed > 0.6) { const ahead = clamp(0.12 + 0.02 * speed, 0.12, 0.3); d = v3.norm([vel[0], vel[1] - 9.81 * ahead, vel[2]]); g = world.ray(mid, d, Math.max(2.2, speed * 0.7)); }
      const straight = world.ray(mid, [0, -1, 0], 30);
      high = straight ? straight.t : 9;
      if (straight && (!g || (g.n[1] > 0.5 && straight.t < 1.3 && g.t > straight.t * 2.2))) { g = straight; d = [0, -1, 0]; }
      M.aim = g ? { p: g.p, n: g.n, d, far: g.t, t: g.t / Math.max(1, -(vel[0] * d[0] + vel[1] * d[1] + vel[2] * d[2]) * -1) } : null;
    }
    const A = M.aim, n = A ? A.n : [0, 1, 0], soon = A ? A.t : 9;
    if (M.hitT < 0 && info.bodyT < 0.03) M.hitT = t;
    const since = M.hitT < 0 ? -1 : t - M.hitT, grounded = info.anyT < 0.12;

    // --- how much is left in the muscles ---
    if (since >= 0) {
      const calm = 1 - smooth(0.7, 3.2, speed); // slowing down: let go
      M.relax = clamp(M.relax + dt * (0.35 + 2.2 * calm), 0, 1.6);
      M.tone = M.base * Math.exp(-2.1 * Math.max(0, M.relax - 0.15));
    } else M.tone = M.base;

    // --- which shape ---
    let s, arms, quick = 9;
    const down = A ? v3.mul(n, -1) : [0, -1, 0];
    const f = v3.dot(front, down), feetFirst = -v3.dot(up, down); // f: + face towards the ground
    if (M.knees) { s = away > 0.5 ? SHAPE.sit : SHAPE.kneel; arms = away > 0.5 ? 'none' : 'balance'; M.stage = 'knees'; }
    else if (since < 0) {
      if (soon > 0.5 && !grounded) { s = SHAPE.flail; arms = 'whirl'; M.stage = 'flail'; }
      else { s = feetFirst > 0.72 && !grounded ? SHAPE.feet : f > 0.35 ? SHAPE.front : f < -0.35 ? SHAPE.behind : SHAPE.side; arms = 'reach'; M.stage = 'brace'; }
    } else if (since < 0.16 && f > 0.2) { s = SHAPE.front; arms = 'reach'; M.stage = 'brace'; }
    else if (M.tone > 0.28 * M.base && speed > 1.2) {
      const rolling = Math.hypot(S.W[P.chest * 3], S.W[P.chest * 3 + 1], S.W[P.chest * 3 + 2]) > 2.6 || !grounded;
      s = rolling ? SHAPE.curl : SHAPE.slide; arms = rolling ? 'cover' : 'spread'; M.stage = rolling ? 'curl' : 'slide'; quick = 7;
    } else { s = SHAPE.loose; arms = 'none'; M.stage = 'loose'; quick = 4; }
    for (const k of KEYS) { if (typeof s[k] === 'number') now[k] = damp(now[k], s[k], quick, dt); else for (let i = 0; i < 2; i++) now[k][i] = damp(now[k][i], s[k][i], quick, dt); }
    if (M.stage === 'flail') { whirl += dt * (7 + 3 * wild[1]); }

    // --- goals ---
    // Still on the feet: they do not catch the fall, the legs fold. (Also when left leaning on a wall.)
    onFeet = grounded && high > 0.5 && !M.knees && arms !== 'whirl' ? onFeet + dt : Math.max(0, onFeet - dt * 3);
    const legs = Math.max(0.012, Math.exp(-5 * Math.max(0, onFeet - 0.22)));
    const T = M.tone, go = arms === 'none' ? 3.5 : 11, core = 0.10 + 0.9 * T, soft = 0.035 + 0.965 * T;
    const lean = (wild[1] - 0.5) * 16;
    turnTo(J.spine, bent(J.spine, now.back * 0.52, lean * 0.4), go, core); turnTo(J.chest, bent(J.chest, now.back * 0.48, lean * 0.6), go, core);
    const side = (wild[2] - 0.5) * (M.stage === 'brace' && f > 0 ? 70 : 20); // turn the face to one side when falling on it
    turnTo(J.neck, bent(J.neck, now.neck * 0.55, 0, side * 0.5), go, 0.12 + 0.88 * T); turnTo(J.head, bent(J.head, now.neck * 0.45, 0, side * 0.5), go, 0.12 + 0.88 * T);
    const cyc = M.stage === 'flail' ? Math.sin(whirl * 0.8) * 22 : 0;
    for (let i = 0; i < 2; i++) {
      const l = i ? 'R' : 'L', k = i ^ swap, o = i ? 1 : -1;
      turnTo(J['thigh' + l], bent(J['thigh' + l], now.hip[k] + (k ? -cyc : cyc), now.spread * o), go, soft * legs);
      turnTo(J['shin' + l], bent(J['shin' + l], Math.max(4, now.knee[k] + (k ? cyc : -cyc) * 0.7)), go, soft * legs);
      turnTo(J['foot' + l], bent(J['foot' + l], now.foot), go, 0.06 + 0.9 * T);
    }
    reach = damp(reach, arms === 'reach' ? 1 : 0, 14, dt);
    const right = S.axis(P.chest, [-1, 0, 0], [0, 0, 0]);
    for (let i = 0; i < 2; i++) {
      const l = i ? 'R' : 'L', o = i ? 1 : -1, ja = J['arm' + l], jf = J['fore' + l], out = v3.mul(right, o);
      let d, bend = now.elbow, share = soft;
      const local = (x, y, z) => v3.norm(S.axis(P.chest, [x * -o, y, z], [0, 0, 0]));
      if (arms === 'reach') { // both hands go to the ground, a bit ahead and a bit apart
        const way = v3.flat(vel, n), w = v3.len(way);
        d = v3.norm(v3.add(v3.add(down, v3.mul(out, f > -0.2 ? 0.34 : 0.62)), v3.add(v3.mul(way, 0.45 / Math.max(2, w)), v3.mul(up, 0.16 * (f > 0 ? 1 : -0.6)))));
      } else if (arms === 'whirl') { const g = whirl + (i ? PI * 0.8 : 0); d = local(0.80, 0.25 + 0.55 * Math.sin(g), 0.25 + 0.5 * Math.cos(g)); }
      else if (arms === 'cover') d = local(0.22, -0.42, 0.88);
      else if (arms === 'spread') d = v3.norm(v3.add(f > 0 ? local(0.62, 0.15, 0.55) : local(0.85, -0.25, 0.15), v3.mul(down, f > 0 ? 0.35 : 0.7)));
      else if (arms === 'balance') d = local(0.80, -0.38 + 0.08 * Math.sin(t * 5 + i * 2), 0.30 - 0.1 * i);
      else { d = v3.norm(v3.add(local(0.62, -0.72, 0.30), v3.mul(down, 0.4))); share *= 0.35; }
      pointTo(ja, d, go * 1.1, share);
      turnTo(jf, bent(jf, bend, 0, arms === 'reach' ? 25 * o * -1 : 0), go * 1.1, share);
      turnTo(J['hand' + l], bent(J['hand' + l], (arms === 'reach' ? -50 : 12) * o), go, 0.15 + 0.85 * T);
    }

    // --- lying still: joints stop looking for a better place and just hold, so limbs do not creep for seconds ---
    M.still = (M.knees ? away > 0.8 : since >= 0) && high < 0.5 && speed < 0.35 && info.anyT < 0.05 ? Math.min(1, M.still + dt * 2.2) : Math.max(0, M.still - dt * 6);
    if (M.still > 0) for (let j = 0; j < nj; j++) { for (let k = 0; k < 3; k++) want[j * 3 + k] *= 1 - M.still; force[j] = Math.max(force[j], joints[j].most * (M.knees ? 0.5 : 0.16) * M.still); }

    stopped = M.still >= 1 ? stopped + dt : 0; M.done = stopped > 0.7;

    // --- balance on the knee pads: hold the hips and chest up against the slope ---
    uprightWant = null;
    if (M.knees) {
      away = damp(away, smooth(1.3, 0.4, speed), 4, dt); // 0 sliding, 1 stopped: sit back on the heels
      if (grounded || soon < 0.25) {
        const flat = v3.flat(vel, n), way = v3.len(flat) > 0.5 ? v3.norm(flat) : v3.norm(v3.flat(front, n));
        const back = v3.norm(v3.mad(n, way, (-0.30 - 0.03 * speed) * (1 - away) + 0.30 * away)); // lean back against the slide
        uprightWant = quat.look(way, back); steadyMost = 420 - 260 * away;
        // Tipped over: then it is a fall like any other.
        lost = grounded && v3.dot(S.axis(P.hips, [0, 1, 0], [0, 0, 0]), back) < 0.45 ? lost + dt : 0;
        if (lost > 0.35 || info.headT < 0.05 || (grounded && A && v3.dot(v3.sub([S.X[0], S.X[1], S.X[2]], A.p), n) < 0.13)) { M.knees = false; M.hitT = t; uprightWant = null; }
      }
    }
  };
  /** Before every slice of time: the muscles pull. */
  M.pull = h => {
    for (let j = 0; j < nj; j++) { const k = j * 3; S.muscle(from[j], to[j], want[k], want[k + 1], want[k + 2], force[j], thick[j], h); }
    if (uprightWant) for (const [i, share] of [[P.hips, 1], [P.chest, 0.6]]) {
      const e = quat.toVec(quat.mul(uprightWant, quat.inv(q4(i))));
      S.steady(i, e[0] * 8, e[1] * 8, e[2] * 8, steadyMost * share, h);
    }
  };
  return M;
}
