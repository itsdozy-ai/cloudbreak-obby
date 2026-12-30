// Runs every trick and every other movement through the animator and measures what an eye would catch:
// stretched bones, joints past their range, feet off the deck, hands that miss the board, snaps, hands in the body.
//   node tests/anim.mjs [part of a name] [--all: print every line] [--fps=60]
import { v3, quat } from '../js/core/math.js';
import { B, BONES, COUNT, PARENT, LENGTH, ANKLE } from '../js/core/rig.js';
import { createAnimator } from '../js/anim/index.js';
import { stage } from '../js/anim/stage.js';
import { TRICKS } from '../js/rules/tricks.js';
import { SCENES } from '../tools/anim-scenes.mjs';

const arg = process.argv.slice(2), flag = n => arg.find(a => a.startsWith('--' + n)), only = arg.find(a => !a.startsWith('--')), fps = +(flag('fps')?.split('=')[1] || 60), DEG = 180 / Math.PI;
const inv = quat.inv, mul = quat.mul, rot = quat.rot, { sub, len, dist, dot, norm } = v3;
const angle = (a, b) => len(quat.toVec(mul(a, inv(b)))) * DEG, bend = (p, a, b, c) => Math.acos(Math.max(-1, Math.min(1, dot(norm(sub(p[b], p[a])), norm(sub(p[c], p[b])))))) * DEG;
/** Distance from c to the line piece a-b. */
export const gap = (c, a, b) => { const d = sub(b, a), t = Math.max(0, Math.min(1, dot(sub(c, a), d) / dot(d, d))); return dist(c, v3.mad(a, d, t)); };
// Largest values allowed.
export const MAX = { bone: 0.002, knee: 158, elbow: 152, hip: 150, hipBack: 48, head: 80, wrist: 78, foot: 0.012, hand: 0.03, snap: 0.145, twist: 40, body: 0.028, ground: 0.03, deck: 0.03 };

/** Watches one run. add(S, pose, A) every frame; worst: name -> [value, when]. */
export function watch(dt) {
  const w = {}, put = (k, x, t, what = '') => { if (!(x <= (w[k]?.[0] ?? -1))) w[k] = [x, t, what]; }; let a = null, b = null, skip = 0;
  return { worst: w, add(S, pose, A) {
    const t = S.time, C = A.debug.C, p = pose.p, q = pose.q, easing = A.debug.M.old;
    if (![...p.flat(), ...q.flat(), ...pose.board.p, ...pose.board.q].every(Number.isFinite)) { put('nan', 1, t); return; }
    const F = inv(S.rot), local = v => rot(F, sub(v, S.pos));
    if (!easing) for (let i = 1; i < COUNT; i++) put('bone', Math.abs(dist(p[i], p[PARENT[i]]) - LENGTH[i]), t, BONES[i]);
    if (!easing) for (const s of ['L', 'R']) {
      const T = B['thigh' + s], K = B['shin' + s], E = B['foot' + s], i = s === 'L' ? 0 : 1;
      put('knee', bend(p, T, K, E), t, s); put('elbow', bend(p, B['arm' + s], B['fore' + s], B['hand' + s]), t, s);
      const th = rot(inv(q[B.hips]), norm(sub(p[K], p[T]))), fl = Math.atan2(th[2], -th[1]) * DEG; put('hip', Math.max(0, fl), t, s); if (th[1] < -0.3) put('hipBack', Math.max(0, -fl), t, s);
      put('wrist', angle(q[B['hand' + s]], q[B['fore' + s]]) > 0 ? Math.acos(Math.max(-1, Math.min(1, dot(norm(sub(p[B['fingers' + s]], p[B['hand' + s]])), rot(q[B['fore' + s]], norm(sub([0.594, 0.951, 0.005], [0.538, 1.024, -0.005]).map((x, k) => k || !i ? x : -x))))))) * DEG : 0, t, s);
      const f = C.foot[i], h = C.hand[i], at = (l, o = [0, 0, 0]) => v3.add(C.board.p, rot(C.board.q, v3.add(l.held.p, rot(l.held.q, o)))), ball = [0, -ANKLE, 0.115];
      if (f.w === 1) put('foot', dist(local(v3.add(p[E], rot(q[E], ball))), at(f, ball)), t, s);
      if (h.w === 1) put('hand', dist(local(p[B['hand' + s]]), at(h)), t, s);
      // The hand and the elbow outside the trunk and the head.
      for (const [j, r] of [['hand', 0.05], ['fore', 0.03]]) { const c = p[B[j + s]]; put('body', Math.max(0, 0.115 + r - gap(c, p[B.spine], v3.lerp(p[B.chest], p[B.neck], 0.6)), 0.105 + r - dist(c, v3.add(p[B.head], rot(q[B.head], [0, 0.10, 0.01])))), t, j + s); }
      const low = Math.min(...[[0, -ANKLE, -0.075], [0, -ANKLE, 0.12]].map(o => v3.add(p[E], rot(q[E], o))[1])); if (S.mode === 'ride' || S.mode === 'walk' && !S.climb) put('ground', Math.max(0, S.pos[1] - low) * (S.ground?.n?.[1] > 0.99 && Math.abs(S.rot[0]) + Math.abs(S.rot[2]) < 0.05 ? 1 : 0), t, s);
      if (f.w < 1) { const c = rot(inv(pose.board.q), sub(v3.add(p[E], rot(q[E], [0, -ANKLE, 0.05])), pose.board.p)); if (rot(pose.board.q, [0, 1, 0])[1] > 0.35 && Math.abs(c[0]) < 0.10 && Math.abs(c[2]) < 0.27) put('deck', c[1] > 0.03 && c[1] < 0.105 && S.board === 'feet' ? 0.105 - c[1] : 0, t, s); }
    }
    put('head', len(quat.toVec(mul(inv(q[B.chest]), q[B.head]))) * DEG, t);
    // Snaps: how far each joint is from where its speed was taking it, seen from the rider's own frame.
    const now = { w: p.map(v => [...v]), p: p.map(local), q: q.map(x => mul(F, x)), bp: local(pose.board.p), t };
    if (a && b && skip <= 0) for (let i = 0; i < COUNT; i++) {
      const j = Math.min(len(sub(sub(now.p[i], b.p[i]), sub(b.p[i], a.p[i]))), len(sub(sub(now.w[i], b.w[i]), sub(b.w[i], a.w[i])))); // a frame that starts to turn under him is not a snap put('snap', j, t, BONES[i]);
      if (!/hand|thumb|fing/.test(BONES[i])) put('twist', angle(now.q[i], b.q[i]) * 60 * dt, t, BONES[i]);
    }
    if (A.debug.jumped) { a = b = null; skip = 2; } else { a = b; b = now; } skip--;
  } };
}

