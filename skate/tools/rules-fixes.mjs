// What we changed by hand after checking the research, and why. tools/rules-build.mjs puts it together.
// Signs (see CONTRACT.md): roll + kickflip, shuv and body + backside, pitch +1 impossible. All numbers are for a
// rider who pops the tail; the game mirrors them for nollie and switch.

/** Taken out: not real, not sure, needs a second board, or the same trick a second time. */
export const DROP = {
  'stereo-flip': 'only one fan page has it, and that page is vague',
  'coffin-50-50': 'the source only has the name, nobody describes it',
  daffy: 'needs two boards',
  'two-board-spin': 'needs two boards',
  'backside-50-50': 'same as 50-50: every grind has a frontside and a backside',
  'frontside-50-50': 'same as 50-50',
  'frontside-boardslide': 'same as boardslide',
  'backside-boardslide': 'same as boardslide',
  'backside-tailslide': 'same as tailslide',
  'frontside-tailslide': 'same as tailslide',
  'ollie-airwalk': 'same moves as the airwalk',
  'nollie-frontside-180': 'made again below with the mirrored numbers', 'nollie-backside-180': 'same',
  helipop: 'same',
};

/** The same trick in another stance, or named after the ramp. The numbers are taken from the basic trick. */
export const VARIANT = {
  nollie: { of: 'ollie', stance: 'nollie' }, 'fakie-ollie': { of: 'ollie', stance: 'fakie' }, 'switch-ollie': { of: 'ollie', stance: 'switch' },
  'half-cab': { of: 'backside-180', stance: 'fakie' }, 'frontside-half-cab': { of: 'frontside-180', stance: 'fakie' },
  'full-cab': { of: 'backside-360-ollie', stance: 'fakie' }, 'frontside-full-cab': { of: 'frontside-360-ollie', stance: 'fakie' },
  'nollie-pop-shove-it': { of: 'pop-shove-it', stance: 'nollie' }, 'fakie-bigspin': { of: 'bigspin', stance: 'fakie' },
  'half-cab-kickflip': { of: 'backside-flip', stance: 'fakie' }, 'half-cab-heelflip': { of: 'backside-heelflip', stance: 'fakie' },
  'fakie-kickflip': { of: 'kickflip', stance: 'fakie' }, 'fakie-heelflip': { of: 'heelflip', stance: 'fakie' }, 'fakie-360-flip': { of: '360-flip', stance: 'fakie' },
  'nollie-kickflip': { of: 'kickflip', stance: 'nollie' }, 'nollie-heelflip': { of: 'heelflip', stance: 'nollie' }, 'nollie-360-flip': { of: '360-flip', stance: 'nollie' },
  'nollie-hardflip': { of: 'hardflip', stance: 'nollie' }, 'nollie-inward-heelflip': { of: 'inward-heelflip', stance: 'nollie' },
  'switch-kickflip': { of: 'kickflip', stance: 'switch' }, 'fakie-manual': { of: 'manual', stance: 'fakie' },
  'backside-ollie': { of: 'backside-180', stance: 'normal', vert: true }, 'frontside-ollie': { of: 'frontside-180', stance: 'normal', vert: true },
  caballerial: { of: 'backside-360-ollie', stance: 'fakie', vert: true },
  'slob-air': { of: 'mute-grab', vert: true, dir: 'frontside' }, 'backside-air': { of: 'melon', vert: true, dir: 'backside' }, 'frontside-air': { of: 'indy-grab', vert: true, dir: 'frontside' },
  'nollie-frontside-180': { of: 'backside-180', stance: 'nollie' }, 'nollie-backside-180': { of: 'frontside-180', stance: 'nollie' },
  helipop: { of: 'backside-360-ollie', stance: 'nollie' },
};

