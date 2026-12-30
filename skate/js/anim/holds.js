// Things that are held: manuals, stalls on the lip, handplants, freestyle stances. Each fills the figure for the moment t.
import { v3, quat, clamp, smooth, lerp, TAU } from '../core/math.js';
import { fig, mix, toward, nudge, facing, over, tip } from './figure.js';
import { RAD, handTurn, deckTop, DECK } from './deck.js';
import { seat, balancing, feetUnder, onBoard, REST_ON } from './seat.js';
import { hold } from './grabs.js';
import { press, casperFeet, edgeFeet } from './grinds.js';

const STAND = fig({ hipH: 0.72, hipFwd: 14, chFwd: 15, chYaw: -52, fOut: 0.42, fUp: -0.10, fFwd: 0.08, bOut: 0.42, bUp: -0.08, bFwd: 0.0, fElb: 0.12, bElb: 0.12, lkDown: 22 });
const set = (P, part) => Object.assign(P, part);

// --- on two wheels
const wheelie = (P, K, back, part = {}, nose = 12, yaw = 0) => {
  set(P, back ? { bfZ: -0.335, ffZ: 0.155, hipH: 0.73, chSide: 5, ...part } : { ffZ: 0.33, bfZ: -0.175, ffYaw: -60, hipH: 0.72, chFwd: 19, chSide: -5, ...part });
  const z = back ? -DECK.truck : DECK.truck;
  seat(P, [0, DECK.wheel, z], yaw, back ? nose : -nose, 0, { at: [0, DECK.wheel, z], w: back ? 0.22 : 0.78, pull: 0.72 });
};
/** Both shoes side by side on one end, toes forward. */
const TOES = (z) => ({ ffZ: z, bfZ: z, ffX: 0.056, bfX: -0.056, ffYaw: 4, bfYaw: -8, hipYaw: -8, chYaw: -6, ffKnee: 2, bfKnee: 2, chSide: 0 });
const spinTurn = (P, K, rate, t) => { const a = rate * (t < 0.5 ? t * t : t - 0.25); P.twist += a; P.lkYaw += Math.sign(rate) * 18; toward(P, { fOut: 0.18, bOut: 0.18, fUp: -0.20, bUp: -0.20, fFwd: 0.26, bFwd: 0.26 }, 0.75 * smooth(0.3, 1.2, t)); };

// --- on the lip: which way the board lies there. s: + turning backside
const lipped = (P, K, c, yaw, nose, part, o = {}) => {
  set(P, { ...part, twist: 0 });
  const face = o.turn ?? yaw; // the rider turns with the board
  seat(P, REST_ON[c] || c, 0, nose, 0, { w: o.w ?? 0.5, pull: o.pull ?? 0.6 });
  P.twist = face; P.pivY = 0; P.lkYaw = clamp(P.lkYaw, P.chYaw - 74, P.chYaw + 74);
};
const DECKLEAN = { hipH: 0.60, hipFwd: 22, chFwd: 26 };

