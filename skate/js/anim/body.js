// From hips, chest, head, feet and hands to every joint: two-bone solving for legs and arms, a spine that
// shares its bend, collarbones that help the arms, heels that come up when a crouch gets deep.
import { v3, quat, clamp, smooth } from '../core/math.js';
import { B, OFFSET, LENGTH, ANKLE, SOLE } from '../core/rig.js';
import { DECK, deckTop, RAD } from './deck.js';

const { add, sub, mul, mad, dot, cross, norm, len } = v3, rot = quat.rot, qm = quat.mul;
const X = [1, 0, 0], Y = [0, 1, 0], Z = [0, 0, 1];
const side = i => i ? -1 : 1; // 0 left (+X), 1 right
const N = (l, i) => B[l + (i ? 'R' : 'L')];
const LEG = [0, 1].map(i => ({ top: N('thigh', i), mid: N('shin', i), end: N('foot', i), tip: N('toe', i) }));
const ARM = [0, 1].map(i => ({ clav: N('clav', i), top: N('arm', i), mid: N('fore', i), end: N('hand', i), tip: N('fingers', i), thumb: N('thumb', i) }));
const up = LENGTH[B.shinL], low = LENGTH[B.footL], LEGMAX = up + low, LEGMIN = 0.225;
const arm = LENGTH[B.foreL], fore = LENGTH[B.handL], ARMMAX = arm + fore;

// Rest frames of the limb bones: along the bone, and the hinge that bends it.
const restFrame = (d, bend) => { const h = norm(cross(d, bend)); return quat.inv(quat.basis(h, d, cross(h, d))); };
for (const L of LEG) { L.rt = restFrame(norm(OFFSET[L.mid]), Z); L.rm = restFrame(norm(OFFSET[L.end]), Z); }
for (const A of ARM) { A.rt = restFrame(norm(OFFSET[A.mid]), Z); A.rm = restFrame(norm(OFFSET[A.end]), Z); A.axis = norm(OFFSET[A.end]); }
const aim = (d, h, rest) => qm(quat.basis(h, d, cross(h, d)), rest); // h is one long and square to d

/** Eases a length into its limit instead of hitting it. */
const soft = (l, max) => { const s = max * 0.93; return l <= s ? l : s + (max * 0.997 - s) * (1 - Math.exp(-(l - s) / (max * 0.997 - s))); };

/** Bends a two-bone limb from a towards t. bend: which way the middle joint moves away. Writes mid, end, and both turns. */
function twoBone(out, a, t, l1, l2, bend, sgn, way, frame, most) {
  let d = sub(t, a), l = len(d) || 1e-6; d = mul(d, 1 / l);
  const L = clamp(soft(l, l1 + l2), l1 > 0.35 ? 0.24 : 0.155, l1 + l2);
  let b = sub(bend, mul(d, dot(bend, d))); b = norm(b);
  // A knee or an elbow never whips round: it turns about the limb only so fast. way: where it pointed last time, seen from the trunk.
  if (way.b) { const o = rot(frame, way.b), w = norm(sub(o, mul(d, dot(o, d)))), a = Math.atan2(dot(cross(w, b), d), dot(w, b)); if (dot(w, w) > 0.5 && Math.abs(a) > most) b = rot(quat.axis(d, Math.sign(a) * most), w); }
  if (way.keep) way.b = rot(quat.inv(frame), b);
  const c = clamp((l1 * l1 + L * L - l2 * l2) / (2 * l1 * L), -1, 1), s = Math.sqrt(1 - c * c);
  out.mid = add(a, add(mul(d, l1 * c), mul(b, l1 * s)));
  out.end = mad(a, d, L);
  out.h = norm(cross(d, mul(b, sgn)));
  out.d1 = mul(sub(out.mid, a), 1 / l1); out.d2 = mul(sub(out.end, out.mid), 1 / l2);
  out.bend = Math.acos(clamp(dot(out.d1, out.d2), -1, 1));
}
const T = { mid: null, end: null, h: null, d1: null, d2: null, bend: 0 };

/** The same turn, a whole turn more or less if that is closer to what it was. */
const nearTurn = (a, was) => a - Math.round((a - was) / (2 * Math.PI)) * 2 * Math.PI;
const ease = x => x <= 0 ? 0 : x >= 1 ? 1 : x * x * (3 - 2 * x);
/** Where a foot or hand really goes: free, held to the board, or on the way between. */
function place(l, board) {
  const w = ease(l.w);
  if (w <= 0) return { p: l.free.p.slice(), q: l.free.q.slice() };
  const p = add(board.p, rot(board.q, l.held.p)), q = qm(board.q, l.held.q);
  return w >= 1 ? { p, q } : { p: v3.lerp(l.free.p, p, w), q: quat.slerp(l.free.q, q, w) };
}

