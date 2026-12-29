// Where everything in the park is. All sizes are metres and come from real ramps
// (see research/park-and-physics.md). x goes east, z goes south, the ground is y = 0.
import { Profile, straight, circle, rounded, quarter, quarterRun, bankUp, bankDown, bankRun, arc, Path } from './curves.js';
import { Kit, inside, noise } from './shapes.js';
import { sin, cos, tan, DEG, rng, hyp } from './dmath.js';

export const EDGE = [-56, -41, 56, 41]; // the fence line
/** The two plaza levels, from the stairs: 8 steps up, then 5 more. */
export const LOW = 1.28, HIGH = 2.08;

// The colours of the concrete. Ramps are a pale smooth mix, the ground is darker and warmer,
// so that a ramp can be read from across the park.
export const TINT = {
  ground: [0.60, 0.595, 0.585], ramp: [0.93, 0.92, 0.89], deck: [0.70, 0.69, 0.67], bowl: [0.80, 0.86, 0.90], bowlFloor: [0.80, 0.86, 0.90],
  pool: [0.66, 0.85, 0.93], poolFloor: [0.66, 0.85, 0.93], plaza: [0.76, 0.58, 0.47], stairs: [0.82, 0.80, 0.76], bank: [0.93, 0.82, 0.68], granite: [0.42, 0.43, 0.46], hip: [0.86, 0.60, 0.47],
  red: [0.80, 0.38, 0.28], blue: [0.34, 0.56, 0.72], sand: [0.94, 0.78, 0.52], pump: [0.34, 0.44, 0.54], pumpSide: [0.60, 0.66, 0.62], begin: [0.60, 0.68, 0.64], beginRamp: [0.90, 0.88, 0.80], pipe: [0.84, 0.85, 0.86], shell: [0.74, 0.72, 0.70], grass: [1, 1, 1],
};
const skip = { skip: true }, solid = {};

/** Height along a line: straight pieces with soft bends. pts: [x, y, half length of the bend]. */
function soft(pts) {
  return x => {
    let y = pts[0][1]; if (x <= pts[0][0]) return y;
    for (let i = 0; i + 1 < pts.length; i++) {
      const [x0, y0] = pts[i], [x1, y1] = pts[i + 1]; if (x > x1) { y = y1; continue; }
      y = y0 + (y1 - y0) * (x - x0) / (x1 - x0); break;
    }
    for (let i = 1; i + 1 < pts.length; i++) {
      const [x1, , w] = pts[i], g0 = (pts[i][1] - pts[i - 1][1]) / (pts[i][0] - pts[i - 1][0]), g1 = (pts[i + 1][1] - pts[i][1]) / (pts[i + 1][0] - pts[i][0]), d = Math.abs(x - x1);
      if (w && d < w) y += (g1 - g0) * (w - d) * (w - d) / (4 * w);
    }
    return y;
  };
}
const ease = (a, b, x) => { const t = Math.max(0, Math.min(1, (x - a) / (b - a))); return t * t * t * (t * (6 * t - 15) + 10); };
/** Goes through [s, value] pairs, resting at each and rolling smoothly to the next. */
const steps = list => s => { let v = list[0][1]; for (let i = 1; i < list.length; i++) v += (list[i][1] - list[i - 1][1]) * ease(list[i - 1][0], list[i][0], s); return v; };

