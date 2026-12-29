// Says what happened the way skaters do. Everything here gets plain facts and gives back words, so it is easy to test.
//
// A jump (air): { stance:'normal'|'nollie'|'fakie'|'switch', vert, body, tricks:[{def, kind}], foot:def|null, alley }
//   body: degrees the rider really turned since take-off, + backside, all of it (the half turn of a ramp too).
// An item: { kind:'air', air } | { kind:'grind', def, side, stance, goofy, in:air|null, out:air|null }
//        | { kind:'manual'|'lip'|'stance', def, stance, in:air|null, out:air|null } | { kind:'plain', name }

export const stanceOf = (travel, pop) => travel >= 0 ? (pop > 0 ? 'nollie' : 'normal') : (pop > 0 ? 'switch' : 'fakie');
const cap = s => s.charAt(0).toUpperCase() + s.slice(1);
const PRE = { normal: '', nollie: 'nollie ', fakie: 'fakie ', switch: 'switch ' };
const dirName = b => b > 0 ? 'backside' : 'frontside';
export const turns = b => Math.round(b / 180) * 180;
const isGrab = t => t.def.family === 'grab' || t.kind === 'grab';
const hasMove = d => d && d.move && d.move.roll !== undefined;

export function createNaming(tricks) {
  const byId = Object.fromEntries(tricks.map(t => [t.id, t])), say = id => byId[id].say;
  // Board trick by its numbers: roll | board over the ground | rider | end over end.
  const table = new Map();
  for (const t of tricks) {
    const m = t.move;
    if (!t.ctx.includes('flip') || t.signature || t.stance || !hasMove(t.def || t) || m.late || m.phases || m.hand || m.pose || m.low || m.foot === 'none' || t.id.includes('pressure')) continue;
    const k = [m.roll, m.shuv, m.body, m.pitch].join('|'); if (!table.has(k)) table.set(k, t);
  }
  const find = (roll, shuv, body, pitch) => table.get([roll, shuv, body, pitch].join('|')) || null;

  /** The board tricks of one jump as words, and how much of the rider's turn they already tell. */
  function boardWords(list, body, stance) {
    list = list.filter(t => !(hasMove(t.def) && !t.def.signature && t.def.move.body && !t.def.move.roll && !t.def.move.pitch && t.def.move.shuv === t.def.move.body)); // a plain 180 is told by the turn itself
    // In nollie the board turns the other way from the numbers, the rider's turn is named as it is.
    const mir = stance === 'nollie' ? -1 : 1;
    const first = list.filter(t => t.kind !== 'late'), late = list.filter(t => t.kind === 'late');
    let words = '', told = 0;
    if (first.length) {
      const d = first[0].def, m = d.move;
      const simple = !m.late && !m.phases && !d.signature && find(m.roll, m.shuv, m.body, m.pitch) === d;
      if (simple) {
        // The rider's turn goes into the name when there is a word for the two together: kickflip + 180 = frontside flip.
        const spin = (m.shuv - m.body) * mir; // the board against the feet
        const whole = body ? find(m.roll, (spin + body) * mir, body * mir, m.pitch) : null;
        // Board alone the other way round: "Frontside gazelle spin", "Backside body varial".
        const twin = !whole && body && !m.roll && !m.pitch ? find(0, -(spin + body) * mir, -body * mir, 0) : null;
        if (twin) { words = dirName(body) + ' ' + twin.say.replace(/^(frontside|backside) /, ''); told = body; }
        else if (whole && body) { words = whole.say; told = body; if (mir < 0) words = flipSide(words); }
        else { const base = find(m.roll, m.shuv - m.body, 0, m.pitch) || d; words = base.say; if (base === d) told = m.body * mir; }
      } else { words = d.say; told = m.body * mir; }
      for (const t of first.slice(1)) words += ' ' + (t.def.move && t.def.move.late ? '' : 'late ') + t.def.say;
    }
    for (const t of late) { const w = t.def.say.startsWith('late ') ? t.def.say : 'late ' + t.def.say; words += (words ? ' ' : '') + w; if (hasMove(t.def)) told += t.def.move.body * mir; }
    return { words, told };
  }
  const flipSide = w => w.replace(/frontside|backside/g, x => x === 'frontside' ? 'backside' : 'frontside');

  /** A turn of the rider as words. */
  function spinWords(b, stance, vert, bare) {
    const a = Math.abs(b); if (!a) return '';
    if (stance === 'fakie' && !vert || stance === 'fakie' && a === 360) {
      if (a === 180) return b > 0 ? 'Half Cab' : bare ? 'frontside Half Cab' : 'fakie frontside';
      if (a === 360) return b > 0 ? (bare && !vert ? 'Full Cab' : 'Caballerial') : bare && !vert ? 'frontside Full Cab' : 'frontside Caballerial';
    }
    return `${PRE[stance]}${dirName(b)} ${a}`;
  }

  /** A big spin asked for by name but steered further, or stopped early, is told by what the rider did: spin, flip and grab apart. */
  function settle(a) {
    const b = turns(a.body || 0), mir = a.stance === 'nollie' ? -1 : 1, out = [];
    for (const t of a.tricks) {
      const d = t.def, m = d.move || {};
      if (d.family !== 'air' || d.signature || !d.ctx.includes('special') || m.boardOff || m.flipAxis || Math.abs(b - (m.body || 0) * mir) < 180) { out.push(t); continue; }
      if (m.roll) out.push({ ...t, def: byId[m.roll > 0 ? 'kickflip' : 'heelflip'], kind: 'flip', hold: 0 });
      if (m.hand) out.push({ ...t, kind: 'grab', def: byId[m.edge === 'tail' ? 'benihana' : m.edge === 'heel' ? 'stalefish' : m.hand === 'front' ? 'mute-grab' : 'indy-grab'] });
    }
    a.tricks = out; return a;
  }

  /** The whole jump. opts.short: without "ollie" when nothing happened (used in front of a grind). */
  function air(a, opts = {}) {
    const stance = a.stance || 'normal', pre = PRE[stance], b = turns(a.body || 0), n = Math.abs(b);
    const sig = a.tricks.find(t => t.def.signature || (t.def.ctx.includes('special') && !t.def.ctx.includes('flip')));
    const grabs = [...new Set(a.tricks.filter(isGrab).map(t => t.def))], flips = a.tricks.filter(t => !isGrab(t) && t !== sig);
    if (sig) { const w = [...grabs.map(g => g.say)]; const own = Math.abs((sig.def.move || {}).body || 0), said = !own || n === own ? sig.def.say : sig.def.move.boardOff ? sig.def.say.replace(/\d{3,4}(?!.*\d)/, n) : sig.def.signature && n > own ? n + ' ' + sig.def.say : sig.def.say; return cap([PRE[stance] + said, ...w].join(' ')); }
    // On a ramp the half turn is part of every air: "Kickflip indy", not "Backside flip indy".
    const { words, told } = boardWords(flips, a.vert && n === 180 && grabs.length ? 0 : b, stance), rest = b - told;
    const alley = a.alley ? 'alley-oop ' : '', oneFoot = grabs.length === 1 && grabs[0].id === 'one-foot-ollie';
    let grab = grabs.map(g => g.say.replace(/ air$/, '')).join(' to ');
    const fakieOut = a.vert && !opts.short && (stance === 'normal' || stance === 'nollie') && (n === 0 || n === 360) ? ' to fakie' : '';

    if (a.foot) { // no complies, bonelesses and friends
      const m = a.foot.move, left = b - (m.body || 0) * (stance === 'nollie' ? -1 : 1);
      const extra = [left ? `${dirName(left)} ${Math.abs(left)}` : '', words, grab].filter(Boolean).join(' ');
      return cap(pre + a.foot.say + (extra ? ' ' + extra : ''));
    }
    // The biggest spins have names of their own.
    if (n === 900 && !words) return cap(pre) + (b > 0 ? 'The 900' : 'Frontside 900') + (grab && !['mute', 'indy'].includes(grab) ? ' ' + grab : '');
    if (a.vert && n >= 540) {
      if (b === 540 && grab === 'mute') return cap(`${pre}${words ? words + ' ' : ''}McTwist`);
      if (b === 540 && !grab && !words) return cap(pre + 'ollie 540');
      const s = `${b < 0 ? 'frontside ' : ''}${words && told !== b ? words + ' ' : ''}${n}${told === b && words ? ' ' + words : ''}${grab ? ' ' + grab : ''}`;
      return cap(pre + s);
    }
    if (a.vert && n === 180 && !words) {
      if (!grab) return cap(`${alley}${pre}${dirName(b)} ollie`);
      const known = { frontside: { mute: 'slob air', melon: 'lien air', indy: 'frontside air', lien: 'lien air', Madonna: 'Madonna' }, backside: { melon: 'backside air', 'body jar': 'body jar' } }[dirName(b)][grab];
      return cap(`${alley}${pre}${known || dirName(b) + ' ' + grab}`);
    }
    if (a.vert && n === 180 && told !== b && words) return cap(`${alley}${b < 0 ? 'frontside ' : ''}${pre}${words}${grab ? ' ' + grab : ''}`);
    if (stance === 'fakie' && words && b) {
      const flipName = words.replace(/^(frontside|backside) (?=\S)/, '');
      if (told === b && /^(frontside|backside) /.test(words)) {
        const s = n === 180 ? (b > 0 ? 'Half Cab ' : 'fakie frontside ') + flipName : (b > 0 ? 'Caballerial ' : 'frontside Caballerial ') + flipName.replace(/^360 /, '');
        return cap(s + (grab ? ' ' + grab : ''));
      }
    }
    if (words) {
      const spin = rest ? `${dirName(rest)} ${Math.abs(rest)} ` : '';
      return cap(`${pre}${alley}${spin}${words}${grab ? ' ' + grab : ''}${fakieOut}`);
    }
    if (b) { const s = spinWords(b, stance, a.vert, !grab); return cap(alley + s + (grab ? ' ' + grab : '')) + (a.vert && n === 360 && stance !== 'fakie' ? ' to fakie' : ''); }
    if (oneFoot) return cap(pre + grab);
    if (grab) return cap(pre + grab) + fakieOut;
    if (opts.short) return stance === 'normal' ? '' : cap(pre.trim());
    if (a.popped === false) return a.vert ? 'Air to fakie' : 'Acid drop';
    return cap(stance === 'normal' ? 'ollie' : stance === 'nollie' ? 'nollie' : pre + 'ollie') + fakieOut;
  }

  /** How a jump out of a grind or manual is added behind the name. slide: the board was across the rail. */
  function outWords(o, slide) {
    if (!o) return '';
    const b = turns(o.body || 0), n = Math.abs(b), flips = o.tricks.filter(t => !isGrab(t));
    const w = [];
    const { words, told } = boardWords(flips, b, o.stance);
    const rest = b - told;
    if (words) w.push(words);
    if (rest) w.unshift(slide ? (n === 180 ? (words ? '' : 'to fakie') : `${n - 90}`) : `${words ? '' : dirName(rest) + ' '}${Math.abs(rest)}`);
    const s = w.filter(Boolean).join(' ');
    const g = o.tricks.filter(isGrab).map(t => t.def.say).join(' ');
    if (!s && !g) return '';
    return ' ' + [s, g].filter(Boolean).join(' ') + (s === 'to fakie' ? '' : ' out');
  }

  /** Frontside when the rider's chest faces the edge. side +1: the edge is on +X, the back of a regular rider. */
  const sideName = (side, goofy) => side ? ((side > 0) === !goofy ? 'backside' : 'frontside') : '';

  function grind(it) {
    const side = sideName(it.side, it.goofy), a = it.in, slide = Math.abs(it.def.move.yaw || 0) >= 60;
    const stance = it.stance || (a && a.stance) || 'normal';
    let def = it.def, body = a ? turns(a.body || 0) : 0, name = def.say, head = '';
    if (def.signature) return cap(PRE[stance] + name) + outWords(it.out, slide);
    if (a) {
      let turn = body;
      // A slide needs a quarter turn anyway; coming in with half a turn or more means the long way round: 270.
      if (slide && Math.abs(a.body) > 200) { turn = 0; head = `${dirName(a.body)} 270 `; }
      else if (slide) turn = 0;
      // Half a turn into a feeble or smith has its own name.
      if (Math.abs(turn) === 180 && stance === 'normal') {
        const own = { 'feeble-grind': 'hurricane-grind', 'smith-grind': 'sugarcane-grind' }[def.id];
        if (own && !a.tricks.length) return cap(`${side ? side + ' ' : ''}${say(own)}`) + outWords(it.out, slide);
      }
      const w = air({ ...a, body: turn, vert: false }, { short: true });
      if (w) head = w.replace(/^./, c => c.toLowerCase()).replace(/^half Cab/, 'Half Cab').replace(/^full Cab/, 'Full Cab').replace(/^caballerial/, 'Caballerial') + ' ' + head;
      if (Math.abs(turn) >= 180) return cap(`${head}${name}`) + outWords(it.out, slide);
    } else head = PRE[stance];
    return cap(`${head}${side && !head.includes('270') ? side + ' ' : ''}${name}`) + outWords(it.out, slide);
  }

  function hold(it) {
    const a = it.in, stance = it.stance || (a && a.stance) || 'normal', name = it.def.say;
    if (it.kind === 'stance') return cap(name); // standing still has no fakie or switch
    if (it.kind === 'lip') return cap((stance === 'fakie' && !/fakie/.test(name) ? 'fakie ' : '') + (a && a.tricks.length ? lower(air({ ...a, vert: false, body: 0 }, { short: true })) + ' to ' : '') + name);
    const w = a && (a.tricks.length || turns(a.body || 0) || a.foot) ? lower(air({ ...a, vert: false }, { short: true })).replace(/ 180$/, ' 180') + ' ' : stance === 'nollie' ? '' : PRE[stance]; // no jump, no nollie
    return cap(w + name) + outWords(it.out, false);
  }
  const lower = s => /^(Half|Full|Caballerial|McTwist)/.test(s) ? s : s.charAt(0).toLowerCase() + s.slice(1);

  function name(it) {
    if (it.kind === 'plain') return it.name;
    if (it.kind === 'air') return air(it.air);
    if (it.kind === 'grind') return grind(it);
    return hold(it);
  }
  /** Book entries that this item counts for. */
  const words = new Map();
  const key = s => s.toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim();
  for (const t of tricks) for (const n of [t.name, t.say, ...t.aka]) if (!words.has(key(n))) words.set(key(n), t.id);
  function counts(it) {
    const out = new Set(), stance = it.stance || (it.air && it.air.stance) || (it.in && it.in.stance) || 'normal';
    const add = n => { const id = words.get(key(n)); if (id) out.add(id); };
    const both = d => { out.add(d.id); for (const t of tricks) if (t.variant && t.variant.of === d.id && t.variant.stance === stance && !t.variant.vert) out.add(t.id); };
    add(name(it));
    for (const a of [it.air, it.in, it.out]) if (a) {
      const n = turns(a.body || 0); add(air(a));
      if (a.foot) both(a.foot);
      for (const t of a.tricks) both(t.def);
      if (!a.tricks.length && !a.foot && a.popped !== false) { out.add('ollie'); if (a === it.air && !a.vert && !n && byId[{ nollie: 'nollie', fakie: 'fakie-ollie', switch: 'switch-ollie' }[a.stance]]) out.add({ nollie: 'nollie', fakie: 'fakie-ollie', switch: 'switch-ollie' }[a.stance]); }
      if (a.vert) {
        const big = { 540: 'ollie-540', 720: '720', 900: '900', 1080: '1080', 1260: '1260' }[Math.abs(n)];
        const g = a.tricks.find(isGrab), gid = g && g.def.id;
        if (Math.abs(n) >= 720 && big) out.add(big);
        if (n === 540 && !a.tricks.length) out.add('ollie-540'); if (n === -540) out.add('frontside-540');
        if (Math.abs(n) === 540 && gid === 'indy-grab') out.add('indy-540'); if (Math.abs(n) === 540 && gid === 'stalefish') out.add('stalefish-540');
        if (n === 540 && gid === 'mute-grab') out.add(a.tricks.some(t => t.def.move.roll === 1) ? 'kickflip-mctwist' : 'mctwist');
        if (Math.abs(n) === 540 && gid === 'benihana') out.add('tailgrab-one-foot-540');
        if (a.stance === 'fakie' && n === 360 && !g) out.add('caballerial');
        for (const f of ['kickflip', 'heelflip']) if (gid === 'indy-grab' && a.tricks.some(t => t.def.id === f)) out.add(f + '-indy');
        if (a.alley) out.add('alley-oop');
      }
      if (a.popped === false && !a.vert && !a.tricks.length) out.add('acid-drop');
    }
    if (it.def) both(it.def);
    return [...out].filter(id => byId[id]);
  }
  return { name, air, settle, counts, find, byId, sideName };
}
