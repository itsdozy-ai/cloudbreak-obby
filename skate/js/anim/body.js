// From hips, chest, head, feet and hands to every joint: two-bone solving for legs and arms, a spine that
// shares its bend, collarbones that help the arms, heels that come up when a crouch gets deep.
import { v3, quat, clamp, smooth } from '../core/math.js';
import { B, OFFSET, LENGTH, ANKLE, SOLE } from '../core/rig.js';
import { DECK, deckTop, RAD } from './deck.js';

const { add, sub, mul, mad, dot, cross, norm, len } = v3, rot = quat.rot, qm = quat.mul;
const X = [1, 0, 0], Y = [0, 1, 0], Z = [0, 0, 1], DOWN = [0, -1, 0];
const side = i => i ? -1 : 1; // 0 left (+X), 1 right
const N = (l, i) => B[l + (i ? 'R' : 'L')];
const LEG = [0, 1].map(i => ({ top: N('thigh', i), mid: N('shin', i), end: N('foot', i), tip: N('toe', i) }));
const ARM = [0, 1].map(i => ({ clav: N('clav', i), top: N('arm', i), mid: N('fore', i), end: N('hand', i), tip: N('fingers', i), thumb: N('thumb', i) }));
const up = LENGTH[B.shinL], low = LENGTH[B.footL], LEGMAX = up + low, LEGMIN = 0.24;
const arm = LENGTH[B.foreL], fore = LENGTH[B.handL], ARMMAX = arm + fore;

// Rest frames of the limb bones: along the bone, and the hinge that bends it.
const restFrame = (d, bend) => { const h = norm(cross(d, bend)); return quat.inv(quat.basis(h, d, cross(h, d))); };
for (const L of LEG) { L.rt = restFrame(norm(OFFSET[L.mid]), Z); L.rm = restFrame(norm(OFFSET[L.end]), Z); }
for (const A of ARM) { A.rt = restFrame(norm(OFFSET[A.mid]), Z); A.rm = restFrame(norm(OFFSET[A.end]), Z); A.axis = norm(OFFSET[A.end]); }
const aim = (d, h, rest) => qm(quat.basis(h, d, cross(h, d)), rest); // h is one long and square to d

/** Eases a length into its limit instead of hitting it. */
const soft = (l, max) => { const s = max * 0.93; return l <= s ? l : s + (max * 0.997 - s) * (1 - Math.exp(-(l - s) / (max * 0.997 - s))); };

