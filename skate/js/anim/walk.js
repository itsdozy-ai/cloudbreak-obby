// On foot: standing with the board under the arm, walking, running, jumping, the board from feet to hand and back,
// and getting up from the ground. The frame is between the feet, +Z where he faces.
import { v3, quat, clamp, smooth, lerp, damp, TAU } from '../core/math.js';
import { fig, mix, toward, nudge, track, boardTurn } from './figure.js';
import { RAD, handTurn, DECK } from './deck.js';

export const WALKS = ['stand', 'walk', 'run', 'jump', 'board-to-hand', 'board-to-feet', 'get-up-back', 'get-up-front', 'celebrate'];
// Heights count from the deck in figures; on the ground everything is that much lower.
const G = -DECK.top;
const UP = fig({
  hipH: 0.968 + G, hipYaw: 0, hipFwd: 3, chYaw: 0, chFwd: 4, chSide: 0, lkYaw: 0, lkDown: 5, bal: 0.35, arm: 0.6,
  ffOn: 0, bfOn: 0, fpX: 0.095, fpY: 0.09, fpZ: 0.03, fpYaw: 9, bpX: -0.095, bpY: 0.09, bpZ: -0.03, bpYaw: -9, ffKnee: 3, bfKnee: 3,
  fOut: 0.10, fUp: -0.52, fFwd: 0.05, fTw: 20, bOut: 0.12, bUp: -0.50, bFwd: 0.04,
});

/** The gait at a speed: step time, share of the time a foot is down, bounce, lean. */
function gait(v) {
  const r = smooth(1.9, 3.2, v);
  return { r, step: lerp(0.36 + 0.31 * Math.min(1.2, v / 1.5), clamp(0.50 + 0.25 * v, 0.9, 1.8), r), duty: lerp(0.62, clamp(0.44 - 0.02 * v, 0.28, 0.4), r) };
}
/** One leg's path. u: 0..1 through its cycle, 0 at the heel touching. half: how far ahead it lands. */
function leg(u, g, half, o) {
  if (u < g.duty) { // down: runs back under him with the ground
    const s = u / g.duty; o.z = half * (1 - 2 * s); o.y = 0; o.down = true;
    o.tip = lerp(lerp(-16, -5, g.r) * (1 - smooth(0, 0.18, s)), 0, 0) + lerp(34, 40, g.r) * smooth(0.60, 1.0, s) ** 1.4;
  } else {
    const s = (u - g.duty) / (1 - g.duty), e = s * s * (3 - 2 * s), sp = 2 * half / g.duty * (1 - g.duty) * 0.5; // leaves and lands at the ground's own speed
    const h1 = (s ** 3 - 2 * s * s + s) * -sp, h2 = (s ** 3 - s * s) * -sp;
    o.z = lerp(-half, half, e) + h1 + h2; o.down = false;
    o.y = lerp(0.055, 0.20, g.r) * Math.sin(Math.PI * Math.min(1, s * 1.05)) ** 1.2 + lerp(0.02, 0.13, g.r) * Math.max(0, Math.sin(Math.PI * clamp(s / 0.62)));
    o.tip = lerp(lerp(34, 62, g.r), lerp(-16, -5, g.r), smooth(0.12, 0.85, s));
  }
  return o;
}
const L = {}, R = {};

