// The skating itself: from buttons and the stick to where the skater and the board are. See CONTRACT.md.
import { createMover, publish, clamp } from './mover.js';
import { ride } from './ride.js';
import { air } from './air.js';
import { grind, lip, wall } from './edges.js';
import { bail, bailStep, getup, getupStep, walk, boardButton, respawn, put } from './foot.js';
import { TUNE } from './tune.js';
import { NO_POWERS, tuned, helped, flying, land } from './powers.js';
export { createWorld } from './world.js';
export { createCamera } from './camera.js';
export { TUNE };

const NAMES = ['ollie', 'flip', 'grab', 'grind', 'board', 'stanceKey', 'special', 'camera', 'pause', 'respawn'], NONE = {};

/** world: from createWorld. bounds: [minx,minz,maxx,maxz]; outside it the skater comes back by itself. joint: metres between saw cuts (0: none). */
export function createSim({ world, spawns = [], bus, rules, bounds, joint = 3, low = world.bounds[1] - 4 }) { // low: whoever falls below it comes back
  const m = createMover({ world, bus, rules, spawns, bounds, joint }), S = m.S;
  const J = { x: 0, y: 0, dir: 0, pressed: {}, released: {} };

  function step(I, camYaw = 0, dt = 1 / 120) {
    J.x = clamp(+I.x || 0, -1, 1); J.y = clamp(+I.y || 0, -1, 1); J.dir = I.dir || 0;
    J.taps = I.taps || 0; const p = I.pressed || NONE, r = I.released || NONE; for (const n of NAMES) { J[n] = !!I[n]; J.pressed[n] = !!p[n]; J.released[n] = !!r[n]; }
    m.cam = camYaw; S.time += dt; S.modeT += dt; S.boardT += dt; S.popT += dt; S.land.t += dt; m.noLock -= dt;
    if (m.want && (m.want.t -= dt) < 0) m.want = null;
    if (rules && rules.hud && rules.hud.special !== undefined) S.special = +rules.hud.special || 0;
    if (J.pressed.grind) { const k = m.taps.grind, n = k && S.time - k.t < TUNE.trick.twoTap ? k.n % 2 + 1 : 1; m.taps.grind = { t: S.time, n }; }
    if (J.pressed.stanceKey && S.mode !== 'bail') { S.pop = -S.pop; m.bus.emit('switchPop', { pop: S.pop }); }
    if (J.pressed.respawn) { respawn(m); return S; }
    if (m.boss && (m.boss.fly || m.floats)) { if (m.boss.fly) { flying(m, J, dt); publish(m, dt); S.plan = null; return S; } land(m); }
    if (J.pressed.board) boardButton(m, J);

    switch (S.mode) {
      case 'bail': bailStep(m, J, dt); break;
      case 'getup': getupStep(m, J, dt); break;
      case 'walk': walk(m, J, dt); break;
      case 'grind': grind(m, J, dt); break;
      case 'lip': case 'plant': lip(m, J, dt); break;
      case 'wall': wall(m, J, dt); break;
      default: if (m.fly) air(m, J, dt); else ride(m, J, dt);
    }
    publish(m, dt);
    S.plan = m.fly && m.fly.plan ? m.fly.plan : null;
    const a = S.pos, b = bounds;
    if (!(Math.abs(a[0]) + Math.abs(a[1]) + Math.abs(a[2]) + Math.abs(S.rot[3]) < 1e6)) { console.error('[sim] lost the skater in', S.mode); m.safe = []; respawn(m); }
    else if (a[1] < low || (b && (a[0] < b[0] - 1 || a[2] < b[1] - 1 || a[0] > b[2] + 1 || a[2] > b[3] + 1))) respawn(m);
    return S;
  }
  /** One drawn frame of any length: as many even steps as fit. Buttons pressed or let go count once. */
  function advance(I, camYaw, frame) {
    const t = clamp(frame, 0, 0.1), n = Math.max(1, Math.round(t * 120)); if (t <= 0) return S;
    step(I, camYaw, t / n); const rest = { ...I, pressed: NONE, released: NONE }; for (let i = 1; i < n; i++) step(rest, camYaw, t / n); return S;
  }
  const sim = {
    state: S, step, advance, m,
    respawn: i => respawn(m, i),
    place: (pos, yaw = 0) => put(m, { pos: [...pos], yaw }),
    /** Another map: the world has already been changed. */
    setPark(p) { m.spawns = spawns = p.spawns; m.bounds = bounds = p.bounds; low = p.low ?? world.bounds[1] - 4; m.floor = low + 4; m.safe = []; respawn(m, 0); },
    set({ stance, assists } = {}) { if (stance) S.stance = stance; if (assists && TUNE.assist[assists]) { m.level = assists; m.A = m.boss ? helped(m.boss, assists) : TUNE.assist[assists]; } },
    /** What the owner of the game can do, see powers.js. Everything off: the ordinary game. */
    power(p) { const on = { ...NO_POWERS, ...(m.boss || {}), ...p }, any = Object.values(on).some(Boolean); m.boss = any || m.floats ? on : null; m.T = tuned(on); m.A = helped(on, m.level); m.floor = low + 4; },
    bail: cause => bail(m, cause || 'asked'),
    /** While the ragdoll runs: where its hips are, so that S.pos and the camera follow. */
    track(pos) { if (S.mode !== 'bail') return; m.tracked = S.time; m.p = [pos[0], pos[1], pos[2]]; publish(m, 0, true); },
    getup: lying => getup(m, lying),
  };
  if (spawns.length || world.triangles) respawn(m, 0);
  return sim;
}