/** Bends a two-bone limb from a towards t. bend: which way the middle joint moves away. Writes mid, end, and both turns. */
const SWING = 60, HEAVE = 260; // how closely the middle joint follows (1/s), and how hard it may be swung (rad/s2)
function twoBone(out, a, t, l1, l2, bend, sgn, way, frame, dt) {
  let d = sub(t, a), l = len(d) || 1e-6; d = mul(d, 1 / l);
  const L = clamp(soft(l, l1 + l2), l1 > 0.35 ? LEGMIN : 0.155, l1 + l2);
  let b = sub(bend, mul(d, dot(bend, d))); b = norm(b);
  // A knee or an elbow never whips round: it swings about the limb with a weight of its own, and a swing of nearly half
  // a turn goes on the way it began. way: where it pointed last time, seen from the trunk, and how fast it was swinging.
  if (way.b) {
    const o = rot(frame, way.b), w = norm(sub(o, mul(d, dot(o, d))));
    if (dot(w, w) > 0.5) {
      const v = way.v || 0; let a = Math.atan2(dot(cross(w, b), d), dot(w, b)); if (Math.abs(a) > 2 && a * v < 0) a += a < 0 ? 2 * Math.PI : -2 * Math.PI;
      const g = Math.min(SWING, Math.sqrt(HEAVE / Math.max(1e-4, Math.abs(a)))), e = Math.exp(-g * dt), u = v - g * a, turn = clamp(a + (u * dt - a) * e, -11 * dt, 11 * dt);
      b = rot(quat.axis(d, turn), w); if (way.keep) way.v = turn / dt;
    }
  }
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
function clearDeck(f, board, inv, way, k, dt) {
  let push = 0, over = true; const n = rot(board.q, Y);
  if (n[1] > 0.35) for (const s of SOLES) {
    const c = rot(inv, sub(add(f.p, rot(f.q, s)), board.p)), d = deckTop(c[2]) - c[1];
    if (d > 0.02) over = false;
    if (d <= 0 || Math.abs(c[0]) > DECK.half + 0.01 || Math.abs(c[2]) > DECK.tip) continue;
    if (way.over && d < 0.16) push = Math.max(push, d); else if (d < 0.10) push = Math.max(push, d * (1 - smooth(0.06, 0.10, d)));
  } else over = false;
  way.over = over || (way.over && push > 0); // one that was above it stays above it
  const o = mul(way.out || [0, 0, 0], Math.exp(-14 * dt)), less = push - dot(o, n); // what is no longer needed dies away
  way.out = less > 0 && push > 0 ? mad(o, n, less) : o;
  f.p = add(f.p, v3.lerp(mul(n, push), way.out, k));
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
  // How freely the board hangs from him: wholly in the air, and upside down on one hand; not at all on its wheels. Never from one picture to the next.
  const lean = C.air ? 1 : clamp(3 * Math.max(C.hand[0].plant * ease(C.hand[1].grip), C.hand[1].plant * ease(C.hand[0].grip))), slack = C.loose === undefined ? lean : C.loose + clamp(lean - C.loose, -10 * dt, 10 * dt);
  C.loose = slack;
  const feet = C.foot.map(f => place(f, board)), hands = C.hand.map(h => place(h, board));
  const level = rot(board.q, Y)[1];
  C.hand.forEach((h, i) => { const k = (1 - ease(h.grip)) * (1 - (h.plant || 0)); if (k > 0) keepOff(hands[i], C, k); });
  let hp = C.hips.p.slice(), hq = C.hips.q, cq = C.chest;

  // Hips first, then moved just enough that both legs can reach and none is folded too far.
  const reachLegs = n => {
    for (let k = 0; k < n; k++) for (let i = 0; i < 2; i++) {
      const s = add(hp, rot(hq, OFFSET[LEG[i].top])), d = sub(feet[i].p, s), l = len(d) || 1e-6;
      const hold = C.foot[i].plant ? 1 : 0.55 + 0.45 * ease(C.foot[i].grip);
      if (l > LEGMAX * 0.985) hp = mad(hp, d, (l - LEGMAX * 0.985) / l * hold);
      else if (l < LEGMIN) hp = mad(hp, d, (l - LEGMIN) / l * hold);
    }
  };
  reachLegs(4);
  // Two hands that must not move, one pressing on the ground and one on the board: the board, and the feet with it, come to the hand.
  const shoulder = i => { const sq = quat.slerp(hq, cq, 0.5); return add(add(hp, rot(hq, OFFSET[B.spine])), add(rot(sq, OFFSET[B.chest]), rot(cq, add(OFFSET[ARM[i].clav], OFFSET[ARM[i].top])))); };
  const shift = m => { // the board goes there, with every foot and hand that is on it
    board.p = add(board.p, m); C.hand.forEach((h, n) => { if (h.grip > 0) hands[n].p = add(hands[n].p, mul(m, ease(h.grip))); }); C.foot.forEach((f, n) => { feet[n].p = add(feet[n].p, mul(m, ease(f.grip))); });
  };
  const fetch = (i, most, k) => { const d = sub(hands[i].p, shoulder(i)), l = len(d), over = (l - most) * k; if (over > 0) shift(mul(d, -over / l)); }; // so much nearer to a hand that cannot reach it
  for (let i = 0; i < 2; i++) if (C.hand[i].grip > 0 && C.hand[1 - i].plant > 0) fetch(i, ARMMAX * 0.96, ease(C.hand[i].grip) * C.hand[1 - i].plant);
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
  let S = spineAt(); const hp0 = hp, hq0 = hq, cq0 = cq;
  const bendTo = (one, two) => { // bends until these hands reach
    hp = hp0; hq = hq0; cq = cq0; S = spineAt();
    for (let k = 0; k < 8; k++) {
      let moved = false;
      for (let i = 0; i < 2; i++) {
        if (!(i ? two : one)) continue;
        const A = ARM[i], j = add(S.cp, rot(cq, add(OFFSET[A.clav], OFFSET[A.top]))), d = sub(hands[i].p, j), l = len(d), over = l - ARMMAX * 0.99;
        if (over <= 0) continue;
        if (over > 0.001) moved = true;
        const dir = mul(d, 1 / l), lever = sub(j, hp), ax = cross(lever, dir), al = len(ax);
        if (al > 1e-4) {
          const a = Math.min(0.35, 0.75 * over * al / (al * al + 0.02)), turn = quat.axis(mul(ax, 1 / al), a);
          cq = qm(turn, cq); hq = qm(quat.slerp([0, 0, 0, 1], turn, 0.45), hq);
        }
        hp = mad(hp, dir, over * 0.35);
      }
      if (!moved) break;
      reachLegs(2); S = spineAt();
    }
  };
  // How much each hand asks for that: one holding the board asks less while the other presses on something, for then the board comes to it.
  const asks = [0, 1].map(i => Math.max(ease(C.hand[i].grip) * (1 - (C.hand[1 - i].plant || 0)), C.hand[i].plant || 0)), most = Math.max(asks[0], asks[1]), least = Math.min(asks[0], asks[1]);
  if (most > 0) {
    const i = asks[0] >= asks[1] ? 0 : 1, share = least / most;
    // The hand that asks most by itself, then both: in between, a mix of the two bends, so nothing jumps when a hand takes hold or lets go.
    if (share < 1) bendTo(i === 0, i === 1); const hp1 = hp, hq1 = hq, cq1 = cq;
    if (share > 0) { bendTo(true, true); if (share < 1) { hp = v3.lerp(hp1, hp, share); hq = quat.slerp(hq1, hq, share); cq = quat.slerp(cq1, cq, share); } }
    if (most < 1) { hp = v3.lerp(hp0, hp, most); hq = quat.slerp(hq0, hq, most); cq = quat.slerp(cq0, cq, most); } // bends down as the hand goes there
    if (most < 1 || share > 0 && share < 1) reachLegs(2);
    if (slack > 0) {
      for (let n = 0; n < 2; n++) if (C.hand[n].grip > 0) fetch(n, ARMMAX * 0.99, ease(C.hand[n].grip) * slack);
      for (let n = 0; n < 4; n++) { // but no nearer to the hips than a leg can fold
        const k = n % 2, d = sub(feet[k].p, add(hp, rot(hq, OFFSET[LEG[k].top]))), l = len(d) || 1e-6; if (l < LEGMIN) shift(mul(d, (LEGMIN - l) / l * slack * ease(C.foot[k].grip)));
      }
    }
    S = spineAt();
  }

  P[B.hips] = hp; Q[B.hips] = hq; P[B.spine] = S.sp; Q[B.spine] = S.sq; P[B.chest] = S.cp; Q[B.chest] = cq;
  P[B.neck] = add(S.cp, rot(cq, OFFSET[B.neck]));
  // The neck takes part of the head's turn; a head cannot look straight backwards.
  let rel = quat.toVec(qm(quat.inv(cq), C.head)); const rl = len(rel); if (rl > 1.35) rel = mul(rel, 1.35 / rl);
  Q[B.neck] = qm(cq, quat.fromVec(mul(rel, 0.42))); Q[B.head] = qm(cq, quat.fromVec(rel));
  P[B.head] = add(P[B.neck], rot(Q[B.neck], OFFSET[B.head]));

  C.foot.forEach((f, i) => { if (f.w < 1) clearDeck(feet[i], board, inv, f.way, 1 - ease(f.w), dt); else { f.way.over = true; f.way.out = null; } });
  const off = [0, 0, 0]; let own = 0;
  for (let i = 0; i < 2; i++) {
    const L = LEG[i], f = C.foot[i], ft = feet[i], s = side(i);
    const a = add(hp, rot(hq, OFFSET[L.top])), hf = rot(hq, Z), hl = rot(hq, X);
    let fq = ft.q, fp = ft.p, toe = f.toe;
    for (let k = 0; k < 2; k++) {
      const ff = rot(fq, Z), o = f.knee * RAD, d = rot(quat.inv(hq), norm(sub(fp, a)));
      // Where the hips would point a knee: ahead when the leg hangs down, up when it is stretched out ahead.
      const kf = d[1] > 0.98 ? hf : rot(hq, rot(quat.between(DOWN, d), Z));
      const bend = [0, 1, 2].map(n => hf[n] * 0.55 + kf[n] * 0.2 + ff[n] * 0.65 + hl[n] * s * Math.tan(o));
      f.way.keep = k === 1; twoBone(T, a, fp, up, low, bend, 1, f.way, hq, dt);
      if (k) break;
      // Ankles only bend so far: past that the heel comes up and the toes bend.
      const shin = T.d2, dors = Math.asin(clamp(dot(mul(shin, -1), ff), -1, 1));
      const over = dors - 0.60; if (over < 0.01) continue;
      const lift = Math.min(0.7, over * 0.8), ball = add(fp, rot(fq, [0, -ANKLE, 0.115])), nq = qm(fq, quat.x(lift));
      fp = add(ball, rot(nq, [0, ANKLE, -0.115])); fq = nq; toe += lift / RAD;
    }
    P[L.top] = a; P[L.mid] = T.mid; P[L.end] = T.end;
    if (f.grip > 0) { const w = ease(f.grip); own += w; for (let n = 0; n < 3; n++) off[n] += (T.end[n] - fp[n]) * w; }
    Q[L.top] = aim(T.d1, T.h, L.rt); Q[L.mid] = aim(T.d2, T.h, L.rm); Q[L.end] = fq;
    P[L.tip] = add(T.end, rot(fq, OFFSET[L.tip])); Q[L.tip] = qm(fq, quat.x(-clamp(toe, -25, 60) * RAD));
  }

  // In the air nothing else holds the board: where the legs end, it goes.
  if (slack > 0 && own) { const m = mul(off, slack / Math.max(1, own)); board.p = add(board.p, m); C.hand.forEach((h, i) => { if (h.grip > 0) hands[i].p = add(hands[i].p, mul(m, ease(h.grip))); }); }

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
    twoBone(T, a, t.p, arm, fore, rot(cq, pole), -1, h.way, cq, dt);
    P[A.top] = a; P[A.mid] = T.mid; P[A.end] = T.end;
    Q[A.top] = aim(T.d1, T.h, A.rt);
    const fq = aim(T.d2, T.h, A.rm);
    // A hand with nothing to do follows the forearm, palm a little down, loosely bent.
    const loose = qm(fq, qm(quat.axis(A.axis, -s * h.twist * RAD), quat.z(-s * h.flex * RAD)));
    const w = Math.max(ease(h.grip), h.turn);
    let hdq = w <= 0 ? loose : w >= 1 ? t.q : quat.slerp(loose, t.q, w);
    // The forearm rolls half of the hand's turn; a wrist only bends so far.
    let r = qm(quat.inv(fq), hdq); if (r[3] < 0) r = [-r[0], -r[1], -r[2], -r[3]];
    let tw = nearTurn(2 * Math.atan2(r[0] * A.axis[0] + r[1] * A.axis[1] + r[2] * A.axis[2], r[3]), h.way.tw || 0), roll = clamp(tw, -1.9, 1.9), most = 14 * dt; // a wrist turns fast, but never all at once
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

