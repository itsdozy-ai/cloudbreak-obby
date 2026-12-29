// The player: gets the notes of a tune made in the background, then sets them going a little ahead of time.
// Live work is only playing back short recordings, so a phone hardly notices.
import { songAt, TRACKS } from './songs.js';
import { sampleFor, INST } from './instruments.js';
import { SR } from './dsp.js';

/** Which samples a tune needs, in the order they are first heard. */
export function needs(song) { const seen = new Map(); seen.set('room:' + song.room, { name: 'room', note: song.room }); for (const e of song.events) { const s = sampleFor(e.i, e.n); e.key = s.key; e.rate = s.rate; if (!seen.has(s.key)) seen.set(s.key, { name: e.i, note: s.note, at: e.t }); } return seen; }
export function toBuffer(ctx, ch) { const b = ctx.createBuffer(ch.length, ch[0].length, SR); ch.forEach((x, i) => b.getChannelData(i).set(x)); return b; }

/** The desk for one tune: a place for each instrument, an echo room, and the pump that lets the kick through. */
export function desk(ctx, song, kit, out) {
  const master = ctx.createGain(), dry = {}, nodes = [master]; master.connect(out);
  const room = ctx.createConvolver(); room.normalize = false; room.buffer = kit.get('room:' + song.room); const wet = ctx.createGain(); wet.gain.value = song.wet; room.connect(wet); wet.connect(master); nodes.push(room, wet);
  let pump = null; if (song.duck) { pump = ctx.createGain(); pump.connect(master); nodes.push(pump); }
  let tape = null; if (song.wobble) { // an old tape machine: the pitch drifts a hair
    tape = ctx.createDelay(.1); tape.delayTime.value = .012; const o = ctx.createOscillator(), g = ctx.createGain(); o.frequency.value = .55; g.gain.value = .0011 * song.wobble; o.connect(g); g.connect(tape.delayTime); o.start(); tape.connect(pump || master); nodes.push(tape, o, g);
  }
  for (const [name, [g, pan = 0, send = 0, soft = 0]] of Object.entries(song.mix)) {
    const to = soft ? tape || pump || master : master; let into = to;
    if (pan && ctx.createStereoPanner) { into = ctx.createStereoPanner(); into.pan.value = pan; into.connect(to); nodes.push(into); }
    let s = null; if (send) { s = ctx.createGain(); s.gain.value = send; s.connect(room); nodes.push(s); }
    dry[name] = { g, into, send: s };
  }
  return { master, dry, pump, nodes, stop() { for (const n of nodes) { try { n.stop?.(); } catch {} n.disconnect(); } } };
}
/** Sets one note going. Returns the source, so that it can be stopped. */
export function play(ctx, song, kit, D, e, t) {
  const b = kit.get(e.key), M = D.dry[e.i]; if (!b || !M) return null;
  const src = ctx.createBufferSource(), g = ctx.createGain(), I = INST[e.i]; src.buffer = b; src.playbackRate.value = e.rate;
  const v = M.g * e.v; g.gain.value = v; src.connect(g); g.connect(M.into); if (M.send) g.connect(M.send);
  src.start(t); const full = b.duration / e.rate; let end = full;
  if (I.rel && e.d + I.rel < full) { g.gain.setValueAtTime(v, t + e.d); g.gain.setTargetAtTime(0, t + e.d, I.rel / 3); end = e.d + I.rel * 1.6; src.stop(t + end); }
  else if (e.i === 'crackle' && e.d < full) { end = e.d; src.stop(t + end); }
  if (D.pump && e.i.startsWith('kick')) { const p = D.pump.gain; p.setTargetAtTime(1 - song.duck * e.v, t, .008); p.setTargetAtTime(1, t + .07, .09); }
  src.onended = () => { g.disconnect(); src.disconnect(); };
  return src;
}
/** Level of each finished mix, so that no tune jumps out (measured, see tests/audio-render.mjs). */
export const TRIM = [.66, .44, .67, .46, .47, .69];

export function createMusic({ ctx, out, make, onTrack }) {
  const kits = new Map(); let on = true, at = 0, playing = null, timer = 0, gen = 0, wait = null;
  async function kitFor(i) { // one tune's recordings; the latest two are kept
    if (kits.has(i)) return kits.get(i);
    const kit = new Map(), job = { kit, ready: null }; kits.set(i, job);
    job.ready = (async () => { const song = songAt(i); for (const [key, n] of needs(song)) { if (kits.get(i) !== job) return kit; kit.set(key, toBuffer(ctx, await make(n.name, n.note))); } return kit; })();
    return job;
  }
  const trim = keep => { for (const k of [...kits.keys()]) if (!keep.includes(k)) kits.delete(k); };
  function halt(soft = .12) { if (!playing) return; const p = playing; playing = null; clearInterval(timer); const g = p.desk.master.gain, t = ctx.currentTime; g.cancelScheduledValues(t); g.setValueAtTime(g.value, t); g.linearRampToValueAtTime(0, t + soft); setTimeout(() => { for (const s of p.live) try { s.stop(); } catch {} p.desk.stop(); }, soft * 1000 + 60); }
  async function begin(i, quiet) {
    const my = ++gen; halt(); at = (i + TRACKS.length) % TRACKS.length; if (!on) return;
    if (!quiet) onTrack?.(TRACKS[at]); wait = at;
    const job = await kitFor(at); await job.ready; if (my !== gen || !on) return; wait = null; trim([at]);
    const song = songAt(at), D = desk(ctx, song, job.kit, out); D.master.gain.value = TRIM[at];
    const p = playing = { song, desk: D, t0: ctx.currentTime + .15, i: 0, live: new Set(), kit: job.kit }; tick(p); clearInterval(timer); timer = setInterval(() => tick(p), 60);
    let next = (at + 1) % TRACKS.length; setTimeout(() => { if (my === gen && on) kitFor(next); }, 25000); // get the next one ready while this one plays
  }
  function tick(p) {
    if (p !== playing || ctx.state !== 'running') return;
    const now = ctx.currentTime, E = p.song.events, until = now + .35;
    while (p.i < E.length && p.t0 + E[p.i].t < until) { const e = E[p.i++], t = p.t0 + e.t; if (t < now - .05) continue; const s = play(ctx, p.song, p.kit, p.desk, e, Math.max(now, t)); if (s) { p.live.add(s); const f = s.onended; s.onended = () => { f(); p.live.delete(s); }; } }
    if (now > p.t0 + p.song.length + 1.6) begin(at + 1);
  }
  return {
    start: () => { if (!playing && wait === null) begin(at); },
    next: () => { on = true; begin(at + 1); }, prev: () => { on = true; begin(playing && ctx.currentTime - playing.t0 > 6 ? at : at - 1); },
    play: i => { on = true; begin(i); }, toggle: () => { on = !on; if (on) begin(at); else { gen++; wait = null; halt(.3); } return on; }, set: v => { if (v !== on) { on = v; if (v) begin(at); else { gen++; wait = null; halt(.3); } } },
    get on() { return on; }, get index() { return at; }, get title() { return on ? TRACKS[at].title : 'Music off'; }, get track() { return { ...TRACKS[at], on, index: at, loading: wait !== null }; }, get list() { return TRACKS; },
    /** Live nodes, for checking the load. */
    get nodes() { return playing ? playing.desk.nodes.length + playing.live.size * 2 : 0; },
    /** Seconds into the tune and the beat, for anything that wants to nod along. */
    get beat() { return playing ? (ctx.currentTime - playing.t0) * playing.song.bpm / 60 : 0; },
  };
}
