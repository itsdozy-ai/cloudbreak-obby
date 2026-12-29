// Simple parks for trying the physics: flat ground, quarter pipes, a vert half pipe, a bowl, stairs, rails, ledges.
export function shapes() {
  const pos = [], nor = [], index = [], mat = [], edges = [];
  const mats = ['concrete', 'steel'];
  const N = a => { const l = Math.hypot(...a) || 1; return a.map(x => x / l); };
  /** A sheet from f(i/nu, j/nv) -> [p, n]. */
  function sheet(nu, nv, f, m = 0) {
    const b = pos.length / 3;
    for (let j = 0; j <= nv; j++) for (let i = 0; i <= nu; i++) { const [p, n] = f(i / nu, j / nv); pos.push(...p); nor.push(...N(n)); }
    for (let j = 0; j < nv; j++) for (let i = 0; i < nu; i++) { const a = b + j * (nu + 1) + i; index.push(a, a + 1, a + nu + 2, a, a + nu + 2, a + nu + 1); mat.push(m, m); }
  }
  const quad = (a, b, c, d, n, nu = 1, nv = 1, m = 0) => sheet(nu, nv, (u, v) => [[0, 1, 2].map(k => (a[k] * (1 - u) + b[k] * u) * (1 - v) + (d[k] * (1 - u) + c[k] * u) * v), n], m);
  function box(x0, y0, z0, x1, y1, z1, m = 0) {
    quad([x0, y1, z0], [x1, y1, z0], [x1, y1, z1], [x0, y1, z1], [0, 1, 0], 1, 1, m);
    quad([x0, y0, z0], [x1, y0, z0], [x1, y1, z0], [x0, y1, z0], [0, 0, -1], 1, 1, m);
    quad([x0, y0, z1], [x1, y0, z1], [x1, y1, z1], [x0, y1, z1], [0, 0, 1], 1, 1, m);
    quad([x0, y0, z0], [x0, y0, z1], [x0, y1, z1], [x0, y1, z0], [-1, 0, 0], 1, 1, m);
    quad([x1, y0, z0], [x1, y0, z1], [x1, y1, z1], [x1, y1, z0], [1, 0, 0], 1, 1, m);
  }
  /** A curved wall seen from the side: list of [d, y, nd, ny] with d the way into the ramp from its foot. */
  function profile(R, top, vert, seg = 18) {
    const out = [], a1 = top >= R ? Math.PI / 2 : Math.acos(1 - top / R);
    for (let i = 0; i <= seg; i++) { const a = a1 * i / seg; out.push([R * Math.sin(a), R * (1 - Math.cos(a)), -Math.sin(a), Math.cos(a)]); }
    if (vert) out.push([R, R + vert, -1, 0]);
    return out;
  }
  /** Ramp whose foot is at (x,z), climbing towards yaw, w wide, with a deck behind. */
  function quarter({ x, z, yaw, w, R, top = R, vert = 0, deck = 3, seg, id }) {
    const f = [Math.sin(yaw), 0, Math.cos(yaw)], s = [Math.cos(yaw), 0, -Math.sin(yaw)], pr = profile(R, top, vert, seg), n = pr.length - 1;
    const at = (d, y, u) => [x + f[0] * d + s[0] * (u - 0.5) * w, y, z + f[2] * d + s[2] * (u - 0.5) * w];
    for (let i = 0; i < n; i++) sheet(6, 1, (u, v) => { const a = pr[i + (v ? 1 : 0)]; return [at(a[0], a[1], u), [f[0] * a[2], a[3], f[2] * a[2]]]; });
    const [D, Y] = pr[n];
    sheet(4, 1, (u, v) => [at(D + v * deck, Y, u), [0, 1, 0]]);
    sheet(1, 1, (u, v) => [at(D + deck, Y * v, u), f]);
    for (const e of [0, 1]) sheet(1, 1, (u, v) => [at(D + u * deck, Y * v, e), s.map(q => q * (e ? 1 : -1))]);
    edges.push({ id: id || 'cop' + edges.length, name: 'coping', type: 'coping', r: 0.03, closed: false, pts: [0, 0.25, 0.5, 0.75, 1].map(u => at(D, Y, u)), up: Array(5).fill([0, 1, 0]), out: Array(5).fill([-f[0], 0, -f[2]]) });
    return { D, Y };
  }
  const rail = (a, b, id, r = 0.025) => {
    const d = N([b[0] - a[0], b[1] - a[1], b[2] - a[2]]), x = N([d[2], 0, -d[0]]), y = N([d[1] * x[2] - d[2] * x[1], d[2] * x[0] - d[0] * x[2], d[0] * x[1] - d[1] * x[0]]);
    sheet(8, 1, (u, v) => { const t = -u * 2 * Math.PI, n = [0, 1, 2].map(k => x[k] * Math.cos(t) + y[k] * Math.sin(t)); return [[0, 1, 2].map(k => a[k] + (b[k] - a[k]) * v + n[k] * r), n]; }, 1);
    edges.push({ id: id || 'rail' + edges.length, name: 'rail', type: 'rail', r, closed: false, pts: [a, b].map(p => [p[0], p[1] + r, p[2]]), up: [[0, 1, 0], [0, 1, 0]], out: [[0, 0, 0], [0, 0, 0]] });
  };
  function ledge(x0, z0, x1, z1, h, id) {
    box(x0, 0, z0, x1, h, z1);
    const e = (a, b, out, k) => edges.push({ id: (id || 'ledge' + edges.length) + k, name: 'ledge', type: 'ledge', r: 0, closed: false, pts: [a, b], up: [[0, 1, 0], [0, 1, 0]], out: [out, out] });
    e([x0, h, z0], [x0, h, z1], [-1, 0, 0], 'a'); e([x1, h, z0], [x1, h, z1], [1, 0, 0], 'b');
  }
  /** Round bowl set in raised ground at height Y: radius of the rim A, transition R. */
  function bowl({ x, z, A, R, top = R, id, ring = 48, seg = 16, field = 6 }) {
    const pr = profile(R, top, 0, seg), n = pr.length - 1, foot = A - pr[n][0];
    const at = (r, y, a) => [x + r * Math.cos(a), y, z + r * Math.sin(a)];
    sheet(ring, 1, (u, v) => [at(foot * v, 0, u * 2 * Math.PI), [0, 1, 0]]);
    for (let i = 0; i < n; i++) sheet(ring, 1, (u, v) => { const q = pr[i + (v ? 1 : 0)], a = u * 2 * Math.PI; return [at(foot + q[0], q[1], a), [q[2] * Math.cos(a), q[3], q[2] * Math.sin(a)]]; });
    const Y = pr[n][1]; sheet(ring, 1, (u, v) => [at(A + v * field, Y, u * 2 * Math.PI), [0, 1, 0]]);
    const pts = [], out = []; for (let i = 0; i < ring; i++) { const a = i / ring * 2 * Math.PI; pts.push(at(A, Y, a)); out.push([-Math.cos(a), 0, -Math.sin(a)]); }
    edges.push({ id: id || 'bowl', name: 'pool coping', type: 'coping', r: 0.05, closed: true, pts, up: pts.map(() => [0, 1, 0]), out });
    return Y;
  }
  const flat = (x0, z0, x1, z1, y = 0, k = 4) => quad([x0, y, z0], [x1, y, z0], [x1, y, z1], [x0, y, z1], [0, 1, 0], k, k);
  /** A straight ramp from (z0,y0) to (z1,y1), x0..x1. */
  const slope = (x0, x1, z0, y0, z1, y1) => { const n = N([0, z1 - z0, -(y1 - y0)]); quad([x0, y0, z0], [x1, y0, z0], [x1, y1, z1], [x0, y1, z1], n[1] < 0 ? n.map(q => -q) : n, 2, 3); };
  const done = () => ({ solid: { pos: new Float32Array(pos), nor: new Float32Array(nor), index: new Uint32Array(index), mat: new Uint8Array(mat), mats }, edges, bounds: [-100, -100, 100, 100] });
  return { sheet, quad, box, quarter, rail, ledge, bowl, flat, slope, edges, done };
}

