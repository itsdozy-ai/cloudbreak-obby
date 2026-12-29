// node tests/rules.mjs
import { createBus } from '../js/core/bus.js';
import { createRules } from '../js/rules/index.js';
import { TRICKS } from '../js/rules/tricks.js';
import { DEFAULTS, CONTEXTS } from '../js/rules/slots.js';
import { CHALLENGES } from '../js/rules/challenges.js';
import { quat } from '../js/core/math.js';
import { cases } from './rules-names.mjs';

let bad = 0, n = 0;
const ok = (c, what) => { n++; if (!c) { bad++; console.log('  FAIL', what); } };
const eq = (a, b, what) => ok(JSON.stringify(a) === JSON.stringify(b), `${what}: got ${JSON.stringify(a)}, wanted ${JSON.stringify(b)}`);
const memStore = () => { const m = new Map(); return { getItem: k => m.has(k) ? m.get(k) : null, setItem: (k, v) => m.set(k, v), m }; };
const fresh = (store = memStore(), more = {}) => { const bus = createBus(), log = []; bus.on('*', (d, k) => log.push([k, d])); return { bus, log, store, G: createRules({ bus, store, ...more }) }; };

// ---- names ----
{
  const { G } = fresh(), list = cases(G.byId);
  for (const [want, it] of list) eq(G.naming.name(it), want, 'name');
  ok(list.length >= 80, 'enough cases'); console.log(list.length, 'naming cases');
}
// ---- table and slots ----
{
  const { G } = fresh();
  for (const c of CONTEXTS) { eq(DEFAULTS[c].length, 9, c); DEFAULTS[c].forEach((b, d) => b.forEach(id => ok(G.fits(c, id), `${id} fits ${c} ${d}`))); }
  for (const t of TRICKS) {
    ok(t.ctx.length || t.auto || t.variant, t.id + ' can be done'); ok(G.howTo(t.id).length > 5, 'how to ' + t.id);
    for (const c of t.ctx) { ok(G.setSlot(c, 3, 1, t.id), t.id + ' on ' + c); }
  }
  ok(!G.setSlot('grab', 0, 0, 'kickflip') && !G.setSlot('flip', 0, 0, 'nothing') && !G.setSlot('flip', 9, 0, 'kickflip'), 'wrong ones refused');
  G.resetSlots(); eq(G.pick({ context: 'flip', dir: 0, taps: 1 }).id, 'kickflip', 'flip'); eq(G.pick({ context: 'flip', dir: 6, taps: 2 }).id, '360-flip', 'two taps');
  eq(G.pick({ context: 'nope', dir: 0 }), null, 'no context'); eq(G.pick({ context: 'special', dir: 1 }), null, 'special needs a full bar');
}
// ---- picking grinds ----
const base = (o = {}) => ({ time: 0, mode: 'ride', modeT: 0, pos: [0, 0, 0], rot: [0, 0, 0, 1], vel: [0, 0, 5], speed: 5, stance: 'regular', travel: 1, pop: -1, ground: { n: [0, 1, 0], mat: 'concrete', slope: 0, vert: false }, lean: 0, air: null, trick: null, grind: null, hold: null, ...o });
{
  const { G } = fresh(), right = { type: 'rail', pts: [[-0.5, 0.5, -5], [-0.5, 0.5, 20]] }, left = { type: 'rail', pts: [[0.5, 0.5, -5], [0.5, 0.5, 20]] };
  const p = (dir, taps, edge, o) => { const S = base(o); if (!o || !o.vel) S.vel = [edge === right ? -1 : 1, 0, 5]; return G.pick({ context: 'grind', dir, taps, S, edge }).id; };
  eq(p(0, 1, right), '50-50-grind', 'none'); eq(p(3, 1, right), 'boardslide', 'towards'); eq(p(7, 1, right), 'lipslide', 'away');
  eq(p(3, 1, left), 'lipslide', 'away, rail left'); eq(p(7, 1, left), 'boardslide', 'towards, rail left'); eq(p(8, 1, left), 'crooked-grind', 'crooked left'); eq(p(2, 1, left), 'overcrook-grind', 'overcrook left');
  eq(p(1, 1, left), 'nosegrind', 'up'); eq(p(5, 1, left), '5-0-grind', 'down'); eq(p(5, 2, left), 'bluntslide', 'down down');
  const over = quat.y(-0.9), away = quat.y(0.9), acrossOver = quat.y(-1.3), acrossAway = quat.y(1.3); // rail on the right: turning right goes over it
  eq(p(6, 1, right, { rot: over }), 'feeble-grind', 'smith turned over the rail is a feeble'); eq(p(4, 1, right, { rot: away }), 'smith-grind', 'and back');
  eq(p(3, 1, right, { rot: away }), 'lipslide', 'boardslide the other way round'); eq(p(0, 1, right, { rot: acrossOver }), 'boardslide', 'across with no stick'); eq(p(0, 1, right, { rot: acrossAway }), 'lipslide', 'across the other way');
  eq(p(1, 1, right, { rot: acrossOver }), 'noseslide', 'up across'); eq(p(5, 1, right, { rot: acrossAway }), 'tailslide', 'down across');
  G.fillSpecial(); eq(G.pick({ context: 'special', dir: 1, S: base({ mode: 'air', ground: { vert: true, slope: 1.5 }, air: { left: 1.4, body: 0 } }) }).id, '900', 'special up on vert');
  eq(G.pick({ context: 'special', dir: 1, S: base({ mode: 'air', air: { left: 0.5, body: 0 } }) }).where, 'street', 'special on the street'); eq(G.pick({ context: 'special', dir: 3, S: base(), edge: right }).id, 'dozy-grind', 'special on a rail');
}
// ---- whole lines through the bus ----
/** Plays a small script of what the sim would do. */
function player(x) {
  const S = base(), { bus, G } = x, dt = 1 / 60;
  const step = (t, fn) => { for (let i = 0; i < Math.round(t / dt); i++) { S.time += dt; if (fn) fn((i + 1) * dt / t); G.update(S, dt); } };
  const P = {
    S, step,
    jump({ body = 0, tricks = [], vert = false, peak = 0.6, t = 0.6, quality = 'clean', drop = 0, dist = 3, land = true, pop = -1, hold = 0 } = {}) {
      S.pop = pop; bus.emit('pop', { power: 1, pos: S.pos, pop }); S.mode = 'air'; S.ground = vert ? { vert: true, n: [0, 0, -1], slope: 1.5 } : null; S.air = { t: 0, height: 0, peak: 0, body: 0, left: t };
      const y0 = S.pos[1], z0 = S.pos[2]; let k = 0;
      step(t, u => {
        if (k < tricks.length && u > k / tricks.length) { const def = G.byId[tricks[k++]]; bus.emit('trick', { def, kind: def.family === 'grab' ? 'grab' : 'flip' }); S.trick = { def, hold: def.family === 'grab' }; }
        S.air.t = u * t; S.air.body = body * u * (S.pop > 0 && S.travel > 0 ? -1 : 1); S.air.peak = peak; S.pos = [S.pos[0], y0 - drop * u, z0 + (vert ? 0 : dist * u)];
      });
      S.trick = null; if (!land) return;
      S.mode = 'ride'; bus.emit('land', { quality, v: 3, pos: S.pos, airT: t }); S.air = null; S.ground = { n: [0, 1, 0], slope: 0, vert: false };
      if (Math.abs(Math.round(body / 180)) % 2) S.travel *= -1;
    },
    grind(id, t = 1, side = 1) { S.mode = 'grind'; S.grind = { def: G.byId[id], edge: { type: 'rail' }, side, t: 0 }; bus.emit('grindStart', { def: S.grind.def, edge: S.grind.edge, pos: S.pos }); S.air = null; step(t); bus.emit('grindEnd', { def: S.grind.def, t, pos: S.pos }); S.grind = null; },
    manual(id, t = 1.2) { S.mode = 'manual'; S.hold = { def: G.byId[id], t: 0 }; bus.emit('manualStart', { def: S.hold.def }); step(t); bus.emit('manualEnd', { def: S.hold.def, t }); S.hold = null; S.mode = 'ride'; },
    roll(t = 1.5) { S.mode = 'ride'; step(t, () => { S.pos = [S.pos[0], S.pos[1], S.pos[2] + 5 / 60]; }); S.travel = 1; },
  };
  return P;
}
{
  const x = fresh(), P = player(x), { G, log } = x, combos = () => log.filter(l => l[0] === 'combo').map(l => l[1].names.join(' + '));
  P.roll(0.5); P.jump(); P.roll(); log.length = 0; P.jump({ tricks: ['kickflip'] }); eq(G.hud.combo.map(c => c.name), ['Kickflip'], 'hud'); P.roll();
  P.jump({ tricks: ['kickflip'], land: false }); P.grind('50-50-grind'); P.jump({ body: 180 }); P.roll();
  P.jump({ tricks: ['heelflip'] }); P.manual('manual'); P.jump({ tricks: ['pop-shove-it'] }); P.roll();
  eq(combos(), ['Kickflip', 'Kickflip backside 50-50 backside 180 out', 'Heelflip manual pop shove-it out'], 'lines');
  P.jump({ tricks: ['varial-kickflip'] }); P.step(0.3); P.manual('nose-manual'); P.step(0.2); P.jump({ land: false, tricks: ['kickflip'] }); P.grind('boardslide', 1, -1); P.jump(); P.roll();
  eq(combos().pop(), 'Varial kickflip + Nose manual + Kickflip frontside boardslide', 'linked line');
  const c = log.filter(l => l[0] === 'combo').pop()[1]; eq(c.mult, 3, 'three different, times three'); ok(c.points > 1500, 'points ' + c.points);
  P.jump({ tricks: ['kickflip'] }); P.step(0.2); P.jump({ tricks: ['heelflip'] }); P.roll(); eq(combos().slice(-2), ['Kickflip', 'Heelflip'], 'flat tricks do not chain by themselves');
  const before = G.hud.score; P.jump({ tricks: ['kickflip'], land: false }); x.bus.emit('bail', { cause: 'land' }); P.S.mode = 'bail'; P.step(1); eq(G.hud.score, before, 'nothing for a bail'); ok(log.some(l => l[0] === 'comboLost'), 'combo lost'); eq(G.hud.combo.length, 0, 'empty after a bail');
  P.S.air = null; P.S.trick = null; P.roll();
  for (const id of ['first-ollie', 'kickflip', 'heelflip', 'fifty', 'flip-in', 'boardslide', 'manual', 'nose-manual', 'manual-link', 'legend-mullen', 'legend-gonzales', 'legend-huston', 'legend-steamer']) ok(G.challenges.find(g => g.id === id).done, 'goal ' + id);
  ok(G.landed('kickflip') && G.landed('boardslide') && G.landed('pop-shove-it') && !G.landed('900'), 'landed book');
  // repeated tricks are worth less
  const pts = []; for (let i = 0; i < 4; i++) { P.jump({ tricks: ['hardflip'] }); pts.push(G.hud.combo[0].points); P.roll(); } ok(pts[0] > pts[1] && pts[1] > pts[3], 'repeats ' + pts);
}
{ // ramps, special, saving
  const x = fresh(), P = player(x), { G, log } = x, names = () => log.filter(l => l[0] === 'combo').map(l => l[1].names.at(-1));
  P.roll(0.3); P.jump({ vert: true, body: 540, tricks: ['mute-grab'], peak: 1.8, t: 1.4 }); P.roll(); eq(names().pop(), 'McTwist', 'mctwist'); ok(G.challenges.find(g => g.id === 'legend-mcgill').done, 'mcgill goal');
  G.fillSpecial(); ok(log.some(l => l[0] === 'special' && l[1].on), 'special on');
  P.jump({ vert: true, body: 900, tricks: ['900'], peak: 3, t: 1.8 }); P.roll(); eq(names().pop(), 'The 900', 'the 900'); ok(G.challenges.find(g => g.id === 'legend-hawk-900').done && G.challenges.find(g => g.id === 'special').done, '900 goals'); ok(G.hud.special < 0.5, 'bar used');
  P.S.travel = -1; P.jump({ body: 180, tricks: ['kickflip'] }); P.roll(); eq(names().pop(), 'Half Cab flip', 'half cab flip');
  P.jump({ body: 180, tricks: ['kickflip'], pop: 1 }); P.roll(); eq(names().pop(), 'Nollie backside flip', 'nollie'); P.S.pop = -1;
  // letters, stairs, drop in
  G.setPark({ edges: [{ name: '8 stair handrail', pts: [[1, 2, P.S.pos[2] + 5.5], [1, 2, P.S.pos[2] + 6], [1, 0.7, P.S.pos[2] + 9], [1, 0.7, P.S.pos[2] + 9.4]] }], letters: [0, 1, 2, 3, 4].map(i => [50 + i * 5, 1, 0]) });
  const s = P.S; s.pos = [0, 2, s.pos[2] + 5]; P.step(0.1); P.jump({ dist: 6, drop: 1.3, tricks: ['heelflip'] }); P.roll(); ok(G.challenges.find(g => g.id === 'stairs-8').done && G.challenges.find(g => g.id === 'legend-leal').done, 'stairs');
  for (let i = 0; i < 5; i++) { s.pos = [50 + i * 5, 0, 0]; P.step(0.1); } ok(G.challenges.find(g => g.id === 'letters').done, 'letters');
  s.pos = [0, 2, 200]; s.ground = { n: [0, 1, 0], slope: 0 }; P.step(0.1); for (let i = 0; i <= 20; i++) { s.pos = [0, 2 - i * 0.1, 200 + i * 0.1]; s.ground = { slope: i < 20 ? 1.2 - i * 0.05 : 0 }; P.step(1 / 60); } ok(G.challenges.find(g => g.id === 'drop-2').done, 'drop in 2 m'); ok(!G.challenges.find(g => g.id === 'drop-3').done, 'not 3 m');
  G.setSlot('flip', 0, 0, 'hardflip'); G.save();
  const y = fresh(x.store); eq(y.G.pick({ context: 'flip', dir: 0, taps: 1 }).id, 'hardflip', 'slots kept'); ok(y.G.landed('900') && y.G.best.points === G.best.points && y.G.challenges.find(g => g.id === 'letters').done, 'progress kept');
  const z = fresh({ getItem() { throw 1; }, setItem() { throw 1; } }); ok(z.G.save() === false && z.G.setSlot('flip', 0, 0, 'heelflip'), 'storage may throw'); fresh({ getItem: () => '{"slots":[[9]],"landed":3,"goals":null}', setItem() {} });
}
{ // goals and skaters make sense
  const { G } = fresh(); ok(CHALLENGES.length >= 45, CHALLENGES.length + ' goals'); eq(new Set(CHALLENGES.map(c => c.id)).size, CHALLENGES.length, 'goal ids'); ok(CHALLENGES.at(-1).id === 'legend-hawk-900', 'the 900 is last');
  for (const k of [...G.skaters, G.hawk]) for (const id of k.goals || (k.goal ? [k.goal] : [])) ok(G.challenges.some(g => g.id === id), k.name + ' ' + id);
  console.log(TRICKS.length, 'tricks,', CHALLENGES.length, 'goals,', G.skaters.length + 1, 'skaters');
}
console.log(bad ? `${bad} of ${n} checks FAILED` : `all ${n} checks passed`); process.exit(bad ? 1 : 0);
