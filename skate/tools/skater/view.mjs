// Draws the parts of the character model to a picture, to check them by eye while building.
//   node view.mjs parts.json out.png "yaw,pitch,distance,targetY[,targetX,targetZ];..." [size]
// parts.json: [{pos,nor,uv,index,texture?,color?}], files as raw numbers beside it.
import { createRequire } from 'module'; import fs from 'fs'; import path from 'path'; import { execSync } from 'child_process';
const require = createRequire(execSync('npm root -g').toString().trim() + '/'); const { chromium } = require('playwright');
const [, , file, out, views, size = 600] = process.argv; const dir = path.dirname(file);
const parts = JSON.parse(fs.readFileSync(file)).map(p => ({ ...p, ...Object.fromEntries(['pos', 'nor', 'uv', 'index'].filter(k => p[k]).map(k => [k, fs.readFileSync(path.join(dir, p[k])).toString('base64')])), texture: p.texture && 'data:image/png;base64,' + fs.readFileSync(path.join(dir, p.texture)).toString('base64') }));
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const list = views.split(';').map(v => v.split(',').map(Number)), cols = Math.min(4, list.length), rowsN = Math.ceil(list.length / cols);
const page = await browser.newPage({ viewport: { width: cols * size, height: rowsN * size } }); page.on('console', m => console.log(m.text())); page.on('pageerror', e => console.log(e));
await page.setContent('<body style="margin:0"><canvas id=c style="display:block">');
await page.evaluate(async ({ parts, list, cols, rowsN, size }) => {
  const c = document.getElementById('c'); c.width = cols * size; c.height = rowsN * size; const g = c.getContext('webgl2', { antialias: true, preserveDrawingBuffer: true });
  const sh = (t, s) => { const o = g.createShader(t); g.shaderSource(o, s); g.compileShader(o); const l = g.getShaderInfoLog(o); if (l) console.log(l); return o; };
  const p = g.createProgram(); g.attachShader(p, sh(g.VERTEX_SHADER, `#version 300 es
  in vec3 P,N;in vec2 U;uniform mat4 V;out vec3 n,w;out vec2 u;void main(){n=N;u=U;w=P;gl_Position=V*vec4(P,1.);}`));
  g.attachShader(p, sh(g.FRAGMENT_SHADER, `#version 300 es
  precision highp float;in vec3 n,w;in vec2 u;uniform sampler2D T;uniform vec4 C;uniform vec3 E;uniform float flatShade,cut;out vec4 o;
  void main(){vec3 N=normalize(n);vec4 t=texture(T,u);if(t.a<cut)discard;vec3 a=pow(t.rgb*C.rgb,vec3(2.2));vec3 v=normalize(E-w);if(dot(N,v)<0.&&cut>0.)N=-N;
  vec3 L=normalize(vec3(.55,.6,.65));float d=max(dot(N,L)*.8+.2,0.);vec3 h=normalize(L+v);vec3 c=a*(d*vec3(1.7,1.55,1.35)+mix(vec3(.28,.25,.24),vec3(.5,.55,.65),N.y*.5+.5))+pow(max(dot(N,h),0.),30.)*.12*C.a;o=vec4(pow(c/(1.+c*.25),vec3(1./2.2)),1.);}`)); g.linkProgram(p); g.useProgram(p);
  const dec = (b, T) => new T(Uint8Array.from(atob(b), x => x.charCodeAt(0)).buffer);
  const ms = []; for (const q of parts) {
    const a = g.createVertexArray(); g.bindVertexArray(a);
    for (const [k, n, s] of [['pos', 'P', 3], ['nor', 'N', 3], ['uv', 'U', 2]]) { const l = g.getAttribLocation(p, n); if (!q[k] || l < 0) continue; g.bindBuffer(g.ARRAY_BUFFER, g.createBuffer()); g.bufferData(g.ARRAY_BUFFER, dec(q[k], Float32Array), g.STATIC_DRAW); g.enableVertexAttribArray(l); g.vertexAttribPointer(l, s, g.FLOAT, false, 0, 0); }
    g.bindBuffer(g.ELEMENT_ARRAY_BUFFER, g.createBuffer()); const ix = dec(q.index, Uint32Array); g.bufferData(g.ELEMENT_ARRAY_BUFFER, ix, g.STATIC_DRAW);
    const t = g.createTexture(); g.bindTexture(g.TEXTURE_2D, t); if (q.texture) { const im = new Image(); im.src = q.texture; await im.decode(); g.texImage2D(g.TEXTURE_2D, 0, g.RGBA, g.RGBA, g.UNSIGNED_BYTE, im); g.generateMipmap(g.TEXTURE_2D); } else g.texImage2D(g.TEXTURE_2D, 0, g.RGBA, 1, 1, 0, g.RGBA, g.UNSIGNED_BYTE, new Uint8Array([255, 255, 255, 255]));
    ms.push({ a, t, n: ix.length, c: [...(q.color || [1, 1, 1]), q.shine ?? 1], cut: q.cut || 0 }); }
  g.enable(g.DEPTH_TEST); g.clearColor(.55, .62, .7, 1); g.clear(g.COLOR_BUFFER_BIT | g.DEPTH_BUFFER_BIT);
  list.forEach(([yaw, pitch, dist, ty, tx = 0, tz = 0], i) => {
    g.viewport(i % cols * size, (rowsN - 1 - (i / cols | 0)) * size, size, size); yaw *= Math.PI / 180; pitch *= Math.PI / 180;
    const d = [Math.sin(yaw) * Math.cos(pitch), Math.sin(pitch), Math.cos(yaw) * Math.cos(pitch)], e = [tx + d[0] * dist, ty + d[1] * dist, tz + d[2] * dist];
    const z = d, x = [Math.cos(yaw), 0, -Math.sin(yaw)], y = [z[1] * x[2] - z[2] * x[1], z[2] * x[0] - z[0] * x[2], z[0] * x[1] - z[1] * x[0]], dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
    const f = 1 / Math.tan(.22), n = dist * .2, r = dist * 3, A = (r + n) / (n - r), B = 2 * r * n / (n - r), v = [x, y, z], t = v.map(q => -dot(q, e));
    const M = []; for (let k = 0; k < 4; k++) { const q = k < 3 ? [x[k], y[k], z[k]] : t; M.push(q[0] * f, q[1] * f, q[2] * A + (k == 3 ? B : 0), -q[2]); }
    g.uniformMatrix4fv(g.getUniformLocation(p, 'V'), false, M); g.uniform3fv(g.getUniformLocation(p, 'E'), e);
    for (const m of ms) { g.bindVertexArray(m.a); g.bindTexture(g.TEXTURE_2D, m.t); g.uniform4fv(g.getUniformLocation(p, 'C'), m.c); g.uniform1f(g.getUniformLocation(p, 'cut'), m.cut); g.drawElements(g.TRIANGLES, m.n, g.UNSIGNED_INT, 0); } });
}, { parts, list, cols, rowsN, size: +size });
await page.locator('#c').screenshot({ path: out }); await browser.close();
