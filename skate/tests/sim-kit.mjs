// For the tests: builds a sim with the real rules and camera, plays buttons, and measures how smooth it all is.
import { createWorld, createSim, createCamera } from '../js/sim/index.js';
import { createBus } from '../js/core/bus.js';
import { quat, v3 } from '../js/core/math.js';
const KEYS = ['ollie', 'flip', 'grab', 'grind', 'board', 'stanceKey', 'special', 'camera', 'respawn'];
export const worldOf = p => p.W || (p.W = createWorld(p.solid, p.edges));

/** script(t, S, kit) -> buttons held now, {x, y, ollie, ...}. fps: drawn frames. Gives every frame and every message. */
export function play(place, { at = 0, pos, yaw = 0, v = 0, T = 5, fps = 60, level = 'easy', stance, script = () => ({}), rules = null, useCam = true, each } = {}) {
  const W = worldOf(place), bus = createBus(), log = [], frames = []; let sim = null;
  bus.on('*', (d, n) => { if (n !== '*') log.push({ t: sim ? sim.state.time : 0, n, ...d }); });
  const G = rules ? rules(bus, place) : null, spawns = pos ? [{ name: 'test', pos, yaw }] : place.spawns;
  sim = createSim({ world: W, spawns, bus, rules: G, bounds: place.bounds }); sim.set({ assists: level, stance }); if (!pos) sim.respawn(at); if (v) sim.m.v = v;
  const S = sim.state, cam = createCamera({ world: W }), kit = { sim, cam, G, W, log }, was = {}; let camYaw = pos ? yaw : place.spawns[at].yaw; bus.on('respawn', () => cam.reset(sim ? sim.state : undefined));
  for (let i = 0; i < T * fps; i++) {
    const I = { x: 0, y: 0, cx: 0, cy: 0, pressed: {}, released: {}, ...script(S.time, S, kit) };
    for (const k of KEYS) { I[k] = !!I[k]; I.pressed[k] = I[k] && !was[k]; I.released[k] = !I[k] && !!was[k]; was[k] = I[k]; }
    if (I.dir === undefined) I.dir = Math.hypot(I.x, I.y) < 0.4 ? 0 : (Math.round(Math.atan2(I.x, I.y) / (Math.PI / 4)) + 8) % 8 + 1;
    sim.advance(I, camYaw, 1 / fps); if (G) G.update(S, 1 / fps); const c = cam.update(S, I, 1 / fps); if (useCam) camYaw = cam.yaw;
    const f = { t: S.time, mode: S.mode, p: [...S.pos], q: [...S.rot], v: [...S.vel], speed: S.speed, travel: S.travel, load: S.load, trick: S.trick && S.trick.def.id, body: S.air && S.air.body, left: S.air && S.air.left, balance: S.balance, eye: [...c.eye], at: [...c.at], fov: c.fovY, entry: S.grind && S.grind.t < 1.5 / fps ? S.grind.entry : null, board: S.board };
    frames.push(f); if (each && each(f, kit) === false) break;
  }
  return { frames, log, sim, S, cam, G, W, has: (n, k) => log.some(e => e.n === n && (!k || k(e))) };
}
/** The biggest changes from frame to frame that the eye would see as a jump: place (past what the speed explains), turn, speed, and the camera's own. */
export function jumps(frames) {
  const w = { place: 0, turn: 0, speed: 0, eye: 0, look: 0 }, at = {};
  const put = (k, x, f) => { if (x > w[k]) { w[k] = x; at[k] = `${f.t.toFixed(2)} ${f.mode}`; } };
  for (let i = 2; i < frames.length; i++) {
    const a = frames[i - 1], b = frames[i], z = frames[i - 2]; if (b.log) continue;
    const d1 = v3.sub(a.p, z.p), d2 = v3.sub(b.p, a.p); if (v3.len(d2) > 1.2) { i += 2; continue; } // put back at a spawn
    put('place', v3.len(v3.sub(d2, d1)), b); // metres in one frame
    let q = quat.mul(b.q, quat.inv(a.q)); if (b.entry !== null) q = quat.mul(quat.mul(b.q, quat.y(b.entry)), quat.inv(a.q));
    put('turn', v3.len(quat.toVec(q)), b); put('speed', Math.abs(b.speed - a.speed), b);
    const e1 = v3.sub(a.eye, z.eye), e2 = v3.sub(b.eye, a.eye); put('eye', v3.len(v3.sub(e2, e1)), b);
    const l = f => v3.norm(v3.sub(f.at, f.eye)); put('look', Math.acos(Math.min(1, v3.dot(l(a), l(b)))), b);
  }
  return { ...w, at };
}
export const show = r => r.frames.filter((_, i) => i % 6 === 0).map(f => `${f.t.toFixed(2)} ${f.mode} ${f.p.map(x => x.toFixed(2))} v${f.speed.toFixed(1)} ${f.trick || ''} ${f.body ? f.body.toFixed(0) : ''}`).join('\n');
