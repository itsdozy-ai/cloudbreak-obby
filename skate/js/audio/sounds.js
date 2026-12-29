// Every sound effect, made from noise, grit and ringing bodies. Each recipe gives one sound as
// numbers (left only, the game places it); `v` picks a variation so that nothing repeats exactly.
import { SR, N, buf, noise, grit, filt, sweep, ring, body, shape, hit, add, gain, drive, norm, level, fade, osc, room } from './dsp.js';
import { rng, TAU } from '../core/math.js';

// How the parts of a skateboard and the park ring: [hz, loudness, seconds to die away].
const DECK = [[228, .8, .06], [415, 1, .075], [742, .8, .05], [1130, .6, .036], [1690, .5, .026], [2540, .35, .017], [3720, .2, .011]];
const TRUCK = [[1870, .4, .10], [2790, .6, .13], [3960, .5, .10], [5230, .42, .08], [6870, .3, .055], [8640, .2, .035]];
const RAIL = [[318, .5, .55], [861, .8, .75], [1392, .55, .65], [1655, 1, .8], [2648, .85, .6], [3817, .6, .45], [5120, .45, .32], [6530, .3, .22]];
const STONE = [[96, 1, .07], [170, .6, .05], [340, .35, .03]];
const PLY = [[82, .9, .16], [131, 1, .2], [197, .8, .15], [289, .6, .11], [433, .45, .07], [702, .3, .045]];
const vary = (modes, r, by = .035) => modes.map(([f, a, t]) => [f * (1 + (r() - .5) * 2 * by), a * (.7 + r() * .6), t * (.85 + r() * .3)]);
/** A knock: a very short burst of noise that has been filtered to how hard the two things are. */
const knock = (out, at, g, f, t60, seed) => add(out, shape(filt(filt(noise(t60 * 1.3 + .004, seed), 'lp', f, .8), 'hp', f * .12, .6), hit(.0004, t60)), g, at);

