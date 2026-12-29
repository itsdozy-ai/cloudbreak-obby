// node tests/engine.cjs : shapes, noise and quality steps in Node, then a lost context, turning the screen
// and moving nodes in the browser.
const http = require('http'), fs = require('fs'), path = require('path'), assert = require('assert');
const root = path.join(__dirname, '..');
(async () => {
  const G = await import('../js/engine/shapes.js'), N = await import('../js/engine/noise.js'), { createGovernor, STEPS } = await import('../js/engine/quality.js');
  const ring = Array.from({ length: 24 }, (_, i) => [Math.cos(i / 24 * 6.2832), Math.sin(i / 12 * 6.2832) * 0.2, Math.sin(i / 24 * 6.2832)]);
  const shapes = { plane: G.plane(2, 2, 3, 3), box: G.box([1, 2, 3]), rounded: G.roundedBox([1, 2, 3], 0.2, 3), flatRounded: G.roundedBox([0.2, 0.012, 0.8], 0.006, 2), cyl: G.cylinder(1, 2, 12), cone: G.cylinder(1, 2, 12, { r2: 0 }), tube: G.tube([[0, 0, 0], [0, 1, 0], [1, 2, 0]], 0.1, 8), ring: G.tube(ring, 0.1, 8, { closed: true }), lathe: G.lathe([[0, 0], [1, 0], [1, 1], [0.5, 1.5], [0, 1.5]], 16), sphere: G.sphere(1, 16) };
  for (const [name, m] of Object.entries(shapes)) {
    let ok = 0, all = 0; const P = i => [...m.pos.subarray(i * 3, i * 3 + 3)];
    for (let t = 0; t < m.index.length; t += 3) {
      const [a, b, c] = [0, 1, 2].map(k => P(m.index[t + k])), u = b.map((v, i) => v - a[i]), w = c.map((v, i) => v - a[i]), n = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]];
      if (Math.hypot(...n) < 1e-9) continue; all++; const q = [0, 1, 2].map(k => m.nor[m.index[t] * 3 + k] + m.nor[m.index[t + 1] * 3 + k] + m.nor[m.index[t + 2] * 3 + k]);
      if (n[0] * q[0] + n[1] * q[1] + n[2] * q[2] > 0) ok++;
    }
    assert(all && ok === all, `${name}: ${all - ok} of ${all} triangles are inside out`); assert(m.nor.every(Number.isFinite) && m.pos.every(Number.isFinite), name + ' has bad numbers');
    for (let i = 0; i < m.nor.length; i += 3) assert(Math.abs(Math.hypot(m.nor[i], m.nor[i + 1], m.nor[i + 2]) - 1) < 1e-3, name + ' normal length');
  }
  const mm = G.merge([G.paint(shapes.box, [1, 0, 0]), shapes.sphere]); assert(mm.index.length === shapes.box.index.length + shapes.sphere.index.length && mm.color.length === mm.pos.length / 3 * 4);
  for (const f of [(x, y) => N.grad2(x, y, 1, 5), (x, y) => N.value2(x, y, 1, 5), (x, y) => N.fbm2(x, y, { period: 5 }), (x, y) => N.cell2(x, y, 1, 5).near]) for (let i = 0; i < 40; i++) { const x = i * 0.37, y = i * 0.71; assert(Math.abs(f(x, y) - f(x + 5, y - 5)) < 1e-6, 'noise must repeat'); }
  // the governor
  const run = (g, ms, sec) => { let n = 0, f = typeof ms === 'function' ? ms : () => ms; for (let t = 0; t < sec * 1000;) { const d = f(g); t += d; if (g.tick(d)) n++; } return n; };
  let g = createGovernor({ step: 4 }); run(g, 16.7, 60); assert(g.step === STEPS.length - 1, 'climbs when smooth');
  g = createGovernor({ step: 6 }); let ch = run(g, G => STEPS[G.step].scale > 0.8 ? 25 : 16.7, 120); assert(STEPS[g.step].scale <= 0.8, 'settles low'); assert(ch < 12, 'changes are rare: ' + ch); console.log('governor: busy phone settles at', g.step, 'after', ch, 'changes in 2 minutes');
  g = createGovernor({ step: 5 }); ch = run(g, 33.3, 30); assert(g.step === 5, 'a phone held to 30 keeps its sharpness, got ' + g.step); assert(ch <= 5);
  console.log('node part ok');

  const { chromium } = require(process.env.PLAYWRIGHT || '/opt/node22/lib/node_modules/playwright'), types = { '.html': 'text/html', '.js': 'text/javascript' };
  const srv = http.createServer((q, r) => fs.readFile(path.join(root, q.url.split('?')[0]), (e, d) => { r.writeHead(e ? 404 : 200, { 'content-type': types[path.extname(q.url.split('?')[0])] || 'text/plain' }); r.end(d || ''); }));
  await new Promise(r => srv.listen(0, r)); const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  try {
    const p = await b.newPage({ viewport: { width: 480, height: 270 } }); const bad = []; p.on('pageerror', e => bad.push(e.stack)); p.on('console', m => { if (m.type() === 'error') bad.push(m.text()); });
    await p.goto(`http://localhost:${srv.address().port}/tests/engine.html?t=0&clean&quality=mid`); await p.waitForFunction('window.ready');
    const pix = () => p.evaluate(() => { draw(3, 0, 'all'); draw(3, 0, 'all'); E.dust.clear(); draw(3, 0, 'all'); const c = document.createElement('canvas'); c.width = 64; c.height = 36; const x = c.getContext('2d'); x.drawImage(E.canvas, 0, 0, 64, 36); return { px: [...x.getImageData(0, 0, 64, 36).data], err: E.check(), n: E.errors.length }; });
    await p.evaluate(() => { E.dust.burst = () => {}; return E.prepare(); });
    const one = await pix(); assert(!one.err.length && !one.n, 'gl errors ' + one.err);
    await p.evaluate(() => new Promise(r => { const x = E.gl.getExtension('WEBGL_lose_context'); E.onRestored = r; x.loseContext(); setTimeout(() => { draw(3, 0, 'all'); x.restoreContext(); }, 200); }));
    const two = await pix(); assert(!two.err.length && !two.n, 'gl errors after restore ' + two.err); const diff = Math.max(...one.px.map((v, i) => Math.abs(v - two.px[i]))); assert(diff <= 2, 'picture differs after a lost context by ' + diff);
    await p.setViewportSize({ width: 270, height: 480 }); await p.waitForTimeout(100); const three = await p.evaluate(() => { draw(3, 0, 'all'); return [E.canvas.width, E.canvas.height, E.stats.width, E.check()]; }); assert(three[0] === 270 && three[1] === 480 && !three[3].length, 'turning the screen ' + three);
    const four = await p.evaluate(() => { E.setQuality('low'); draw(3, 0, 'all'); draw(3, 0, 'all'); const l = E.line([[0, 0, 0], [0, 1, 0]]); draw(3); l.set([[0, 0, 0], [1, 1, 0]]); draw(3); l.remove(); draw(3); return [E.check(), E.errors.length, E.stats.samples, E.project([0.4, 0.55, -1])]; }); assert(!four[0].length && !four[1], 'low quality ' + four);
    console.log('after losing the context the picture differs by at most', diff, '| turned', three.slice(0, 3).join(), '| low samples', four[2], '| middle of the view at', four[3].map(Math.round).join()); assert(!bad.length, bad.join('\n')); console.log('browser part ok');
  } finally { await b.close(); srv.close(); }
})().catch(e => { console.error(e); process.exitCode = 1; });
