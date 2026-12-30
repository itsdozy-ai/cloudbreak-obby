// The solid world: quick questions about the park's triangles and its grindable edges.
// Triangles sit in a tree of boxes (each box split in two where it saves the most work), kept in
// flat typed arrays so that a ray makes no garbage. Edges are measured along their length once.

const LEAF = 4, BINS = 12;

/** solid: {pos, nor, index, mat, mats}; edges: as in the contract. */
export function createWorld(solid, edges = []) {
  const { pos, nor, index } = solid, count = index.length / 3 | 0;
  const mats = solid.mats || ['concrete'], matOf = solid.mat || new Uint8Array(count);

  // --- one block of 9 numbers for each triangle: corner, side 1, side 2; and its flat normal
  const ready = solid.tree || null, pause = solid.pause || null; // a tree made beforehand, and a way to take a breath while loading
  const T = new Float64Array(count * 9); if (pause) pause(0); const F = new Float64Array(count * 3);
  // middles and sides of the triangles' boxes: only needed to grow the tree
  const some = ready ? 0 : count, cx = new Float32Array(some), cy = new Float32Array(some), cz = new Float32Array(some), lo = new Float32Array(some * 3), hi = new Float32Array(some * 3);
  let used = 0, order = ready ? ready.order : new Uint32Array(count);
  for (let i = 0; i < count; i++) {
    if (pause && i % 1000 === 0) pause(i / count);
    const f = i * 3, k = i * 9, a = index[f] * 3, b = index[f + 1] * 3, c = index[f + 2] * 3;
    const px = pos[a], py = pos[a + 1], pz = pos[a + 2], qx = pos[b], qy = pos[b + 1], qz = pos[b + 2], rx = pos[c], ry = pos[c + 1], rz = pos[c + 2];
    const ux = qx - px, uy = qy - py, uz = qz - pz, vx = rx - px, vy = ry - py, vz = rz - pz;
    T[k] = px; T[k + 1] = py; T[k + 2] = pz; T[k + 3] = ux; T[k + 4] = uy; T[k + 5] = uz; T[k + 6] = vx; T[k + 7] = vy; T[k + 8] = vz;
    let x = uy * vz - uz * vy, y = uz * vx - ux * vz, z = ux * vy - uy * vx;
    const l = Math.hypot(x, y, z);
    if (!(l > 1e-10)) continue; // a sliver with no area
    x /= l; y /= l; z /= l;
    // The drawn normals say which side is outside, whatever way round the corners go.
    if (nor && x * (nor[a] + nor[b] + nor[c]) + y * (nor[a + 1] + nor[b + 1] + nor[c + 1]) + z * (nor[a + 2] + nor[b + 2] + nor[c + 2]) < 0) { x = -x; y = -y; z = -z; }
    F[f] = x; F[f + 1] = y; F[f + 2] = z;
    if (!ready) {
      lo[f] = Math.min(px, qx, rx); lo[f + 1] = Math.min(py, qy, ry); lo[f + 2] = Math.min(pz, qz, rz); hi[f] = Math.max(px, qx, rx); hi[f + 1] = Math.max(py, qy, ry); hi[f + 2] = Math.max(pz, qz, rz);
      cx[i] = (lo[f] + hi[f]) / 2; cy[i] = (lo[f + 1] + hi[f + 1]) / 2; cz[i] = (lo[f + 2] + hi[f + 2]) / 2; order[used] = i;
    }
    used++;
  }

  // --- the tree
  const maxNodes = ready ? 1 : Math.max(1, used * 2);
  const box = ready ? ready.box : new Float32Array(maxNodes * 6), first = ready ? ready.first : new Int32Array(maxNodes), many = ready ? ready.many : new Int32Array(maxNodes);
  let nodes = 1;
  const mid = [cx, cy, cz];
  const binLo = new Float64Array(BINS * 3), binHi = new Float64Array(BINS * 3), binN = new Int32Array(BINS), rightA = new Float64Array(BINS);
  const area = (a, b, c) => a < 0 ? 0 : a * b + b * c + c * a;
  function fit(n, s, e) {
    let a = Infinity, b = Infinity, c = Infinity, x = -Infinity, y = -Infinity, z = -Infinity;
    for (let i = s; i < e; i++) { const t = order[i] * 3; a = Math.min(a, lo[t]); b = Math.min(b, lo[t + 1]); c = Math.min(c, lo[t + 2]); x = Math.max(x, hi[t]); y = Math.max(y, hi[t + 1]); z = Math.max(z, hi[t + 2]); }
    const k = n * 6, g = 1e-4; box[k] = a - g; box[k + 1] = b - g; box[k + 2] = c - g; box[k + 3] = x + g; box[k + 4] = y + g; box[k + 5] = z + g;
  }
  const todo = ready ? [] : [[0, 0, used]];
  while (todo.length) {
    const [n, s, e] = todo.pop();
    fit(n, s, e);
    if (e - s <= LEAF) { first[n] = s; many[n] = e - s; continue; }
    let best = Infinity, axis = -1, cut = 0;
    for (let ax = 0; ax < 3; ax++) {
      const m = mid[ax]; let a = Infinity, b = -Infinity;
      for (let i = s; i < e; i++) { const v = m[order[i]]; if (v < a) a = v; if (v > b) b = v; }
      if (b - a < 1e-5) continue;
      const k = BINS / (b - a);
      binN.fill(0); binLo.fill(Infinity); binHi.fill(-Infinity);
      for (let i = s; i < e; i++) {
        const t = order[i], q = Math.min(BINS - 1, (m[t] - a) * k | 0); binN[q]++;
        for (let j = 0; j < 3; j++) { if (lo[t * 3 + j] < binLo[q * 3 + j]) binLo[q * 3 + j] = lo[t * 3 + j]; if (hi[t * 3 + j] > binHi[q * 3 + j]) binHi[q * 3 + j] = hi[t * 3 + j]; }
      }
      const l = [Infinity, Infinity, Infinity], h = [-Infinity, -Infinity, -Infinity]; let c = 0;
      for (let q = BINS - 1; q > 0; q--) { c += binN[q]; for (let j = 0; j < 3; j++) { l[j] = Math.min(l[j], binLo[q * 3 + j]); h[j] = Math.max(h[j], binHi[q * 3 + j]); } rightA[q] = c * area(h[0] - l[0], h[1] - l[1], h[2] - l[2]); }
      l.fill(Infinity); h.fill(-Infinity); c = 0;
      for (let q = 0; q < BINS - 1; q++) {
        c += binN[q]; for (let j = 0; j < 3; j++) { l[j] = Math.min(l[j], binLo[q * 3 + j]); h[j] = Math.max(h[j], binHi[q * 3 + j]); }
        const cost = c * area(h[0] - l[0], h[1] - l[1], h[2] - l[2]) + rightA[q + 1];
        if (c > 0 && c < e - s && cost < best) { best = cost; axis = ax; cut = a + (q + 1) / k; }
      }
    }
    let i = s, j = e - 1;
    if (axis >= 0) { const m = mid[axis]; while (i <= j) { if (m[order[i]] < cut) i++; else { const t = order[i]; order[i] = order[j]; order[j] = t; j--; } } }
    if (i <= s || i >= e) i = (s + e) >> 1;
    const c = nodes; nodes += 2;
    first[n] = c; many[n] = 0;
    todo.push([c, s, i], [c + 1, i, e]);
  }

  const stack = new Int32Array(128);
  /** Where the last cast landed. Copy what you need: the next cast writes over it. */
  const hit = { t: 0, x: 0, y: 0, z: 0, nx: 0, ny: 1, nz: 0, fx: 0, fy: 1, fz: 0, tri: -1, mat: 'concrete' };

  /** First triangle whose outer side meets the ray (d one long). True when there is one; see `hit`. */
  function cast(ox, oy, oz, dx, dy, dz, max) {
    if (!used) return false;
    const ix = 1 / (dx || 1e-12), iy = 1 / (dy || 1e-12), iz = 1 / (dz || 1e-12);
    const ax = ix > 0 ? 0 : 3, ay = iy > 0 ? 1 : 4, az = iz > 0 ? 2 : 5, bx = 3 - ax, by = 5 - ay, bz = 7 - az; // the sides of a box the ray comes in and goes out by
    let top = 0, n = 0, bt = max, bi = -1, bu = 0, bv = 0;
    for (;;) {
      if (many[n] > 0) {
        const from = first[n], till = from + many[n];
        for (let i = from; i < till; i++) {
          const t = order[i], f = t * 3;
          if (dx * F[f] + dy * F[f + 1] + dz * F[f + 2] >= -1e-7) continue; // seen from behind
          const k = t * 9, ux = T[k + 3], uy = T[k + 4], uz = T[k + 5], cxx = T[k + 6], cyy = T[k + 7], czz = T[k + 8];
          const px = dy * czz - dz * cyy, py = dz * cxx - dx * czz, pz = dx * cyy - dy * cxx;
          const det = ux * px + uy * py + uz * pz;
          if (det < 1e-14 && det > -1e-14) continue;
          const q = 1 / det, sx = ox - T[k], sy = oy - T[k + 1], sz = oz - T[k + 2];
          const u = (sx * px + sy * py + sz * pz) * q;
          if (u < -1e-5 || u > 1.00001) continue;
          const qx = sy * uz - sz * uy, qy = sz * ux - sx * uz, qz = sx * uy - sy * ux;
          const v = (dx * qx + dy * qy + dz * qz) * q;
          if (v < -1e-5 || u + v > 1.00001) continue;
          const d = (cxx * qx + cyy * qy + czz * qz) * q;
          if (d >= 0 && d < bt) { bt = d; bi = t; bu = u; bv = v; }
        }
        if (top === 0) break;
        top--; n = stack[top]; continue;
      }
      // both halves: the nearer first. Each is tested axis by axis, and most are out after the first.
      const a = first[n], b = a + 1, k = a * 6, q = k + 6; let ta = Infinity, tb = Infinity;
      {
        let s = (box[k + ax] - ox) * ix, e = (box[k + bx] - ox) * ix; if (s < 0) s = 0; if (e > bt) e = bt;
        if (s <= e) {
          const y0 = (box[k + ay] - oy) * iy, y1 = (box[k + by] - oy) * iy; if (y0 > s) s = y0; if (y1 < e) e = y1;
          if (s <= e) { const z0 = (box[k + az] - oz) * iz, z1 = (box[k + bz] - oz) * iz; if (z0 > s) s = z0; if (z1 < e) e = z1; if (s <= e) ta = s; }
        }
      }
      {
        let s = (box[q + ax] - ox) * ix, e = (box[q + bx] - ox) * ix; if (s < 0) s = 0; if (e > bt) e = bt;
        if (s <= e) {
          const y0 = (box[q + ay] - oy) * iy, y1 = (box[q + by] - oy) * iy; if (y0 > s) s = y0; if (y1 < e) e = y1;
          if (s <= e) { const z0 = (box[q + az] - oz) * iz, z1 = (box[q + bz] - oz) * iz; if (z0 > s) s = z0; if (z1 < e) e = z1; if (s <= e) tb = s; }
        }
      }
      if (ta === Infinity && tb === Infinity) { if (top === 0) break; top--; n = stack[top]; }
      else if (ta <= tb) { if (tb !== Infinity) { stack[top] = b; top++; } n = a; }
      else { if (ta !== Infinity) { stack[top] = a; top++; } n = b; }
    }
    if (bi < 0) return false;
    const f = bi * 3, h = hit;
    h.t = bt; h.tri = bi; h.mat = mats[matOf[bi]] || 'concrete';
    h.x = ox + dx * bt; h.y = oy + dy * bt; h.z = oz + dz * bt;
    h.fx = F[f]; h.fy = F[f + 1]; h.fz = F[f + 2];
    smoothNormal(bi, bu, bv);
    return true;
  }
  function smoothNormal(tri, u, v) {
    const h = hit;
    if (!nor) { h.nx = h.fx; h.ny = h.fy; h.nz = h.fz; return; }
    const a = index[tri * 3] * 3, b = index[tri * 3 + 1] * 3, c = index[tri * 3 + 2] * 3, w = 1 - u - v;
    const x = nor[a] * w + nor[b] * u + nor[c] * v, y = nor[a + 1] * w + nor[b + 1] * u + nor[c + 1] * v, z = nor[a + 2] * w + nor[b + 2] * u + nor[c + 2] * v;
    const l = Math.hypot(x, y, z);
    // A smooth normal that strays far from the flat one is a drawing trick, not a surface.
    if (l < 1e-6 || (x * h.fx + y * h.fy + z * h.fz) / l < 0.6) { h.nx = h.fx; h.ny = h.fy; h.nz = h.fz; return; }
    h.nx = x / l; h.ny = y / l; h.nz = z / l;
  }
  function ray(o, d, max = 1000) {
    if (!cast(o[0], o[1], o[2], d[0], d[1], d[2], max)) return null;
    const h = hit; return { t: h.t, p: [h.x, h.y, h.z], n: [h.nx, h.ny, h.nz], face: [h.fx, h.fy, h.fz], mat: h.mat };
  }

  // --- balls
  /** Nearest point of triangle t to x,y,z, and whether that point lies inside it, not on its rim. @inline */
  function closest(t, x, y, z) {
    const k = t * 9, ax = T[k], ay = T[k + 1], az = T[k + 2], ux = T[k + 3], uy = T[k + 4], uz = T[k + 5], vx = T[k + 6], vy = T[k + 7], vz = T[k + 8];
    const px = x - ax, py = y - ay, pz = z - az;
    const d1 = ux * px + uy * py + uz * pz, d2 = vx * px + vy * py + vz * pz;
    let s = 0, w = 0, inside = false;
    if (d1 > 0 || d2 > 0) {
      const uu = ux * ux + uy * uy + uz * uz, uv = ux * vx + uy * vy + uz * vz, vv = vx * vx + vy * vy + vz * vz;
      const d3 = d1 - uu, d4 = d2 - uv, d5 = d1 - uv, d6 = d2 - vv;
      if (d3 >= 0 && d4 <= d3) s = 1; else if (d6 >= 0 && d5 <= d6) w = 1; else {
        const vc = d1 * d4 - d3 * d2, vb = d5 * d2 - d1 * d6, va = d3 * d6 - d5 * d4;
        if (vc <= 0 && d1 >= 0 && d3 <= 0) s = d1 / (d1 - d3);
        else if (vb <= 0 && d2 >= 0 && d6 <= 0) w = d2 / (d2 - d6);
        else if (va <= 0 && d4 - d3 >= 0 && d5 - d6 >= 0) { w = (d4 - d3) / ((d4 - d3) + (d5 - d6)); s = 1 - w; }
        else { const q = 1 / (va + vb + vc); s = vb * q; w = vc * q; inside = true; }
      }
    }
    return [ax + ux * s + vx * w, ay + uy * s + vy * w, az + uz * s + vz * w, inside];
  }
  /** Writes into `out` the last boxes of the tree (each holds a few triangles) that a cube around x,y,z reaches; gives how many. */
  function boxesNear(x, y, z, r, out) {
    const x0 = x - r, x1 = x + r, y0 = y - r, y1 = y + r, z0 = z - r, z1 = z + r;
    if (x1 < box[0] || x0 > box[3] || y1 < box[1] || y0 > box[4] || z1 < box[2] || z0 > box[5]) return 0;
    let n = 0, top = 0, c = 0;
    for (;;) {
      if (many[n] > 0) { out[c] = n; c++; } else {
        const a = first[n], b = a + 1, k = a * 6, q = k + 6;
        const inA = !(x1 < box[k] || x0 > box[k + 3] || y1 < box[k + 1] || y0 > box[k + 4] || z1 < box[k + 2] || z0 > box[k + 5]);
        if (!(x1 < box[q] || x0 > box[q + 3] || y1 < box[q + 1] || y0 > box[q + 4] || z1 < box[q + 2] || z0 > box[q + 5])) { if (inA) { stack[top] = a; top++; } n = b; continue; }
        if (inA) { n = a; continue; }
      }
      if (top === 0) return c;
      top--; n = stack[top];
    }
  }
  /** A corner of the park, for many small questions close together: `surround` finds the boxes within r of c once,
   *  and sphere() then looks through those alone as long as its ball stays among them. */
  const corner = () => ({ n: 0, boxes: [], x0: 1, x1: 0, y0: 1, y1: 0, z0: 1, z1: 0 });
  /** Gets a corner ready. True when a ball of that size touches anything. */
  function surround(o, c, r) {
    if (!used) return false;
    const x = c[0], y = c[1], z = c[2], boxes = o.boxes, count = boxesNear(x, y, z, r, boxes);
    o.n = count; o.x0 = x - r; o.x1 = x + r; o.y0 = y - r; o.y1 = y + r; o.z0 = z - r; o.z1 = z + r;
    for (let j = 0; j < count; j++) {
      const n = boxes[j], s = first[n], e = s + many[n];
      for (let i = s; i < e; i++) {
        const t = order[i], f = t * 3, k = t * 9, side = (x - T[k]) * F[f] + (y - T[k + 1]) * F[f + 1] + (z - T[k + 2]) * F[f + 2];
        if (side > r || side < -r * 0.6) continue;
        const [px, py, pz, inside] = closest(t, x, y, z);
        if (side < 0 ? inside : Math.hypot(x - px, y - py, z - pz) < r) return true;
      }
    }
    return false;
  }
  const spare = [], boxes = [];
  /** Everything a ball touches. Fills `hits` with {n, depth, mat, p} (objects are used again) and gives how many. */
  function sphere(c, r, hits = spare, among = null) {
    if (!used) return 0;
    const x = c[0], y = c[1], z = c[2], x0 = x - r, x1 = x + r, y0 = y - r, y1 = y + r, z0 = z - r, z1 = z + r;
    const known = among !== null && x0 >= among.x0 && x1 <= among.x1 && y0 >= among.y0 && y1 <= among.y1 && z0 >= among.z0 && z1 <= among.z1;
    const from = known ? among.boxes : boxes, m = known ? among.n : boxesNear(x, y, z, r, boxes);
    let count = 0, under = 0;
    for (let b = 0; b < m; b++) {
      const n = from[b];
      if (known) { const k = n * 6; if (x1 < box[k] || x0 > box[k + 3] || y1 < box[k + 1] || y0 > box[k + 4] || z1 < box[k + 2] || z0 > box[k + 5]) continue; }
      const s = first[n], e = s + many[n];
      for (let i = s; i < e; i++) {
        const t = order[i], f = t * 3, q = t * 9, side = (x - T[q]) * F[f] + (y - T[q + 1]) * F[f + 1] + (z - T[q + 2]) * F[f + 2];
        if (side > r || side < -r * 0.6) continue;
        const [px, py, pz, inside] = closest(t, x, y, z);
        let ex = x - px, ey = y - py, ez = z - pz, depth = 0; const d = Math.hypot(ex, ey, ez);
        if (side < 0) { if (!inside) continue; ex = F[f]; ey = F[f + 1]; ez = F[f + 2]; depth = r - side; } // the middle has gone under
        else { if (d >= r) continue; depth = r - d; if (d > 1e-6 && !inside) { ex /= d; ey /= d; ez /= d; } else { ex = F[f]; ey = F[f + 1]; ez = F[f + 2]; } }
        let h = null, same = false;
        for (let j = 0; j < count; j++) { h = hits[j]; const N = h.n; if (N[0] * ex + N[1] * ey + N[2] * ez > 0.996) { same = true; break; } }
        if (same) { if (depth <= h.depth) continue; if (h.inside) under--; }
        else { h = hits[count]; if (!h) { h = { n: [0, 0, 0], p: [0, 0, 0], depth: 0, mat: 'concrete', inside: false }; hits[count] = h; } count++; }
        const N = h.n, A = h.p; N[0] = ex; N[1] = ey; N[2] = ez; A[0] = px; A[1] = py; A[2] = pz; h.depth = depth; h.mat = mats[matOf[t]] || 'concrete'; h.inside = inside; if (inside) under++;
      }
    }
    // The rim of a neighbour that lies in the plane of a face already touched is not a touch of its own.
    if (under > 0 && under < count) for (let i = 0; i < count; i++) {
      const a = hits[i]; if (a.inside) continue;
      for (let j = 0; j < count; j++) {
        const b = hits[j]; if (i === j || !b.inside) continue;
        if (Math.abs((a.p[0] - b.p[0]) * b.n[0] + (a.p[1] - b.p[1]) * b.n[1] + (a.p[2] - b.p[2]) * b.n[2]) < 2e-3) { count--; hits[i] = hits[count]; hits[count] = a; i--; break; }
      }
    }
    return count;
  }

  // --- edges, measured
  if (pause) pause(1);
  const list = edges.map(measure).filter(e => e && e.length > 0.05), cells = new Map(), CELL = 2;
  for (const e of list) for (let i = 0; i < e.n; i++) {
    if (pause && i % 32 === 0) pause(1);
    const a = e.pts[i], b = e.pts[(i + 1) % e.pts.length];
    for (let x = Math.floor(Math.min(a[0], b[0]) / CELL); x <= Math.floor(Math.max(a[0], b[0]) / CELL); x++)
      for (let z = Math.floor(Math.min(a[2], b[2]) / CELL); z <= Math.floor(Math.max(a[2], b[2]) / CELL); z++) { const k = x * 4096 + z; if (!cells.has(k)) cells.set(k, []); cells.get(k).push(e, i); }
  }
  if (pause) pause(1);
  /** Edges within r of p, nearest first: [{edge, u, d, p}], u is metres along the edge. */
  function edgesNear(p, r) {
    const found = [], x = p[0], y = p[1], z = p[2], x1 = Math.floor((x + r) / CELL), z0 = Math.floor((z - r) / CELL), z1 = Math.floor((z + r) / CELL);
    for (let cx = Math.floor((x - r) / CELL); cx <= x1; cx++) for (let cz = z0; cz <= z1; cz++) {
      const c = cells.get(cx * 4096 + cz); if (!c) continue;
      for (let i = 0; i < c.length; i += 2) {
        const e = c[i], s = c[i + 1], a = e.pts[s], d = e.dir[s], l = e.cum[s + 1] - e.cum[s], ax = a[0], ay = a[1], az = a[2], dx = d[0], dy = d[1], dz = d[2];
        let t = (x - ax) * dx + (y - ay) * dy + (z - az) * dz; t = t < 0 ? 0 : t > l ? l : t;
        const qx = ax + dx * t, qy = ay + dy * t, qz = az + dz * t, w = Math.hypot(x - qx, y - qy, z - qz);
        if (w > r) continue;
        let at = 0; while (at < found.length && found[at].edge.id !== e.id) at++; // each edge once, where it is nearest
        if (at === found.length || w < found[at].d) found[at] = { edge: e, u: e.cum[s] + t, d: w, p: [qx, qy, qz] };
      }
    }
    return found.length > 1 ? found.sort((a, b) => a.d - b.d) : found;
  }

  return { ray, cast, hit, sphere, corner, surround, edgesNear, edges: list, edgeAt, triangles: used, nodes, tree: () => ({ order: order.slice(0, used), box: box.slice(0, nodes * 6), first: first.slice(0, nodes), many: many.slice(0, nodes) }),
    bounds: used ? [box[0], box[1], box[2], box[3], box[4], box[5]] : [0, 0, 0, 0, 0, 0] };
}

