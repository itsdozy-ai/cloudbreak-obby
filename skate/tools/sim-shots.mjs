// Pictures of the skating, frame by frame: node tools/sim-shots.mjs <scene> <folder> [WxH]
import { serve, browser } from '../tests/ui-serve.mjs';
import { mkdirSync } from 'node:fs';
/** at: spawn, or pos/yaw/v. keys(t, S): text of a function run in the page. shots: [from, to, step] in seconds. */
export const SCENES = {
  vert: { spawn: 6, v: 11.5, keys: `(t,S)=>({y:1,x:S.mode==='air'&&S.air.t>.1&&S.air.t<.9?-1:0,grab:S.mode==='air'&&S.air.t>.3&&S.air.left>.4})`, shots: [0.4, 3.2, 0.2] },
  plain: { spawn: 6, v: 10.5, keys: `()=>({y:1})`, shots: [0.4, 3.2, 0.2] },
  push: { spawn: 9, keys: `()=>({y:1})`, shots: [0.2, 3, 0.2] },
  flip: { spawn: 9, v: 4, keys: `(t)=>({y:1,flip:t>.5&&t<.56})`, shots: [0.45, 1.4, 0.0667] },
  pool: { spawn: 2, keys: `()=>({y:1,x:.25})`, shots: [2, 9, 0.5] },
  tower: { spawn: 0, keys: `()=>({y:1})`, shots: [3, 11, 0.5] },
  bail: { spawn: 6, v: 11, keys: `(t,S)=>({y:1,x:S.air&&S.air.t>.2?.6:0,ollie:t>.1&&t<.2})`, shots: [1.2, 6.6, 0.3], level: 'real' },
  street: { pos: [-10, 0, 0], keys: `t=>({})`, shots: [0, 1, 0.5] },
};
const [, , name = 'vert', dir = '/tmp', size = '640x400'] = process.argv, s = SCENES[name], [w, h] = size.split('x').map(Number); mkdirSync(dir, { recursive: true });
const srv = await serve(), b = await browser(), p = await b.newPage({ viewport: { width: w, height: h } }); p.on('pageerror', e => console.error('page:', e.message)); p.on('console', m => m.type() === 'error' && console.error(m.text()));
try {
  await p.goto(`${srv.url}/tools/sim-debug.html?live=0&spawn=${s.spawn || 0}`); await p.waitForFunction('window.ready', null, { timeout: 180000 });
  await p.evaluate(o => { if (o.level) sim.set({ assists: o.level }); if (o.pos) place(o.pos, o.yaw, o.v); else if (o.v) sim.m.v = o.v; }, { ...s, keys: 0 });
  const [a, z, d] = s.shots; let i = 0, n = 0;
  for (let t = a; t <= z + 1e-6; t += d, n++) {
    const to = Math.round(t * 60); await p.evaluate(({ i, to, k }) => { const f = eval(k); for (; i < to; i++) frame(input(f(i / 60, S)), 1 / 60, i > to - 2); }, { i, to, k: s.keys }); i = to;
    await p.screenshot({ path: `${dir}/${name}-${String(n).padStart(2, '0')}.png` });
  }
  console.log(n, 'pictures', JSON.stringify(await p.evaluate(() => E.stats)));
} finally { await b.close(); srv.close(); }