// --- upside down
/** A handplant: a tucked, grabbing air with one arm stretched overhead, turned over so that this hand stands on the coping. */
function planted(P, K, t, { hand = 1, edge = 'toe', where = 0, both = false, part = {}, turn = 0, tilt = 0, stand = 0.6, in: from = 0.42, through, arm = [0.03, 0.525, 0.06] }) {
  const up = smooth(0, from, t), other = 1 - hand;
  set(P, { hipH: 0.50, hipFwd: 44, chFwd: 64, chYaw: -76, chSide: hand ? -8 : 8, hipYaw: -86, bal: 0.35, arm: 0.1, bdY: 0.05, ffZ: 0.18, bfZ: -0.24, ffKnee: 14, bfKnee: 14, lkYaw: -84, lkDown: -34, ...part });
  const o = hand ? 'b' : 'f'; const r = v3.lerp([0.24, 0.26, 0.26], arm, up); P[o + 'Out'] = r[0]; P[o + 'Up'] = r[1]; P[o + 'Fwd'] = r[2]; P[o + 'Elb'] = 0.5 * up; // reaching down in front first, overhead once he is upside down
  if (!both) hold(K, other, edge, where, { open: 0.45, inside: through === 'between-legs' });
  else { const q = hand ? 'f' : 'b'; P[q + 'Out'] = r[0]; P[q + 'Up'] = r[1]; P[q + 'Fwd'] = r[2]; P[q + 'Elb'] = 0.5 * up; }
  K.rate = 13;
  K.post(C => {
    const a = lerp(-70, -178 + tilt, up) * RAD, palm = both ? v3.lerp(C.hand[0].free.p, C.hand[1].free.p, 0.5) : C.hand[hand].free.p.slice(), at = [0, 0.05, 0.02];
    // Curled up as he is, his weight still has to be over the hand.
    const h = quat.rot(quat.x(a), v3.sub(C.hips.p, palm)); tip(C, quat.z(-Math.atan2(h[0], Math.max(0.2, h[1])) * stand * up), palm);
    const q = quat.mul(quat.y(turn * RAD), quat.x(a));
    over(C, q, palm, at); const back = quat.inv(q); // the planted hand is given as it is once all is turned over
    for (const i of both ? [0, 1] : [hand]) {
      const h = C.hand[i]; h.free.p = [both ? (i ? 1 : -1) * 0.2 : 0, 0.045, 0.02]; h.free.p = both ? v3.add(at, quat.rot(quat.y(turn * RAD), [0, 0, i ? 0.21 : -0.21])) : at.slice();
      h.free.q = handTurn(quat.rot(quat.y(turn * RAD), [-0.4, -0.25, i ? 0.6 : -0.6]), [0, -1, 0], !i); h.turn = 1; h.plant = 1; h.curl = 30; h.on = 0;
      h.free.p = v3.add(palm, quat.rot(back, v3.sub(h.free.p, at))); h.free.q = quat.mul(back, h.free.q);
    }
  });
}
/** Hands on the board, body straight up. */
function handstand(P, K, t, { hands = [0.30, -0.30], legs = {}, nose = 0, arms = 0.52 }) {
  const up = smooth(0, 0.55, t), sway = Math.sin(K.time * 1.9) * 3 + clamp(K.S.balance || 0, -1, 1) * 9;
  if (nose) seat(P, [0, DECK.wheel, -DECK.truck], 0, nose, 0, { at: [0, DECK.wheel, -DECK.truck] });
  P.ffOn = P.bfOn = 0; P.bal = 0; P.twist = 0;
  K.post(C => {
    const a = lerp(70, 180, up) * RAD, y = quat.y(-86 * RAD), hq = quat.mul(quat.mul(quat.x(sway * RAD), y), quat.x(a)), cq = quat.mul(y, quat.x(lerp(95, 176, up) * RAD));
    const hz = hands.filter(h => h !== null), mid = v3.add(onBoard(C, [0, 0.105, hz.reduce((s, h) => s + h, 0) / hz.length]), [0, arms, 0]);
    // The chest hangs from the hands, the hips stand over the chest.
    const ch = v3.sub(mid, quat.rot(cq, [0, 0.185, -0.005])), sq = quat.slerp(hq, cq, 0.5), sp = v3.sub(ch, quat.rot(sq, [0, 0.17, -0.01]));
    C.hips.p = v3.sub(sp, quat.rot(hq, [0, 0.11, -0.005])); C.hips.q = hq; C.chest = cq;
    C.head = quat.mul(y, quat.x(lerp(70, 140, up) * RAD));
    hands.forEach((z, i) => {
      const h = C.hand[i]; if (z === null) { h.free.p = v3.add(ch, quat.rot(cq, [(i ? -1 : 1) * 0.60, 0.20, 0])); return; }
      h.held.p = [0.01, deckTop(z) + 0.045, z]; h.held.q = handTurn([-0.75, 0, i ? -0.65 : 0.65], [0, -1, 0], !i); h.on = 1; h.curl = 10; h.elbow = 0.3;
    });
    for (const i of [0, 1]) {
      const f = C.foot[i], L = legs[i] || {}, s = i ? -1 : 1, q = quat.mul(hq, facing(0, L.fwd || 0, 0));
      f.free.p = v3.add(C.hips.p, quat.rot(q, [s * 0.10 + (L.out || 0) * s, -(L.len || 0.86), (L.z || 0)]));
      f.free.p = v3.lerp([0.05, 0.15, i ? -0.2 : 0.2], f.free.p, smooth(0.05, 0.6, t)); f.free.q = quat.mul(q, quat.x((L.point ?? 50) * RAD)); f.on = 0; f.w = 0;
    }
  });
}
/** On his back on the board, feet out in front. */
export function lie(P, K) {
  P.bal = 0; P.ffOn = P.bfOn = 0;
  K.post(C => {
    const top = C.board.p[1] + 0.105, back = quat.mul(quat.y(0), quat.x(-88 * RAD));
    C.hips.p = [0, top + 0.115, 0.14]; C.hips.q = back; C.chest = quat.x(-84 * RAD); C.head = quat.x(-58 * RAD);
    for (const i of [0, 1]) {
      const s = i ? -1 : 1, f = C.foot[i], h = C.hand[i];
      f.free.p = [s * 0.07, top + 0.075, 0.955]; f.free.q = quat.mul(quat.y(s * 12 * RAD), quat.x(-62 * RAD)); f.on = 0;
      h.free.p = [-s * 0.07, top + 0.27, -0.16 + (i ? 0.03 : 0)]; h.free.q = handTurn([-s, 0.05, -0.35], [0, -1, 0], !i); h.turn = 1; h.on = 0; h.elbow = 0.4;
    }
  });
}
/** Standing up on the tail end of the board. a: how upright. */
function onTail(P, K, a, { front = 'truck', hop = 0, roll = 0, holdNose = true } = {}) {
  const c = a > 85 ? [0, 0.147, -0.405] : [0, deckTop(-0.405) - 0.012, -0.405];
  set(P, { hipYaw: -176, chYaw: -172, lkYaw: -176, hipH: 0.80, hipFwd: 12, chFwd: 14, chSide: 0, fOut: 0.30, fUp: -0.20, bOut: 0.42, bUp: -0.02, bal: 0.4, hipX: 0, hipZ: 0.20, ffOn: 0, bfOn: 0 });
  const q = [0, 0, 0]; seatAt(P, c, 0, a, roll, [0, hop, 0]);
  P.hipH += 0.26 - 0.105 + hop;
  K.post(C => {
    // Back shoe on the lower truck, the other beside it or against the grip.
    const tr = v3.add(quat.rot(quat.inv(quat.z(0)), [0, 0, 0]), onBoardFlat(C, roll, [0, 0.040, -DECK.truck]));
    const b = C.foot[1], f = C.foot[0];
    b.free.p = [-0.055, tr[1] + 0.105, tr[2] + 0.055]; b.free.q = facing(-172, 10, 0);
    if (front === 'truck') { f.free.p = [0.055, tr[1] + 0.105, tr[2] + 0.055]; f.free.q = facing(172, 10, 0); }
    else if (front === 'clamp') { f.free.p = [0.05, tr[1] + 0.20, tr[2] - 0.13]; f.free.q = facing(-100, 12, 0); }
    else if (front === 'free') { f.free.p = [0.26, tr[1] + 0.34, tr[2] + 0.36]; f.free.q = facing(150, 40, 0); }
    else { f.free.p = v3.add([0, tr[1], tr[2]], front); f.free.q = facing(160, 20, 0); }
    if (holdNose) { const n = onBoardFlat(C, roll, [0, 0.16, 0.405]), h = C.hand[0]; h.free.p = [n[0] + 0.02, n[1] + 0.055, n[2] + 0.03]; h.free.q = handTurn([-0.2, -0.75, -0.6], [0, -0.7, -0.5], true); h.turn = 1; h.curl = 65; h.plant = 1; }
  });
  void q;
}
// The same point of the board as if it had not been rolled about its own length (for fan flips).
const onBoardFlat = (C, roll, p) => { const q = quat.mul(C.board.q, quat.z(-roll * RAD)); return v3.add(C.board.p, v3.add(quat.rot(C.board.q, [0, 0.07, 0]), quat.rot(q, v3.sub(p, [0, 0.07, 0])))); };
function seatAt(P, c, yaw, nose, roll, at) { const h = P.hipH, x = P.hipX, z = P.hipZ; seat(P, c, yaw, nose, 0, { at }); P.bdRoll = roll; P.hipH = h; P.hipX = x; P.hipZ = z; }