const V = 'Vert ramps and halfpipes: '; const spin = V + 'pop at the top and hold the stick to the side to spin.', half = ' One and a half turns';
/** Tricks you do by riding, not from a slot. The text says how in this game. */
export const AUTO = {
  'hurricane-grind': 'Spin half a circle onto the rail and hold the stick for a feeble.', 'sugarcane-grind': 'Spin half a circle onto the rail and hold the stick for a Smith.',
  'ghetto-bird': 'Stance key, hardflip, and spin half a circle {backside}.',
  ollie: 'Hold ollie, then let go.', nollie: 'Press the stance key, then ollie.', 'fakie-ollie': 'Roll backward, then ollie.', 'switch-ollie': 'Roll backward, press the stance key, then ollie.',
  kickturn: 'Roll slowly and turn sharply.', 'drop-in': 'Roll over the top edge of a ramp and ride down.', 'acid-drop': 'Roll off something high without an ollie.',
  'bomb-drop': 'Get off your board, jump off something high and press the board button in the air.', caveman: 'On foot, jump and press the board button in the air.',
  wallride: 'Ollie at a wall and ride along it.', wallie: 'Ride at a wall and ollie as you touch it.', powerslide: 'Brake hard while you roll fast.', revert: 'Pull the stick back just after you land.',
  firecracker: 'Ride down the stairs in a manual.', 'alley-oop': V + 'spin the opposite way from the way you drift.',
  'half-cab': 'Roll backward, ollie and spin half a circle {backside}.', 'frontside-half-cab': 'Roll backward, ollie and spin half a circle {frontside}.',
  'full-cab': 'Roll backward, ollie and spin a full circle {backside}.', 'frontside-full-cab': 'Roll backward, ollie and spin a full circle {frontside}.',
  'nollie-frontside-180': 'Stance key, ollie and spin half a circle {frontside}.', 'nollie-backside-180': 'Stance key, ollie and spin half a circle {backside}.', helipop: 'Stance key, ollie and spin a full circle.',
  caballerial: V + 'go up backward and spin a full circle {backside}.', 'frontside-540': spin + half + ' {frontside}.', 'ollie-540': spin + half + ' {backside}, no grab.', 'indy-540': spin + half + ' with an indy.', 'stalefish-540': spin + half + ' with a stalefish.',
  mctwist: spin + half + ' {backside} with a mute grab.', 720: spin + ' Two full turns.', 900: spin + ' Two and a half turns.', 1080: spin + ' Three full turns.', 1260: spin + ' Three and a half turns.',
  'tailgrab-one-foot-540': spin + half + ' with a benihana.', 'kickflip-indy': 'Kickflip, then grab indy.', 'heelflip-indy': 'Heelflip, then grab indy.',
  'slob-air': V + 'spin {frontside} and grab mute.', 'backside-air': V + 'spin {backside} and grab melon.', 'frontside-air': V + 'spin {frontside} and grab indy.',
  'backside-ollie': V + 'ollie and turn {backside}.', 'frontside-ollie': V + 'ollie and turn {frontside}.',
};

/** Which buttons can do it, when it is not simply the family's own. */
export const CTX = {
  'body-varial': ['flip'], 'hippie-jump': ['foot'], 'natas-spin': ['grind'], 'one-foot-ollie': ['flip', 'grab'], 'ollie-nosebone': ['flip', 'grab'],
  bertslide: ['stance'], 'layback-slide': ['stance'], 'coco-slide': ['stance'], 'primo-slide': ['stance', 'grind'], 'casper-slide': ['grind', 'stance'],
  spacewalk: ['stance', 'manual'], 'g-turn': ['stance', 'manual'], 'backside-g-turn': ['stance', 'manual'], '360-spin': ['stance', 'manual'], 'nose-spin': ['stance', 'manual'],
  'varial-air': ['flip'], '360-varial': ['flip'], 'fingerflip-air': ['flip'], 'sal-flip': ['flip'], 'saran-wrap': ['flip'], 'heelflip-varial-lien': ['flip'],
  helipop: ['flip'], 'helipop-heelflip': ['flip'], 'gingersnap': ['flip'], 'old-school-kickflip': ['stance'], 'casper-360-flip': ['stance'], 'fan-flip': ['stance'],
  fingerflip: ['stance', 'flip'], 'double-fingerflip': ['stance', 'flip'], 'varial-fingerflip': ['stance', 'flip'], '360-fingerflip': ['stance', 'flip'],
};

