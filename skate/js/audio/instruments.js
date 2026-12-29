// The band. Every instrument is worked out from its physics or its circuit: plucked strings, tines,
// drum skins, valve amps. One call makes one note, which music.js then plays as often as it is needed.
// Notes are midi numbers (60 = middle C). A chord is made as one sound: strummed, spread left to
// right and, for the loud guitar, distorted together, as a real amp does. It also keeps phones cool.
import { SR, N, buf, hz, noise, grit, filt, sweep, ring, shape, hit, add, gain, drive, norm, fade, osc, string, half, room } from './dsp.js';
import { rng, TAU } from '../core/math.js';

const two = f => [f(0), f(1)];
/** Spreads the notes of a chord across the stereo picture. one(note, i, seed) makes a note. */
function spread(notes, sec, one, { strum = 0, wide = .5 } = {}) {
  const L = buf(sec), R = buf(sec), n = notes.length;
  notes.forEach((m, i) => { const x = one(m, i), p = n > 1 ? (i / (n - 1) - .5) * wide : 0, a = (p + .5) * Math.PI / 2; add(L, x, Math.cos(a) * 1.3 / Math.sqrt(n), i * strum); add(R, x, Math.sin(a) * 1.3 / Math.sqrt(n), i * strum); });
  return [L, R];
}
const both = (ch, f) => ch.map(f);

/** An electric piano: a struck steel tine beside a pickup. Harder is brighter and barks. */
function rhodes(sec, m, vel, seed) {
  const f = hz(m), o = buf(sec), t60 = 5.2 * 2 ** (-(m - 48) / 22), r = rng(seed * 31 + m), bark = (.55 + vel * 1.1) * Math.min(1.2, 330 / f + .35), det = 1 + (r() - .5) * .0012;
  for (let i = 0; i < o.length; i++) {
    const t = i / SR, w = TAU * f * det * t, e = Math.exp(-6.91 * t / t60), b = Math.exp(-t * 3.2);
    const tine = Math.sin(w * 6.98 + 1) * Math.exp(-t * 17) * .10 * vel + Math.sin(w * 2.003) * .05 * b;
    o[i] = (Math.sin(w + Math.sin(w) * bark * (.32 + .68 * b)) + tine) * e * Math.min(1, t / .003);
  }
  knockOn(o, 260, .1 * vel, seed); return drive(o, 1.15, .22);
}
const knockOn = (o, f, g, s) => add(o, shape(filt(noise(.03, s + 3), 'lp', f * 4, .8), hit(.001, .02)), g);
/** Amp and speaker for the loud guitar. x comes in at twice the rate, so the distortion stays clean at the top. */
function amp(x, dirt, bright = 0) {
  const s2 = SR * 2; filt(x, 'hp', 115, .7, 0, false, s2); filt(x, 'peak', 850, .7, 4, false, s2); drive(x, dirt, .12); filt(x, 'hp', 60, .7, 0, false, s2); filt(x, 'lp', 7000, .6, 0, false, s2); drive(x, 2.6, -.08);
  const y = half(x); filt(y, 'hp', 88, .75); filt(y, 'peak', 130, .9, 5); filt(y, 'peak', 430, .9, -4.5); filt(y, 'peak', 2500, 1, 3.5 + bright); filt(y, 'lp', 5000, .8); filt(y, 'lp', 5600, .9); return y;
}
/** Drum skins ring at these ratios. */
const SKIN = [[1, 1, 1], [1.594, .55, .7], [2.136, .35, .5], [2.296, .3, .5], [2.653, .2, .4], [2.918, .18, .35], [3.5, .12, .3]];
const skin = f => SKIN.map(([k, a, t]) => [f * k, a, t]);
/** Cymbal metal: a crowd of unrelated partials plus shimmer. */
function metal(sec, { lo, hi, n, t60, seed, shimmer = .5 }) {
  const o = buf(sec), r = rng(seed), m = Array.from({ length: n }, () => { const f = lo * (hi / lo) ** (r() ** .8); return [f, (.3 + r() * .7) * (f < 900 ? .5 : 1), t60 * (.45 + .75 * r()) * (3500 / (f + 2200)) ** .35]; });
  ring(o, m, 0, 1 / Math.sqrt(n), seed, TAU); const h = noise(sec, seed + 1); filt(h, 'hp', lo * 1.6, .6); filt(h, 'peak', hi * .75, .8, 5); shape(h, hit(.0008, t60 * .62)); return add(o, h, shimmer * .35);
}

