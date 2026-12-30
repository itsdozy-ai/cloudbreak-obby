// One player skating, without a screen: buttons in, pose and camera out. Roblox and the comparison test run this.
import { createWorld, createSim, createCamera } from '../sim/index.js';
import { createRagdoll, createLooseBoard } from '../sim/ragdoll.js';
import { createAnimator } from '../anim/index.js';
import { createRules } from '../rules/index.js';
import { createBus } from '../core/bus.js';
import { newPose, COUNT } from '../core/rig.js';
import { quat, v3, smooth, damp } from '../core/math.js';

/** Copies pose a into pose b, number by number into the lists b already has: this runs three times a picture. */
const copy = (a, b) => {
  const ap = a.p, bp = b.p, aq = a.q, bq = b.q;
  for (let i = 0; i < COUNT; i++) { const p = ap[i], o = bp[i], q = aq[i], r = bq[i]; o[0] = p[0]; o[1] = p[1]; o[2] = p[2]; r[0] = q[0]; r[1] = q[1]; r[2] = q[2]; r[3] = q[3]; }
  const p = a.board.p, o = b.board.p, q = a.board.q, r = b.board.q; o[0] = p[0]; o[1] = p[1]; o[2] = p[2]; r[0] = q[0]; r[1] = q[1]; r[2] = q[2]; r[3] = q[3];
};
const IDLE = { x: 0, y: 0, cx: 0, cy: 0, dir: 0, pressed: {}, released: {} };

export function createPlay({ park, store = null }) {
  const bus = createBus(), world = createWorld(park.solid, park.edges), rules = createRules({ bus, park, store });
  const sim = createSim({ world, spawns: park.spawns, bus, rules, bounds: park.bounds, low: park.low }), S = sim.state, cam = createCamera({ world });
  const anim = createAnimator(), R = createRagdoll({ world, bus }), LB = createLooseBoard({ world, bus });
  const pose = newPose(), seen = newPose(), before = newPose(); let blinked = false, falling = false, early = false, rest = 0, wheel = 0, shut = 0, lastDt = 1 / 60, turned = 0;
  bus.on('bail', () => {
    const b = S.bail || { vel: S.vel, spin: [0, 0, 0] }; falling = true; early = false; rest = 0;
    R.start(seen, b.vel, b.spin, { prev: before, dt: lastDt, up: b.n, cause: b.cause, knee: b.knee }); LB.from(seen, before, lastDt, b.vel);
  });
  bus.on('bodyHit', h => { if (h.v > 2.5) shut = 0.35; });
  bus.on('getup', () => { if (falling) { falling = false; anim.from(seen); } });
  bus.on('respawn', () => { falling = false; anim.elsewhere(); if (R.settled === false) R.settled = true; cam.reset(S); });
  bus.on('combo', c => { if (c.points > 8000) anim.celebrate(); });
  const G = { bus, world, rules, sim, S, cam, anim, R, LB, pose, view: null, wheel: 0, eyes: 0 };
  /** Goes to another map. */
  G.setPark = p => { Object.assign(world, createWorld(p.solid, p.edges)); sim.setPark(p); rules.setPark(p); cam.reset(S); };
  G.frame = (dt, I = IDLE, scoring = true) => {
    const P = I.pressed; if (S.mode === 'bail' && falling && P.board) early = true; // also when it is pressed the moment he falls
    if (S.mode === 'bail' && falling && S.modeT > 0.35 && (early || P.ollie)) { sim.getup(R.lying); sim.m.hurry = early; } // no need to wait until he lies still
    sim.advance(I, cam.yaw, dt); const n = Math.max(1, Math.round(dt * 120)), h = dt / n;
    if (S.mode === 'bail' && falling) {
      for (let i = 0; i < n; i++) { LB.step(h, R); R.step(h); } R.pose(pose); pose.board.p = [...LB.p]; pose.board.q = [...LB.q]; sim.track(R.root);
      if (R.settled) { rest += dt; if (rest > 0.25) sim.getup(R.lying); }
    } else {
      copy(anim.update(S, dt), pose);
      if (S.board === 'loose') { for (let i = 0; i < n; i++) LB.step(h); pose.board.p = [...LB.p]; pose.board.q = [...LB.q]; }
      else if (S.board === 'fly' && S.blink) { // gone from there, here again
        if (S.boardT < 0.07) { pose.board.p = [...LB.p]; pose.board.q = [...LB.q]; blinked = false; } else if (!blinked) { blinked = true; bus.emit('blink', { from: [...LB.p], to: [...pose.board.p] }); }
      } else if (S.board === 'fly') { const k = smooth(0, 0.45, S.boardT); pose.board.p = v3.add(v3.lerp(LB.p, pose.board.p, k), [0, 0.35 * Math.sin(Math.PI * k), 0]); pose.board.q = quat.slerp(LB.q, pose.board.q, k); }
    }
    const speed = S.board === 'loose' ? LB.roll : (S.mode === 'ride' && !S.slide) || S.mode === 'manual' || S.mode === 'wall' ? S.speed * (S.travel || 1) : null;
    wheel = speed === null ? damp(wheel, 0, 0.8, dt) : speed; turned = (turned + wheel * dt) % 1000;
    S.loose = S.board === 'loose' || S.mode === 'bail' ? { roll: LB.roll, scrape: LB.scrape, body: S.mode === 'bail' ? R.scrape : 0 } : null;
    shut = Math.max(0, shut - dt); copy(seen, before); copy(pose, seen); lastDt = dt; if (scoring) rules.update(S, dt);
    G.wheel = turned; G.eyes = falling && (shut > 0 || R.stage === 'loose') ? 1 : 0; G.falling = falling; G.view = cam.update(S, I, dt, pose); return G;
  };
  return G;
}
