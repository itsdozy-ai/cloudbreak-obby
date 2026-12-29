// Which button and stick direction gives which trick. Two banks: one tap, or two quick taps.
// Directions: 0 none, 1 up, 2 up-right, 3 right, ... 8 up-left. For grinds "right" means towards the rail and
// "left" away from it, wherever the rail is; pick() turns the stick around for you.
import { v3, quat, PI } from '../core/math.js';

export const CONTEXTS = ['flip', 'grab', 'grind', 'manual', 'lip', 'foot', 'stance', 'special'];
export const DIRS = ['none', 'up', 'up-right', 'right', 'down-right', 'down', 'down-left', 'left', 'up-left'];

/** [one tap, two taps] for directions 0..8. */
export const DEFAULTS = {
  // Left rolls the board the kickflip way, right the heelflip way. Down turns it backside, up frontside. In between: both.
  flip: [['kickflip', 'impossible'], ['frontside-pop-shove-it', 'frontside-360-shove-it'], ['varial-heelflip', 'laser-flip'], ['heelflip', 'double-heelflip'],
    ['inward-heelflip', '360-inward-heelflip'], ['pop-shove-it', '360-shove-it'], ['varial-kickflip', '360-flip'], ['kickflip', 'double-kickflip'], ['hardflip', '360-hardflip']],
  // Up is the nose, down the tail, right the toe side, left the heel side.
  grab: [['indy-grab', 'stiffy'], ['nosegrab', 'airwalk'], ['mute-grab', 'japan-air'], ['crail-grab', 'judo-air'],
    ['indy-nosebone', 'tuck-knee'], ['tailgrab', 'benihana'], ['stalefish', 'roast-beef'], ['melon', 'christ-air'], ['method-air', 'madonna']],
  // Up is the front truck or nose, down the back truck or tail, right towards the rail, left away from it.
  grind: [['50-50-grind', 'darkslide'], ['nosegrind', 'noseblunt-slide'], ['crooked-grind', 'willy-grind'], ['boardslide', 'noseslide'],
    ['feeble-grind', 'salad-grind'], ['5-0-grind', 'bluntslide'], ['smith-grind', 'suski-grind'], ['lipslide', 'tailslide'], ['overcrook-grind', 'losi-grind']],
  manual: [['manual', 'one-foot-manual'], ['manual', 'heelie'], ['one-foot-manual', 'spacewalk'], ['one-foot-manual', '360-spin'],
    ['one-foot-nose-manual', 'swedish-nose-wheelie'], ['nose-manual', 'hang-ten-nose-manual'], ['one-foot-nose-manual', 'g-turn'], ['spacewalk', 'nose-spin'], ['heelie', 'backside-g-turn']],
  // One tap: stalls and rocks. Two taps: mostly handplants.
  lip: [['axle-stall', 'invert'], ['rock-to-fakie', 'disaster'], ['rock-and-roll', 'eggplant'], ['pivot-stall', 'frontside-invert'],
    ['smith-stall', 'feeble-stall'], ['tail-stall', 'blunt-to-fakie'], ['nosepick', 'gymnast-plant'], ['nose-stall', 'noseblunt-stall'], ['frontside-rock-and-roll', 'andrecht-invert']],
  foot: [['no-comply', 'no-comply-kickflip'], ['boneless', 'boneless-180'], ['bean-plant', 'hippie-jump'], ['frontside-no-comply-180', 'boneless-180'],
    ['no-comply-varial', 'no-comply-impossible'], ['fastplant', 'bean-plant'], ['no-comply-impossible', 'no-comply-360'], ['no-comply-180', 'no-comply-360'], ['no-comply-varial', 'hippie-jump']],
  stance: [['rail-stand', 'primo-slide'], ['handstand', 'one-handed-handstand'], ['360-spin', 'nose-spin'], ['pogo', '50-50-truckstand'],
    ['old-school-kickflip', 'fingerflip'], ['coffin', 'headstand'], ['walk-the-dog', 'toespin'], ['casper', 'anti-casper'], ['spacewalk', 'tic-tac']],
  // One tap: high above a ramp. Two taps: on the street, on a rail or on a ramp's edge. pick() looks for what fits.
  special: [['mctwist', 'night-shift'], ['900', 'night-shift'], ['kickflip-mctwist', 'dozy-grind'], ['dozy-dream', 'dozy-grind'],
    ['varial-540', 'lights-out'], ['sleepwalker', 'night-shift'], ['1080', 'good-night'], ['dozy-dream', 'good-night'], ['720', 'lights-out']],
};