/** name -> {step: a new sample every so many half steps (0: exact), rel: seconds to fade when let go, make(note, variant) -> [left, right?]} */
export const INST = {
  // ---- drums: the "note" is the variation
  kickDust: { drum: 1, make: () => { const o = osc(.42, t => 50 + 92 * Math.exp(-t * 38)); shape(o, t => Math.min(1, t / .001) * Math.exp(-t * 11)); knockOn(o, 900, .5, 2); add(o, shape(filt(noise(.05, 3), 'bp', 1800, .8), hit(.0005, .025)), .5); drive(o, 2.2, .1); return [filt(filt(o, 'lp', 5200, .7), 'peak', 95, 1, 2.5)]; } },
  kickSoft: { drum: 1, make: () => { const o = osc(.36, t => 47 + 60 * Math.exp(-t * 34)); shape(o, t => Math.min(1, t / .002) * Math.exp(-t * 13)); knockOn(o, 420, .35, 5); return [filt(drive(o, 1.5), 'lp', 2600, .7)]; } },
  kickPunk: { drum: 1, make: () => { const o = osc(.3, t => 58 + 110 * Math.exp(-t * 55)); shape(o, t => Math.min(1, t / .0008) * Math.exp(-t * 17)); add(o, shape(filt(noise(.03, 8), 'bp', 3600, .9), hit(.0003, .014)), 1.3); add(o, shape(filt(noise(.12, 9), 'bp', 240, .7), hit(.001, .07)), .5); drive(o, 1.8); return [filt(filt(o, 'peak', 380, 1, -6), 'peak', 3800, 1, 4)]; } },
  kick808: { drum: 1, make: () => { const o = osc(.3, t => 48 + 160 * Math.exp(-t * 60)); shape(o, t => Math.min(1, t / .001) * Math.exp(-t * 18)); knockOn(o, 2200, .6, 11); return [drive(o, 2)]; } },
  snareDust: { drum: 3, make: v => { const o = buf(.4); ring(o, skin(186 + v * 3).map(([f, a, t]) => [f, a, t * .16]), 0, .8, v + 1); const n = noise(.4, 20 + v); filt(n, 'hp', 1100, .6); filt(n, 'peak', 3400, .8, 5); shape(n, t => Math.min(1, t / .0008) * (.75 * Math.exp(-t * 26) + .25 * Math.exp(-t * 11))); add(o, n, .95); add(o, shape(filt(noise(.05, 24 + v), 'bp', 900, .8), hit(.0004, .04)), 1); drive(o, 1.9, .08); return [filt(filt(o, 'lp', 8800, .7), 'hp', 130, .7)]; } },
  snarePunk: { drum: 3, make: v => two(ch => { const o = buf(.5); ring(o, skin(212 + v * 2).map(([f, a, t]) => [f, a, t * .2]), 0, .9, v + 1); const n = noise(.5, 30 + v + ch * 50); filt(n, 'hp', 1500, .6); filt(n, 'peak', 5200, .8, 4); shape(n, t => Math.min(1, t / .0006) * (.7 * Math.exp(-t * 22) + .3 * Math.exp(-t * 8))); add(o, n, 1.05); add(o, shape(filt(noise(.04, 34 + v), 'bp', 1900, .7), hit(.0003, .025)), 1.3); return filt(filt(drive(o, 1.7), 'hp', 150, .7), 'lp', 9500, .7); }) },
  snareFunk: { drum: 4, make: v => { const o = buf(.32); ring(o, skin(238 + v * 2).map(([f, a, t]) => [f, a, t * .13]), 0, .9, v + 1); const n = noise(.32, 40 + v); filt(n, 'hp', 1900, .7); filt(n, 'peak', 4600, 1, 4); shape(n, t => Math.min(1, t / .0006) * Math.exp(-t * 27)); add(o, n, .85); add(o, shape(filt(noise(.03, 44 + v), 'bp', 2400, .8), hit(.0003, .02)), 1); return [filt(filt(drive(o, 1.5), 'hp', 170, .7), 'lp', 10500, .7)]; } },
  brush: { drum: 3, make: v => { const o = noise(.26, 50 + v); filt(o, 'bp', 3000, .5); shape(o, t => Math.min(1, t / .006) * Math.exp(-t * 19)); ring(o, [[205, .25, .06], [330, .12, .04]], 0, 1); return [filt(o, 'lp', 7000, .7)]; } },
  rim: { drum: 2, make: v => { const o = buf(.14); ring(o, [[430 + v * 9, .6, .035], [1640, 1, .03], [2480, .55, .022], [3900, .25, .012]], 0, 1); add(o, shape(noise(.01, 55 + v), hit(.0003, .005)), .4); return [drive(o, 1.3)]; } },
  clap: { drum: 2, make: v => two(ch => { const o = buf(.42), n = noise(.42, 60 + v + ch * 9); filt(n, 'bp', 1500, .75); filt(n, 'hp', 700, .7); const at = [0, .009 + ch * .001, .019 - ch * .002, .029]; for (let i = 0; i < n.length; i++) { const t = i / SR; let e = 0; for (const a of at) if (t >= a) e = Math.max(e, Math.exp(-(t - a) * 170)); o[i] = n[i] * (e + (t > .029 ? .42 * Math.exp(-(t - .029) * 17) : 0)); } return drive(o, 3); }) },
  hat: { drum: 5, make: v => [fade(metal(.12, { lo: 3600, hi: 13500, n: 42, t60: .055 + v % 3 * .008, seed: 70 + v * 3, shimmer: .9 }), 0, .02)] },
  hatOpen: { drum: 2, make: v => [fade(metal(.6, { lo: 3300, hi: 13000, n: 46, t60: .5, seed: 88 + v, shimmer: .9 }), 0, .1)] },
  shaker: { drum: 3, make: v => { const x = grit(.13, 9000, 94 + v, 2); filt(x, 'bp', 6200, .8); return [shape(x, t => Math.min(1, t / .03) ** 1.5 * Math.exp(-Math.max(0, t - .03) * 45))]; } },
  ride: { drum: 2, make: v => { const o = metal(1.6, { lo: 420, hi: 11500, n: 64, t60: 1.5, seed: 100 + v, shimmer: .5 }); ring(o, [[3150, .3, .06], [5200, .2, .04]], 0, 1); return [fade(o, 0, .3)]; } },
  crash: { drum: 2, make: v => two(ch => { const o = metal(2.4, { lo: 380, hi: 12500, n: 74, t60: 2.1, seed: 110 + v * 7 + ch, shimmer: 1.1 }); return fade(o, .002, .5); }) },
  tom: { step: 1, rel: .1, make: m => { const f = hz(m), o = buf(.65); ring(o, skin(f).map(([g, a, t]) => [g, a * .8, t * .5]), 0, 1); add(o, shape(osc(.65, t => f * (1 + .35 * Math.exp(-t * 30))), t => Math.exp(-t * 9)), .8); add(o, shape(filt(noise(.05, m), 'bp', 2200, .7), hit(.0004, .03)), .7); return [drive(o, 1.4)]; } },
  scratch: { drum: 4, make: v => { // a record moved by hand: a voice-like tone and noise, pulled up and down in pitch
    const L = [.17, .13, .24, .11][v], bend = [t => Math.sin(Math.PI * t), t => t, t => Math.abs(Math.sin(2 * Math.PI * t)), t => 1 - t][v], o = osc(L, t => 90 + 640 * bend(t / L), 'saw'), n = noise(L, 120 + v); add(o, n, .6); sweep(o, 'bp', t => 350 + 2600 * bend(t / L), 1.1); shape(o, t => Math.min(1, t / .006) * Math.min(1, (L - t) / .012) * (.25 + bend(t / L))); return [filt(drive(o, 2.4), 'hp', 260, .7)];
  } },
  crackle: { drum: 1, make: () => two(ch => { const L = 6, o = grit(L, 26, 130 + ch, 6); add(o, grit(L, 260, 133 + ch, 3), .05); filt(o, 'bp', 3000, .5, 0, true); norm(o, .8); const h = noise(L, 135 + ch); filt(h, 'lp', 6000, .5, 0, true); filt(h, 'hp', 300, .5, 0, true); return add(o, h, .012); }) },

  // ---- low end
  upright: { step: 3, rel: .09, make: m => { const o = string(1.6, hz(m), { bright: .24, t60: 1.8, pick: .3, seed: m, soft: 3 }); norm(o, .8); add(o, shape(osc(1.6, () => hz(m)), t => Math.min(1, t / .02) * Math.exp(-t * 2.6)), .25); knockOn(o, 330, .35, m); filt(o, 'peak', 420, .7, 5); return [filt(filt(drive(o, 2.4, .25), 'hp', 45, .7), 'lp', 1900, .7)]; } },
  sub: { step: 4, rel: .05, make: m => { const f = hz(m), o = osc(2.6, t => f * (1 + 1.1 * Math.exp(-t * 70))); shape(o, t => Math.min(1, t / .002) * Math.exp(-t * 1.05)); drive(o, 2.1, .1); const h = Float32Array.from(o); drive(h, 3); filt(h, 'hp', 160, .7); filt(h, 'lp', 900, .7); return [add(o, h, .55)]; } },
  slap: { step: 3, rel: .035, make: m => { const o = string(1.1, hz(m), { bright: .9, t60: 1.5, pick: .1, seed: m }); norm(o, .8); add(o, shape(osc(1.1, () => hz(m)), t => Math.exp(-t * 3.4)), .5); add(o, shape(filt(noise(.03, m + 9), 'bp', 2700, .8), hit(.0004, .012)), .9); filt(o, 'peak', 700, .8, -6); filt(o, 'peak', 2600, .9, 4); return [filt(drive(o, 1.6), 'lp', 5200, .7)]; } },
  pickBass: { step: 3, rel: .03, make: m => { const o = string(1.3, hz(m), { bright: .75, t60: 2, pick: .13, seed: m }); norm(o, 1); filt(o, 'peak', 160, .8, 4); drive(o, 3.2, .15); filt(o, 'hp', 38, .7); return [filt(filt(o, 'peak', 1400, .8, 3), 'lp', 3300, .8)]; } },

  // ---- keys, plucks and leads
  rhodes: { rel: .22, step: 3, make: m => { if (Array.isArray(m)) { const ch = spread(m, 3.4, (n, i) => rhodes(3.4, n, .62, i + 1), { strum: .006, wide: 1 }); both(ch, (x, k) => { shape(x, t => 1 + (k ? -1 : 1) * .28 * Math.sin(TAU * 4.6 * t)); return filt(x, 'lp', 4200, .6); }); return ch; } return [filt(rhodes(2.6, m, .8, 1), 'lp', 5200, .6)]; } },
  dusty: { rel: .2, step: 3, make: m => { // an old sampler's piano: dull and a little sour
    const one = n => { const o = buf(3), f = hz(n); for (let k = 1; k < 9; k++) ring(o, [[f * k * Math.sqrt(1 + .0004 * k * k), .8 / k ** 1.5, 6 / k ** .6 * 2 ** (-(n - 50) / 24)], [f * k * 1.0016, .4 / k ** 1.6, 2.2 / k ** .5]], 0, 1, n); shape(o, t => Math.min(1, t / .003)); knockOn(o, 380, .18, n); return o; };
    const ch = Array.isArray(m) ? spread(m, 3, one, { strum: .009, wide: .55 }) : [one(m)]; return both(ch, x => filt(filt(drive(x, 1.1), 'lp', 2100, .8), 'hp', 130, .7)); } },
  vibes: { rel: .3, step: 3, make: m => { const o = buf(2.4), f = hz(m); ring(o, [[f, 1, 3], [f * 3.98, .22, .7], [f * 9.9, .07, .12]], 0, .8); knockOn(o, 520, .14, m); return [shape(o, t => 1 - .28 * (.5 - .5 * Math.cos(TAU * 5.1 * t)))]; } },
  bellPluck: { rel: .3, step: 3, make: m => two(ch => { const f = hz(m) * (ch ? 1.0014 : .9986), o = buf(1.9); for (let i = 0; i < o.length; i++) { const t = i / SR, w = TAU * f * t; o[i] = Math.sin(w + 1.7 * Math.exp(-t * 11) * Math.sin(w * 3.5)) * Math.exp(-t * 3.4) * Math.min(1, t / .002); } return o; }) },
  nylon: { rel: .12, step: 3, make: m => { const one = (n, i) => norm(string(1.9, hz(n), { bright: .42, t60: 2.3, pick: .27, seed: n * 3 + (i || 0), soft: 1 }), .7), ch = Array.isArray(m) ? spread(m, 1.9, one, { strum: .014, wide: .5 }) : [one(m)]; return both(ch, x => filt(filt(x, 'peak', 210, 1, 3), 'lp', 3600, .7)); } },
  clean: { rel: .05, step: 3, make: m => { // a single-coil guitar straight into the desk
    const one = (n, i) => { const o = norm(string(1.6, hz(n), { bright: .88, t60: 2.2, pick: .14, seed: n * 5 + (i || 0) }), .7); return filt(filt(o, 'hp', 160, .7), 'peak', 3200, 1, 4); }, ch = Array.isArray(m) ? spread(m, 1.6, one, { strum: .006, wide: .3 }) : [one(m)]; return both(ch, x => filt(drive(x, 1.25), 'lp', 6500, .7)); } },
  chuck: { drum: 3, make: v => { const o = buf(.07), r = rng(140 + v); for (const n of [64, 67, 71, 76]) add(o, string(.07, hz(n) * (1 + r() * .02), { bright: .8, t60: .06, seed: n + v }), .4); filt(o, 'bp', 1900 + v * 260, .7); return [norm(drive(o, 1.6), .7)]; } },
  clav: { rel: .025, step: 3, make: m => { const o = string(.9, hz(m), { bright: .95, t60: .9, pick: .08, seed: m }); norm(o, .8); filt(o, 'hp', 260, .8); sweep(o, 'lp', t => 900 + 4200 * Math.exp(-t * 13), 2.4); return [drive(o, 1.7, .1)]; } },
  brass: { rel: .06, step: 0, make: m => { // four players, a little apart in time and tune
    const L = 1.1, r = rng(m[0] * 7), ch = spread(m, L, n => { const o = buf(L); for (let k = 0; k < 2; k++) { const d = 1 + (r() - .5) * .007, late = r() * .012; add(o, osc(L - late, t => hz(n) * d * (1 - .035 * Math.exp(-t * 45)) * (1 + .0025 * Math.sin(t * 34)), 'saw', r()), .5, late); } return sweep(o, 'lp', t => 500 + 3600 * Math.min(1, t / .035) * (.55 + .45 * Math.exp(-t * 7)), 1.1); }, { wide: 1 });
    return both(ch, x => filt(shape(drive(x, 1.5), t => Math.min(1, t / .014)), 'peak', 1300, .9, 3)); } },
  strings: { rel: .5, step: 0, make: m => { const L = 4.2, r = rng(m[0] * 11), ch = two(() => { const o = buf(L); for (const n of m) for (let k = 0; k < 3; k++) { const d = 1 + (r() - .5) * .011, p = r() * 6; add(o, osc(L, t => hz(n) * d * (1 + .003 * Math.sin(t * 31 + p)), 'saw', r()), .2); } return o; }); return both(ch, x => shape(filt(filt(x, 'lp', 2300, .6), 'hp', 230, .6), t => Math.min(1, t / .35) ** 1.3)); } },
  pad: { rel: .7, step: 0, make: m => { const L = 4.6, r = rng(m[0] * 13), ch = two(() => { const o = buf(L); for (const n of m) for (let k = 0; k < 2; k++) { const d = 1 + (r() - .5) * .012; add(o, osc(L, () => hz(n) * d, 'saw', r()), .22); } return o; }); return both(ch, x => shape(sweep(x, 'lp', t => 480 + 620 * Math.sin(Math.min(1, t / L) * Math.PI), .9), t => Math.min(1, t / .25))); } },
  ooh: { rel: .16, step: 2, make: m => { // a soft voice-like lead: a buzz through the shapes a throat makes. No words, nobody's voice.
    const L = 2.6, src = two(ch => { const o = osc(L, t => hz(m) * (ch ? 1.002 : .998) * (1 - .025 * Math.exp(-t * 20)) * (1 + .006 * Math.min(1, Math.max(0, t - .18) * 4) * Math.sin(TAU * 5.4 * t + ch)), 'saw'); filt(o, 'lp', 2400, .6); const y = buf(L), air = noise(L, m + ch); add(o, air, .05); for (const [f, q, g] of [[390, 5, 1], [880, 7, .55], [2500, 8, .12]]) add(y, filt(Float32Array.from(o), 'bp', f, q), g); add(y, filt(osc(L, () => hz(m)), 'lp', 1500, .7), .06); return shape(y, t => Math.min(1, t / .05)); }); return src; } },
  horn: { rel: .1, step: 2, make: m => { // a muted trumpet, close and quiet
    const L = 2.4, f = hz(m), o = osc(L, t => f * (1 - .03 * Math.exp(-t * 28)) * (1 + .005 * Math.min(1, Math.max(0, t - .25) * 3) * Math.sin(TAU * 5.2 * t)), 'saw'), y = buf(L); add(o, noise(L, m), .035); filt(o, 'lp', 3400, .7); add(y, o, .2); add(y, filt(Float32Array.from(o), 'bp', 1150, 2.2), 1); add(y, filt(Float32Array.from(o), 'bp', 2100, 3), .35); return [shape(filt(y, 'hp', 220, .7), t => Math.min(1, t / .028) * (.78 + .22 * Math.exp(-t * 6)))]; } },
  twang: { rel: .06, step: 2, make: m => { const o = norm(string(1.5, hz(m), { bright: .93, t60: 2.2, pick: .11, seed: m }), .7); filt(o, 'peak', 2600, .9, 5); shape(o, t => 1 - .3 * (.5 - .5 * Math.cos(TAU * 7.2 * t))); return [filt(drive(o, 1.7, .1), 'lp', 5600, .7)]; } },
  tremolo: { rel: .05, step: 2, make: m => { // picked over and over, very fast: 1.6 s of it
    const L = 1.7, o = buf(L), r = rng(m), T = .0985 / 1; for (let i = 0; i * T < L - .1; i++) add(o, norm(string(.22, hz(m), { bright: .88 + r() * .08, t60: .9, pick: .1 + r() * .05, seed: m * 9 + i }), .7), .75 + (i % 2) * .15, i * T + r() * .003); filt(o, 'peak', 2600, .9, 4); return [filt(drive(o, 1.5, .1), 'lp', 5600, .7)]; } },

  // ---- the loud guitars, played twice, one on each side
  power: { rel: .03, step: 0, make: m => two(ch => { const L = 1.7, s2 = SR * 2, x = new Float32Array(Math.round(L * s2)), r = rng(m[0] * 3 + ch); m.forEach((n, i) => { const y = string(L, hz(n) * (1 + (r() - .5) * .004), { bright: .8, t60: 5, pick: .12 + r() * .06, seed: n * 7 + ch * 100, sr: s2 }), s = Math.round(i * .004 * s2); for (let j = 0; j + s < x.length; j++) x[j + s] += y[j] * .55; }); return amp(x, 15, ch ? 1 : -.5); }) },
  mute: { rel: .03, step: 0, make: m => two(ch => { const L = .3, s2 = SR * 2, x = new Float32Array(Math.round(L * s2)), r = rng(m[0] * 5 + ch); m.forEach((n, i) => { const y = string(L, hz(n) * (1 + (r() - .5) * .004), { bright: .45, t60: .24, pick: .1, seed: n * 5 + ch * 90, sr: s2, soft: 2 }); for (let j = 0; j < x.length; j++) x[j] += y[j] * .9; }); return filt(shape(amp(x, 13), t => Math.exp(-t * 9)), 'peak', 130, 1, 4); }) },
  leadGtr: { rel: .04, step: 2, make: m => { const L = 1.8, s2 = SR * 2, x = new Float32Array(Math.round(L * s2)); for (const n of [m, m - 12]) { const y = string(L, hz(n), { bright: .85, t60: 6, pick: .16, seed: n * 3, sr: s2 }); for (let j = 0; j < x.length; j++) x[j] += y[j] * .6; } return [amp(x, 18, 1)]; } },
};
/** Loudness of one note against the others, before the song's own mix. */
export const peakTo = { crackle: .5 };