const casper = (P, K) => { set(P, { hipH: 0.74, hipFwd: 14, chFwd: 20, hipZ: 0, bfZ: -0.30, ffZ: 0.10 }); seat(P, REST_ON.tailtip, 0, 24, 180, { w: 0.22, pull: 0.25 }); casperFeet(P, K); };
const primo = (P, K) => { set(P, { hipH: 0.72, hipFwd: 14, chFwd: 18, ffZ: 0.17, bfZ: -0.17 }); seat(P, [-0.105, 0.09, 0], 0, 0, 90, { w: 0.5, pull: 0.1 }); edgeFeet(P, K); };
/** A small jump inside a held trick: how high the feet are (0..1) from time a to b. */
const hopUp = (t, a, b) => t > a && t < b ? 4 * (t - a) * (b - t) / ((b - a) * (b - a)) : 0;
/** Jumps, the board turns under him, comes down on it. mv: the trick's turns. */
function flick(P, K, t, mv, { start = 0.30, end = 0.72, height = 0.30, hand = false, low = false } = {}) {
  const h = hopUp(t, start, end + 0.04), k = smooth(start + 0.02, end - 0.02, t), load = smooth(0, 0.18, t) * (1 - smooth(start - 0.04, start + 0.05, t)), sink = smooth(end, end + 0.08, t) * (1 - smooth(end + 0.10, end + 0.4, t));
  toward(P, { hipH: 0.50, chFwd: hand ? 58 : 40, hipFwd: 32, hipZ: hand ? 0.06 : 0 }, Math.max(load, sink * 0.6));
  P.hipH += h * (height + 0.02); P.fUp += 0.25 * h; P.bUp += 0.25 * h;
  const rel = (mv.shuv || 0) - (mv.body || 0);
  P.bdY += h * height * (low ? 0.35 : 0.5); P.bdRoll -= 360 * (mv.roll || 0) * k; P.bdYaw += K.spun = -rel * k * K.signY; P.bdNose += 360 * (mv.pitch || 0) * k;
  if (t > start && t < end) { P.ffOn = P.bfOn = 0; const y = 0.197 + h * height * 1.05 + 0.06 * hopUp(t, start, end); set(P, { fpX: 0.052, fpY: y, fpZ: P.ffZ, fpYaw: P.ffYaw, bpX: 0.052, bpY: y, bpZ: P.bfZ, bpYaw: P.bfYaw, fpDown: 6 * h, bpDown: 6 * h }); }
  if (hand && t < start + 0.05) hold(K, 0, 'nose', 0, { open: 0.5 });
}

