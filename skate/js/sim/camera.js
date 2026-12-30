// The camera: behind the skater, low and close when slow, back and wide when fast. It follows the way of travel, not
// the board, so spins and slides do not shake the picture. Over a ramp's lip it swings round to look down at the landing.
import { v3, clamp, lerp, smooth, damp, wrapAngle, quat } from '../core/math.js';

const { mad, norm } = v3, D = Math.PI / 180, yawOf = d => Math.atan2(d[0], d[2]);

export const VIEWS = {
  normal: { dist: 3.15, perSpeed: 0.12, pitch: -0.20, fov: 58, wide: 1.0, lift: 0.95, least: 0.45 },
  close: { dist: 2.25, perSpeed: 0.08, pitch: -0.13, fov: 60, wide: 1.0, lift: 1.05, least: 0.40 },
  far: { dist: 4.90, perSpeed: 0.15, pitch: -0.30, fov: 56, wide: 0.8, lift: 0.85, least: 0.60 },
  filmer: { dist: 1.75, perSpeed: 0.03, pitch: 0.06, fov: 84, wide: 0.7, lift: 0.62, least: 0.16 }, // low and wide, like someone following with a camera in the hand
};
const ORDER = Object.keys(VIEWS), PARTS = Object.keys(VIEWS.normal);

/** Follows a moving value with no lag at a steady speed and no jump at a sudden change. */
function tracker(rate) {
  let x = 0, v = 0;
  return { set(q) { x = q; v = 0; }, get v() { return v; }, step(q, dt) { const e = Math.exp(-rate * dt), p = x + v * dt, r = q - p; x = p + r * (1 - e * e); v += r * (1 - e) * (1 - e) / dt; return x; } };
}

