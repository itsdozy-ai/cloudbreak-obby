// The real physics and the rules together: buttons in, names out. node tests/rules-sim.mjs [-v]
import { createSim, createWorld } from '../js/sim/index.js';
import { createRules } from '../js/rules/index.js';
import { createBus } from '../js/core/bus.js';
import { yard } from './sim-shapes.mjs';
import { buildPark } from '../js/park/index.js';

const V = process.argv.includes('-v'), w = yard(), W = createWorld(w.solid, w.edges);
let bad = 0, n = 0;
const STICK = { 0: [0, 0], 1: [0, 1], 2: [.7, .7], 3: [1, 0], 4: [.7, -.7], 5: [0, -1], 6: [-.7, -.7], 7: [-1, 0], 8: [-.7, .7] };
export function make({ spawn = 0, stance = 'regular', travel = 1, pop = -1, v = 5, pos, yaw } = {}) {
  const bus = createBus(), rules = createRules({ bus, park: { ...w }, store: null }), sim = createSim({ world: W, spawns: w.spawns, bus, rules, bounds: w.bounds }), S = sim.state, log = [], names = [];
  sim.set({ stance, assists: 'easy' }); sim.respawn(spawn);
  for (const e of ['pop', 'trick', 'catch', 'land', 'bail', 'grindStart', 'grindEnd', 'lipStart', 'lipEnd', 'manualStart', 'manualEnd', 'wall', 'dropIn', 'footplant', 'stance']) bus.on(e, x => log.push(e + (x && x.def ? ':' + x.def.id : '') + (x && x.quality ? ':' + x.quality : '') + (x && x.cause ? ':' + x.cause : '')));
  bus.on('combo', c => names.push(...c.names));
  const held = {}, m = sim.m; if (pos) { m.p = [...pos]; } if (yaw !== undefined) { const s = Math.sin(yaw / 2), c = Math.cos(yaw / 2); m.q = [0, s, 0, c]; m.dir = [Math.sin(yaw), 0, Math.cos(yaw)]; }
  const P = { S, sim, rules, bus, log, names, m,
    step(t, I = {}) { for (let k = Math.max(1, Math.round(t * 120)); k--;) { const f = { x: 0, y: 0, dir: 0, pressed: {}, released: {}, ...I }; for (const b of ['ollie', 'flip', 'grab', 'grind', 'special', 'stanceKey', 'board']) { f.pressed[b] = !!f[b] && !held[b]; f.released[b] = !f[b] && !!held[b]; held[b] = !!f[b]; } if (P.onStep) P.onStep(f); sim.step(f, 0, 1 / 120); rules.update(S, 1 / 120); } return P; },
    go(v2 = v) { m.v = v2; m.dir = travel < 0 ? m.dir.map(x => -x) : m.dir; S.travel = travel; S.pop = pop; S.vel = m.dir.map(x => x * v2); return P.step(0.05); },
    dir(d, more = {}) { const [x, y] = STICK[d]; return { x, y, dir: d, ...more }; },
    until(f, I = {}, max = 3) { let t = 0; while (!f(S) && t < max) { P.step(1 / 120, I); t += 1 / 120; } return P; },
  };
  return P;
}
export { STICK, w };
export const check = (what, got, want) => { n++; if (String(got) !== String(want)) { bad++; console.log(`  FAIL ${what}: got "${got}", want "${want}"`); } else if (V) console.log(`  ok   ${what}: ${got}`); };