export function layout() {
  const K = new Kit(), M = K.M, zones = [], spawns = [], cuts = [], cutsLow = [], cutsHigh = [], grassy = [], info = {};
  const zone = (name, box, about, heights) => zones.push({ name, box, about, heights });
  const spawn = (name, x, y, z, toX, toZ) => spawns.push({ name, pos: [x, y, z], yaw: Math.atan2(toX - x, toZ - z) });
  const flat = () => new Profile().as(skip);

  // ======== MEGA RAMP: along the north side, all in one line from west to east ====================
  {
    const at = [0, -35], Z = 4, lane = (b0, b1, p, o = {}) => ({ b0, b1, p, fine: 1.4, ...o });
    const kick = p => { p.h = 0; return p.bend(14, 27, 3 * DEG).go(1.9); };
    const land = p => { p.h = -27 * DEG; return p.goY(12 * (1 - cos(27 * DEG)), 1).bend(12, 0, 3 * DEG); };
    const wood = { mat: 'skatelite' };
    const make = gap => {
      const p = new Profile(-54.5, 0); p.as(skip); p.flat(-51.5); p.as({ mat: 'frame' }).up(12, 1.5); p.as(wood).flat(-48.5, 1.5); p.h = 0;
      p.bend(4, -46, 3 * DEG).goY(10 * (1 - cos(46 * DEG)), 1.2).bend(10, 0, 3 * DEG); info.megaFoot = p.a; info.megaProfile = p;
      p.as(skip).flat(-25.5); p.as(wood); kick(p); info.megaLip = [p.a, p.y];
      const far = p.a + 9.2, top = 2.9; info.megaKnuckle = [far, top];
      if (gap) { p.as({ mat: 'frame' }).up(0); p.as(skip).flat(far - 1.2); p.as({ mat: 'frame' }).up(top - 1.2 * (top - info.megaLip[1]) / 9.2); p.as(wood).to(far, top); } else p.to(far, top, 1.4);
      land(p); info.megaLand = p.a; p.as(skip).flat(22); p.as(wood); quarter(p, 5.2, 6); info.megaQuarter = p.a; p.flat(30.5, 1.2); p.as({ mat: 'frame' }).up(0, 1.5); p.as(skip).flat(32.5); return p;
    };
    const wall = { mat: 'frame' };
    K.lanes({ at, lanes: [lane(-Z, 0.4, make(false), { wall }), lane(0.4, Z, make(true), { wall })], tag: 'mega', mat: 'skatelite', wall });
    const f = { at };
    K.lip('Mega quarter', f, info.megaQuarter, 6, -Z, Z, -1, Math.PI / 2); K.quarterSkin('mega', f, 22, 1, 5.2, 6, -Z, Z, 'skatelite');
    zone('Mega Ramp', [-54.5, 0, -39.5, 33, 13, -30.5], 'Drop in from a tower as tall as a house, fly the gap, then hit the giant quarter pipe. For the very brave!', '12 m roll-in, 9 m gap, 6 m quarter pipe');
    spawn('Mega tower', -50.6, 12, -33, 0, -33);
    spawn('Mega quarter', 6, 0, -35, 30, -35);
  }

  // ======== KIDNEY POOL ==========================================================================
  {
    const rim = rounded([[-53, -28, 5.0], [-43.5, -27.6, 14], [-36, -25.4, 3.7], [-35.8, -14.4, 3.5], [-43.1, -17.0, 5], [-53, -12.6, 5.0]]);
    const fy = soft([[-60, -2.9, 0], [-46.4, -2.9, 1.3], [-40.6, -1.5, 1.3], [-30, -1.5, 0]]), fr = soft([[-60, 2.5, 0], [-46.4, 2.5, 1.3], [-40.6, 1.9, 1.3], [-30, 1.9, 0]]);
    const extra = []; for (let x = -52; x < -36; x += (x > -48 && x < -39 ? 0.3 : 0.8)) for (let z = -27; z < -13; z += 0.7) extra.push([x + 0.011, z + 0.013]);
    info.pool = K.bowl({ rim, floor: x => fy(x), R: x => fr(x), name: 'Pool coping', tint: TINT.pool, floorTint: TINT.poolFloor, extra, edgeOpts: { r: 0.04, proud: 0.02, hidden: true, mat: 'stone' } });
    info.poolSkin = K.skins[K.skins.length - 1].F;
    zone('Kidney Pool', [-53, -3, -28, -36, 1, -12.6], 'An empty swimming pool with real pool coping and blue tiles. Start in the shallow end and carve round the deep end.', '1.5 m shallow end, 2.9 m deep end');
    spawn('Kidney pool', -34.2, 0, -20.4, -44, -20.4);
  }

  // ======== FLOW BOWL AND SNAKE RUN ==============================================================
  {
    const rim = rounded([[3, 5, 1.6], [-3, 4.4, 8], [-9.5, 0.4, 6], [-15.5, 2.4, 6], [-21.5, -1.8, 6], [-28, -1.2, 1.6], [-29.6, -9.2, 3.3], [-38.4, -9.6, 5], [-41.4, -7.0, 2.2], [-44.6, -9.6, 5], [-52.8, -9.2, 3.9],
      [-52.8, 11.4, 3.9], [-41.8, 11.6, 3.4], [-40.4, 5.4, 1.6], [-28.6, 5.4, 5], [-21.5, 3.8, 6], [-15.5, 8.2, 6], [-9.5, 6.2, 6], [-3, 9.8, 8], [3, 10, 1.6]]);
    const fy = soft([[-60, -2.4, 0], [-39.6, -2.4, 1.1], [-36.9, -1.5, 1.0], [-27, -1.5, 3], [2.0, 0, 1.6], [9, 0, 0]]), fr = soft([[-60, 2.5, 0], [-40, 2.5, 1.5], [-34, 2.2, 1.5], [10, 2.1, 0]]);
    const extra = []; for (let x = -52; x < 4; x += (x > -41.2 && x < -35.4 ? 0.27 : 0.9)) for (let z = -9; z < 12; z += 0.85) extra.push([x + 0.011, z + 0.013]);
    info.flow = K.bowl({ rim, floor: x => fy(x), R: x => fr(x), name: 'Flow bowl coping', tint: TINT.bowl, floorTint: TINT.bowlFloor, extra, edgeFrom: 0.75 });
    const pocket = rounded([[-39.2, 5.56, 1.5 + 1.3], [-26.4, 5.56, 2.8], [-26.2, 12.4, 2.8], [-38.6, 12.4, 2.8]]);
    const pts = []; for (let x = -38; x < -26; x += 0.8) for (let z = 6; z < 12; z += 0.7) pts.push([x + 0.011, z + 0.013]);
    info.pocket = K.bowl({ rim: pocket, floor: () => -1.5, R: () => 2.2, name: 'Pocket bowl coping', tint: TINT.bowl, floorTint: TINT.bowlFloor, extra: pts });
    zone('Flow Bowl', [-53, -2.5, -9.8, -26, 1, 12.6], 'Round corners, hips, a waterfall drop into the deep end and a spine to jump over into the small bowl next door.', '1.5 m, waterfall down to 2.4 m');
    zone('Snake Run', [-26, -1.5, -2, 4, 1, 10.5], 'A long wiggly ditch. Roll in at the top and pump from wall to wall, all the way down to the bowl.', 'from 0 down to 1.5 m');
    spawn('Snake run', 7.4, 0, 7.5, -4, 7.2); spawn('Flow bowl', -47, 0, 13.0, -47, 0);
  }

  // ======== FULL PIPE that grows out of the ground =================================================
  {
    const cx = -20.5, cz = -20.5, X0 = -32, X1 = -12, F = 6.6, R = 3.2, W = R + 0.4;
    // How far round the wall goes at each x: nothing at the ends, all the way round in the middle.
    const th = x => Math.PI * Math.max(0, Math.min(1, (x - X0) / F, (X1 - x) / F)), us = [];
    for (let i = 0; i < 32; i++) us.push(X0 + F * i / 32); for (let i = 0; i < 6; i++) us.push(X0 + F + (X1 - X0 - 2 * F) * i / 6); for (let i = 0; i <= 32; i++) us.push(X1 - F + F * i / 32);
    const vs = []; for (let i = 0; i <= 96; i++) vs.push(-1 + i / 48);
    const segs = [us.slice(0, 33), us.slice(32, 39), us.slice(38)]; // the wall's rim has a corner where the pipe closes
    const opt = { tint: TINT.pipe, tag: 'pipe', mat: 'concrete' };
    for (const u of segs) K.surf(u, vs, (x, v) => { const a = th(x) * v; return [x, R * (1 - cos(a)), cz + R * sin(a)]; }, { ...opt, face: (x, v) => { const a = th(x) * v; return [0, cos(a) + 1e-3, -sin(a)]; }, tex: (x, v) => [x, R * th(x) * v] });
    for (const k of [-1, 1]) {
      const out = (x, v) => { // top of the shell, from the inner edge to the outer one
        const a = th(x), h = R * (1 - cos(a)); return a <= Math.PI / 2 ? [x, h, cz + k * (R * sin(a) * (1 - v) + W * v)] : [x, R - (R + (W - R) * v) * cos(a), cz + k * (R + (W - R) * v) * sin(a)];
      };
      const half = [us.slice(0, 17), us.slice(16, 33), us.slice(38, 55), us.slice(54)];
      for (const u of half) K.surf(u, [0, 0.34, 0.67, 1], out, { ...opt, tint: TINT.shell, face: x => { const a = th(x); return a <= Math.PI / 2 ? [0, 1, 0] : [0, sin(a) + 1e-3, k * cos(a)]; }, tex: (x, v) => [x, v * 0.4] });
      const dv = []; for (let i = 0; i <= 14; i++) dv.push(i);
      for (const u of segs) {
        K.surf(u, dv, (x, v) => { const a = Math.PI / 2 + Math.max(0, th(x) - Math.PI / 2) * (1 - v / 14); return [x, R - W * cos(a), cz + k * W * sin(a)]; }, { ...opt, tint: TINT.shell, face: (x, v) => { const a = Math.PI / 2 + Math.max(0, th(x) - Math.PI / 2) * (1 - v / 14); return [0, -cos(a) + 1e-3, k * sin(a) + k * 1e-3]; }, tex: (x, v) => [x, R + W * Math.max(0, th(x) - Math.PI / 2) * (1 - v / 14)] });
        K.surf(u, [0, 1, 2, 3, 4], (x, v) => [x, Math.min(R, R * (1 - cos(th(x)))) * (1 - v / 4), cz + k * W], { ...opt, tint: TINT.shell, face: () => [0, 0, k], tex: (x, v) => [x, Math.min(R, R * (1 - cos(th(x)))) * (1 - v / 4)] });
      }
      // The lip can be ground while it still leans back.
      for (const [a, b, e] of [[X0, X0 + F, 0], [X1 - F, X1, 1]]) { const pts = []; for (let i = 4; i <= 16; i++) { const x = e ? b - F * i / 32 : a + F * i / 32, q = th(x); pts.push({ p: [x, R * (1 - cos(q)), cz + k * R * sin(q)], out: [0, 0, -k] }); } if (e) pts.reverse(); pts.forEach((q, i) => { const a = pts[Math.max(0, i - 1)].p, b = pts[Math.min(pts.length - 1, i + 1)].p, x = b[0] - a[0], z = b[2] - a[2], l = hyp(x, z) * (x * k > 0 ? 1 : -1); q.out = [z / l, 0, -x / l]; }); K.edge('coping', 'Pipe lip', pts, {}); }
    }
    zone('Full Pipe', [X0, 0, cz - W, X1, 7, cz + W], 'The ground curls up into a giant tube. Pump side to side and see how high up the wall you can get, maybe even upside down!', '6.4 m across');
    spawn('Full pipe', -9.2, 0, cz, -20, cz);
    info.pipe = { cz, X0, X1, R, W, F };
  }

  // ======== VOLCANO ==================================================================================
  {
    const p = new Profile(); p.bend(2, 42).goY(1.2); const r = 0.85 + p.a;
    const v = K.sweepProfile({ path: circle(-3.6, -20.5, r), side: 1, prof: p, name: 'volcano', tint: TINT.red, fine: 0.5 });
    K.coping('Volcano', v.lip.slice(0, -1).map(q => ({ p: q.p, out: [q.out[0], q.out[2]], th: v.th })).concat([{ p: v.lip[0].p, out: [v.lip[0].out[0], v.lip[0].out[2]], th: v.th }]), { closed: true });
    K.level(1.2, { dense: false, tint: TINT.sand, tag: 'volcano', inBox: [-5, -22, -2, -19] });
    zone('Volcano', [-6.6, 0, -23.5, -0.6, 2, -17.5], 'A little mountain. Carve all the way round it or pop off the top.', '1.2 m'); info.volcano = [-3.6, -20.5, r];
  }

  // ======== VERT RAMP ================================================================================
  {
    const at = [43, -21.5], w = 7, R = 3.2, H = 4, half = 2.5, wood = { mat: 'skatelite' }, p = new Profile(-10, 0); p.as(skip).flat(-half - R - 2.5); p.as({ mat: 'frame' }).up(H, 1); p.as(wood).flat(-half - R, 1);
    p.up(R, 0.3); p.h = -90 * DEG; p.bend(R, 0); p.flat(half); quarter(p, R, H); p.flat(half + R + 2.5, 1); p.as({ mat: 'frame' }).up(0, 1); p.as(skip).flat(10);
    K.lanes({ at, lanes: [{ b0: -w, b1: w, p, wall: { mat: 'frame' } }], tag: 'vert', mat: 'skatelite', wall: { mat: 'frame' } });
    K.lip('Vert coping west', { at }, -half - R, H, -w, w, 1, Math.PI / 2); K.lip('Vert coping east', { at }, half + R, H, -w, w, -1, Math.PI / 2); for (const k of [-1, 1]) K.quarterSkin('vert', { at }, k * half, k, R, H, -w, w, 'skatelite');
    zone('Vert Ramp', [34.8, 0, -28.5, 51.2, 5, -14.5], 'The big one from the contests. The walls go straight up at the top, so you fly up and come down the same wall.', '4 m high, 0.8 m of straight vert'); info.vert = { at, w, R, H, half };
    spawn('Vert ramp', 43, 0, -21.5, 50, -21.5); // the middle of the flat bottom
  }

  // ======== MINI RAMP ================================================================================
  {
    const at = [12, -7.2], w = 3.65, R = 2.1, H = 1.2, half = 1.4, run = quarterRun(R, H), wood = { mat: 'skatelite' }, p = new Profile(-6.4, 0);
    p.as(skip).flat(-half - run - 1.3); p.as({ mat: 'frame' }).up(H); p.as(wood).flat(-half - run); let deg = 0; { const q = new Profile(); quarter(q, R, H); deg = q.h / DEG; }
    p.h = -deg * DEG; p.bend(R, 0); p.flat(half); quarter(p, R, H); p.flat(half + run + 1.3); p.as({ mat: 'frame' }).up(0); p.as(skip).flat(6.4);
    K.lanes({ at, lanes: [{ b0: -w, b1: w, p, wall: { mat: 'frame' } }], tag: 'mini', mat: 'skatelite', wall: { mat: 'frame' } });
    K.lip('Mini ramp west', { at }, -half - run, H, -w, w, 1, deg * DEG); K.lip('Mini ramp east', { at }, half + run, H, -w, w, -1, deg * DEG); for (const k of [-1, 1]) K.quarterSkin('mini', { at }, k * half, k, R, H, -w, w, 'skatelite');
    zone('Mini Ramp', [7.3, 0, -10.9, 16.7, 2.2, -3.5], 'Two small curves facing each other. The best place to learn dropping in, stalls and grinds on the coping.', '1.2 m'); info.mini = { at, w, R, H, half, run };
    spawn('Mini ramp', 12, 0, -7.2, 16, -7.2);
  }

  // ======== PUMP TRACK ===============================================================================
  {
    const path = rounded([[24.4, -9.4, 4.1], [50.4, -9.4, 4.1], [50.4, -1.0, 4.1], [24.4, -1.0, 4.1]]), half = 1.15, len = path.len, L = 26 - 8.2, A = Math.PI / 2 * 4.1, mid = 8.4 - 8.2; // straight, corner, short straight, corner
    // Along the track the pieces come as: corner, straight, corner, short straight, ... find each one's start.
    const S = path.prims.map(q => [q.s0, q.len, q.r !== undefined]), wave = s => { for (const [a, l, turn] of S) if (!turn && l > 5 && s >= a && s <= a + l) { const n = 5; return 0.165 * (1 - cos((s - a) / l * n * 2 * Math.PI)); } return 0; };
    const ends = S.filter(q => !q[2] && q[1] > 5).map(q => [q[0] + q[1], (() => 2 * A + mid)()]);
    const berm = s => { let b = 0; for (const [a, l] of ends) for (const o of [0, len, -len]) { const t = s + o - a; if (t > 0 && t < l) b = ease(0, 3.6, t) * ease(0, 3.6, l - t); } return b * 1.15; };
    const top = (s, w) => { const e = (w + half) / (2 * half); return wave(s) + berm(s) * e * e; }; // w: from the inside edge to the outside edge
    const m = path.at(0), out = inside([m.p[0] + m.n[0] * 0.1, m.p[1] + m.n[1] * 0.1], path.points(1)) ? -1 : 1, us = []; for (let i = 0; i <= 260; i++) us.push(len * i / 260);
    const at = (s, w, y) => { const c = path.at(s % len); return [c.p[0] + c.n[0] * out * w, y, c.p[1] + c.n[1] * out * w]; }, ws = []; for (let i = 0; i <= 8; i++) ws.push(half * (i / 4 - 1));
    const o = { face: () => [0, 1, 0], wrap: true, tag: 'pump', mat: 'asphalt' };
    K.surf(us, ws, (s, w) => at(s, w, top(s, w)), { ...o, tint: TINT.pump });
    K.surf(us, [0, 0.5, 1], (s, v) => { const y = top(s, half); return at(s, half + v * (0.3 + y * 1.05), y * (1 - v)); }, { ...o, tint: TINT.pumpSide, mat: 'concrete' });
    K.surf(us, [0, 0.5, 1], (s, v) => { const y = top(s, -half); return at(s, -half - v * (0.3 + y * 1.05), y * (1 - v)); }, { ...o, tint: TINT.pumpSide, mat: 'concrete' });
    zone('Pump Track', [21.6, 0, -13, 53.2, 1.4, 2.4], 'Bumps and banked corners in a loop. Bend and stretch your legs to go faster, no pushing needed.', 'bumps 0.33 m, corners 1.15 m');
    info.pump = { path, out, half, len, top, at }; spawn('Pump track', 37.4, 0, 3.0, 30, 3.0);
  }

  // ======== BEGINNER YARD ===============================================================================
  {
    const q = K.sweep({ path: straight([7, -24.6], [19, -24.6]), side: inside([13, -24.5], [[7, -24.6], [19, -24.6], [13, 0]]) ? -1 : 1, H: 0.9, R: 1.83, deck: 3.0, name: 'Baby quarter', tint: TINT.ramp, deckTint: TINT.blue });
    const b = new Profile(0, 0); b.as(skip).flat(0.5); b.as(solid); bankUp(b, 0.48, 18, 1.6); b.as(skip).flat(b.a + 3.2); b.as(solid); for (let i = 0; i < 3; i++) { b.to(b.a, 0.48 - 0.16 * (i + 1)); if (i < 2) b.flat(b.a + 0.34); } b.as(skip).flat(9);
    const h = new Profile(0, 0), top = b.parts.find(p => p.pts[0][1] > 0.47 && p.skip).pts, xs = top[0][0], xe = top[top.length - 1][0]; h.as(skip).flat(xe - 0.9); h.y = 0;
    const g = new Profile(0, 0); g.as(skip).flat(0.5); g.as(solid); bankUp(g, 0.48, 18, 1.6); g.as(skip).flat(xe - 0.9); g.as({ grind: true }); g.up(0.48 + 0.25); g.parts[g.parts.length - 1].grind = false; g.flat(xe).to(xe + 0.68, 0.16 + 0.25).flat(xe + 1.2); g.as(solid).up(0); g.as(skip).flat(9);
    const at = [28.5, -19.6];
    K.lanes({ at, yaw: Math.PI, lanes: [{ b0: -1.6, b1: 1.6, p: b, tint: TINT.beginRamp, name: '3 stairs' }, { b0: 1.6, b1: 2.0, p: g, tint: TINT.red, name: '3 stair hubba' }], tag: '3 stairs', tint: TINT.beginRamp });
    K.level(0.48, { dense: false, tint: TINT.beginRamp, tag: '3 stairs', inBox: [19, -23, 29, -17] }); info.three = { at, xs, xe };
    // Two small kickers, a low ledge, a low pad, a low flat bar.
    for (const [x, z, yaw] of [[10.4, -20.6, 0], [24.4, -15.0, Math.PI]]) { const k = new Profile(0, 0); k.as(skip).flat(0.2); k.as(solid); k.bend(2.4, 24); info.kick = k.y; const y = k.y; k.up(0); k.as(skip).flat(1.6); K.lanes({ at: [x, z], yaw, lanes: [{ b0: -0.7, b1: 0.7, p: k, tint: TINT.sand, name: 'Kicker' }], tag: 'kicker', tint: TINT.sand }); }
    K.prism({ shape: [[8, -17.2], [11.4, -17.2], [11.4, -16.7], [8, -16.7]], y1: 0.2, name: 'Baby ledge', mat: 'concrete', tint: TINT.blue, topTint: TINT.blue });
    K.prism({ shape: [[14.4, -18.4], [17.4, -18.4], [17.4, -16.4], [14.4, -16.4]], y1: 0.12, name: 'Baby manual pad', type: 'curb', tint: TINT.sand, topTint: TINT.sand });
    K.rail({ pts: [[14.6, 0.24, -14.4], [18.2, 0.24, -14.4]], r: 0.025, name: 'Baby flat bar', posts: [[[15, 0.24, -14.4], 0], [[17.8, 0.24, -14.4], 0]], tint: [0.95, 0.72, 0.2] });
    zone('Beginner Yard', [4, 0, -28.5, 30, 1.6, -13], 'Start here! Lots of flat space, a baby quarter pipe, tiny kickers, low ledges and three little stairs.', '0.12 m to 0.9 m');
    spawn('Beginner yard', 5, 0, -20.6, 20, -20.6);
  }

  // ======== THE FUNBOX LINE: roll-in, euro gap, pyramid, and on into the snake run ==================
  {
    const p = new Profile(43.5, 0); p.as(skip).flat(45.2); p.as(solid); p.h = 0; p.bend(2.4, 38).goY(3 - 1.5 * (1 - cos(38 * DEG))).bend(1.5, 0).flat(52.9).up(0); p.as(skip).flat(53.5);
    K.lanes({ at: [0, 0], lanes: [{ b0: 4.6, b1: 9.2, p, tint: TINT.ramp, name: 'Roll-in' }], tag: 'roll-in', tint: TINT.shell });
    zone('Roll-in', [45, 0, 4.4, 53, 4.2, 9.4], 'Roll off the top to get lots of speed for the euro gap and the pyramid.', '3 m'); spawn('Roll-in', 51.6, 3, 6.9, 40, 6.9);
    const e = new Profile(27.5, 0); e.as(skip).flat(28); e.as(solid); bankUp(e, 1.0, 22, 1.6); const x1 = e.a; e.as(skip).flat(x1 + 3.2); e.as(solid).up(0); e.as(skip).flat(x1 + 4.9); e.as(solid).up(0.5).flat(x1 + 5.25); bankDown(e, 0, 20, 1.6); e.as(skip).flat(38.6);
    const g = new Profile(27.5, 0); g.as(skip).flat(27.8); g.as({ grind: true }); g.up(0.4); g.parts[g.parts.length - 1].grind = false; g.flat(28.6).to(x1 + 0.1, 1.38).flat(x1 + 3.2); g.as(solid).up(0); g.as(skip).flat(38.6);
    K.lanes({ at: [0, 0], lanes: [{ b0: 4.4, b1: 10.2, p: e, tint: TINT.bank, name: 'Euro gap' }, { b0: 10.2, b1: 10.65, p: g, tint: TINT.granite, name: 'Euro gap hubba', wall: { tint: TINT.granite } }], tag: 'euro gap', tint: TINT.shell });
    K.level(1.0, { dense: true, tint: TINT.deck, tag: 'euro gap', inBox: [29, 4, 35, 11] });
    zone('Euro Gap', [27.8, 0, 4.2, 38, 1.8, 10.8], 'Ride up the small bank, jump the gap and land on the high side.', '0.5 m up to 1.0 m, 1.7 m gap');
    // Pyramid with a ledge running down one side and a rail over the top.
    const cx = 17.2, cz = 7.4, H = 0.9, tx = 1.9, tz = 1.4, r0 = 0.25, bank = new Profile(); bankUp(bank, H, 22, 1.6); const run = bank.a, X = tx + run, Z = tz + run, hz0 = -0.95, hz1 = -0.5;
    const c = r0 + run, ring = [[cx + X, cz + hz1], [cx + X, cz + Z, c], [cx - X, cz + Z, c], [cx - X, cz - Z, c], [cx + X, cz - Z, c], [cx + X, cz + hz0]], path = rounded(ring, false);
    const n = path.at(0.1).n, s = n[0] < 0 ? 1 : -1;
    const py = K.sweepProfile({ path, side: s, prof: bank, name: 'pyramid', tint: TINT.bank, fine: 0.6 });
    const under = new Profile(-1.2, 0); under.as(skip).flat(0); under.as(solid); under.h = 0; bankUp(under, H, 22, 1.6); under.as(skip).flat(run + 1.6);
    const hub = new Profile(-1.2, 0); hub.as(skip).flat(-0.7); hub.as({ grind: true }).up(0.38); hub.parts[hub.parts.length - 1].grind = false; hub.flat(0.15).to(run, H + 0.38).flat(run + 1.2); hub.as(solid).up(H); hub.as(skip).flat(run + 1.6);
    K.lanes({ at: [cx + X, cz], yaw: Math.PI, lanes: [{ b0: -hz1, b1: -hz0, p: hub, tint: TINT.granite, name: 'Pyramid hubba' }], out: under, tag: 'pyramid', tint: TINT.granite });
    K.level(H, { dense: true, tint: TINT.deck, tag: 'pyramid', inBox: [cx - 3, cz - 3, cx + 3, cz + 3] });
    const rz = cz + 0.75, hy = 0.42, y = x => { const d = Math.abs(x - cx); return d < tx ? H + hy : H + hy - (d - tx) * tan(22 * DEG); };
    K.rail({ pts: [cx - X + 0.5, cx - tx, cx + tx, cx + X - 0.5].map(x => [x, y(x), rz]), name: 'Pyramid rail', square: false, posts: [cx - X + 0.7, cx - tx + 0.2, cx, cx + tx - 0.2, cx + X - 0.7].map(x => { const d = X - Math.abs(x - cx); let g = H; if (d < run) { for (const q of bank.parts) for (let i = 0; i + 1 < q.pts.length; i++) if (d >= q.pts[i][0] && d <= q.pts[i + 1][0]) g = q.pts[i][1] + (q.pts[i + 1][1] - q.pts[i][1]) * (d - q.pts[i][0]) / (q.pts[i + 1][0] - q.pts[i][0]); } return [[x, y(x), rz], g]; }), tint: [0.92, 0.36, 0.22] });
    zone('Pyramid', [cx - X, 0, cz - Z, cx + X, 1.6, cz + Z], 'Banks on every side, so you can jump it from anywhere. Slide the ledge or grind the rail over the top.', '0.9 m'); info.pyramid = [cx, cz, X, Z];
    spawn('Pyramid', 25.2, 0, 7.4, 17, 7.4);
  }

  // ======== STREET PLAZA: two raised levels with stairs, hubbas and banks on both ends ================
  {
    const RISE = LOW / 8, T = 0.34, xa = -21.5, xb = -9.5, xc = 3.5, X0 = -30, X1 = 11.5;
    const climb = (p, n, top, rise) => { p.as(skip).flat(top - (n - 1) * T); p.as(solid); for (let i = 0; i < n; i++) { p.up(p.y + rise); if (i < n - 1) p.flat(p.a + T); } return p; };
    const down = (p, n, top, rise) => { p.as(skip).flat(top); p.as(solid); for (let i = 0; i < n; i++) { p.up(p.y - rise); if (i < n - 1) p.flat(p.a + T); } p.y = Math.abs(p.y) < 1e-9 ? 0 : p.y; return p; };
    const up = (p, top, y, deg) => { const st = top - bankRun(y - p.y, deg); p.as(skip).flat(st); p.as(solid); return bankUp(p, y, deg); };
    const west = { // from the ground up to the low plaza
      bank: p => up(p, xa, LOW, 21), stairs: p => climb(p, 8, xa, RISE),
      hubba: p => { p.as(skip).flat(xa - 7 * T - 0.9); p.as({ grind: true }).up(0.44); p.parts[p.parts.length - 1].grind = false; p.flat(xa - 7 * T).to(xa, LOW + 0.44).flat(xa + 1.1); return p.as(solid).up(LOW); },
      double: p => { p.as(skip).flat(xa - 2 * T - 2.7 - 4 * T); p.as(solid); for (let i = 0; i < 5; i++) { p.up(p.y + RISE); if (i < 4) p.flat(p.a + T); } p.flat(xa - 2 * T); for (let i = 0; i < 3; i++) { p.up(p.y + RISE); if (i < 2) p.flat(p.a + T); } return p; },
      out: p => { p.as(skip).flat(xa - 2.6); p.as({ grind: true }).up(LOW + 0.38); p.parts[p.parts.length - 1].grind = false; p.flat(xa + 1.6); return p.as(solid).up(LOW); },
      gap: p => { p.as(skip).flat(xa - 4.9); p.as(solid); bankUp(p, 0.75, 20); p.flat(p.a + 0.3); info.gapEdge = p.a; p.up(0); p.as(skip).flat(xa); p.as(solid).up(LOW); return p; },
    };
    const mid = {
      bank: p => up(p, xb, HIGH, 19), stairs: p => climb(p, 5, xb, RISE),
      hubba: p => { p.as(skip).flat(xb - 4 * T - 0.9); p.as({ grind: true }).up(LOW + 0.42); p.parts[p.parts.length - 1].grind = false; p.flat(xb - 4 * T).to(xb, HIGH + 0.42).flat(xb + 1.1); return p.as(solid).up(HIGH); },
      long: p => { p.as(skip).flat(xb - 3.4); p.as({ grind: true }).up(LOW + 0.4); p.parts[p.parts.length - 1].grind = false; p.flat(xb - 2.6).to(xb, HIGH + 0.4).flat(xb + 1.4); return p.as(solid).up(HIGH); },
    };
    const R12 = HIGH / 12, east = {
      bank: p => { p.as(skip).flat(xc); p.as(solid); return bankDown(p, 0, 23); }, stairs: p => down(p, 12, xc, R12),
      hubba: p => { p.as(skip).flat(xc - 1.1); p.as({ grind: true }).up(HIGH + 0.44); p.parts[p.parts.length - 1].grind = false; p.flat(xc).to(xc + 11 * T, 0.44).flat(xc + 11 * T + 0.9); return p.as(solid).up(0); },
      long: p => { p.as(skip).flat(xc - 1.2); p.as({ grind: true }).up(HIGH + 0.4); p.parts[p.parts.length - 1].grind = false; p.flat(xc).to(xc + 4.9, 0.4).flat(xc + 5.8); return p.as(solid).up(0); },
      quarter: p => { const r = 2.5, run = quarterRun(r, HIGH), q = new Profile(); quarter(q, r, HIGH); p.as(skip).flat(xc); p.as({ tint: TINT.ramp }); p.h = -q.h; p.bend(r, 0); info.plazaQ = q.h; return p; },
    };
    const B = [15, 19.6, 20.1, 25.1, 25.6, 30.4, 30.9, 37.5], row = (i, w, m, e, name, tint, wt) => { const p = new Profile(X0, 0); w(p); m(p); e(p); p.as(skip).flat(X1); return { b0: B[i], b1: B[i + 1], p, name, tint, wall: wt && { tint: wt } }; }, stone = TINT.granite;
    K.lanes({ at: [0, 0], tag: 'plaza', tint: TINT.shell, lanes: [
      row(0, west.bank, mid.bank, east.bank, 'Plaza banks', TINT.bank, TINT.shell), row(1, west.hubba, mid.hubba, east.hubba, 'Hubba', stone, stone), row(2, west.stairs, mid.stairs, east.stairs, 'Stairs', TINT.stairs, TINT.shell),
      row(3, west.hubba, mid.hubba, east.hubba, 'Hubba', stone, stone), row(4, west.double, mid.bank, east.bank, 'Stairs', TINT.stairs, TINT.shell), row(5, west.out, mid.long, east.long, 'Out ledge', stone, stone), row(6, west.gap, mid.bank, east.quarter, 'Gap', TINT.bank, TINT.shell)] });
    // Handrails. They follow the steps and stick out flat at both ends.
    const over = 0.66, hand = (z, name, top, yt, bottom, yb, o = {}) => { const k = Math.sign(bottom - top), e = 0.45; K.rail({ pts: [[top - k * e, yt + over, z], [top, yt + over, z], [bottom, yb + over, z], [bottom + k * e, yb + over, z]], name, posts: [[[top - k * 0.25, yt + over, z], yt], [[bottom + k * 0.25, yb + over, z], yb]], ...o }); };
    hand(22.6, '8 stair handrail', xa, LOW, xa - 7 * T, 0); hand(22.6, '5 stair handrail', xb, HIGH, xb - 4 * T, LOW, { square: true }); hand(22.6, '12 stair handrail', xc, HIGH, xc + 11 * T, 0, { square: true });
    const k1 = xa - 2 * T, k2 = k1 - 2.7, k3 = k2 - 4 * T, ym = RISE * 5, kz = 28;
    K.rail({ pts: [[xa + 0.45, LOW + over, kz], [xa, LOW + over, kz], [k1, ym + over, kz], [k2, ym + over, kz], [k3, over, kz], [k3 - 0.45, over, kz]], name: 'Kinked rail', posts: [[[xa + 0.25, LOW + over, kz], LOW], [[k1 - 0.3, ym + over, kz], ym], [[k2 + 0.3, ym + over, kz], ym], [[k3 - 0.25, over, kz], 0]], tint: [0.25, 0.27, 0.30] });
    K.lip('Gap edge', { at: [0, 0] }, xa, LOW, B[6], B[7], -1, 0, { sharp: true }); K.lip('Plaza quarter', { at: [0, 0] }, xc, HIGH, B[6], B[7], 1, info.plazaQ); K.quarterSkin('plaza quarter', { at: [0, 0] }, xc + quarterRun(2.5, HIGH), -1, 2.5, HIGH, B[6], B[7], 'concrete');
    // On the plaza: things to skate and to sit on.
    const L = (x0, z0, x1, z1, y0, h, name, o = {}) => K.prism({ shape: [[x0, z0], [x1, z0], [x1, z1], [x0, z1]], y0, y1: y0 + h, name, mat: 'granite', tint: [0.62, 0.62, 0.64], ...o });
    L(-18.6, 27.8, -14.2, 28.4, LOW, 0.36, 'Plaza ledge'); L(-6.4, 27.4, -2.6, 29.6, HIGH, 0.17, 'Plaza manual pad', { type: 'curb', mat: 'concrete', tint: TINT.red, topTint: TINT.red });
    planter(K, info, [-16.6, 35.4], 1.35, LOW, 0.45); planter(K, info, [-3.2, 35.2], 1.35, HIGH, 0.45);
    bench(K, -14.4, 32.4, LOW, 0);
    // The outer walls belong to the lanes; the two tops are filled below, with their own saw cuts.
    cutsLow.push([-17.4, 15, -17.4, 37.5], [-13.6, 15, -13.6, 37.5], [-21.5, 19.6, -9, 19.6], [-21.5, 25.6, -9, 25.6], [-21.5, 30.9, -9, 30.9]); cutsHigh.push([-6.2, 15, -6.2, 37.5], [-2.9, 15, -2.9, 37.5], [0.3, 15, 0.3, 37.5], [-9.5, 19.6, 4, 19.6], [-9.5, 25.6, 4, 25.6], [-9.5, 30.9, 4, 30.9]);
    const pave = t => (x, y, z, i) => { const k = 0.93 + 0.12 * noise(i * 7.31 + 3, t); return { tint: t === 1 ? TINT.plaza.map(c => c * k) : TINT.plaza.map((c, j) => c * k * [1.08, 1.06, 1.04][j]) }; };
    K.level(LOW, { cuts: cutsLow, slab: pave(1), tag: 'low plaza' }); K.level(HIGH, { cuts: cutsHigh, slab: pave(2), tag: 'high plaza' });
    zone('Stair Plaza', [-27, 0, 15, 11, 3.2, 37.5], 'The heart of the street course: 5, 8 and 12 stairs with handrails, hubbas, a kinked rail and banks to ride back up.', 'levels at 1.28 m and 2.08 m');
    spawn('Plaza, 8 stairs', -12.6, LOW, 22.0, -22, 22.0); spawn('Plaza, 12 stairs', -6.4, HIGH, 22.0, 4, 22.0);
  }

  // ======== STREET COURSE, EAST =========================================================================
  {
    const L = (x0, z0, x1, z1, h, name, o = {}) => K.prism({ shape: [[x0, z0], [x1, z0], [x1, z1], [x0, z1]], y1: h, name, mat: 'granite', tint: [0.62, 0.62, 0.64], ...o });
    L(21.6, 16.4, 27.6, 17.0, 0.45, 'Long ledge'); L(33.4, 16.4, 37.4, 17.2, 0.60, 'High ledge', { tint: [0.86, 0.72, 0.62], topTint: [0.86, 0.72, 0.62] });
    L(18.4, 20.0, 22.4, 22.4, 0.17, 'Manual pad', { type: 'curb', mat: 'concrete', tint: TINT.blue, topTint: TINT.blue });
    K.rail({ pts: [[13.4, 0.40, 16.7], [18.2, 0.40, 16.7]], r: 0.03, name: 'Round flat bar', posts: [[[13.9, 0.40, 16.7], 0], [[15.8, 0.40, 16.7], 0], [[17.7, 0.40, 16.7], 0]] });
    K.rail({ pts: [[24.4, 0.38, 28.6], [28.4, 0.38, 28.6]], r: 0.025, square: true, name: 'Square flat bar', posts: [[[24.9, 0.38, 28.6], 0], [[27.9, 0.38, 28.6], 0]], tint: [0.95, 0.72, 0.2] });
    // Two pads with a gap between them.
    const p = new Profile(25.4, 0); p.as(skip).flat(26); p.as(solid); bankUp(p, 0.45, 19); p.as(skip).flat(p.a + 2.3); p.as(solid).up(0); p.as(skip).flat(p.a + 1.9); p.as(solid).up(0.45); p.as(skip).flat(p.a + 2.3); p.as(solid); bankDown(p, 0, 19); p.as(skip).flat(36.6);
    const q = new Profile(25.4, 0), at = p.parts.filter(k => k.skip && k.pts[0][1] > 0.4).map(k => [k.pts[0][0], k.pts[k.pts.length - 1][0]]); info.pads = at; const g = { grind: true };
    q.as(skip).flat(at[0][0] + 0.2); q.as(g).up(0.45 + 0.28); q.parts[q.parts.length - 1].grind = false; q.flat(at[0][1]); q.as(solid).up(0); q.as(skip).flat(at[1][0]); q.as(g).up(0.45 + 0.28); q.parts[q.parts.length - 1].grind = false; q.flat(at[1][1] - 0.2); q.as(solid).up(0); q.as(skip).flat(36.6);
    K.lanes({ at: [0, 0], tag: 'pads', tint: TINT.sand, lanes: [{ b0: 20.6, b1: 23.4, p, name: 'Pad gap', tint: TINT.sand }, { b0: 23.4, b1: 23.85, p: q, name: 'Pad gap ledge', tint: TINT.granite, wall: { tint: TINT.granite } }] });
    K.level(0.45, { tint: TINT.sand, tag: 'pads', inBox: [26, 20, 37, 24.5], dense: false });
    // Rainbow rail, curved rail and pole jam.
    const bow = []; for (let i = 0; i <= 24; i++) { const a = (-50 + 100 * i / 24) * DEG, r = 2.6; bow.push([14.6 + r * sin(a), r * cos(a) - r * cos(50 * DEG) + 0.02, 28.8]); }
    K.rail({ pts: bow, r: 0.03, name: 'Rainbow rail', tint: [0.90, 0.36, 0.50] });
    const bend = []; for (let i = 0; i <= 26; i++) { const a = (180 + 90 * i / 26) * DEG; bend.push([36.6 + 4.2 * cos(a), 0.36, 31.0 + 4.2 * sin(a)]); }
    K.rail({ pts: bend, r: 0.03, name: 'Curved rail', posts: [2, 9, 17, 24].map(i => [bend[i], 0]), tint: [0.35, 0.60, 0.80] });
    K.rail({ pts: [[40.2, 0.03, 22.6], [41.9, 0.78, 22.6]], r: 0.04, name: 'Pole jam', posts: [], tint: [0.95, 0.72, 0.2] }); K.posts.push({ a: [40.2, 0.03, 22.6], b: [41.9, 0.78, 22.6], r: 0.04 });
    planter(K, info, [21.4, 27.6], 1.7, 0, 0.44);
    // Benches and the picnic table: seats on solid legs.
    bench(K, 30.2, 18.2, 0, 0); bench(K, 38.4, 26.6, 0, Math.PI / 2); picnic(K, 41.4, 17.6, 0, 0.0);
    // The wall to ride on: a short bank, then straight up.
    const w = new Profile(33.2, 0); w.as(skip).flat(35.2); w.as(solid); bankUp(w, 0.55, 32, 1.0); w.as({ tint: TINT.shell }); w.up(3.2, 0.8).flat(w.a + 0.4).up(0, 0.8); w.as(skip).flat(39.4);
    info.wallride = { x0: 10.4, x1: 20.4, z: w.parts.find(k => k.pts[k.pts.length - 1][1] > 3).pts[0][0], y0: 0.55, y1: 3.2 };
    K.lanes({ at: [0, 0], yaw: Math.PI / 2, lanes: [{ b0: -20.4, b1: -10.4, p: w, name: 'Wallride', tint: TINT.bank }], tag: 'wallride', tint: TINT.shell });
    zone('Wallride', [10.4, 0, 35, 20.4, 3.4, 39], 'Pop up the little bank and ride along the wall with the big DOZY painting.', '3.2 m wall');
    zone('Street East', [11, 0, 14.5, 44, 1.2, 33], 'Ledges, pads and every kind of rail: flat, square, curved, rainbow and a pole jam.', '0.17 m to 0.6 m');
    spawn('Street east', 11.4, 0, 27.6, 30, 27.0); spawn('Wallride', 15.4, 0, 31.2, 15.4, 37);
  }

  // ======== EAST AND SOUTH QUARTER PIPES: one long wall whose lip rolls from 3.0 down to 1.5 m ==========
  {
    const path = rounded([[46, 11.6], [46, 34.6, 3.2], [27, 34.6]], false), n = path.at(0.1).n, side = n[0] > 0 ? 1 : -1;
    const H = steps([[7.4, 3.0], [10.4, 2.4], [25.6, 2.4], [28.6, 1.83], [33.4, 1.83], [35.8, 1.5]]), radius = [[1.5, 2.3], [1.83, 2.44], [2.4, 2.6], [3.0, 2.9]];
    const R = s => { const h = H(s); let r = radius[0][1]; for (let i = 0; i < 3; i++) r += (radius[i + 1][1] - radius[i][1]) * Math.max(0, Math.min(1, (h - radius[i][0]) / (radius[i + 1][0] - radius[i][0]))); return r; };
    info.eastQ = K.sweep({ path, side, H, R, deck: 4.9, name: 'East quarter pipe', tint: TINT.ramp, deckTint: TINT.deck, fine: 0.45 });
    zone('Big Quarter Pipes', [45.8, 0, 11.4, 51.2, 4, 31], 'A long curved wall that starts very high and rolls down lower and lower. Pick the height you like.', '3.0 m and 2.4 m');
    zone('South Quarter Pipes', [26.8, 0, 31, 51.2, 3.4, 39.6], 'Carve round the corner, then along the lower wall.', '1.8 m and 1.5 m');
    spawn('Big quarter pipes', 38.2, 0, 14.0, 46, 14.0);
  }

  // ======== STREET COURSE, WEST ==========================================================================
  {
    const path = straight([-49, 23.6], [-49, 38.6]), side = path.at(0).n[0] < 0 ? 1 : -1, H = steps([[5.4, 1.5], [8.4, 1.83]]);
    info.westQ = K.sweep({ path, side, H, R: s => 2.3 + (H(s) - 1.5) / 0.33 * 0.14, deck: 4.6, name: 'West quarter pipe', tint: TINT.ramp, deckTint: TINT.deck, fine: 0.5 });
    zone('West Quarter Pipes', [-53.8, 0, 23.4, -46.4, 3, 38.8], 'The turn-around at the end of the street course.', '1.5 m rolling up to 1.8 m');
    // Banks with a sharp hip between them.
    const p = new Profile(); bankUp(p, 1.5, 30, 1.8); const d = p.a, x = -44, z = 20.6, xb = -53.6, zb = 13.9;
    const e = K.sweepProfile({ path: straight([x, zb], [x, z]), side: straight([x, zb], [x, z]).at(0).n[0] < 0 ? 1 : -1, prof: p, k1: -1, name: 'hip', tint: TINT.hip }), s = K.sweepProfile({ path: straight([x, z], [xb, z]), side: straight([x, z], [xb, z]).at(0).n[1] < 0 ? 1 : -1, prof: p, k0: 1, name: 'hip', tint: TINT.hip });
    const y = 1.5, ground = (a, b) => K.seg(a, b).slice(1).map(q => M.pid(...q)), pt = (a, b, h) => M.pid(a, h, b), topN = K.seg([x - d, y, zb], [xb, y, zb]).slice(1).map(q => M.pid(...q)), topW = K.seg([xb, y, z - d], [xb, y, zb]).slice(1).map(q => M.pid(...q)), pillar = K.seg([xb, y, zb], [xb, 0, zb]).slice(1).map(q => M.pid(...q));
    K.face([...e.ends[0], ...topN, pt(xb, zb, y), ...pillar, pt(xb, zb, 0), ...ground([xb, 0, zb], [x, 0, zb])], [0, 0, -1], { mat: 'concrete', tint: TINT.shell, tag: 'hip', grid: 0.8 });
    K.face([...s.ends[1], ...topW, pt(xb, zb, y), ...pillar, pt(xb, zb, 0), ...ground([xb, 0, zb], [xb, 0, z])], [-1, 0, 0], { mat: 'concrete', tint: TINT.shell, tag: 'hip', grid: 0.8 });
    K.level(y, { tint: TINT.deck, tag: 'hip', inBox: [-54, 13, -44, 21] });
    K.edge('ledge', 'Hip bank top', [e.lip[0], e.lip[e.lip.length - 1]], {}); K.edge('ledge', 'Hip bank top', [s.lip[0], s.lip[s.lip.length - 1]], {});
    zone('Hip', [-53.6, 0, 13.9, -44, 2, 20.6], 'Two banks that meet at a corner. Go up one side, fly over the corner and land on the other.', '1.5 m'); spawn('Hip', -41, 0, 23.6, -49, 17);
    // Spine.
    const h = 1.5, r = 2.3, q = new Profile(-3.6, 0), run = quarterRun(r, h); q.as(skip).flat(-run - 0.08); q.as(solid); quarter(q, r, h); const th = q.h; q.flat(0.08); q.h = -th; q.bend(r, 0); q.as(skip).flat(3.6);
    const at = [-36.4, 34]; K.lanes({ at, lanes: [{ b0: -3.5, b1: 3.5, p: q, tint: TINT.ramp, name: 'Spine' }], tag: 'spine', tint: TINT.shell }); for (const k of [-1, 1]) { K.lip('Spine', { at }, k * 0.08, h, -3.5, 3.5, k, th); K.quarterSkin('spine', { at }, k * (run + 0.08), -k, r, h, -3.5, 3.5, 'concrete'); }
    zone('Spine', [-39, 0, 30.4, -33.8, 2.3, 37.6], 'Two quarter pipes back to back. Fly over the top from one side to the other.', '1.5 m'); info.spine = { at, run };
    const L = (x0, z0, x1, z1, hh, name, o = {}) => K.prism({ shape: [[x0, z0], [x1, z0], [x1, z1], [x0, z1]], y1: hh, name, mat: 'granite', tint: [0.62, 0.62, 0.64], ...o });
    L(-39, 16.2, -33, 16.8, 0.36, 'West ledge'); K.rail({ pts: [[-41.4, 0.34, 25.6], [-37.4, 0.34, 25.6]], r: 0.03, name: 'West flat bar', posts: [[[-41, 0.34, 25.6], 0], [[-37.8, 0.34, 25.6], 0]] });
    zone('Street West', [-43, 0, 14.5, -27, 1.2, 38], 'A ledge, a flat bar and room to roll under the eight stairs.', '0.34 m'); spawn('Street west', -45, 0, 27.4, -30, 27);
  }

  // ======== THINGS THAT STAND AROUND ==================================================================
  {
    info.trees = []; info.poles = []; info.bins = [];
    const post = (x, z, r, h, tag) => K.prism({ shape: [0, 1, 2, 3, 4, 5].map(i => [x + r * cos(i * 60 * DEG), z + r * sin(i * 60 * DEG)]), y1: h, name: tag, mat: 'post', grind: false });
    for (const [x, z, s, k] of [[-30, -27.9, 0.95, 0], [-23.5, -27.8, 1.0, 1], [-16.6, -27.9, 0.9, 2], [-9.4, -27.8, 1.0, 0], [-2.2, -27.9, 0.95, 1], [-27, -12.0, 0.9, 2], [-19.4, -9.6, 1.2, 1], [-13, -12.2, 1.0, 0], [-13.4, -6.4, 0.85, 3], [37.4, -37.9, 1.1, 1], [44.4, -38.0, 1.0, 0], [51.4, -34.6, 1.2, 2], [54.4, -22.6, 0.8, 3], [54.2, -4.0, 0.9, 1], [37.4, -5.2, 0.8, 0]]) { post(x, z, 0.17 * s, 2.6, 'tree'); info.trees.push([x, 0, z, s, k]); }
    for (const [x, z] of [[-17.0, -27.2], [3.0, -28.4], [-28.4, -13.4], [53.4, -17.6], [55.0, 13.0], [36, 40.2], [-8, 39.4], [-40, 40.0], [-55.2, 12.8], [33.4, -31.2], [9.4, 13.6]]) { post(x, z, 0.10, 3.4, 'pole'); info.poles.push([x, z]); }
    for (const [x, z] of [[31.9, 14.2], [-9.0, 13.8], [5.0, -12.9], [33.6, -12.6], [44.9, -10.4 - 2.2], [-34.2, -11.6]]) { post(x, z, 0.29, 0.95, 'bin'); info.bins.push([x, z]); }
    const p = new Profile(-3.4, 0); p.as(skip).flat(-3); p.as(solid); for (let i = 1; i <= 4; i++) p.up(i * 0.42).flat(-3 + i * 0.75); p.up(0); p.as(skip).flat(0.6);
    K.lanes({ at: [41.2, -32.6], yaw: -Math.PI / 2, lanes: [{ b0: -4.6, b1: 4.6, p, mat: 'wood', tint: [0.86, 0.82, 0.78], name: 'Bleachers' }], tag: 'bleachers', mat: 'wood', tint: [0.6, 0.6, 0.62] }); info.bleachers = [41.2, -32.6];
    info.sails = [[[39.4, 3.5, 15.0], [44.2, 2.9, 15.2], [44.3, 3.6, 20.6], [39.2, 2.8, 20.4]], [[36.2, 4.4, -36.6], [46.4, 3.7, -36.6], [46.6, 3.2, -31.6], [36.0, 4.2, -31.4]]];
    for (const s of info.sails) for (const [x, , z] of s) post(x, z, 0.07, 2.8, 'pole');
  }

  // ======== THE GROUND =====================================================================================
  // Grass beds, then saw cuts lined up with the ramps, then one big fill round everything.
  const bed = (...pts) => { const p = rounded(pts).points(1.2, 12 * DEG, 0.8); grassy.push(p); p.forEach((a, i) => cuts.push([...a, ...p[(i + 1) % p.length]])); };
  const [ex0, ez0, ex1, ez1] = EDGE;
  bed([-33, -30.2, 1], [3.4, -30.2, 1], [3.4, -26.6, 1.7], [-33, -26.2, 1.7]);
  bed([-30.6, -14.6, 1.4], [-10.6, -14.6, 1.4], [-10.4, -4.4, 1.3], [-17.8, -4.0, 1.5], [-25.4, -7.0, 1.6]);
  bed([-54.8, 21.6, 0.3], [-51, 21.6, 0.3], [-51, 22.8, 0.3], [-54.8, 22.8, 0.3]);
  bed([34.6, -39.6, 1], [54.6, -39.6, 1], [54.6, -30.2, 1], [48.6, -30.2, 1], [47.4, -36.0, 1.6], [34.6, -36.2, 1]);
  bed([52.6, -28.6, 0.6], [55.4, -28.6, 0.6], [55.4, 3.6, 0.6], [54.2, 3.6, 0.6], [54.0, -13.2, 0.8], [52.6, -14.2, 0.5]);
  bed([27.2, -7.4, 1.6], [47.6, -7.4, 1.6], [47.6, -3.0, 1.6], [27.2, -3.0, 1.6]);
  const X = (x, z0, z1) => cuts.push([x, z0, x, z1]), Zc = (z, x0, x1) => cuts.push([x0, z, x1, z]);
  // West to east lines first, each following the edge of some ramp, then the ones across.
  Zc(-30.75, -56, 34.4); Zc(-24.6, 4.4, 34); Zc(-20.5, -35.6, 34); Zc(-16.4, -35, 34.0); Zc(-12.4, -10, 56); Zc(-10.9, -56, -30.6); Zc(-10.9, -8, 20.4); Zc(-3.5, -9.6, 21); Zc(2.6, -8, 56); Zc(7.4, 4, 45); Zc(12.6, -56, 45.5);
  Zc(19.0, -43.6, -24); Zc(22.6, -56, -24); Zc(28.0, -48.8, -26); Zc(33, -48.8, -26); Zc(39.0, -56, 26.6); Zc(19, 9, 45.8); Zc(25.6, 8, 45.8); Zc(31.8, 8, 45.6);
  X(-34.6, -30.4, -10.9); X(-6.8, -26, -4); X(4.0, -30.7, 4); X(-0.4, -26, 4); X(11.4, -30.7, -11); X(20.6, -30.7, 14.6); X(24.6, -24.6, -13); X(30.4, -30.7, -13); X(27.0, 2.6, 14.6); X(40.6, 2.6, 34); X(34.0, -38.9, -12.4); X(14.6, 12.8, 34.6); X(11.8, 2.4, 14.4); X(23.6, 12.8, 38.8); X(31.6, 10.8, 34.4); X(36.4, 10.8, 34.4); X(44.6, 2.6, 34);
  X(-30.0, 12.8, 38.8); X(-42.6, 13, 38.8); X(-33.2, 13, 30); X(-24.2, 6, 15); X(-16, 8.6, 14.8); X(-8, 9.0, 14.8); X(2.8, 10.4, 14.8); X(-10, -3.8, 0); X(9.8, 30, 39); X(-3, 37.6, 39);
  const tone = (x, z) => x > 4 && x < 30.4 && z < -12.4 && z > -30.7 ? TINT.begin : z > 12.6 ? [0.63, 0.60, 0.565] : TINT.ground;
  // An unseen wall, higher than the fence, keeps everything in. The ground is filled up to its foot.
  for (const [a, b, n] of [[[ex0, ez0], [ex1, ez0], [0, 0, 1]], [[ex1, ez0], [ex1, ez1], [-1, 0, 0]], [[ex1, ez1], [ex0, ez1], [0, 0, -1]], [[ex0, ez1], [ex0, ez0], [1, 0, 0]]]) { const k = 64; M.sheet(k, 1, (i, j) => ({ p: [a[0] + (b[0] - a[0]) * i / k, j * 9, a[1] + (b[1] - a[1]) * i / k], n, uv: [0, 0] }), { mat: 'fence', tag: 'fence' }); }
  K.level(0, { cuts, tag: 'ground', slab: (x, y, z, i) => {
    if (grassy.some(g => inside([x, z], g))) return { mat: 'grass', tint: TINT.grass };
    const k = 0.90 + 0.17 * noise(i * 5.17 + 1.3, 7.7), w = 0.5 - noise(i * 3.3, 2.2); return { tint: tone(x, z).map((c, j) => c * k * (1 + [0.03, 0, -0.03][j] * w * 2)) };
  } });
  info.grassy = grassy; return { K, zones, spawns, info };
}