/** Pairs that differ only in which way the board is turned on the rail. */
const PAIRS = [['boardslide', 'lipslide'], ['noseslide', 'tailslide'], ['feeble-grind', 'smith-grind'], ['crooked-grind', 'overcrook-grind'], ['salad-grind', 'suski-grind'], ['willy-grind', 'losi-grind'], ['hurricane-grind', 'sugarcane-grind']];
export const PARTNER = Object.fromEntries(PAIRS.flatMap(([a, b]) => [[a, b], [b, a]]));
const TURNED = 32, ACROSS = 58; // degrees: clearly turned one way; more across the rail than along it
/** Tricks that need half a turn before the rail, and what you get without it. */
const REVERSED = { 'hurricane-grind': 'feeble-grind', 'sugarcane-grind': 'smith-grind', 'barley-grind': 'willy-grind', 'bennett-grind': 'willy-grind' };

/** Where the edge is and how the rider comes at it. side: +1 the edge is on the +X side of the rider's frame.
 *  left: the same seen in the direction of travel (for the stick). yaw: degrees the nose is turned over the edge (+) or away from it (-). */
export function meet(S, edge) {
  const P = edge && edge.pts; if (!P || P.length < 2) return null;
  let best = null, bd = 1e9;
  for (let i = 0; i < P.length - (edge.closed ? 0 : 1); i++) {
    const a = P[i], b = P[(i + 1) % P.length], d = v3.sub(b, a), l = v3.dot(d, d) || 1;
    const t = Math.max(0, Math.min(1, v3.dot(v3.sub(S.pos, a), d) / l)), p = v3.mad(a, d, t), e = v3.dist(p, S.pos);
    if (e < bd) { bd = e; best = { p, d }; }
  }
  let along = v3.norm([best.d[0], 0, best.d[2]]); if (!v3.len(along)) return null;
  if (v3.dot(S.vel, along) < 0) along = v3.mul(along, -1);
  // The edge is on the side we drift to; if we do not drift, on the side where it is.
  let across = [S.vel[0], 0, S.vel[2]]; across = v3.sub(across, v3.mul(along, v3.dot(across, along)));
  if (v3.len(across) < 0.15) { across = v3.sub(best.p, S.pos); across[1] = 0; across = v3.sub(across, v3.mul(along, v3.dot(across, along))); }
  if (v3.len(across) < 1e-4) across = [along[2], 0, -along[0]];
  across = v3.norm(across);
  const x = quat.rot(S.rot, [1, 0, 0]), z = quat.rot(S.rot, [0, 0, 1]), left = [along[2], 0, -along[0]];
  const nose = v3.mul(z, S.travel < 0 && S.pop < 0 ? 1 : S.travel || 1); // rolling fakie the nose trails, else it leads
  let yaw = Math.atan2(v3.dot(nose, across), v3.dot(nose, along) * (S.travel < 0 && S.pop < 0 ? -1 : 1)) * 180 / PI;
  return { side: v3.dot(x, across) >= 0 ? 1 : -1, left: v3.dot(left, across) >= 0 ? 1 : -1, yaw };
}

