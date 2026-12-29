// Naming cases: facts of a trick in, the words a skater would use out. Used by tests/rules.mjs.
// Shorthand: a(body, 'trick trick', {more}). "+" before a trick makes it a late one.
export const cases = (byId) => {
  const T = s => (s ? s.split(' ') : []).map(w => { const late = w[0] === '+', id = late ? w.slice(1) : w; if (!byId[id]) throw new Error('no trick ' + id); return { def: byId[id], kind: byId[id].family === 'grab' ? 'grab' : late ? 'late' : 'flip', hold: 0 }; });
  const a = (body = 0, tricks = '', more = {}) => ({ stance: 'normal', vert: false, popped: true, foot: null, alley: false, ...more, body, tricks: T(tricks) });
  const A = (...x) => ({ kind: 'air', air: a(...x) });
  const V = (body, tricks, more) => A(body, tricks, { vert: true, ...more });
  const g = (def, side, inn, more = {}) => ({ kind: 'grind', def: byId[def], side, goofy: false, in: inn || a(), stance: (inn || {}).stance || 'normal', out: null, t: 1, ...more });
  const m = (def, inn, more = {}) => ({ kind: 'manual', def: byId[def], in: inn || a(), stance: (inn || {}).stance || 'normal', out: null, t: 1, ...more });
  const l = (def, inn, more = {}) => ({ kind: 'lip', def: byId[def], in: inn || null, stance: 'normal', out: null, t: 1, ...more });
  const FS = -1, BS = 1; // the edge in front of a regular rider's chest (-X), or behind the back (+X)
  const fk = { stance: 'fakie' }, nl = { stance: 'nollie' }, sw = { stance: 'switch' };
  return [
    ['Ollie', A()], ['Nollie', A(0, '', nl)], ['Fakie ollie', A(0, '', fk)], ['Switch ollie', A(0, '', sw)], ['Acid drop', A(0, '', { popped: false })],
    ['Frontside 180', A(-180)], ['Backside 180', A(180)], ['Frontside 360', A(-360)], ['Backside 360', A(362)], ['Backside 540', A(540)], ['Frontside 180', A(-165)], ['Ollie', A(40)],
    ['Half Cab', A(180, '', fk)], ['Frontside Half Cab', A(-180, '', fk)], ['Full Cab', A(360, '', fk)], ['Frontside Full Cab', A(-360, '', fk)],
    ['Nollie frontside 180', A(-180, '', nl)], ['Nollie backside 180', A(180, '', nl)], ['Switch backside 180', A(180, '', sw)], ['Switch frontside 360', A(-360, '', sw)],
    ['Frontside 180', A(-180, 'frontside-180')], ['Backside 180', A(180, 'backside-180')], ['Half Cab', A(180, 'backside-180', fk)],
    ['Pop shove-it', A(0, 'pop-shove-it')], ['Frontside pop shove-it', A(0, 'frontside-pop-shove-it')], ['360 shove-it', A(0, '360-shove-it')], ['540 shove-it', A(0, '540-shove-it')], ['Fakie pop shove-it', A(0, 'pop-shove-it', fk)], ['Nollie pop shove-it', A(0, 'pop-shove-it', nl)],
    ['Bigspin', A(180, 'bigspin')], ['Bigspin', A(180, 'pop-shove-it')], ['Frontside bigspin', A(-180, 'frontside-pop-shove-it')], ['Biggerspin', A(180, '360-shove-it')], ['Gazelle spin', A(360, 'pop-shove-it')], ['Fakie bigspin', A(180, 'bigspin', fk)],
    ['Kickflip', A(0, 'kickflip')], ['Heelflip', A(0, 'heelflip')], ['Double kickflip', A(0, 'double-kickflip')], ['Varial kickflip', A(0, 'varial-kickflip')], ['Varial heelflip', A(0, 'varial-heelflip')], ['360 flip', A(0, '360-flip')],
    ['Hardflip', A(0, 'hardflip')], ['Inward heelflip', A(0, 'inward-heelflip')], ['Laser flip', A(0, 'laser-flip')], ['Impossible', A(0, 'impossible')], ['Forward flip', A(0, 'forward-flip')], ['Casper flip', A(0, 'casper-flip')],
    ['Backside flip', A(180, 'kickflip')], ['Frontside flip', A(-180, 'kickflip')], ['Backside heelflip', A(180, 'heelflip')], ['Frontside heelflip', A(-180, 'heelflip')], ['Backside flip', A(180, 'backside-flip')], ['Backside 360 kickflip', A(360, 'kickflip')], ['Frontside 360 heelflip', A(-360, 'heelflip')],
    ['Bigflip', A(180, 'varial-kickflip')], ['Bigflip', A(180, 'bigflip')], ['Bigspin heelflip', A(-180, 'varial-heelflip')], ['Frontside bigflip', A(-180, 'hardflip')], ['Gazelle flip', A(360, 'varial-kickflip')], ['Biggerspin flip', A(180, '360-flip')],
    ['Backside 180 hardflip', A(180, 'hardflip')], ['Backside 180 impossible', A(180, 'impossible')], ['Kickflip', A(0, 'body-varial-kickflip', { skip: 1 })],
    ['Nollie kickflip', A(0, 'kickflip', nl)], ['Nollie 360 flip', A(0, '360-flip', nl)], ['Switch 360 flip', A(0, '360-flip', sw)], ['Fakie heelflip', A(0, 'heelflip', fk)], ['Switch frontside flip', A(-180, 'kickflip', sw)], ['Nollie backside flip', A(180, 'kickflip', nl)], ['Nollie frontside heelflip', A(-180, 'heelflip', nl)],
    ['Half Cab flip', A(180, 'kickflip', fk)], ['Half Cab heelflip', A(180, 'heelflip', fk)], ['Fakie frontside flip', A(-180, 'kickflip', fk)], ['Caballerial kickflip', A(360, 'kickflip', fk)], ['Fakie bigflip', A(180, 'varial-kickflip', fk)],
    ['Kickflip late pop shove-it', A(0, 'kickflip +pop-shove-it')], ['Late kickflip', A(0, 'late-kickflip')], ['Late kickflip', A(0, '+kickflip')], ['Late shove-it', A(0, 'late-shove-it')], ['Kickflip late kickflip', A(0, 'kickflip +kickflip')],
    ['Indy', A(0, 'indy-grab')], ['Nollie tailgrab', A(0, 'tailgrab', nl)], ['Kickflip indy', A(0, 'kickflip indy-grab')], ['Frontside 180 melon', A(-180, 'melon')], ['Backside flip mute', A(180, 'kickflip mute-grab')], ['Indy to nosegrab', A(0, 'indy-grab nosegrab')], ['Half Cab indy', A(180, 'indy-grab', fk)],
    // On a ramp every normal air has half a turn in it.
    ['Ollie to fakie', V(0)], ['Backside ollie', V(180)], ['Frontside ollie', V(-180)], ['Backside air', V(180, 'melon')], ['Frontside air', V(-180, 'indy-grab')], ['Slob air', V(-180, 'mute-grab')], ['Lien air', V(-180, 'lien-air')], ['Backside indy', V(180, 'indy-grab')], ['Backside method', V(180, 'method-air')], ['Indy to fakie', V(0, 'indy-grab')], ['Air to fakie', V(0, '', { popped: false })],
    ['Kickflip indy', V(180, 'kickflip indy-grab')], ['Backside 360 to fakie', V(360)], ['Backside 360 tailgrab to fakie', V(360, 'tailgrab')], ['Kickflip to fakie', V(0, 'kickflip')],
    ['McTwist', V(540, 'mute-grab')], ['Kickflip McTwist', V(540, 'kickflip mute-grab')], ['Ollie 540', V(540)], ['540 indy', V(540, 'indy-grab')], ['Frontside 540 mute', V(-540, 'mute-grab')], ['Frontside 540', V(-540)], ['540 stalefish', V(540, 'stalefish')],
    ['720 tailgrab', V(720, 'tailgrab')], ['720', V(715)], ['The 900', V(900, 'indy-grab')], ['The 900', V(880)], ['The 900 tailgrab', V(900, 'tailgrab')], ['Frontside 900', V(-900)], ['1080', V(1080)], ['Caballerial', V(360, '', fk)], ['Fakie 540 mute', V(540, 'indy-grab', { ...fk, skip: 1 })],
    ['Alley-oop backside ollie', V(180, '', { alley: true })], ['Alley-oop frontside air', V(-180, 'indy-grab', { alley: true })], ['The Sleepwalker', V(720, 'sleepwalker')], ['Night Shift', A(0, 'night-shift')], ['The 900', V(900, '900')],
    // Edges
    ['Backside 50-50', g('50-50-grind', BS)], ['Frontside 50-50', g('50-50-grind', FS)], ['Frontside 50-50', g('50-50-grind', BS, null, { goofy: true })], ['50-50', g('50-50-grind', 0)], ['Fakie 5-0', g('5-0-grind', 0, a(0, '', fk))], ['Switch frontside nosegrind', g('nosegrind', FS, a(0, '', sw))],
    ['Kickflip backside 50-50', g('50-50-grind', BS, a(0, 'kickflip'))], ['Kickflip frontside boardslide', g('boardslide', FS, a(80, 'kickflip'))], ['Frontside boardslide', g('boardslide', FS, a(90))], ['Backside lipslide', g('lipslide', BS, a(100))], ['Backside Smith grind', g('smith-grind', BS)], ['Heelflip frontside crooked grind', g('crooked-grind', FS, a(0, 'heelflip'))],
    ['Backside 180 nosegrind', g('nosegrind', BS, a(180))], ['Half Cab 5-0', g('5-0-grind', BS, a(180, '', fk))], ['Backside flip 5-0', g('5-0-grind', BS, a(180, 'kickflip'))], ['Backside 270 lipslide', g('lipslide', FS, a(270))], ['Kickflip backside 270 noseslide', g('noseslide', BS, a(270, 'kickflip'))],
    ['Frontside hurricane grind', g('feeble-grind', FS, a(-180))], ['Backside sugarcane grind', g('smith-grind', BS, a(180))], ['Backside tailslide', g('tailslide', BS, a(90))], ['Backside darkslide', g('darkslide', BS)],
    ['Backside 50-50 kickflip out', g('50-50-grind', BS, null, { out: a(0, 'kickflip') })], ['Frontside boardslide to fakie', g('boardslide', FS, a(90), { out: a(180) })], ['Frontside 50-50 backside 180 out', g('50-50-grind', FS, null, { out: a(180) })], ['Backside tailslide 270 out', g('tailslide', BS, a(90), { out: a(360) })], ['Backside 5-0 pop shove-it out', g('5-0-grind', BS, null, { out: a(0, 'pop-shove-it') })], ['Backside noseslide', g('noseslide', BS, a(-90), { out: a(0) })], ['Frontside nosegrind backside flip out', g('nosegrind', FS, null, { out: a(180, 'kickflip') })],
    // Balance, ramp edges, feet on the ground
    ['Manual', m('manual')], ['Nose manual', m('nose-manual')], ['Fakie manual', m('manual', a(0, '', fk))], ['Kickflip manual', m('manual', a(0, 'kickflip'))], ['Kickflip nose manual', m('nose-manual', a(0, 'kickflip'))], ['Half Cab manual', m('manual', a(180, '', fk))], ['Backside 180 manual', m('manual', a(180))], ['Manual kickflip out', m('manual', null, { out: a(0, 'kickflip') })],
    ['Rock to fakie', l('rock-to-fakie')], ['Axle stall', l('axle-stall')], ['Kickflip to rock to fakie', l('rock-to-fakie', a(0, 'kickflip'))], ['Invert', l('invert')], ['Blunt to fakie', l('blunt-to-fakie')],
    ['No comply', A(0, '', { foot: byId['no-comply'] })], ['No comply 180', A(180, '', { foot: byId['no-comply-180'] })], ['Boneless frontside 180', A(-180, '', { foot: byId.boneless })], ['No comply kickflip', A(0, '', { foot: byId['no-comply-kickflip'] })], ['Fakie no comply', A(0, '', { ...fk, foot: byId['no-comply'] })],
  ].filter(c => !(c[1].air && c[1].air.skip));
};