/** Loops: rolling, scraping, wind. All exactly as long as they say and their ends meet. */
const LOOPS = {
  // Rolling. Written as heard at 5 m/s; the game plays them faster and slower.
  concrete() {
    const L = 5, x = grit(L, 5200, 3, 5), n = noise(L, 4); filt(n, 'bp', 1050, .45, 0, true);
    const o = body(x, [[118, 2.2, .03], [236, 1.7, .025], [430, 1.5, .012], [905, 1.6, .006], [1480, 1.2, .004], [2500, .5, .002]], .05); norm(o, 1);
    add(o, norm(n, 1), .42); return sway(filt(filt(o, 'lp', 5200, .6, 0, true), 'hp', 70, .7, 0, true), .28, 17, 9);
  },
  skatelite() { // a thin hard skin over a hollow frame: a hum with a hush on top
    const L = 5, x = noise(L, 21); add(x, grit(L, 900, 22, 4), 5);
    const o = body(x, [[74, 1.7, .08], [121, 2.4, .08], [176, 1.7, .06], [263, 1.4, .04], [417, .8, .02], [690, .55, .01]], 0); norm(o, 1);
    const h = noise(L, 23); filt(h, 'bp', 2100, .5, 0, true); return sway(add(o, norm(h, 1), .16), .16, 7, 5);
  },
  wood() {
    const L = 5, x = noise(L, 31); add(x, grit(L, 700, 32, 4), 7);
    const o = body(x, [[88, 1.8, .1], [142, 2.2, .1], [215, 1.8, .08], [322, 1.3, .05], [560, 1, .022], [980, .6, .01]], 0); norm(o, 1);
    const h = noise(L, 33); filt(h, 'bp', 1500, .5, 0, true); return sway(add(o, norm(h, 1), .24), .22, 9, 6);
  },
  steel() {
    const L = 5, x = noise(L, 41); add(x, grit(L, 1500, 42, 4), 5);
    const o = body(x, [[210, 1, .3], [367, 1.1, .3], [640, 1, .22], [1120, .8, .16], [1910, .55, .1], [3300, .3, .06]], .02); norm(o, 1); return sway(o, .2, 11, 7);
  },
  brick() { // a joint every 21 cm: at 5 m/s that is 24 a second, front and back wheels together
    const L = 5, r = rng(51), x = grit(L, 4200, 52, 5), n = 120;
    for (let i = 0; i < n; i++) for (const [d, g] of [[0, 1], [.0051, .5]]) { const at = ((i / n * L + (r() - .5) * .004 + d) % L + L) % L * SR | 0; for (let j = 0; j < 40; j++) x[(at + j) % x.length] += (r() - .3) * g * 9 * (1 - j / 40) * (.6 + r() * .6); }
    return filt(body(x, [[108, 2.6, .05], [205, 2, .035], [410, 1.7, .02], [830, 1.4, .01], [1600, 1, .005]], .035), 'lp', 5200, .6, 0, true);
  },
  hiss() { const x = noise(4, 61); filt(x, 'hp', 2600, .6, 0, true); filt(x, 'lp', 8500, .6, 0, true); return sway(x, .3, 23, 11); }, // the bright top of small wheels at speed

  // Grinding and sliding.
  railGrind() { // truck metal on a hollow steel tube
    const L = 4, x = grit(L, 2600, 71, 4), n = noise(L, 72); add(x, n, .1); sway(x, .55, 31, 13);
    const o = body(x, RAIL.map(([f, a, t]) => [f, a, t * .26]), .03); norm(o, 1); const h = noise(L, 73); filt(h, 'bp', 4300, .8, 0, true); return filt(add(o, norm(sway(h, .5, 37, 14), 1), .2), 'lp', 8500, .6, 0, true);
  },
  stoneGrind() { // truck metal on a concrete edge: a deep growl and gravel
    const L = 4, x = grit(L, 3400, 81, 6), o = body(x, [[140, 1.5, .035], [310, 2, .03], [690, 1.9, .016], [1250, 1.9, .01], [2350, 1.5, .006], [3900, .9, .004]], .12); norm(o, 1);
    const n = noise(L, 82); filt(n, 'bp', 1500, .5, 0, true); return sway(add(o, norm(n, 1), .3), .5, 26, 12);
  },
  copingGrind() { // a pipe with concrete behind it: shorter ring, clicking over the tile joints
    const L = 4, x = grit(L, 2800, 91, 5); add(x, noise(L, 92), .12); sway(x, .5, 24, 15);
    const o = body(x, RAIL.map(([f, a, t]) => [f * .74, a, t * .07]), .08); norm(o, 1); return add(o, norm(body(grit(L, 2600, 93, 6), [[180, 2, .03], [520, 1.6, .015], [1200, 1, .008]], 0), 1), .45);
  },
  woodSlide() { // painted plywood over an edge: a dry, warm rasp
    const L = 4, x = noise(L, 101); add(x, grit(L, 2400, 102, 4), 3); sway(x, .35, 19, 10);
    const o = body(x, [[205, 1, .03], [412, 1.6, .025], [735, 1.8, .016], [1150, 1.4, .009], [1900, .9, .005], [3100, .55, .003]], .02); return filt(o, 'lp', 5400, .7, 0, true);
  },
  powerslide() { // four hard wheels pushed sideways: a rough tearing hiss with a groan under it
    const L = 3, x = noise(L, 111); add(x, grit(L, 3000, 112, 4), 3); sway(x, .55, 43, 21);
    const o = body(x, [[640, 1.2, .02], [1180, 1.9, .016], [1720, 1.3, .01], [2900, .9, .005]], .06); norm(o, 1);
    const g = stickSlip(L, 96); return add(o, norm(body(g, [[290, 1, .03], [610, 1, .025], [1240, .7, .02]], 0), 1), .3);
  },

  // The air and the place.
  wind() { const x = noise(6, 121); filt(x, 'bp', 420, .5, 0, true); filt(x, 'lp', 1500, .6, 0, true); return sway(x, .45, 5, 8); },
  rush() { const x = noise(5, 131); filt(x, 'bp', 1000, .6, 0, true); return sway(x, .5, 9, 9); },
  trees() { const L = 9, x = noise(L, 141); filt(x, 'hp', 1500, .5, 0, true); filt(x, 'lp', 5600, .5, 0, true); sway(x, .75, .9, 6); return sway(x, .35, 7, 8); },
  city() { // far traffic: only the low part travels this far
    const L = 9, x = noise(L, 151); filt(x, 'lp', 150, .7, 0, true); filt(x, 'hp', 45, .7, 0, true); level(x, .3); const y = noise(L, 152); filt(y, 'bp', 480, .5, 0, true); level(y, .05); return sway(add(x, y), .3, .6, 4);
  },
};
/** Slow uneven swelling, still a loop: a handful of slow waves that each fit in whole. */
function sway(x, depth, rate, seed) {
  const r = rng(seed * 97), L = x.length / SR, W = Array.from({ length: 6 }, () => [Math.max(1, Math.round(rate * L * (.35 + r() * 1.3))) / L * TAU / SR, r() * TAU]);
  for (let i = 0; i < x.length; i++) { let s = 0; for (const [w, p] of W) s += Math.sin(i * w + p); x[i] *= Math.max(0, 1 + s / 2.6 * depth); } return x;
}
/** Rubber or steel that sticks and lets go, over and over: uneven sharp teeth. */
function stickSlip(sec, f, seed = 9, bend = () => 1) { const r = rng(seed), o = buf(sec); let i = 0; while (i < o.length) { const p = SR / (f * bend(i / SR) * (.86 + r() * .28)), n = Math.min(o.length - i, p | 0), a = .6 + r() * .5; for (let j = 0; j < n; j++) o[i + j] = a * (j / p * 2 - 1); i += p | 0 || 1; } return o; }

