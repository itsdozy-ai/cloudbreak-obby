// Plays every tune into a file as fast as the machine can, for measuring: node tests/audio-render.mjs <folder> [tune numbers]
import fs from 'node:fs'; import { serve, browser } from './ui-serve.mjs';
const [dir, ...which] = process.argv.slice(2); fs.mkdirSync(dir, { recursive: true });
const s = await serve(), b = await browser(), p = await b.newPage(); p.on('pageerror', e => console.log('page', e.message)); p.on('console', m => console.log(m.text()));
await p.goto(s.url + '/tests/ui-blank.html');
await p.exposeFunction('save', (name, b64) => fs.appendFileSync(`${dir}/${name}.f32`, Buffer.from(b64, 'base64')));
for (const i of which.length ? which.map(Number) : [0, 1, 2, 3, 4, 5]) {
  const title = await p.evaluate(async i => {
    const { songAt } = await import('/js/audio/songs.js'), M = await import('/js/audio/music.js'), { makeNote } = await import('/js/audio/instruments.js');
    const song = songAt(i), ctx = new OfflineAudioContext(2, Math.ceil((song.length + 2) * 44100), 44100), kit = new Map();
    for (const [k, n] of M.needs(song)) kit.set(k, M.toBuffer(ctx, makeNote(n.name, n.note)));
    const D = M.desk(ctx, song, kit, ctx.destination); D.master.gain.value = M.TRIM[i]; let live = 0;
    let next = 0; const feed = t => { while (next < song.events.length && song.events[next].t < t + 2.5) { const e = song.events[next++]; M.play(ctx, song, kit, D, e, e.t + .05); } }; feed(0);
    for (let t = 2; t < song.length; t += 2) ctx.suspend(t).then(() => { feed(t); ctx.resume(); }); // a little at a time, as in the game
    const ends = []; for (const e of song.events) { const f = kit.get(e.key).duration / e.rate; ends.push([e.t, Math.min(f, e.d + .3)]); }
    for (let t = 0; t < song.length; t += .5) { let n = 0; for (const [a, d] of ends) if (a <= t && a + d > t) n++; live = Math.max(live, n * 2 + D.nodes.length); }
    const r = await ctx.startRendering(), name = `song${i}`;
    for (const ch of [0, 1]) { const x = new Uint8Array(r.getChannelData(ch).buffer); for (let o = 0; o < x.length; o += 3e6) { let q = ''; const c = x.subarray(o, o + 3e6); for (let j = 0; j < c.length; j += 32768) q += String.fromCharCode(...c.subarray(j, j + 32768)); await save(name + '_' + ch, btoa(q)); } }
    return song.title + ': busiest moment ' + live + ' nodes, sections ' + song.marks.map(m => m[0] + '@' + song.barTime(m[1]).toFixed(1)).join(' ');
  }, i); console.log(title);
}
await b.close(); s.close();