export const HOLDS = {
  // manuals
  manual: (P, K) => { wheelie(P, K, true); balancing(P, K, 'z'); },
  'nose-manual': (P, K) => { wheelie(P, K, false); balancing(P, K, 'z'); },
  'one-foot-manual': (P, K) => { wheelie(P, K, true, { ffOn: 0, hipH: 0.76, chFwd: 10, chSide: 9 }); set(P, { fpX: -0.06, fpY: 0.50, fpZ: 0.52, fpYaw: -38, fpDown: -4 }); balancing(P, K, 'z'); },
  'one-foot-nose-manual': (P, K) => { wheelie(P, K, false, { bfOn: 0, hipH: 0.76, chSide: -10, chFwd: 22 }); set(P, { bpX: 0.04, bpY: 0.52, bpZ: -0.50, bpYaw: -80, bpDown: 34 }); balancing(P, K, 'z'); },
  'hang-ten-nose-manual': (P, K) => { wheelie(P, K, false, { ...TOES(0.30), hipH: 0.74 }); balancing(P, K, 'z'); },
  heelie: (P, K) => { wheelie(P, K, true, { ...TOES(-0.305), hipH: 0.70, chFwd: 24 }); balancing(P, K, 'z'); },
  'swedish-nose-wheelie': (P, K) => { wheelie(P, K, false, { bfOn: 0, hipH: 0.74 }, 15); K.post(C => { const a = onBoard(C, [0, 0.10, -0.33]); C.foot[1].free.p = [a[0] + 0.06, a[1] - 0.045, a[2] - 0.01]; C.foot[1].free.q = facing(-88, -12, 0); }); balancing(P, K, 'z'); },
  // freestyle on two wheels
  'g-turn': (P, K, t) => { wheelie(P, K, false, {}, 10); spinTurn(P, K, K.spinSign * 150, t); balancing(P, K, 'z'); },
  '360-spin': (P, K, t) => { wheelie(P, K, true, {}, 8); spinTurn(P, K, K.spinSign * 420, t); balancing(P, K, 'z'); },
  'nose-spin': (P, K, t) => { wheelie(P, K, false, {}, 8); spinTurn(P, K, K.spinSign * 420, t); balancing(P, K, 'z'); },
  'one-foot-spin': (P, K, t) => { wheelie(P, K, true, { ffOn: 0, hipH: 0.77 }, 8); set(P, { fpX: -0.24, fpY: 0.62, fpZ: -0.02, fpYaw: -60, fpDown: 28 }); spinTurn(P, K, K.spinSign * 460, t); balancing(P, K, 'z'); },
  'crossfoot-spin': (P, K, t) => { wheelie(P, K, true, { ffZ: -0.33, ffYaw: -70, bfZ: -0.16, bfX: -0.05, bfYaw: -108, ffX: 0.03, hipH: 0.74, ffKnee: -4, bfKnee: -4 }, 8); spinTurn(P, K, K.spinSign * 420, t); balancing(P, K, 'z'); },
  'hang-ten-spin': (P, K, t) => { wheelie(P, K, false, { ...TOES(0.30), hipH: 0.76 }, 9); spinTurn(P, K, K.spinSign * 420, t); balancing(P, K, 'z'); },
  spacewalk: (P, K, t) => { const a = Math.sin(t * 4.6); wheelie(P, K, true, {}, 9); P.pivZ = -0.18; P.bdYaw = 30 * a; swing(P, -0.18); P.hipYaw += 14 * a; P.chYaw -= 26 * a; P.fFwd += 0.16 * a; P.bFwd -= 0.16 * a; balancing(P, K, 'z'); },
  'tic-tac': (P, K, t) => { const s = t * 6.6, a = Math.sin(s), up = Math.abs(Math.cos(s)); wheelie(P, K, true, { bfZ: -0.32, hipH: 0.70 }, 1 + 9 * up); P.bdYaw = 24 * a; swing(P, -0.18); P.hipYaw += 12 * a; P.chYaw -= 30 * a; P.fFwd += 0.18 * a; P.bFwd -= 0.18 * a; P.hipH -= 0.03 * (1 - up); },
  endover: (P, K, t) => { const k = clamp(t / 0.47), n = clamp((t - 0.47) / 0.46), e = x => x * x * (3 - 2 * x), up = Math.sin(Math.PI * (t < 0.47 ? k : n)); set(P, { bfZ: -0.32, ffZ: 0.30, hipH: 0.68 }); P.bdNose = (t < 0.47 ? -9 : 9) * Math.max(0, up); P.twist = K.spinSign * 180 * (e(k) + e(n)); P.hipZ += (t < 0.47 ? 0.1 : -0.1) * up; P.chYaw += K.spinSign * 20 * up; P.pivY = 0; },
  'monster-walk': (P, K, t) => { const k = clamp(t / 0.47), n = clamp((t - 0.47) / 0.46), e = x => x * x * (3 - 2 * x), up = Math.sin(Math.PI * (t < 0.47 ? k : n)); set(P, { bfZ: -0.32, ffZ: 0.30, hipH: 0.66 }); P.bdNose = (t < 0.47 ? -9 : 9) * Math.max(0, up); P.twist = K.spinSign * 180 * (e(k) - e(n)); P.hipZ += (t < 0.47 ? 0.1 : -0.1) * up; P.chYaw += K.spinSign * (t < 0.47 ? 24 : -24) * up; P.pivY = 0; },
  'walk-the-dog': dog,
  toespin: (P, K, t) => { // the board spins on its wheels under the ball of one foot; the other steps off, pushes it round, steps on
    const k = smooth(0.18, 0.74, t), off = t > 0.10 && t < 0.80; set(P, { hipH: 0.76, hipZ: 0.02 }); P.bdYaw = K.spun = K.spinSign * 360 * k; P.ffOn = 0; P.bfOn = off ? 0 : 1;
    const c = smooth(0.02, 0.14, t) * (1 - smooth(0.80, 0.93, t)); set(P, { fpX: 0.052, fpY: 0.197 + 0.012 * c, fpZ: lerp(0.15, 0.0, c), fpYaw: lerp(-64, -50, c), fpDown: 14 * c });
    set(P, { bpX: 0.05 + 0.16 * c, bpY: 0.20 + 0.16 * c, bpZ: -0.26 - 0.10 * c, bpYaw: -86, bpDown: 18 * c }); P.hipZ += 0.05 * c; },
  // freestyle on other parts of the board
  casper: (P, K) => { casper(P, K); balancing(P, K, 'z'); },
  'rail-stand': (P, K) => { primo(P, K); balancing(P, K, 'x'); },
  pogo: (P, K, t) => { const h = Math.max(0, Math.sin(t * 9.5)); onTail(P, K, 89, { front: 'clamp', hop: 0.11 * h * smooth(0.3, 0.6, t) }); P.hipH -= 0.05 * (1 - h); P.bUp += 0.12 * h; balancing(P, K, 'x'); },
  '50-50-truckstand': (P, K) => { onTail(P, K, 74, { front: 'free' }); balancing(P, K, 'x'); },
  '50-50-saran-wrap': (P, K, t) => { const a = TAU * smooth(0.12, 0.78, t); onTail(P, K, 74, { front: [0.24 * Math.cos(a) - 0.10, 0.30 + 0.42 * Math.sin(a / 2), 0.20 - 0.42 * Math.sin(a / 2) ** 2], holdNose: t < 0.28 || t > 0.62 }); },
  'fan-flip': (P, K, t) => { onTail(P, K, 89, { front: t < 0.2 || t > 0.78 ? 'clamp' : 'free', roll: -360 * smooth(0.22, 0.72, t), holdNose: t < 0.24 || t > 0.72, hop: 0.16 * hopUp(t, 0.18, 0.76) }); P.hipH += 0.10 * hopUp(t, 0.18, 0.76); },
  coffin: (P, K) => lie(P, K),
  handstand: (P, K, t) => handstand(P, K, t, { legs: [{}, {}] }),
  'one-handed-handstand': (P, K, t) => handstand(P, K, t, { hands: t < 0.7 ? [0.10, -0.12] : [null, 0], legs: [{ out: 0.32, len: 0.76 }, { out: 0.32, len: 0.76 }] }),
  headstand: (P, K, t) => handstand(P, K, t, { hands: [0.19, -0.19], arms: 0.27, legs: [{}, {}] }),
  'handstand-wheelie': (P, K, t) => handstand(P, K, t, { nose: 12 * smooth(0.4, 0.9, t), legs: [{ z: 0.12 }, { z: -0.10 }] }),
  'handstand-flip': (P, K, t) => { if (t < 0.55) handstand(P, K, Math.min(t, 0.5) * 1.3, { legs: [{}, {}] }); else { if (K.M.key && !K.M.off) { K.M.slow = 0.6; K.M.over = true; K.cut = true; } K.M.off = K.time; const h = 1 - smooth(0.55, 0.80, t); P.bdRoll = -360 * smooth(0.55, 0.78, t); P.hipH += 0.30 * h; P.bdY += 0.06 * h; P.ffOn = P.bfOn = t > 0.80 ? 1 : 0; set(P, { fpY: 0.2 + 0.40 * h, bpY: 0.2 + 0.40 * h, fpZ: 0.17, bpZ: -0.24 }); } },
  'casper-360-flip': (P, K, t) => { if (t < 0.32) casper(P, K); else { flick(P, K, t, { roll: 0, shuv: K.def.move.shuv }, { start: 0.30, end: 0.74, height: 0.34 }); P.bdRoll += 180 * (1 - smooth(0.34, 0.70, t)); } },
  fingerflip: (P, K, t) => flick(P, K, t, K.def.move, { hand: true, height: 0.32 }),
  gingersnap: (P, K, t) => { set(P, t < 0.32 ? TOES(0.28) : {}); flick(P, K, t, K.def.move, { height: 0.36 }); P.bdNose -= 60 * hopUp(t, 0.30, 0.72); },
  'old-school-kickflip': (P, K, t) => flick(P, K, t, K.def.move, { height: 0.22, low: true }),
  'body-varial': (P, K, t) => flick(P, K, t, K.def.move, { height: 0.3 }),

  // lip stalls
  'rock-to-fakie': (P, K, t) => lipped(P, K, [0, 0.093, 0.03], 0, 2 - 11 * Math.sin(Math.min(1, t / 0.5) * Math.PI) * 0.9 + 4, { ...DECKLEAN, hipZ: -0.05 }, { w: 0.45, pull: 0.4 }),
  'rock-and-roll': (P, K, t) => { const k = K.turned(t, 0.32, 0.85); lipped(P, K, [0, 0.093, lerp(0.03, -0.15, smooth(0.25, 0.4, t))], 0, lerp(-7, 12, smooth(0.2, 0.42, t)) * (1 - smooth(0.7, 0.95, t)), { ...DECKLEAN, hipZ: -0.05 }, { turn: k, pull: 0.5 }); P.chYaw += Math.sign(K.lipSign) * 26 * smooth(0.12, 0.35, t) * (1 - smooth(0.7, 0.95, t)); },
  'axle-stall': (P, K) => { lipped(P, K, 'both-trucks', K.lipSign * 90, 0, { ...DECKLEAN, hipH: 0.64 }); balancing(P, K, 'x'); },
  'tail-stall': (P, K) => { lipped(P, K, [0, 0.120, -0.345], K.lipSign * 180, 5, { ...DECKLEAN, bfZ: -0.335, ffZ: 0.16, hipH: 0.66, chSide: 7 }, { w: 0.12, pull: 0.75 }); balancing(P, K, 'z'); },
  'nose-stall': (P, K) => { lipped(P, K, [0, 0.120, 0.345], 0, -5, { ...DECKLEAN, ffZ: 0.33, bfZ: -0.18, hipH: 0.66, chSide: -7 }, { w: 0.88, pull: 0.75 }); balancing(P, K, 'z'); },
  disaster: (P, K) => { lipped(P, K, [0, 0.093, -0.03], K.lipSign * 180, -9, { ...DECKLEAN, hipH: 0.56, chFwd: 34 }, { w: 0.45 }); },
  'blunt-to-fakie': (P, K) => { lipped(P, K, 'blunt', 0, 66, { hipH: 0.66, hipFwd: 26, chFwd: 30, bfZ: -0.32, ffZ: 0.12, hipZ: -0.08, chSide: -6 }, { w: 0.25, pull: 0.45 }); balancing(P, K, 'z'); },
  'noseblunt-stall': (P, K) => { lipped(P, K, 'noseblunt', K.lipSign * 180, -66, { hipH: 0.66, hipFwd: 26, chFwd: 32, ffZ: 0.32, bfZ: -0.12, hipZ: 0.08 }, { w: 0.75, pull: 0.45 }); balancing(P, K, 'z'); },
  'pivot-stall': (P, K) => { lipped(P, K, 'back-truck', K.lipSign * 112, 15, { ...DECKLEAN, bfZ: -0.32, hipH: 0.66, chSide: 4 }, { w: 0.15, pull: 0.8 }); balancing(P, K, 'z'); },
  'pivot-to-fakie': (P, K) => { lipped(P, K, 'back-truck', 0, 18, { ...DECKLEAN, bfZ: -0.32, hipH: 0.66, chSide: 4 }, { w: 0.15, pull: 0.8 }); balancing(P, K, 'z'); },
  'smith-stall': (P, K) => { lipped(P, K, 'back-truck', K.lipSign * 112, -15, { ...DECKLEAN, hipH: 0.60, ffZ: 0.21, hipSide: 4, bUp: 0.04 }, { w: 0.2, pull: 0.7 }); balancing(P, K, 'x'); },
  'feeble-stall': (P, K) => { lipped(P, K, 'back-truck', K.lipSign * 66, -13, { ...DECKLEAN, hipH: 0.61, ffZ: 0.21, bUp: 0.02 }, { w: 0.2, pull: 0.7 }); balancing(P, K, 'x'); },
  nosepick: (P, K) => { lipped(P, K, 'front-truck', 0, -24, { hipH: 0.52, hipFwd: 36, chFwd: 50, chYaw: -62, ffZ: 0.22, bfZ: -0.23, fUp: 0.12, fOut: 0.38 }, { w: 0.72, pull: 0.6 }); hold(K, 1, 'toe', 0); balancing(P, K, 'x'); },
  'sally-rock': (P, K, t) => { lipped(P, K, [0, 0.093, 0.05], K.lipSign * 40, 5 - 14 * Math.sin(Math.min(1, t / 0.6) * Math.PI), { ...DECKLEAN }, { pull: 0.4 }); },
  layback: (P, K, t) => { lipped(P, K, 'back-truck', K.lipSign * 90, 16, { hipH: 0.40, hipFwd: -4, chFwd: -18, chSide: 20, bfZ: -0.32, fUp: 0.12 }, { turn: K.lipSign * lerp(60, 130, smooth(0, 0.8, t)), w: 0.2 }); press(K, 1, [0.02, 0.0, -0.10]); K.post(C => { C.hand[1].free.p = v3.add(quat.rot(quat.y(P.twist * RAD), [0.42, 0, -0.55]), [0, 0.03, 0]); C.hand[1].free.p[1] = C.hand[1].free.p[2] > 0 ? 0.035 : -0.12; }); },
  'bertlemann-turn': (P, K, t) => { lipped(P, K, [0, 0, 0], 0, 0, { hipH: 0.32, hipFwd: 40, chFwd: 52, fUp: 0.04, bfHeel: 10 }, { turn: K.turned(t, 0.1, 0.8) }); K.post(C => { const h = C.hand[1], q = quat.y(P.twist * RAD); h.free.p = v3.add(quat.rot(q, [-0.50, 0, -0.05]), [0, 0.04, 0]); h.free.q = handTurn(quat.rot(q, [-1, 0, -0.3]), [0, -1, 0], false); h.turn = 1; h.plant = 1; }); },
  'crail-stall': (P, K) => { lipped(P, K, [0, 0.120, -0.345], K.lipSign * 180, 9, { hipH: 0.52, hipFwd: 38, chFwd: 62, chYaw: -40, bfZ: -0.335, ffZ: 0.14, fUp: 0.18, fOut: 0.36, fFwd: -0.06 }, { w: 0.25, pull: 0.6 }); hold(K, 1, 'nose', 0, { open: 0.6 }); balancing(P, K, 'z'); },

  // handplants
  invert: (P, K, t) => planted(P, K, t, { turn: K.plantTurn(t), edge: 'toe', where: 0 }),
  'frontside-invert': (P, K, t) => planted(P, K, t, { hand: 0, turn: K.plantTurn(t), edge: 'toe', where: 0 }),
  'andrecht-invert': (P, K, t) => planted(P, K, t, { turn: K.plantTurn(t), edge: 'heel', where: 0.2, tilt: 10, part: { hipFwd: -14, chFwd: -8, bdRoll: 60, bdX: 0.30, bdY: 0.26, hipH: 0.62, bal: 0.25, arm: 0.5 } }),
  eggplant: (P, K, t) => planted(P, K, t, { hand: 0, turn: K.plantTurn(t), edge: 'toe', where: -0.05, part: { chFwd: 70 } }),
  'one-foot-eggplant': (P, K, t) => { planted(P, K, t, { hand: 0, turn: K.plantTurn(t), edge: 'toe', where: -0.05, part: { chFwd: 70, ffOn: t < 0.35 ? 1 : 0, fpX: -0.06, fpY: 0.03, fpZ: 0.55, fpYaw: -50, fpDown: 36 } }); },
  'gymnast-plant': (P, K, t) => planted(P, K, t, { both: true, turn: K.plantTurn(t), part: { hipH: 0.80, hipFwd: 2, chFwd: 0, chYaw: -84, chSide: 0, ffZ: 0.14, bfZ: -0.18 } }),
  'layback-air': (P, K, t) => planted(P, K, t, { turn: K.lipSign * (90 + 20 * smooth(0, 1, t)), edge: 'toe', where: 0, tilt: 58, stand: 0, arm: [0.46, 0.02, -0.12], part: { hipH: 0.46, chFwd: 62, hipFwd: 40, arm: 0.5 } }),
  'tuck-knee-invert': (P, K, t) => planted(P, K, t, { turn: K.plantTurn(t), edge: 'toe', where: 0.05, part: { hipFwd: 40, chFwd: 64, bdRoll: 14, bdX: 0.03, bdY: 0.05, hipH: 0.54, ffKnee: -20, bfKnee: -26 } }),
  sadplant: (P, K, t) => planted(P, K, t, { turn: K.plantTurn(t), edge: 'toe', where: 0, part: { bdNose: -26, hipZ: -0.13, hipH: 0.55, ffKnee: 0 } }),
  'happy-plant': (P, K, t) => planted(P, K, t, { turn: K.plantTurn(t), edge: 'toe', where: 0.3, part: { bdNose: 26, hipZ: 0.10, hipH: 0.55, bfKnee: 0 } }),
  'smith-vert': (P, K, t) => planted(P, K, t, { turn: K.plantTurn(t) + 50, edge: 'toe', where: 0.1, part: { bdYaw: 30, bdNose: -14, hipZ: -0.06 } }),
  'one-foot-invert': (P, K, t) => planted(P, K, t, { turn: K.plantTurn(t), edge: 'toe', where: -0.1, part: { ffOn: t < 0.35 ? 1 : 0, fpX: -0.05, fpY: 0.0, fpZ: 0.52, fpYaw: -50, fpDown: 40 } }),
  'miller-flip': (P, K, t) => planted(P, K, t, { hand: 0, turn: K.plantTurn(t), edge: 'toe', where: 0, part: { chFwd: 68 } }),

  // one foot on the coping, board held in the air
  'frontside-footplant': (P, K, t) => copingFoot(P, K, t, 'toe', 0.1, {}),
  'indy-plant': (P, K, t) => copingFoot(P, K, t, 'toe', 0, {}),
  'texas-plant': (P, K, t) => copingFoot(P, K, t, 'tail', 0, { bdZ: 0.62, bdY: 0.40, bdNose: 14, hipFwd: 34, chFwd: 42 }),
};
const SAME = { 'fakie-manual': 'manual', 'anti-casper': 'casper', 'backside-g-turn': 'g-turn', 'double-fingerflip': 'fingerflip', 'varial-fingerflip': 'fingerflip', '360-fingerflip': 'fingerflip', 'frontside-rock-and-roll': 'rock-and-roll', 'ho-ho-plant': 'gymnast-plant', mcegg: 'eggplant', elguerial: 'invert', unit: 'invert', 'jolly-mambo': 'miller-flip', 'phillips-66': 'invert', 'fakie-rock': 'rock-to-fakie' };

