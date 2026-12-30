// The opening scene. He skates up the big quarter pipe, does his trick over the edge, comes down, snakes left and right
// towards the camera, slides to a stop, kicks the board up into his hand and smiles. Then the title comes.
// It is the real skating with a hidden hand on the buttons, always in steps of the same length, so it is the same
// every time and on every machine; what is shown lies between two steps, so slow motion stays smooth.
import { v3, quat, smooth, lerp, clamp, wrapAngle } from '../core/math.js';
import { newPose, COUNT, B } from '../core/rig.js';

const STEP = 1 / 60, LANE = 24.7, STOP = 27.0;
const NAMES = ['ollie', 'flip', 'grab', 'grind', 'board', 'stanceKey', 'special'];
const LONGEST = { roll: 5, air: 4, down: 3, snake: 6, brake: 3, kick: 3, smile: 1.9 }; // no part goes on for ever

const copy = (a, b) => { for (let i = 0; i < COUNT; i++) { b.p[i] = [...a.p[i]]; b.q[i] = [...a.q[i]]; } b.board.p = [...a.board.p]; b.board.q = [...a.board.q]; };

/** G: from createPlay, standing in Dozy Park. */
export function createIntro(G) {
  const { S, sim, rules } = G, m = sim.m, old = newPose(), now = newPose(), pose = newPose(), pick = rules.pick, stance = S.stance;
  const I = { x: 0, y: 0, cx: 0, cy: 0, dir: 0, taps: 0, pressed: {}, released: {} }, held = {};
  const it = { pose, wheel: 0, view: null, smile: 0, over: false, fell: false, stage: 'roll', t: 0, all: 0, shot: 'chase', slow: 1, aspect: 1.78 };
  let left = 0, wheel0 = 0, wheel1 = 0, shotT = 0, look = 0, body = [0, 0, 0];
  // A McTwist that takes its time: the whole of the big air.
  const best = rules.byId.mctwist, trick = { ...best, move: { ...best.move, dur: 1.02 } };

  /** Buttons for this step: `on` is the one held down. */
  function hold(x, y, on) {
    I.x = x; I.y = y; for (const n of NAMES) { const is = on === n, was = !!held[n]; I[n] = is; I.pressed[n] = is && !was; I.released[n] = was && !is; held[n] = is; }
  }
  function stage(s) { it.stage = s; it.t = 0; }
  /** The stick that brings him onto a line: he heads for a point of it ahead of him. way: 1 towards the ramp, -1 back. */
  function steer(way, line, ahead, k) {
    const want = Math.atan2(way * ahead, line(S.pos[0] + way * ahead) - S.pos[2]), have = Math.atan2(m.dir[0], m.dir[2]);
    return clamp(-wrapAngle(want - have) * k, -1, 1);
  }
  const straight = () => LANE;
  /** The snake: left, right, left, right, with a straight bit before and after. */
  const snake = x => LANE + 0.35 - 0.95 * Math.sin((41.8 - x) / 8.0 * Math.PI * 2) * smooth(43.5, 41.5, x) * smooth(STOP + 1.5, STOP + 4.5, x);

  function drive() {
    it.t += STEP; const s = it.stage, x = S.pos[0], y = S.pos[1];
    if (s === 'roll') {
      m.v = Math.min(9.15, m.v + (x > 33 ? 5.2 : 1.0) * STEP); const flat = y < 0.12;
      hold(flat ? steer(1, straight, 3, 2.2) : 0, flat ? 1 : 0, y > 1.2 && y < 2.75 ? 'ollie' : '');
      if (S.mode === 'air') stage('air');
    } else if (s === 'air') {
      hold(0, 0, it.t < 0.07 ? 'special' : ''); if (S.mode !== 'air') stage('down');
    } else if (s === 'down') {
      hold(0, 0, ''); m.v = Math.max(6.2, m.v - 7 * STEP); if (x < 44 && y < 0.1) stage('snake');
    } else if (s === 'snake') {
      m.v = Math.max(5.1, m.v - 2.4 * STEP); hold(steer(-1, snake, 1.5, x < STOP + 3.5 ? 2.5 : 4), 0, ''); if (x < STOP + 1.5 || x < STOP + 5 && Math.atan2(m.dir[0], m.dir[2]) > -1.62) stage('brake');
    } else if (s === 'brake') {
      hold(-0.7, -1, ''); if (m.v < 0.1) { stage('kick'); }
    } else if (s === 'kick') {
      hold(0, 0, it.t > 0.30 && it.t < 0.38 ? 'board' : ''); if (S.board === 'hand' && S.boardT > 0.85) stage('smile');
    } else { hold(0, 0, ''); if (s === 'title') return; }
    if (S.mode === 'bail') { it.fell = true; it.over = true; }
    if (it.t > LONGEST[s]) it.over = true;
  }
  function step() {
    copy(now, old); wheel0 = wheel1; drive(); G.frame(STEP, I, false); copy(G.pose, now); wheel1 = G.wheel; it.all += STEP;
  }
  function between(k) {
    for (let i = 0; i < COUNT; i++) { pose.p[i] = v3.lerp(old.p[i], now.p[i], k); pose.q[i] = quat.slerp(old.q[i], now.q[i], k); }
    pose.board.p = v3.lerp(old.board.p, now.board.p, k); pose.board.q = quat.slerp(old.board.q, now.board.q, k);
  }

  // --- the cameras. Each says where the eye is, what it looks at, and how wide it sees.
  const SHOTS = {
    // Low behind him, as a friend with a camera rolls along.
    chase: b => ({ eye: [b[0] - 1.9 - 0.25 * shotT, 0.34, b[2] + 0.72], at: [b[0] + 1.6, 0.92, b[2] - 0.12], fov: 1.12 }),
    // From the ground beside the ramp: up the wall and into the sky.
    ramp: b => ({ eye: [44.3, 0.40, 22.3], at: [b[0], b[1] + 0.90, b[2]], fov: lerp(0.90, 0.56, smooth(0.6, 4.2, b[1])) }),
    // Up there with him, slowly round him.
    sky: b => { const a = 2.35 + 0.42 * shotT; return { eye: [b[0] - 2.9 * Math.sin(a), b[1] + 0.40, b[2] + 2.9 * Math.cos(a)], at: [b[0], b[1] + 0.85, b[2]], fov: 0.76 }; },
    // Rolling away in front of him while he snakes along.
    snake: b => ({ eye: [b[0] - 3.5, 0.62, LANE + 0.1 + (b[2] - LANE) * 0.2], at: [b[0], 0.88, LANE + (b[2] - LANE) * 0.8], fov: 0.78 }),
    // On the ground where he stops.
    stop: b => ({ eye: [STOP - 1.7, 0.26, LANE - 0.3], at: [b[0], 0.98, b[2]], fov: 0.96 }),
    kick: b => ({ eye: [b[0] - 3.0 + 0.55 * smooth(0, 1.4, shotT), 0.85, b[2] - 0.85], at: [b[0], 0.95, b[2]], fov: 0.88 }),
    // Behind the title: he stands on the right with his board (on an upright phone above the menu), and the camera drifts.
    title: b => { const up = it.aspect < 1, a = 0.10 * Math.sin(shotT * 0.23), k = up ? 0 : 0.62; return { eye: [b[0] - 2.75, 1.10 + 0.05 * Math.sin(shotT * 0.31), b[2] - 0.75 + a], at: [b[0], up ? 0.62 : 0.98, b[2] - k], fov: 0.72 }; },
    face: b => { const h = pose.p[B.head]; return { eye: [h[0] - 0.92 + 0.10 * smooth(0, 2, shotT), h[1] + 0.05, h[2] - 0.26], at: [h[0], h[1] + 0.045, h[2]], fov: 0.42 }; },
  };
  function shoot(real) {
    const s = it.stage, want = s === 'roll' ? (body[0] > 41.5 ? 'ramp' : 'chase') : s === 'air' ? (it.t > 0.30 && it.t < 1.0 ? 'sky' : 'ramp') : s === 'down' ? 'ramp' : s === 'snake' ? 'snake' : s === 'brake' ? 'stop' : s === 'kick' ? (it.t > 0.22 ? 'kick' : 'stop') : s === 'title' ? 'title' : 'face';
    if (want !== it.shot) { it.shot = want; shotT = 0; } else shotT += real;
    const c = SHOTS[it.shot](body), wide = clamp(1.45 / Math.max(0.3, it.aspect), 1, 2.1); // upright phones: wider, so that he stays in the picture
    it.view = { eye: c.eye, at: c.at, up: [0, 1, 0], fovY: 2 * Math.atan2(Math.tan(c.fov / 2) * wide, 1), focus: [...body] };
  }
  /** His eyes find the camera, and he smiles. */
  function face(real) {
    const last = it.stage === 'smile' || it.stage === 'title', on = last || it.stage === 'kick' && it.t > 1.0; look = clamp(look + (on ? real / 0.45 : -real / 0.3), 0, 1); it.smile = it.stage === 'smile' ? smooth(0.2, 0.7, it.t) : it.stage === 'title' ? 1 : 0;
    if (look <= 0 || !it.view) return;
    const h = pose.p[B.head], e = it.view.eye, to = quat.look(v3.norm([e[0] - h[0], (e[1] - h[1] - 0.05) * 0.8, e[2] - h[2]]), [0, 1, 0]), k = smooth(0, 1, look), tilt = quat.mul(to, quat.mul(quat.x(-0.05 * it.smile), quat.z(0.09 * it.smile))), turn = quat.slerp(pose.q[B.head], tilt, k * 0.94);
    pose.q[B.neck] = quat.slerp(pose.q[B.neck], quat.slerp(pose.q[B.neck], to, 0.4), k); pose.q[B.head] = turn;
  }

  /** One drawn frame. Slow motion at the top of the air. */
  it.frame = dt => {
    if (it.stage === 'air') it.slow = lerp(1, 0.38, smooth(0.28, 0.42, it.t) * smooth(1.05, 0.85, it.t)); else it.slow = 1;
    left += Math.min(dt, 0.1) * it.slow; while (left >= STEP && !it.over) { left -= STEP; step(); }
    const k = it.over ? 1 : left / STEP; between(k); it.wheel = lerp(wheel0, wheel1, k); body = [pose.p[0][0], pose.p[0][1] - 0.92, pose.p[0][2]];
    if (S.mode === 'ride' || S.mode === 'walk') body[1] = lerp(S.pos[1], body[1], 0.3); shoot(dt); face(dt); return it;
  };
  /** Straight to the end: he stands there with his board while the title is up. */
  it.title = () => {
    if (it.stage === 'title') return; it.over = false;
    if (it.stage !== 'smile') { // cut short: put him there, and let him pick the board up out of sight
      sim.place([STOP + 0.5, 0, LANE], -0.92); for (let i = 0; i < 45; i++) { hold(0, 0, i === 3 ? 'board' : ''); G.frame(1 / 30, I, false); } copy(G.pose, now); copy(now, old); wheel0 = wheel1 = G.wheel; left = 0;
    }
    stage('title');
  };
  /** Takes the hidden hand off the buttons. */
  it.finish = () => { rules.pick = pick; sim.set({ stance }); };
  sim.set({ stance: 'regular' }); // the cameras stand where they see his face
  rules.pick = q => q.context === 'special' ? trick : pick(q);
  sim.place([28.4, 0, LANE], Math.PI / 2); m.v = 4.4; for (let i = 0; i < 12; i++) step(); it.all = 0; it.t = 0;
  return it;
}