/** Changes to single entries. `move` is merged into the researched one; null takes a field away. */
export const FIX = {
  ollie: { by: 'Alan "Ollie" Gelfand', year: 1977, source: 'https://www.guinnessworldrecords.com/world-records/107042-first-skateboard-ollie' },
  'one-foot-ollie': { aka: ['Ollie one-foot', 'Ollie north'], move: { pose: 'one-foot' } },
  'ollie-nosebone': { move: { pose: 'nosebone' } },
  'body-varial': { how: 'Hop up and turn your own body a half circle while the board keeps rolling straight.' },
  'natas-spin': { family: 'slide', move: { roll: null, shuv: null, body: null, late: null, foot: null, contact: 'middle', angle: 90, pitch: 0, tilt: 0, over: 'far', approach: 'either', spin: 360 } },
  'hippie-jump': { family: 'footplant', move: { balance: 'none, you are in the air', board: 'rolls on by itself under you', hands: 'free', feet: 'both jump off and land back on the bolts', holds: false, boardStays: true, late: null, foot: null } },
  'shove-it': { move: { low: true } }, // no pop: the board stays near the ground
  impossible: { move: { wrap: 'back' } }, 'front-foot-impossible': { move: { wrap: 'front' } },
  revert: { move: { body: 180, shuv: 180 } },
  kickflip: { aka: ['Ollie kickflip', 'Magic flip'] },
  // Nollie hardflip first, so in tail numbers the board turns frontside, and the half turn after it goes the same way.
  'ghetto-bird': { stance: 'nollie', move: { roll: 1, shuv: -360, body: -180, phases: [{ roll: 1, shuv: -180 }, { shuv: -180, body: -180 }], note: 'Two parts: nollie hardflip, then rider and board turn a half circle together after the catch.' } },
  'forward-flip': { aka: ['Dolphin flip', 'Murder flip'] },
  'body-varial-kickflip': { aka: ['Kickflip body varial'] },
  'casper-flip': { how: 'Half flip the board, catch it upside down on your feet, then turn it back over with your back foot.' },
  'late-shove-it': { name: 'Late Shove-It', aka: ['Late frontside shove-it'] },
  // Grabs. The half turn on a ramp comes from the air itself, so the grab must not add another one.
  'indy-grab': { name: 'Indy', move: { pose: 'indy' } }, 'mute-grab': { name: 'Mute', move: { pose: 'mute' } }, melon: { name: 'Melon', move: { pose: 'melon' } },
  'method-air': { name: 'Method' }, tailgrab: { name: 'Tailgrab' }, 'crail-grab': { name: 'Crail' }, 'lien-air': { name: 'Lien', aka: ['Lien air'], move: { body: 0 }, dir: 'frontside' },
  'roast-beef': { how: 'Reach your back hand between your legs and grab the heel-side edge.' },
  'japan-air': { name: 'Japan' }, 'judo-air': { name: 'Judo' }, 'seatbelt-grab': { name: 'Seatbelt' }, 'rocket-air': { move: { where: 1 } },
  airwalk: { by: 'Often credited to Tony Hawk', year: 1983, source: 'https://www.classicistranieri.com/en/articles/a/i/r/Airwalk_(skate_trick).html' },
  madonna: { year: 1984, move: { body: 0 }, dir: 'frontside' }, 'body-jar': { move: { body: 0 }, dir: 'backside' },
  cannonball: { move: { edge: 'nose', where: 1 } },
  // Air: the numbers are what happens on top of the turn the ramp gives.
  'varial-air': { move: { shuv: -180, body: 0, note: 'The hand turns the board half a circle further than the rider.' } },
  '360-varial': { move: { shuv: -360, body: 0, note: 'As the varial air, but the hand turns the board a full circle.' } },
  'fingerflip-air': { move: { shuv: 0, body: 0 } }, 'sal-flip': { move: { shuv: 0, body: 0, phases: [{ roll: 0.5 }, { pitch: 0.5 }] } },
  900: { name: 'The 900', aka: ['900'] }, 'tailgrab-one-foot-540': { name: 'One-Foot Tailgrab 540' },
  mctwist: { aka: ['540 mute'] },
  // Grinds
  '50-50-grind': { name: '50-50' }, '5-0-grind': { name: '5-0' },
  'smith-grind': { how: 'Grind on your back truck while the front truck hangs down on the side you came from.' },
  darkslide: { by: 'Rodney Mullen', source: 'https://skatevideosite.com/skaters/rodney-mullen' },
  'noseblunt-slide': { name: 'Noseblunt Slide', move: { over: 'far', note: 'The tail goes over, like a lipslide, then the nose hooks the edge with the front wheels on top.' } },
  'hurricane-grind': { how: 'Turn a half circle onto the rail, grind backward in a feeble, then turn back off.' },
  'jolly-mambo': { name: 'Jolly Mamba', aka: ['Jolly Mambo'], by: 'Neil Blender', source: 'https://skateboardinghalloffame.org/shof-2015/neil-blender-2015/' },
  // Foot plants on the top of a ramp are done like the hand plants.
  'frontside-footplant': { family: 'plant' }, 'indy-plant': { family: 'plant' }, 'texas-plant': { family: 'plant' },
  // Freestyle flips popped off the nose, in tail numbers.
  'helipop-heelflip': { stance: 'nollie', move: { shuv: 360, body: 360 } }, gingersnap: { stance: 'nollie', move: { shuv: -180 } },
};