function walking(P, K) {
  const S = K.S, M = K.M.walk, v = Math.abs(S.walk?.speed ?? K.speed ?? 0), go = smooth(0.12, 0.7, v), g = gait(Math.max(0.5, v)), dt = K.dt;
  // Carries the stride on evenly while the speed changes.
  M.phase = (M.phase + (go > 0.01 ? v / (2 * g.step) : 0) * dt) % 1;
  const lead = (v - (M.v ?? v)) / dt; M.acc = damp(M.acc || 0, clamp(lead, -8, 8), 6, dt); M.v = v;
  const half = g.step * g.duty; // the way he covers while one foot is down is 2 * half
  leg(M.phase, g, half, L); leg((M.phase + 0.5) % 1, g, half, R);
  const a = TAU * M.phase, c = Math.cos(a), s2 = Math.cos(2 * a + lerp(2.4, 0.95, g.r));
  mix(UP, UP, 1, P);
  if (go > 0) {
    const w = lerp(0.055, 0.075, g.r); // how far apart the feet run
    const put = (o, side, n) => { P[n + 'X'] = lerp(P[n + 'X'], side * w, go); P[n + 'Z'] = lerp(P[n + 'Z'], o.z - 0.02, go); P[n + 'Y'] = lerp(0.09, 0.09 + o.y + tiptoe(o.tip), go); P[n + 'Down'] = o.tip * go; P[n + 'Yaw'] = lerp(P[n + 'Yaw'], side * lerp(6, 3, g.r), go); };
    put(L, 1, 'fp'); put(R, -1, 'bp');
    P.hipH += go * (lerp(-0.034, -0.080, g.r) + s2 * lerp(0.016, 0.036, g.r)); P.hipX += -go * lerp(0.022, 0.010, g.r) * Math.cos(a - TAU * g.duty / 2) * -1;
    P.hipYaw += go * -lerp(6, 9, g.r) * c; P.chYaw += go * lerp(6, 11, g.r) * c; P.hipSide += go * 3.5 * Math.cos(a - 0.7);
    P.chFwd += go * lerp(2, 12, g.r) + M.acc * 1.6; P.hipFwd += go * lerp(1, 8, g.r) + M.acc; P.lkDown -= go * 3;
    // Arms against the legs; elbows bend when he runs.
    const sw = -c, A = lerp(0.17, 0.26, g.r);
    P.fFwd += go * (A * sw + 0.06 * g.r); P.fUp += go * (0.03 + 0.05 * Math.max(0, sw) + g.r * (0.19 + 0.10 * sw)); P.fOut += go * 0.03; P.fElb = -0.5 * go * g.r;
    // Under the planted foot nothing slides: it is held to its spot.
    if (go > 0.6 && L.down) K.pin(0, L.z > -half * 0.97, L.tip); if (go > 0.6 && R.down) K.pin(1, R.z > -half * 0.97, R.tip);
  }
  // Turning on the spot: small steps.
  if (go < 0.5) { const t = K.M.turn; P.chYaw += clamp(t * 6, -20, 20); P.lkYaw += clamp(t * 14, -45, 45); const st = Math.min(1, Math.abs(t) / 2) * (1 - go * 2); if (st > 0.05) { const q = K.time * 13; P.fpY += st * 0.05 * Math.max(0, Math.sin(q)); P.bpY += st * 0.05 * Math.max(0, -Math.sin(q)); } }
  else { const t = K.M.turn; P.chSide -= clamp(t * v * 1.4, -14, 14); P.hipSide -= clamp(t * v * 0.8, -8, 8); P.lkYaw += clamp(t * 9, -30, 30); }
  if (go < 1) { // weight from one leg to the other, slowly
    const w = Math.sin(K.time * 0.42), k = (1 - go) * smooth(0.6, 2, S.modeT); P.hipX += 0.030 * w * k; P.hipSide += 3 * w * k; P.chSide -= 2.5 * w * k; P.ffKnee += 4 * Math.max(0, -w) * k; P.lkYaw += 16 * Math.sin(K.time * 0.23) * k;
  }
}
/** Ankle height that keeps the ball of the foot on the ground when the heel lifts, or the heel when the toes do. */
const tiptoe = d => { const r = d * RAD, s = Math.sin(Math.abs(r)); return d > 0 ? 0.115 * s - 0.09 * (1 - Math.cos(r)) : 0.075 * s - 0.09 * (1 - Math.cos(r)); };

