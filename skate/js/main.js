// The game: brings the parts together and runs them once for every picture on the screen.
import { v3, quat, mat4, clamp, smooth, damp } from './core/math.js';
import { B, COUNT, newPose } from './core/rig.js';
import { createBus } from './core/bus.js';
import { createEngine } from './engine/index.js';
import { loadSkater, createSkater } from './skater/index.js';
import { buildPark, parkMap } from './park/index.js';
import { MAPS, openMap } from './park/maps.js';
import { createWorld, createSim, createCamera } from './sim/index.js';
import { createRagdoll, createLooseBoard } from './sim/ragdoll.js';
import { createAnimator } from './anim/index.js';
import { createRules } from './rules/index.js';
import { createInput, createUi } from './ui/index.js';
import { createAudio } from './audio/index.js';
import { createLetters, createShow } from './extras.js';

const $ = id => document.getElementById(id), q = new URLSearchParams(location.search), TESTING = q.has('test');
const bar = $('bar'), tell = $('tell'); const loading = (k, text) => { bar.style.transform = `scaleX(${clamp(k)})`; if (text) tell.textContent = text; };
const breathe = () => new Promise(r => setTimeout(r, 0));
const VIEW = { near: 'close', mid: 'normal', far: 'far', low: 'filmer' };

export async function start() {
  const canvas = $('view'), root = $('ui');
  loading(0.03, 'Putting your shoes on');
  const got = await loadSkater('assets/', k => loading(0.03 + k * 0.32));
  loading(0.36, 'Pouring the concrete'); await breathe();
  const asked = new URLSearchParams(location.search).get('map'), park = MAPS.some(m => m.id === asked) ? await openMap(asked) : buildPark(), world = createWorld(park.solid, park.edges); if (!park.parkMap) park.parkMap = parkMap;
  loading(0.5, 'Waxing the ledges'); await breathe();
  const E = createEngine(canvas, { quality: 'auto' }), bus = createBus();
  E.sun(park.light.sun); if (park.light.sky) E.sky(park.light.sky); if (park.light.fog) E.fog(park.light.fog); if (park.light.look) E.look(park.light.look);
  const looks = new Map(), look = name => { if (!looks.has(name)) looks.set(name, E.material(park.materials[name] || {})); return looks.get(name); };
  for (const c of park.chunks) E.add(E.mesh(c), look(c.material), { castShadow: c.castShadow !== false, name: c.name });
  for (const i of park.instances) E.add(E.mesh(i.mesh), look(i.material), { instances: i.matrices, castShadow: i.castShadow !== false, name: i.name });
  const skater = createSkater(E, got), anim = createAnimator(), R = createRagdoll({ world, bus }), LB = createLooseBoard({ world, bus });
  const rules = createRules({ bus, park }), sim = createSim({ world, spawns: park.spawns, bus, rules, bounds: park.bounds, low: park.low }), cam = createCamera({ world }), S = sim.state;
  const letters = createLetters(E, rules), show = createShow(E, anim), audio = createAudio({ bus }), input = createInput(root); letters.build();

  // ---------------------------------------------------------------- what the menus ask for
  let ui = null, playing = false, spun = 0; const showSpot = flatSpot(world, park);
  const settings = {
    stance: v => sim.set({ stance: v }), assist: v => sim.set({ assists: v }), camera: v => { if (VIEW[v]) cam.set(VIEW[v]); }, quality: v => E.setQuality(v),
    sfx: v => audio.volume({ sfx: v }), music: v => audio.volume({ music: ui?.settings.musicOn === false ? 0 : v }), musicOn: v => { audio.volume({ music: v ? ui.settings.music : 0 }); }, calm: v => { cam.calm = v; },
  };
  const asks = {
    gesture: () => audio.start(), setting: a => settings[a.key]?.(a.value),
    play: () => { playing = true; if (home !== null) { sim.respawn(first); home = null; } cam.reset(); }, title: () => { playing = false; spun = 0; facing = yawNow(); }, pause() {}, resume() {},
    respawn: a => { sim.respawn(a.index); cam.reset(); },
    music: a => audio.music[a.what]?.(), reset: () => { rules.resetProgress(); letters.build(); },
    preview: a => { if (a.def) show.start(a.def, a); }, previewSpeed: a => { show.speed = a.value; }, previewTurn: a => { show.turn -= a.dx; show.tilt = clamp(show.tilt + a.dy, -0.05, 1.35); }, previewStop: () => show.stop(),
  };
  ui = createUi({ root, bus, rules, input, park, onAction: a => asks[a.type]?.(a) });
  for (const k in settings) if (k in ui.settings) settings[k](ui.settings[k]);

  // ---------------------------------------------------------------- the picture
  const named = r => Math.max(0, park.spawns.findIndex(s => r.test(s.name))), pose = newPose(), before = newPose(), seen = newPose(); let lastDt = 1 / 60, falling = false, rest = 0, shut = 0, wheel = 0, time = 0, home = named(/^hip$/i), facing = park.spawns[home].yaw; const first = named(/street east/i);
  const copy = (a, b) => { for (let i = 0; i < COUNT; i++) { b.p[i] = [...a.p[i]]; b.q[i] = [...a.q[i]]; } b.board.p = [...a.board.p]; b.board.q = [...a.board.q]; };
  const yawNow = () => { const f = quat.rot(S.rot, [0, 0, 1]); return Math.atan2(f[0], f[2]); }; sim.respawn(home);

  bus.on('bail', () => {
    const b = S.bail || { vel: S.vel, spin: [0, 0, 0] }; falling = true; rest = 0;
    R.start(seen, b.vel, b.spin, { prev: before, dt: lastDt, up: b.n, cause: b.cause, knee: b.knee }); LB.from(seen, before, lastDt, b.vel);
  });
  bus.on('bodyHit', h => { if (h.v > 2.5) shut = 0.35; dust(h.pos, h.v, 5); });
  bus.on('respawn', () => { falling = false; if (R.settled === false) R.settled = true; });
  bus.on('getup', () => { if (falling) { falling = false; anim.from(seen); } });
  bus.on('combo', c => { if (c.points > 8000) anim.celebrate?.(); });

  // Dust and sparks.
  const metal = m => /steel|metal|rail|coping|pipe/.test(m || '');
  const dust = (p, v, n = 6) => p && E.dust.burst(p, [0, 0.15, 0], { kind: 'dust', n: Math.min(14, n + v | 0), alpha: clamp(v * 0.03, 0.04, 0.2), size: 0.05, grow: 0.25 + v * 0.02 });
  bus.on('land', l => { if (l.v > 1.5) dust(l.pos || S.pos, l.v, 4); }); bus.on('boardHit', h => { if (h.v > 1.5 && !metal(h.mat)) dust(h.pos, h.v * 0.6, 2); });
  let grain = 0; const scrapes = dt => {
    const sp = Math.abs(S.speed || v3.len(S.vel)); grain += dt * sp; if (grain < 0.12) return; grain = 0; const back = v3.mul(S.vel, 0.35);
    if (S.mode === 'grind' && sp > 1) { const m = metal(S.grind?.edge?.type === 'ledge' ? S.grind.edge.mat || 'concrete' : S.grind?.edge?.type || S.grind?.mat); if (m) E.dust.burst(v3.add(S.pos, [0, 0.01, 0]), back, { kind: 'spark', n: 1 + (sp > 4) }); else E.dust.burst(S.pos, v3.mul(back, 0.4), { kind: 'dust', n: 1, alpha: 0.10 }); }
    else if (S.slide && sp > 1.5) for (const k of [-1, 1]) E.dust.burst(v3.add(S.pos, quat.rot(S.rot, [0, 0.02, 0.36 * k])), v3.mul(back, 0.6), { kind: 'dust', n: 1, alpha: 0.12 });
    else if (falling && R.scrape > 0.25) E.dust.burst([pose.p[0][0], pose.p[0][1] - 0.12, pose.p[0][2]], v3.mul(back, 0.3), { kind: 'dust', n: 1, alpha: 0.10 });
  };

  // Shade on the ground under feet, wheels and body.
  const near = new Float32Array(48);
  const touches = p => { let n = 0; const put = (a, r) => { near[n++] = a[0]; near[n++] = a[1]; near[n++] = a[2]; near[n++] = r; }, b = p.board;
    for (const s of [1, -1]) for (const z of [0.21, -0.21]) put(v3.add(b.p, quat.rot(b.q, [0.09 * s, 0.03, z])), 0.032); put(v3.add(b.p, quat.rot(b.q, [0, 0.09, 0])), 0.10);
    for (const f of ['L', 'R']) put(v3.add(p.p[B['foot' + f]], quat.rot(p.q[B['foot' + f]], [0, -0.03, 0.05])), 0.075); put(p.p[B.hips], 0.17); put(p.p[B.chest], 0.19); put(p.p[B.head], 0.13); put(p.p[B.handL], 0.06); put(p.p[B.handR], 0.06); E.contacts(near, 12); };

  // ---------------------------------------------------------------- one frame
  const IDLE = { x: 0, y: 0, cx: 0, cy: 0, dir: 0, pressed: {}, released: {} }; let view = null;
  function frame(dt) {
    time += dt; const I0 = input.update(dt), run = playing && !ui.held && !show.on, I = run ? I0 : IDLE, go = run || !playing && !show.on;
    if (show.on) {
      const p = show.update(dt, showSpot); skater.setPose(p, dt, show.roll); touches(p); view = show.camera(dt, canvas.clientWidth || innerWidth, canvas.clientHeight || innerHeight, showSpot); letters.update(dt, time);
      ui.update(S, dt); audio.update(S, 0, view); E.render({ ...view, focus: p.p[0] }, dt, time); return;
    }
    if (go) {
      const P = I.pressed; if (S.mode === 'bail' && falling && S.modeT > 0.35 && (P.board || P.ollie)) sim.getup(R.lying); // no need to wait until he lies still
      sim.advance(I, cam.yaw, dt);
      const n = Math.max(1, Math.round(dt * 120)), h = dt / n;
      if (S.mode === 'bail' && falling) {
        for (let i = 0; i < n; i++) { LB.step(h, R); R.step(h); } R.pose(pose); pose.board.p = [...LB.p]; pose.board.q = [...LB.q]; sim.track(R.root);
        if (R.settled && (rest += dt) > 0.25) sim.getup(R.lying);
      } else {
        const a = anim.update(S, dt); copy(a, pose);
        if (S.board === 'loose') { for (let i = 0; i < n; i++) LB.step(h); pose.board.p = [...LB.p]; pose.board.q = [...LB.q]; }
        else if (S.board === 'fly') { const k = smooth(0, 0.45, S.boardT); pose.board.p = v3.add(v3.lerp(LB.p, pose.board.p, k), [0, 0.35 * Math.sin(Math.PI * k), 0]); pose.board.q = quat.slerp(quat.mul(LB.q, quat.z(k * Math.PI * 2 * 0)), pose.board.q, k); }
      }
      const speed = S.board === 'loose' ? LB.roll : S.mode === 'ride' && !S.slide || S.mode === 'manual' || S.mode === 'wall' ? S.speed * (S.travel || 1) : null; wheel = speed === null ? damp(wheel, 0, 0.8, dt) : speed;
      S.loose = S.board === 'loose' || S.mode === 'bail' ? { roll: LB.roll, scrape: LB.scrape, body: S.mode === 'bail' ? R.scrape : 0 } : null;
      shut = Math.max(0, shut - dt); skater.setPose(pose, dt, wheel * dt, falling && (shut > 0 || R.stage === 'loose') ? 1 : 0);
      copy(seen, before); copy(pose, seen); lastDt = dt; scrapes(dt); if (playing) rules.update(S, dt);
    }
    if (playing) { cam.aspect = innerWidth / Math.max(1, innerHeight); if (go || !view) view = cam.update(S, I, go ? dt : 1e-4, pose); }
    else { // the title: slowly round him
      spun += dt * (ui.settings.calm ? 0 : 0.12); const narrow = innerHeight > innerWidth, a = facing - 0.42 + Math.sin(spun) * 0.42, d = narrow ? 5.6 : 3.1, r = [Math.cos(a), 0, -Math.sin(a)], base = pose.p[0];
      const at = v3.add([base[0], base[1] + (narrow ? 0.42 : 0.12), base[2]], v3.mul(r, narrow ? -0.36 : -0.95)); view = { eye: v3.add(at, [Math.sin(a) * d, narrow ? 0.05 : 0.12, Math.cos(a) * d]), at, up: [0, 1, 0], fovY: 0.72, near: 0.08, far: 600 };
    }
    touches(pose); letters.update(go ? dt : 0, time); ui.update(S, dt); audio.update(S, go ? dt : 0, view);
    E.render({ ...view, focus: pose.p[0] }, go ? dt : 0, time);
    const h = E.project([pose.p[B.head][0], pose.p[B.head][1] + 0.38, pose.p[B.head][2]]); if (h) ui.balanceAt(h[0], h[1]);
  }

  loading(0.6, 'Tightening the trucks'); frame(1 / 60);
  await E.prepare(k => loading(0.6 + 0.4 * k)); frame(1 / 60); loading(1, 'Drop in'); document.body.classList.add('ready'); setTimeout(() => $('load')?.remove(), 700);
  const T = { E, S, sim, cam, rules, ui, input, anim, R, LB, park, world, bus, audio, show, letters, frame, pose, get playing() { return playing; }, get view() { return view; } }; window.game = T;
  addEventListener('resize', () => E.resize());
  if (TESTING) return T; // the test scripts turn the crank themselves
  let was = performance.now(), wrong = 0;
  const loop = now => { requestAnimationFrame(loop); const dt = clamp((now - was) / 1000, 0, 0.1); was = now; if (dt <= 0) return; try { frame(dt); wrong = 0; } catch (e) { console.error('[game]', e); if (++wrong === 3) sim.respawn(); } };
  requestAnimationFrame(loop); return T;
}

/** A straight flat run for the trick book: the start whose ground is level the furthest both ways. */
function flatSpot(world, park) {
  let best = null, far = -1;
  for (const s of park.spawns) for (let k = 0; k < 8; k++) {
    const yaw = s.yaw + k * Math.PI / 4, d = [Math.sin(yaw), 0, Math.cos(yaw)], r = [d[2], 0, -d[0]]; const free = way => { let l = 0; for (; l < 9; l += 0.4) for (const w of [-0.7, 0, 0.7]) { const h = world.ray([s.pos[0] + d[0] * l * way + r[0] * w, s.pos[1] + 2.2, s.pos[2] + d[2] * l * way + r[2] * w], [0, -1, 0], 3); if (!h || Math.abs(h.p[1] - s.pos[1]) > 0.03) return l; } return l; };
    const a = free(1), b = free(-1), l = Math.min(a + b, 12); if (l > far) { far = l; const o = (a - b) / 2; best = { pos: v3.add(s.pos, v3.mul(d, o)), yaw, name: s.name, l: a + b }; }
  }
  return best;
}

if (!q.has('hold')) start().catch(e => { console.error(e); tell.textContent = 'Something went wrong while loading. Reload the page to try again.'; document.body.classList.add('failed'); });
void mat4;
