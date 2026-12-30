// A small physics solver for a handful of stiff bodies joined together: the falling skater
// (17 bodies) and the loose skateboard (1 body).
//
// How it works ("position based"): time is cut into small slices. In each slice every body first
// moves freely, then we push bodies until the joints meet, no joint is bent too far and nothing
// is inside the ground. Whatever a body has moved in the slice is its new speed. Energy can only
// be lost this way, never made, so it stays calm even in very hard crashes.
//
// Numbers live in flat arrays (3 or 4 per body). The little helpers answer with [x, y, z], which is
// always taken apart at once: the Luau version hands the three numbers over without making a list.
// It also writes helpers marked @inline out in place. All this runs hundreds of times in one picture.

/** Turns the vector v by the turn (x, y, z, w). @inline */
function spun(x, y, z, w, vx, vy, vz) {
  const a = 2 * (y * vz - z * vy), b = 2 * (z * vx - x * vz), c = 2 * (x * vy - y * vx);
  return [vx + w * a + y * c - z * b, vy + w * b + z * a - x * c, vz + w * c + x * b - y * a];
}
/** The same by turn number i in Q. @inline */
function rot(Q, i, vx, vy, vz) { const k = i * 4; return spun(Q[k], Q[k + 1], Q[k + 2], Q[k + 3], vx, vy, vz); }
/** The same, turned back. @inline */
function unrot(Q, i, vx, vy, vz) { const k = i * 4; return spun(-Q[k], -Q[k + 1], -Q[k + 2], Q[k + 3], vx, vy, vz); }
/** Adds a small turn (world axis times angle) to turn number i, which is (qx, qy, qz, qw) now. @inline */
function addTurn(Q, i, qx, qy, qz, qw, x, y, z) {
  x *= 0.5; y *= 0.5; z *= 0.5;
  const nx = qx + x * qw + y * qz - z * qy, ny = qy - x * qz + y * qw + z * qx;
  const nz = qz + x * qy - y * qx + z * qw, nw = qw - x * qx - y * qy - z * qz;
  const l = 1 / Math.sqrt(nx * nx + ny * ny + nz * nz + nw * nw), k = i * 4;
  Q[k] = nx * l; Q[k + 1] = ny * l; Q[k + 2] = nz * l; Q[k + 3] = nw * l;
}

const PLANES = 4;        // most surfaces one ball remembers at once
const MAX_V = 45, MAX_W = 45; // nothing in a skatepark is quicker (m/s, rad/s)

/**
 * bodies: [{mass, axis:[x,y,z], along, across, reach}] - a body is as heavy to turn as a stick:
 *   `along` its axis and `across` it (kg m2). reach: how far its balls stick out from the middle.
 * balls: [{body, at:[x,y,z] from the body's middle, r, grip, axle?:[x,y,z]}] - what touches the park.
 *   A ball with an axle is a wheel: it rolls freely in one direction.
 */
