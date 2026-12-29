// Makes js/rules/skaters.js from research/skaters.json, with a few lines put into plainer words or left out.
// Run: node tools/rules-skaters.mjs
import { readFileSync, writeFileSync } from 'node:fs';
const root = new URL('../', import.meta.url), J = JSON.parse(readFileSync(new URL('research/skaters.json', root)));
const plain = s => s == null ? s : String(s).replace(/[\u2018\u2019]/g, "'").replace(/[\u201c\u201d]/g, '"').replace(/\u2013|\u2014/g, '-').replace(/\u00a0/g, ' ').trim();
/** "Text. [https://a; https://b]" -> {text, sources} */
const split = s => { const m = /^(.*?)\s*\[(https?:[^\]]+)\]\s*$/s.exec(s); return m ? { text: plain(m[1]), sources: m[2].split(/;\s*/) } : { text: plain(s), sources: [] }; };

const LINE = [ // timeline: [year, a word in it, new text or null to leave it out]
  [1977, 'Bahne', 'At about nine he gets his first board, a blue one from his big brother Steve.'],
  [1994, '900', 'He starts to work on the 900 seriously. It takes him five more years.'],
  [2022, 'femur', 'He breaks his leg skating and has to learn everything again step by step.'],
  [2023, 'bluntslide', 'A year after breaking his leg he is back on the board and films a bluntslide.'],
  [2021, 'NBC', null], [2025, 'lobbying', 'He asks for vert skating to be shown at the Los Angeles 2028 Olympics.'],
  [2026, 'filming', 'At 58 he is still skating and filming.'],
];
const timeline = J.hawk.timeline.map(e => {
  const f = LINE.find(l => l[0] === e.year && e.what.includes(l[1]));
  return f && f[2] === null ? null : { year: e.year, what: f ? f[2] : plain(e.what), source: e.source };
}).filter(Boolean).sort((a, b) => a.year - b.year);

const SKATER = {
  'Leo Baker': { known_for: 'A stylish, technical street skater with very clean flip tricks.' },
  'Mike McGill': { known_for: 'A Bones Brigade skater who surprised everybody with an upside-down 540.' },
  'Rob Dyrdek': { known_for: 'A street pro who started a pro league for street skating.' },
};
/** Skaters whose best-known trick is a goal in the game. */
const GOAL = { 'Alan Gelfand': 'gelfand', 'Tony Alva': 'alva', 'Rodney Mullen': 'mullen', 'Steve Caballero': 'caballero', 'Mike McGill': 'mcgill', 'Christian Hosoi': 'hosoi', 'Neil Blender': 'blender', 'Mark Gonzales': 'gonzales', 'Natas Kaupas': 'kaupas', 'Ray Barbee': 'barbee', 'Eric Koston': 'koston', 'Kareem Campbell': 'campbell', 'Elissa Steamer': 'steamer', 'Andrew Reynolds': 'reynolds', 'Nyjah Huston': 'huston', 'Rayssa Leal': 'leal', 'Yuto Horigome': 'horigome', 'Sky Brown': 'brown', 'Arisa Trew': 'trew' };
const names = new Set();
const skaters = J.skaters.map(k => {
  if (names.has(k.name)) throw new Error('twice: ' + k.name); names.add(k.name);
  const f = SKATER[k.name] || {}, year = k.born ? +String(k.born).slice(0, 4) : null;
  if (year && !(year > 1930 && year < 2020)) throw new Error('born? ' + k.name);
  if (!k.source) throw new Error('no source: ' + k.name);
  return { name: plain(k.name), born: year, country: plain(k.country), stance: k.stance || null, era: k.era, knownFor: plain(f.known_for || k.known_for), signature: k.signature.map(plain), first: plain(k.first), source: k.source, goal: GOAL[k.name] ? 'legend-' + GOAL[k.name] : null };
});
for (const n in { ...GOAL, ...SKATER }) if (!names.has(n)) throw new Error('unknown skater ' + n);

const T = J.hawk.the900;
const hawk = {
  name: 'Tony Hawk', born: 1968, country: 'USA', stance: 'goofy', goals: ['legend-hawk-ollie', 'legend-hawk-900'],
  timeline,
  tricks: J.hawk.tricks.map(t => ({ name: plain(t.name), year: t.year, what: plain(t.what), source: t.source, invented: !!t.invented })),
  style: J.hawk.style.map(split),
  the900: { how: plain(T.how), facts: T.facts.map(split) },
};
const rows = a => '[\n' + a.map(x => '    ' + JSON.stringify(x)).join(',\n') + ',\n  ]';
const text = v => Array.isArray(v) ? rows(v) : '{\n' + Object.entries(v).map(([k, x]) => `  ${JSON.stringify(k)}: ${Array.isArray(x) && typeof x[0] === 'object' ? rows(x) : JSON.stringify(x)}`).join(',\n') + ',\n}';
writeFileSync(new URL('js/rules/skaters.js', root), `// Made by tools/rules-skaters.mjs from research/skaters.json. Do not edit by hand.
// Facts about real skaters, with where each one was found. They have nothing to do with this game and do not endorse it.
export const NOTE = 'A tribute with facts from public sources. None of these skaters is part of this game or endorses it.';
export const HAWK = ${text(hawk)};
export const SKATERS = ${text(skaters)};
`);
console.log(timeline.length, 'years,', hawk.tricks.length, 'Hawk tricks,', skaters.length, 'skaters');