/** The rooms the band plays in. */
export const ROOMS = {
  small: () => room(.8, [[.013, .3, -1], [.021, .25, 1], [.034, .2, -.5], [.049, .14, .6]], .7, .16, 4200, 201),
  plate: () => room(1.9, [], 1.9, .17, 5200, 203),
  spring: () => { const ch = room(1.7, [[.033, .5, -.5], [.071, .4, .5], [.109, .3, -.4], [.149, .22, .4]], 1.6, .12, 3600, 205); return ch.map(x => { // springs let the low notes through first: a chirp
    for (let k = 0; k < 24; k++) { let x1 = 0, y1 = 0; for (let i = 0; i < x.length; i++) { const v = x[i], y = -.62 * v + x1 + .62 * y1; x1 = v; y1 = y; x[i] = y; } } return x; }); },
};
/** Makes one note, ready to play: the arrays for left and right (or one for both). */
export function makeNote(name, note) {
  if (name === 'room') return ROOMS[note]();
  const ch = INST[name].make(note); let m = 0; for (const x of ch) for (let i = 0; i < x.length; i++) m = Math.max(m, Math.abs(x[i]));
  for (const x of ch) { gain(x, .9 / (m || 1)); if (name !== 'crackle') fade(x, .0003, .03); } return ch;
}
/** Which sample to use for a note, and how fast to play it. */
export function sampleFor(name, note) {
  const I = INST[name]; if (Array.isArray(note)) return { key: name + ':' + note.join('.'), note, rate: 1 };
  if (I.drum) { const v = ((note | 0) % I.drum + I.drum) % I.drum; return { key: name + ':' + v, note: v, rate: 1 }; }
  if (!I.step) return { key: name + ':' + note, note: [note], rate: 1 };
  const base = Math.round(note / I.step) * I.step; return { key: name + ':' + base, note: base, rate: 2 ** ((note - base) / 12) };
}