/** The board under the right arm, held at its lower edge; it swings a little with the steps. */
function carry(P, K) {
  Object.assign(P, { bOut: 0.10, bUp: -0.46, bFwd: 0.06, bElb: 0.1 });
  K.post(C => {
    const sw = 4 * Math.sin(TAU * K.M.walk.phase * 1 + 0.6) * smooth(0.2, 1, Math.abs(K.S.walk?.speed || 0));
    const cy = quat.slerp(C.hips.q, C.chest, 0.6), at = v3.add(C.hips.p, quat.rot(cy, [-0.265, 0.045, 0.06]));
    // On its side: grip towards him, nose ahead and a little up.
    const q = quat.mul(cy, boardTurn(4 + sw * 0.4, 9 + sw, -80));
    C.board.q = q; C.board.p = v3.sub(at, quat.rot(q, [0, 0.09, 0]));
    const h = C.hand[1]; h.held.p = [-0.105 - 0.0, 0.105, -0.01]; h.held.q = h.held.q; h.on = 1; h.curl = 62;
    // Fingers under the lower edge, palm against the underside.
    const low = [0.105, 0.10, 0.0]; h.held.p = [low[0] - 0.035, low[1] - 0.075, low[2]]; h.held.q = handTurn([0.93, 0.35, 0.10], [-0.1, 1, 0], false); h.elbow = 0.15;
   
  });
}

// The board jumps from the ground to the hand: he steps back off it, stamps the tail, the nose comes up into the hand.
const STAMP = track([
  [0, {}],
  [0.10, { bpX: -0.10, bpY: 0.24, bpZ: 0.16, bpDown: 14, hipH: 0.93 + G, hipX: 0.03, bFwd: 0.26, bUp: -0.36, bOut: 0.10, chFwd: 12, lkDown: 34, lkYaw: -10 }],
  [0.17, { bpX: -0.10, bpY: 0.12, bpZ: 0.17, bpDown: 6, hipH: 0.915 + G, chFwd: 16, bFwd: 0.36, bUp: -0.30, lkDown: 40 }],
  [0.30, { bpY: 0.10, bpZ: 0.10, bpDown: 0, bFwd: 0.34, bUp: -0.24, chFwd: 10, lkDown: 30 }],
  [0.50, { ...UP }],
], UP);
const Q = {};
function toHand(P, K, t) {
  STAMP(t, Q); mix(P, Q, 1 - smooth(0.42, 0.56, t), P);
  const up = smooth(0.13, 0.31, t), tuck = smooth(0.33, 0.55, t);
  if (t < 0.55) {
    const carried = K.posts.splice(0);
    K.post(C => {
      // On the ground in front of him, tail under the shoe; tips up on its tail; the nose meets the hand.
      const tail = [-0.10, 0.147, 0.10], a = lerp(0, 82, up) * (1 - 0) + 4 * Math.sin(Math.PI * up), q = quat.mul(quat.y(0), quat.x(-a * RAD)), lift = 0.30 * smooth(0.22, 0.42, t);
      const p = v3.add([tail[0], lerp(0, 0.0, up) + lift, tail[2]], v3.sub([0, 0, 0], quat.rot(q, [0, lerp(0, 0.147, up), -0.405])));
      const A = { p, q };
      for (const f of carried) f(C); // where it will be under the arm
      const B = { p: C.board.p, q: C.board.q };
      C.board.p = v3.lerp(A.p, B.p, tuck); C.board.q = quat.slerp(A.q, B.q, tuck);
      const h = C.hand[1]; h.on = t > 0.24 ? 1 : 0; h.quick = 12;
      if (t < 0.40) { h.held.p = [0.02, 0.16, 0.44]; h.held.q = handTurn([0, -0.55, -0.8], [0, -0.8, 0.5], false); }
    });
  }
}
/** Board from the hand to the ground in front of him, then he steps on. Ends in the riding stance. */
function toFeet(P, K, t, dur) {
  const u = clamp(t / dur), out = smooth(0, 0.38, u), step = smooth(0.42, 0.72, u);
  toward(P, { hipH: 0.80 + G, hipFwd: 26, chFwd: 40, bFwd: 0.42, bUp: -0.42, bOut: 0.08, lkDown: 42, fOut: 0.22, fUp: -0.42, fFwd: -0.06 }, out * (1 - step));
  toward(P, { hipH: 0.84, hipYaw: -50, chYaw: -34, hipFwd: 14, chFwd: 22, bUp: -0.30, bOut: 0.30, bFwd: 0.08, fUp: -0.30, fOut: 0.30 }, step);
  const s1 = clamp((u - 0.40) / 0.28), s2 = clamp((u - 0.68) / 0.30);
  Object.assign(P, { fpX: lerp(0.095, 0.05, s1), fpY: lerp(0.09, 0.197, smooth(0, 1, s1)) + 0.12 * Math.sin(Math.PI * s1), fpZ: lerp(0.03, 0.15, s1), fpYaw: lerp(9, -50, s1) });
  Object.assign(P, { bpX: lerp(-0.095, 0.05, s2), bpY: lerp(0.09, 0.24, smooth(0, 1, s2)) + 0.12 * Math.sin(Math.PI * s2), bpZ: lerp(-0.10, -0.245, s2), bpYaw: lerp(-9, -84, s2) });
  P.ffOn = s1 >= 1 ? 1 : 0;
  const carried = K.posts.splice(0);
  K.post(C => {
    for (const f of carried) f(C);
    const k = smooth(0, 0.46, u), drop = smooth(0.02, 0.46, u), H = { p: C.board.p, q: C.board.q };
    const lay = { p: [0.0, 0.20 * (1 - drop), 0.0], q: quat.id() };
    C.board.p = v3.lerp(H.p, lay.p, k); C.board.p[1] += 0.10 * Math.sin(Math.PI * k) * (1 - k); C.board.q = quat.slerp(H.q, lay.q, k);
    const h = C.hand[1]; h.on = 0; h.quick = 14; // he throws it down: holding on would pull him after it
  });
}
function jumping(P, K) {
  const S = K.S, w = S.walk, v = Math.abs(w.speed || 0), vy = (S.vel || [0, 0, 0])[1], fall = smooth(1, -3, vy);
  mix(UP, UP, 1, P); const r = smooth(0.5, 3, v);
  toward(P, { hipH: 0.93 + G, hipFwd: 8, chFwd: lerp(16, 10, fall), fOut: 0.40, fUp: lerp(0.04, -0.06, fall), fFwd: 0.10, fpY: lerp(0.24, 0.12, fall), bpY: lerp(0.34, 0.14, fall), fpZ: lerp(0.10, 0.22, r), bpZ: lerp(-0.06, -0.30, r) * (1 - 0.4 * fall), fpDown: lerp(20, 6, fall), bpDown: lerp(34, 14, fall), lkDown: 14 + 14 * fall }, 1);
}

