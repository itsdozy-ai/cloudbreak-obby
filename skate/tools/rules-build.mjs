// Makes js/rules/tricks.js from research/tricks.json and tools/rules-fixes.mjs. Run: node tools/rules-build.mjs
import { readFileSync, writeFileSync } from 'node:fs';
import { DROP, VARIANT, AUTO, CTX, FIX, ADD, SIGNATURE, PROPER } from './rules-fixes.mjs';

const root = new URL('../', import.meta.url), raw = JSON.parse(readFileSync(new URL('research/tricks.json', root)));
const FAMILY = ['basic', 'flip', 'grab', 'air', 'grind', 'slide', 'lip', 'plant', 'footplant', 'manual', 'freestyle'];
const CONTEXT = { flip: ['flip'], grab: ['grab'], air: ['special'], grind: ['grind'], slide: ['grind'], lip: ['lip'], plant: ['lip'], footplant: ['foot'], manual: ['manual'], freestyle: ['stance'], basic: ['flip'] };
const problems = [];
const known = new Map(raw.map(t => [t.id, t]));
for (const id of [...Object.keys(DROP), ...Object.keys(FIX), ...Object.keys(VARIANT)]) if (!known.has(id)) problems.push('fix for an unknown trick: ' + id);

const sentence = name => {
  let s = name.toLowerCase();
  for (const w of PROPER) s = s.replace(new RegExp('\\b' + w.toLowerCase().replace(/[-]/g, '\\-') + '\\b', 'g'), w);
  return s;
};
const list = [...raw.filter(t => !DROP[t.id] || VARIANT[t.id]), ...ADD, ...SIGNATURE].map(t => {
  const f = FIX[t.id] || {}, move = { ...t.move, ...f.move };
  for (const k in move) if (move[k] === null && k !== 'over') delete move[k];
  return { ...t, ...f, move };
});
const byId = new Map(list.map(t => [t.id, t]));

const YAW = { far: 1, near: -1 };
const out = list.map(t => {
  const v = VARIANT[t.id], base = v && byId.get(v.of);
  if (v && !base) problems.push(t.id + ': no basic trick ' + v.of);
  const m = { ...(base ? base.move : t.move) };
  delete m.note;
  if (t.family === 'grind' || t.family === 'slide') {
    // yaw: like angle, with a sign. + the nose is turned over the edge to the far side, - it is turned back to the near side.
    // `over` says where the end that is off the edge hangs: for tricks on the nose that is the tail.
    const front = m.contact === 'front-truck' || m.contact === 'nose';
    m.yaw = m.over ? m.angle * YAW[m.over] * (front ? -1 : 1) : m.angle;
  }
  if (['grab', 'grind', 'slide', 'lip', 'plant', 'manual', 'footplant', 'freestyle'].includes(t.family) && !m.pose) m.pose = t.id;
  const auto = AUTO[t.id], ctx = v ? [] : CTX[t.id] || (auto && t.family === 'basic' ? [] : CONTEXT[t.family]);
  const e = { id: t.id, name: t.name, say: t.signature ? t.name : sentence(t.name), aka: t.aka || [], family: t.family, difficulty: t.difficulty, how: t.how, by: t.by || null, year: t.year || null, source: t.source || null, ctx, move: m };
  if (v) e.variant = v;
  for (const k of ['stance', 'dir', 'signature', 'real', 'where']) if (t[k] !== undefined) e[k] = t[k];
  if (auto) e.auto = auto;
  return e;
});

// Checks: every number has to make sense before it gets into the game.
const ids = new Set(), seen = new Map(), half = x => Number.isInteger(x / 180), num = Number.isFinite;
for (const t of out) {
  const bad = why => problems.push(`${t.id}: ${why}`), m = t.move;
  if (ids.has(t.id)) bad('twice'); ids.add(t.id);
  if (!FAMILY.includes(t.family)) bad('family ' + t.family);
  if (!t.name || !t.how || t.how.length > 115) bad('text ' + (t.how || '').length);
  if (!(t.difficulty >= 1 && t.difficulty <= 10)) bad('difficulty');
  if (t.by && !t.source && !t.signature) bad('credit without a source');
  if (!t.ctx.length && !t.auto && !t.variant) bad('no way to do it');
  if (['flip', 'air', 'basic'].includes(t.family)) {
    if (![m.roll, m.shuv, m.body, m.pitch].every(num)) bad('numbers');
    if (!half(m.body) && t.id !== 'powerslide') bad('body'); if (!half(m.shuv) && t.id !== 'powerslide') bad('shuv');
    if (!Number.isInteger(2 * m.roll) || !Number.isInteger(2 * m.pitch)) bad('roll or pitch');
    if (Math.abs(m.roll % 1) !== Math.abs(m.pitch % 1)) bad('board lands upside down');
    if (m.phases) for (const k of ['roll', 'shuv', 'body', 'pitch']) if (Math.abs(m.phases.reduce((s, p) => s + (p[k] || 0), 0) - m[k]) > 1e-6) bad('parts do not add up: ' + k);
    const key = [m.roll, m.shuv, m.body, m.pitch, !!m.late, !!m.phases, m.hand, m.edge, m.invert, m.foot, m.pose, m.boardOff, m.flipAxis, m.low, m.wrap].join();
    if (!t.variant && !t.signature && t.ctx.length && !t.ctx.includes('special')) { if (seen.has(key)) bad('same numbers as ' + seen.get(key)); seen.set(key, t.id); }
  }
  if (t.family === 'grab') { if (!['front', 'back', 'both'].includes(m.hand) || !['toe', 'heel', 'nose', 'tail'].includes(m.edge) || Math.abs(m.where) > 1 || m.body) bad('grab'); }
  if (['grind', 'slide'].includes(t.family)) { if (![m.angle, m.pitch, m.tilt, m.yaw].every(num)) bad('grind numbers'); }
  if (/[^\x20-\x7e]/.test(t.name + t.how)) bad('odd letter');
}
if (problems.length) { console.error(problems.join('\n')); if (!process.argv.includes('--force')) process.exit(1); }
const count = {}; for (const t of out) count[t.family] = (count[t.family] || 0) + 1;
writeFileSync(new URL('js/rules/tricks.js', root), `// Made by tools/rules-build.mjs from research/tricks.json and tools/rules-fixes.mjs. Do not edit by hand.
// Extra to the contract: say (name in the middle of a sentence), ctx (which slots it fits), variant (the same trick in another
// stance or on a ramp), auto (how to do it by riding), move.yaw (signed angle for grinds: + nose over the edge, - nose back to the near side).
export const TRICKS = [
${out.map(t => '  ' + JSON.stringify(t)).join(',\n')},
];
`);
console.log(out.length, 'tricks', JSON.stringify(count));
