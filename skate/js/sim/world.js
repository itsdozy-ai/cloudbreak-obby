// The solid world: quick questions about the park's triangles and its grindable edges.
// Triangles sit in a tree of boxes (each box split in two where it saves the most work), kept in
// flat typed arrays so that a ray makes no garbage. Edges are measured along their length once.

const LEAF = 4, BINS = 12;

/** solid: {pos, nor, index, mat, mats}; edges: as in the contract. */
export function createWorld(solid, edges = []) {
  const { pos, nor, index } = solid, count = index.length / 3 | 0;
  const mats = solid.mats || ['concrete'], matOf = solid.mat || new Uint8Array(count);

  // --- one block of 9 numbers for each triangle: corner, side 1, side 2; and its flat normal
  const T = new Float64Array(count * 9), F = new Float64Array(count * 3);
  const cx = new Float32Array(count), cy = new Float32Array(count), cz = new Float32Array(count);
  const lo = new Float32Array(count * 3), hi = new Float32Array(count * 3);
  let used = 0;
  let order = new Uint32Array(count);
  const ready = solid.tree || null, pause = solid.pause || null; // a tree made beforehand, and a way to take a breath while loading
  for (let i = 0; i < count; i++) {
    if (pause && i % 1500 === 0) pause(i / count);
    const a = index[i * 3] * 3, b = index[i * 3 + 1] * 3, c = index[i * 3 + 2] * 3, k = i * 9;
    for (let j = 0; j < 3; j++) {
      const p = pos[a + j], q = pos[b + j], r = pos[c + j];
      T[k + j] = p; T[k + 3 + j] = q - p; T[k + 6 + j] = r - p;
      lo[i * 3 + j] = Math.min(p, q, r); hi[i * 3 + j] = Math.max(p, q, r);
    }
    let x = T[k + 4] * T[k + 8] - T[k + 5] * T[k + 7], y = T[k + 5] * T[k + 6] - T[k + 3] * T[k + 8], z = T[k + 3] * T[k + 7] - T[k + 4] * T[k + 6];
    const l = Math.hypot(x, y, z);
    if (!(l > 1e-10)) continue; // a sliver with no area
    x /= l; y /= l; z /= l;
    // The drawn normals say which side is outside, whatever way round the corners go.
    if (nor && x * (nor[a] + nor[b] + nor[c]) + y * (nor[a + 1] + nor[b + 1] + nor[c + 1]) + z * (nor[a + 2] + nor[b + 2] + nor[c + 2]) < 0) { x = -x; y = -y; z = -z; }
    F[i * 3] = x; F[i * 3 + 1] = y; F[i * 3 + 2] = z;
    cx[i] = (lo[i * 3] + hi[i * 3]) / 2; cy[i] = (lo[i * 3 + 1] + hi[i * 3 + 1]) / 2; cz[i] = (lo[i * 3 + 2] + hi[i * 3 + 2]) / 2;
    order[used++] = i;
  }

  // --- the tree
  const maxNodes = ready ? 1 : Math.max(1, used * 2);
  const box = ready ? ready.box : new Float32Array(maxNodes * 6), first = ready ? ready.first : new Int32Array(maxNodes), many = ready ? ready.many : new Int32Array(maxNodes);
  if (ready) order = ready.order;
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
    let top = 0, n = 0, bt = max, bi = -1, bu = 0, bv = 0;
    for (;;) {
      if (many[n] > 0) {
        for (let i = first[n], e = i + many[n]; i < e; i++) {
          const t = order[i], f = t * 3;
          if (dx * F[f] + dy * F[f + 1] + dz * F[f + 2] >= -1e-7) continue; // seen from behind
          const k = t * 9, ax = T[k + 3], ay = T[k + 4], az = T[k + 5], cxx = T[k + 6], cyy = T[k + 7], czz = T[k + 8];
          const px = dy * czz - dz * cyy, py = dz * cxx - dx * czz, pz = dx * cyy - dy * cxx;
          const det = ax * px + ay * py + az * pz;
          if (det < 1e-14 && det > -1e-14) continue;
          const q = 1 / det, sx = ox - T[k], sy = oy - T[k + 1], sz = oz - T[k + 2];
          const u = (sx * px + sy * py + sz * pz) * q;
          if (u < -1e-5 || u > 1.00001) continue;
          const qx = sy * az - sz * ay, qy = sz * ax - sx * az, qz = sx * ay - sy * ax;
          const v = (dx * qx + dy * qy + dz * qz) * q;
          if (v < -1e-5 || u + v > 1.00001) continue;
          const d = (cxx * qx + cyy * qy + czz * qz) * q;
          if (d >= 0 && d < bt) { bt = d; bi = t; bu = u; bv = v; }
        }
        if (!top) break;
        n = stack[--top]; continue;
      }
      // both halves: the nearer first
      const a = first[n], b = a + 1; let ka = a * 6, ta, tb;
      {
        const x1 = (box[ka] - ox) * ix, x2 = (box[ka + 3] - ox) * ix, y1 = (box[ka + 1] - oy) * iy, y2 = (box[ka + 4] - oy) * iy, z1 = (box[ka + 2] - oz) * iz, z2 = (box[ka + 5] - oz) * iz;
        const s = Math.max(x1 < x2 ? x1 : x2, y1 < y2 ? y1 : y2, z1 < z2 ? z1 : z2, 0), e = Math.min(x1 < x2 ? x2 : x1, y1 < y2 ? y2 : y1, z1 < z2 ? z2 : z1, bt);
        ta = s <= e ? s : Infinity;
      }
      ka += 6;
      {
        const x1 = (box[ka] - ox) * ix, x2 = (box[ka + 3] - ox) * ix, y1 = (box[ka + 1] - oy) * iy, y2 = (box[ka + 4] - oy) * iy, z1 = (box[ka + 2] - oz) * iz, z2 = (box[ka + 5] - oz) * iz;
        const s = Math.max(x1 < x2 ? x1 : x2, y1 < y2 ? y1 : y2, z1 < z2 ? z1 : z2, 0), e = Math.min(x1 < x2 ? x2 : x1, y1 < y2 ? y2 : y1, z1 < z2 ? z2 : z1, bt);
        tb = s <= e ? s : Infinity;
      }
      if (ta === Infinity && tb === Infinity) { if (!top) break; n = stack[--top]; }
      else if (ta <= tb) { if (tb !== Infinity) stack[top++] = b; n = a; }
      else { if (ta !== Infinity) stack[top++] = a; n = b; }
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
  const cp = [0, 0, 0]; let cpInside = false;
  function closest(k, x, y, z) { // nearest point of triangle k to x,y,z
    const ax = T[k], ay = T[k + 1], az = T[k + 2], ux = T[k + 3], uy = T[k + 4], uz = T[k + 5], vx = T[k + 6], vy = T[k + 7], vz = T[k + 8];
    const px = x - ax, py = y - ay, pz = z - az;
    const d1 = ux * px + uy * py + uz * pz, d2 = vx * px + vy * py + vz * pz;
    cpInside = false;
    let s, t;
    if (d1 <= 0 && d2 <= 0) { s = 0; t = 0; } else {
      const uu = ux * ux + uy * uy + uz * uz, uv = ux * vx + uy * vy + uz * vz, vv = vx * vx + vy * vy + vz * vz;
      const d3 = d1 - uu, d4 = d2 - uv, d5 = d1 - uv, d6 = d2 - vv;
      if (d3 >= 0 && d4 <= d3) { s = 1; t = 0; } else if (d6 >= 0 && d5 <= d6) { s = 0; t = 1; } else {
        const vc = d1 * d4 - d3 * d2, vb = d5 * d2 - d1 * d6, va = d3 * d6 - d5 * d4;
        if (vc <= 0 && d1 >= 0 && d3 <= 0) { s = d1 / (d1 - d3); t = 0; }
        else if (vb <= 0 && d2 >= 0 && d6 <= 0) { s = 0; t = d2 / (d2 - d6); }
        else if (va <= 0 && d4 - d3 >= 0 && d5 - d6 >= 0) { t = (d4 - d3) / ((d4 - d3) + (d5 - d6)); s = 1 - t; }
        else { const q = 1 / (va + vb + vc); s = vb * q; t = vc * q; cpInside = true; }
      }
    }
    cp[0] = ax + ux * s + vx * t; cp[1] = ay + uy * s + vy * t; cp[2] = az + uz * s + vz * t;
  }
  const spare = [];
  /** Everything a ball touches. Fills `hits` with {n, depth, mat, p} (objects are used again) and gives how many. */
  function sphere(c, r, hits = spare) {
    if (!used) return 0;
    let count = 0, top = 0, n = 0; const x = c[0], y = c[1], z = c[2];
    stack[top++] = 0;
    while (top) {
      n = stack[--top]; const k = n * 6;
      if (x + r < box[k] || x - r > box[k + 3] || y + r < box[k + 1] || y - r > box[k + 4] || z + r < box[k + 2] || z - r > box[k + 5]) continue;
      if (!many[n]) { stack[top++] = first[n]; stack[top++] = first[n] + 1; continue; }
      for (let i = first[n], e = i + many[n]; i < e; i++) {
        const t = order[i], f = t * 3, side = (x - T[t * 9]) * F[f] + (y - T[t * 9 + 1]) * F[f + 1] + (z - T[t * 9 + 2]) * F[f + 2];
        if (side > r || side < -r * 0.6) continue;
        closest(t * 9, x, y, z);
        let ex = x - cp[0], ey = y - cp[1], ez = z - cp[2], d = Math.hypot(ex, ey, ez), depth;
        if (side < 0) { if (!cpInside) continue; ex = F[f]; ey = F[f + 1]; ez = F[f + 2]; depth = r - side; } // the middle has gone under
        else { if (d >= r) continue; depth = r - d; if (d > 1e-6 && !cpInside) { ex /= d; ey /= d; ez /= d; } else { ex = F[f]; ey = F[f + 1]; ez = F[f + 2]; } }
        let same = false;
        for (let j = 0; j < count; j++) { const h = hits[j]; if (h.n[0] * ex + h.n[1] * ey + h.n[2] * ez > 0.996) { same = true; if (depth > h.depth) put(h, ex, ey, ez, depth, t); break; } }
        if (same) continue;
        if (!hits[count]) hits[count] = { n: [0, 0, 0], p: [0, 0, 0], depth: 0, mat: 'concrete', inside: false };
        put(hits[count++], ex, ey, ez, depth, t);
      }
    }
    // The rim of a neighbour that lies in the plane of a face already touched is not a touch of its own.
    for (let i = 0; i < count; i++) {
      const a = hits[i]; if (a.inside) continue;
      for (let j = 0; j < count; j++) {
        const b = hits[j]; if (i === j || !b.inside) continue;
        if (Math.abs((a.p[0] - b.p[0]) * b.n[0] + (a.p[1] - b.p[1]) * b.n[1] + (a.p[2] - b.p[2]) * b.n[2]) < 2e-3) { hits[i--] = hits[--count]; hits[count] = a; break; }
      }
    }
    return count;
  }
  function put(h, x, y, z, depth, t) { h.n[0] = x; h.n[1] = y; h.n[2] = z; h.p[0] = cp[0]; h.p[1] = cp[1]; h.p[2] = cp[2]; h.depth = depth; h.mat = mats[matOf[t]] || 'concrete'; h.inside = cpInside; }

  // --- edges, measured
  const list = edges.map(measure).filter(e => e && e.length > 0.05), cells = new Map(), CELL = 2;
  for (const e of list) for (let i = 0; i < e.n; i++) {
    const a = e.pts[i], b = e.pts[(i + 1) % e.pts.length];
    for (let x = Math.floor(Math.min(a[0], b[0]) / CELL); x <= Math.floor(Math.max(a[0], b[0]) / CELL); x++)
      for (let z = Math.floor(Math.min(a[2], b[2]) / CELL); z <= Math.floor(Math.max(a[2], b[2]) / CELL); z++) { const k = x * 4096 + z; if (!cells.has(k)) cells.set(k, []); cells.get(k).push(e, i); }
  }
  /** Edges within r of p, nearest first: [{edge, u, d, p}], u is metres along the edge. */
  function edgesNear(p, r) {
    const best = new Map();
    for (let x = Math.floor((p[0] - r) / CELL); x <= Math.floor((p[0] + r) / CELL); x++) for (let z = Math.floor((p[2] - r) / CELL); z <= Math.floor((p[2] + r) / CELL); z++) {
      const c = cells.get(x * 4096 + z); if (!c) continue;
      for (let i = 0; i < c.length; i += 2) {
        const e = c[i], s = c[i + 1], a = e.pts[s], d = e.dir[s], l = e.cum[s + 1] - e.cum[s];
        let t = (p[0] - a[0]) * d[0] + (p[1] - a[1]) * d[1] + (p[2] - a[2]) * d[2]; t = t < 0 ? 0 : t > l ? l : t;
        const q = [a[0] + d[0] * t, a[1] + d[1] * t, a[2] + d[2] * t], w = Math.hypot(p[0] - q[0], p[1] - q[1], p[2] - q[2]);
        if (w > r) continue; const b = best.get(e.id);
        if (!b || w < b.d) best.set(e.id, { edge: e, u: e.cum[s] + t, d: w, p: q });
      }
    }
    return [...best.values()].sort((a, b) => a.d - b.d);
  }

  return { ray, cast, hit, sphere, edgesNear, edges: list, edgeAt, triangles: used, nodes, tree: () => ({ order: order.slice(0, used), box: box.slice(0, nodes * 6), first: first.slice(0, nodes), many: many.slice(0, nodes) }),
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