// Getting up: from lying on his back, or on his front. Times 0..1.
const BACK = track([
  [0, { hipH: 0.115 + G, hipZ: 0, hipFwd: -84, chFwd: -80, lkDown: -62, fpX: 0.14, fpY: 0.075, fpZ: 0.80, fpDown: -58, bpX: -0.14, bpY: 0.075, bpZ: 0.74, bpDown: -58, fOut: 0.34, fUp: -0.38, fFwd: -0.02, bOut: 0.34, bUp: -0.36, bFwd: -0.02, bal: 0, arm: 1 }],
  [0.28, { hipH: 0.14 + G, hipFwd: -38, chFwd: 14, chYaw: -14, lkDown: 14, fpZ: 0.50, fpY: 0.09, fpDown: 0, bpZ: 0.44, bpY: 0.09, bpDown: 0, fOut: 0.30, fUp: -0.22, fFwd: 0.24, bOut: 0.26, bUp: -0.42, bFwd: -0.26 }],
  [0.52, { hipH: 0.34 + G, hipZ: 0.20, hipFwd: 18, chFwd: 52, chYaw: -10, lkDown: 24, bpZ: 0.10, fpZ: 0.46, bpDown: 20, bpY: 0.12, fOut: 0.20, fUp: -0.28, fFwd: 0.36, bOut: 0.30, bUp: -0.40, bFwd: 0.06 }],
  [0.76, { hipH: 0.66 + G, hipZ: 0.24, hipFwd: 30, chFwd: 46, bpZ: 0.10, bpDown: 6, bpY: 0.095, fpZ: 0.40, lkDown: 14, fUp: -0.44, fFwd: 0.20, bUp: -0.46, bFwd: 0.14 }],
  [1, { ...UP, hipZ: 0.25, fpZ: 0.28, bpZ: 0.22 }],
], UP);
const FRONT = track([
  [0, { hipH: 0.12 + G, hipFwd: 86, chFwd: 84, lkDown: 62, lkYaw: 30, fpX: 0.12, fpY: 0.13, fpZ: -0.80, fpDown: 78, bpX: -0.12, bpY: 0.13, bpZ: -0.76, bpDown: 78, fOut: 0.24, fUp: 0.10, fFwd: 0.10, bOut: 0.24, bUp: 0.10, bFwd: 0.10, bal: 0, arm: 1 }],
  [0.26, { hipH: 0.24 + G, hipFwd: 74, chFwd: 54, lkDown: 30, lkYaw: 10, fOut: 0.10, fUp: -0.10, fFwd: 0.44, bOut: 0.10, bUp: -0.10, bFwd: 0.44 }],
  [0.50, { hipH: 0.44 + G, hipZ: -0.10, hipFwd: 66, chFwd: 66, lkDown: 26, fpX: 0.11, fpZ: 0.12, fpY: 0.09, fpDown: 4, bpZ: -0.52, bpY: 0.15, bpDown: 48, fUp: -0.24, fFwd: 0.40, bUp: -0.26, bFwd: 0.40 }],
  [0.76, { hipH: 0.70 + G, hipZ: 0.02, hipFwd: 36, chFwd: 46, lkDown: 16, bpZ: -0.16, bpY: 0.14, bpDown: 26, fUp: -0.44, fFwd: 0.24, bUp: -0.46, bFwd: 0.10 }],
  [1, { ...UP, hipZ: 0.06, fpZ: 0.10, bpZ: 0.02 }],
], UP);
/** Fists up, a hop, big smile you cannot see. t in seconds. */
export function cheer(P, t) {
  const k = smooth(0, 0.18, t) * (1 - smooth(1.05, 1.5, t)), h = Math.sin(t * 11);
  toward(P, { fOut: 0.22, fUp: 0.34 + 0.07 * h, fFwd: 0.10, fElb: 0.3, fCurl: 85, lkDown: -8, chFwd: -2, chSide: 4 }, k);
}

