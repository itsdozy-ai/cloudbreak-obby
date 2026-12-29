// A small physics solver for a handful of stiff bodies joined together: the falling skater
// (17 bodies) and the loose skateboard (1 body).
//
// How it works ("position based"): time is cut into small slices. In each slice every body first
// moves freely, then we push bodies until the joints meet, no joint is bent too far and nothing
// is inside the ground. Whatever a body has moved in the slice is its new speed. Energy can only
// be lost this way, never made, so it stays calm even in very hard crashes.
//
// Numbers live in flat arrays (3 or 4 per body), and results of the little helpers go into the
// scratch array T, so nothing is allocated while it runs.

const T = new Float64Array(8); // T[0..2]: answer of rot(), unrot(), inertia()

/** Turns the vector by turn number i in Q. */
function rot(Q, i, vx, vy, vz) {
  const k = i * 4, x = Q[k], y = Q[k + 1], z = Q[k + 2], w = Q[k + 3];
  const a = 2 * (y * vz - z * vy), b = 2 * (z * vx - x * vz), c = 2 * (x * vy - y * vx);
  T[0] = vx + w * a + y * c - z * b; T[1] = vy + w * b + z * a - x * c; T[2] = vz + w * c + x * b - y * a;
}
/** The same, turned back. */
function unrot(Q, i, vx, vy, vz) {
  const k = i * 4, x = -Q[k], y = -Q[k + 1], z = -Q[k + 2], w = Q[k + 3];
  const a = 2 * (y * vz - z * vy), b = 2 * (z * vx - x * vz), c = 2 * (x * vy - y * vx);
  T[0] = vx + w * a + y * c - z * b; T[1] = vy + w * b + z * a - x * c; T[2] = vz + w * c + x * b - y * a;
}
/** Adds a small turn (world axis times angle) to turn number i. */
function addTurn(Q, i, x, y, z) {
  const k = i * 4, qx = Q[k], qy = Q[k + 1], qz = Q[k + 2], qw = Q[k + 3];
  x *= 0.5; y *= 0.5; z *= 0.5;
  const nx = qx + x * qw + y * qz - z * qy, ny = qy - x * qz + y * qw + z * qx;
  const nz = qz + x * qy - y * qx + z * qw, nw = qw - x * qx - y * qy - z * qz;
  const l = 1 / Math.sqrt(nx * nx + ny * ny + nz * nz + nw * nw);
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
  const C0 = F(m * 3);                    // middle of each ball at the start of the slice
  const askAt = F(m * 3), askR = F(m).fill(-1); // where and how wide we last asked the world around a ball
  const pn = F(m * PLANES * 3), pd = F(m * PLANES), pc = new Int32Array(m), pm = new Array(m * PLANES).fill(null); // surfaces found
  const farAt = F(n * 3), farR = F(n).fill(-1), near = new Uint8Array(n); // whole-body version of the same
  const press = F(m), touchT = F(m).fill(-9), hitV = F(m * PLANES), hitOn = new Uint8Array(m * PLANES);
  const resN = F(m * 3), resD = F(m), resOn = new Uint8Array(m); // "wrong side" rescue planes
  const hits = []; const ask = [0, 0, 0], dir = [0, 0, 0];

  const S = {
    X, Q, V, W, n, m, balls, time: 0,
    grip: bGrip,          // may be changed while running (knee pads)
    press,                // how hard each ball was pressed last slice (kg m/s)
    hit: { v: 0, ball: -1, p: [0, 0, 0], mat: null }, // the hardest new touch since clearHit()
    hard: 0,              // the hardest knock lately, fading
    scrape: 0,            // speed of the quickest sliding touch in the last slice
    touching: 0,          // balls touching in the last slice
    joints, pairs, anchors: F(nj * 3), // where each joint sits on its parent (may move slowly)
    widen: 0,             // 1..0: how far limits are still opened up to fit the pose we started from
  };
  // Joints in flat arrays.
  const jP = new Int32Array(nj), jC = new Int32Array(nj), jOut = F(nj * 3), jc = F(nj * 3), ju = F(nj * 3), jw = F(nj * 3);
  const jt = F(nj * 3), jr = F(nj * 4), jLim = F(nj * 6), jBox = new Uint8Array(nj), jExtra = F(nj * 6);
  joints.forEach((j, i) => {
    jP[i] = j.parent; jC[i] = j.child; S.anchors.set(j.anchor, i * 3); jOut.set(j.out, i * 3); jc.set(j.centre, i * 3); ju.set(j.u, i * 3); jw.set(j.w, i * 3);
    jt.set(j.axis, i * 3); jr.set(j.ref, i * 4); jLim.set(j.lim, i * 6); jBox[i] = j.box ? 1 : 0;
  });
  // Pairs of capsules that must not pass through each other.
  const pa = new Int32Array(np), pb = new Int32Array(np), pSeg = F(np * 12), pR = F(np), pBound = F(np);
  pairs.forEach((p, i) => {
    pa[i] = p.a.body; pb[i] = p.b.body; pSeg.set([...p.a.from, ...p.a.to, ...p.b.from, ...p.b.to], i * 12); pR[i] = p.a.r + p.b.r;
    const far = c => Math.max(Math.hypot(...c.from), Math.hypot(...c.to)); pBound[i] = far(p.a) + far(p.b) + pR[i];
  });

  /** Inverse inertia of body i times a vector. */
  function inertia(i, x, y, z) {
    rot(Q, i, AX[i * 3], AX[i * 3 + 1], AX[i * 3 + 2]);
    const a = T[0], b = T[1], c = T[2], d = iA[i] * (a * x + b * y + c * z), k = iB[i];
    T[0] = x * k + a * d; T[1] = y * k + b * d; T[2] = z * k + c * d;
  }
  /** How easily point r of body i gives way in direction d. */
  function give(i, rx, ry, rz, dx, dy, dz) {
    const x = ry * dz - rz * dy, y = rz * dx - rx * dz, z = rx * dy - ry * dx;
    inertia(i, x, y, z);
    return iM[i] + x * T[0] + y * T[1] + z * T[2];
  }
  /** Shoves body i at point r (from its middle) by p. */
  function shove(i, rx, ry, rz, px, py, pz) {
    const k = i * 3, im = iM[i];
    X[k] += px * im; X[k + 1] += py * im; X[k + 2] += pz * im;
    inertia(i, ry * pz - rz * py, rz * px - rx * pz, rx * py - ry * px);
    addTurn(Q, i, T[0], T[1], T[2]);
  }
  /** Turns two bodies against each other by the world turn e (axis times angle); b gets +, a gets -. */
  function twistApart(a, b, ex, ey, ez) {
    const l = Math.sqrt(ex * ex + ey * ey + ez * ez); if (l < 1e-9) return;
    const x = ex / l, y = ey / l, z = ez / l;
    inertia(a, x, y, z); const ax = T[0], ay = T[1], az = T[2];
    inertia(b, x, y, z); const bx = T[0], by = T[1], bz = T[2];
    const k = l / ((ax + bx) * x + (ay + by) * y + (az + bz) * z);
    addTurn(Q, a, -ax * k, -ay * k, -az * k); addTurn(Q, b, bx * k, by * k, bz * k);
  }

  // ---- joints ----
  function solveJoint(j) {
    const a = jP[j], b = jC[j], j3 = j * 3;
    rot(Q, a, S.anchors[j3], S.anchors[j3 + 1], S.anchors[j3 + 2]); const ax = T[0], ay = T[1], az = T[2];
    rot(Q, b, jOut[j3], jOut[j3 + 1], jOut[j3 + 2]); const bx = T[0], by = T[1], bz = T[2];
    const ex = X[a * 3] + ax - X[b * 3] - bx, ey = X[a * 3 + 1] + ay - X[b * 3 + 1] - by, ez = X[a * 3 + 2] + az - X[b * 3 + 2] - bz;
    const l = Math.sqrt(ex * ex + ey * ey + ez * ez);
    if (l < 1e-9) return;
    const x = ex / l, y = ey / l, z = ez / l, k = l / (give(a, ax, ay, az, x, y, z) + give(b, bx, by, bz, x, y, z));
    shove(a, ax, ay, az, -x * k, -y * k, -z * k); shove(b, bx, by, bz, x * k, y * k, z * k);
  }
  const bend = F(3); // answer of measure(): bend about u, bend about w, twist
  /** How far joint j is bent and twisted, away from the middle of its range. */
  function measure(j) {
    const a = jP[j], b = jC[j], j3 = j * 3, cx = jc[j3], cy = jc[j3 + 1], cz = jc[j3 + 2];
    rot(Q, b, jt[j3], jt[j3 + 1], jt[j3 + 2]); unrot(Q, a, T[0], T[1], T[2]);
    const dx = T[0], dy = T[1], dz = T[2];
    let x = cy * dz - cz * dy, y = cz * dx - cx * dz, z = cx * dy - cy * dx;
    const s = Math.sqrt(x * x + y * y + z * z), ang = Math.atan2(s, cx * dx + cy * dy + cz * dz), k = s > 1e-7 ? ang / s : 1;
    x *= k; y *= k; z *= k;
    bend[0] = x * ju[j3] + y * ju[j3 + 1] + z * ju[j3 + 2]; bend[1] = x * jw[j3] + y * jw[j3 + 1] + z * jw[j3 + 2];
    // twist: q = parent^-1 * child * ref^-1, its part about the centre line
    const ia = a * 4, ib = b * 4, i4 = j * 4;
    const px = -Q[ia], py = -Q[ia + 1], pz = -Q[ia + 2], pw = Q[ia + 3], qx = Q[ib], qy = Q[ib + 1], qz = Q[ib + 2], qw = Q[ib + 3];
    const mx = pw * qx + px * qw + py * qz - pz * qy, my = pw * qy - px * qz + py * qw + pz * qx, mz = pw * qz + px * qy - py * qx + pz * qw, mw = pw * qw - px * qx - py * qy - pz * qz;
    const rx = -jr[i4], ry = -jr[i4 + 1], rz = -jr[i4 + 2], rw = jr[i4 + 3];
    const sx = mw * rx + mx * rw + my * rz - mz * ry, sy = mw * ry - mx * rz + my * rw + mz * rx, sz = mw * rz + mx * ry - my * rx + mz * rw, sw = mw * rw - mx * rx - my * ry - mz * rz;
    let t = 2 * Math.atan2(sx * cx + sy * cy + sz * cz, sw);
    if (t > Math.PI) t -= 2 * Math.PI; else if (t < -Math.PI) t += 2 * Math.PI;
    bend[2] = t;
  }
  function solveLimit(j) {
    measure(j);
    const j6 = j * 6, wd = S.widen;
    let p = bend[0], q = bend[1]; const t = bend[2];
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
      rot(Q, a, cx * c + (vy * cz - vz * cy) * s, cy * c + (vz * cx - vx * cz) * s, cz * c + (vx * cy - vy * cx) * s);
      const gx = T[0], gy = T[1], gz = T[2];
      rot(Q, b, jt[j3], jt[j3 + 1], jt[j3 + 2]);
      const dx = T[0], dy = T[1], dz = T[2], ex = dy * gz - dz * gy, ey = dz * gx - dx * gz, ez = dx * gy - dy * gx;
      const sn = Math.sqrt(ex * ex + ey * ey + ez * ez), k = sn > 1e-7 ? Math.atan2(sn, dx * gx + dy * gy + dz * gz) / sn : 0;
      twistApart(a, b, ex * k, ey * k, ez * k);
    }
    const t2 = t < t0 ? t0 : t > t1 ? t1 : t;
    if (t2 !== t) { rot(Q, b, jt[j3], jt[j3 + 1], jt[j3 + 2]); const k = t2 - t; twistApart(a, b, T[0] * k, T[1] * k, T[2] * k); }
  }
  /** Remembers how far outside its limits every joint is right now, so that nothing snaps at the start. */
  S.openLimits = () => {
    for (let j = 0; j < nj; j++) {
      measure(j); const e = j * 6;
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
  S.bend = j => { measure(j); return bend; };

  // ---- body against body ----
  function solvePair(i) {
    const a = pa[i], b = pb[i], a3 = a * 3, b3 = b * 3, s = i * 12;
    const ox = X[a3] - X[b3], oy = X[a3 + 1] - X[b3 + 1], oz = X[a3 + 2] - X[b3 + 2];
    if (ox * ox + oy * oy + oz * oz > pBound[i] * pBound[i]) return;
    rot(Q, a, pSeg[s], pSeg[s + 1], pSeg[s + 2]); const p0x = T[0], p0y = T[1], p0z = T[2];
    rot(Q, a, pSeg[s + 3], pSeg[s + 4], pSeg[s + 5]); const ux = T[0] - p0x, uy = T[1] - p0y, uz = T[2] - p0z;
    rot(Q, b, pSeg[s + 6], pSeg[s + 7], pSeg[s + 8]); const q0x = T[0], q0y = T[1], q0z = T[2];
    rot(Q, b, pSeg[s + 9], pSeg[s + 10], pSeg[s + 11]); const vx = T[0] - q0x, vy = T[1] - q0y, vz = T[2] - q0z;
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
    const k = Math.min(deep, 0.004) / (give(a, rax, ray, raz, dx, dy, dz) + give(b, rbx, rby, rbz, dx, dy, dz));
    shove(a, rax, ray, raz, dx * k, dy * k, dz * k); shove(b, rbx, rby, rbz, -dx * k, -dy * k, -dz * k);
  }

  // ---- body against park ----
  const far3 = (x, y, z, r) => r < 0 || x * x + y * y + z * z > r * r;
  function findSurfaces(h) {
    for (let i = 0; i < n; i++) {
      const k = i * 3, sp = Math.sqrt(V[k] * V[k] + V[k + 1] * V[k + 1] + V[k + 2] * V[k + 2]) + REACH[i] * Math.sqrt(W[k] * W[k] + W[k + 1] * W[k + 1] + W[k + 2] * W[k + 2]);
      const need = sp * h * 1.3 + 0.01;
      if (far3(X[k] - farAt[k], X[k + 1] - farAt[k + 1], X[k + 2] - farAt[k + 2], farR[i] - need)) {
        ask[0] = farAt[k] = X[k]; ask[1] = farAt[k + 1] = X[k + 1]; ask[2] = farAt[k + 2] = X[k + 2];
        farR[i] = need * 4 + 0.08; near[i] = world.sphere(ask, REACH[i] + farR[i], hits) > 0 ? 1 : 0;
      }
    }
    for (let s = 0; s < m; s++) {
      const i = bBody[s], k = i * 3, s3 = s * 3;
      rot(Q, i, bAt[s3], bAt[s3 + 1], bAt[s3 + 2]);
      const rx = T[0], ry = T[1], rz = T[2], cx = C0[s3] = X[k] + rx, cy = C0[s3 + 1] = X[k + 1] + ry, cz = C0[s3 + 2] = X[k + 2] + rz;
      press[s] = 0;
      if (!near[i]) { pc[s] = 0; askR[s] = -1; continue; }
      const vx = V[k] + W[k + 1] * rz - W[k + 2] * ry, vy = V[k + 1] + W[k + 2] * rx - W[k] * rz, vz = V[k + 2] + W[k] * ry - W[k + 1] * rx;
      const need = Math.sqrt(vx * vx + vy * vy + vz * vz) * h * 1.3 + 0.006;
      if (!far3(cx - askAt[s3], cy - askAt[s3 + 1], cz - askAt[s3 + 2], askR[s] - need)) continue;
      ask[0] = askAt[s3] = cx; ask[1] = askAt[s3 + 1] = cy; ask[2] = askAt[s3 + 2] = cz; askR[s] = need * 2.2 + 0.012;
      const R = bR[s] + askR[s], c = world.sphere(ask, R, hits);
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
    const s3 = s * 3, i = bBody[s]; rot(Q, i, bAt[s3], bAt[s3 + 1], bAt[s3 + 2]);
    const cx = X[i * 3] + T[0], cy = X[i * 3 + 1] + T[1], cz = X[i * 3 + 2] + T[2];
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
  function touch(s, i, o, nx, ny, nz, D, mat, h) {
    const s3 = s * 3, k = i * 3, r = bR[s];
    rot(Q, i, bAt[s3], bAt[s3 + 1], bAt[s3 + 2]);
    const lx = T[0], ly = T[1], lz = T[2];
    const sep = nx * (X[k] + lx) + ny * (X[k + 1] + ly) + nz * (X[k + 2] + lz) - D - r;
    if (sep >= 0) return;
    const sep0 = nx * C0[s3] + ny * C0[s3 + 1] + nz * C0[s3 + 2] - D - r;
    const want = sep0 >= 0 ? 0 : Math.min(0, sep0 + OUT_V * h), deep = want - sep;
    if (deep <= 0) return;
    const rx = lx - nx * r, ry = ly - ny * r, rz = lz - nz * r;
    // where this spot of the body was at the start of the slice, before we push
    unrot(Q, i, rx, ry, rz); rot(Q0, i, T[0], T[1], T[2]);
    let sx = X[k] + rx - X0[k] - T[0], sy = X[k + 1] + ry - X0[k + 1] - T[1], sz = X[k + 2] + rz - X0[k + 2] - T[2];
    const into = -(sx * nx + sy * ny + sz * nz) / h;
    if (o >= 0) { hitOn[o] = 1; if (into > hitV[o]) hitV[o] = into; }
    if (into > S.hard) S.hard = into;
    if (S.time - touchT[s] > 0.12 && into > S.hit.v) { const H = S.hit; H.v = into; H.ball = s; H.mat = mat; H.p[0] = X[k] + rx; H.p[1] = X[k + 1] + ry; H.p[2] = X[k + 2] + rz; }
    touchT[s] = S.time;
    const ln = deep / give(i, rx, ry, rz, nx, ny, nz);
    shove(i, rx, ry, rz, nx * ln, ny * ln, nz * ln);
    press[s] += ln / h; S.touching++;
    // rubbing: hold the spot where it was, as far as the pressure allows
    rot(Q, i, bAt[s3], bAt[s3 + 1], bAt[s3 + 2]);
    const r2x = T[0] - nx * r, r2y = T[1] - ny * r, r2z = T[2] - nz * r;
    unrot(Q, i, r2x, r2y, r2z); rot(Q0, i, T[0], T[1], T[2]);
    sx = X[k] + r2x - X0[k] - T[0]; sy = X[k + 1] + r2y - X0[k + 1] - T[1]; sz = X[k + 2] + r2z - X0[k + 2] - T[2];
    let d = sx * nx + sy * ny + sz * nz; sx -= nx * d; sy -= ny * d; sz -= nz * d;
    if (bWheel[s]) {
      rot(Q, i, bAxle[s3], bAxle[s3 + 1], bAxle[s3 + 2]);
      const ax = T[0], ay = T[1], az = T[2], up = ax * nx + ay * ny + az * nz;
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
    const x = sx / l, y = sy / l, z = sz / l, k = Math.min(l / give(i, rx, ry, rz, x, y, z), most);
    shove(i, rx, ry, rz, -x * k, -y * k, -z * k);
  }
  function solveTouches(h, down) {
    for (let q = 0; q < m; q++) {
      const s = down ? m - 1 - q : q, i = bBody[s];
      if (resOn[s]) touch(s, i, -1, resN[s * 3], resN[s * 3 + 1], resN[s * 3 + 2], resD[s], null, h);
      if (!ghost[i]) for (let e = pc[s] - 1; e >= 0; e--) { const o = s * PLANES + e; touch(s, i, o, pn[o * 3], pn[o * 3 + 1], pn[o * 3 + 2], pd[o], pm[o], h); }
    }
  }
  function solveBounce() { // gives back a part of the speed a spot came in with
    for (let s = 0; s < m; s++) for (let e = 0; e < pc[s]; e++) {
      const o = s * PLANES + e; if (!hitOn[o] || hitV[o] < 0.7) continue;
      const i = bBody[s], k = i * 3, nx = pn[o * 3], ny = pn[o * 3 + 1], nz = pn[o * 3 + 2], r = bR[s];
      rot(Q, i, bAt[s * 3], bAt[s * 3 + 1], bAt[s * 3 + 2]);
      const rx = T[0] - nx * r, ry = T[1] - ny * r, rz = T[2] - nz * r;
      const v = (V[k] + W[k + 1] * rz - W[k + 2] * ry) * nx + (V[k + 1] + W[k + 2] * rx - W[k] * rz) * ny + (V[k + 2] + W[k] * ry - W[k + 1] * rx) * nz;
      const add = hitV[o] * bounce - v; if (add <= 0) continue;
      const p = add / give(i, rx, ry, rz, nx, ny, nz);
      V[k] += nx * p * iM[i]; V[k + 1] += ny * p * iM[i]; V[k + 2] += nz * p * iM[i];
      inertia(i, (ry * nz - rz * ny) * p, (rz * nx - rx * nz) * p, (rx * ny - ry * nx) * p);
      W[k] += T[0]; W[k + 1] += T[1]; W[k + 2] += T[2];
    }
  }

  /** A muscle (or a stiff joint): makes body b turn against its parent a at speed w (world, rad/s),
   *  with no more than `most` newton metres, and more when it is off by a lot (flesh is thick). */
  S.muscle = (a, b, wx, wy, wz, most, thick, h) => {
    const a3 = a * 3, b3 = b * 3;
    let x = wx - W[b3] + W[a3], y = wy - W[b3 + 1] + W[a3 + 1], z = wz - W[b3 + 2] + W[a3 + 2];
    const l = Math.sqrt(x * x + y * y + z * z); if (l < 1e-6) return;
    x /= l; y /= l; z /= l;
    inertia(a, x, y, z); const ax = T[0], ay = T[1], az = T[2];
    inertia(b, x, y, z); const bx = T[0], by = T[1], bz = T[2];
    const k = Math.min(l / ((ax + bx) * x + (ay + by) * y + (az + bz) * z), (most + thick * l) * h);
    W[a3] -= ax * k; W[a3 + 1] -= ay * k; W[a3 + 2] -= az * k; W[b3] += bx * k; W[b3 + 1] += by * k; W[b3 + 2] += bz * k;
  };
  /** Turns one body towards spin w with at most `most` newton metres from outside (balance). */
  S.steady = (i, wx, wy, wz, most, h) => {
    const k = i * 3; let x = wx - W[k], y = wy - W[k + 1], z = wz - W[k + 2];
    const l = Math.sqrt(x * x + y * y + z * z); if (l < 1e-6) return;
    x /= l; y /= l; z /= l; inertia(i, x, y, z);
    const p = Math.min(l / (T[0] * x + T[1] * y + T[2] * z), most * h);
    W[k] += T[0] * p; W[k + 1] += T[1] * p; W[k + 2] += T[2] * p;
  };
  /** Speed of the spot r (world, from the middle) of body i in direction d; how easily it gives way there; a knock of k there. */
  S.speedAt = (i, r, d) => { const k = i * 3; return (V[k] + W[k + 1] * r[2] - W[k + 2] * r[1]) * d[0] + (V[k + 1] + W[k + 2] * r[0] - W[k] * r[2]) * d[1] + (V[k + 2] + W[k] * r[1] - W[k + 1] * r[0]) * d[2]; };
  S.giveAt = (i, r, d) => give(i, r[0], r[1], r[2], d[0], d[1], d[2]);
  S.knock = (i, r, d, p) => {
    const k = i * 3, im = iM[i] * p; V[k] += d[0] * im; V[k + 1] += d[1] * im; V[k + 2] += d[2] * im;
    inertia(i, (r[1] * d[2] - r[2] * d[1]) * p, (r[2] * d[0] - r[0] * d[2]) * p, (r[0] * d[1] - r[1] * d[0]) * p); W[k] += T[0]; W[k + 1] += T[1]; W[k + 2] += T[2];
  };
  S.axis = (i, v, out) => { rot(Q, i, v[0], v[1], v[2]); out[0] = T[0]; out[1] = T[1]; out[2] = T[2]; return out; };
  S.back = (i, v, out) => { unrot(Q, i, v[0], v[1], v[2]); out[0] = T[0]; out[1] = T[1]; out[2] = T[2]; return out; };
  S.clearHit = () => { S.hit.v = 0; S.hit.ball = -1; };
  /** Forget everything remembered about the surroundings (after being put somewhere else). */
  S.reset = () => { ghost.fill(0); askR.fill(-1); farR.fill(-1); near.fill(0); pc.fill(0); resOn.fill(0); touchT.fill(-9); press.fill(0); S.time = 0; S.touching = 0; S.scrape = 0; S.hard = 0; S.clearHit(); };
  S.lastTouch = touchT;

  /** One slice of time. drag: share of speed lost to the air per second. */
  S.slice = (h, drag, spinDrag) => {
    S.time += h;
    findSurfaces(h);
    X0.set(X); Q0.set(Q); S.touching = 0; S.scrape = 0;
    if (bounce) { hitOn.fill(0); hitV.fill(0); }
    const kv = 1 - drag * h, kw = 1 - spinDrag * h;
    for (let i = 0; i < n; i++) {
      const k = i * 3;
      V[k] *= kv; V[k + 1] = V[k + 1] * kv - 9.81 * h; V[k + 2] *= kv; W[k] *= kw; W[k + 1] *= kw; W[k + 2] *= kw;
      let l = Math.sqrt(V[k] * V[k] + V[k + 1] * V[k + 1] + V[k + 2] * V[k + 2]); if (l > MAX_V) { l = MAX_V / l; V[k] *= l; V[k + 1] *= l; V[k + 2] *= l; }
      l = Math.sqrt(W[k] * W[k] + W[k + 1] * W[k + 1] + W[k + 2] * W[k + 2]); if (l > MAX_W) { l = MAX_W / l; W[k] *= l; W[k + 1] *= l; W[k + 2] *= l; }
      X[k] += V[k] * h; X[k + 1] += V[k + 1] * h; X[k + 2] += V[k + 2] * h;
      addTurn(Q, i, W[k] * h, W[k + 1] * h, W[k + 2] * h);
    }
    for (let j = 0; j < nj; j++) { solveJoint(j); solveLimit(j); }
    for (let i = 0; i < np; i++) solvePair(i);
    solveTouches(h, false);
    // Once more from the hands and feet inwards; a hard knock needs a few more rounds to reach the whole body.
    if (nj) for (let k = S.hard > 5 ? 3 : 1; k > 0; k--) { for (let j = nj - 1; j >= 0; j--) solveJoint(j); if (k > 1) for (let j = 0; j < nj; j++) solveJoint(j); solveTouches(h, true); }
    S.hard *= 0.9;
    const f = 1 / h;
    for (let i = 0; i < n; i++) {
      const k = i * 3, q = i * 4;
      V[k] = (X[k] - X0[k]) * f; V[k + 1] = (X[k + 1] - X0[k + 1]) * f; V[k + 2] = (X[k + 2] - X0[k + 2]) * f;
      const ax = Q[q], ay = Q[q + 1], az = Q[q + 2], aw = Q[q + 3], bx = -Q0[q], by = -Q0[q + 1], bz = -Q0[q + 2], bw = Q0[q + 3];
      let x = aw * bx + ax * bw + ay * bz - az * by, y = aw * by - ax * bz + ay * bw + az * bx, z = aw * bz + ax * by - ay * bx + az * bw;
      const w = aw * bw - ax * bx - ay * by - az * bz, g = w < 0 ? -2 * f : 2 * f;
      W[k] = x * g; W[k + 1] = y * g; W[k + 2] = z * g;
    }
    if (bounce) solveBounce();
  };
  /** How far apart joint j has been pulled (metres), for tests. */
  S.gap = j => {
    const a = jP[j], b = jC[j], j3 = j * 3; rot(Q, a, S.anchors[j3], S.anchors[j3 + 1], S.anchors[j3 + 2]); const x = X[a * 3] + T[0], y = X[a * 3 + 1] + T[1], z = X[a * 3 + 2] + T[2];
    rot(Q, b, jOut[j3], jOut[j3 + 1], jOut[j3 + 2]); return Math.hypot(x - X[b * 3] - T[0], y - X[b * 3 + 1] - T[1], z - X[b * 3 + 2] - T[2]);
  };
  return S;
}