const SOLES = [[0, -ANKLE, SOLE.heel + 0.01], [0.035, -ANKLE, 0.10], [-0.035, -ANKLE, 0.10], [0, -ANKLE, SOLE.toe - 0.03]];
/** Lifts a foot that is not held out of the deck, so a shoe never goes through the board. */
function clearDeck(f, board, inv) {
  let push = 0;
  for (const s of SOLES) {
    const c = rot(inv, sub(add(f.p, rot(f.q, s)), board.p));
    if (Math.abs(c[0]) > DECK.half + 0.01 || Math.abs(c[2]) > DECK.tip) continue;
    const d = deckTop(c[2]) - c[1];
    if (d > 0 && d < 0.10) push = Math.max(push, d * (1 - smooth(0.06, 0.10, d)));
  }
  if (push) f.p = add(f.p, rot(board.q, [0, push, 0]));
}

/** Pushes a hand that holds nothing out of the trunk and the head. */
function keepOff(h, C, k) {
  const low = add(C.hips.p, rot(C.hips.q, [0, 0.08, 0])), high = add(low, add(rot(C.hips.q, [0, 0.12, 0]), rot(C.chest, [0, 0.26, 0]))), face = add(high, add(rot(C.chest, [0, 0.10, 0]), rot(C.head, [0, 0.12, 0.01])));
  const out = (at, r) => { const d = sub(h.p, at), l = len(d) || 1e-6; if (l < r) h.p = add(h.p, mul(d, (r - l) / l * k)); };
  const d = sub(high, low), t = clamp(dot(sub(h.p, low), d) / dot(d, d)); out(mad(low, d, t), 0.175); out(face, 0.165);
}

