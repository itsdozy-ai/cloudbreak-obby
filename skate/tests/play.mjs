// Plays the whole game in a browser without waiting for real time, and takes pictures of it.
//   node tests/play.mjs <folder for pictures> <WxH> <script.mjs>     the script gets {page, go, shot, state, tap}
import { serve, browser } from './ui-serve.mjs'; import path from 'node:path';
const [, , out, size = '960x540', script] = process.argv, [w, h] = size.split('x').map(Number);
const s = await serve(), b = await browser(), touch = process.env.TOUCH === '1', c = await b.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: +(process.env.SCALE || 1), hasTouch: touch, isMobile: touch }), page = await c.newPage();
page.on('console', m => /GPU stall|GL_CLOSE|GroupMarker/.test(m.text()) || console.log(`[${m.type()}]`, m.text())); page.on('pageerror', e => console.log('ERROR', e.stack));
const t0 = Date.now(); await page.goto(`${s.url}/index.html?test`); await page.waitForFunction(() => document.body.classList.contains('ready') || document.body.classList.contains('failed'), null, { timeout: 240000 }); console.log('loaded in', ((Date.now() - t0) / 1000).toFixed(1), 's');
await page.evaluate(() => {
  const g = window.game, N = ['ollie', 'flip', 'grab', 'grind', 'board', 'stanceKey', 'special', 'camera', 'pause', 'respawn']; let old = {}; window.keys = null; const real = g.input.update.bind(g.input), draw = g.E.render;
  g.log = []; g.bus.on('*', (d, n) => { if (!/joint|footstep|track|ui/.test(n)) g.log.push([+g.S.time.toFixed(2), n, d?.def?.name || d?.name || d?.cause || d?.quality || '']); });
  g.input.update = dt => { if (!window.keys) return real(dt); real(dt); const k = window.keys, I = { x: 0, y: 0, cx: 0, cy: 0, pressed: {}, released: {}, ...k }; for (const n of N) { I[n] = !!k[n]; I.pressed[n] = I[n] && !old[n]; I.released[n] = !I[n] && !!old[n]; } old = Object.fromEntries(N.map(n => [n, I[n]])); const a = Math.atan2(I.x, I.y); I.dir = Math.hypot(I.x, I.y) < .4 ? 0 : 1 + ((Math.round(a / (Math.PI / 4)) + 8) % 8); return I; };
  // Runs t seconds of the game with these keys held; only the last picture is drawn.
  window.go = (t, k = {}, dt = 1 / 60) => { window.keys = k; const n = Math.max(1, Math.round(t / dt)); for (let i = 0; i < n; i++) { g.E.render = i < n - 1 ? () => {} : draw; g.frame(dt); } g.E.render = draw; };
  window.state = () => { const S = g.S; return { t: +S.time.toFixed(2), mode: S.mode, board: S.board, pos: S.pos.map(v => +v.toFixed(2)), speed: +S.speed?.toFixed(2), trick: S.trick?.def?.name, hold: S.hold?.def?.name, grind: S.grind?.def?.name, stage: S.mode === 'bail' ? g.R.stage : undefined }; };
});
let n = 0; const kit = { page, go: (t, k, dt) => page.evaluate(([t, k, dt]) => { window.go(t, k, dt); return window.state(); }, [t, k, dt]), state: () => page.evaluate(() => window.state()), shot: async name => { const f = path.join(out, `${String(n++).padStart(2, '0')}-${name}.png`); await page.screenshot({ path: f }); return f; }, log: () => page.evaluate(() => window.game.log.splice(0)), play: async () => { await page.evaluate(() => { try { localStorage.clear(); } catch {} window.game.ui.settings.taught = true; }); await page.evaluate(() => [...document.querySelectorAll('[data-do=play]')][0].click()); } };
try { await (await import(path.resolve(script))).default(kit); } catch (e) { console.log('SCRIPT', e.stack); } await b.close(); s.close();
