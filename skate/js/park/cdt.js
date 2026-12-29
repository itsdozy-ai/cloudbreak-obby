// Cuts a flat shape into well formed triangles (constrained Delaunay). Points go in one by one,
// then the edges that must exist are forced in by flipping the ones that cross them.
export class CDT {
  /** All points must lie inside the box [x0,y0,x1,y1]. */
  constructor(x0, y0, x1, y1) {
    const w = Math.max(x1 - x0, y1 - y0, 1e-3), cx = (x0 + x1) / 2, cy = (y0 + y1) / 2;
    this.X = [cx - 30.1 * w, cx + 30.7 * w, cx + 0.31 * w]; this.Y = [cy - 20.3 * w, cy - 20.9 * w, cy + 33.3 * w];
    this.V = [0, 1, 2]; this.N = [-1, -1, -1]; // corners, and the neighbour across from each corner
    this.at = [0, 0, 0]; // for every point, one triangle that uses it
    this.last = 0; this.hard = new Set();
  }
  key(a, b) { return a < b ? a * 1048576 + b : b * 1048576 + a; }
  orient(a, b, c) { const { X, Y } = this; return (X[b] - X[a]) * (Y[c] - Y[a]) - (Y[b] - Y[a]) * (X[c] - X[a]); }
  /** How far c lies from the line a-b. */
  off(a, b, c) { const { X, Y } = this, dx = X[b] - X[a], dy = Y[b] - Y[a]; return this.orient(a, b, c) / Math.sqrt(dx * dx + dy * dy); }
  inCircle(a, b, c, d) {
    const { X, Y } = this, ax = X[a] - X[d], ay = Y[a] - Y[d], bx = X[b] - X[d], by = Y[b] - Y[d], cx = X[c] - X[d], cy = Y[c] - Y[d];
    const A = ax * ax + ay * ay, B = bx * bx + by * by, C = cx * cx + cy * cy;
    const v = A * (bx * cy - by * cx) - B * (ax * cy - ay * cx) + C * (ax * by - ay * bx);
    return v > 1e-9 * (A + B + C) * Math.sqrt(A * B + 1e-12);
  }
  set(t, a, b, c, na, nb, nc) { const i = t * 3, { V, N, at } = this; V[i] = a; V[i + 1] = b; V[i + 2] = c; N[i] = na; N[i + 1] = nb; N[i + 2] = nc; at[a] = at[b] = at[c] = t; }
  relink(t, from, to) { if (t < 0) return; const i = t * 3, N = this.N; for (let k = 0; k < 3; k++) if (N[i + k] === from) { N[i + k] = to; return; } }
  /** Adds a point and gives its number. */
  add(x, y) {
    const { X, Y, V, N } = this, p = X.length; X.push(x); Y.push(y); this.at.push(0);
    let t = this.last, guard = 0, edge = -1;
    walk: for (; ;) {
      if (guard++ > 100000) throw new Error('cdt: lost at ' + x + ',' + y);
      const i = t * 3; edge = -1;
      for (let k = 0; k < 3; k++) {
        const a = V[i + (k + 1) % 3], b = V[i + (k + 2) % 3], o = this.off(a, b, p);
        if (o < -1e-7) { t = N[i + k]; continue walk; }
        if (o < 1e-7) edge = k;
      }
      break;
    }
    const i = t * 3, stack = [];
    if (edge < 0) {
      const [a, b, c] = [V[i], V[i + 1], V[i + 2]], [na, nb, nc] = [N[i], N[i + 1], N[i + 2]], t1 = V.length / 3, t2 = t1 + 1;
      this.set(t, p, b, c, na, t1, t2); this.set(t1, p, c, a, nb, t2, t); this.set(t2, p, a, b, nc, t, t1);
      this.relink(nb, t, t1); this.relink(nc, t, t2); stack.push(t, t1, t2);
    } else {
      const a = V[i + edge], b = V[i + (edge + 1) % 3], c = V[i + (edge + 2) % 3], na = N[i + edge], nb = N[i + (edge + 1) % 3], nc = N[i + (edge + 2) % 3];
      const j = na * 3, m = V[j] !== b && V[j] !== c ? 0 : V[j + 1] !== b && V[j + 1] !== c ? 1 : 2, d = V[j + m];
      const nB = N[j + (V[j + (m + 1) % 3] === b ? (m + 1) % 3 : (m + 2) % 3)], nC = N[j + (V[j + (m + 1) % 3] === c ? (m + 1) % 3 : (m + 2) % 3)]; // across from b, from c
      const t1 = V.length / 3, t2 = t1 + 1;
      this.set(t, p, c, a, nb, t1, na); this.set(t1, p, a, b, nc, t2, t); this.set(t2, p, b, d, nC, na, t1); this.set(na, p, d, c, nB, t, t2);
      this.relink(nc, t, t1); this.relink(nC, na, t2); stack.push(t, t1, t2, na);
      const kk = this.key(b, c); if (this.hard.has(kk)) { this.hard.delete(kk); this.hard.add(this.key(b, p)); this.hard.add(this.key(p, c)); }
    }
    while (stack.length) {
      const s = stack.pop(), n = N[s * 3]; if (n < 0) continue; // p is always corner 0
      const b = V[s * 3 + 1], c = V[s * 3 + 2], j = n * 3, m = V[j] !== b && V[j] !== c ? 0 : V[j + 1] !== b && V[j + 1] !== c ? 1 : 2, d = V[j + m];
      if (this.hard.has(this.key(b, c)) || !this.inCircle(p, b, c, d)) continue;
      const nb = N[s * 3 + 1], nc = N[s * 3 + 2], ob = N[j + (V[j + (m + 1) % 3] === b ? (m + 1) % 3 : (m + 2) % 3)], oc = N[j + (V[j + (m + 1) % 3] === c ? (m + 1) % 3 : (m + 2) % 3)];
      this.set(s, p, b, d, oc, n, nc); this.set(n, p, d, c, ob, nb, s);
      this.relink(oc, n, s); this.relink(nb, s, n); stack.push(s, n);
    }
    this.last = t; return p;
  }
  /** The triangles round point a. */
  around(a) {
    const { V, N } = this, out = [], t0 = this.at[a]; let t = t0;
    do { out.push(t); const k = V[t * 3] === a ? 0 : V[t * 3 + 1] === a ? 1 : 2; t = N[t * 3 + (k + 1) % 3]; } while (t !== t0 && t >= 0);
    if (t < 0) { t = t0; for (; ;) { const k = V[t * 3] === a ? 0 : V[t * 3 + 1] === a ? 1 : 2; t = N[t * 3 + (k + 2) % 3]; if (t < 0) break; out.push(t); } }
    return out;
  }
  /** Makes sure the edge a-b exists. `via` is called with every point it runs through on the way. */
  force(a, b, via) {
    const { V, N, X, Y } = this;
    if (a === b) return;
    const cross = []; let t = -1, l, r;
    for (const s of this.around(a)) {
      const k = V[s * 3] === a ? 0 : V[s * 3 + 1] === a ? 1 : 2, p = V[s * 3 + (k + 1) % 3], q = V[s * 3 + (k + 2) % 3];
      if (p === b || q === b) { this.hard.add(this.key(a, b)); return; }
      for (const m of [p, q]) if (Math.abs(this.off(a, b, m)) < 1e-6 && (X[m] - X[a]) * (X[b] - X[a]) + (Y[m] - Y[a]) * (Y[b] - Y[a]) > 0) { this.hard.add(this.key(a, m)); via && via(a, m, b); return this.force(m, b, via); }
      if (this.orient(a, b, p) < 0 && this.orient(a, b, q) > 0) { t = s; r = p; l = q; }
    }
    if (t < 0) throw new Error(`cdt: no way from ${X[a]},${Y[a]} to ${X[b]},${Y[b]}`);
    for (; ;) {
      cross.push([r, l]);
      const k = V[t * 3] !== r && V[t * 3] !== l ? 0 : V[t * 3 + 1] !== r && V[t * 3 + 1] !== l ? 1 : 2; t = N[t * 3 + k];
      const m = V[t * 3] !== r && V[t * 3] !== l ? V[t * 3] : V[t * 3 + 1] !== r && V[t * 3 + 1] !== l ? V[t * 3 + 1] : V[t * 3 + 2];
      if (m === b) break;
      if (Math.abs(this.off(a, b, m)) < 1e-6) { via && via(a, m, b); this.force(a, m, via); return this.force(m, b, via); }
      if (this.orient(a, b, m) < 0) r = m; else l = m;
    }
    let guard = 0;
    while (cross.length) {
      if (guard++ > 1e5) throw new Error('cdt: cannot force an edge');
      const [p, q] = cross.shift();
      if (this.hard.has(this.key(p, q))) throw new Error(`cdt: two hard edges cross near ${X[p]},${Y[p]} - ${X[q]},${Y[q]} / ${X[a]},${Y[a]} - ${X[b]},${Y[b]}`);
      let s = -1; for (const c of this.around(p)) { const k = V[c * 3] === p ? 0 : V[c * 3 + 1] === p ? 1 : 2; if (V[c * 3 + (k + 1) % 3] === q) s = c; }
      const i = s * 3, k = V[i] === p ? 2 : V[i + 1] === p ? 0 : 1, e = V[i + k], n = N[i + k], j = n * 3, m = V[j] !== p && V[j] !== q ? 0 : V[j + 1] !== p && V[j + 1] !== q ? 1 : 2, d = V[j + m];
      // s = e,p,q and n = d,q,p. Flip only when the four points bulge outwards.
      if (!(this.orient(e, p, d) > 0 && this.orient(e, d, q) > 0)) { cross.push([p, q]); continue; }
      const nq = N[i + (k + 2) % 3], np = N[i + (k + 1) % 3], mq = N[j + (m + 1) % 3], mp = N[j + (m + 2) % 3]; // across q (e-p), p (q-e), q (p-d), p (d-q)
      this.set(s, e, p, d, mq, n, nq); this.set(n, e, d, q, mp, np, s); this.relink(mq, n, s); this.relink(np, s, n);
      const o1 = this.orient(a, b, e), o2 = this.orient(a, b, d);
      if (e !== a && e !== b && d !== a && d !== b && (o1 > 0) !== (o2 > 0)) cross.push([e, d]);
    }
    this.hard.add(this.key(a, b));
  }
}
