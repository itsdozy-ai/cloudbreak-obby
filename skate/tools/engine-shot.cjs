// Pictures of the engine test: node tools/engine-shot.cjs <outDir> view1,view2 [quality] [width] [height] [ratio]
const http = require('http'), fs = require('fs'), path = require('path');
const { chromium } = require(process.env.PLAYWRIGHT || '/opt/node22/lib/node_modules/playwright');
const root = path.join(__dirname, '..'), [, , out = '/tmp', views = 'all', quality = 'high', W = 1280, H = 720, D = 1] = process.argv;
const types = { '.html': 'text/html', '.js': 'text/javascript' };
const srv = http.createServer((q, r) => { const f = path.join(root, decodeURIComponent(q.url.split('?')[0])); fs.readFile(f, (e, d) => { if (e) { r.writeHead(404); r.end(); } else { r.writeHead(200, { 'content-type': types[path.extname(f)] || 'application/octet-stream' }); r.end(d); } }); });
srv.listen(0, async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  let bad = 0;
  try {
    const p = await b.newPage({ viewport: { width: +W, height: +H }, deviceScaleFactor: +D });
    p.on('console', m => { if (m.type() !== 'log' && !/GPU stall|swiftshader/i.test(m.text())) { bad++; console.log(m.type(), m.text().slice(0, 3000)); } }); p.on('pageerror', e => { bad++; console.log('PAGE ERROR', e.stack.slice(0, 1500)); });
    await p.goto(`http://localhost:${srv.address().port}/tests/engine.html?t=0&clean&quality=${quality}`); await p.waitForFunction('window.ready', null, { timeout: 60000 });
    fs.mkdirSync(out, { recursive: true });
    for (const v of views.split(',')) {
      const r = await p.evaluate(async v => { const c0 = performance.now(); for (let i = 0; i < 9; i++) draw(8 + i / 60, 1 / 60, v); const px = new Uint8Array(4); E.gl.readPixels(0, 0, 1, 1, E.gl.RGBA, E.gl.UNSIGNED_BYTE, px); const ms = (performance.now() - c0) / 9; draw(8.15, 1 / 60, v); const url = E.canvas.toDataURL('image/png'); return { url, err: E.check(), st: E.stats, n: E.errors.length, ms }; }, v);
      fs.writeFileSync(path.join(out, v + '.png'), Buffer.from(r.url.split(',')[1], 'base64'));
      const s = r.st; console.log(v, 'gl errors', r.err.join() || 'none', `${s.width}x${s.height} calls ${s.calls}+${s.shadowCalls} tris ${s.tris}+${s.shadowTris} ${r.ms.toFixed(0)}ms samples ${s.samples} hdr ${s.hdr}`); if (r.err.length || r.n) bad++;
    }
  } catch (e) { bad++; console.log(e); } finally { await b.close(); srv.close(); process.exitCode = bad ? 1 : 0; }
});