const air = (id, name, difficulty, how, move, more = {}) => ({ id, name, aka: [], family: 'air', difficulty, how, by: null, year: null, source: null, ...more, move: { roll: 0, shuv: 0, body: 0, pitch: 0, late: false, foot: 'none', ...move } });
const flip = (id, name, difficulty, how, move, more = {}) => ({ ...air(id, name, difficulty, how, { foot: 'both', ...move }, more), family: 'flip' });
const MC = 'https://www.masterclass.com/articles/skateboard-vert-tricks-invented-by-pro-skater-tony-hawk';
const MUTE = { hand: 'front', edge: 'toe', where: 0.1, through: 'none' };

/** Real tricks the research did not have as an entry of their own. */
export const ADD = [
  flip('frontside-bigflip', 'Frontside Bigflip', 9, 'Do a full frontside board spin with a kickflip while you turn a frontside half circle.', { roll: 1, shuv: -360, body: -180 }, { aka: ['Hardflip bigspin'] }),
  flip('biggerspin-flip', 'Biggerspin Flip', 10, 'Spin the board one and a half turns with a kickflip while you turn a half circle.', { roll: 1, shuv: 540, body: 180 }),
  flip('double-360-flip', '360 Double Flip', 9, 'Do a 360 flip, but flick so hard that the board rolls over twice.', { roll: 2, shuv: 360 }, { aka: ['360 double kickflip'] }),
  flip('backside-360-heelflip', 'Backside 360 Heelflip', 10, 'Do a heelflip while you and the board spin a full backside circle.', { roll: -1, shuv: 360, body: 360, foot: 'front' }),
  flip('frontside-360-heelflip', 'Frontside 360 Heelflip', 10, 'Do a heelflip while you and the board spin a full frontside circle.', { roll: -1, shuv: -360, body: -360, foot: 'front' }),
  flip('late-varial-kickflip', 'Late Varial Kickflip', 9, 'Ollie first, then at the top do a kickflip and a half turn of the board together.', { roll: 1, shuv: 180, late: true }),
  air('varial-720', 'Varial 720', 10, 'Spin two full turns and turn the board an extra half turn with your hand.', { shuv: 900, body: 720, boardOff: true, ...MUTE }, { by: 'Tony Hawk', source: MC }),
  air('360-varial-mctwist', '360 Varial McTwist', 10, 'Do a McTwist and turn the board one extra full circle with your hand.', { shuv: 900, body: 540, invert: 1, boardOff: true, ...MUTE }, { by: 'Tony Hawk', source: MC }),
  air('heelflip-varial-lien', 'Heelflip Varial Lien', 9, 'Heelflip the board with a half turn, then catch it with a lien grab.', { roll: -1, shuv: -180, hand: 'front', edge: 'heel', where: 0.4, through: 'none' }, { by: 'Tony Hawk', source: MC, aka: ['Varial heelflip lien'] }),
];