export function createSolver({ world, bodies, balls, joints = [], pairs = [], bounce = 0 }) {
  const n = bodies.length, m = balls.length, nj = joints.length, np = pairs.length;
  const F = k => new Float64Array(k);
  const X = F(n * 3), Q = F(n * 4), V = F(n * 3), W = F(n * 3); // where, how turned, speed, spin
  const X0 = F(n * 3), Q0 = F(n * 4);                          // the same at the start of the slice
  const iM = F(n), iA = F(n), iB = F(n), AX = F(n * 3), REACH = F(n);
  bodies.forEach((b, i) => { iM[i] = 1 / b.mass; iB[i] = 1 / b.across; iA[i] = 1 / b.along - 1 / b.across; AX.set(b.axis, i * 3); REACH[i] = b.reach; Q[i * 4 + 3] = 1; });

  const bBody = new Int32Array(m), bAt = F(m * 3), bR = F(m), bGrip = F(m), bAxle = F(m * 3), bWheel = new Uint8Array(m);
  balls.forEach((b, i) => { bBody[i] = b.body; bAt.set(b.at, i * 3); bR[i] = b.r; bGrip[i] = b.grip; if (b.axle) { bWheel[i] = 1; bAxle.set(b.axle, i * 3); } });
  const moved = F(n), askMoved = F(m);     // how far the balls of a body can have gone in all; the same when we last asked
  const askAt = F(m * 3), askR = F(m).fill(-1); // where and how wide we last asked the world around a ball
  const pn = F(m * PLANES * 3), pd = F(m * PLANES), pc = new Int32Array(m), pm = new Array(m * PLANES).fill(null); // surfaces found
  const farAt = F(n * 3), farR = F(n).fill(-1), near = new Uint8Array(n); // whole-body version of the same
  const corner = bodies.map(() => world.corner());           // and the part of the park found then
  const press = F(m), touchT = F(m).fill(-9), hitV = F(m * PLANES), hitOn = new Uint8Array(m * PLANES);
  const resN = F(m * 3), resD = F(m), resOn = new Uint8Array(m); // "wrong side" rescue planes
  const hits = []; const ask = [0, 0, 0], dir = [0, 0, 0];

  const anchors = F(nj * 3);
  const S = {
    X, Q, V, W, n, m, balls, time: 0,
    grip: bGrip,          // may be changed while running (knee pads)
    press,                // how hard each ball was pressed last slice (kg m/s)
    hit: { v: 0, ball: -1, p: [0, 0, 0], mat: null }, // the hardest new touch since clearHit()
    hard: 0,              // the hardest knock lately, fading
    scrape: 0,            // speed of the quickest sliding touch in the last slice
    touching: 0,          // balls touching in the last slice
    joints, pairs, anchors, // where each joint sits on its parent (may move slowly)
    widen: 0,             // 1..0: how far limits are still opened up to fit the pose we started from
  };
  // Joints in flat arrays.
  const jP = new Int32Array(nj), jC = new Int32Array(nj), jOut = F(nj * 3), jc = F(nj * 3), ju = F(nj * 3), jw = F(nj * 3);
  const jt = F(nj * 3), jr = F(nj * 4), jLim = F(nj * 6), jBox = new Uint8Array(nj), jExtra = F(nj * 6);
  joints.forEach((j, i) => {
    jP[i] = j.parent; jC[i] = j.child; anchors.set(j.anchor, i * 3); jOut.set(j.out, i * 3); jc.set(j.centre, i * 3); ju.set(j.u, i * 3); jw.set(j.w, i * 3);
    jt.set(j.axis, i * 3); jr.set(j.ref, i * 4); jLim.set(j.lim, i * 6); jBox[i] = j.box ? 1 : 0;
  });
  // Pairs of capsules that must not pass through each other.
  const pa = new Int32Array(np), pb = new Int32Array(np), pSeg = F(np * 12), pR = F(np), pBound = F(np);
  pairs.forEach((p, i) => {
    pa[i] = p.a.body; pb[i] = p.b.body; pSeg.set([...p.a.from, ...p.a.to, ...p.b.from, ...p.b.to], i * 12); pR[i] = p.a.r + p.b.r;
    const far = c => Math.max(Math.hypot(...c.from), Math.hypot(...c.to)); pBound[i] = (far(p.a) + far(p.b) + pR[i]) ** 2;
  });

  // The helpers below want to know how body i is turned (qx, qy, qz, qw) and which way its long axis points
  // in the world (a, b, c), so that this is worked out once for each place a body is in.
  /** @inline */
  const axisOf = i => { const k = i * 3; return rot(Q, i, AX[k], AX[k + 1], AX[k + 2]); };
  /** Inverse inertia of body i times a vector. @inline */
  function inertia(i, a, b, c, x, y, z) {
    const d = iA[i] * (a * x + b * y + c * z), k = iB[i];
    return [x * k + a * d, y * k + b * d, z * k + c * d];
  }
  /** How easily point r of body i gives way in direction d. @inline */
  function give(i, a, b, c, rx, ry, rz, dx, dy, dz) {
    const x = ry * dz - rz * dy, y = rz * dx - rx * dz, z = rx * dy - ry * dx, d = iA[i] * (a * x + b * y + c * z), k = iB[i];
    return iM[i] + x * (x * k + a * d) + y * (y * k + b * d) + z * (z * k + c * d);
  }
  /** Shoves body i at point r (from its middle) by p. @inline */
  function shove(i, qx, qy, qz, qw, a, b, c, rx, ry, rz, px, py, pz) {
    const k = i * 3, im = iM[i];
    X[k] += px * im; X[k + 1] += py * im; X[k + 2] += pz * im;
    const x = ry * pz - rz * py, y = rz * px - rx * pz, z = rx * py - ry * px, d = iA[i] * (a * x + b * y + c * z), q = iB[i];
    addTurn(Q, i, qx, qy, qz, qw, x * q + a * d, y * q + b * d, z * q + c * d);
  }
  /** Turns two bodies against each other by the world turn e (axis times angle); b gets +, a gets -. */
  function twistApart(a, b, ex, ey, ez) {
    const l = Math.sqrt(ex * ex + ey * ey + ez * ez); if (l < 1e-9) return;
    const x = ex / l, y = ey / l, z = ez / l, a4 = a * 4, b4 = b * 4, px = Q[a4], py = Q[a4 + 1], pz = Q[a4 + 2], pw = Q[a4 + 3], qx = Q[b4], qy = Q[b4 + 1], qz = Q[b4 + 2], qw = Q[b4 + 3];
    const [ua, va, wa] = spun(px, py, pz, pw, AX[a * 3], AX[a * 3 + 1], AX[a * 3 + 2]), [ub, vb, wb] = spun(qx, qy, qz, qw, AX[b * 3], AX[b * 3 + 1], AX[b * 3 + 2]);
    const [ax, ay, az] = inertia(a, ua, va, wa, x, y, z), [bx, by, bz] = inertia(b, ub, vb, wb, x, y, z);
    const k = l / ((ax + bx) * x + (ay + by) * y + (az + bz) * z);
    addTurn(Q, a, px, py, pz, pw, -ax * k, -ay * k, -az * k); addTurn(Q, b, qx, qy, qz, qw, bx * k, by * k, bz * k);
  }

  // ---- joints ----
  function solveJoint(j) {
    const a = jP[j], b = jC[j], j3 = j * 3, a3 = a * 3, b3 = b * 3, a4 = a * 4, b4 = b * 4;
    const px = Q[a4], py = Q[a4 + 1], pz = Q[a4 + 2], pw = Q[a4 + 3], qx = Q[b4], qy = Q[b4 + 1], qz = Q[b4 + 2], qw = Q[b4 + 3];
    const [ax, ay, az] = spun(px, py, pz, pw, anchors[j3], anchors[j3 + 1], anchors[j3 + 2]), [bx, by, bz] = spun(qx, qy, qz, qw, jOut[j3], jOut[j3 + 1], jOut[j3 + 2]);
    const ex = X[a3] + ax - X[b3] - bx, ey = X[a3 + 1] + ay - X[b3 + 1] - by, ez = X[a3 + 2] + az - X[b3 + 2] - bz;
    const l = Math.sqrt(ex * ex + ey * ey + ez * ez);
    if (l < 1e-9) return;
    const [ua, va, wa] = spun(px, py, pz, pw, AX[a3], AX[a3 + 1], AX[a3 + 2]), [ub, vb, wb] = spun(qx, qy, qz, qw, AX[b3], AX[b3 + 1], AX[b3 + 2]);
    const x = ex / l, y = ey / l, z = ez / l, ga = give(a, ua, va, wa, ax, ay, az, x, y, z), gb = give(b, ub, vb, wb, bx, by, bz, x, y, z), k = l / (ga + gb);
    shove(a, px, py, pz, pw, ua, va, wa, ax, ay, az, -x * k, -y * k, -z * k); shove(b, qx, qy, qz, qw, ub, vb, wb, bx, by, bz, x * k, y * k, z * k);
  }
  /** How far joint j is bent and twisted, away from the middle of its range: bend about u, bend about w, twist; and the child's own axis in the world. @inline */
  function measure(j) {
    const a = jP[j], b = jC[j], j3 = j * 3, cx = jc[j3], cy = jc[j3 + 1], cz = jc[j3 + 2];
    const [ox, oy, oz] = rot(Q, b, jt[j3], jt[j3 + 1], jt[j3 + 2]), [dx, dy, dz] = unrot(Q, a, ox, oy, oz);
    let x = cy * dz - cz * dy, y = cz * dx - cx * dz, z = cx * dy - cy * dx;
    const s = Math.sqrt(x * x + y * y + z * z), ang = Math.atan2(s, cx * dx + cy * dy + cz * dz), k = s > 1e-7 ? ang / s : 1;
    x *= k; y *= k; z *= k;
    // twist: q = parent^-1 * child * ref^-1, its part about the centre line
    const ia = a * 4, ib = b * 4, i4 = j * 4;
    const px = -Q[ia], py = -Q[ia + 1], pz = -Q[ia + 2], pw = Q[ia + 3], qx = Q[ib], qy = Q[ib + 1], qz = Q[ib + 2], qw = Q[ib + 3];
    const mx = pw * qx + px * qw + py * qz - pz * qy, my = pw * qy - px * qz + py * qw + pz * qx, mz = pw * qz + px * qy - py * qx + pz * qw, mw = pw * qw - px * qx - py * qy - pz * qz;
    const rx = -jr[i4], ry = -jr[i4 + 1], rz = -jr[i4 + 2], rw = jr[i4 + 3];
    const sx = mw * rx + mx * rw + my * rz - mz * ry, sy = mw * ry - mx * rz + my * rw + mz * rx, sz = mw * rz + mx * ry - my * rx + mz * rw, sw = mw * rw - mx * rx - my * ry - mz * rz;
    let t = 2 * Math.atan2(sx * cx + sy * cy + sz * cz, sw);
    if (t > Math.PI) t -= 2 * Math.PI; else if (t < -Math.PI) t += 2 * Math.PI;
    return [x * ju[j3] + y * ju[j3 + 1] + z * ju[j3 + 2], x * jw[j3] + y * jw[j3 + 1] + z * jw[j3 + 2], t, ox, oy, oz];
  }
  function solveLimit(j) {
    const [p, q, t, ox, oy, oz] = measure(j), j6 = j * 6, wd = S.widen;
    const u0 = jLim[j6] - jExtra[j6] * wd, u1 = jLim[j6 + 1] + jExtra[j6 + 1] * wd, w0 = jLim[j6 + 2] - jExtra[j6 + 2] * wd, w1 = jLim[j6 + 3] + jExtra[j6 + 3] * wd;
    const t0 = jLim[j6 + 4] - jExtra[j6 + 4] * wd, t1 = jLim[j6 + 5] + jExtra[j6 + 5] * wd;
    let p2 = p, q2 = q;
    if (jBox[j]) { p2 = p < u0 ? u0 : p > u1 ? u1 : p; q2 = q < w0 ? w0 : q > w1 ? w1 : q; }
    else { // rounded box
      const a = p / (p > 0 ? u1 : -u0), b = q / (q > 0 ? w1 : -w0), r = a * a * a * a + b * b * b * b;
      if (r > 1) { const k = 1 / Math.sqrt(Math.sqrt(r)); p2 = p * k; q2 = q * k; }
    }
    const a = jP[j], b = jC[j], j3 = j * 3;
    if (p2 !== p || q2 !== q) {
      // the direction the bone should have: the centre line turned by (p2, q2)
      const vx = ju[j3] * p2 + jw[j3] * q2, vy = ju[j3 + 1] * p2 + jw[j3 + 1] * q2, vz = ju[j3 + 2] * p2 + jw[j3 + 2] * q2;
      const an = Math.sqrt(vx * vx + vy * vy + vz * vz), s = an > 1e-7 ? Math.sin(an) / an : 1, c = Math.cos(an);
      const cx = jc[j3], cy = jc[j3 + 1], cz = jc[j3 + 2];
      const [gx, gy, gz] = rot(Q, a, cx * c + (vy * cz - vz * cy) * s, cy * c + (vz * cx - vx * cz) * s, cz * c + (vx * cy - vy * cx) * s);
      const ex = oy * gz - oz * gy, ey = oz * gx - ox * gz, ez = ox * gy - oy * gx;
      const sn = Math.sqrt(ex * ex + ey * ey + ez * ez), k = sn > 1e-7 ? Math.atan2(sn, ox * gx + oy * gy + oz * gz) / sn : 0;
      twistApart(a, b, ex * k, ey * k, ez * k);
    }
    const t2 = t < t0 ? t0 : t > t1 ? t1 : t;
    if (t2 !== t) { const [dx, dy, dz] = rot(Q, b, jt[j3], jt[j3 + 1], jt[j3 + 2]), k = t2 - t; twistApart(a, b, dx * k, dy * k, dz * k); }
  }
  /** Remembers how far outside its limits every joint is right now, so that nothing snaps at the start. */
  S.openLimits = () => {
    for (let j = 0; j < nj; j++) {
      S.bend(j); const e = j * 6;
      for (let k = 0; k < 3; k++) { jExtra[e + k * 2] = Math.max(0, jLim[e + k * 2] - bend[k]) * 1.02; jExtra[e + k * 2 + 1] = Math.max(0, bend[k] - jLim[e + k * 2 + 1]) * 1.02; }
      if (!jBox[j]) { // corner of the rounded box: open both a little more
        const a = bend[0] / (bend[0] > 0 ? jLim[e + 1] + jExtra[e + 1] : -jLim[e] + jExtra[e]), b = bend[1] / (bend[1] > 0 ? jLim[e + 3] + jExtra[e + 3] : -jLim[e + 2] + jExtra[e + 2]);
        const r = Math.pow(a * a * a * a + b * b * b * b, 0.25);
        if (r > 1) for (let k = 0; k < 4; k++) jExtra[e + k] += Math.abs(jLim[e + k]) * (r - 1) * 1.05 + jExtra[e + k] * (r - 1);
      }
    }
    S.widen = 1;
  };
  /** [bend u, bend w, twist] of joint j, for tests and for the muscles. */
  const bend = [0, 0, 0];
  S.bend = j => { const [u, w, t] = measure(j); bend[0] = u; bend[1] = w; bend[2] = t; return bend; };

  // ---- body against body ----
  function solvePair(i) { // they are near each other, see slice()
    const a = pa[i], b = pb[i], a3 = a * 3, b3 = b * 3, s = i * 12;
    const ox = X[a3] - X[b3], oy = X[a3 + 1] - X[b3 + 1], oz = X[a3 + 2] - X[b3 + 2];
    const [p0x, p0y, p0z] = rot(Q, a, pSeg[s], pSeg[s + 1], pSeg[s + 2]), [p1x, p1y, p1z] = rot(Q, a, pSeg[s + 3], pSeg[s + 4], pSeg[s + 5]), ux = p1x - p0x, uy = p1y - p0y, uz = p1z - p0z;
    const [q0x, q0y, q0z] = rot(Q, b, pSeg[s + 6], pSeg[s + 7], pSeg[s + 8]), [q1x, q1y, q1z] = rot(Q, b, pSeg[s + 9], pSeg[s + 10], pSeg[s + 11]), vx = q1x - q0x, vy = q1y - q0y, vz = q1z - q0z;
    // closest points of two line pieces
    const wx = ox + p0x - q0x, wy = oy + p0y - q0y, wz = oz + p0z - q0z;
    const A = ux * ux + uy * uy + uz * uz, B = ux * vx + uy * vy + uz * vz, C = vx * vx + vy * vy + vz * vz, D = ux * wx + uy * wy + uz * wz, E = vx * wx + vy * wy + vz * wz;
    const den = A * C - B * B;
    let f = den > 1e-9 ? (B * E - C * D) / den : 0.5; f = f < 0 ? 0 : f > 1 ? 1 : f;
    let g = C > 1e-9 ? (B * f + E) / C : 0; g = g < 0 ? 0 : g > 1 ? 1 : g;
    f = A > 1e-9 ? (B * g - D) / A : 0; f = f < 0 ? 0 : f > 1 ? 1 : f;
    let dx = wx + ux * f - vx * g, dy = wy + uy * f - vy * g, dz = wz + uz * f - vz * g;
    const d = Math.sqrt(dx * dx + dy * dy + dz * dz), deep = pR[i] - d;
    if (deep <= 0 || d < 1e-6) return;
    dx /= d; dy /= d; dz /= d;
    const rax = p0x + ux * f, ray = p0y + uy * f, raz = p0z + uz * f, rbx = q0x + vx * g, rby = q0y + vy * g, rbz = q0z + vz * g;
    // soft: at most 4 mm a slice, so that a pose that starts folded opens up without a jump
    const [ua, va, wa] = axisOf(a), [ub, vb, wb] = axisOf(b), ga = give(a, ua, va, wa, rax, ray, raz, dx, dy, dz), gb = give(b, ub, vb, wb, rbx, rby, rbz, dx, dy, dz), k = Math.min(deep, 0.004) / (ga + gb), a4 = a * 4, b4 = b * 4;
    shove(a, Q[a4], Q[a4 + 1], Q[a4 + 2], Q[a4 + 3], ua, va, wa, rax, ray, raz, dx * k, dy * k, dz * k); shove(b, Q[b4], Q[b4 + 1], Q[b4 + 2], Q[b4 + 3], ub, vb, wb, rbx, rby, rbz, -dx * k, -dy * k, -dz * k);
  }

  // ---- body against park ----
  const most = F(n); // how far from what is remembered the balls of a body may reach in this slice
  function findSurfaces(h) {
    for (let i = 0; i < n; i++) {
      const k = i * 3, x = X[k], y = X[k + 1], z = X[k + 2], vx = V[k], vy = V[k + 1], vz = V[k + 2], wx = W[k], wy = W[k + 1], wz = W[k + 2];
      const sp = Math.sqrt(vx * vx + vy * vy + vz * vz) + REACH[i] * Math.sqrt(wx * wx + wy * wy + wz * wz), need = sp * h * 1.3 + 0.01; most[i] = need;
      const dx = x - farAt[k], dy = y - farAt[k + 1], dz = z - farAt[k + 2], left = farR[i] - need;
      if (left < 0 || dx * dx + dy * dy + dz * dz > left * left) {
        ask[0] = farAt[k] = x; ask[1] = farAt[k + 1] = y; ask[2] = farAt[k + 2] = z;
        farR[i] = need * 4 + 0.08; near[i] = world.surround(corner[i], ask, REACH[i] + farR[i]) ? 1 : 0;
      }
    }
    for (let s = 0; s < m; s++) {
      const i = bBody[s], known = askR[s]; press[s] = 0;
      if (near[i] === 0) { if (known >= 0) { pc[s] = 0; askR[s] = -1; } continue; }
      if (known > 0 && moved[i] - askMoved[s] + most[i] < known) continue; // cannot have left the part it knows: need not look closer
      const k = i * 3, s3 = s * 3, [rx, ry, rz] = rot(Q, i, bAt[s3], bAt[s3 + 1], bAt[s3 + 2]), cx = X[k] + rx, cy = X[k + 1] + ry, cz = X[k + 2] + rz;
      const vx = V[k] + W[k + 1] * rz - W[k + 2] * ry, vy = V[k + 1] + W[k + 2] * rx - W[k] * rz, vz = V[k + 2] + W[k] * ry - W[k + 1] * rx;
      const need = Math.sqrt(vx * vx + vy * vy + vz * vz) * h * 1.3 + 0.006;
      const dx = cx - askAt[s3], dy = cy - askAt[s3 + 1], dz = cz - askAt[s3 + 2], left = known - need;
      if (left >= 0 && dx * dx + dy * dy + dz * dz <= left * left) continue;
      ask[0] = askAt[s3] = cx; ask[1] = askAt[s3 + 1] = cy; ask[2] = askAt[s3 + 2] = cz; askR[s] = need * 2.2 + 0.012; askMoved[s] = moved[i];
      const R = bR[s] + askR[s], c = world.sphere(ask, R, hits, corner[i]);
      let got = 0, least = R + bR[s] * 0.6; // deeper than this: the far side of something thin, seen from outside
      for (let e = 0; e < c; e++) if (hits[e].depth > R && hits[e].depth < least) least = hits[e].depth;
      for (let e = 0; e < c; e++) {
        if (hits[e].depth > R && hits[e].depth > least) continue; // the middle is inside: out by the shortest way
        const N = hits[e].n, D = N[0] * cx + N[1] * cy + N[2] * cz - (R - hits[e].depth);
        let same = -1; // nearly the same surface as one we have? keep the higher
        for (let g = 0; g < got; g++) { const o = (s * PLANES + g) * 3; if (pn[o] * N[0] + pn[o + 1] * N[1] + pn[o + 2] * N[2] > 0.995) { same = g; break; } }
        if (same >= 0) { const o = s * PLANES + same; if (D > pd[o]) { pd[o] = D; pn[o * 3] = N[0]; pn[o * 3 + 1] = N[1]; pn[o * 3 + 2] = N[2]; pm[o] = hits[e].mat; } continue; }
        if (got === PLANES) continue;
        const o = s * PLANES + got++; pn[o * 3] = N[0]; pn[o * 3 + 1] = N[1]; pn[o * 3 + 2] = N[2]; pd[o] = D; pm[o] = hits[e].mat;
      }
      pc[s] = got;
    }
  }
  /** Looks along each limb: if the line from its root to a ball goes through a wall, that ball is on
   *  the wrong side and is slowly led back. Costs one ray; called for one ball at a time. */
  S.checkSide = (s, fx, fy, fz) => {
    const s3 = s * 3, i = bBody[s], [rx, ry, rz] = rot(Q, i, bAt[s3], bAt[s3 + 1], bAt[s3 + 2]);
    const cx = X[i * 3] + rx, cy = X[i * 3 + 1] + ry, cz = X[i * 3 + 2] + rz;
    dir[0] = cx - fx; dir[1] = cy - fy; dir[2] = cz - fz; const l = Math.hypot(dir[0], dir[1], dir[2]);
    resOn[s] = 0; if (l < 0.02) return;
    dir[0] /= l; dir[1] /= l; dir[2] /= l; ask[0] = fx; ask[1] = fy; ask[2] = fz;
    const g = world.ray(ask, dir, l); if (!g) return;
    const N = g.face || g.n; if (N[0] * dir[0] + N[1] * dir[1] + N[2] * dir[2] > -0.02) return;
    resOn[s] = 1; resN[s3] = N[0]; resN[s3 + 1] = N[1]; resN[s3 + 2] = N[2]; resD[s] = N[0] * g.p[0] + N[1] * g.p[1] + N[2] * g.p[2];
  };
  /** A part that is caught on the wrong side of something, away from the part it hangs on, lets go of the
   *  park until its joint has pulled it back. */
  const ghost = new Uint8Array(n);
  S.freeStuck = () => { for (let j = 0; j < nj; j++) { const g = S.gap(j), b = jC[j]; if (g > 0.045) ghost[b] = 1; else if (g < 0.012 && !ghost[jP[j]]) ghost[b] = 0; } };
  const OUT_V = 1.5; // m/s: how fast something that is already inside the ground is let out
  /** Ball s of body i is sep deep in a surface (n, D). (lx, ly, lz): the ball, seen from the middle of the body. */
  function touch(s, i, o, nx, ny, nz, D, mat, h, sep, lx, ly, lz) {
    const s3 = s * 3, k = i * 3, q = i * 4, r = bR[s], x0 = X0[k], y0 = X0[k + 1], z0 = X0[k + 2], ox = Q0[q], oy = Q0[q + 1], oz = Q0[q + 2], ow = Q0[q + 3];
    const [bx, by, bz] = spun(ox, oy, oz, ow, bAt[s3], bAt[s3 + 1], bAt[s3 + 2]), sep0 = nx * (x0 + bx) + ny * (y0 + by) + nz * (z0 + bz) - D - r; // at the start of the slice
    const want = sep0 >= 0 ? 0 : Math.min(0, sep0 + OUT_V * h), deep = want - sep;
    if (deep <= 0) return;
    const rx = lx - nx * r, ry = ly - ny * r, rz = lz - nz * r, qx = Q[q], qy = Q[q + 1], qz = Q[q + 2], qw = Q[q + 3];
    // where this spot of the body was at the start of the slice, before we push
    const [hx, hy, hz] = spun(-qx, -qy, -qz, qw, rx, ry, rz), [wx, wy, wz] = spun(ox, oy, oz, ow, hx, hy, hz);
    let sx = X[k] + rx - x0 - wx, sy = X[k + 1] + ry - y0 - wy, sz = X[k + 2] + rz - z0 - wz;
    const into = -(sx * nx + sy * ny + sz * nz) / h;
    if (o >= 0) { hitOn[o] = 1; if (into > hitV[o]) hitV[o] = into; }
    if (into > S.hard) S.hard = into;
    if (S.time - touchT[s] > 0.12 && into > S.hit.v) { const H = S.hit; H.v = into; H.ball = s; H.mat = mat; H.p[0] = X[k] + rx; H.p[1] = X[k + 1] + ry; H.p[2] = X[k + 2] + rz; }
    touchT[s] = S.time;
    const [a, b, c] = spun(qx, qy, qz, qw, AX[k], AX[k + 1], AX[k + 2]), g = give(i, a, b, c, rx, ry, rz, nx, ny, nz), ln = deep / g;
    shove(i, qx, qy, qz, qw, a, b, c, rx, ry, rz, nx * ln, ny * ln, nz * ln);
    press[s] += ln / h; S.touching++;
    // rubbing: hold the spot where it was, as far as the pressure allows
    const ux = Q[q], uy = Q[q + 1], uz = Q[q + 2], uw = Q[q + 3];
    const [mx, my, mz] = spun(ux, uy, uz, uw, bAt[s3], bAt[s3 + 1], bAt[s3 + 2]), r2x = mx - nx * r, r2y = my - ny * r, r2z = mz - nz * r;
    const [px, py, pz] = spun(-ux, -uy, -uz, uw, r2x, r2y, r2z), [vx, vy, vz] = spun(ox, oy, oz, ow, px, py, pz);
    sx = X[k] + r2x - x0 - vx; sy = X[k + 1] + r2y - y0 - vy; sz = X[k + 2] + r2z - z0 - vz;
    const d = sx * nx + sy * ny + sz * nz; sx -= nx * d; sy -= ny * d; sz -= nz * d;
    if (bWheel[s]) {
      const [ax, ay, az] = spun(ux, uy, uz, uw, bAxle[s3], bAxle[s3 + 1], bAxle[s3 + 2]), up = ax * nx + ay * ny + az * nz;
      if (Math.abs(up) < 0.75) { // standing on the wheel's round side: free along, grips across
        let fx = ay * nz - az * ny, fy = az * nx - ax * nz, fz = ax * ny - ay * nx; const f = 1 / Math.hypot(fx, fy, fz); fx *= f; fy *= f; fz *= f;
        const roll = sx * fx + sy * fy + sz * fz;
        sx -= fx * roll; sy -= fy * roll; sz -= fz * roll;
        rub(i, r2x, r2y, r2z, fx * roll, fy * roll, fz * roll, S.rolling * ln);
      }
    }
    const v = Math.sqrt(sx * sx + sy * sy + sz * sz) / h; if (v > S.scrape) S.scrape = v;
    rub(i, r2x, r2y, r2z, sx, sy, sz, bGrip[s] * ln);
  }
  S.rolling = 0.02;
  function rub(i, rx, ry, rz, sx, sy, sz, most) {
    const l = Math.sqrt(sx * sx + sy * sy + sz * sz); if (l < 1e-9) return;
    const x = sx / l, y = sy / l, z = sz / l, q = i * 4, k3 = i * 3, qx = Q[q], qy = Q[q + 1], qz = Q[q + 2], qw = Q[q + 3];
    const [a, b, c] = spun(qx, qy, qz, qw, AX[k3], AX[k3 + 1], AX[k3 + 2]), g = give(i, a, b, c, rx, ry, rz, x, y, z), k = Math.min(l / g, most);
    shove(i, qx, qy, qz, qw, a, b, c, rx, ry, rz, -x * k, -y * k, -z * k);
  }
  /** Ball s against every surface near it. Most are not in it at all, so how deep it is comes before anything else. @inline */
  function touchBall(s, h) {
    const i = bBody[s], k = i * 3, s3 = s * 3, r = bR[s];
    if (resOn[s] === 1) {
      const [lx, ly, lz] = rot(Q, i, bAt[s3], bAt[s3 + 1], bAt[s3 + 2]), nx = resN[s3], ny = resN[s3 + 1], nz = resN[s3 + 2], sep = nx * (X[k] + lx) + ny * (X[k + 1] + ly) + nz * (X[k + 2] + lz) - resD[s] - r;
      if (sep < 0) touch(s, i, -1, nx, ny, nz, resD[s], null, h, sep, lx, ly, lz);
    }
    if (ghost[i] === 0) for (let e = pc[s] - 1; e >= 0; e--) {
      const [lx, ly, lz] = rot(Q, i, bAt[s3], bAt[s3 + 1], bAt[s3 + 2]), o = s * PLANES + e, o3 = o * 3, nx = pn[o3], ny = pn[o3 + 1], nz = pn[o3 + 2], sep = nx * (X[k] + lx) + ny * (X[k + 1] + ly) + nz * (X[k + 2] + lz) - pd[o] - r;
      if (sep < 0) touch(s, i, o, nx, ny, nz, pd[o], pm[o], h, sep, lx, ly, lz);
    }
  }
  const busy = []; let many = 0; // the balls that have a surface near them, found on the way out and used on the way back
  function solveTouches(h) { many = 0; for (let s = 0; s < m; s++) if (pc[s] > 0 || resOn[s] === 1) { busy[many] = s; many++; touchBall(s, h); } }
  function touchesBack(h) { for (let q = many - 1; q >= 0; q--) { const s = busy[q]; touchBall(s, h); } }
  function solveBounce() { // gives back a part of the speed a spot came in with
    for (let s = 0; s < m; s++) for (let e = 0; e < pc[s]; e++) {
      const o = s * PLANES + e; if (!hitOn[o] || hitV[o] < 0.7) continue;
      const i = bBody[s], k = i * 3, nx = pn[o * 3], ny = pn[o * 3 + 1], nz = pn[o * 3 + 2], r = bR[s];
      const [mx, my, mz] = rot(Q, i, bAt[s * 3], bAt[s * 3 + 1], bAt[s * 3 + 2]), rx = mx - nx * r, ry = my - ny * r, rz = mz - nz * r;
      const v = (V[k] + W[k + 1] * rz - W[k + 2] * ry) * nx + (V[k + 1] + W[k + 2] * rx - W[k] * rz) * ny + (V[k + 2] + W[k] * ry - W[k + 1] * rx) * nz;
      const add = hitV[o] * bounce - v; if (add <= 0) continue;
      const [a, b, c] = axisOf(i), g = give(i, a, b, c, rx, ry, rz, nx, ny, nz), p = add / g;
      V[k] += nx * p * iM[i]; V[k + 1] += ny * p * iM[i]; V[k + 2] += nz * p * iM[i];
      const [wx, wy, wz] = inertia(i, a, b, c, (ry * nz - rz * ny) * p, (rz * nx - rx * nz) * p, (rx * ny - ry * nx) * p);
      W[k] += wx; W[k + 1] += wy; W[k + 2] += wz;
    }
  }

  /** A muscle (or a stiff joint): makes body b turn against its parent a at speed w (world, rad/s),
   *  with no more than `most` newton metres, and more when it is off by a lot (flesh is thick). */
  S.muscle = (a, b, wx, wy, wz, most, thick, h) => {
    const a3 = a * 3, b3 = b * 3;
    let x = wx - W[b3] + W[a3], y = wy - W[b3 + 1] + W[a3 + 1], z = wz - W[b3 + 2] + W[a3 + 2];
    const l = Math.sqrt(x * x + y * y + z * z); if (l < 1e-6) return;
    x /= l; y /= l; z /= l;
    const [ua, va, wa] = axisOf(a), [ub, vb, wb] = axisOf(b), [ax, ay, az] = inertia(a, ua, va, wa, x, y, z), [bx, by, bz] = inertia(b, ub, vb, wb, x, y, z);
    const k = Math.min(l / ((ax + bx) * x + (ay + by) * y + (az + bz) * z), (most + thick * l) * h);
    W[a3] -= ax * k; W[a3 + 1] -= ay * k; W[a3 + 2] -= az * k; W[b3] += bx * k; W[b3 + 1] += by * k; W[b3 + 2] += bz * k;
  };
  /** Turns one body towards spin w with at most `most` newton metres from outside (balance). */
  S.steady = (i, wx, wy, wz, most, h) => {
    const k = i * 3; let x = wx - W[k], y = wy - W[k + 1], z = wz - W[k + 2];
    const l = Math.sqrt(x * x + y * y + z * z); if (l < 1e-6) return;
    x /= l; y /= l; z /= l;
    const [a, b, c] = axisOf(i), [tx, ty, tz] = inertia(i, a, b, c, x, y, z), p = Math.min(l / (tx * x + ty * y + tz * z), most * h);
    W[k] += tx * p; W[k + 1] += ty * p; W[k + 2] += tz * p;
  };
  /** Speed of the spot r (world, from the middle) of body i in direction d; how easily it gives way there; a knock of k there. */
  S.speedAt = (i, r, d) => { const k = i * 3; return (V[k] + W[k + 1] * r[2] - W[k + 2] * r[1]) * d[0] + (V[k + 1] + W[k + 2] * r[0] - W[k] * r[2]) * d[1] + (V[k + 2] + W[k] * r[1] - W[k + 1] * r[0]) * d[2]; };
  S.giveAt = (i, r, d) => { const [a, b, c] = axisOf(i), g = give(i, a, b, c, r[0], r[1], r[2], d[0], d[1], d[2]); return g; };
  S.knock = (i, r, d, p) => {
    const k = i * 3, im = iM[i] * p; V[k] += d[0] * im; V[k + 1] += d[1] * im; V[k + 2] += d[2] * im;
    const [a, b, c] = axisOf(i), [x, y, z] = inertia(i, a, b, c, (r[1] * d[2] - r[2] * d[1]) * p, (r[2] * d[0] - r[0] * d[2]) * p, (r[0] * d[1] - r[1] * d[0]) * p); W[k] += x; W[k + 1] += y; W[k + 2] += z;
  };
  S.axis = (i, v, out) => { const [x, y, z] = rot(Q, i, v[0], v[1], v[2]); out[0] = x; out[1] = y; out[2] = z; return out; };
  S.back = (i, v, out) => { const [x, y, z] = unrot(Q, i, v[0], v[1], v[2]); out[0] = x; out[1] = y; out[2] = z; return out; };
  S.clearHit = () => { S.hit.v = 0; S.hit.ball = -1; };
  /** Forget everything remembered about the surroundings (after being put somewhere else). */
  S.reset = () => { ghost.fill(0); askR.fill(-1); farR.fill(-1); near.fill(0); pc.fill(0); resOn.fill(0); touchT.fill(-9); press.fill(0); S.time = 0; S.touching = 0; S.scrape = 0; S.hard = 0; S.clearHit(); };
  S.lastTouch = touchT;

  /** One slice of time. drag: share of speed lost to the air per second. */
  S.slice = (h, drag, spinDrag) => {
    S.time += h;
    findSurfaces(h);
    S.touching = 0; S.scrape = 0;
    if (bounce) { hitOn.fill(0); hitV.fill(0); }
    const kv = 1 - drag * h, kw = 1 - spinDrag * h;
    for (let i = 0; i < n; i++) {
      const k = i * 3, q = i * 4, x = X[k], y = X[k + 1], z = X[k + 2], qx = Q[q], qy = Q[q + 1], qz = Q[q + 2], qw = Q[q + 3];
      X0[k] = x; X0[k + 1] = y; X0[k + 2] = z; Q0[q] = qx; Q0[q + 1] = qy; Q0[q + 2] = qz; Q0[q + 3] = qw;
      let vx = V[k] * kv, vy = V[k + 1] * kv - 9.81 * h, vz = V[k + 2] * kv, wx = W[k] * kw, wy = W[k + 1] * kw, wz = W[k + 2] * kw;
      let l = Math.sqrt(vx * vx + vy * vy + vz * vz); if (l > MAX_V) { l = MAX_V / l; vx *= l; vy *= l; vz *= l; }
      l = Math.sqrt(wx * wx + wy * wy + wz * wz); if (l > MAX_W) { l = MAX_W / l; wx *= l; wy *= l; wz *= l; }
      X[k] = x + vx * h; X[k + 1] = y + vy * h; X[k + 2] = z + vz * h;
      addTurn(Q, i, qx, qy, qz, qw, wx * h, wy * h, wz * h);
    }
    for (let j = 0; j < nj; j++) { solveJoint(j); solveLimit(j); }
    for (let i = 0; i < np; i++) {
      const a = pa[i] * 3, b = pb[i] * 3, x = X[a] - X[b], y = X[a + 1] - X[b + 1], z = X[a + 2] - X[b + 2];
      if (!(x * x + y * y + z * z > pBound[i])) solvePair(i);
    }
    solveTouches(h);
    // Once more from the hands and feet inwards; a hard knock needs a few more rounds to reach the whole body.
    if (nj) for (let k = S.hard > 5 ? 3 : 1; k > 0; k--) { for (let j = nj - 1; j >= 0; j--) solveJoint(j); if (k > 1) for (let j = 0; j < nj; j++) solveJoint(j); touchesBack(h); }
    S.hard *= 0.9;
    const f = 1 / h;
    for (let i = 0; i < n; i++) {
      const k = i * 3, q = i * 4;
      const vx = (X[k] - X0[k]) * f, vy = (X[k + 1] - X0[k + 1]) * f, vz = (X[k + 2] - X0[k + 2]) * f;
      const ax = Q[q], ay = Q[q + 1], az = Q[q + 2], aw = Q[q + 3], bx = -Q0[q], by = -Q0[q + 1], bz = -Q0[q + 2], bw = Q0[q + 3];
      const x = aw * bx + ax * bw + ay * bz - az * by, y = aw * by - ax * bz + ay * bw + az * bx, z = aw * bz + ax * by - ay * bx + az * bw;
      const w = aw * bw - ax * bx - ay * by - az * bz, g = w < 0 ? -2 * f : 2 * f, wx = x * g, wy = y * g, wz = z * g;
      V[k] = vx; V[k + 1] = vy; V[k + 2] = vz; W[k] = wx; W[k + 1] = wy; W[k + 2] = wz;
      moved[i] += (Math.sqrt(vx * vx + vy * vy + vz * vz) + REACH[i] * Math.sqrt(wx * wx + wy * wy + wz * wz)) * h;
    }
    if (bounce) solveBounce();
  };
  /** How far apart joint j has been pulled (metres), for tests. */
  S.gap = j => {
    const a = jP[j], b = jC[j], j3 = j * 3, [ax, ay, az] = rot(Q, a, anchors[j3], anchors[j3 + 1], anchors[j3 + 2]), x = X[a * 3] + ax, y = X[a * 3 + 1] + ay, z = X[a * 3 + 2] + az;
    const [bx, by, bz] = rot(Q, b, jOut[j3], jOut[j3 + 1], jOut[j3 + 2]); return Math.hypot(x - X[b * 3] - bx, y - X[b * 3 + 1] - by, z - X[b * 3 + 2] - bz);
  };
  return S;
}