/** Adds lengths and directions to an edge (kept on the same object, under names of its own). */
function measure(e) {
  if (!e.pts || e.pts.length < 2) return null;
  let pts = e.pts, up = e.up, out = e.out;
  const far = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]) > 1e-4;
  const keep = pts.map((p, i) => i === 0 || far(p, pts[i - 1])); // twin points have no direction
  if (e.closed && !far(pts[0], pts[pts.length - 1])) keep[pts.length - 1] = false;
  if (keep.includes(false)) { pts = pts.filter((_, i) => keep[i]); up = up && up.filter((_, i) => keep[i]); out = out && out.filter((_, i) => keep[i]); }
  const n = e.closed ? pts.length : pts.length - 1, cum = [0], dir = [];
  if (n < 1) return null;
  for (let i = 0; i < n; i++) {
    const a = pts[i], b = pts[(i + 1) % pts.length], l = Math.hypot(b[0] - a[0], b[1] - a[1], b[2] - a[2]);
    cum.push(cum[i] + l); dir.push([(b[0] - a[0]) / l, (b[1] - a[1]) / l, (b[2] - a[2]) / l]);
  }
  return Object.assign(e, { pts, up: up || pts.map(() => [0, 1, 0]), out: out || pts.map(() => [0, 0, 0]), n, cum, dir, length: cum[n] });
}