export function onFoot(P, K) {
  const S = K.S, w = S.walk || {}; let key = 'walk'; if (S.board === 'feet') K.rate = 14;
  if (S.mode === 'bail') { mix(UP, UP, 1, P); toward(P, { hipH: 0.72 + G, fOut: 0.40, fUp: 0.05, bOut: 0.40, bUp: 0.08, chFwd: 24, hipFwd: 14 }, 1); P.ffOn = P.bfOn = 0; keepBoard(K); return 'bail'; }
  if (S.mode === 'getup') {
    const u = clamp(S.modeT / 1.25), M = K.M;
    // The way he faces when he stands up: away from his head when he lies on his back, towards it on his front.
    if (S.modeT < 0.05 || M.faceUp === undefined) M.faceUp = M.lay ? v3.dot(M.lay, quat.rot(S.rot, [0, 0, 1])) < 0.05 : true;
    const up = M.faceUp;
    (up ? BACK : FRONT)(u, P); if (S.board === 'hand') carry(P, K); else if (S.board === 'fly') { carry(P, K); reach(P, K, S.boardT); } else keepBoard(K);
    if (S.board !== 'feet') M.walk.flew = true; K.rate = 9; return 'getup' + up + (S.board === 'hand' ? 'h' : S.board === 'fly' ? 'f' : '');
  }
  if (S.climb) { climbing(P, K, S.climb); key = 'climb'; } else if (w.air) { jumping(P, K); key = 'jump'; } else walking(P, K);
  const land = K.M.walk; if (w.air) land.air = Math.min(0, (S.vel || [0, 0, 0])[1]); else if (land.air !== undefined) { land.hit = { t: 0, v: -land.air }; land.air = undefined; }
  if (land.hit) { const h = land.hit; h.t += K.dt; const d = clamp(h.v * 0.055, 0.03, 0.30) * Math.sin(Math.PI * Math.min(1, (h.t / 0.34) ** 0.6)); P.hipH -= d; nudge(P, { chFwd: 60, hipFwd: 50 }, d); if (h.t > 0.34) land.hit = null; }
  if (S.board === 'fly' || S.board === 'loose') land.flew = true; else if (S.board !== 'hand') land.flew = false;
  if (S.board === 'hand') { carry(P, K); if (S.boardT < 0.56 && !land.flew) { toHand(P, K, S.boardT); key += 'h'; } }
  else if (S.board === 'drop') { carry(P, K); toFeet(P, K, S.boardT, 0.24); key = 'drop'; K.rate = 20; }
  else if (S.board === 'fly') { carry(P, K); reach(P, K, S.boardT); key += 'f'; }
  else keepBoard(K);
  if (S.modeT < 0.3) K.rate = 14;
  return key + (w.air ? 1 : 0);
}
/** The board comes flying to him: arm out in front to catch it, then under the arm. The board's place is where the hand wants it. */
function reach(P, K, t) {
  const out = smooth(0, 0.16, t) * (1 - smooth(0.34, 0.60, t));
  P.lkDown += 16 * out; P.chFwd += 8 * out;
  K.post(C => {
    const h = C.hand[1], at = v3.add(C.hips.p, [-0.22, 0.10, 0.42]), q = quat.mul(quat.y(-0.3), quat.x(-1.2)), p = v3.sub(at, quat.rot(q, [0, 0.10, 0.36]));
    C.board.p = v3.lerp(C.board.p, p, out); C.board.q = quat.slerp(C.board.q, q, out);
    h.on = t > 0.34 ? 1 : 0; h.free.p = v3.lerp(h.free.p, v3.add(at, [0, 0.03, 0]), out);
    if (out > 0.4) { h.held.p = [0.02, 0.16, 0.44]; h.held.q = handTurn([0, -0.55, -0.8], [0, -0.8, 0.5], false); } h.quick = 12;
  });
}
/** Up onto something chest high: free hand on top, a knee over, stand. */
function climbing(P, K, c) {
  const s = clamp(c.t / c.dur), S = K.S, high = smooth(0.5, 1.4, c.up), top = c.to[1] - S.pos[1], far = Math.hypot(c.to[0] - S.pos[0], c.to[2] - S.pos[2]);
  mix(UP, UP, 1, P);
  const on = smooth(0, 0.15, s) * (1 - smooth(0.80, 1, s)), knee = smooth(0.28, 0.52, s) * (1 - smooth(0.78, 0.98, s));
  toward(P, { chFwd: lerp(26, 38, high), hipFwd: 22, hipH: 0.92 + G, lkDown: -10 * (1 - s), fpDown: 26, bpDown: 34, bpZ: -0.10, bpY: 0.12 }, on);
  P.hipH -= 0.20 * knee; P.fpY = lerp(P.fpY, Math.max(0.09, top + 0.11), knee); P.fpZ = lerp(P.fpZ, 0.30, knee); P.fpDown *= 1 - knee;
  K.post(C => {
    const h = C.hand[0], w = smooth(0, 0.12, s) * (1 - smooth(0.62, 0.78, s)); if (w <= 0) return;
    const p = [0.20, clamp(top + 0.03, 0.55, 2.0), Math.max(0.22, far - 0.10)]; h.free.p = v3.lerp(h.free.p, p, w); h.plant = w;
    h.free.q = handTurn([-0.15, 0.1, 1], [0, -1, 0.1], true); h.turn = w; h.elbow = 0.35; h.curl = 12;
  });
}
/** The board is on its own: leave it where it was last (the game shows the loose one). */
function keepBoard(K) { K.post(C => { C.board.p = [0.5, 0, 0]; C.board.q = quat.id(); }); }
