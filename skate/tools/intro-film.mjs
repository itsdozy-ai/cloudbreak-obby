// The opening scene as pictures: node tests/play.mjs <folder> 960x540 tools/intro-film.mjs     FPS=30 FROM=0 TO=99 EVERY=1
import fs from 'node:fs';
export default async ({ page, go }) => {
  await go(.3); const { FPS = 30, FROM = 0, TO = 99, EVERY = 1, OUT } = process.env; fs.mkdirSync(OUT, { recursive: true });
  await page.evaluate(async () => { document.getElementById('load')?.remove(); document.getElementById('ui').style.display = 'none'; game.E.setQuality('high');
    const { createPlay } = await import('/js/play/index.js'), { createIntro } = await import('/js/play/intro.js'), { createSkater, loadSkater } = await import('/js/skater/index.js'), { buildPark } = await import('/js/park/index.js');
    const G = createPlay({ park: buildPark() }), it = window.it = createIntro(G), g = game, sk = createSkater(g.E, await loadSkater('assets/')); g.E.contacts(new Float32Array(0), 0); let wheel = 0;
    for (const k of ['sk', 'skater', 'me', 'body']) if (g[k] && g[k].show) g[k].show(false);
    window.film = (dt, draw) => { it.aspect = innerWidth / innerHeight; it.frame(dt); const v = it.view; sk.setPose(it.pose, dt, it.wheel - wheel, 0); if (sk.smile) sk.smile(it.smile); wheel = it.wheel; if (draw) g.E.render({ eye: v.eye, at: v.at, up: v.up, fovY: v.fovY, near: .05, far: 600, focus: v.focus }, dt, 1); return { over: it.over, stage: it.stage, shot: it.shot }; };
    window.film(1e-6, true); window.film(1e-6, true); });
  let i = 0, n = 0, title = false; for (let t = 0; t < +TO; t += 1 / FPS, i++) { const draw = t >= +FROM && i % +EVERY === 0, r = await page.evaluate(([dt, d]) => window.film(dt, d), [1 / FPS, draw]); if (draw) { await page.screenshot({ path: `${OUT}/${String(n++).padStart(4, '0')}.jpg`, type: 'jpeg', quality: 92 }); if (process.env.SAY) console.log(n - 1, t.toFixed(2), r.stage, r.shot); } if (r.over) { if (process.env.TITLE && !title) { title = true; await page.evaluate(() => it.title()); } else if (!title) break; } }
};
