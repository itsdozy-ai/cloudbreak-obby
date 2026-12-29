// Smooth changes. Every place and turn the skeleton is solved from passes through here. When a movement
// changes, or a value jumps, the difference to where the body was going is kept as an offset with its own
// speed, and that offset dies away. So nothing snaps, and a swinging arm keeps swinging for a moment.
import { v3, quat, clamp } from '../core/math.js';
const { add, sub, mul, len } = v3, rot = quat.rot, qm = quat.mul;

class Place { // a point with an offset
  constructor() { this.raw = null; this.v = [0, 0, 0]; this.o = [0, 0, 0]; this.ov = [0, 0, 0]; this.fresh = false; }
  step(p, dt, cut, limit, w, kick) {
    if (!this.raw) { this.raw = p.slice(); return p; }
    const guess = add(this.raw, mul(this.v, dt)), gap = sub(guess, p);
    if (cut || (!this.fresh && len(gap) > limit)) {
      fade(this.o, this.ov, w, dt, 3);
      this.o = add(this.o, gap); this.ov = add(this.ov, kick ? add(this.v, kick) : this.v);
      this.v = [0, 0, 0]; this.fresh = true; this.raw = p.slice(); return add(p, this.o);
    } else {
      let v = mul(sub(p, this.raw), 1 / dt); const l = len(v); if (l > 9) v = mul(v, 9 / l);
      if (this.fresh) { this.ov = sub(this.ov, v); this.fresh = false; }
      this.v = v;
    }
    this.raw = p.slice(); fade(this.o, this.ov, w, dt, 3);
    return add(p, this.o);
  }
  /** The frame it is measured in has jumped: r and m bring old places into the new one. */
  move(r, m) { if (!this.raw) return; this.raw = add(rot(r, this.raw), m); this.v = rot(r, this.v); this.o = rot(r, this.o); this.ov = rot(r, this.ov); }
  /** Starts again from a known place, so the value glides from there. */
  from(p, v = [0, 0, 0]) { if (this.raw) { this.o = sub(p, this.raw); this.ov = v.slice(); } }
}
class Turn { // a turn with an offset (an axis times an angle, put on after the turn itself)
  constructor() { this.raw = null; this.v = [0, 0, 0]; this.o = [0, 0, 0]; this.ov = [0, 0, 0]; this.fresh = false; }
  step(q, dt, cut, limit, w) {
    if (!this.raw) { this.raw = q.slice(); return q; }
    const guess = qm(quat.fromVec(mul(this.v, dt)), this.raw), gap = quat.toVec(qm(guess, quat.inv(q)));
    if (cut || (!this.fresh && len(gap) > limit)) {
      fade(this.o, this.ov, w, dt, 3.1);
      this.o = quat.toVec(qm(qm(quat.fromVec(this.o), guess), quat.inv(q))); this.ov = add(this.ov, this.v);
      this.v = [0, 0, 0]; this.fresh = true; this.raw = q.slice(); return quat.norm(qm(quat.fromVec(this.o), q));
    } else {
      let v = mul(quat.toVec(qm(q, quat.inv(this.raw))), 1 / dt); const l = len(v); if (l > 40) v = mul(v, 40 / l);
      if (this.fresh) { this.ov = sub(this.ov, v); this.fresh = false; }
      this.v = v;
    }
    this.raw = q.slice(); fade(this.o, this.ov, w, dt, 3.1);
    return len(this.o) < 1e-5 ? q : quat.norm(qm(quat.fromVec(this.o), q));
  }
  move(r) { if (!this.raw) return; this.raw = qm(r, this.raw); this.v = rot(r, this.v); this.o = rot(r, this.o); this.ov = rot(r, this.ov); }
  from(q) { if (this.raw) { this.o = quat.toVec(qm(q, quat.inv(this.raw))); this.ov = [0, 0, 0]; } }
}
/** A critically damped fall to zero: exact at any frame rate. */
function fade(o, v, w, dt, max) {
  const e = Math.exp(-w * dt);
  for (let i = 0; i < 3; i++) { const j = v[i] + w * o[i]; o[i] = (o[i] + j * dt) * e; v[i] = (v[i] - j * w * dt) * e; }
  const l = Math.hypot(o[0], o[1], o[2]); if (l > max) for (let i = 0; i < 3; i++) o[i] *= max / l;
}

