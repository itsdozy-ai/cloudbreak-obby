// Takes pictures of a test page that offers window.shot(...): node tools/shots.mjs tests/skater.html out.png "0,0,3,1;90,0,3,1" [size]
import { createRequire } from 'module'; import http from 'http'; import fs from 'fs'; import path from 'path'; import { execSync } from 'child_process';
const { chromium } = createRequire(execSync('npm root -g').toString().trim() + '/')('playwright');
const [, , page, out, views, size = '640x640'] = process.argv, root = path.resolve(import.meta.dirname, '..'), [w, h] = size.split('x').map(Number);
const kinds = { html: 'text/html', js: 'text/javascript', css: 'text/css', jpg: 'image/jpeg', webp: 'image/webp', png: 'image/png' };
const server = http.createServer((q, r) => { const f = path.join(root, decodeURIComponent(q.url.split('?')[0])); if (!f.startsWith(root) || !fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.writeHead(200, { 'content-type': kinds[f.split('.').pop()] || 'application/octet-stream' }); fs.createReadStream(f).pipe(r); }).listen(0);
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] }), p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: +(process.env.SCALE || 1) });
p.on('console', m => /GPU stall|GL_CLOSE/.test(m.text()) || console.log(m.text())); p.on('pageerror', e => console.log('ERROR', e.message));
await p.goto(`http://localhost:${server.address().port}/${page}`); await p.waitForFunction('window.ready', null, { timeout: 60000 });
let i = 0; for (const v of views.split(';')) { console.log(await p.evaluate(a => window.shot(...a), v.split(',').map(x => isNaN(x) ? x : +x))); await p.screenshot({ path: out.replace('.png', `-${i++}.png`) }); }
await b.close(); server.close();