/** One yard with a bit of everything, for random riding. */
export function yard() {
  const s = shapes();
  s.flat(-40, -40, 40, 30);
  // vert half pipe along x = 60.. in its own place: feet 5 m apart
  s.flat(50, -12, 62, -7); s.quarter({ x: 56, z: -7, yaw: 0, w: 12, R: 3, vert: 0.5, id: 'vertA', deck: 3 }); s.quarter({ x: 56, z: -12, yaw: Math.PI, w: 12, R: 3, vert: 0.5, id: 'vertB', deck: 3 });
  s.quarter({ x: 0, z: 30, yaw: 0, w: 30, R: 2.4, top: 1.8, id: 'q1', deck: 4 });
  s.quarter({ x: -40, z: 0, yaw: -Math.PI / 2, w: 20, R: 2, top: 1.5, id: 'q2', deck: 4 });
  s.quarter({ x: 0, z: -40, yaw: Math.PI, w: 30, R: 3, top: 2.4, id: 'q3', deck: 4 });
  s.ledge(5, 5, 5.6, 12, 0.4, 'L1'); s.rail([-5, 0.4, 5], [-5, 0.4, 12], 'R1');
  // stairs: up a slope, a landing, six steps down with a rail
  s.slope(12, 18, -20, 0, -14, 1.02); s.box(12, 0, -14, 18, 1.02, -9);
  for (let i = 0; i < 5; i++) s.box(12, 0, -9 + i * 0.3, 18, 1.02 - 0.17 * (i + 1), -9 + (i + 1) * 0.3);
  s.rail([15, 1.02 + 0.6, -9.3], [15, 0.55, -7.2], 'R2');
  s.slope(-20, -16, -10, 0, -8, 0.7); s.box(-20, 0, -8, -16, 0.7, -7.9);       // a kicker
  s.slope(20, 28, 2, 0, 5, 1.2); s.box(20, 0, 5, 28, 1.2, 7); s.slope(20, 28, 7, 1.2, 10, 0); // a funbox
  s.box(-30, 0, 15, -20, 3, 15.4);                                               // a wall
  const w = s.done(); w.bounds = [-50, -50, 70, 40]; w.spawns = [{ name: 'flat', pos: [0, 0, -5], yaw: 0 }, { name: 'vert', pos: [56, 0, -9.5], yaw: 0 }, { name: 'deck', pos: [0, 1.8, 34], yaw: Math.PI }, { name: 'stairs', pos: [15, 1.02, -13], yaw: 0 }, { name: 'wall', pos: [-25, 0, 8], yaw: 0 }, { name: 'west', pos: [-20, 0, -20], yaw: 1 }];
  return w;
}
export function bowlYard() {
  const s = shapes(); s.bowl({ x: 0, z: 0, A: 6, R: 2.4, top: 2.1 }); const w = s.done(); w.bounds = [-13, -13, 13, 13]; w.spawns = [{ name: 'bowl', pos: [0, 0, 0], yaw: 0 }, { name: 'rim', pos: [8, 2.1, 0], yaw: -Math.PI / 2 }]; return w;
}
