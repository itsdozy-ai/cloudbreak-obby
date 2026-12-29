// Things the game itself adds to the park: the five letters to collect, and the small sets for the trick book.
import { v3, quat, mat4 } from './core/math.js';
import { outline } from './ui/letters.js';
import { box, cylinder, merge, paint, transform } from './engine/shapes.js';
import { stage } from './anim/stage.js';

/** S, K, A, T, E floating in the park. */
export function createLetters(E, rules) {
  const nodes = new Map(), M = new Float32Array(16), S = 0.62, LAYERS = 9;
  const picture = letter => { const c = document.createElement('canvas'), g = c.getContext('2d'), o = outline(letter); c.width = c.height = 256; g.translate(128 - o.w * 1.1, 18); g.scale(2.2, 2.2); g.fillStyle = '#ffc531'; g.fill(new Path2D(o.d), 'evenodd'); return c; };
  // A letter is a stack of thin cards, close enough together to look solid from the side.
  const card = () => { const p = [], n = [], u = [], x = []; for (let i = 0; i < LAYERS; i++) { const z = (i / (LAYERS - 1) - 0.5) * 0.075, k = p.length / 3, s = i < LAYERS / 2 ? -1 : 1; for (const [a, b] of [[-.5, -.5], [.5, -.5], [.5, .5], [-.5, .5]]) { p.push(a * S, b * S, z); n.push(0, 0, s); u.push(a + .5, .5 - b); } x.push(k, k + 1, k + 2, k, k + 2, k + 3); } return { pos: new Float32Array(p), nor: new Float32Array(n), uv: new Float32Array(u), index: new Uint32Array(x) }; };
  let mesh = null;
  return {
    build() { for (const l of rules.hud.letters) if (!nodes.has(l.letter)) { mesh ||= E.mesh(card()); const map = E.texture(picture(l.letter), { srgb: true, mip: true, cutout: true }), mat = E.material({ map, alphaTest: 0.5, doubleSided: true, rough: 0.28, metal: 0, emissive: [0.16, 0.10, 0.01] }); nodes.set(l.letter, { node: E.add(mesh, mat, { moves: true }), l, gone: 0 }); } },
    update(dt, time) {
      for (const l of rules.hud.letters) {
        const n = nodes.get(l.letter); if (!n) continue; n.gone = l.got ? Math.min(1, n.gone + dt * 2.2) : 0; n.node.visible = n.gone < 1; if (!n.node.visible) continue;
        const g = n.gone, p = [l.pos[0], l.pos[1] + 0.06 * Math.sin(time * 1.7 + l.pos[0]) + g * 1.4, l.pos[2]];
        mat4.trs(p, quat.y(time * (1.1 + g * 14)), 1 - g * g, M); n.node.matrix.set(M);
      }
    },
  };
}

