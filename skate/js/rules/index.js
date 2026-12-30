// The rules: which trick a button gives, what a trick is called, what it is worth, combos, the special bar,
// goals, and saving. It never changes S; it listens to the bus and looks at S once a frame.
//
//   const G = createRules({ bus, park, store });   // park and store may be left out
//   G.pick({context, dir, taps, S, edge, angle}) -> trick | null      G.update(S, dt)
//   G.hud = { combo:[{name, points}], base, mult, score, best, special, message, live, letters }
import { clamp } from '../core/math.js';
import { createBus } from '../core/bus.js';
import { TRICKS } from './tricks.js';
import { createSlots, CONTEXTS, DIRS } from './slots.js';
import { createNaming, stanceOf, turns } from './naming.js';
import { itemPoints, createMemory, weigh } from './score.js';
import { CHALLENGES, LEVELS } from './challenges.js';
import { HAWK, SKATERS, NOTE } from './skaters.js';

const KEY = 'skate.rules.1';
const GRACE = 0.75, GRACE_MORE = 0.9;  // seconds after a landing to go on with a manual or a grind; more after a revert
const BUTTON = { flip: 'Flip', grab: 'Grab', grind: 'Grind', manual: 'Grind on flat ground', lip: 'Grind at the edge of a ramp', foot: 'Grab on the ground', stance: 'Grab while nearly standing still', special: 'Special' };
const isGrab = d => d.family === 'grab';

/** Height of the ground under a point, straight from the park's triangles; quicker with the tree of boxes that some parks bring along (see sim/world.js). */
function floor(solid, x, y, z, other) {
  if (!solid) return other;
  const P = solid.pos, I = solid.index, tree = solid.tree; let best = -1e9;
  const look = i => {
    const a = I[i] * 3, b = I[i + 1] * 3, c = I[i + 2] * 3, x0 = P[a] - x, z0 = P[a + 2] - z, x1 = P[b] - x, z1 = P[b + 2] - z, x2 = P[c] - x, z2 = P[c + 2] - z;
    const u = x1 * z2 - x2 * z1, v = x2 * z0 - x0 * z2, w = x0 * z1 - x1 * z0; if (!((u >= 0 && v >= 0 && w >= 0) || (u <= 0 && v <= 0 && w <= 0))) return;
    const s = u + v + w; if (Math.abs(s) < 1e-9) return;
    const h = (P[a + 1] * u + P[b + 1] * v + P[c + 1] * w) / s; if (h <= y && h > best) best = h;
  };
  if (!tree) for (let i = 0; i < I.length; i += 3) look(i);
  else for (const todo = [0]; todo.length;) {
    const n = todo.pop(), k = n * 6, B = tree.box; if (x < B[k] || x > B[k + 3] || z < B[k + 2] || z > B[k + 5]) continue;
    const s = tree.first[n], c = tree.many[n]; if (c > 0) for (let i = s; i < s + c; i++) look(tree.order[i] * 3); else todo.push(s, s + 1);
  }
  return best > -1e8 ? best : other;
}