function run(make, stance) {
  const A = createAnimator(), R = make(stance, A), dt = 1 / fps, W = watch(dt), ms = []; let turn = null, last = null, roll = 0, first = null, end = null;
  for (let t = 0; t < R.dur; t += dt) {
    const S = R.at(t), t0 = performance.now(), pose = A.update(S, dt); ms.push(performance.now() - t0); W.add(S, pose, A);
    const q = pose.board.q; if (last) roll += quat.toVec(mul(inv(last), q))[2] * DEG; last = q.slice(); if (t < 0.4) first = q.slice(); end = q.slice(); void turn;
  }
  const z = q => { const v = rot(q, [0, 0, 1]); return Math.atan2(v[0], v[2]) * DEG; };
  return { worst: W.worst, ms: ms.reduce((s, x) => s + x, 0) / ms.length, roll, yaw: z(end) - z(first) };
}
if (process.argv[1] && import.meta.url.endsWith(process.argv[1].split('/').pop())) {
  let bad = 0, n = 0, ms = 0; const count = {};
  const jobs = [...Object.entries(SCENES).map(([id, f]) => [id, f, null]), ...TRICKS.map(d => [d.id, s => stage(d, { stance: s }), d])].filter(j => !only || j[0].includes(only));
  for (const [id, make, def] of jobs) for (const stance of ['regular', 'goofy']) {
    let r; try { r = run(make, stance); } catch (e) { bad++; console.log('FAIL', id, stance, e.stack.split('\n').slice(0, 3).join(' ')); continue; }
    n++; ms += r.ms; const over = Object.entries(r.worst).filter(([k, v]) => k === 'nan' || v[0] > MAX[k]);
    const m = def?.move, sx = stance === 'goofy' ? -1 : 1;
    if (m && m.roll !== undefined && !m.invert && !m.phases && /^(flip|basic|air)$/.test(def.family) && def.id !== 'powerslide') { // the board has really turned as the table says
      const off = (((r.yaw + (m.shuv || 0) * sx) % 360) + 540) % 360 - 180; if (Math.abs(off) > 12) over.push(['yaw', [off, 0, `is ${r.yaw.toFixed(0)}`]]);
      if (!m.pitch && Math.abs(Math.abs(r.roll) - 360 * Math.abs(m.roll)) > (m.pitch || (m.shuv || 0) !== (m.body || 0) ? 150 : 95)) over.push(['roll', [r.roll, 0, 'of ' + 360 * m.roll]]);
    }
    if (over.length) { bad++; for (const [k] of over) count[k] = (count[k] || 0) + 1; }
    if (over.length || flag('all')) console.log(over.length ? 'x ' : 'ok', id.padEnd(26), stance === 'goofy' ? 'g' : 'r', (flag('all') && !over.length ? Object.entries(r.worst) : over).map(([k, v]) => `${k} ${v[0].toFixed(3)}@${v[1].toFixed(2)}${v[2]}`).join('  '));
  }
  console.log(`${n} runs, ${bad} with something over the limit`, count, `${(ms / n).toFixed(3)} ms a frame`); process.exitCode = bad ? 1 : 0;
}
