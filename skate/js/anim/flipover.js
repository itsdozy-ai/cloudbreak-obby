// Airs that go upside down: McTwist, rodeo, backflip. The frame only turns him about his own up;
// here the whole rider and board are also tipped over, about a line that stays still in the world while he spins.
import { v3, quat, smooth, clamp } from '../core/math.js';
import { RAD } from './deck.js';
import { over } from './figure.js';

/** p: 0..1 through the trick. */
export function tipOver(P, K, mv, p) {
  const S = K.S, M = K.M, k = clamp(p); if (!mv.invert || k <= 0 || k >= 1) { M.tip = null; return; }
  // The frame as it was when the trick began, so the line can be kept still.
  if (!M.tip) { const n = quat.rot(S.rot, [0, 1, 0]), h = [n[0], 0, n[2]], l = v3.len(h), z = quat.rot(S.rot, [0, 0, 1]); M.tip = { out: l > 0.35 ? v3.mul(h, 1 / l) : v3.norm([z[0], 0, z[2]]), flip: quat.rot(S.rot, [K.mx, 0, 0]) }; }
  const now = quat.rot(S.rot, [0, 1, 0]); let q;
  if (mv.flipAxis === 'backward') q = quat.axis(M.tip.flip, -2 * Math.PI * smooth(0, 1, k) * K.mx * K.mz);
  else { // over the ramp, head pointing down at the top of it, then back
    const o = M.tip.out, line = v3.norm(v3.cross([0, 1, 0], o)), up = Math.atan2(now[1], v3.dot(now, o)), bell = smooth(0.02, 0.46, k) * (1 - smooth(0.54, 0.98, k));
    q = quat.axis(line, (up + 58 * RAD) * bell);
  }
  // From the world into the frame, then into "regular rider, tail end".
  q = quat.mul(quat.inv(S.rot), quat.mul(q, S.rot));
  if (K.mx < 0) q = [q[0], -q[1], -q[2], q[3]]; if (K.mz < 0) q = [-q[0], -q[1], q[2], q[3]];
  const at = [0, 0.55, 0];
  K.post(C => over(C, q, at));
}