export function createRules({ bus = createBus(), park = null, store = null } = {}) {
  const byId = Object.fromEntries(TRICKS.map(t => [t.id, t]));
  const slots = createSlots(byId), N = createNaming(TRICKS), memory = createMemory();
  const hud = { combo: [], base: 0, mult: 1, score: 0, best: 0, special: 0, message: '', live: '', letters: [] };
  const landed = new Set(), did = { hand: false };
  const goals = CHALLENGES.map(c => ({ id: c.id, level: c.level, group: LEVELS[c.level], name: c.name, text: c.text, who: c.who || null, about: c.about || null, goal: c.goal, progress: 0, done: false }));

  let S = null, now = 0;
  let air = null;                 // the jump going on
  let open = null;                // the grind, manual, lip trick or stance going on
  let line = [];                  // items of this combo, in order
  let fresh = [];                 // items not safely landed yet
  let grace = 0, alive = false;   // time left to go on; is a combo running
  let foot = null, last = null, wall = null; // last: the item that ended with a landing just now
  let high = null, turn = 0, full = false, msgT = 0, dirty = false, saveT = 0, liveKey = '', slideT = -9, travel = 1, landT = 9, endT = 9, reverted = true, synced = true, posBefore = null, rolled = 0;
  let again = 0, stairs = [], spots = [], place = ''; // again: how often he started over; spots: letters found, with the map's name in front of them
  const soon = () => { dirty = true; saveT = Math.max(saveT, 1.7); }; // something worth keeping: written down at once, in case he leaves
  let bestLine = { points: 0, names: [] };

  const say = (text, t = 2) => { hud.message = text; msgT = t; };

  // ---- goals ----
  function fact(f) {
    for (let i = 0; i < CHALLENGES.length; i++) {
      const g = goals[i]; if (g.done) continue;
      let r = false; try { r = CHALLENGES[i].test(f, G); } catch (e) { console.error('[rules]', g.id, e); }
      if (!r) continue;
      g.progress = Math.min(g.goal, g.progress + (r === true ? 1 : r)); dirty = true;
      if (g.progress >= g.goal - 1e-6) { g.done = true; say('Goal done: ' + g.name, 3); bus.emit('challenge', { id: g.id, name: g.name }); }
    }
  }
  /** Turns a landed item into something the goals can look at. */
  function factOf(it) {
    const ids = N.counts(it), a = it.air || null;
    const f = { type: it.kind, name: it.name, ids, def: it.def || null, t: it.t || 0, in: it.in || null, out: it.out || null, edge: it.edge || null, side: it.sideName || '', signature: !!(it.def && it.def.signature) };
    if (a) Object.assign(f, {
      popped: a.popped !== false, vert: a.vert, spin: turns(a.body), height: a.peak, drop: a.drop, dist: a.dist, stairs: a.stairs || 0, stance: a.stance, foot: a.foot,
      tricks: a.tricks.filter(t => !isGrab(t.def)).map(t => t.def), grabs: a.tricks.filter(t => isGrab(t.def)).map(t => t.def), quality: a.quality,
      held: id => a.tricks.reduce((s, t) => t.def.id === id ? s + (t.hold || 0) : s, 0), signature: a.tricks.some(t => t.def.signature || t.fromSpecial),
    });
    return f;
  }
  const fromSpecial = def => def.signature || (def.ctx.includes('special') && !def.ctx.includes('flip'));

  // ---- the line ----
  function add(it) {
    it.name = N.name(it); it.factor = memory.worth(it.name);
    line.push(it); fresh.push(it); alive = true; grace = GRACE; refresh(); return it;
  }
  function refresh() {
    hud.combo.length = 0; let sum = 0; const w = weigh(line);
    for (let i = 0; i < line.length; i++) { const it = line[i]; it.points = Math.round(itemPoints(it) * it.factor * w.share[i] / 10) * 10; sum += it.points; hud.combo.push({ name: it.name, points: it.points }); }
    hud.base = sum; hud.mult = w.mult;
  }
  /** Rolling away on the wheels: what was done now counts. */
  function safe() {
    if (!fresh.length) return;
    const items = fresh; fresh = [];
    for (const it of items) {
      memory.add(it.name);
      const f = factOf(it);
      for (const id of f.ids) if (!landed.has(id)) { landed.add(id); soon(); bus.emit('newTrick', { def: byId[id] }); fact({ type: 'new', def: byId[id], ids: [] }); }
      fact(f);
      const signature = f.signature;
      if (it.points > 60) setSpecial(signature ? 0.3 : hud.special + clamp(it.points / 9000, 0.01, 0.10) * it.factor + (it.factor === 1 ? 0.045 : 0));
    }
  }
  function bank() {
    safe();
    if (line.length) {
      const names = line.map(i => i.name), mult = weigh(line).mult, points = Math.round(hud.base * mult);
      if (points > 0) {
        hud.score += points;
        if (points > bestLine.points) { bestLine = { points, names }; hud.best = points; soon(); if (names.length > 1 || points > 1000) say('Best line!', 2.5); }
        bus.emit('combo', { names, points, mult });
        fact({ type: 'combo', names, points, mult, items: line, kinds: line.map(i => i.kind), ids: [] });
      }
    }
    clear();
  }
  function clear() { line = []; fresh = []; alive = false; grace = 0; last = null; hud.combo.length = 0; hud.base = 0; hud.mult = 1; hud.live = ''; liveKey = ''; }
  function lose() {
    const had = line.length > 0 || air !== null || open !== null, real = line.length > 1 || hud.base > 300;
    air = null; open = null; foot = null; clear();
    if (had) { bus.emit('comboLost', {}); if (real) say('Line lost', 1.5); }
  }
  function setSpecial(v) {
    hud.special = clamp(v);
    if (hud.special >= 1 && !full) { full = true; say('Special ready!', 2.5); bus.emit('special', { on: true }); }
    else if (hud.special < 0.98 && full) { full = false; bus.emit('special', { on: false }); }
  }

  // ---- jumps ----
  function start(popped, pop) {
    if (alive && !open && last && grace > 0) last = null;
    air = { travel: S.travel, stance: stanceOf(S.travel, pop === undefined ? S.pop : pop), vert: !!S.ground && !S.ground.wall && S.ground.slope > 0.85, body: 0, tricks: [], foot: null, popped, from: [...S.pos], peak: 0, t: 0, drop: 0, dist: 0, stairs: 0, alley: false, vel: [...S.vel], quality: 'ok', after: null };
    if (foot) { air.foot = foot; foot = null; }
  }
  // The sim mirrors S.air.body with the end that pops. Rolling forward off the nose (nollie) that turns the word round:
  // skaters name the turn by where the rider rolls, so a nollie backside 180 turns like a normal one.
  const bodySign = a => a.stance === 'nollie' ? -1 : 1;
  function watch() {
    if (!air || !S.air) return;
    air.body = S.air.body * bodySign(air); air.t = S.air.t; air.peak = Math.max(air.peak, S.air.peak || S.air.height || 0);
    if (S.ground && S.ground.vert) air.vert = true;
  }
  function close(pos) {
    const a = air; air = null; if (!a) return null;
    a.drop = a.from[1] - pos[1]; a.dist = Math.hypot(pos[0] - a.from[0], pos[2] - a.from[2]);
    // Turned by about a quarter (over a hip, along a ramp): the wheels tell which half turn it was. On a ramp a nose-first landing is the half turn.
    const near = turns(a.body), odd = Math.abs(near / 180) % 2 === 1;
    if (Math.abs(a.body - near) > 40 && S.mode === 'ride' && odd !== ((S.travel === a.travel) === !!a.vert)) a.body = near + Math.sign(a.body - near) * 180;
    if (a.vert) a.alley = alleyOop(a, pos); else a.stairs = overStairs(a.from, pos);
    return N.settle(a);
  }
  /** Spinning the other way from the way you drift along the ramp. */
  function alleyOop(a, pos) {
    const n = turns(a.body); if (Math.abs(n) !== 180 && Math.abs(n) !== 360) return false;
    const w = S.ground && S.ground.n; if (!w) return false;
    // Seen from above, looking up the ramp (against the slope), + is drifting left.
    const h = Math.hypot(w[0], w[2]); if (h < 0.3) return false;
    const up = [-w[0] / h, -w[2] / h], d = [pos[0] - a.from[0], pos[2] - a.from[2]], left = d[0] * up[1] - d[1] * up[0];
    if (Math.abs(left) < 0.9) return false;
    // Turning left (+Y): frontside for a regular rider going up forward.
    const goofy = S.stance === 'goofy', turnsLeft = (n < 0) !== goofy !== (a.stance === 'switch');
    return turnsLeft !== (left > 0);
  }
  function overStairs(a, b) {
    let best = 0;
    for (const s of stairs) {
      if (a[1] - b[1] < s.count * 0.07) continue;
      let inside = 0; const k = 24, dx = s.b[0] - s.a[0], dz = s.b[1] - s.a[1], l = dx * dx + dz * dz || 1;
      for (let i = 0; i <= k; i++) {
        const x = a[0] + (b[0] - a[0]) * i / k - s.a[0], z = a[2] + (b[2] - a[2]) * i / k - s.a[1], u = (x * dx + z * dz) / l;
        if (u > 0 && u < 1 && Math.abs(x * dz - z * dx) / Math.sqrt(l) < s.half) inside++;
      }
      if (inside >= 3) best = Math.max(best, s.count);
    }
    return best;
  }
  const quiet = a => !a.tricks.length && !a.foot && Math.abs(turns(a.body)) < 180;

  const on = (name, fn) => bus.on(name, e => { if (S) fn(e); });
  on('pop', e => { // a new jump; out of a grind or manual it belongs to that one until the landing
    if (air) watch();
    const from = open || (endT < 0.12 ? last : null), after = from && ['grind', 'manual', 'lip'].includes(from.kind) ? from : null; if (open) finish();
    start(true, e.pop); air.after = after;
  });
  on('footplant', e => { if (air) air.foot = e.def; else foot = e.def; });
  on('trick', e => {
    if (!e.def || e.kind === 'foot' || e.def.family === 'footplant') return;
    if (!air) { if (S.mode === 'stance') return; start(true); }
    if (e.instead) air.tricks.pop(); // a second quick tap: the double, not the single
    const prev = air.tricks[air.tricks.length - 1];
    if (isGrab(e.def) && prev && prev.def === e.def) return; // let go and grabbed again
    const kind = isGrab(e.def) ? 'grab' : e.kind === 'late' || (e.kind !== 'grab' && air.tricks.some(t => !isGrab(t.def))) ? 'late' : 'flip';
    air.tricks.push({ def: e.def, kind, hold: 0, fromSpecial: fromSpecial(e.def) });
  });
  on('land', e => {
    if (!air) { landT = 0; return; }
    watch(); const a = close(e.pos || S.pos); a.quality = e.quality || 'ok'; landT = 0; reverted = false; synced = false;
    if (quiet(a) && a.popped === false && !a.after && (a.vert ? a.peak < 0.25 : a.drop < 0.7)) { grace = Math.max(grace, alive ? 0.3 : 0); return; } // just a bump
    const g = a.after;
    if (g && line.includes(g)) { if (!quiet(a)) g.out = a; g.name = N.name(g); g.factor = memory.worth(g.name); grace = GRACE; last = g; refresh(); }
    else {
      const plain = quiet(a) && !a.vert && a.stairs < 3 && a.drop < 1;
      // On flat ground a jump alone does not carry a line on; a manual, a revert or a grind does.
      if (alive && line.length && !a.linked && line[line.length - 1].kind === 'air' && !a.vert) bank();
      last = add({ kind: 'air', air: a, plain });
    }
    if (e.quality === 'clean' && a.tricks.length) say('Clean!', 0.9);
    if (a.stairs) say(a.stairs + ' stairs!', 1.6); else if (!a.vert && a.dist > 5 && a.drop > 0.5) say(`Gap! ${a.dist.toFixed(1)} m`, 1.6);
  });

  // ---- grinds, manuals, lip tricks ----
  function begin(kind, def, more) {
    if (!def) return;
    // The first of two quick taps shows its trick for a moment: that one is not meant.
    const o = open || (endT < 0.25 ? last : null);
    if (o && (kind === 'stance' || kind === 'manual') && o.kind === kind && o.t < 0.32 && !air) {
      open = null; for (const l of [line, fresh]) { const i = l.indexOf(o); if (i >= 0) l.splice(i, 1); }
      if (o.in) more = { ...more, in: o.in, stance: o.stance };
    } else if (open) finish();
    let a = null;
    if (air) { watch(); a = close(S.pos); }
    const st = a ? a.stance : stanceOf(S.travel, S.pop);
    open = { kind, def, in: a, out: null, stance: st, t: 0, ...more };
    line.push(open); fresh.push(open); alive = true; last = null; open.name = N.name(open); open.factor = memory.worth(open.name); refresh();
  }
  function finish(t) { if (!open) return; const it = open; open = null; if (t !== undefined) it.t = t; it.name = N.name(it); it.factor = memory.worth(it.name); last = it; grace = GRACE; endT = 0; refresh(); }
  on('grindStart', e => begin('grind', e.def, { edge: e.edge || (S.grind && S.grind.edge) || null, side: S.grind ? S.grind.side : 0, goofy: S.stance === 'goofy' }));
  on('grindEnd', e => { if (open && open.kind === 'grind') { finish(e.t); if (!air && S.mode === 'air') { start(false); air.after = last; } } });
  on('manualStart', e => {
    const def = e.def || (S.hold && S.hold.def) || byId.manual;
    // Landing straight into a manual: "Kickflip manual".
    if (!air && last && last.kind === 'air' && landT < 0.2) { air = last.air; line.splice(line.indexOf(last), 1); const i = fresh.indexOf(last); if (i >= 0) fresh.splice(i, 1); const a = air; air = null; begin('manual', def, {}); open.in = a; open.stance = a.stance; open.name = N.name(open); refresh(); return; }
    begin('manual', def, {});
  });
  on('manualEnd', e => { if (open && open.kind === 'manual') { finish(e.t); } });
  on('lipStart', e => begin('lip', e.def, air ? {} : { stance: stanceOf(travel, S.pop) })); // the way it rolled up: by now S.travel is set anew
  on('lipEnd', e => { if (open && open.kind === 'lip') finish(e.t); });
  on('stance', e => { if (e.def) begin('stance', e.def, {}); });
  on('bail', () => { lose(); setSpecial(hud.special - 0.4); foot = null; wall = null; });
  on('respawn', () => { air = null; open = null; foot = null; clear(); });
  on('boardHand', () => { did.hand = true; foot = null; if (air || open) lose(); else bank(); });
  on('boardDown', () => fact({ type: 'boardDown', ids: [] }));
  on('push', () => { if (alive && !open && !air) bank(); fact({ type: 'push', ids: [] }); });
  on('slide', e => { if (e.on !== false && now - slideT > 1.5 && S.brake > 0.15 && landT > 0.25) { slideT = now; if (alive && !air && !open) { add({ kind: 'plain', name: 'Powerslide', points: 60 }); grace = GRACE_MORE; } mark('powerslide'); fact({ type: 'slide', ids: [] }); } });
  function revert() { if (reverted) return; reverted = true; mark('revert'); if (alive) { add({ kind: 'plain', name: 'Revert', points: 100 }); grace = GRACE_MORE; } }
  on('revert', () => { if (landT < 0.9 && !air && !open) revert(); }); // later than that it is only the skater turning round
  const mark = id => { if (byId[id] && !landed.has(id)) { landed.add(id); soon(); bus.emit('newTrick', { def: byId[id] }); } };

  /** What we see by looking at S: rolling, turning, dropping in, wallrides, reverts. */
  function look(dt) {
    if (S.mode === 'air' && S.air && !air) { start(false); }
    watch();
    if (air && S.trick && S.trick.hold) { const t = air.tricks.find(x => x.def === S.trick.def); if (t) t.hold += dt; }
    if (open) {
      const mode = { grind: 'grind', manual: 'manual', stance: 'stance' }[open.kind];
      if (open.kind === 'grind' && S.grind && S.grind.def && S.grind.def !== open.def) { open.def = S.grind.def; open.name = N.name(open); }
      if (mode ? S.mode === mode : S.mode === 'lip' || S.mode === 'plant') open.t += dt; else if (S.mode !== 'bail') finish();
    }
    if (S.mode === 'wall') {
      if (!wall) { wall = { kind: 'plain', name: 'Wallride', points: 250, t: 0 }; if (air) { air.wall = true; const a = close(S.pos); if (a.tricks.length) add({ kind: 'air', air: a }); } add(wall); }
      wall.t += dt; grace = GRACE;
    } else if (wall) { mark('wallride'); if (S.mode === 'air' && !air) start(true); wall = null; last = null; }
    const ride = S.mode === 'ride' || S.mode === 'manual';
    if (ride && S.pos) {
      if (posBefore) {
        const d = Math.hypot(S.pos[0] - posBefore[0], S.pos[2] - posBefore[2]);
        if (d < 1) rolled += d;
        if (rolled > 5) { fact({ type: 'roll', d: rolled, ids: [] }); rolled = 0; }
      }
      // Drop in: from the flat top over the edge to the bottom without leaving the ramp.
      const slope = S.ground ? S.ground.slope : 0;
      if (slope < 0.2) { if (high && high.steep && high.y - S.pos[1] > 0.7) { mark('drop-in'); fact({ type: 'drop', h: high.y - S.pos[1], ids: [] }); } high = { y: S.pos[1], steep: false }; }
      else if (high) { if (slope > 0.6) high.steep = true; if (S.pos[1] > high.y + 0.15) high = null; }
      if (Math.abs(S.lean || 0) > 0.55 && Math.sign(S.lean) !== turn && S.speed > 1.5) { turn = Math.sign(S.lean); fact({ type: 'turn', ids: [] }); }
      // Revert: rolling the other way just after a landing.
      if (!synced) { synced = true; travel = S.travel; } // half a turn in the air changes it too, that is no revert
      if (S.travel !== travel && landT < 0.9 && S.speed > 1) revert();
    } else if (S.mode === 'lip' || S.mode === 'plant') { if (!high) high = { y: S.pos[1], steep: true }; else { high.y = S.pos[1]; high.steep = true; } }
    else if (S.mode !== 'air' || (air && air.t > 0.35)) high = null;
    travel = S.travel;
    posBefore = posBefore || [0, 0, 0]; posBefore[0] = S.pos[0]; posBefore[1] = S.pos[1]; posBefore[2] = S.pos[2];
    for (const l of hud.letters) if (!l.got && Math.hypot(S.pos[0] - l.pos[0], (S.pos[1] + 0.8 - l.pos[1]) * 0.7, S.pos[2] - l.pos[2]) < 1.3) { l.got = true; spots.push(`${place}${l.letter}`); soon(); say('Letter ' + l.letter + '!', 2); bus.emit('letter', { letter: l.letter }); fact({ type: 'letter', letter: l.letter, ids: [] }); }
  }

  const G = {
    tricks: TRICKS, byId, skaters: SKATERS, hawk: HAWK, note: NOTE, hud, did, contexts: CONTEXTS, dirs: DIRS, levels: LEVELS,
    challenges: goals, naming: N,
    get slots() { return slots.all; },
    get best() { return bestLine; },
    /** Has this one ever been landed? */
    landed: id => landed.has(id),
    get landedCount() { return landed.size; },
    /** The goal to do next. */
    get next() { return goals.find(g => !g.done) || null; },
    pick(q) {
      if (q.context === 'special' && !full && !q.free) return null;
      return slots.pick({ S, ...q });
    },
    /** Puts a trick on a slot. bank 0: one tap, 1: two taps. false when it does not fit there. */
    setSlot(context, dir, bank, id) { const ok = slots.set(context, dir, bank, id); if (ok) { dirty = true; G.save(); } return ok; },
    resetSlots(context) { slots.reset(context); dirty = true; G.save(); },
    fits: (context, id) => slots.fits(context, id),
    /** Where a trick sits now: [{context, dir, bank}]. */
    where: id => slots.where(id),
    /** One sentence on how to do it in the game, for the trick book. */
    howTo(id) {
      const t = byId[id]; if (!t) return '';
      const own = t.variant ? byId[t.variant.of] : t, w = slots.where(own.id)[0], pre = { nollie: 'Nollie (stance key): ', fakie: 'Roll backward: ', switch: 'Backward and stance key: ' }[(t.variant && t.variant.stance) || t.stance] || '';
      // For the way this skater stands: turning right is backside for a regular rider.
      const goofy = !!S && S.stance === 'goofy', sides = text => text.replace(/\{(\w+)\}/g, (_, d) => `${d} (stick ${(d === 'backside') !== goofy ? 'right' : 'left'})`);
      const m = own.move, spin = b => `${b > 0 ? '{backside}' : '{frontside}'} ${Math.abs(b) === 180 ? 'half a circle' : Math.abs(b) === 360 ? 'a full circle' : Math.abs(b) + ' degrees'}`;
      if (t.auto) return sides(t.auto);
      if (!w && m.body && ['basic', 'flip'].includes(own.family) && !m.phases) { // a board trick with a turn of the body
        const b = N.find(m.roll, m.shuv - m.body, 0, m.pitch), how = b ? G.howTo(b.id).replace(/\.$/, '') : m.roll || m.shuv !== m.body ? '' : 'Ollie';
        if (how && !how.startsWith('Put')) return sides(`${pre}${pre ? how.charAt(0).toLowerCase() + how.slice(1) : how}, and spin ${spin(t.stance === 'nollie' ? -m.body : m.body)}.`);
      }
      if (!w) return own.ctx.length ? `Put it on a ${own.ctx[0]} slot first.` : '';
      return `${pre}${BUTTON[w.context]}${w.dir ? ', stick ' + (w.context === 'grind' ? { 2: 'up and towards the rail', 3: 'towards the rail', 4: 'down and towards the rail', 6: 'down and away from the rail', 7: 'away from the rail', 8: 'up and away from the rail' }[w.dir] || DIRS[w.dir] : DIRS[w.dir]) : ', stick free'}${w.context === 'special' ? '' : w.bank ? ', two quick taps' : ''}.`;
    },
    /** Zones with stairs, and places for the letters, from the park. */
    setPark(p) {
      if (!p) return; place = p.id || '';
      stairs = p.stairs ? p.stairs.slice() : []; // {count, a:[x,z], b:[x,z], half}: from the top step to the bottom one, and half the width
      for (const e of p.edges || []) { // handrails and hubbas say how many stairs they go down: "8 stair handrail"
        const m = /(\d+)[ -]?stair/i.exec(e.name || ''), P = e.pts; if (!m || !P || P.length < 2) continue;
        const slant = []; for (let i = 0; i + 1 < P.length; i++) if (Math.abs(P[i][1] - P[i + 1][1]) > 0.1) slant.push(P[i], P[i + 1]);
        if (slant.length) stairs.push({ count: +m[1], a: [slant[0][0], slant[0][2]], b: [slant.at(-1)[0], slant.at(-1)[2]], half: 2.8 });
      }
      G.setLetters(p.letters || lettersFrom(p));
    },
    setLetters(list) { hud.letters = 'SKATE'.split('').map((letter, i) => ({ letter, pos: list[i], got: spots.includes(`${place}${letter}`) })).filter(l => l.pos); },
    update(s, dt) {
      S = s; now += dt; landT += dt; endT += dt;
      look(dt);
      if (alive && !air && !open && S.mode !== 'wall') { grace -= dt; if (landT > 0.12) safe(); if (grace <= 0) bank(); }
      // The words for what is happening right now.
      if (open) { refresh(); } else if (!alive) hud.live = '';
      if (air && (!quiet(air) || air.foot)) {
        const k = air.tricks.length * 100000 + turns(air.body) + (air.vert ? 7 : 0); if (k !== liveKey) { liveKey = k; hud.live = N.air(air); }
      } else if (!air) { hud.live = open ? open.name : ''; liveKey = ''; }
      if (msgT > 0 && (msgT -= dt) <= 0) hud.message = '';
      if (G.always) { if (!full) setSpecial(1); hud.special = 1; } else if (!alive && !full) hud.special = Math.max(0, hud.special - dt * 0.004);
      if (dirty && (saveT += dt) > 2) G.save();
    },
    /** For tests and the practice menu. */
    fillSpecial() { setSpecial(1); },
    save() {
      dirty = false; saveT = 0;
      const data = { v: 1, again, slots: slots.changes(), landed: [...landed], best: bestLine, goals: Object.fromEntries(goals.filter(g => g.progress).map(g => [g.id, g.done ? -1 : g.progress])), letters: spots };
      try { (store || globalThis.localStorage).setItem(KEY, JSON.stringify(data)); return true; } catch { return false; }
    },
    /** Puts what was kept together with what he did since: also when it comes late, nothing he won meanwhile is lost. */
    load() {
      let d = null; try { d = JSON.parse((store || globalThis.localStorage).getItem(KEY)); } catch { /* no storage here */ }
      if (!d || typeof d !== 'object') return false;
      for (const s of Array.isArray(d.slots) ? d.slots : []) if (Array.isArray(s)) slots.set(...s);
      const then = +d.again || 0; if (then < again) return true; // from before he started over
      if (then > again) { forget(); again = then; }
      for (const id of Array.isArray(d.landed) ? d.landed : []) if (byId[id]) landed.add(id);
      if (d.best && d.best.points > bestLine.points && Array.isArray(d.best.names)) { bestLine = { points: +d.best.points, names: d.best.names.map(String) }; hud.best = bestLine.points; }
      for (const g of goals) { const p = d.goals && d.goals[g.id]; if (p === -1) { g.done = true; g.progress = g.goal; } else if ((p || 0) > g.progress) g.progress = Math.min(p, g.goal); }
      for (const id of Array.isArray(d.letters) ? d.letters : []) if (!spots.includes(id)) spots.push(id);
      for (const l of hud.letters) l.got = spots.includes(`${place}${l.letter}`);
      return true;
    },
    /** Forgets goals, landed tricks and scores. Slots stay. */
    resetProgress() { again++; forget(); memory.clear(); setSpecial(0); G.save(); },
  };
  function forget() { landed.clear(); bestLine = { points: 0, names: [] }; hud.best = hud.score = 0; for (const g of goals) { g.done = false; g.progress = 0; } spots = []; for (const l of hud.letters) l.got = false; }
  /** If the park names no places for the letters: 4 metres in front of five starting points that are far apart. */
  function lettersFrom(p) {
    const named = (p.spawns || []).filter(s => /letter/i.test(s.name)).map(s => s.pos); if (named.length >= 5) return named.slice(0, 5);
    const all = (p.spawns || []).filter(s => s.yaw !== undefined), easy = all.filter(s => s.pos[1] < 4 && !/mega|pipe|bowl|pool/i.test(s.name)), L = easy.length >= 5 ? easy : all; // nobody should need a huge ramp for a letter
    const out = L.length ? [L.find(s => /beginner/i.test(s.name)) || L[0]] : [], far = s => Math.min(...out.map(o => Math.hypot(o.pos[0] - s.pos[0], o.pos[2] - s.pos[2])));
    while (out.length < 5 && out.length < L.length) out.push(L.filter(s => !out.includes(s)).reduce((a, b) => far(b) > far(a) ? b : a));
    return out.map(s => { const x = s.pos[0] + Math.sin(s.yaw) * 4, z = s.pos[2] + Math.cos(s.yaw) * 4; return [x, floor(p.solid, x, s.pos[1] + 1.5, z, s.pos[1]) + 1.2, z]; });
  }
  G.load(); G.setPark(park);
  return G;
}