/** A round planter with a tree in it; its rim is a ledge that goes all the way round. */
export function planter(K, info, [x, z], r, y0, h) { K.prism({ shape: circle(x, z, r), y0, y1: y0 + h, name: 'Round planter', mat: 'granite', tint: [0.84, 0.81, 0.77], open: true }); const M = K.M, rim = circle(x, z, r), inn = circle(x, z, r - 0.3), n = rim.samples(0.8).length, id = [];
  const s = rim.samples(0.8), ids = M.sheet(n, 1, (i, j) => { const c = (j ? inn : rim).at((i % n) / n * (j ? inn : rim).len); return { p: [c.p[0], y0 + h, c.p[1]], n: [0, 1, 0], uv: [i / n * rim.len, j * 0.3] }; }, { mat: 'granite', tint: [0.84, 0.81, 0.77], tag: 'planter' });
  for (let i = 0; i < n; i++) id.push(M.vp[ids[n + 1 + i]]); K.face(id, [0, 1, 0], { mat: 'grass', tint: [0.9, 0.85, 0.8], tag: 'planter', grid: 0.9 }); (info.planters = info.planters || []).push([x, y0 + h, z, r]); }
export function bench(K, x, z, y, yaw) { const A = [cos(yaw), sin(yaw)]; for (const k of [-0.72, 0.72]) { const c = [x + A[0] * k, z + A[1] * k], u = [A[0] * 0.12, A[1] * 0.12], v = [-A[1] * 0.2, A[0] * 0.2]; K.prism({ shape: [[c[0] - u[0] - v[0], c[1] - u[1] - v[1]], [c[0] + u[0] - v[0], c[1] + u[1] - v[1]], [c[0] + u[0] + v[0], c[1] + u[1] + v[1]], [c[0] - u[0] + v[0], c[1] - u[1] + v[1]]], y0: y, y1: y + 0.36, name: 'bench leg', tint: TINT.shell, grind: false }); } K.box({ c: [x, y + 0.362, z], size: [2.0, 0.08, 0.46], yaw, name: 'Bench', grind: true }); }
export function picnic(K, x, z, y, yaw) { const A = [cos(yaw), sin(yaw)], B = [-A[1], A[0]]; for (const k of [-0.6, 0.6]) { const c = [x + A[0] * k, z + A[1] * k], u = [A[0] * 0.06, A[1] * 0.06], v = [B[0] * 0.3, B[1] * 0.3]; K.prism({ shape: [[c[0] - u[0] - v[0], c[1] - u[1] - v[1]], [c[0] + u[0] - v[0], c[1] + u[1] - v[1]], [c[0] + u[0] + v[0], c[1] + u[1] + v[1]], [c[0] - u[0] + v[0], c[1] - u[1] + v[1]]], y0: y, y1: y + 0.69, name: 'table leg', mat: 'wood', tint: [0.8, 0.8, 0.8], grind: false }); }
  K.box({ c: [x, y + 0.692, z], size: [2.1, 0.06, 0.8], yaw, name: 'Picnic table', grind: true }); for (const s of [-1, 1]) K.box({ c: [x + B[0] * s * 0.68, y + 0.40, z + B[1] * s * 0.68], size: [2.1, 0.06, 0.28], yaw, name: 'Picnic bench', grind: true }); }