/** The trick book shows a trick in the real park, on a straight flat run, with a rail or a ramp if it needs one. */
export function createShow(E, anim) {
  const steel = E.material({ color: [.70, .71, .72], metal: 1, rough: .34 }), stone = E.material({ color: [.62, .60, .57], rough: .85 }), ply = E.material({ color: [.56, .41, .27], rough: .6 });
  const RUN = 7.2, at = (m, p, q = [0, 0, 0, 1]) => transform(m, mat4.trs(p, q, 1, new Float32Array(16)));
  const add = (m, mat) => { const n = E.add(E.mesh(m), mat, { moves: true }); n.visible = false; return n; };
  const rail = add(merge([at(cylinder(0.03, RUN, 14), [0, -0.03, 0], quat.x(Math.PI / 2)), ...[-3, 0, 3].map(z => at(cylinder(0.022, 0.42, 10), [0, -0.24, z])), ...[-3, 0, 3].map(z => at(box([0.3, 0.012, 0.14]), [0, -0.414, z]))]), steel);
  // A small quarter pipe: the lip is at 0,0,0, the deck lies towards +z, the ramp goes down towards -z.
  const H = 1.25, R = 1.9, W = 3.2, ramp = (() => { const p = [], n = [], u = [], x = [], N = 24, top = Math.acos(1 - H / R); for (let i = 0; i <= N; i++) { const a = top * i / N, z = -R * Math.sin(top) + R * Math.sin(a), y = R * (1 - Math.cos(a)) - H, nz = -Math.sin(a), ny = Math.cos(a); for (const s of [-1, 1]) { p.push(s * W / 2, y, z); n.push(0, ny, nz); u.push(s, a); } if (i) { const k = i * 2; x.push(k - 2, k, k - 1, k - 1, k, k + 1); } } return { pos: new Float32Array(p), nor: new Float32Array(n), uv: new Float32Array(u), index: new Uint32Array(x) }; })();
  const deck = add(at(box([W, 0.06, 1.4]), [0, -0.035, 0.72]), stone), curve = add(ramp, E.material({ color: [.56, .41, .27], rough: .55, doubleSided: true })), lip = add(at(cylinder(0.03, W, 14), [0, -0.012, 0], quat.z(Math.PI / 2)), steel), wood = add(merge([at(box([0.05, H, 1.4]), [W / 2, -H / 2, 0.72]), at(box([0.05, H, 1.4]), [-W / 2, -H / 2, 0.72]), at(box([W, H, 0.05]), [0, -H / 2, 1.4])]), ply);
  const block = add(at(box([1.5, 1, 1.3]), [0, -0.5, -0.42]), stone); void paint;
  const M = new Float32Array(16), posed = { p: [], q: [], board: { p: [0, 0, 0], q: [0, 0, 0, 1] } };
  let def = null, run = null, t = 0, z = 0, tour = null;
  const show = { on: false, speed: 1, turn: 0.45, tilt: 0.13, area: null,
    start(d, o) { if (def !== d) { show.turn = 0.45; show.tilt = 0.13; } def = d; run = stage(d); t = 0; z = 0; show.speed = o.speed ?? 1; show.area = o.area; show.on = true; rail.visible = !!run.rail; deck.visible = curve.visible = lip.visible = wood.visible = !!run.lip; block.visible = !!run.ledge && d.id === 'bomb-drop'; show.fresh = true; },
    stop() { show.on = false; def = null; for (const n of [rail, deck, curve, lip, wood, block]) n.visible = false; },
    /** spot: {pos, yaw} of the flat run. Returns the pose in the park and what the camera needs. */
    update(dt, spot) {
      const d = dt * show.speed, S = run.at(Math.min(t, run.dur - 1e-3)); t += d; if (t >= run.dur) { t = 0; z = 0; show.fresh = true; }
      const still = run.lip || run.ledge && def.id !== 'caveman', way = run.start?.travel ?? 1; if (!still) z += (S.speed || 0) * way * d;
      const total = 3.2 * run.dur, lift = run.lip ? H : 0, q = quat.y(spot.yaw), go = quat.rot(q, [0, 0, 1]), o = v3.add(spot.pos, v3.add(v3.mul(go, still ? 0 : z - way * total / 2), [0, lift, 0]));
      const pose = anim.preview(def, t); tour = o;
      for (let i = 0; i < pose.p.length; i++) { posed.p[i] = v3.add(o, quat.rot(q, pose.p[i])); posed.q[i] = quat.mul(q, pose.q[i]); }
      posed.board.p = v3.add(o, quat.rot(q, pose.board.p)); posed.board.q = quat.mul(q, pose.board.q);
      const put = (n, p) => { mat4.trs(p, q, 1, M); n.matrix.set(M); };
      if (run.rail) put(rail, v3.add(spot.pos, v3.add([0, run.rail.y, 0], v3.mul(go, way * (3.2 * 1.95 - total / 2 + 1.7 * 1.6)))));
      if (run.lip) for (const n of [deck, curve, lip, wood]) put(n, v3.add(spot.pos, [0, H, 0]));
      if (block.visible) put(block, v3.add(spot.pos, [0, run.ledge, 0]));
      show.roll = S.air ? 0 : (S.speed || 0) * (S.travel || 1) * d; return posed;
    },
    /** The camera beside him; `view` w,h of the page; the skater is put in the middle of the free part of the screen. */
    camera(dt, w, h, spot) {
      const A = show.area || { x: 0, y: 0, w, h }, asp = w / h, fov = 0.62, need = 2.55 + (run.lip ? 0.6 : 0), frac = Math.min(A.h / h, 1), wide = Math.min(A.w / h, 9);
      const dist = Math.max(need / frac, 1.9 / wide) / (2 * Math.tan(fov / 2)), hips = posed.p[0], mid = run.lip ? [0, 0.35, 0] : [0, 1.05, 0];
      const o = tour, want = v3.add(o, [mid[0], mid[1] + Math.max(0, (hips[1] - o[1] - 1.15) * 0.8), mid[2]]);
      show.at = show.fresh || !show.at ? want : v3.lerp(show.at, want, 1 - Math.exp(-14 * dt)); show.fresh = false;
      const a = spot.yaw - Math.PI / 2 + show.turn, c = Math.cos(show.tilt), eyeDir = [Math.sin(a) * c, Math.sin(show.tilt), Math.cos(a) * c];
      // Move the picture so that the middle of the free area is where he is.
      const right = v3.norm(v3.cross(v3.mul(eyeDir, -1), [0, 1, 0])), up = v3.cross(right, v3.mul(eyeDir, -1)), H2 = 2 * dist * Math.tan(fov / 2), sx = ((A.x + A.w / 2) / w - 0.5) * H2 * asp, sy = (0.5 - (A.y + A.h / 2) / h) * H2;
      const at2 = v3.sub(v3.sub(show.at, v3.mul(right, sx)), v3.mul(up, sy)), eye = v3.add(at2, v3.mul(eyeDir, dist)); if (eye[1] < spot.pos[1] + 0.12) eye[1] = spot.pos[1] + 0.12;
      return { eye, at: at2, up: [0, 1, 0], fovY: fov, near: 0.08, far: 600 };
    } };
  return show;
}