/** One-shot sounds: name -> [how many variations, recipe(variation, random)]. */
const SHOTS = {
  pop: [4, (v, r) => { // the tail cracks on the ground, then the empty board rings
    const o = buf(.34), s = 200 + v * 9; knock(o, 0, 1.5, 9000, .016, s); add(o, shape(filt(noise(.05, s + 5), 'bp', 2700, .8), hit(.0004, .035)), 1.5); knock(o, .0012, .8, 2300, .024, s + 1); ring(o, vary(DECK, r).map(([f, a, t]) => [f, a * (f > 700 ? 1.5 : .7), t]), .0004, .5, s); ring(o, vary(TRUCK, r), .004, .08, s + 2); ring(o, [[118, .35, .05]], 0, 1); return drive(o, 1.5);
  }],
  catch: [4, (v, r) => { const o = buf(.2), s = 240 + v * 9; knock(o, 0, .7, 1500, .02, s); ring(o, vary(DECK, r).slice(0, 5), 0, .34, s); knock(o, .016 + r() * .014, .5, 1100, .022, s + 1); ring(o, vary(TRUCK, r), .012, .035, s + 2); return o; }],
  landSoft: [3, (v, r) => { const o = buf(.3), s = 270 + v * 9; wheels(o, r, s, .012, .75); ring(o, [[98, .75, .11], [61, .4, .13]], 0, .8); ring(o, vary(DECK, r), .002, .24, s); return o; }],
  landHard: [3, (v, r) => { const o = buf(.5), s = 300 + v * 9; wheels(o, r, s, .008, 1.35); ring(o, [[84, 1.1, .16], [53, .9, .2]], 0, 1); ring(o, vary(DECK, r), .001, .55, s); ring(o, vary(TRUCK, r), .003, .16, s + 1); knock(o, .05, .32, 900, .07, s + 3); return drive(o, 1.25); }],
  hollow: [2, (v, r) => { const o = buf(.5); ring(o, vary(PLY, r, .05), 0, 1, 330 + v); return o; }], // laid under landings on ramps and wood
  steelHit: [3, (v, r) => { const o = buf(1.1), s = 350 + v * 9; knock(o, 0, .9, 9000, .006, s); ring(o, vary(RAIL, r, .02), 0, .4, s); ring(o, vary(TRUCK, r), .001, .22, s + 1); ring(o, vary(DECK, r), 0, .2, s); knock(o, .021, .35, 6000, .006, s + 2); return drive(o, 1.1); }],
  stoneHit: [3, (v, r) => { const o = buf(.35), s = 380 + v * 9; knock(o, 0, 1.2, 5200, .014, s); ring(o, vary(STONE, r), 0, 1); ring(o, vary(TRUCK, r), 0, .24, s); ring(o, vary(DECK, r), .001, .3, s); add(o, shape(body(grit(.16, 2400, s, 4), [[700, 2, .015], [1700, 1.6, .008], [3300, 1, .004]], .1, false), hit(.004, .14)), .5, .01); return drive(o, 1.1); }],
  woodHit: [3, (v, r) => { const o = buf(.32), s = 410 + v * 9; knock(o, 0, .9, 3000, .012, s); ring(o, vary(DECK, r), 0, .75, s); ring(o, vary(PLY, r), 0, .25, s); return o; }],
  clatter: [5, (v, r) => { // the loose board meets the ground: two or three quick knocks, wood first, metal after
    const o = buf(.42), s = 440 + v * 9; let t = 0; for (let i = 0; i < 2 + v % 2; i++) { const g = 1 - i * .33; knock(o, t, g, 5200, .012, s + i); ring(o, vary(DECK, r, .08), t, .6 * g, s + i); ring(o, vary(TRUCK, r, .08), t + .001, .18 * g, s + i); ring(o, [[118, .5, .06]], t, g); t += .035 + r() * .07; } return drive(o, 1.1);
  }],
  joint: [4, (v, r) => { const o = buf(.09), s = 500 + v * 5; knock(o, 0, 1, 4200, .014, s); ring(o, vary([[142, .8, .035], [290, .8, .026], [620, .6, .018], [1180, .35, .01]], r, .08), 0, .6); ring(o, vary(TRUCK, r), 0, .035, s); return o; }],
  scuff: [4, (v, r) => { // the pushing foot: sole down, drag, off
    const L = .3, x = noise(L, 520 + v); add(x, grit(L, 2600, 530 + v, 4), 3); const o = body(x, [[380, 1.4, .02], [860, 1.6, .01], [1900, 1, .005], [3700, .6, .003]], .03, false); const p = .09 + r() * .03; shape(o, t => (t < p ? (t / p) ** 1.5 : Math.exp(-(t - p) * 24))); norm(o, .7); ring(o, [[105, .5, .06]], .015, .8); return o;
  }],
  step: [5, (v, r) => { const o = buf(.2), s = 560 + v * 7; ring(o, [[88 + r() * 24, .8, .06], [178, .35, .035]], 0, .9); knock(o, 0, .5, 1300, .025, s); add(o, shape(filt(noise(.08, s + 1), 'bp', 2300, .7), hit(.006, .06)), .22, .012 + r() * .01); knock(o, .055 + r() * .02, .26, 2100, .022, s + 2); return o; }],
  thud: [4, (v, r) => { // a body in cloth on the ground: soft and low, no edge
    const L = .5, o = buf(L), s = 600 + v * 7; ring(o, [[58 + r() * 12, 1.2, .17], [96 + r() * 16, .8, .11], [152, .35, .06]], .001, 1); add(o, shape(filt(noise(.16, s), 'lp', 520, .7), hit(.004, .12)), 1.5); add(o, shape(filt(noise(.3, s + 1), 'bp', 1400, .5), t => Math.min(1, t / .02) * Math.exp(-t * 17)), .3, .01); return drive(o, 1.2);
  }],
  cloth: [3, (v, r) => { const x = noise(.36, 640 + v); filt(x, 'bp', 1700 + r() * 500, .5); filt(x, 'lp', 5000, .7); const a = .05 + r() * .05; return norm(shape(x, t => Math.max(0, Math.sin(Math.min(1, t / .34) * Math.PI)) ** 1.5 * (.55 + .45 * Math.sin(t / a * TAU) ** 2)), .5); }],
  breath: [3, (v, r) => { const x = noise(.3, 660 + v), o = body(x, [[620 + r() * 80, 1.2, .02], [1450, 1, .014], [2700, .5, .008]], .05, false); return norm(shape(o, t => Math.min(1, t / .02) * Math.exp(-t * 15)), .5); }],
  hand: [3, (v, r) => { const o = buf(.26), s = 680 + v * 5; knock(o, 0, .8, 1500, .022, s); ring(o, vary(DECK, r).slice(0, 4), 0, .36, s); ring(o, vary(TRUCK, r), .02, .05, s + 1); knock(o, .06, .25, 2600, .016, s + 2); return o; }],
  whoosh: [3, (v, r) => { const x = noise(.34, 700 + v), f = 700 + r() * 250; sweep(x, 'bp', t => f + 900 * Math.sin(Math.min(1, t / .34) * Math.PI), 1.1); return norm(shape(x, t => Math.sin(Math.min(1, t / .34) * Math.PI) ** 2), .5); }],
  squeak: [4, (v, r) => { // bushings and rubber under a hard carve
    const L = .34, f = 620 + r() * 260, up = r() < .5 ? 1 : -1, x = stickSlip(L, f, 720 + v, t => 1 + up * t * .55 + .03 * Math.sin(t * 60)); const o = body(x, [[f * 1.02, 1, .02], [f * 2.05, .8, .014], [3300, .3, .008]], 0, false); add(o, norm(filt(noise(L, 730 + v), 'bp', 2600, 1), 1), .35 * .4); return norm(shape(filt(o, 'lp', 5200, .7), t => Math.min(1, t / .03) * Math.exp(-t * 9)), .5);
  }],
  bird: [6, (v, r) => { // a few short notes from far away, each a bending whistle
    const o = buf(1.5); let t = .02; const base = 2500 + r() * 1700, n = 2 + r() * 5 | 0, same = r() < .5; let from = base, to = base * (1.2 + r() * .3); for (let i = 0; i < n; i++) { const d = .05 + r() * .13; if (!same) { from = base * (.85 + r() * .5); to = base * (.85 + r() * .5); } const a = from, b = to; add(o, shape(osc(d, x => a + (b - a) * (x / d) + 90 * Math.sin(x * 170)), x => Math.sin(Math.min(1, x / d) * Math.PI) ** 1.4), .5 + r() * .4, t); t += d + .03 + r() * .1; if (t > 1.25) break; } return filt(o, 'lp', 5200, .6);
  }],
  // The interface: things from a skater's bag, not beeps.
  tick: [3, (v, r) => { const o = buf(.06); knock(o, 0, .6, 4200, .007, 800 + v); ring(o, vary([[980, .5, .018], [1840, .3, .012]], r), 0, .6); return o; }], // a wheel nut
  slap: [2, (v) => { const o = buf(.22); knock(o, 0, 1, 2600, .035, 820 + v); ring(o, [[190, .7, .05], [330, .4, .03]], 0, .8); add(o, shape(filt(noise(.12, 830 + v), 'hp', 3000, .6), hit(.001, .06)), .3); return o; }], // a sticker pressed on
  spray: [2, (v) => { const x = noise(.42, 840 + v); filt(x, 'bp', 5200, .6); filt(x, 'hp', 2200, .7); const o = shape(x, t => Math.min(1, t / .012) * (t < .2 ? 1 : Math.exp(-(t - .2) * 26))); norm(o, .6); knock(o, 0, .3, 3200, .008, 850); return o; }],
  shake: [2, (v, r) => { const o = buf(.5); for (let i = 0; i < 5; i++) { const t = .02 + i * .085 + r() * .012; ring(o, vary([[2350, 1, .045], [3890, .8, .05], [5600, .5, .03], [760, .4, .02]], r, .05), t, .45 + (i % 2) * .2, 860 + i); knock(o, t, .3, 6500, .006, 870 + i); } return o; }], // the ball in a spray can
  peel: [2, (v) => { const x = grit(.24, 5200, 880 + v, 2); filt(x, 'bp', 3200, .6); return norm(shape(x, t => Math.min(1, t / .02) * (1 - t / .24) * (.6 + t * 3)), .5); }],
  bell: [1, () => { const o = buf(2.2); for (const [f, t, g] of [[587.3, 0, 1], [880, .09, .9], [1174.7, .18, .9]]) ring(o, [[f, 1, 1.6], [f * 2.76, .4, .7], [f * 5.4, .2, .3], [f * 8.9, .08, .12]], t, g * .32); return o; }], // struck steel for a finished challenge
  swell: [1, () => { const o = buf(1.6), x = noise(1.6, 900); sweep(x, 'bp', t => 300 * 2 ** (t * 2.8), 1.3); add(o, norm(shape(x, t => (Math.min(1, t / 1.1) ** 2.2) * (t > 1.1 ? Math.exp(-(t - 1.1) * 9) : 1)), .5)); ring(o, [[110, 1, .5], [55, 1, .7], [220, .4, .3]], 1.1, .8); return drive(o, 1.2); }], // special is ready
  stop: [1, () => { const o = shape(osc(.55, t => 260 * Math.max(.04, 1 - t * 1.9) ** 1.3, 'saw'), t => Math.min(1, t / .01) * Math.max(0, 1 - t / .55)); add(o, shape(noise(.55, 910), t => .25 * Math.max(0, 1 - t / .4))); return norm(filt(o, 'lp', 1400, .8), .5); }], // the combo is gone: a record slowed by hand
};
/** Four wheels, never quite together. */
function wheels(o, r, s, apart, g) { for (let i = 0; i < 4; i++) { const t = r() * apart * (i > 1 ? 1.8 : 1); knock(o, t, .5 * g, 3400, .013, s + 20 + i); ring(o, vary([[172, .6, .05], [365, .5, .03], [860, .25, .014]], r, .1), t, .5 * g); } }

export const LOOP_NAMES = Object.keys(LOOPS);
export const SHOT_LIST = Object.entries(SHOTS).flatMap(([n, [k]]) => Array.from({ length: k }, (_, v) => [n, v]));
export const SHOT_COUNT = Object.fromEntries(Object.entries(SHOTS).map(([n, [k]]) => [n, k]));
/** Makes one effect: loops by name, one-shots by name and variation. */
export function makeSound(name, v = 0) {
  if (LOOPS[name]) { const x = LOOPS[name](); return [level(x, .16)]; }
  if (name === 'outside') return room(.5, [[.011, .5, -1], [.019, .42, 1], [.031, .3, -.6], [.047, .26, .8], [.071, .16, -.9], [.113, .1, .5]], .42, .035, 3800);
  const x = SHOTS[name][1](v, rng(v * 131 + name.length * 17 + name.charCodeAt(0))); return [fade(norm(x, .92), .0002, .02)];
}
