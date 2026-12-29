// The ladder: goals that teach skating step by step, then tributes to real skaters. Each one is checked on a
// `fact`: something that really happened and was landed. See index.js for how facts are made.
// test(f, G) gives true, false or a number to add up to `goal`.
const has = (f, ...ids) => ids.some(id => f.ids && f.ids.includes(id));
const air = (f, t) => f.type === 'air' && t(f);
const flips = f => f.type === 'air' && f.tricks.some(d => d.move.roll);
const stairs = (f, n) => f.type === 'air' && f.stairs >= n && f.popped;
const grinds = f => f.type === 'grind';
const rail = f => grinds(f) && f.edge && f.edge.type === 'rail';

const G = (id, level, name, text, test, goal = 1, more) => ({ id, level, name, text, test, goal, ...more });
export const LEVELS = ['First rolls', 'Pop and flip', 'Rails and ledges', 'Balance', 'Ramps', 'Big air', 'Stairs and lines', 'Legends'];

export const CHALLENGES = [
  // 0 First rolls
  G('first-push', 0, 'First push', 'Push the stick up to push off and roll.', f => f.type === 'push'),
  G('roll-50', 0, 'Keep rolling', 'Roll 50 metres on your board.', f => f.type === 'roll' && f.d, 50),
  G('carve', 0, 'Lean into it', 'Lean left and right to carve through 5 turns.', f => f.type === 'turn', 5),
  G('first-ollie', 0, 'First ollie', 'Hold ollie to crouch, then let go to pop.', f => air(f, a => a.popped)),
  G('high-ollie', 0, 'Higher!', 'Hold ollie longer and get 50 centimetres off the ground.', f => air(f, a => a.popped && !a.vert && a.height >= 0.5)),
  G('one-eighty', 0, 'Turn around', 'Ollie and spin half a circle, frontside or backside.', f => air(f, a => !a.vert && Math.abs(a.spin) === 180)),
  G('board-button', 0, 'Pick it up', 'Press the board button to take the board in your hand, then press it again to step on.', (f, g) => f.type === 'boardDown' && g.did.hand),
  G('slide-stop', 0, 'Powerslide', 'Roll fast and brake hard so that the wheels slide.', f => f.type === 'slide'),
  // 1 Pop and flip
  G('pop-shove', 1, 'Shove it', 'Land a pop shove-it: the board turns, you do not.', f => air(f, () => has(f, 'pop-shove-it'))),
  G('kickflip', 1, 'Kickflip', 'Land a kickflip. Flip button, with the stick free or left.', f => has(f, 'kickflip')),
  G('heelflip', 1, 'Heelflip', 'Land a heelflip: the board rolls the other way.', f => has(f, 'heelflip')),
  G('front-shove', 1, 'The other way round', 'Land a frontside pop shove-it.', f => has(f, 'frontside-pop-shove-it')),
  G('varial', 1, 'Two in one', 'Mix a shove-it and a kickflip: land a varial kickflip.', f => has(f, 'varial-kickflip')),
  G('tre', 1, 'Tre flip', 'Land a 360 flip. Two quick taps on flip.', f => has(f, '360-flip')),
  G('flip-180', 1, 'Flip and turn', 'Kickflip or heelflip while you spin half a circle.', f => flips(f) && !f.vert && Math.abs(f.spin) === 180),
  G('no-comply', 1, 'One foot down', 'Land a no comply: on the ground, press grab.', f => f.type === 'air' && !!f.foot && f.foot.id.includes('no-comply')),
  G('nollie', 1, 'From the nose', 'Press the stance key and land any trick in nollie or switch.', f => air(f, a => a.stance === 'nollie' || a.stance === 'switch')),
  G('ten-flips', 1, 'Trick collector', 'Land 10 different flip tricks.', (f, g) => f.type === 'new' && f.def.family === 'flip', 10),
  // 2 Rails and ledges
  G('fifty', 2, 'Fifty-fifty', 'Ollie onto an edge and grind on both trucks.', f => grinds(f) && has(f, '50-50-grind')),
  G('boardslide', 2, 'Boardslide', 'Slide a rail on the middle of the board: stick towards the rail.', f => has(f, 'boardslide')),
  G('five-o', 2, 'Tail end, nose end', 'Land a 5-0 or a nosegrind.', f => has(f, '5-0-grind', 'nosegrind')),
  G('nose-tail', 2, 'Nose or tail', 'Land a noseslide or a tailslide. Two quick taps on grind.', f => has(f, 'noseslide', 'tailslide')),
  G('angled', 2, 'Tipped over', 'Land a Smith, a feeble or a crooked grind: hold the stick on a slant.', f => has(f, 'smith-grind', 'feeble-grind', 'crooked-grind', 'overcrook-grind')),
  G('long-grind', 2, 'Long one', 'Hold one grind or slide for 2 seconds.', f => grinds(f) && f.t >= 2),
  G('flip-in', 2, 'Flip in', 'Kickflip into any grind or slide.', f => grinds(f) && !!f.in && f.in.tricks.some(t => t.def.move.roll > 0)),
  // 3 Balance
  G('manual', 3, 'Wheelie', 'Hold a manual for 1 second.', f => f.type === 'manual' && f.t >= 1),
  G('nose-manual', 3, 'On the nose', 'Hold a nose manual for 1 second.', f => f.type === 'manual' && f.t >= 1 && f.def.move.pitch < 0),
  G('manual-link', 3, 'Link it', 'Trick, manual, trick: three things in one line without stopping.', f => f.type === 'combo' && f.kinds.slice(1, -1).includes('manual')),
  G('long-manual', 3, 'Steady', 'Hold one manual for 4 seconds.', f => f.type === 'manual' && f.t >= 4),
  G('freestyle', 3, 'Old school', 'Stand nearly still and hold a freestyle trick, like a rail stand or a casper.', f => f.type === 'stance' && f.t >= 0.8),
  // 4 Ramps
  G('drop-1', 4, 'Drop in: small', 'Ride down a ramp at least 1 metre high.', f => f.type === 'drop' && f.h >= 0.9),
  G('drop-2', 4, 'Drop in: big', 'Ride down a ramp at least 2 metres high.', f => f.type === 'drop' && f.h >= 1.9),
  G('drop-3', 4, 'Drop in: huge', 'Ride down the biggest ramps: 3 metres or more.', f => f.type === 'drop' && f.h >= 2.9),
  G('rock', 4, 'Rock to fakie', 'Ride up to the edge and rock: grind button with the stick up.', f => has(f, 'rock-to-fakie')),
  G('stall', 4, 'Hang on', 'Do an axle stall and a tail stall, or any 3 tricks on the edge of a ramp.', f => f.type === 'lip', 3),
  G('plant', 4, 'Upside down', 'Do a handplant on the edge of a ramp. Two quick taps on grind.', f => f.type === 'lip' && f.def.family === 'plant'),
  // 5 Big air
  G('first-air', 5, 'First air', 'Fly out of a ramp and land back in it.', f => air(f, a => a.vert && a.height >= 0.3)),
  G('air-1', 5, 'One metre up', 'Get 1 metre above the edge of a ramp.', f => air(f, a => a.vert && a.height >= 1)),
  G('grabs-5', 5, 'Grab bag', 'Land 5 different grabs.', f => f.type === 'new' && f.def.family === 'grab', 5),
  G('spin-360', 5, 'All the way round', 'Spin a full circle above a ramp.', f => air(f, a => a.vert && Math.abs(a.spin) >= 360)),
  G('air-2', 5, 'Two metres up', 'Get 2 metres above the edge of a ramp.', f => air(f, a => a.vert && a.height >= 2)),
  // 6 Stairs and lines
  G('stairs-8', 6, 'Eight stairs', 'Jump down an 8-stair and roll away.', f => stairs(f, 8)),
  G('stairs-12', 6, 'Twelve stairs', 'Jump down a 12-stair and roll away.', f => stairs(f, 12)),
  G('stairs-flip', 6, 'Flip the stairs', 'Land any flip trick down 8 stairs or more.', f => stairs(f, 8) && flips(f)),
  G('letters', 6, 'S-K-A-T-E', 'Find the five letters hidden around the park.', f => f.type === 'letter', 5),
  G('line-5', 6, 'Good line', 'Do a line with 5 different tricks.', f => f.type === 'combo' && f.mult >= 5),
  G('score-10k', 6, 'Ten thousand', 'Score 10,000 points in one line.', f => f.type === 'combo' && f.points >= 10000),
  G('special', 6, 'Something special', 'Fill the special bar and land a signature trick.', f => f.type === 'air' || f.type === 'grind' || f.type === 'lip' ? !!f.signature : false),
  G('score-50k', 6, 'Fifty thousand', 'Score 50,000 points in one line.', f => f.type === 'combo' && f.points >= 50000),
];
const L = (id, who, name, text, about, test) => CHALLENGES.push(G('legend-' + id, 7, name, text, test, 1, { who, about }));
// Tributes. The facts come from research/skaters.json; nobody named here has anything to do with this game.
L('gelfand', 'Alan Gelfand', 'No hands', 'Fly out of a ramp with no hands on the board and land it.', 'Alan "Ollie" Gelfand worked out the ollie in Florida in the late 1970s. The trick has his nickname.', f => air(f, a => a.vert && a.popped && !a.tricks.length && a.height >= 0.3));
L('alva', 'Tony Alva', 'Out of the pool', 'Land a frontside air: turn frontside above a ramp and grab.', 'Tony Alva flew out of empty pools in the 1970s and is widely credited with the first real frontside air.', f => air(f, a => a.vert && a.spin === -180 && a.grabs.length > 0));
L('mullen', 'Rodney Mullen', 'Magic flip', 'Land a kickflip on flat ground.', 'Rodney Mullen invented the kickflip in the early 1980s, and many other flip tricks after it.', f => air(f, a => !a.vert && a.drop < 0.4 && has(f, 'kickflip')));
L('mullen-dark', 'Rodney Mullen', 'Dark side', 'Land a darkslide: slide on the grip tape.', 'Rodney Mullen also made up tricks with the board upside down.', f => has(f, 'darkslide'));
L('caballero', 'Steve Caballero', 'Caballerial', 'Go up a ramp backward, spin a full circle with no hands and roll down forward.', 'Steve Caballero invented the Caballerial. Half of it is called a Half Cab.', f => has(f, 'caballerial'));
L('mcgill', 'Mike McGill', 'McTwist', 'Spin one and a half times backside above a ramp with a mute grab.', 'Mike McGill landed the first McTwist on a wooden halfpipe in Sweden in 1984.', f => has(f, 'mctwist', 'kickflip-mctwist'));
L('hosoi', 'Christian Hosoi', 'Christ air', 'Hold a Christ air for half a second.', 'Christian Hosoi flew high and held stylish poses. This one is his most famous.', f => air(f, a => a.held('christ-air') >= 0.5));
L('blender', 'Neil Blender', 'Neil backwards', 'Land a lien air: turn frontside and grab the heel side with your front hand.', 'Neil Blender invented the lien air. Lien is Neil spelled backwards.', f => has(f, 'lien-air') || air(f, a => a.vert && a.spin === -180 && has(f, 'melon')));
L('gonzales', 'Mark Gonzales', 'Down the handrail', 'Boardslide a rail.', 'Mark Gonzales and Natas Kaupas are credited with the first known handrail boardslides.', f => rail(f) && has(f, 'boardslide'));
L('kaupas', 'Natas Kaupas', 'Up the wall', 'Do a wallride.', 'Natas Kaupas rode up walls and spun round on top of a fire hydrant.', f => has(f, 'wallride', 'natas-spin'));
L('barbee', 'Ray Barbee', 'Smooth line', 'Do two different no complies in one line.', 'Ray Barbee made relaxed street lines full of no complies.', f => f.type === 'combo' && new Set(f.items.filter(i => i.air && i.air.foot && i.air.foot.id.includes('no-comply')).map(i => i.name)).size >= 2);
L('koston', 'Eric Koston', 'K-grind', 'Land a crooked grind.', 'The crooked grind is often called the K-grind, after Eric Koston.', f => has(f, 'crooked-grind'));
L('campbell', 'Kareem Campbell', 'Ghetto Bird', 'Land a nollie hardflip and turn a late backside 180, or put the Ghetto Bird on a slot.', 'Kareem Campbell made the nollie hardflip late 180 popular.', f => has(f, 'ghetto-bird') || air(f, a => a.stance === 'nollie' && Math.abs(a.spin) === 180 && has(f, 'hardflip')));
L('steamer', 'Elissa Steamer', 'Street gold', 'Do a line with a flip trick and a grind or slide in it.', 'Elissa Steamer won four X Games women\'s street golds between 2004 and 2008.', f => f.type === 'combo' && f.kinds.includes('grind') && f.items.some(i => [i.air, i.in, i.out].some(a => a && a.tricks.some(t => t.def.move.roll))));
L('reynolds', 'Andrew Reynolds', 'Frontside flip', 'Land a frontside flip down some stairs.', 'Andrew Reynolds is known for floating frontside flips down big stairs.', f => stairs(f, 4) && has(f, 'frontside-flip'));
L('huston', 'Nyjah Huston', 'Under pressure', 'Kickflip or heelflip into a grind or slide on a rail.', 'Nyjah Huston lands giant rail tricks in contests and won Olympic street bronze in Paris in 2024.', f => rail(f) && !!f.in && f.in.tricks.some(t => t.def.move.roll));
L('leal', 'Rayssa Leal', 'Little fairy', 'Heelflip down some stairs.', 'Rayssa Leal is called Fadinha, the little fairy. A video of her skating in a fairy costume at seven went round the world.', f => stairs(f, 3) && has(f, 'heelflip'));
L('horigome', 'Yuto Horigome', 'Nose to gold', 'Land a noseblunt slide.', 'Yuto Horigome won the first Olympic gold in skateboarding in Tokyo, and won again in Paris with a noseblunt slide.', f => has(f, 'noseblunt-slide'));
L('brown', 'Sky Brown', 'Frontside 540', 'Spin a frontside 540 above a ramp.', 'Sky Brown was the first woman to land a frontside 540 in competition. She won an Olympic medal at 13.', f => air(f, a => a.vert && a.spin <= -540));
L('trew', 'Arisa Trew', 'Seven-twenty', 'Spin two full circles above a ramp.', 'Arisa Trew was the first woman to land a 720 in competition (2023) and the first to land a 900 (2024).', f => air(f, a => a.vert && Math.abs(a.spin) >= 720));
L('hawk-ollie', 'Tony Hawk', 'Ollie 540', 'Spin 540 above a ramp with no grab.', 'Tony Hawk landed the first ollie 540 in 1989, and one more in 2021 at 52.', f => air(f, a => a.vert && Math.abs(a.spin) >= 540 && !a.grabs.length));
L('hawk-900', 'Tony Hawk', 'The 900', 'Two and a half spins above the biggest ramp. The hardest goal here.', 'On June 27, 1999 Tony Hawk landed the first documented 900, after ten misses that evening.', f => has(f, '900') && f.type === 'air' && Math.abs(f.spin) >= 900);