const own = { by: 'DOZY', signature: true };
/** Our skater's own specials: real tricks put together, with new names. `real` says what they are. `where` is where they work. */
export const SIGNATURE = [
  { ...air('dozy-dream', 'Dozy Dream', 10, 'Kickflip the board, catch it indy and spin a full backside circle.', { roll: 1, shuv: 360, body: 360, foot: 'front', hand: 'back', edge: 'toe', where: 0, through: 'none' }, own), real: 'Kickflip backside 360 indy', where: 'vert' },
  { ...air('sleepwalker', 'The Sleepwalker', 10, 'Spin two full turns holding a stalefish grab.', { shuv: 720, body: 720, hand: 'back', edge: 'heel', where: -0.1, through: 'behind-back-leg' }, own), real: '720 stalefish', where: 'vert' },
  { ...flip('night-shift', 'Night Shift', 9, 'A 360 flip where the board rolls over twice.', { roll: 2, shuv: 360 }, own), real: '360 double flip', where: 'street' },
  { ...flip('lights-out', 'Lights Out', 9, 'Wrap the board around your back foot while you turn a backside half circle.', { roll: 0, shuv: 180, body: 180, pitch: 1, foot: 'back' }, own), real: 'Backside 180 impossible', where: 'street' },
  { id: 'dozy-grind', name: 'Dozy Grind', aka: [], family: 'grind', difficulty: 8, how: 'Balance on your front truck and hold your back foot up in the air.', year: null, source: null, ...own, real: 'One-foot nosegrind', where: 'grind',
    move: { contact: 'front-truck', angle: 0, pitch: -14, tilt: 0, over: null, approach: 'either', footOff: 'back', pose: 'one-foot-nosegrind' } },
  { id: 'good-night', name: 'Good Night', aka: [], family: 'plant', difficulty: 9, how: 'Do an eggplant and kick one foot off the board while you are upside down.', year: null, source: null, ...own, real: 'One-foot eggplant', where: 'lip',
    move: { balance: 'front hand on the coping', board: 'upside down above the rider', hands: 'front hand planted, back hand grabs the toe edge (Indy)', feet: 'back foot on, front foot kicked into the air', holds: true, spin: 180, footOff: 'front', pose: 'one-foot-eggplant' } },
];

/** Words that keep their capital letter in the middle of a name. */
export const PROPER = ['Half Cab', 'Full Cab', 'Cab', 'Caballerial', 'McTwist', 'McEgg', 'Smith', 'Losi', 'Willy', 'Suski', 'Barley', 'Bennett', 'Madonna', 'Natas', 'Texas', 'Andrecht', 'Miller', 'Phillips', 'Del Mar', 'Japan', 'Christ', 'Bertlemann', 'Elguerial', 'The 900', 'Dozy', 'Sleepwalker', 'Night Shift', 'Lights Out', 'Good Night', 'Dream', 'G-Turn', 'Sally', 'Swedish'];
