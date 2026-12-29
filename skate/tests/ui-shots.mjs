// Pictures of every screen in several sizes: node tests/ui-shots.mjs <folder> [size name] [screen names]
import fs from 'node:fs'; import { serve, browser } from './ui-serve.mjs';
const [dir, only = '', names = ''] = process.argv.slice(2); fs.mkdirSync(dir, { recursive: true });
const SIZES = { tall: [390, 844, true], wide: [844, 390, true], desk: [1280, 800, false], small: [360, 640, true], low: [800, 360, true], pad: [1024, 768, true] };
const CHOSEN = only && only !== 'all' ? only.split(',') : ['tall', 'wide', 'desk'], go = n => `T.U.open('${n}')`;
const SHOTS = {
  title: '', book: go('book'), bookpage: `T.U.open('book',{id:'360-flip'})`, watch: `T.U.open('book',{id:'stalefish'});document.querySelector('[data-do=watch]').click()`, slots: `T.U.open('book',{id:'heelflip'});document.querySelector('[data-do=slots]').click()`,
  legends: go('legends'), hawk: `T.U.open('legends',{who:'hawk'})`, hawktricks: `T.U.open('legends',{who:'hawk'});document.querySelector('[data-v=tricks]').click()`, nine: `T.U.open('legends',{who:'hawk'});document.querySelector('[data-v=nine]').click()`, skater: `T.U.open('legends',{who:'Rodney Mullen'})`,
  goals: go('goals'), settings: go('settings'), how: go('how'),
  game: `T.U.settings.taught=true;T.U.play();`, combo: `T.U.settings.taught=true;T.U.play();T.fake=1;T.S.mode='grind';T.S.balance=.45;Object.assign(T.rules.hud,{score:48250,base:4350,mult:5,special:.62,live:'Backside tailslide'});T.rules.hud.combo.push({name:'Kickflip',points:300},{name:'Nose manual',points:500},{name:'360 flip to 50-50 grind',points:900},{name:'Heelflip out',points:400});`,
  full: `T.U.settings.taught=true;T.U.play();Object.assign(T.rules.hud,{score:1203750,special:1,message:'Special ready!'});T.S.mode='walk';T.S.board='hand';T.bus.emit('challenge',{name:'First ollie'})`,
  zone: `T.U.settings.taught=true;T.U.play();T.bus.emit('track',{title:'Curb Wax',style:'boom bap'});T.bus.emit('zone',{name:'The kidney bowl'});T.S.mode='air';T.S.ground=null`,
  teach: `T.U.teach()`, pause: `T.U.settings.taught=true;T.U.play();T.bus.emit('track',{title:'Loose Trucks',style:'funk'});T.U.pause()`,
};
const s = await serve(), b = await browser(); let bad = 0;
for (const z of CHOSEN) {
  const [w, h, touch] = SIZES[z];
  for (const n of names ? names.split(',') : Object.keys(SHOTS)) {
    const c = await b.newContext({ viewport: { width: w, height: h }, hasTouch: touch, isMobile: touch, deviceScaleFactor: z === 'desk' ? 1 : 2 }), p = await c.newPage(); p.on('pageerror', e => { bad++; console.log(z, n, 'ERROR', e.message); }); p.on('console', m => { if (m.type() === 'error') { bad++; console.log(z, n, m.text()); } });
    await p.goto(s.url + '/tests/ui-harness.html?fresh' + (n === 'pause' ? '' : '&nopark')); await p.waitForFunction('window.T&&T.ready'); if (SHOTS[n]) await p.evaluate(SHOTS[n]); await p.waitForTimeout(n === 'title' ? 500 : 650); await p.screenshot({ path: `${dir}/${z}-${n}.png` });
    // Anything cut off, too small to touch, or sideways scrolling?
    const r = await p.evaluate(() => { const out = [], W = innerWidth, top = [...document.querySelectorAll('.scr:not(.under)')].pop() || document.getElementById('ui'); for (const e of top.querySelectorAll('button,input')) { const r = e.getBoundingClientRect(); if (!r.width || e.closest('[hidden]')) continue; if (r.height < 43.5 || r.width < 40) out.push(`small ${Math.round(r.width)}x${Math.round(r.height)} ${e.textContent.trim().slice(0, 20) || e.dataset.do}`); if ((r.right > W + 1 || r.left < -1) && !e.closest('.chips,.levels')) out.push(`off the side ${e.textContent.trim().slice(0, 20) || e.dataset.do}`); } if (document.documentElement.scrollWidth > W) out.push('page wider than the screen'); return [...new Set(out)]; }); if (r.length) console.log(z, n, r.slice(0, 6).join(' | '));
    await c.close();
  }
}
await b.close(); s.close(); console.log(bad ? bad + ' errors' : 'no errors');