/** High above a ramp, on the street, on a rail, or at a ramp's edge? */
function place(S, edge) {
  if (S.mode === 'lip' || S.mode === 'plant' || (edge && edge.type === 'coping')) return 'lip';
  if (edge || S.mode === 'grind') return 'grind';
  const vert = S.ground && (S.ground.vert || (S.mode !== 'air' && S.ground.slope > 0.85));
  return vert || (S.air && S.air.left > 0.95) ? 'vert' : 'street';
}
const WHERE = { flip: 'street', basic: 'street', air: 'vert', grind: 'grind', slide: 'grind', lip: 'lip', plant: 'lip' };

export function createSlots(byId) {
  const fresh = () => Object.fromEntries(CONTEXTS.map(c => [c, DEFAULTS[c].map(b => [...b])]));
  let slots = fresh();
  const fits = (c, id) => { const t = byId[id]; return !!t && (t.ctx.includes(c) || (c === 'special' && t.where !== undefined)); };
  const at = (c, dir, bank) => byId[slots[c][dir][bank]] || null;

  function grind(dir, bank, S, edge, angle) {
    let m = S && edge ? meet(S, edge) : null;
    // `angle` (radians) from the caller counts for the size; the sign comes from what we see ourselves if we can.
    const yaw = m ? m.yaw : (angle || 0) * 180 / PI, back = Math.abs(yaw) > 115;
    if (m && m.left > 0 && dir > 1 && dir !== 5) dir = 10 - dir; // rail on the left: mirror the stick
    let d = at('grind', dir, bank); if (!d) return null;
    if (REVERSED[d.id] && !back && !(S && S.air && Math.abs(S.air.body) > 120)) d = byId[REVERSED[d.id]];
    if (back) return d;
    // Already turned well across the rail with no side chosen: take the slide that fits.
    if (Math.abs(yaw) > ACROSS && (dir === 0 || (dir === 1 && yaw > 0) || (dir === 5 && yaw < 0)) && !bank) {
      const id = dir === 1 ? 'noseslide' : dir === 5 ? 'tailslide' : yaw > 0 ? 'boardslide' : 'lipslide';
      return byId[id];
    }
    if (Math.abs(yaw) > TURNED && d.move.yaw * yaw < 0 && PARTNER[d.id]) d = byId[PARTNER[d.id]];
    return d;
  }
  function special(dir, bank, S, edge) {
    const w = S ? place(S, edge) : bank ? 'street' : 'vert', ok = t => t && (t.where || WHERE[t.family]) === w;
    const order = [at('special', dir, w === 'vert' ? 0 : 1), at('special', dir, bank), at('special', dir, 1 - bank)];
    for (let i = 0; i < 9; i++) order.push(at('special', i, 0), at('special', i, 1));
    return order.find(ok) || null;
  }
  return {
    get all() { return slots; },
    pick({ context, dir = 0, taps = 1, S = null, edge = null, angle = 0 }) {
      const bank = taps > 1 ? 1 : 0;
      if (!slots[context] || !(dir >= 0 && dir <= 8)) return null;
      if (context === 'grind') return grind(dir, bank, S, edge, angle);
      if (context === 'special') return special(dir, bank, S, edge);
      return at(context, dir, bank);
    },
    fits,
    set(context, dir, bank, id) {
      if (!slots[context] || !slots[context][dir] || (bank !== 0 && bank !== 1) || !fits(context, id)) return false;
      slots[context][dir][bank] = id; return true;
    },
    reset(context) { const f = fresh(); if (context) slots[context] = f[context]; else slots = f; },
    /** Only what the player changed, so that new defaults still reach old saves. */
    changes() { const o = []; for (const c of CONTEXTS) slots[c].forEach((b, d) => b.forEach((id, k) => { if (id !== DEFAULTS[c][d][k]) o.push([c, d, k, id]); })); return o; },
    where(id) { const o = []; for (const c of CONTEXTS) slots[c].forEach((b, d) => b.forEach((x, k) => { if (x === id) o.push({ context: c, dir: d, bank: k }); })); return o; },
  };
}