export function createCamera({ world: W }) {
  const T = [tracker(13), tracker(10), tracker(13)], out = { eye: [0, 2, -4], at: [0, 1, 0], up: [0, 1, 0], fovY: 1, near: 0.08, far: 600 };
  let fresh = true, base = 0, turnV = 0, pitch = -0.2, dist = 3.2, pull = 9, pullV = 0, side = 0, lookY = 0, lookP = 0, lookT = 9, fov = 58, roll = 0, shake = 0, shakeT = 9, landed = 9, climb = 0, lead = [0, 0, 0], n = [0, 1, 0], lift = 0.95, low = 0.45, spot = 0, time = 0, view = { ...VIEWS.normal }, back = 1, eyeY = null, aim = -0.2, started = true;
  const cam = {
    yaw: 0, mode: 'normal', aspect: 1.6, modes: ORDER,
    set(name) { if (VIEWS[name]) cam.mode = name; },
    /** Straight behind the skater at once (after a jump to another place). With S its yaw is right even before the next update. */
    reset(S) { fresh = true; if (S) cam.yaw = behind(S); },
    update,
  };

  function update(S, I = {}, dt = 1 / 60, pose = null) {
    dt = clamp(dt, 1e-4, 0.1); time += dt;
    if (I.pressed && I.pressed.camera) cam.mode = ORDER[(ORDER.indexOf(cam.mode) + 1) % ORDER.length];
    const V = VIEWS[cam.mode]; for (const k of PARTS) view[k] = damp(view[k], V[k], 6, dt);
    const m = S.mode, vel = S.vel, flat = Math.hypot(vel[0], vel[2]), speed = Math.hypot(flat, vel[1]), foot = m === 'walk' || m === 'getup', fall = m === 'bail', plan = S.air && S.plan;
    // --- what it looks at: the hips, kept steady
    const up = quat.rot(S.rot, [0, 1, 0]), goal = foot || fall ? [0, 1, 0] : norm([up[0] * 0.6, up[1] * 0.6 + 0.4, up[2] * 0.6]);
    n = norm(v3.lerp(n, goal, 1 - Math.exp(-6 * dt)));
    lift = damp(lift, fall ? 0.35 : foot ? 1.2 : view.lift, 5, dt);
    let A = mad(S.pos, n, lift); if (fall && pose && pose.p && pose.p[0]) A = [pose.p[0][0], pose.p[0][1] + 0.15, pose.p[0][2]];
    // in a set flight it leans towards the place where the skater will land
    spot = damp(spot, plan && plan.tf > 0.5 ? 0.30 * smooth(0.25, 0.8, plan.t / plan.tf) : 0, 4, dt);
    if (plan && spot > 0) A = v3.lerp(A, mad(plan.p1, plan.n1, lift), spot);
    if (fresh || v3.dist(A, focus()) > 5) start(S, A);
    const f = [T[0].step(A[0], dt), T[1].step(A[1], dt), T[2].step(A[2], dt)]; last = f;

    // --- which way it faces
    let want = null, rate = 0;
    if (fall) { want = null; base += 0.10 * dt; turnV = damp(turnV, 0, 4, dt); }
    else if (plan && plan.kind === 'vert') { want = yawOf(mad(v3.mul(plan.v1, 0.5), plan.out, 2)); rate = clamp(4.6 / plan.tf, 2.6, 6); }
    else if (foot) { if (flat > 0.5) { const d = wrapAngle(yawOf(vel) - base); want = base + d; rate = 1.9 * (0.5 + 0.5 * Math.cos(d)) * smooth(0.4, 2.5, flat); } }
    else if (flat > 0.35) { want = yawOf(vel); rate = 4.4 * smooth(0.5, 2.6, flat) * smooth(0.10, 0.45, flat / (speed + 0.01)); }
    if (S.lip) { want = yawOf(quat.rot(S.rot, [0, 0, 1])) + 0.9 * back; rate = 1.2; }
    if (want !== null && rate > 0) {
      let d = wrapAngle(want - base);
      // Half way round there are two ways to go: choose one and stay with it.
      if (Math.abs(d) > 2.2) { if (!side) side = Math.sign(plan && Math.abs(plan.vT) > 0.4 ? wrapAngle(yawOf(v3.mul(plan.tan, plan.vT)) - base) : d) || 1; if (Math.sign(d) !== side) d += side * Math.PI * 2; } else side = 0;
      turnV += (d * rate * rate - 2 * rate * turnV) * dt; turnV = clamp(turnV, -4.2, 4.2);
    } else { turnV = damp(turnV, 0, 5, dt); side = 0; }
    base = wrapAngle(base + turnV * dt); back = Math.sign(turnV) || back;

    // --- the player's own look around
    const cx = I.cx || 0, cy = I.cy || 0;
    if (cx || cy) { lookT = 0; if (foot) base = wrapAngle(base - cx); else lookY = clamp(lookY - cx, -2.9, 2.9); lookP = clamp(lookP + cy, -0.9, 0.7); } else lookT += dt;
    if (lookT > 1.1 && speed > 0.8) { const k = 2.4 * smooth(1.1, 2.0, lookT); lookY = damp(lookY, 0, k, dt); lookP = damp(lookP, 0, k, dt); }
    if (foot && lookY) { base = wrapAngle(base + lookY); lookY = 0; }

    // --- up and down: looks along steep walls
    const angle = Math.atan2(vel[1], flat + 0.4) * smooth(1, 3.5, speed); climb = damp(climb, m === 'ride' || m === 'manual' ? angle : m === 'grind' ? angle * 0.6 : plan ? angle * smooth(0.4, 0.9, plan.t / plan.tf) : S.air ? angle * 0.35 : 0, 5, dt);
    let tilt = view.pitch + (climb > 0 ? Math.min(0.38, climb * 0.42) : climb * 0.74);
    if (plan && plan.kind !== 'deck') { const s = plan.t / plan.tf; const down = -0.55 - 0.78 * (1 - clamp(plan.n1[1], 0, 1)); tilt = lerp(view.pitch + 0.25, down, smooth(0.05, 0.72, s) * smooth(0.2, 0.55, plan.tf)); }
    else if (S.air) tilt = view.pitch - 0.10 * smooth(0.4, 2.5, S.air.height + 0.5) - 0.12 * smooth(1, 4, S.air.peak);
    if (fall) tilt = -0.42; if (foot) tilt = -0.17;
    aim = damp(aim, clamp(tilt, -1.3, 0.42), 11, dt); pitch = damp(pitch, aim, plan ? 4.5 : 5.5, dt);

    // --- how far away
    const tall = cam.aspect < 1 ? 1.22 : 1, high = S.air ? Math.max(0, S.air.height) : 0;
    const far = (fall ? 4.2 : foot ? 3.1 * (view.dist / 3.15) : view.dist + view.perSpeed * Math.min(speed, 14) + Math.min(1.8, high * 0.30)) * tall;
    dist = damp(dist, far, 3.2, dt);
    fov = damp(fov, view.fov + (cam.aspect < 1 ? 7 : 0) + 10 * view.wide * smooth(3, 11, speed), 3, dt);

    // --- place it, out of walls and off the ground
    const y = base + lookY, p = clamp(pitch + lookP, -1.4, 0.75), look = [Math.sin(y) * Math.cos(p), Math.sin(p), Math.cos(y) * Math.cos(p)], away = v3.mul(look, -1);
    let room = dist; const R = 0.24, sideV = [Math.cos(y), 0, -Math.sin(y)];
    for (const s of [0, R, -R]) {
      const d = norm([away[0] * dist + sideV[0] * s, away[1] * dist, away[2] * dist + sideV[2] * s]);
      if (W.cast(f[0] + sideV[0] * s * 0.3, f[1], f[2] + sideV[2] * s * 0.3, d[0], d[1], d[2], dist + R)) room = Math.min(room, Math.max(0.55, W.hit.t - R));
    }
    if (started) { pull = room; pullV = 0; started = false; }
    { const w = room < pull ? 17 : 3.2, j = pullV + w * (pull - room), e = Math.exp(-w * dt); pull = room + (pull - room + j * dt) * e; pullV = (pullV - w * j * dt) * e; } if (pull > dist) { pull = dist; pullV = 0; }
    const eye = mad(f, away, pull);
    // never under or in the ground: lift it over what is below, softly
    low = damp(low, foot ? 0.6 : view.least, 5, dt); let need = 0;
    if (W.cast(eye[0], f[1] + 0.4, eye[2], 0, -1, 0, 8)) { const g = W.hit.y + low; if (eye[1] < g) need = g - eye[1]; }
    eyeY = eyeY === null ? need : need > eyeY ? damp(eyeY, need, 16, dt) : damp(eyeY, need, 5, dt); eye[1] += eyeY;

    // --- look a little ahead of the skater, lean into turns, dip when landing hard
    const go = S.air || foot || fall ? 0.06 : 0.14, l = [clamp(T[0].v * go, -1.1, 1.1), clamp(T[1].v * go * 0.5, -0.4, 0.4), clamp(T[2].v * go, -1.1, 1.1)];
    lead = v3.lerp(lead, l, 1 - Math.exp(-3.5 * dt)); const at = v3.add(f, lead);
    if (S.land.t < landed && S.land.v > 5 && !fall) { shake = clamp((S.land.v - 4.5) * 0.012, 0, 0.055); shakeT = 0; } landed = S.land.t;
    if (fall && S.bail && S.bail.t < 0.05 && shakeT > 0.3) { shake = 0.05; shakeT = 0; }
    shakeT += dt; const k = shake * Math.exp(-shakeT * 9); if (k > 1e-4) { const dy = -k * Math.sin(shakeT * 34) * 1.2, dx = k * 0.5 * Math.sin(shakeT * 41); eye[1] += dy; at[1] += dy * 0.8; eye[0] += sideV[0] * dx; eye[2] += sideV[2] * dx; }
    roll = damp(roll, m === 'ride' ? clamp(S.lean * S.travel, -1, 1) * 0.045 * smooth(3, 7, speed) : 0, 3.5, dt);
    out.eye = eye; out.at = at; out.up = norm([sideV[0] * roll, 1, sideV[2] * roll]); out.fovY = fov * D;
    cam.yaw = wrapAngle(y); return out;
  }
  function behind(S) { return Math.hypot(S.vel[0], S.vel[2]) > 1 ? yawOf(S.vel) : yawOf(v3.mul(quat.rot(S.rot, [0, 0, 1]), S.travel)); }
  let last = [0, 0, 0]; const focus = () => last;
  function start(S, A) {
    for (let i = 0; i < 3; i++) T[i].set(A[i]); last = A; fresh = false; started = true;
    base = behind(S); turnV = 0; lookY = 0; lookP = 0; pitch = aim = VIEWS[cam.mode].pitch; dist = view.dist; pull = dist; pullV = 0; climb = 0; lead = [0, 0, 0]; eyeY = null; n = [0, 1, 0]; side = 0;
  }
  return cam;
}
