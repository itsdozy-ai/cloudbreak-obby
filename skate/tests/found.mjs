// What test players found while skating every map, so that it stays mended: node tests/found.mjs [walks per map]
import { buildMap } from '../js/park/maps.js'; import { buildPark } from '../js/park/index.js'; import { createPlay } from '../js/play/index.js'; import { createWorld } from '../js/sim/world.js';
let bad = 0; const check = (ok, what) => { if (!ok) bad++; console.log(ok ? '  ok   ' : '  FAIL ', what); }, WALKS = +(process.argv[2] || 400);
const NAMES = ['ollie', 'flip', 'grab', 'grind', 'board', 'stanceKey', 'special', 'camera', 'respawn'];
/** A map with a skater, and somebody who presses his buttons. */
function game(id, level = 'easy') {
  const park = id === 'park' ? buildPark() : buildMap(id), G = createPlay({ park, store: { getItem: () => 'null', setItem() {} } }), held = {}; let q = [], flick = null; G.sim.set({ assists: level });
  const P = { x: 0, y: 0, down(k) { held[k] = true; q.push([k, 'pressed']); }, up(k) { held[k] = false; q.push([k, 'released']); }, tap(k) { P.down(k); P.up(k); }, flick(dir, taps) { flick = { dir, taps }; P.tap('flip'); } };
  const read = () => { const I = { x: P.x, y: P.y, cx: 0, cy: 0, dir: Math.hypot(P.x, P.y) < 0.38 ? 0 : (Math.round(Math.atan2(P.x, P.y) / (Math.PI / 4)) + 8) % 8 + 1, pressed: {}, released: {}, ...(flick || {}) }; flick = null; for (const k of NAMES) I[k] = !!held[k]; for (const [k, on] of q) I[on][k] = true; q = []; return I; };
  const step = () => G.frame(1 / 60, read()), run = t => { for (let i = Math.round(t * 60); i > 0; i--) step(); }; return { G, S: G.S, P, step, run, read, park };
}
const rng = seed => () => (seed = seed * 16807 % 2147483647) / 2147483647;

