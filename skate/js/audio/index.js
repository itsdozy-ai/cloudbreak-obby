// Everything you hear: the board, the park, the falls, and the music in the headphones.
// Sounds are worked out as numbers when the page opens (see sounds.js, instruments.js) and the audio
// itself starts with the first tap, as phones demand.
import { clamp, smooth } from '../core/math.js';
import { createMaker } from './maker.js'; import { createMusic, toBuffer, needs } from './music.js'; import { LOOP_NAMES, SHOT_LIST, SHOT_COUNT } from './sounds.js'; import { songAt } from './songs.js';

/** What a surface sounds like, from the name of its material. */
const feel = m => { m = String(m || 'concrete').toLowerCase(); return /steel|metal|rail|coping|pipe/.test(m) ? 'steel' : /brick|paver|tile|cobble/.test(m) ? 'brick' : /skatelite|masonite|ramp/.test(m) ? 'skatelite' : /wood|ply|plank|deck/.test(m) ? 'wood' : /grass|dirt|sand|soil|water/.test(m) ? 'grass' : 'concrete'; };

export function createAudio({ bus }) {
  const work = createMaker(), raw = new Map(), bufs = new Map(), vol = { sfx: .9, music: .7, ambience: .8 }, quiet = { on: false };
  let ctx = null, G = null, music = null, lastUpdate = 0, view = null, S = null, sliding = false, held = false, muffle = 0, lastTrack = null, firstTune = 0;
  // Get the numbers ready before anybody taps: effects first, then the opening tune.
  const firsts = new Map();
  for (const [n, v] of [...['tick', 'slap', 'pop', 'catch', 'landSoft', 'concrete'].flatMap(k => SHOT_COUNT[k] ? Array.from({ length: SHOT_COUNT[k] }, (_, i) => [k, i]) : [[k, 0]]), ['outside', 0], ...LOOP_NAMES.map(n => [n, 0]), ...SHOT_LIST]) {
    const key = n + v; if (raw.has(key)) continue; raw.set(key, null); work('sound', n, v).then(ch => { raw.set(key, ch); if (ctx) ready(key); }, () => {});
  }
  const makeTune = (name, note) => { const k = name + ':' + note, p = firsts.get(k) || work('note', name, note); firsts.delete(k); return p; };
  setTimeout(() => { if (typeof window !== 'undefined') for (const n of needs(songAt(firstTune)).values()) { const p = work('note', n.name, n.note); p.catch(() => {}); firsts.set(n.name + ':' + n.note, p); } }, 400);

  function ready(key) { const ch = raw.get(key); if (!ch || bufs.has(key)) return; bufs.set(key, toBuffer(ctx, ch)); raw.set(key, 0); if (key === 'outside0') { G.air.normalize = false; G.air.buffer = bufs.get(key); } }
  const node = (type, set = {}, ...to) => { const n = ctx['create' + type](); for (const [k, v] of Object.entries(set)) { if (n[k] instanceof AudioParam) n[k].value = v; else n[k] = v; } for (const t of to) n.connect(t); return n; };

  function build() {
    G = {}; const end = ctx.destination;
    G.limit = node('DynamicsCompressor', { threshold: -9, knee: 6, ratio: 14, attack: .002, release: .16 }); G.master = node('Gain', { gain: .84 }, end); G.limit.connect(G.master);
    G.sfx = node('Gain', { gain: vol.sfx }, G.limit); G.amb = node('Gain', { gain: vol.ambience }, G.limit); G.ui = node('Gain', { gain: .5 * vol.sfx }, G.limit);
    G.air = node('Convolver', {}, G.sfx); G.echo = node('Gain', { gain: .5 }, G.air); // the park answering back
    G.board = ctx.createStereoPanner ? node('StereoPanner', {}, G.sfx) : node('Gain', {}, G.sfx); // all that sticks to the skateboard
    G.musicVol = node('Gain', { gain: vol.music }, G.limit); G.duck = node('Gain', {}, G.musicVol); G.lp = node('BiquadFilter', { type: 'lowpass', frequency: 20000, Q: .5 }, G.duck);
  }

  // ---------------------------------------------------------------- loops that follow the ride
  const voices = {};
  function loop(name, g, rate, cut, to) {
    let v = voices[name]; if (g < .0015 && !v) return; if (!v) { const b = bufs.get(name + '0'); if (!b) return; const gain = node('Gain', { gain: 0 }, to || G.board), lp = node('BiquadFilter', { type: 'lowpass', frequency: cut, Q: .4 }, gain), src = node('BufferSource', { buffer: b, loop: true }, lp); src.playbackRate.value = rate; src.start(0, Math.random() * b.duration); v = voices[name] = { gain, lp, src, g: 0, cut, rate, idle: 0 }; if (!to) gain.connect(G.echo); }
    const t = ctx.currentTime, quick = g < v.g ? .018 : .035;
    if (Math.abs(g - v.g) > .001 || (g === 0 && v.g)) { v.gain.gain.setTargetAtTime(g, t, quick); v.g = g; }
    if (Math.abs(rate - v.rate) > .004) { v.src.playbackRate.setTargetAtTime(rate, t, .05); v.rate = rate; }
    if (Math.abs(cut - v.cut) > v.cut * .02) { v.lp.frequency.setTargetAtTime(cut, t, .05); v.cut = cut; }
    if (g < .0015) { if (!v.idle) v.idle = t; else if (t - v.idle > .8) { v.src.stop(); v.src.disconnect(); v.lp.disconnect(); v.gain.disconnect(); delete voices[name]; } } else v.idle = 0;
  }

  // ---------------------------------------------------------------- single sounds
  const last = {};
  /** Where a place in the park is heard: -1 left .. 1 right, and how loud. */
  function place(p) { if (!p || !view) return [0, 1]; const f = [view.at[0] - view.eye[0], view.at[2] - view.eye[2]], d = [p[0] - view.eye[0], p[2] - view.eye[2]], l = Math.hypot(...f) || 1, m = Math.hypot(...d) || 1; return [clamp((d[1] * -f[0] + d[0] * f[1]) / (l * m) * -.75 * smooth(.5, 5, m), -1, 1), 1 / (1 + Math.max(0, m - 5) / 14)]; }
  function shot(name, g = 1, { rate = 1, at = 0, pos = null, to = null, vary = .05, echo = 1, cut = 0 } = {}) {
    if (!ctx || ctx.state !== 'running' || g < .004) return; const n = SHOT_COUNT[name]; let v = Math.random() * n | 0; if (n > 1 && v === last[name]) v = (v + 1) % n; last[name] = v; const b = bufs.get(name + v); if (!b) return;
    const [pan, far] = place(pos), src = node('BufferSource', { buffer: b }), gain = node('Gain', { gain: g * far }); src.playbackRate.value = rate * (1 + (Math.random() - .5) * 2 * vary); let out = src;
    const extra = []; if (cut) { const f = node('BiquadFilter', { type: 'lowpass', frequency: cut, Q: .5 }); out.connect(f); out = f; extra.push(f); } out.connect(gain); out = gain;
    if (Math.abs(pan) > .03 && ctx.createStereoPanner) { const p = node('StereoPanner', { pan }); out.connect(p); out = p; extra.push(p); }
    out.connect(to || G.sfx); if (!to && echo) out.connect(G.echo); src.start(ctx.currentTime + at); src.onended = () => { src.disconnect(); gain.disconnect(); for (const x of extra) x.disconnect(); };
  }

  const on = {
    push: () => shot('scuff', .34, { vary: .1 }),
    pop: ({ power = .6, pos }) => { shot('pop', .5 + .45 * power, { rate: 1.03 - .06 * power, pos }); if (feel(S?.ground?.mat) !== 'concrete') shot('hollow', .3 * power, { pos }); },
    trick: ({ kind }) => { if (kind === 'flip' || kind === 'late') shot('whoosh', .11, { at: .05, vary: .12 }); if (kind === 'grab') { shot('hand', .22, { rate: 1.25 }); shot('cloth', .12); } },
    catch: () => shot('catch', .42),
    land: ({ quality, v = 3, mat, pos }) => { const k = smooth(1, 9, v), f = feel(mat); shot(k > .45 ? 'landHard' : 'landSoft', .42 + .55 * k, { pos, rate: 1.06 - .12 * k }); if (f === 'wood' || f === 'skatelite') shot('hollow', .4 + .4 * k, { pos }); if (f === 'steel') shot('steelHit', .12 + .15 * k, { pos, rate: .8 }); if (quality === 'sketchy') { shot('scuff', .35, { at: .05 }); shot('squeak', .1, { at: .04 }); } if (k > .6) shot('breath', .1 * k, { at: .06 }); shot('cloth', .06 + .08 * k, { at: .02 }); },
    grindStart: ({ def, edge, mat, pos }) => { const e = edgeFeel(edge, mat), slide = isSlide(def); shot(e === 'stone' ? (slide ? 'woodHit' : 'stoneHit') : 'steelHit', slide ? (e === 'stone' ? .5 : .22) : .55, { pos }); if (slide && e !== 'stone') shot('woodHit', .5, { pos }); },
    grindEnd: ({ pos }) => shot('tick', .16, { rate: .6, pos }),
    manualStart: () => shot('catch', .12, { rate: 1.2 }), manualEnd: () => shot('joint', .4),
    lipStart: ({ def }) => { shot('steelHit', .32, { rate: .85 }); shot('woodHit', .3); if (/plant/.test(def?.family || '')) shot('hand', .3); }, lipEnd: () => shot('joint', .4),
    footplant: () => { shot('step', .6); shot('cloth', .1); }, stance: () => shot('step', .3),
    carve: ({ hard = .5 }) => { hard = hard === true ? .9 : +hard || .5; const t = ctx?.currentTime || 0; if (t - (last.carveT || 0) < .45 || hard < .35) return; last.carveT = t; shot('squeak', .05 + .1 * hard, { vary: .12 }); shot('scuff', .06 * hard, { rate: .8 }); },
    slide: ({ on }) => { sliding = !!on; if (on) shot('squeak', .16, { rate: .85 }); },
    joint: ({ v = 4 }) => { const g = clamp(v / 9, .1, 1) * .34; shot('joint', g, { vary: .08 }); shot('joint', g * .8, { at: Math.min(.3, .36 / Math.max(.6, v)), vary: .08 }); }, // front wheels, then back
    bail: ({ v = 4 }) => { shot('breath', .28); shot('scuff', .4); shot('cloth', .2); muffle = Math.max(muffle, smooth(2, 9, v)); },
    bodyHit: ({ v = 2, pos }) => { const t = ctx?.currentTime || 0; if (t - (last.bodyT || 0) < .05) return; last.bodyT = t; const k = smooth(.4, 7, v); if (k < .03) return; shot('thud', .15 + .7 * k, { pos, rate: 1.12 - .2 * k }); shot('cloth', .1 + .2 * k, { pos }); if (k > .5) shot('breath', .16 * k, { pos, at: .03 }); },
    boardHit: ({ v = 2, pos, mat }) => { const t = ctx?.currentTime || 0; if (t - (last.boardT || 0) < .045) return; last.boardT = t; const k = smooth(.3, 6, v); if (k < .03) return; const f = feel(mat); if (f === 'grass') return shot('thud', .3 * k, { pos, rate: 1.6 }); shot('clatter', .12 + .6 * k, { pos }); if (f === 'steel') shot('steelHit', .3 * k, { pos }); if (f === 'wood' || f === 'skatelite') shot('hollow', .4 * k, { pos }); },
    boardHand: () => { shot('hand', .55); shot('cloth', .12); }, boardDown: () => { shot('clatter', .4, { rate: 1.05 }); shot('step', .3, { at: .12 }); },
    footstep: ({ run, mat }) => { const f = feel(mat), g = run ? .3 : .17; shot('step', g, { rate: f === 'grass' ? .8 : 1, cut: f === 'grass' ? 900 : 0, vary: .1 }); if (f === 'wood' || f === 'skatelite') shot('hollow', g * .5, { rate: 1.2 }); if (f === 'steel') shot('steelHit', g * .2, { rate: .7 }); if (run) shot('cloth', .035); },
    dropIn: () => { shot('clatter', .5); shot('hollow', .4); }, wall: () => shot('landSoft', .5), switchPop: () => shot('step', .1, { rate: 1.3 }), letter: () => { shot('slap', .7, { to: G?.ui }); shot('shake', .4, { to: G?.ui }); },
    getup: () => { shot('cloth', .2); shot('breath', .1); }, respawn: () => { sliding = false; shot('slap', .3); },
    combo: ({ mult = 1 }) => shot('slap', clamp(.2 + mult * .03, 0, .45), { to: G?.ui, rate: 1 }), comboLost: () => shot('stop', .22, { to: G?.ui, vary: 0 }),
    special: ({ on }) => { if (on) shot('swell', .42, { to: G?.ui, vary: 0 }); }, challenge: () => { shot('slap', .8, { to: G?.ui }); shot('bell', .3, { to: G?.ui, at: .12, vary: 0 }); }, newTrick: () => shot('spray', .35, { to: G?.ui }),
    ui: ({ what }) => { const o = { to: G?.ui }; if (what === 'move') shot('tick', .22, { ...o, rate: 1.25 }); else if (what === 'back') shot('peel', .4, o); else if (what === 'open') { shot('shake', .3, o); } else if (what === 'big') { shot('shake', .3, o); shot('spray', .6, { ...o, at: .1 }); } else if (what === 'toggle') shot('tick', .6, { ...o, rate: .8 }); else if (what === 'sticker') shot('slap', .6, o); else shot('slap', .4, { ...o, rate: 1.2 }); },
  };
  const isSlide = def => def?.family === 'slide' || /middle|nose|tail|upside-down|edge/.test(def?.move?.contact || '') && !/truck/.test(def?.move?.contact || '');
  function edgeFeel(edge, mat) { const t = edge?.type || edge || '', m = edge?.mat || mat; if (t === 'coping') return 'coping'; if (t === 'rail') return 'rail'; return feel(m) === 'steel' ? 'rail' : 'stone'; }
  for (const [n, f] of Object.entries(on)) bus.on(n, d => { if (ctx) f(d || {}); });

  // ---------------------------------------------------------------- every frame
  let nextBird = 3, fade = 0;
  function update(state, dt, cam) {
    S = state; if (cam) view = cam; if (!ctx || ctx.state !== 'running' || !G) return; lastUpdate = performance.now(); held = false;
    const m = S.mode, v = Math.abs(S.speed || 0), t = ctx.currentTime, rides = S.board === 'feet' && S.ground && (m === 'ride' || m === 'manual' || m === 'wall' || m === 'stance');
    const f = rides ? feel(S.ground.mat) : '', loose = clamp(S.load ?? 1, 0, 2.4), press = .35 + .65 * Math.min(1.5, loose), go = smooth(.12, 6.5, v), half = m === 'manual' ? .62 : 1;
    const roll = rides ? (.05 + .42 * go) * press * half * (v < .12 ? 0 : 1) : 0, rate = .66 + .5 * smooth(0, 11, v) * 1.25, cut = 700 + 850 * v * (.8 + .2 * loose);
    for (const n of ['concrete', 'skatelite', 'wood', 'steel', 'brick']) loop(n, f === n || (n === 'concrete' && f === 'grass') ? roll * (n === 'steel' ? .7 : n === 'brick' ? .95 : f === 'grass' ? .4 : 1) : 0, n === 'brick' ? clamp(v / 5, .12, 2.6) : rate, f === 'grass' ? 700 : cut);
    loop('hiss', rides ? smooth(3, 12, v) * .10 * press + Math.abs(S.lean || 0) * .05 * go : 0, .8 + v * .035, 9000);
    loop('powerslide', rides && (sliding || (S.brake || 0) > .5) ? smooth(.4, 5, v) * .42 : 0, .72 + v * .045, 5200 + v * 300);
    let gr = 0, kind = '', slide = false; if (m === 'grind' && S.grind) { slide = isSlide(S.grind.def); kind = edgeFeel(S.grind.edge, S.grind.edge?.mat); gr = smooth(.1, 5, v) * (.55 + .15 * Math.abs(S.balance || S.grind.balance || 0)); }
    const gRate = .74 + v * .055, gCut = 2400 + v * 1100;
    loop('railGrind', kind === 'rail' ? gr * (slide ? .22 : .9) : 0, gRate, gCut); loop('stoneGrind', kind === 'stone' && !slide ? gr : 0, gRate, gCut); loop('copingGrind', kind === 'coping' ? gr * (slide ? .3 : 1) : 0, gRate, gCut); loop('woodSlide', slide ? gr * 1.05 : 0, gRate, gCut);
    // The air: more of it the faster and the higher.
    const up = S.air ? smooth(.7, 3.2, S.air.height || 0) : 0, all = Math.hypot(...(S.vel || [0, 0, 0]));
    loop('wind', smooth(2, 14, all) * .24 + up * .16, .8 + all * .03, 700 + all * 130, G.sfx); loop('rush', (S.air ? smooth(5, 13, all) * .12 : 0) + up * .1, .75 + all * .035, 5000, G.sfx);
    ambience(dt);
    // The music goes dull and small in a big air, and opens again on landing.
    muffle = Math.max(0, muffle - dt * .8); const k = Math.max(up * .85, muffle * .8); if (Math.abs(k - fade) > .01 || (k === 0 && fade)) { const quick = k < fade ? .06 : .16; G.lp.frequency.setTargetAtTime(20000 * (1 - k) ** 3.2 + 520, t, quick); G.duck.gain.setTargetAtTime(1 - .45 * k, t, quick); fade = k; }
    const p = place(S.pos)[0]; if (G.board.pan && Math.abs(p - (G.pan || 0)) > .02) { G.board.pan.setTargetAtTime(p, t, .05); G.pan = p; }
  }
  function ambience(dt) { loop('trees', .05, 1, 6500, G.amb); loop('city', .055, 1, 900, G.amb); nextBird -= dt; if (nextBird < 0) { nextBird = 2.5 + Math.random() * 8; const far = .3 + Math.random() * .7, a = Math.random() * 6.28; if (view) shot('bird', .055 * far, { to: G.amb, pos: [view.eye[0] + Math.cos(a) * 4, 0, view.eye[2] + Math.sin(a) * 4], vary: .12, cut: 2600 + far * 3500 }); else shot('bird', .055 * far, { to: G.amb, vary: .12, cut: 2600 + far * 3500 }); } }
  // Nobody is driving (a menu is up, or the game is held): the board falls silent, the park goes on.
  function idle() { if (!ctx || ctx.state !== 'running') return; if (performance.now() - lastUpdate > 220) { if (!held) { held = true; sliding = false; for (const n in voices) if (n !== 'trees' && n !== 'city') loop(n, 0, voices[n].rate, voices[n].cut); } for (const n in voices) if (!voices[n].g) loop(n, 0, voices[n].rate, voices[n].cut); ambience(.2); } }

  // ---------------------------------------------------------------- starting, stopping, phones
  const wake = () => { if (ctx && ctx.state !== 'running' && !quiet.on && !document.hidden) ctx.resume().catch(() => {}); };
  function start() {
    if (ctx) { wake(); return; } const C = window.AudioContext || window.webkitAudioContext; if (!C) return;
    try { ctx = new C({ latencyHint: 'interactive' }); } catch { try { ctx = new C(); } catch { return; } }
    build(); const s = node('BufferSource', { buffer: ctx.createBuffer(1, 1, 22050) }, ctx.destination); s.start(0); ctx.resume?.().catch(() => {});
    for (const k of raw.keys()) ready(k); music = createMusic({ ctx, out: G.lp, make: makeTune, onTrack: t => { lastTrack = t; bus.emit('track', { title: t.title, style: t.style }); } });
    if (wantMusic) { if (wantMusic === true) music.play(firstTune); } else music.set(false); setInterval(idle, 200);
    // Calls, other apps and sleeping screens stop the sound; the next touch, or coming back, starts it again.
    for (const e of ['pointerdown', 'touchend', 'keydown', 'click']) window.addEventListener(e, wake, { capture: true, passive: true });
    document.addEventListener('visibilitychange', () => { if (document.hidden) ctx.suspend().catch(() => {}); else wake(); }); window.addEventListener('pageshow', wake); window.addEventListener('focus', wake);
  }
  let wantMusic = true; const ask = f => (...a) => music ? f(...a) : undefined;
  return {
    start, update,
    /** Where the ears are: {eye, at}. Or give it to update as the third value. */
    listen: v => { view = v; },
    /** Holds all sound (true) or lets it go on (false). */
    pause: on => { quiet.on = on; if (ctx) (on ? ctx.suspend() : ctx.resume()).catch(() => {}); },
    music: { next: ask(() => music.next()), prev: ask(() => music.prev()), play: i => { if (music) music.play(i); else firstTune = i; }, set: v => { wantMusic = v; music?.set(v); }, toggle: () => { if (!music) return (wantMusic = !wantMusic); return (wantMusic = music.toggle()); }, get title() { return music ? music.title : lastTrack?.title || ''; }, get on() { return music ? music.on : wantMusic; }, get track() { return music?.track; }, get list() { return music?.list || []; }, get beat() { return music?.beat || 0; } },
    volume: ({ sfx, music: mu, ambience: am } = {}) => { if (sfx != null) vol.sfx = sfx; if (mu != null) vol.music = mu; if (am != null) vol.ambience = am; if (G) { const t = ctx.currentTime; G.sfx.gain.setTargetAtTime(vol.sfx, t, .03); G.ui.gain.setTargetAtTime(.5 * vol.sfx, t, .03); G.amb.gain.setTargetAtTime(vol.ambience, t, .03); G.musicVol.gain.setTargetAtTime(vol.music, t, .03); } },
    /** For tests and curious eyes. */
    get debug() { return { state: ctx?.state, loops: Object.keys(voices), nodes: music?.nodes || 0, sounds: bufs.size, ctx, out: G?.master }; },
  };
}