function copingFoot(P, K, t, edge, where, part) {
  const u = smooth(0, 0.35, t);
  set(P, { hipH: 0.80, hipFwd: 22, chFwd: 34, chYaw: -62, chSide: 6, hipZ: 0.10, bdY: 0.34, bdZ: 0.26, bdNose: 8, bfOn: 0, ffZ: 0.12, fUp: 0.12, fOut: 0.42, ffKnee: 14, ...part });
  P.twist = K.lipSign * 100 * u; P.pivY = 0;
  hold(K, 1, edge, where);
  K.post(C => { const f = C.foot[1]; f.free.p = [-0.26 * Math.sin(Math.PI * clamp(t / 0.34)), 0.09, 0.0]; f.free.q = quat.y((P.twist - 80) * RAD); f.plant = 1; });
}
/** Turns the board about a point on its own line (z), so the wheels it stands on stay put. */
function swing(P, z) { const a = P.bdYaw * RAD; P.bdX += -Math.sin(a) * z; P.bdZ += z - Math.cos(a) * z; }

/** Walk the dog: the front shoe stays in the middle and turns the board half round, twice; the back shoe steps from end to end. */
function dog(P, K, t) {
  const n = 2, u = clamp(t / 0.92) * n, i = Math.min(n - 1, Math.floor(u)), k = smooth(0.12, 0.88, u - i) , a = K.spinSign * 180 * (i + k);
  set(P, { ffZ: 0, hipH: 0.72, hipZ: 0.02 });
  P.bdYaw = K.spun = a;
  P.bdNose = 7 * Math.sin(Math.PI * k) * (i % 2 ? -1 : 1);
  P.ffOn = 0; set(P, { fpX: 0.04, fpY: 0.197, fpZ: 0, fpYaw: -48 + 22 * Math.sin(Math.PI * k), fpDown: 4 });
  P.bfOn = 0; const s = Math.sin(Math.PI * k); set(P, { bpX: 0.06 + 0.10 * s, bpY: 0.215 + 0.13 * s, bpZ: -0.29, bpYaw: -86, bpDown: 10 * s });
  P.chYaw += 18 * K.spinSign * s; P.fFwd += 0.1 * s;
}
export const holdPose = def => { const id = def.move.pose || def.id; return HOLDS[id] ? id : SAME[id] || (HOLDS[def.id] ? def.id : SAME[def.id] || null); };

export function holding(P, K) {
  const S = K.S, def = S.hold?.def; mix(STAND, STAND, 1, P); if (!def) return;
  const t = S.hold.t ?? S.modeT, m = def.move, id = holdPose(def), spin = m.spin ?? -(m.body || 0) ?? 0;
  P.lkYaw = K.look;
  K.spinSign = (spin < 0 ? 1 : -1) * K.signY; // + turns left
  K.lipSign = (m.spin ?? 180) < 0 ? 1 : -1;
  K.turned = (x, a, b) => K.lipSign * Math.abs(m.spin || 180) * smooth(a, b, x);
  // In a handplant the body keeps turning slowly while it stands on the hand.
  K.plantTurn = x => K.lipSign * lerp(0, Math.min(150, Math.abs(m.spin || 90) * 0.55), smooth(0.1, S.hold.dur || 1.7, x));
  if (id) HOLDS[id](P, K, t); else if (S.mode === 'manual') HOLDS.manual(P, K, t); else toward(P, { hipH: 0.66 }, 1);
  nudge(P, { hipH: -0.07, chFwd: 5 }, smooth(0, 0.08, t) * (1 - smooth(0.12, 0.45, t)) * (S.mode === 'plant' ? 0 : 1));
}