/** One jump on flat ground. body: turn this far; the moment to let go of the stick is searched, so the feel of the physics may change. */
function flat({ body = 0, ...o }) {
  if (!body) return jump(o); let P;
  for (let hold = 10; hold < Math.abs(body) + 20; hold += 25) { P = jump({ ...o, turn: Math.sign(body), hold }); if (Math.abs(Math.round(P.turned / 180) * 180) === Math.abs(body)) return P; }
  P.names = [`never turned ${body}`]; return P;
}
function jump({ d, taps = 1, turn = 0, hold = 0, ...o }) {
  const P = make(o); P.go(); let over = false; P.turned = 0; P.onStep = () => { if (P.S.air && !over) P.turned = P.S.air.body; }; P.bus.on('land', () => { over = true; });
  if (d === undefined || turn) P.step(0.4, { ollie: true }).step(1 / 120);
  if (d !== undefined) { P.step(0.05, P.dir(d, { flip: true })); if (taps > 1) P.step(0.05).step(0.05, P.dir(d, { flip: true })); }
  if (turn) P.until(S => S.mode !== 'air' || Math.abs(S.air.body) > hold, { x: turn });
  P.until(() => P.log.some(l => /land|bail/.test(l))); return P.step(2.2);
}

/** Over the lip of the vert half pipe. f steers in the air. */
function vert(f, v = 11, o = {}) {
  const P = make({ pos: [56, 0, -9.5], yaw: o.travel === -1 ? Math.PI : 0, ...o }); P.go(v); P.until(S => S.pos[1] > 2.75, { ollie: true }); P.step(1 / 60); P.until(S => S.mode === 'air'); f(P); P.until(S => S.mode !== 'air'); return P.step(2);
}
/** Along the rail with it on the right ('R') or left. */
function rail(side, d, taps, o = {}, after) {
  const s = side === 'R' ? 1 : -1, P = make({ ...o, pos: [-5 + s * 0.75, 0, 2.2], yaw: -s * 0.14 + (o.travel === -1 ? Math.PI : 0) }); P.go(5.5);
  P.step(.3, { ollie: true }).step(1 / 120).step(.12); if (taps > 1) P.step(.04, P.dir(d, { grind: true })).step(.04);
  P.until(S => S.mode === 'grind', P.dir(d, { grind: true }), 1); P.step(.5); if (after) after(P); P.until(S => S.mode === 'ride'); return P.step(2.2);
}
if (process.argv[1].endsWith('rules-sim.mjs')) {
  const REG = {}, FAKIE = { travel: -1 }, NOLLIE = { pop: 1 }, SWITCH = { travel: -1, pop: 1 }, GOOFY = { stance: 'goofy' }, one = (what, P, want) => check(what, P.names.join(' + '), want);
  const flips = [['Kickflip', 'Impossible'], ['Frontside pop shove-it', 'Frontside 360 shove-it'], ['Varial heelflip', 'Laser flip'], ['Heelflip', 'Double heelflip'], ['Inward heelflip', '360 inward heelflip'], ['Pop shove-it', '360 shove-it'], ['Varial kickflip', '360 flip'], ['Kickflip', 'Double kickflip'], ['Hardflip', '360 hardflip']];
  const low = s => s.charAt(0).toLowerCase() + s.slice(1);
  for (const [pre, o] of [['', REG], ['Fakie ', FAKIE], ['Nollie ', NOLLIE], ['Switch ', SWITCH], ['', GOOFY]]) flips.forEach((f, d) => f.forEach((w, t) => one(`${pre}flip ${d} x${t + 1}`, flat({ ...o, d, taps: t + 1 }), pre ? pre + low(w) : w)));
  for (const [o, a, b, c] of [[REG, 'Backside flip', 'Frontside flip', 'Backside 360'], [FAKIE, 'Half Cab flip', 'Fakie frontside flip', 'Full Cab'], [NOLLIE, 'Nollie backside flip', 'Nollie frontside flip', 'Nollie backside 360'], [SWITCH, 'Switch frontside flip', 'Switch backside flip', 'Switch frontside 360'], [GOOFY, 'Frontside flip', 'Backside flip', 'Frontside 360']]) {
    one('kickflip, stick right', flat({ ...o, d: 0, body: 180 }), a); one('kickflip, stick left', flat({ ...o, d: 0, body: -180 }), b); one('full turn right', flat({ ...o, body: 360 }), c);
  }
  // grinds: rail on the right; the left one mirrors the stick
  const grinds = [['50-50', 'darkslide'], ['nosegrind', 'noseblunt slide'], ['crooked grind', 'Willy grind'], ['boardslide', 'noseslide'], ['feeble grind', 'salad grind'], ['5-0', 'bluntslide'], ['Smith grind', 'Suski grind'], ['lipslide', 'tailslide'], ['overcrook grind', 'Losi grind']];
  grinds.forEach((g, d) => g.forEach((w, t) => { const m = d < 2 || d === 5 ? d : 10 - d; one(`rail right, ${d} x${t + 1}`, rail('R', d, t + 1), 'Frontside ' + w); one(`rail left, ${m} x${t + 1}`, rail('L', m, t + 1), 'Backside ' + w); }));
  for (const [pre, o, r, l] of [['Fakie ', FAKIE, 'backside', 'frontside'], ['Nollie ', NOLLIE, 'frontside', 'backside'], ['Switch ', SWITCH, 'backside', 'frontside'], ['', GOOFY, 'Backside', 'Frontside']]) { one(pre + 'boardslide, rail right', rail('R', 3, 1, o), `${pre}${r} boardslide`); one(pre + 'boardslide, rail left', rail('L', 7, 1, o), `${pre}${l} boardslide`); }
  one('kickflip out', rail('R', 0, 1, REG, P => P.step(.04, P.dir(0, { flip: true })).step(.3)), 'Frontside 50-50 kickflip out');
  // up in the half pipe
  const spin = (deg, x, more = {}) => P => P.until(S => S.mode !== 'air' || Math.abs(S.air.body) > deg - 150, { x, ...more });
  one('straight up and down', vert(() => {}), 'Frontside ollie'); one('indy, no spin', vert(P => P.step(.05).step(.6, P.dir(0, { grab: true }))), 'Frontside air');
  // By hand the skater stops where the skater stops: the name must tell the degrees the physics counted.
  for (const o of [REG, GOOFY, FAKIE]) for (const x of [1, -1]) for (const until of [30, 150, 300, 500, 2000]) for (const g of [false, true]) {
    let real = 0; const P = vert(P => { P.onStep = () => { if (P.S.air && !P.over) real = P.S.air.body; }; P.bus.on('land', () => { P.over = true; }); P.step(.08, { x }); if (g) P.step(.02, P.dir(x > 0 ? 2 : 8, { grab: true })); P.until(S => S.mode !== 'air' || Math.abs(S.air.body) > until, { x, grab: g }); if (g) P.step(.2, { grab: true }); }, 9.5, o);
    const name = P.names[0] || '', d = Math.round(real / 180) * 180, known = { 'half cab': 180, 'full cab': 360, caballerial: 360, mctwist: 540, ollie$: 180, 'air$': 180, 'to fakie': 360 }, m = /\d{3,4}/.exec(name), k = Object.keys(known).find(k => new RegExp(k, 'i').test(name));
    check(`spin ${d} "${name}"`, m ? +m[0] : k ? known[k] : /frontside|backside/i.test(name) ? 180 : 0, Math.abs(d)); if (Math.abs(d) >= 180 && Math.abs(d) % 360 === 180) check(`side of ${d} "${name}"`, /frontside|slob/i.test(name), d < 0);
  }
  for (const [d, want] of [[0, 'McTwist'], [3, 'Dozy Dream'], [5, 'The Sleepwalker']]) one('special ' + d, vert(P => { P.rules.fillSpecial(); P.step(.03).step(.03, P.dir(d, { special: true })).step(.5, { special: true }); }), want);
  // manuals, on foot, on the lip
  { const P = make(); P.go(); P.step(.3, { ollie: true }).step(1 / 120).step(.04, P.dir(0, { flip: true })).step(.3).step(1.1, { grind: true }).step(2.4); one('kickflip manual', P, 'Kickflip manual'); }
  { const P = make(); P.go(); P.step(.7, { grind: true }).step(.04, P.dir(3, { flip: true })).step(.1).until(S => S.mode !== 'air').step(2.4); one('heelflip out', P, 'Manual heelflip out'); }
  ['No comply', 'Boneless', 'Bean plant', 'Frontside no comply 180', 'No comply varial', 'Fastplant', 'No comply impossible', 'No comply 180', 'No comply varial'].forEach((w, d) => { const P = make(); P.go(3); P.step(.04, P.dir(d, { grab: true })).step(.4).until(S => S.mode !== 'air').step(2.4); one('foot ' + d, P, w); });
  const lips = [['Axle stall', 'Invert'], ['Rock to fakie', 'Disaster'], ['Rock and roll', 'Eggplant'], ['Pivot stall', 'Frontside invert'], ['Smith stall', 'Feeble stall'], ['Tail stall', 'Blunt to fakie'], ['Nosepick', 'Gymnast plant'], ['Nose stall', 'Noseblunt stall'], ['Frontside rock and roll', 'Andrecht invert']];
  lips.forEach((l, d) => l.forEach((w, t) => { const P = make({ pos: [0, 0, 26] }); P.go(6.6); P.until(S => S.pos[1] > 1.45); if (t) P.step(.02, P.dir(d, { grind: true })).step(.02); P.until(S => S.mode === 'lip' || S.mode === 'plant', P.dir(d, { grind: true }), 1); one(`lip ${d} x${t + 1}`, P.step(3.4), w); }));
  { const P = make({ pos: [-27, 0, 13], yaw: -Math.PI / 2 + .6 }); P.go(6); P.step(.1, { ollie: true }).step(1 / 120).until(S => S.mode === 'wall', { grind: true }).step(3); one('wallride', P, 'Wallride'); }
  { const P = make(); P.go(6); P.step(.05, P.dir(0, { flip: true })).until(() => P.log.some(l => /land/.test(l))).step(.03).step(.1, { y: -1 }).step(.5).step(.9, { grind: true }).step(2.4); one('kickflip, revert, manual', P, 'Kickflip + Revert + Fakie manual'); }
  { const P = make({ pos: [0, 1.8, 34], yaw: Math.PI }); P.go(1.2); P.step(4); check('drop in is in the book', P.rules.landed('drop-in'), true); }
  { // the real park: stairs are known by their handrails, letters stand on the ground
    const park = buildPark(), R = createWorld(park.solid, park.edges);
    for (const [name, count] of [['Plaza, 8 stairs', 'stairs-8'], ['Plaza, 12 stairs', 'stairs-12']]) {
      const bus = createBus(), rules = createRules({ bus, park, store: null }), sim = createSim({ world: R, spawns: park.spawns, bus, rules, bounds: park.bounds }), S = sim.state;
      const go = (t, I = {}, pressed = {}, released = {}) => { for (let k = Math.round(t * 120); k-- > 0;) { sim.step({ x: 0, y: 0, dir: 0, ...I, pressed, released }, 0, 1 / 120); pressed = released = {}; rules.update(S, 1 / 120); } };
      sim.respawn(park.spawns.findIndex(s => s.name === name)); sim.m.v = 6.5; go(.75); go(.35, { ollie: true }, { ollie: true }); go(2.5, {}, {}, { ollie: true });
      check(name, rules.challenges.find(c => c.id === count).done, true);
      if (count === 'stairs-8') { check('letters', rules.hud.letters.length, 5); for (const l of rules.hud.letters) check('letter ' + l.letter + ' above the ground', Math.abs(R.ray(l.pos, [0, -1, 0], 5).t - 1.2) < .1, true); }
    }
  }
  console.log(`${n} tricks through the real physics, ${bad} named wrong`); process.exitCode = bad ? 1 : 0;
}
