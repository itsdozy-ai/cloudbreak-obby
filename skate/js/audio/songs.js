// The record in the skater's headphones: six tunes written for this game, note by note, as data.
// Time is counted in sixteenth notes ("steps"), sixteen to a bar.
//   drum patterns:  X hard  x normal  o soft  . nothing
//   tunes:          'C4:3 r:1 Eb4:4'  note and length in steps, r is a rest, ~ slides from the note before
import { rng } from '../core/math.js';

const SEMI = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 };
export const midi = n => { const m = /^([A-G])([#b]?)(-?\d)$/.exec(n); return SEMI[m[1]] + (m[2] === '#' ? 1 : m[2] === 'b' ? -1 : 0) + 12 * (+m[3] + 1); };
const chord = s => s.split(' ').map(midi);
const HARD = { X: 1, x: .72, o: .34 };

/** Collects the notes of one tune. */
function sheet({ title, style, bpm, swing = 0, loose = .004, mix, room = 'small', wet = .5, wobble = 0, duck = 0, seed = 1 }) {
  const r = rng(seed), step = 15 / bpm, ev = []; let bars = 0;
  // Swing: every second sixteenth comes late, as a hand would play it.
  const when = (bar, s) => { const w = Math.floor(s), odd = w % 2 ? swing : 0; return (bar * 16 + s + odd) * step; };
  const put = (bar, s, i, n, d, v) => { bars = Math.max(bars, bar + 1); ev.push({ t: Math.max(0, when(bar, s) + (r() - .5) * 2 * loose), i, n, d: d * step, v: v * (.93 + r() * .14) }); };
  const P = {
    put,
    drum(bar, i, pat, v = 1, one) { pat = pat.replace(/ /g, ''); for (let s = 0; s < pat.length; s++) { const h = HARD[pat[s]]; if (h) put(bar, s, i, one ?? (r() * 60 | 0), 1, h * v); } return P; },
    line(bar, i, tune, v = 1, leg = .95, shift = 0) { let s = 0; for (const w of tune.trim().split(/\s+/)) { const [n, d] = w.split(':'); if (n !== 'r') put(bar, s, i, midi(n) + shift, d * leg, v * (s % 4 === 0 ? 1 : .86)); s += +d; } return P; },
    hits(bar, i, ch, pat, v = 1) { for (const [s, d, k = 1] of pat) put(bar, s, i, ch, d, v * k); return P; },
    done() { ev.sort((a, b) => a.t - b.t); return { title, style, bpm, mix, room, wet, wobble, duck, bars, length: bars * 16 * step, events: ev, barTime: b => b * 16 * step }; },
    get bars() { return bars; },
  };
  return P;
}
/** Runs sections in order: [[name, how many bars, fn(bar in the song, bar in the section)], ...]; keeps where each begins. */
function form(S, parts) { let at = 0; const marks = []; for (const [name, n, fn] of parts) { marks.push([name, at]); for (let b = 0; b < n; b++) fn(at + b, b); at += n; } const out = S.done(); out.bars = at; out.length = out.barTime(at); out.marks = marks; return out; }

// ------------------------------------------------------------------ 1. boom-bap, C minor
function curbWax() {
  const S = sheet({ title: 'Curb Wax', style: 'boom bap', bpm: 89, swing: .22, loose: .006, seed: 11, room: 'small', wet: .5, duck: .16,
    mix: { kickDust: [.7], snareDust: [.86, .04, .16], hat: [.36, .25], hatOpen: [.3, .25], crackle: [.3], upright: [.5], rhodes: [.8, 0, .2, 1], vibes: [.36, -.4, .35, 1], horn: [.27, .12, .4], strings: [.26, 0, .3, 1], scratch: [.24, -.35, .2], clean: [.34, .45, .25] } });
  const C = [chord('Eb3 G3 Bb3 D4'), chord('Eb3 G3 Bb3 C4'), chord('Eb3 Ab3 C4 G4'), chord('F3 B3 Eb4 Bb4')];
  const bass = ['C2:4 r:2 C2:2 r:2 Eb2:2 F2:1 G2:3', 'Ab1:4 r:2 Ab1:1 r:3 C2:2 Eb2:2 Ab2:2', 'F2:4 r:2 F2:2 r:2 C2:2 Eb2:1 F2:3', 'G1:4 r:2 G1:2 B1:2 D2:2 F2:2 B1:2'];
  const tune = ['r:2 G4:2 Bb4:2 C5:4 D5:2 C5:4', 'Bb4:6 G4:2 Eb4:5 r:3', 'r:2 Ab4:2 C5:2 Eb5:4 D5:2 C5:4', 'B4:6 D5:2 G4:5 r:3'];
  const tune2 = ['r:2 Eb5:3 D5:1 C5:4 Bb4:2 G4:4', 'C5:6 Bb4:2 G4:4 r:4', 'r:2 C5:3 Bb4:1 Ab4:4 C5:2 Eb5:4', 'D5:4 Eb5:2 D5:2 B4:6 r:2'];
  const keys = (b, k, v = 1) => S.hits(b, 'rhodes', C[k % 4], k % 2 ? [[0, 9], [10, 5, .7]] : [[0, 7], [7, 3, .55], [10, 6, .8]], v);
  const kick = ['X.....x...X.....', 'X..x......X..x..', 'X.....x...X..o..', 'X..x...x..X.....'];
  const drums = (b, k, full = 1) => {
    S.drum(b, 'kickDust', kick[k % 4]); S.drum(b, 'snareDust', k % 8 === 7 ? '....X..o....X.xo' : k % 2 ? '....X..o.o..X...' : '....X.......X..o');
    S.drum(b, 'hat', full ? 'x.x.xox.x.x.x.xo' : 'x...x...x...x...', .9); if (k % 4 === 3) S.drum(b, 'hatOpen', '..............x.');
  };
  const dust = b => { if (b % 2 === 0) S.put(b, 0, 'crackle', 0, 32, 1); };
  return form(S, [
    ['intro', 4, (b, k) => { dust(b); keys(b, k, .8); if (k === 3) { S.drum(b, 'kickDust', '..........X.X...'); S.drum(b, 'snareDust', '............X.XX', .8); S.drum(b, 'scratch', 'x...x.x.........', .8); } }],
    ['verse', 16, (b, k) => { dust(b); drums(b, k); keys(b, k); S.line(b, 'upright', bass[k % 4]); if (k >= 8 && k % 4 === 1) S.line(b, 'vibes', 'r:8 G5:2 Eb5:2 C5:4', .8, 1.6); if (k >= 8 && k % 4 === 3) S.line(b, 'vibes', 'r:8 B4:2 D5:2 F5:4', .8, 1.6); }],
    ['hook', 8, (b, k) => { dust(b); drums(b, k); keys(b, k, .9); S.line(b, 'upright', bass[k % 4]); S.line(b, 'horn', tune[k % 4], 1); S.hits(b, 'strings', C[k % 4].map(n => n + 12), [[0, 16]], .8); if (k % 4 === 3) S.drum(b, 'scratch', '............x.x.', .8); }],
    ['verse', 16, (b, k) => { dust(b); if (k % 8 !== 7) drums(b, k); else { S.drum(b, 'kickDust', 'X.....x.........'); S.drum(b, 'snareDust', '....X...........'); S.drum(b, 'scratch', '........x.x.xxx.', .9); } keys(b, k); S.line(b, 'upright', bass[k % 4]); S.line(b, 'clean', ['r:4 G4:1 r:5 Bb4:1 r:5', 'r:4 G4:1 r:5 C5:1 r:5', 'r:4 Ab4:1 r:5 C5:1 r:5', 'r:4 B4:1 r:5 Eb5:1 r:5'][k % 4], .8, .7); }],
    ['hook', 8, (b, k) => { dust(b); drums(b, k); keys(b, k, .9); S.line(b, 'upright', bass[k % 4]); S.line(b, 'horn', tune[k % 4], 1); S.hits(b, 'strings', C[k % 4].map(n => n + 12), [[0, 16]], .8); }],
    ['break', 8, (b, k) => { dust(b); if (k < 4) { S.line(b, 'upright', bass[k % 4], 1.05); S.drum(b, 'kickDust', kick[k % 4]); S.drum(b, 'snareDust', '....X..o....X...'); S.drum(b, 'scratch', k % 2 ? 'x...x.x.........' : '......x...x.x...', .8); } else { keys(b, k, .85); S.line(b, 'vibes', tune2[k % 4], .9, 1.5); if (k === 7) S.drum(b, 'snareDust', '..........o.xxXX', .8); } }],
    ['hook', 8, (b, k) => { dust(b); drums(b, k); keys(b, k, .9); S.line(b, 'upright', bass[k % 4]); S.line(b, 'horn', (k < 4 ? tune2 : tune)[k % 4], 1); S.hits(b, 'strings', C[k % 4].map(n => n + 12), [[0, 16]], .85); }],
    ['outro', 5, (b, k) => { dust(b); if (k < 4) { keys(b, k, .8 - k * .1); if (k < 2) S.line(b, 'upright', bass[k]); } else S.hits(b, 'rhodes', C[0], [[0, 16]], .6); }],
  ]);
}

// ------------------------------------------------------------------ 2. skate punk, A major
function loudAndLate() {
  const S = sheet({ title: 'Loud and Late', style: 'skate punk', bpm: 186, loose: .004, seed: 22, room: 'small', wet: .4,
    mix: { kickPunk: [.62], snarePunk: [.62, 0, .22], hat: [.17, .3], hatOpen: [.17, .3], ride: [.24, -.35], crash: [.3, -.1, .1], tom: [.5, 0, .2], pickBass: [.5], power: [.3], mute: [.42], leadGtr: [.17, .15, .35] } });
  const pc = n => { const m = midi(n); return [m, m + 7, m + 12]; }, A = pc('A2'), F = pc('F#2'), D = pc('D3'), E = pc('E2'), B = pc('B2'), Cs = pc('C#3');
  const root = c => c[0] - (c[0] >= 47 ? 12 : 0);
  // Straight eighths; the accents make the riff.
  const chug = (b, c, acc = 'x.......') => { for (let s = 0; s < 8; s++) { if (acc[s] === 'x') S.put(b, s * 2, 'power', c, 1.9, 1); else S.put(b, s * 2, 'mute', c, 1.8, s % 2 ? .72 : .9); } };
  const open = (b, c, c2) => { S.hits(b, 'power', c, [[0, 5.8], [6, 1.9, .9]]); S.hits(b, 'power', c2 || c, [[8, 5.8], [14, 1.9, .9]]); };
  const low = (b, c, c2) => { for (let s = 0; s < 8; s++) S.put(b, s * 2, 'pickBass', root(s > 3 && c2 ? c2 : c), 1.8, s % 2 ? .82 : 1); };
  const fast = (b, k, top = 'hat') => { S.drum(b, 'kickPunk', k % 2 ? 'X...X.x.X...X...' : 'X...X...X.x.X...'); S.drum(b, 'snarePunk', '..X...X...X...X.', .92); S.drum(b, top, 'X...x...X...x...', top === 'hat' ? 1 : .9); };
  const rock = (b, k) => { S.drum(b, 'kickPunk', k % 2 ? 'X..x..x.X.x.....' : 'X.....x.X.......'); S.drum(b, 'snarePunk', '....X.......X...'); S.drum(b, 'hatOpen', 'X...x...X...x...'); };
  const fill = b => { S.drum(b, 'snarePunk', 'X.xXx.X.........'); for (const [s, n] of [[8, 48], [10, 48], [11, 45], [12, 45], [14, 41], [15, 41]]) S.put(b, s, 'tom', n, 2, .9); S.drum(b, 'kickPunk', 'X...X...X...X...'); };
  const V = [A, A, F, F, D, D, E, E], H = [[D, D], [A, A], [E, E], [F, E], [D, D], [A, A], [E, Cs], [D, E]];
  const T = ['F#5:4 E5:2 D5:4 E5:2 F#5:4', 'E5:6 C#5:2 A4:6 r:2', 'B4:4 C#5:2 D5:4 C#5:2 B4:4', 'A4:4 C#5:4 E5:8', 'F#5:4 E5:2 D5:4 E5:2 F#5:4', 'A5:6 E5:2 C#5:6 r:2', 'B4:2 C#5:2 D5:2 E5:2 G#5:4 E5:4', 'F#5:4 E5:4 D5:4 E5:4'];
  const chorus = (b, k) => { open(b, ...H[k % 8]); low(b, ...H[k % 8]); if (k % 8 === 7) fill(b); else fast(b, k, 'ride'); if (k % 4 === 0) S.drum(b, 'crash', 'X...............'); S.line(b, 'leadGtr', T[k % 8], 1, .98); };
  const verse = (b, k) => { chug(b, V[k % 8], k % 2 ? 'x..x....' : 'x.....x.'); low(b, V[k % 8]); if (k % 8 === 7) fill(b); else fast(b, k); if (k % 8 === 0) S.drum(b, 'crash', 'X...............', .9); };
  return form(S, [
    ['intro', 8, (b, k) => { chug(b, V[k], k % 2 ? 'x..x....' : 'x.....x.'); if (k > 3) { low(b, V[k]); if (k < 7) S.drum(b, 'kickPunk', 'X...X...X...X...'); else fill(b); S.drum(b, 'hat', 'X...X...X...X...'); } }],
    ['verse', 16, verse], ['chorus', 16, chorus],
    ['verse', 8, verse], ['chorus', 16, chorus],
    ['break', 16, (b, k) => { // half the speed, twice as heavy
      const c = [F, F, D, D, B, B, E, E][k % 8]; if (k < 8) { S.hits(b, 'power', c, k % 2 ? [[0, 6], [8, 3], [12, 3]] : [[0, 15.5]]); S.put(b, 0, 'pickBass', root(c), 7.5, 1); S.put(b, 8, 'pickBass', root(c), 7, .9); S.drum(b, 'kickPunk', k % 2 ? 'X.....x.......x.' : 'X.........x.....'); S.drum(b, 'snarePunk', '........X.......'); S.drum(b, 'ride', 'X...x...X...x...'); if (k % 4 === 0) S.drum(b, 'crash', 'X...............'); S.line(b, 'leadGtr', ['C#5:8 A4:8', 'B4:12 r:4', 'A4:8 F#4:8', 'A4:12 r:4', 'D5:8 B4:8', 'C#5:8 D5:8', 'E5:12 r:4', 'G#4:4 B4:4 E5:8'][k], .9); } else { chug(b, c, 'x.......'); low(b, c); if (k < 14) rock(b, k); else S.drum(b, 'snarePunk', k === 14 ? 'x.x.x.x.x.x.x.x.' : 'xxxxxxxxXXXXXXXX', k === 14 ? .7 : .85); } }],
    ['chorus', 16, chorus],
    ['outro', 3, (b, k) => { if (k === 0) { S.hits(b, 'power', D, [[0, 7.5]]); S.hits(b, 'power', E, [[8, 7.5]]); low(b, D, E); S.drum(b, 'crash', 'X.......X.......'); S.drum(b, 'kickPunk', 'X.......X.......'); } else if (k === 1) { S.put(b, 0, 'power', A, 26, 1); S.put(b, 0, 'pickBass', 33, 20, 1); S.drum(b, 'crash', 'X...............'); S.drum(b, 'kickPunk', 'X...............'); S.drum(b, 'snarePunk', 'X...............'); } }],
  ]);
}

// ------------------------------------------------------------------ 3. lo-fi, D major
function porchLight() {
  const S = sheet({ title: 'Porch Light', style: 'lo-fi', bpm: 76, swing: .2, loose: .009, seed: 33, room: 'plate', wet: .55, wobble: 1, duck: .24,
    mix: { kickSoft: [.62], brush: [.56, .05, .15], rim: [.32, -.12, .3], shaker: [.2, .35], crackle: [.45], upright: [.44], dusty: [.74, 0, .22, 1], nylon: [.5, .3, .3, 1], vibes: [.28, -.35, .5, 1], ooh: [.05, 0, .6] } });
  const G = chord('F#3 A3 B3 D4'), Fs = chord('E3 A3 C#4 E4'), Em = chord('D3 G3 B3 F#4'), A7 = chord('G3 B3 C#4 F#4'), Bm = chord('D3 F#3 A3 C#4'), E9 = chord('D3 G#3 B3 F#4'), Gm = chord('D3 G3 Bb3 E4');
  const P1 = [G, Fs, Em, A7], P2 = [Bm, E9, G, Gm];
  const B1 = ['G1:6 r:2 G1:2 B1:2 D2:4', 'F#1:6 r:2 F#1:2 A1:2 C#2:4', 'E2:6 r:2 E2:2 D2:2 B1:4', 'A1:6 r:2 A1:2 C#2:2 E2:4'], B2 = ['B1:6 r:2 F#2:4 A2:4', 'E2:6 r:2 G#2:4 B2:4', 'G1:6 r:2 D2:4 F#2:4', 'G1:6 r:2 Bb1:4 E2:4'];
  const T = ['F#5:3 E5:1 D5:4 B4:4 r:4', 'A4:2 C#5:2 E5:4 C#5:4 r:4', 'D5:3 B4:1 G4:4 F#4:2 G4:2 B4:4', 'A4:6 r:2 B4:2 C#5:2 E5:4'], U = ['r:4 F#5:2 A5:2 F#5:4 E5:4', 'D5:4 B4:4 G#4:6 r:2', 'r:4 D5:2 F#5:2 A5:4 F#5:4', 'E5:6 D5:2 Bb4:6 r:2'];
  const beat = (b, k) => { S.drum(b, 'kickSoft', ['X......x..x.....', 'X.....x...x.....'][k % 2]); S.drum(b, 'brush', '....X.......X...'); S.drum(b, 'rim', k % 4 === 3 ? '.......x.....x..' : '..............o.', .8); S.drum(b, 'shaker', 'o.x.o.x.o.x.o.xo'); };
  const dust = b => { if (b % 2 === 0) S.put(b, 0, 'crackle', 0, 32, 1); };
  const keys = (b, c, v = 1) => S.hits(b, 'dusty', c, [[0, 10], [10, 6, .62]], v);
  const pick = (b, c, v = .7) => [0, 2, 1, 3, 2, 1].forEach((n, i) => S.put(b, 2 + i * 2 + (i > 3 ? 1 : 0), 'nylon', c[n] + 12, 4, v * (i % 2 ? .75 : 1)));
  return form(S, [
    ['intro', 4, (b, k) => { dust(b); keys(b, P1[k], .85); if (k > 1) pick(b, P1[k], .5); }],
    ['verse', 8, (b, k) => { dust(b); keys(b, P1[k % 4]); beat(b, k); S.line(b, 'upright', B1[k % 4]); if (k > 3) S.line(b, 'vibes', T[k % 4], .9, 1.7); }],
    ['hook', 8, (b, k) => { dust(b); keys(b, P2[k % 4]); beat(b, k); S.line(b, 'upright', B2[k % 4]); S.line(b, 'vibes', U[k % 4], .9, 1.7); S.line(b, 'ooh', ['F#4:14 r:2', 'E4:14 r:2', 'D4:14 r:2', 'E4:8 D4:6 r:2'][k % 4], .9); }],
    ['verse', 8, (b, k) => { dust(b); keys(b, P1[k % 4]); beat(b, k); S.line(b, 'upright', B1[k % 4]); pick(b, P1[k % 4]); if (k > 3) S.line(b, 'vibes', T[k % 4], .7, 1.7); }],
    ['break', 4, (b, k) => { dust(b); S.hits(b, 'dusty', P2[k], [[0, 16]], .8); pick(b, P2[k], .75); if (k === 3) S.drum(b, 'brush', '............x.xx', .7); }],
    ['hook', 8, (b, k) => { dust(b); keys(b, P2[k % 4]); beat(b, k); S.line(b, 'upright', B2[k % 4]); S.line(b, 'vibes', U[k % 4], .9, 1.7); pick(b, P2[k % 4], .5); S.line(b, 'ooh', ['F#4:14 r:2', 'E4:14 r:2', 'D4:14 r:2', 'E4:8 D4:6 r:2'][k % 4], .9); }],
    ['verse', 4, (b, k) => { dust(b); keys(b, P1[k % 4]); beat(b, k); S.line(b, 'upright', B1[k % 4]); S.line(b, 'vibes', T[k % 4], .8, 1.7); }],
    ['outro', 4, (b, k) => { dust(b); if (k < 3) { S.hits(b, 'dusty', P1[k], [[0, 16]], .75 - k * .1); pick(b, P1[k], .5 - k * .1); } else S.hits(b, 'dusty', chord('F#3 A3 C#4 E4'), [[0, 16]], .55); }],
  ]);
}

// ------------------------------------------------------------------ 4. funk, E dorian
function looseTrucks() {
  const S = sheet({ title: 'Loose Trucks', style: 'funk', bpm: 105, swing: .12, loose: .004, seed: 44, room: 'small', wet: .45,
    mix: { kickPunk: [.66], snareFunk: [.78, 0, .14], hat: [.28, .3], hatOpen: [.28, .3], slap: [.42], clav: [.42, -.5, .08], chuck: [.34, .55, .1], clean: [.36, .5, .2], brass: [.34, .05, .3], rhodes: [.5, 0, .2], tom: [.5, 0, .1], clap: [.26, 0, .3], horn: [.2, -.1, .3] } });
  const Em = chord('D4 G4 B4 E5'), A9 = chord('C#4 G4 B4 E5'), C9 = chord('E4 G4 B4 D5'), B7 = chord('D#4 A4 D5 F#5');
  const bE = ['E1:2 r:1 E1:1 r:2 G1:1 A1:1 r:1 B1:1 D2:2 r:1 E2:1 D2:1 B1:1', 'E1:2 r:1 E2:1 r:2 D2:1 E2:1 r:4 A1:1 A#1:1 B1:1 D2:1'], bA = ['A1:2 r:1 A1:1 r:2 C#2:1 D2:1 r:1 E2:1 G2:2 r:1 A2:1 G2:1 E2:1', 'A1:2 r:1 A2:1 r:2 G2:1 A2:1 r:4 F#2:1 E2:1 D2:1 C#2:1'];
  const drums = (b, k) => { S.drum(b, 'kickPunk', ['X.x...x...x..x..', 'X.x....x..x.....'][k % 2]); S.drum(b, 'snareFunk', k % 4 === 3 ? '....X..o.o..X.xo' : '....X..o.o..X..o'); S.drum(b, 'hat', k % 2 ? 'x.xox.x.x.xox...' : 'x.xox.xox.xox.x.'); if (k % 2) S.drum(b, 'hatOpen', '..............x.'); };
  const scratch = (b, v = 1) => S.drum(b, 'chuck', '..xo..xo..xo.xxo', v);
  const clav = (b, r, v = 1) => { for (const [s, n, d] of [[0, 0, 1], [3, 12, 1], [4, 10, 1], [7, 7, 1], [8, 0, 1], [10, 10, 2], [13, 7, 1], [15, 5, 1]]) S.put(b, s, 'clav', r + n, d, v * (s % 4 ? .8 : 1)); };
  const vamp = (b, k, o = {}) => { const a = k % 4 > 1; S.line(b, 'slap', (a ? bA : bE)[k % 2], 1, .8); drums(b, k); clav(b, a ? 57 : 52, .9); scratch(b, .9); if (o.horns) { S.hits(b, 'brass', a ? A9 : Em, k % 2 ? [[2, 1], [3, 1.4], [10, 3.5]] : [[6, 1], [8, 1]], .95); } };
  const hook = (b, k) => { const c = [C9, C9, B7, B7, C9, C9, A9, B7][k % 8], r = [36, 36, 35, 35, 36, 36, 33, 35][k % 8]; drums(b, k); S.hits(b, 'brass', c, [[0, 3, 1], [6, 1.5, .8], [10, 5, .9]]); for (const [s, n, d] of [[0, 0, 2], [3, 0, 1], [6, 7, 1], [7, 10, 1], [10, 12, 2], [13, 10, 1], [14, 7, 1]]) S.put(b, s, 'slap', r + n, d, 1); S.hits(b, 'rhodes', c.map(n => n - 12), [[0, 9], [10, 5, .8]], .9); scratch(b, .8); S.line(b, 'horn', ['r:2 B4:2 D5:2 E5:4 G5:2 E5:4', 'D5:3 B4:1 G4:4 A4:2 B4:6', 'r:2 A4:2 C5:2 D#5:4 F#5:2 D#5:4', 'B4:10 r:6', 'r:2 B4:2 D5:2 E5:4 G5:2 A5:4', 'G5:3 E5:1 D5:4 B4:2 D5:6', 'C#5:4 E5:4 G5:4 E5:4', 'F#5:6 D#5:2 B4:6 r:2'][k % 8], 1); if (k % 2) S.drum(b, 'clap', '....x.......x...'); };
  const turn = b => { for (const [s, n] of [[0, 52], [2, 52], [3, 50], [6, 47], [8, 45], [10, 45], [11, 43], [14, 41]]) S.put(b, s, 'tom', n, 2, .85); S.drum(b, 'kickPunk', 'X...X...X...X...'); S.drum(b, 'snareFunk', '............X.XX'); };
  return form(S, [
    ['intro', 4, (b, k) => { S.line(b, 'slap', bE[k % 2], 1, .8); if (k > 1) scratch(b); S.drum(b, 'hat', 'x.xox.xox.xox.x.'); if (k === 3) turn(b); }],
    ['verse', 16, (b, k) => vamp(b, k, { horns: k > 7 })], ['hook', 8, hook],
    ['verse', 8, (b, k) => { vamp(b, k, { horns: true }); if (k % 4 === 1) S.line(b, 'clean', 'r:6 E5:1 G5:1 A5:2 G5:1 E5:1 D5:2 B4:2', .9); }], ['hook', 8, hook],
    ['break', 12, (b, k) => { S.drum(b, 'snareFunk', '....X..o.o..X..o'); S.drum(b, 'kickPunk', 'X.x...x...x..x..'); if (k < 4) { S.drum(b, 'hat', 'x.xox.xox.xox.x.'); S.drum(b, 'clap', '....x.......x...'); } else { S.drum(b, 'hat', 'x.xox.xox.xox.x.'); S.line(b, 'slap', k % 4 === 3 ? 'E2:1 E1:1 r:1 G2:1 E1:1 r:1 A2:1 E1:1 A#2:1 r:1 B2:1 E1:1 D3:1 B2:1 A2:1 G2:1' : bE[k % 2], 1.05, .8); if (k > 7) { clav(b, 52, 1); S.hits(b, 'brass', Em.map(n => n + (k - 8 > 1 ? 2 : 0)), [[0, 1], [3, 1], [6, 1]], .7 + (k - 8) * .08); } } if (k === 11) S.drum(b, 'snareFunk', '........x.x.xxxx', .8); }],
    ['hook', 16, hook],
    ['outro', 5, (b, k) => { if (k < 4) vamp(b, k, { horns: true }); else { S.hits(b, 'brass', Em, [[0, 3]], 1.05); S.put(b, 0, 'slap', 28, 10, 1); S.drum(b, 'kickPunk', 'X...............'); S.drum(b, 'snareFunk', 'X...............'); S.drum(b, 'hatOpen', 'X...............'); } }],
  ]);
}

// ------------------------------------------------------------------ 5. trap soul, F minor. Written at 140, felt at 70.
function lastBusHome() {
  const S = sheet({ title: 'Last Bus Home', style: 'trap soul', bpm: 140, loose: .002, seed: 55, room: 'plate', wet: .75, duck: .3,
    mix: { kick808: [.6], sub: [.46], clap: [.62, 0, .25], snareDust: [.46, 0, .2], hat: [.32, .18], hatOpen: [.28, -.25], pad: [.34, 0, .3, 1], rhodes: [.62, 0, .3, 1], bellPluck: [.24, .25, .6, 1], ooh: [.13, 0, .7], rim: [.28, -.4, .4] } });
  const C = [chord('F3 Ab3 C4 Eb4'), chord('Eb3 G3 Bb3 D4'), chord('Eb3 Ab3 C4 G4'), chord('F3 Ab3 Bb3 Eb4')], R = ['Db2', 'C2', 'F2', 'Eb2'].map(midi);
  // Each chord lasts two bars.
  const low = (b, k) => { const r = R[(k >> 1) % 4] - 12 + 12 * (R[(k >> 1) % 4] < 38 ? 1 : 0); if (k % 2) { S.put(b, 6, 'sub', r, 4, .9); S.put(b, 12, 'sub', r + (k % 8 === 7 ? -2 : 7), 3.6, .85); } else { S.put(b, 0, 'sub', r, 9, 1); S.put(b, 11, 'sub', r, 4.6, .85); } S.drum(b, 'kick808', k % 2 ? '......x.........' : 'X..........x....'); };
  const hats = (b, k) => { S.drum(b, 'hat', k % 4 === 3 ? 'x.x.x.x.x.x.....' : 'x.x.x.x.x.x.x.x.', .9); if (k % 4 === 3) for (let i = 0; i < 6; i++) S.put(b, 12 + i * 2 / 3, 'hat', i, 1, .45 + i * .08); if (k % 8 === 5) for (let i = 0; i < 4; i++) S.put(b, 6 + i / 2, 'hat', i, 1, .5); if (k % 8 === 2) S.drum(b, 'hatOpen', '..............x.'); };
  const back = b => { S.drum(b, 'clap', '........X.......'); S.drum(b, 'snareDust', '........x.......', .8); };
  const keys = (b, k, v = 1) => { if (k % 2 === 0) { S.hits(b, 'rhodes', C[(k >> 1) % 4], [[0, 14], [14, 16, .6]], v); } };
  const pad = (b, k, v = 1) => { if (k % 2 === 0) S.hits(b, 'pad', C[(k >> 1) % 4].map(n => n), [[0, 31]], v); };
  const bells = (b, k, v = 1) => S.line(b, 'bellPluck', [['r:2 C5:2 Eb5:2 Ab5:4 G5:2 Eb5:4', 'C5:6 r:10'], ['r:2 Bb4:2 D5:2 G5:4 F5:2 D5:4', 'Bb4:6 r:10'], ['r:2 C5:2 Eb5:2 G5:4 Ab5:2 G5:4', 'Eb5:6 r:4 C5:2 Eb5:4'], ['r:2 Bb4:2 Eb5:2 F5:4 Eb5:2 Bb4:4', 'G4:6 r:10']][(k >> 1) % 4][k % 2], v, 2);
  const sing = (b, k) => S.line(b, 'ooh', [['Ab4:6 C5:4 Eb5:6', 'C5:10 r:2 Bb4:4'], ['G4:12 r:4', 'r:4 G4:4 Bb4:4 D5:4'], ['C5:8 Eb5:4 C5:4', 'Ab4:10 r:6'], ['r:4 F4:4 Ab4:4 Bb4:4', 'Ab4:6 G4:8 r:2']][(k >> 1) % 4][k % 2], 1, .97);
  const sing2 = (b, k) => S.line(b, 'ooh', [['r:8 Eb5:4 F5:4', 'Eb5:6 C5:8 r:2'], ['r:8 D5:4 Eb5:4', 'D5:6 Bb4:8 r:2'], ['r:4 C5:4 Eb5:4 G5:4', 'Eb5:4 C5:4 Ab4:6 r:2'], ['Bb4:4 Ab4:4 F4:8', 'r:16']][(k >> 1) % 4][k % 2], 1, .97);
  const all = tune => (b, k) => { low(b, k); hats(b, k); back(b); keys(b, k, .9); pad(b, k, .8); bells(b, k, .6); tune(b, k); };
  return form(S, [
    ['intro', 8, (b, k) => { keys(b, k, .9); if (k > 3) bells(b, k, .8); pad(b, k, .5); if (k === 7) S.drum(b, 'rim', '........x.x.xx..'); }],
    ['verse', 16, (b, k) => { low(b, k); hats(b, k); back(b); keys(b, k); if (k > 7) bells(b, k, .8); if (k % 4 === 1) S.drum(b, 'rim', '...x..x.....x...'); }],
    ['hook', 16, all(sing)],
    ['verse', 16, (b, k) => { if (k < 14) { low(b, k); hats(b, k); } back(b); keys(b, k); if (k > 7) sing2(b, k); if (k % 4 === 1) S.drum(b, 'rim', '...x..x.....x...'); }],
    ['hook', 16, all(sing)],
    ['break', 8, (b, k) => { keys(b, k, .9); pad(b, k); sing2(b, k); if (k > 5) S.drum(b, 'hat', 'x.x.x.x.xxxxxxxx', .8); }],
    ['hook', 16, all((b, k) => (k < 8 ? sing2 : sing)(b, k))],
    ['outro', 8, (b, k) => { keys(b, k, .8 - k * .05); pad(b, k, .6); if (k < 4) { bells(b, k, .7); low(b, k); } }],
  ]);
}

// ------------------------------------------------------------------ 6. surf, E minor
function drainedPool() {
  const S = sheet({ title: 'Drained Pool', style: 'surf', bpm: 156, loose: .004, seed: 66, room: 'spring', wet: .75,
    mix: { kickPunk: [.62], snarePunk: [.52, 0, .15], tom: [.52, 0, .2], ride: [.28, -.3], crash: [.28, .1, .1], hat: [.2, .3], pickBass: [.48], clean: [.38, -.4, .3], twang: [.36, .15, .6], tremolo: [.2, .15, .55] } });
  const Em = chord('E3 B3 E4 G4 B4'), Cc = chord('E3 C4 E4 G4 C5'), D = chord('F#3 A3 D4 F#4 A4'), B7 = chord('F#3 A3 B3 D#4 A4'), Am = chord('E3 A3 C4 E4 A4'), G = chord('D3 G3 B3 D4 G4');
  const V = [[Em, 40], [Em, 40], [Cc, 36], [D, 38], [Em, 40], [G, 43], [B7, 35], [Em, 40]], H = [[Am, 45], [Am, 45], [Em, 40], [Em, 40], [Cc, 36], [D, 38], [B7, 35], [B7, 35]];
  const back = (b, [c, r], top = 'ride') => { S.hits(b, 'clean', c, [[4, 1.6], [6, 1, .6], [12, 1.6], [14, 1, .6]], .85); for (const [s, n, v] of [[0, 0, 1], [4, 0, .8], [6, 7, .8], [8, 12, .95], [12, 7, .8], [14, 0, .8]]) S.put(b, s, 'pickBass', r + n - (r + n > 50 ? 12 : 0), 1.9, v); S.drum(b, 'kickPunk', 'X.......X.x.....'); S.drum(b, 'snarePunk', '....X.x.....X...'); S.drum(b, top, 'x...x.x.x...x.x.'); };
  const T = ['E4:3 G4:3 B4:4 A4:2 G4:4', 'F#4:3 G4:3 E4:8 r:2', 'E4:3 G4:3 C5:4 B4:2 A4:4', 'A4:3 B4:3 F#4:8 r:2', 'E5:3 D5:3 B4:4 A4:2 G4:4', 'B4:3 A4:3 G4:4 D4:6', 'F#4:3 A4:3 B4:4 D#5:6', 'E5:12 r:4'];
  const Q = [['A4', 16], ['C5', 16], ['B4', 16], ['G4', 16], ['G4', 8, 'A4', 8], ['A4', 8, 'F#4', 8], ['B4', 8, 'D#5', 8], ['F#5', 16]];
  const roll = b => { [[0, 50], [1, 50], [2, 50], [3, 50], [4, 47], [5, 47], [6, 47], [7, 47], [8, 43], [9, 43], [10, 43], [11, 43], [12, 40], [13, 40], [14, 40], [15, 40]].forEach(([s, n]) => S.put(b, s, 'tom', n, 1, s % 4 ? .6 : .95)); S.drum(b, 'kickPunk', 'X...X...X...X...'); };
  const verse = (b, k) => { back(b, V[k % 8]); S.line(b, 'twang', T[k % 8], 1, 1.1); if (k % 8 === 0) S.drum(b, 'crash', 'X...............'); };
  const hook = (b, k) => { const q = Q[k % 8]; for (let i = 0, s = 0; i < q.length; i += 2) { S.put(b, s, 'tremolo', midi(q[i]), q[i + 1], 1); s += q[i + 1]; } if (k % 8 === 7) { roll(b); S.put(b, 0, 'pickBass', 35, 14, 1); } else back(b, H[k % 8]); };
  return form(S, [
    ['intro', 8, (b, k) => { if (k < 4) { for (let s = 0; s < 16; s += 2) S.put(b, s, 'tom', s % 8 === 6 ? 47 : s % 4 ? 43 : 40, 2, s % 4 ? .6 : .95); S.drum(b, 'kickPunk', 'X...X...X...X...'); S.line(b, 'twang', k === 3 ? 'E5:2 D5:2 B4:2 A4:2 G4:2 F#4:2 E4:4' : 'E3:12 r:4', 1, 1.3); } else { S.put(b, 0, 'tremolo', [52, 55, 59, 63][k - 4], 16, .9); if (k < 7) back(b, V[k % 2 ? 1 : 0], 'hat'); else roll(b); } }],
    ['verse', 16, verse], ['hook', 16, hook], ['verse', 8, verse],
    ['break', 8, (b, k) => { S.hits(b, 'clean', V[k][0], [[0, 15]], 1); S.line(b, 'twang', ['B4:6 G4:6 E4:4', 'r:16', 'C5:6 G4:6 E4:4', 'D5:8 A4:8', 'E5:6 B4:6 G4:4', 'D5:16', 'D#5:6 B4:6 A4:4', 'r:16'][k], .9, 1.5); if (k > 3) for (let s = 0; s < 16; s += 4) S.put(b, s, 'tom', 40, 2, .5 + k * .05); if (k === 7) roll(b); }],
    ['hook', 16, hook], ['verse', 8, verse],
    ['outro', 5, (b, k) => { if (k < 3) { back(b, V[[2, 3, 6][k]]); S.line(b, 'twang', ['G4:4 A4:4 C5:8', 'A4:4 B4:4 D5:8', 'D#5:4 F#5:4 B4:8'][k], 1, 1.1); } else if (k === 3) { S.hits(b, 'clean', Em, [[0, 24]], 1.1); S.put(b, 0, 'twang', 64, 20, 1); S.put(b, 0, 'pickBass', 40, 16, 1); S.drum(b, 'crash', 'X...............'); S.drum(b, 'kickPunk', 'X...............'); } }],
  ]);
}

const SCORES = [curbWax, loudAndLate, looseTrucks, lastBusHome, drainedPool, porchLight];
const written = [];
/** Titles without writing the notes out. */
export const TRACKS = [['Curb Wax', 'boom bap'], ['Loud and Late', 'skate punk'], ['Loose Trucks', 'funk'], ['Last Bus Home', 'trap soul'], ['Drained Pool', 'surf'], ['Porch Light', 'lo-fi']].map(([title, style]) => ({ title, style }));
export const songAt = i => written[i] || (written[i] = SCORES[i]());