/** The place u metres along an edge: p, the way it runs (tan, eased through bends), up and out. */
export function edgeAt(e, u, o = { p: [0, 0, 0], tan: [0, 0, 1], up: [0, 1, 0], out: [0, 0, 0] }) {
  if (e.closed) { u %= e.length; if (u < 0) u += e.length; } else u = u < 0 ? 0 : u > e.length ? e.length : u;
  let a = 0, b = e.n - 1;
  while (a < b) { const m = (a + b + 1) >> 1; if (e.cum[m] <= u) a = m; else b = m - 1; }
  const l = e.cum[a + 1] - e.cum[a], t = (u - e.cum[a]) / l, j = (a + 1) % e.pts.length, P = e.pts[a], Q = e.pts[j];
  let x = e.dir[a][0], y = e.dir[a][1], z = e.dir[a][2];
  // Near a corner the direction is a mix of both sides, half and half on the corner itself.
  const w = Math.min(0.2, l / 2), near = t * l < w ? -1 : (1 - t) * l < w ? 1 : 0;
  if (near) {
    let k = a + near; if (e.closed) k = (k + e.n) % e.n;
    if (k >= 0 && k < e.n) { const s = 0.5 * (1 - (near < 0 ? t * l : (1 - t) * l) / w), d = e.dir[k]; x += (d[0] - x) * s; y += (d[1] - y) * s; z += (d[2] - z) * s; }
  }
  const h = Math.hypot(x, y, z) || 1; o.tan[0] = x / h; o.tan[1] = y / h; o.tan[2] = z / h;
  for (let i = 0; i < 3; i++) { o.p[i] = P[i] + (Q[i] - P[i]) * t; o.up[i] = e.up[a][i] + (e.up[j][i] - e.up[a][i]) * t; o.out[i] = e.out[a][i] + (e.out[j][i] - e.out[a][i]) * t; }
  const ul = Math.hypot(o.up[0], o.up[1], o.up[2]) || 1, ol = Math.hypot(o.out[0], o.out[1], o.out[2]) || 1;
  for (let i = 0; i < 3; i++) { o.up[i] /= ul; o.out[i] /= ol; }
  return o;
}
