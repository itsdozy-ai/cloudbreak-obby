// What a trick is worth. Pure sums, no state except the list of tricks done lately.
import { clamp } from '../core/math.js';
import { turns } from './naming.js';

const BASE = [0, 40, 80, 130, 200, 280, 380, 500, 650, 850, 1100]; // by difficulty 1..10
export const base = def => def.signature ? 2500 : BASE[def.difficulty] || 100;
const STANCE = { normal: 1, fakie: 1.1, nollie: 1.2, switch: 1.35 };
export const QUALITY = { clean: 1.15, ok: 1, sketchy: 0.75 };

export function airPoints(a) {
  let p = a.foot ? base(a.foot) : 0; const n = Math.abs(turns(a.body || 0)), seen = new Set();
  for (const t of a.tricks) {
    p += base(t.def) * (t.kind === 'late' ? 1.25 : 1) * (seen.has(t.def.id) ? 0.5 : 1); seen.add(t.def.id);
    if (t.hold) p += Math.min(t.hold, 2.5) * 120;
  }
  if (!p) p = a.popped === false ? 0 : 50;
  if (a.vert) p += Math.max(0, n - 180) / 180 * 220 * (1 + n / 900); else p += n / 180 * 100 * (1 + n / 540);
  const up = Math.max(0, (a.peak || 0) - (a.vert ? 0 : 0.5)); p += up * 140;
  if (!a.vert && a.drop > 0.6) p += a.drop * 160;
  if (a.stairs) p += a.stairs * 40;
  return p * (STANCE[a.stance] || 1);
}
export function itemPoints(it) {
  if (it.kind === 'plain') return it.points || 0;
  if (it.kind === 'air') return airPoints(it.air) * (QUALITY[it.air.quality] || 1);
  let p = base(it.def);
  if (it.kind === 'grind') p += Math.min(it.t, 8) * 160;
  else if (it.kind === 'manual') p = p * 0.7 + Math.min(it.t, 10) * 110;
  else p += Math.min(it.t, 4) * 90;
  const plain = a => !a.tricks.length && !turns(a.body || 0) && !a.foot;
  for (const a of [it.in, it.out]) if (a && !plain(a)) p += airPoints(a) * 0.9;
  return p * (it.in ? 1 : STANCE[it.stance] || 1);
}
/** The same trick again and again is worth less and less; other tricks in between bring it back. */
export function createMemory(size = 24) {
  let list = [];
  return {
    worth(name) { let n = 0; for (const x of list) if (x === name) n++; return clamp(1 - n * 0.22, 0.1, 1); },
    add(name) { list.push(name); if (list.length > size) list.shift(); },
    clear() { list = []; },
  };
}
/** One more for every different trick in the line, up to 20. */
export const multiplier = names => Math.min(20, Math.max(1, new Set(names).size));
/** How much each trick of a line counts, and the multiplier. Going from one pose to the next while standing there, or from manual to manual without a jump, soon stops paying. */
export function weigh(line) {
  const names = [], share = []; let poses = 0, row = 0, before = '';
  for (const it of line) {
    let n = 1; if (it.kind === 'stance') n = ++poses; else if (it.kind === 'manual') { row = before === 'manual' && !it.in ? row + 1 : 1; n = row; }
    share.push(n > 2 ? 1 / (n - 1) : 1); if (n <= 3) names.push(it.name); before = it.kind;
  }
  return { share, mult: multiplier(names) };
}
