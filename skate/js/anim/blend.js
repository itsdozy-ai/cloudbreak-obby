// Smooth changes. Every place and turn the skeleton is solved from passes through here. When a movement
// changes, or a value jumps, the difference to where the body was going is kept as an offset with its own
// speed, and that offset dies away. Hips and hands also keep the speed of the whole man. So nothing snaps, and a swinging arm keeps swinging for a moment.
import { v3, quat, clamp } from '../core/math.js';
const { add, sub, mul, len } = v3, rot = quat.rot, qm = quat.mul;

// A far way to go starts gently: no harder than this (m/s2, rad/s2), however quick the change should be.
const PUSH = 95, SPIN = 260, gentle = (most, o) => Math.sqrt(most / Math.max(1e-4, len(o)));
class Place { // a point with an offset
  constructor() { this.raw = null; this.v = [0, 0, 0]; this.o = [0, 0, 0]; this.ov = [0, 0, 0]; this.fresh = false; this.w = 99; }
  /** kick: a change of the frame's own speed (v) and turning (w), which this point does not take part in. */
  step(p, dt, cut, limit, w, kick) {
    if (!this.raw) { this.raw = p.slice(); return p; }
    if (kick) this.ov = add(this.ov, add(kick.v, v3.cross(kick.w, add(p, this.o))));
    const guess = add(this.raw, mul(this.v, dt)), gap = sub(guess, p);
    if (cut || (!this.fresh && len(gap) > limit)) {
      fade(this.o, this.ov, Math.min(w, this.w), dt, 3);
      this.o = add(this.o, gap); this.w = gentle(PUSH, this.o); this.ov = add(this.ov, this.v);
      this.v = [0, 0, 0]; this.fresh = true; this.raw = p.slice(); return add(p, this.o);
    } else {
      let v = mul(sub(p, this.raw), 1 / dt); const l = len(v); if (l > 9) v = mul(v, 9 / l);
      if (this.fresh) { this.ov = sub(this.ov, v); this.fresh = false; }
      this.v = v;
    }
    this.raw = p.slice(); fade(this.o, this.ov, Math.min(w, this.w), dt, 3);
    return len(this.o) < 1e-6 ? p : add(p, this.o);
  }
  /** The frame it is measured in has jumped: r and m bring old places into the new one. */
  move(r, m) { if (!this.raw) return; this.raw = add(rot(r, this.raw), m); this.v = rot(r, this.v); this.o = rot(r, this.o); this.ov = rot(r, this.ov); }
  /** Starts again from a known place, so the value glides from there. */
  from(p, v = [0, 0, 0]) { if (this.raw) { this.o = sub(p, this.raw); this.ov = sub(v, this.v); this.w = gentle(PUSH, this.o); } }
}
class Turn { // a turn with an offset (an axis times an angle, put on after the turn itself)
  constructor() { this.raw = null; this.v = [0, 0, 0]; this.o = [0, 0, 0]; this.ov = [0, 0, 0]; this.fresh = false; this.w = 99; }
  step(q, dt, cut, limit, w, kick) {
    if (!this.raw) { this.raw = q.slice(); return q; }
    if (kick) this.ov = add(this.ov, kick.w);
    const guess = qm(quat.fromVec(mul(this.v, dt)), this.raw), gap = quat.toVec(qm(guess, quat.inv(q)));
    if (cut || (!this.fresh && len(gap) > limit)) {
      fade(this.o, this.ov, Math.min(w, this.w), dt, 3.1);
      this.o = quat.toVec(qm(qm(quat.fromVec(this.o), guess), quat.inv(q))); this.w = gentle(SPIN, this.o); this.ov = add(this.ov, this.v);
      this.v = [0, 0, 0]; this.fresh = true; this.raw = q.slice(); return quat.norm(qm(quat.fromVec(this.o), q));
    } else {
      let v = mul(quat.toVec(qm(q, quat.inv(this.raw))), 1 / dt); const l = len(v); if (l > 40) v = mul(v, 40 / l);
      if (this.fresh) { this.ov = sub(this.ov, v); this.fresh = false; }
      this.v = v;
    }
    this.raw = q.slice(); fade(this.o, this.ov, Math.min(w, this.w), dt, 3.1);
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

const ease = x => x <= 0 ? 0 : x >= 1 ? 1 : x * x * (3 - 2 * x);
const limb = () => ({ fp: new Place(), bp: new Place(), fq: new Turn(), hp: new Place(), hq: new Turn(), w: 0, on: false, at: null, aq: null, av: null, cq: null, nums: null, go: null });
export class Blend {
  constructor() { this.reset(); }
  reset() { this.whole = new Place(); this.wholeQ = new Turn(); this.hips = new Place(); this.hipsQ = new Turn(); this.chest = new Turn(); this.head = new Turn(); this.board = new Place(); this.boardQ = new Turn(); this.foot = [limb(), limb()]; this.hand = [limb(), limb()]; this.first = true; }
  /** r, m: how to bring last frame's places into this frame after it jumped (or null). kick: what the frame's speed and turning have just changed by. */
  step(C, dt, { cut = false, rate = 16, jump = null, kick = null }) {
    const a = 0.045 + 150 * dt * dt, b = 0.22 + 500 * dt * dt, w = rate;
    if (jump) {
      cut = true; const { r, m } = jump;
      this.whole.move(r, m); this.wholeQ.move(r); // the frame has jumped, he has not: turned back as one piece, then eased
    }
    C.whole.p = this.whole.step(C.whole.p, dt, cut, a, w); C.whole.q = this.wholeQ.step(C.whole.q, dt, cut, b, w);
    const h0 = C.hips.p, c0 = quat.inv(C.chest); C.hips.p = this.hips.step(C.hips.p, dt, cut, a, w, kick);
    // Head and hips are smoothed as seen from the chest, so a neck or a back is never asked to turn right round.
    const un = quat.inv(C.chest), face = qm(un, C.head), low = qm(un, C.hips.q);
    C.chest = this.chest.step(C.chest, dt, cut, b * 0.28, w, kick); C.head = qm(C.chest, this.head.step(face, dt, cut, b * 0.5, w * 0.8)); C.hips.q = qm(C.chest, this.hipsQ.step(low, dt, cut, b, w));
    C.board.p = this.board.step(C.board.p, dt, cut, a, w); C.board.q = this.boardQ.step(C.board.q, dt, cut, 0.4 + 900 * dt * dt, w);
    for (let i = 0; i < 2; i++) for (const [l, s, foot] of [[C.foot[i], this.foot[i], true], [C.hand[i], this.hand[i], false]]) {
      const lw = foot ? w * 1.2 : w * 0.85;
      // A free hand hangs from the body: it is smoothed as seen from the chest, so that it goes round him and not through him. One that presses on the ground is not.
      if (s.w <= 0) { s.hp.raw = null; s.hq.raw = null; s.hp.o = [0, 0, 0]; s.hp.ov = [0, 0, 0]; s.hp.v = [0, 0, 0]; s.hq.o = [0, 0, 0]; s.hq.ov = [0, 0, 0]; s.hq.v = [0, 0, 0]; }
      l.held.p = s.hp.step(l.held.p, dt, cut, a, lw); l.held.q = s.hq.step(l.held.q, dt, cut, b, lw);
      let go = dt * (l.quick || (foot ? 8 : 6.5)); const on = l.on > 0.5; let near, change = cut, turned = false;
      if (foot) { // A foot has one path for all it does: it goes for its place on the board or for its place in the air, and what it was doing dies away.
        if (on) { l.free.p = add(C.board.p, rot(C.board.q, l.held.p)); l.free.q = qm(C.board.q, l.held.q); }
        turned = on !== s.on && !this.first; if (on !== s.on) { change = true; s.on = on; }
        near = s.bp.step(rot(quat.inv(C.hips.q), sub(l.free.p, C.hips.p)), dt, change, a * 0.5, lw); // as seen from the hips, for when he was upside down (l.hang): the legs come round with them
      } else near = s.bp.step(rot(c0, sub(l.free.p, h0)), dt, cut, a * 0.5, lw);
      l.free.p = s.fp.step(l.free.p, dt, change, a, lw, foot ? null : kick); l.free.q = s.fq.step(l.free.q, dt, change, b, lw);
      if (!foot) { // A hand that lets go starts from where it held on, with the speed it had there.
        const at = s.at, q = s.aq; s.at = null;
        if (s.w > 0 && on && !(l.plant > 0)) { const k = ease(s.w); s.at = v3.lerp(l.free.p, add(C.board.p, rot(C.board.q, l.held.p)), k); s.aq = quat.slerp(l.free.q, qm(C.board.q, l.held.q), k); s.av = at ? mul(sub(s.at, at), 1 / dt) : [0, 0, 0]; }
        else if (!on && s.on && at) {
          const un = quat.inv(C.chest), p = add(at, mul(s.av, dt)), to = rot(un, sub(p, C.hips.p));
          s.fp.from(p, s.av); s.fq.from(q); s.bp.from(to, rot(un, s.av)); l.free.p = p; l.free.q = q; near = to; s.cq = qm(un, q);
        }
        if (!on && s.cq) { if (s.w > 0 && !(l.turn > 0)) l.free.q = qm(C.chest, s.cq); else s.cq = null; } // and turns no more than his arm does
        s.on = on;
      }
      if (turned && on) { // One that stood on the ground goes round the edge of the board, on the side its toes point to, not up through it.
        const back = quat.inv(C.board.q), at = rot(back, sub(l.free.p, C.board.p)), k = clamp((0.05 - at[1]) / 0.15);
        if (k > 0 && rot(C.board.q, [0, 1, 0])[1] > 0.15) {
          const out = at[0] + 0.2 * rot(back, rot(l.free.q, [0, 0, 1]))[0] < 0 ? -5.5 : 5.5, v = rot(C.board.q, [out * k, k, 0]);
          s.fp.ov = add(s.fp.ov, v); s.bp.ov = add(s.bp.ov, rot(quat.inv(C.hips.q), v));
        }
      }
      if (foot && on) go *= clamp(1.8 - len(s.fq.o), 0.1, 1); // a foot that has to turn over does that first
      if (this.first) s.w = l.on;
      s.w = clamp(l.on > s.w ? Math.min(l.on, s.w + go) : Math.max(l.on, s.w - go));
      l.grip = s.w; l.w = !on ? 0 : s.w; // lets go at once; grip: how much body and board still answer to it, less and less
      const N = foot ? ['knee', 'toe'] : ['elbow', 'twist', 'flex', 'curl', 'turn', 'plant'];
      if (!s.nums || this.first) { s.nums = N.map(n => l[n]); s.go = N.map(() => 0); }
      else { for (let n = 0; n < N.length; n++) { const g = N[n] === 'plant' ? 13 : 24, e = Math.exp(-g * dt), to = l[N[n]], x = s.nums[n] - to, u = s.go[n] + g * x; s.nums[n] = to + (x + u * dt) * e; s.go[n] = (s.go[n] - u * g * dt) * e; l[N[n]] = s.nums[n]; } }
      { const k = foot ? 1 - ease(clamp(l.hang)) : ease(clamp(l.plant)); if (k < 1) { const p = add(C.hips.p, rot(foot ? C.hips.q : C.chest, near)); l.free.p = k > 0 ? v3.lerp(p, l.free.p, k) : p; } }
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