const limb = () => ({ fp: new Place(), fq: new Turn(), hp: new Place(), hq: new Turn(), w: 0, nums: null });
export class Blend {
  constructor() { this.reset(); }
  reset() { this.whole = new Place(); this.wholeQ = new Turn(); this.hips = new Place(); this.hipsQ = new Turn(); this.chest = new Turn(); this.head = new Turn(); this.board = new Place(); this.boardQ = new Turn(); this.foot = [limb(), limb()]; this.hand = [limb(), limb()]; this.first = true; }
  /** r, m: how to bring last frame's places into this frame after it jumped (or null). kick: the jump in the frame's speed. */
  step(C, dt, { cut = false, rate = 16, jump = null, kick = null }) {
    const a = 0.045 + 150 * dt * dt, b = 0.22 + 500 * dt * dt, w = rate;
    if (jump) {
      cut = true; const { r, m } = jump;
      this.whole.move(r, m); this.wholeQ.move(r); // the frame has jumped, he has not: turned back as one piece, then eased
    }
    C.whole.p = this.whole.step(C.whole.p, dt, cut, a, w); C.whole.q = this.wholeQ.step(C.whole.q, dt, cut, b, w);
    C.hips.p = this.hips.step(C.hips.p, dt, cut, a, w, kick);
    // Head and hips are smoothed as seen from the chest, so a neck or a back is never asked to turn right round.
    const un = quat.inv(C.chest), face = qm(un, C.head), low = qm(un, C.hips.q);
    C.chest = this.chest.step(C.chest, dt, cut, b, w); C.head = qm(C.chest, this.head.step(face, dt, cut, b, w * 0.8)); C.hips.q = qm(C.chest, this.hipsQ.step(low, dt, cut, b, w));
    C.board.p = this.board.step(C.board.p, dt, cut, a, w); C.board.q = this.boardQ.step(C.board.q, dt, cut, 0.4 + 900 * dt * dt, w);
    for (let i = 0; i < 2; i++) for (const [l, s, foot] of [[C.foot[i], this.foot[i], true], [C.hand[i], this.hand[i], false]]) {
      const lw = foot ? w * 1.2 : w * 0.85;
      l.free.p = s.fp.step(l.free.p, dt, cut, a, lw); l.free.q = s.fq.step(l.free.q, dt, cut, b, lw);
      if (s.w <= 0) { s.hp.raw = null; s.hq.raw = null; s.hp.o = [0, 0, 0]; s.hp.ov = [0, 0, 0]; s.hp.v = [0, 0, 0]; s.hq.o = [0, 0, 0]; s.hq.ov = [0, 0, 0]; s.hq.v = [0, 0, 0]; }
      l.held.p = s.hp.step(l.held.p, dt, cut, a, lw); l.held.q = s.hq.step(l.held.q, dt, cut, b, lw);
      const go = dt * (l.quick || (foot ? 11 : 6.5));
      if (this.first) s.w = l.on;
      s.w = clamp(l.on > s.w ? Math.min(l.on, s.w + go) : Math.max(l.on, s.w - go));
      l.w = s.w;
      const N = foot ? ['knee', 'toe'] : ['elbow', 'twist', 'flex', 'curl', 'turn', 'plant'];
      if (!s.nums || this.first) s.nums = N.map(n => l[n]);
      else { const k = 1 - Math.exp(-14 * dt); for (let n = 0; n < N.length; n++) l[N[n]] = s.nums[n] += (l[N[n]] - s.nums[n]) * k; }
    }
    this.first = false; this.turned = C.whole;
    // Everything into the rider's frame.
    const q = C.whole.q, p = C.whole.p; if (Math.abs(q[3]) > 0.9999999 && len(p) < 1e-6) return;
    for (const s of [C.hips, C.board, C.foot[0].free, C.foot[1].free, C.hand[0].free, C.hand[1].free]) { s.p = add(rot(q, s.p), p); s.q = qm(q, s.q); }
    C.chest = qm(q, C.chest); C.head = qm(q, C.head);
  }
  /** A foot let go from a spot on the ground glides on from there. */
  letGo(i, p, v, q) { const s = this.foot[i], b = quat.inv(this.turned.q); s.fp.from(rot(b, sub(p, this.turned.p)), rot(b, v)); s.fq.from(qm(b, q)); }
}