for (const id of ['park', 'school', 'roofs', 'ditch']) {
  const { G, S, P, read, park } = game(id), W = G.world, B = park.bounds, r = rng(977), back = createWorld({ ...park.solid, tree: undefined, nor: Float64Array.from(park.solid.nor, v => -v) }, []);
  const inside = p => [[0, 1, 0], [0.31, 0.9, 0.31], [-0.4, 0.8, 0.45]].every(d => { const l = Math.hypot(...d), e = d.map(v => v / l), b = back.cast(...p, ...e, 200) ? back.hit.t : 1e9, f = W.cast(...p, ...e, 200) ? W.hit.t : 1e9; return b < f; });
  let through = 0, where = ''; const walk = (p, yaw, jump) => { G.sim.place(p, yaw); P.x = P.y = 0; P.tap('board'); for (let i = 0; i < 11; i++) G.sim.advance(read(), yaw, 1 / 60); P.y = 1; let n = 0; for (let i = 0; i < 190 && S.mode === 'walk'; i++) { if (i === jump) P.tap('ollie'); G.sim.advance(read(), yaw, 1 / 60); if (i % 5) continue; n = inside([S.pos[0], S.pos[1] + 0.9, S.pos[2]]) ? n + 1 : 0; if (n > 2) { through++; where ||= `, first from ${p.map(v => v.toFixed(2))} yaw ${yaw.toFixed(2)}`; return; } } };
  const free = (x, z, top) => W.cast(x, top, z, 0, -1, 0, 60) && W.hit.ny > 0.95 && !W.sphere([x, W.hit.y + 0.9, z], 0.35);
  let n = 0; while (n < WALKS) { const x = B[0] + 1 + r() * (B[2] - B[0] - 2), z = B[1] + 1 + r() * (B[3] - B[1] - 2); if (!free(x, z, 30)) continue; n++; W.cast(x, 30, z, 0, -1, 0, 60); walk([x, W.hit.y, z], r() * 6.283, n % 2 ? 20 + Math.floor(r() * 90) : -1); }
  for (const E of W.edges) for (const side of [1, -1]) { const e = W.edgeAt(E, E.length / 2), o = [e.tan[2] * side, -e.tan[0] * side], l = Math.hypot(...o); if (l < 0.5) continue; const x = e.p[0] + o[0] / l * 1.6, z = e.p[2] + o[1] / l * 1.6; if (!free(x, z, e.p[1] + 1)) continue; n++; W.cast(x, e.p[1] + 1, z, 0, -1, 0, 60); walk([x, W.hit.y, z], Math.atan2(-o[0], -o[1]), n % 2 ? 12 : -1); }
  check(through === 0, `${id}: ${n} walks and jumps on foot, ${through} fell through the ground${where}`);
}
{ // up a bank of 35 degrees, and a jump on the way
  const { G, S, P, run } = game('ditch'); G.sim.place([4.4, -2.4, -4.4], Math.PI); P.tap('board'); run(0.2); P.y = 1; G.cam.yaw = Math.PI; let top = -9, t = 0; while (S.mode === 'walk' && S.pos[1] < -2 && t++ < 200) run(1 / 60); const from = S.pos[1]; P.tap('ollie'); let air = 0; for (let i = 0; i < 60; i++) { run(1 / 60); top = Math.max(top, S.pos[1]); if (S.walk && S.walk.air) air++; } check(air > 8 && S.mode === 'walk' && S.pos[1] > from, `a jump while running up a bank is a jump: ${air} pictures in the air, from ${from.toFixed(1)} to ${S.pos[1].toFixed(1)} m`);
}
{ // the board button
  const { G, S, P, run, step } = game('park'), fresh = () => { P.x = P.y = 0; G.sim.respawn(9); run(0.3); };
  let ok = true; for (let g = 0.1; g < 0.75; g += 0.1) { fresh(); P.tap('board'); run(1); P.tap('board'); run(g); P.tap('board'); run(1.5); if (S.board !== 'feet') ok = false; } check(ok, 'pressed twice to get on: he is on, not off again');
  ok = true; for (const every of [0.1, 0.2, 0.35, 0.5]) { fresh(); P.tap('board'); run(1); for (let t = 0; t < 3; t += every) { P.tap('board'); run(every); } run(1.2); if (S.board !== 'feet') ok = false; } check(ok, 'mashed for three seconds: he ends up on the board');
  fresh(); P.tap('board'); run(1.2); const off = S.board; P.tap('board'); run(1.2); const on = S.board; P.tap('board'); run(0.5); check(off === 'hand' && on === 'feet' && S.board === 'hand', 'pressed now and then it is off, on and off');
  let least = 0; ok = true; for (const wait of [0, 0.05, 0.15, 0.3]) { fresh(); P.y = 1; run(1.2); P.y = 0; G.sim.bail('balance'); step(); run(wait); P.tap('board'); let t = 0; while (S.mode !== 'ride' && t < 6) { step(); t += 1 / 60; } least = Math.max(least, t); if (t > 2) ok = false; } check(ok, `pressed the moment he falls: riding again after ${least.toFixed(1)} s at most`);
  fresh(); G.sim.bail('balance'); while (S.mode === 'bail') step(); run(0.1); P.tap('board'); run(0.05); fresh(); G.sim.bail('balance'); while (S.mode === 'bail') step(); run(3); check(S.mode === 'walk' && S.board === 'hand', 'a press of the last fall does not count for the next');
  fresh(); G.sim.bail('balance'); while (S.mode === 'bail') step(); run(0.3); G.sim.respawn(2); let far = 0; for (let i = 0; i < 40; i++) { step(); far = Math.max(far, Math.hypot(G.pose.p[0][0] - S.pos[0], G.pose.p[0][2] - S.pos[2])); } check(far < 0.8, `put somewhere else while getting up: his body is there too (${far.toFixed(1)} m)`);
  fresh(); P.y = 1; run(1.2); P.tap('grab'); run(0.1); G.sim.respawn(9); let paid = null; G.bus.on('combo', c => paid ||= c); run(1.3); P.down('ollie'); run(0.3); P.up('ollie'); P.y = 0; run(2); check(paid && paid.names.join() === 'Ollie', 'a footplant broken off does not name the next ollie: ' + (paid && paid.names));
}
{ // a flip asked for just before the wheels leave the edge
  let lost = 0, n = 0; for (const [id, spot] of [['school', 1], ['roofs', 0], ['roofs', 1], ['ditch', 3], ['park', 13], ['park', 9]]) {
    const { G, S, P, step, run } = game(id); let got = null; G.bus.on('trick', e => got ||= e.def.id); G.sim.respawn(spot); run(0.2); P.y = 1; let t = 0; while (!(S.mode === 'air' && S.air.left > 0.3) && t < 400) { step(); t++; } if (t >= 400) continue;
    for (let k = 5; k >= -2; k--) { P.y = 0; G.sim.respawn(spot); run(0.2); got = null; P.y = 1; for (let i = 0; i < t - k; i++) step(); P.flick(7, 1); run(0.9); n++; if (!got) lost++; }
  } check(lost === 0, `${n} kickflips asked for around the edge, ${lost} lost`);
}
{ // one pose after the other on the spot
  const { G, S, P, run } = game('park'); G.sim.respawn(9); run(0.5); const from = [...S.pos]; let sum = 0; G.bus.on('combo', c => sum += c.points);
  for (let round = 0; round < 6; round++) { for (let k = 0; k < 18; k++) { const d = k % 9; P.x = d ? Math.sin((d - 1) * Math.PI / 4) : 0; P.y = d ? Math.cos((d - 1) * Math.PI / 4) : 0; P.tap('grab'); run(0.1); if (k > 8) { P.tap('grab'); run(0.1); } P.x = P.y = 0; run(0.5); } run(2); }
  check(sum < 40000, `a minute and a half of poses on one spot (${Math.hypot(S.pos[0] - from[0], S.pos[2] - from[2]).toFixed(1)} m): ${sum} points`);
}
console.log(bad ? bad + ' FAILED' : 'all good'); process.exit(bad ? 1 : 0);