/** C: controls. pose: gets every joint, in the rider's frame. */
export function solve(C, pose, dt = 1 / 60) {
  const P = pose.p, Q = pose.q, board = C.board, inv = quat.inv(board.q);
  C.loose = C.air || !!(C.hand[0].plant + C.hand[1].plant > 0.5 && C.hand[0].w + C.hand[1].w > 0);
  const feet = C.foot.map(f => place(f, board)), hands = C.hand.map(h => place(h, board));
  const level = rot(board.q, Y)[1];
  C.foot.forEach((f, i) => { if (f.w < 1 && level > 0.35) clearDeck(feet[i], board, inv); });
  C.hand.forEach((h, i) => { const k = (1 - ease(h.w)) * (1 - (h.plant || 0)); if (k > 0) keepOff(hands[i], C, k); });
  let hp = C.hips.p.slice(), hq = C.hips.q, cq = C.chest;

  // Hips first, then moved just enough that both legs can reach and none is folded too far.
  const reachLegs = n => {
    for (let k = 0; k < n; k++) for (let i = 0; i < 2; i++) {
      const s = add(hp, rot(hq, OFFSET[LEG[i].top])), d = sub(feet[i].p, s), l = len(d) || 1e-6;
      const hold = C.foot[i].plant ? 1 : 0.55 + 0.45 * ease(C.foot[i].w);
      if (l > LEGMAX * 0.985) hp = mad(hp, d, (l - LEGMAX * 0.985) / l * hold);
      else if (l < LEGMIN) hp = mad(hp, d, (l - LEGMIN) / l * hold);
    }
  };
  reachLegs(4);
  // Two hands that must not move, one pressing on the ground and one on the board: the board, and the feet with it, come to the hand.
  for (let i = 0; i < 2; i++) if (C.hand[i].w > 0 && C.hand[1 - i].plant > 0.02) {
    const sq = quat.slerp(hq, cq, 0.5), j = add(add(hp, rot(hq, OFFSET[B.spine])), add(rot(sq, OFFSET[B.chest]), rot(cq, add(OFFSET[ARM[i].clav], OFFSET[ARM[i].top]))));
    const d = sub(hands[i].p, j), l = len(d), over = (l - ARMMAX * 0.96) * ease(C.hand[i].w) * C.hand[1 - i].plant;
    if (over > 0) { const m = mul(d, -over / l); board.p = add(board.p, m); hands[i].p = add(hands[i].p, m); C.foot.forEach((f, k) => { feet[k].p = add(feet[k].p, mul(m, ease(f.w))); }); }
  }
  // Deep crouches round the low back: a thigh only folds so far against the hips, then the hips roll back under him.
  let fold = 0;
  for (let i = 0; i < 2; i++) {
    const d = rot(quat.inv(hq), sub(feet[i].p, add(hp, rot(hq, OFFSET[LEG[i].top])))), l = Math.max(LEGMIN, len(d));
    const knee = Math.acos(clamp((up * up + l * l - low * low) / (2 * up * l), -1, 1)), a = Math.atan2(d[2], -d[1]) + knee; fold = Math.max(fold, a < 2.95 ? a - 2.15 : (3.75 - a)); // past there the leg has gone round behind him
  }
  if (fold > 0) { const q = quat.x(-Math.min(0.75, fold * 0.8)); hq = qm(hq, q); reachLegs(2); }

  // A hand that has to hold something bends the body towards it.
  const spineAt = () => {
    const sq = quat.slerp(hq, cq, 0.5), sp = add(hp, rot(hq, OFFSET[B.spine])), cp = add(sp, rot(sq, OFFSET[B.chest]));
    return { sq, sp, cp };
  };
  let S = spineAt(), need = 0; const hp0 = hp, hq0 = hq, cq0 = cq;
  const holds = [0, 1].map(i => { const w = Math.max(ease(C.hand[i].w), C.hand[i].plant || 0); need = Math.max(need, w > 0.02 ? w : 0); return w > 0.02 ? 1 : 0; });
  for (let k = 0; k < 8 && need; k++) {
    let moved = false;
    for (let i = 0; i < 2; i++) {
      if (!holds[i]) continue;
      const A = ARM[i], j = add(S.cp, rot(cq, add(OFFSET[A.clav], OFFSET[A.top]))), d = sub(hands[i].p, j), l = len(d), over = l - ARMMAX * 0.99;
      if (over <= 0.001) continue;
      moved = true;
      const dir = mul(d, 1 / l), lever = sub(j, hp), ax = cross(lever, dir), al = len(ax);
      if (al > 0.02) {
        const a = Math.min(0.35, 0.75 * over * al / (al * al + 0.02)), turn = quat.axis(mul(ax, 1 / al), a);
        cq = qm(turn, cq); hq = qm(quat.slerp([0, 0, 0, 1], turn, 0.45), hq);
      }
      hp = mad(hp, dir, over * 0.35);
    }
    if (!moved) break;
    reachLegs(2); S = spineAt();
  }
  if (need > 0 && need < 1) { hp = v3.lerp(hp0, hp, need); hq = quat.slerp(hq0, hq, need); cq = quat.slerp(cq0, cq, need); reachLegs(2); S = spineAt(); } // bends down as the hand goes there

  P[B.hips] = hp; Q[B.hips] = hq; P[B.spine] = S.sp; Q[B.spine] = S.sq; P[B.chest] = S.cp; Q[B.chest] = cq;
  P[B.neck] = add(S.cp, rot(cq, OFFSET[B.neck]));
  // The neck takes part of the head's turn; a head cannot look straight backwards.
  let rel = quat.toVec(qm(quat.inv(cq), C.head)); const rl = len(rel); if (rl > 1.35) rel = mul(rel, 1.35 / rl);
  Q[B.neck] = qm(cq, quat.fromVec(mul(rel, 0.42))); Q[B.head] = qm(cq, quat.fromVec(rel));
  P[B.head] = add(P[B.neck], rot(Q[B.neck], OFFSET[B.head]));

  const off = [0, 0, 0]; let own = 0;
  for (let i = 0; i < 2; i++) {
    const L = LEG[i], f = C.foot[i], ft = feet[i], s = side(i);
    const a = add(hp, rot(hq, OFFSET[L.top])), hf = rot(hq, Z), hl = rot(hq, X);
    let fq = ft.q, fp = ft.p, toe = f.toe;
    for (let k = 0; k < 2; k++) {
      const ff = rot(fq, Z), o = f.knee * RAD;
      const bend = [0, 1, 2].map(n => hf[n] * 0.55 + ff[n] * 0.65 + hl[n] * s * Math.tan(o));
      f.way.keep = k === 1; twoBone(T, a, fp, up, low, bend, 1, f.way, hq, 11 * dt);
      if (k) break;
      // Ankles only bend so far: past that the heel comes up and the toes bend.
      const shin = T.d2, dors = Math.asin(clamp(dot(mul(shin, -1), ff), -1, 1));
      const over = dors - 0.60; if (over < 0.01) continue;
      const lift = Math.min(0.7, over * 0.8), ball = add(fp, rot(fq, [0, -ANKLE, 0.115])), nq = qm(fq, quat.x(lift));
      fp = add(ball, rot(nq, [0, ANKLE, -0.115])); fq = nq; toe += lift / RAD;
    }
    P[L.top] = a; P[L.mid] = T.mid; P[L.end] = T.end;
    if (f.w > 0) { const w = ease(f.w); own += w; for (let n = 0; n < 3; n++) off[n] += (T.end[n] - fp[n]) * w; }
    Q[L.top] = aim(T.d1, T.h, L.rt); Q[L.mid] = aim(T.d2, T.h, L.rm); Q[L.end] = fq;
    P[L.tip] = add(T.end, rot(fq, OFFSET[L.tip])); Q[L.tip] = qm(fq, quat.x(-clamp(toe, -25, 60) * RAD));
  }

  // In the air nothing else holds the board: where the legs end, it goes.
  if (C.loose && own) { const m = mul(off, 1 / Math.max(1, own)); board.p = add(board.p, m); C.hand.forEach((h, i) => { if (h.w > 0) hands[i].p = add(hands[i].p, mul(m, ease(h.w))); }); }

  for (let i = 0; i < 2; i++) {
    const A = ARM[i], h = C.hand[i], t = hands[i], s = side(i);
    // The collarbone turns a part of the way to where the arm is going.
    const c0 = add(S.cp, rot(cq, OFFSET[A.clav])), out0 = norm(OFFSET[A.top]);
    const want = rot(quat.inv(cq), norm(sub(t.p, c0)));
    let sw = quat.toVec(quat.between(out0, norm(v3.lerp(out0, want, 0.5)))); const sl = len(sw);
    sw = mul(sw, sl > 1e-6 ? Math.min(0.42, sl * 0.55) / sl : 0);
    sw[0] = 0; if (want[1] < 0) sw[2] *= 0.35; // shoulders hardly drop below level
    const kq = qm(cq, quat.fromVec(sw));
    P[A.clav] = c0; Q[A.clav] = kq;
    const a = add(c0, rot(kq, OFFSET[A.top])), d = rot(quat.inv(cq), norm(sub(t.p, a)));
    // Elbows point back and down, and turn outwards when the hand is behind, across or overhead.
    const back = Math.max(0, -d[2]), high = Math.max(0, d[1]), over = Math.max(0, -d[0] * s), e = h.elbow;
    const pole = [s * (0.45 + 0.9 * back + 0.8 * high + 0.5 * over + 0.9 * e), -0.55 + 0.35 * back + 0.35 * high + 0.6 * e + 0.2 * over, -0.75 + 1.05 * back + 0.35 * high];
    twoBone(T, a, t.p, arm, fore, rot(cq, pole), -1, h.way, cq, 11 * dt);
    P[A.top] = a; P[A.mid] = T.mid; P[A.end] = T.end;
    Q[A.top] = aim(T.d1, T.h, A.rt);
    const fq = aim(T.d2, T.h, A.rm);
    // A hand with nothing to do follows the forearm, palm a little down, loosely bent.
    const loose = qm(fq, qm(quat.axis(A.axis, -s * h.twist * RAD), quat.z(-s * h.flex * RAD)));
    const w = Math.max(ease(h.w), h.turn);
    let hdq = w <= 0 ? loose : w >= 1 ? t.q : quat.slerp(loose, t.q, w);
    // The forearm rolls half of the hand's turn; a wrist only bends so far.
    let r = qm(quat.inv(fq), hdq); if (r[3] < 0) r = [-r[0], -r[1], -r[2], -r[3]];
    let tw = nearTurn(2 * Math.atan2(r[0] * A.axis[0] + r[1] * A.axis[1] + r[2] * A.axis[2], r[3]), h.way.tw || 0), roll = clamp(tw, -1.9, 1.9), most = 17 * dt; // a wrist turns fast, but never all at once
    if (h.way.roll !== undefined) roll = h.way.roll + clamp(roll - h.way.roll, -most, most); h.way.roll = roll;
    h.way.tw = clamp(tw, -3.6, 3.6);
    Q[A.mid] = qm(fq, quat.axis(A.axis, roll * 0.5));
    let bend = quat.toVec(qm(quat.axis(A.axis, -tw), r)); const bl = len(bend);
    if (bl > 1.25) bend = mul(bend, 1.25 / bl);
    if (h.way.bend) { let d = sub(bend, h.way.bend); const l = len(d); if (l > most) bend = add(h.way.bend, mul(d, most / l)); } h.way.bend = bend;
    hdq = qm(fq, qm(quat.axis(A.axis, roll), quat.fromVec(bend)));
    Q[A.end] = hdq;
    P[A.tip] = add(T.end, rot(hdq, OFFSET[A.tip])); Q[A.tip] = qm(hdq, quat.z(-s * h.curl * RAD));
    P[A.thumb] = add(T.end, rot(hdq, OFFSET[A.thumb]));
    Q[A.thumb] = qm(hdq, quat.axis(A.axis, s * Math.min(35, h.curl * 0.5) * RAD));
  }
  pose.board.p = board.p.slice(); pose.board.q = board.q.slice();
  return pose;
}

