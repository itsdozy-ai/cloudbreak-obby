// Title, pause, challenges, settings and how to play.
import { word } from './letters.js'; import { logo, ICON, sign, boardSide, arrow } from './art.js';
import { esc, frame, sticker, item, icon, num } from './kit.js';

export function createTitle(ui) {
  return { name: 'title', html: () => `<div class="title"><div class="t-logo">${logo()}</div><nav class="t-menu">${item('Play', 'play', 'big')}<div class="t-more">${item('Trick book', 'go', '', 'data-v="book"')}${item('Challenges', 'go', '', 'data-v="goals"')}${item('Legends', 'go', '', 'data-v="legends"')}${item('How to play', 'go', '', 'data-v="how"')}${item('Settings', 'go', '', 'data-v="settings"')}</div></nav></div>`,
    open() {}, do: { play: () => ui.play(), go: b => ui.go(b.dataset.v) } };
}

/** The park from above, with a pin for every place to start from. */
function drawMap(cv, park, S, picked, css) {
  const m = park?.parkMap ? (typeof park.parkMap === 'function' ? park.parkMap() : park.parkMap) : null, b = m?.bounds || park?.bounds || [-30, -30, 30, 30], g = cv.getContext('2d'), k = Math.min(2, window.devicePixelRatio || 1), W = cv.clientWidth, H = cv.clientHeight; if (!W || !H) return null;
  cv.width = W * k; cv.height = H * k; g.scale(k, k); const pad = 18, w = b[2] - b[0], d = b[3] - b[1], turn = (W > H) !== (w > d), s = Math.min((W - pad * 2) / (turn ? d : w), (H - pad * 2) / (turn ? w : d)), cx = (b[0] + b[2]) / 2, cz = (b[1] + b[3]) / 2;
  // Seen from above with +Z up the page, -X is on the right.
  const P = (x, z) => turn ? [W / 2 + (z - cz) * s, H / 2 + (x - cx) * s] : [W / 2 - (x - cx) * s, H / 2 - (z - cz) * s];
  const path = (pts, close) => { g.beginPath(); pts.forEach((p, i) => { const q = P(p[0], p.length > 2 ? p[2] : p[1]); i ? g.lineTo(...q) : g.moveTo(...q); }); if (close) g.closePath(); };
  if (m?.draw) { g.save(); m.draw(g, P, s); g.restore(); }
  else {
    const heat = h => h > .05 ? `hsl(38 ${20 + Math.min(1, h / 3) * 40}% ${74 - Math.min(1, h / 3) * 26}%)` : h < -.05 ? `hsl(174 ${18 + Math.min(1, -h / 3) * 45}% ${66 - Math.min(1, -h / 3) * 34}%)` : '#d9cfba';
    for (const a of m?.areas || m?.shapes || m?.polys || []) { const pts = a.pts || a.poly || a.points; if (!pts) continue; path(pts, true); g.fillStyle = a.color && typeof a.color === 'string' ? a.color : heat(a.h ?? a.height ?? 0); g.fill(); g.strokeStyle = 'rgba(20,19,17,.35)'; g.lineWidth = 1; g.stroke(); }
    if (!(m?.areas || m?.shapes || m?.polys)) { g.fillStyle = '#d9cfba'; const a = P(b[0], b[1]), c = P(b[2], b[3]); g.fillRect(Math.min(a[0], c[0]), Math.min(a[1], c[1]), Math.abs(a[0] - c[0]), Math.abs(a[1] - c[1])); for (const z of park?.zones || []) { if (!z.box) continue; const q = z.box, A = P(q[0], q[2]), C = P(q[3], q[5]); g.fillStyle = 'rgba(24,169,153,.16)'; g.fillRect(Math.min(A[0], C[0]), Math.min(A[1], C[1]), Math.abs(A[0] - C[0]), Math.abs(A[1] - C[1])); } }
    for (const e of m?.edges || park?.edges || []) { path(e.pts || e, e.closed); g.strokeStyle = e.type === 'rail' ? css.red : e.type === 'coping' ? css.teal : '#6d675c'; g.lineWidth = e.type === 'rail' ? 2.4 : 1.7; g.lineCap = 'round'; g.stroke(); }
  }
  const pins = (park?.spawns || []).map(p => P(p.pos[0], p.pos[2])); if (S?.pos) { const q = P(S.pos[0], S.pos[2]); g.beginPath(); g.arc(q[0], q[1], 6, 0, 7); g.fillStyle = css.ink; g.fill(); g.lineWidth = 3; g.strokeStyle = css.gold; g.stroke(); }
  void picked; return pins;
}

export function createPause(ui) {
  const { rules, act } = ui; let el, at = -1, spots = [];
  function pins() {
    const cv = el.querySelector('canvas'), box = el.querySelector('.pins'), css = getComputedStyle(el), C = n => css.getPropertyValue('--' + n).trim(), P = drawMap(cv, ui.park, ui.S, at, { red: C('red'), teal: C('teal'), gold: C('gold'), ink: C('ink') });
    spots = P || []; box.innerHTML = spots.map((q, i) => `<button class="pin" data-do="spot" data-v="${i}" style="left:${q[0].toFixed(0)}px;top:${q[1].toFixed(0)}px" aria-label="${esc(ui.park.spawns[i].name)}">${ICON.pin}</button>`).join('');
  }
  /** Lights up a pin and says where it is. */
  function choose(i) { if (!ui.park?.spawns?.[i]) return; at = i; el.querySelectorAll('.pin').forEach((p, k) => p.classList.toggle('on', k === i)); el.querySelector('.m-name').textContent = ui.park.spawns[i].name; el.querySelector('.here').hidden = false; }
  const music = () => { const t = ui.track || {}; return `<div class="tape">${icon('prev', 'prev', 'Track before')}<button class="t-name" data-do="music" aria-label="Music on or off">${ICON.head}<span><small>${ui.musicOn ? 'In your headphones' : 'Music is off'}</small><b>${esc(ui.musicOn ? t.title || 'Getting the tape ready' : 'Tap to turn it on')}</b></span></button>${icon('next', 'next', 'Next track')}</div>`; };
  return { name: 'pause', music, html: () => { const h = rules.hud; return `<div class="paused"><div class="p-left"><h1>${word('Paused', { rough: 2, hop: 6, edge: 9 })}</h1><nav>${item('Keep skating', 'resume', 'big')}${item('Trick book', 'go', '', 'data-v="book"')}${item('Challenges', 'go', '', 'data-v="goals"')}${item('Legends', 'go', '', 'data-v="legends"')}${item('How to play', 'go', '', 'data-v="how"')}${item('Settings', 'go', '', 'data-v="settings"')}${item('Quit to title', 'title')}</nav></div>
      <div class="p-right"><div class="p-score"><span><small>Score</small><b>${num(h.score)}</b></span><span><small>Best line</small><b>${num(h.best)}</b></span><span><small>Tricks landed</small><b>${rules.landedCount ?? 0}</b></span></div><div class="map" data-do="near"><canvas></canvas><div class="pins"></div><p class="m-name">Pick a place to start from</p><button class="stk go here" data-do="here" hidden>Start here</button></div><div class="p-tape">${music()}</div></div></div>`; },
    open(e) { el = e; at = -1; requestAnimationFrame(pins); }, resize: () => pins(), track() { el.querySelector('.p-tape').innerHTML = music(); }, back() { ui.resume(); return true; },
    focus(b) { if (b.classList.contains('pin')) choose(+b.dataset.v); },
    do: { near(b, e) { const r = b.getBoundingClientRect(), x = e.clientX - r.left, y = e.clientY - r.top + 14; let best = -1, bd = 70; spots.forEach((q, i) => { const d = Math.hypot(q[0] - x, q[1] - y); if (d < bd) { bd = d; best = i; } }); choose(best); }, here: () => { act({ type: 'respawn', index: at }); ui.resume(true); }, resume: () => ui.resume(), title: () => ui.title(), go: b => ui.go(b.dataset.v), spot: b => { act({ type: 'respawn', index: +b.dataset.v }); ui.resume(true); }, next: () => act({ type: 'music', what: 'next' }), prev: () => act({ type: 'music', what: 'prev' }), music: () => act({ type: 'music', what: 'toggle' }) } };
}

export function createGoals(ui) {
  const { rules } = ui; let level = null;
  const G = { name: 'goals', html() {
    const all = rules.challenges || [], groups = [...new Set(all.map(c => c.group || 'Challenges'))], n = all.filter(c => c.done).length; if (level === null || !groups.includes(level)) level = (rules.next || all[0])?.group || groups[0];
    return frame('Challenges', { tools: `<span class="count"><b>${n}</b> of ${all.length} done</span>` }).replace('data-scroll></div>', '></div>').replace('<div class="body" >', `<div class="body goals"><div class="levels">${groups.map(g => { const q = all.filter(c => (c.group || 'Challenges') === g), d = q.filter(c => c.done).length; return `<button class="lv ${g === level ? 'on' : ''}" data-do="level" data-v="${esc(g)}"><span>${esc(g)}</span><em>${d}/${q.length}</em><i style="--p:${d / q.length}"></i></button>`; }).join('')}</div><div class="page" data-scroll>${G.page()}</div>`); },
  page() { const all = (rules.challenges || []).filter(c => (c.group || 'Challenges') === level), next = rules.next; return `<div class="gs">${all.map(c => `<div class="goal ${c.done ? 'done' : ''} ${c === next ? 'next' : ''}" tabindex="0"><i>${c.done ? ICON.tick : ''}</i><div>${c.who ? `<small>${esc(c.who)}</small>` : ''}<b>${esc(c.name)}</b><p>${esc(c.text)}</p>${c.about ? `<p class="about">${esc(c.about)}</p>` : ''}${c.goal > 1 && !c.done ? `<span class="prog" style="--p:${Math.min(1, c.progress / c.goal)}"><em>${num(Math.floor(c.progress))} of ${num(c.goal)}</em></span>` : ''}</div></div>`).join('')}</div>`; },
  open(e) { e.querySelector('.lv.on')?.scrollIntoView({ inline: 'center', block: 'nearest' }); }, do: { level(b) { level = b.dataset.v; const e = b.closest('.scr'); for (const l of e.querySelectorAll('.lv')) l.classList.toggle('on', l === b); const p = e.querySelector('.page'); p.innerHTML = G.page(); p.scrollTop = 0; b.scrollIntoView({ inline: 'center', block: 'nearest' }); } } };
  return G;
}

export function createSettings(ui) {
  const { settings: s, act, rules } = ui; let ask = false, el;
  const seg = (key, label, opts, about = '') => `<div class="set"><div><b>${label}</b>${about ? `<p>${about}</p>` : ''}</div><div class="seg">${opts.map(([v, t]) => `<button class="${s[key] === v ? 'on' : ''}" data-do="set" data-k="${key}" data-v='${JSON.stringify(v)}' aria-pressed="${s[key] === v}">${t}</button>`).join('')}</div></div>`;
  const yes = (key, label, about) => seg(key, label, [[false, 'Off'], [true, 'On']], about);
  const range = (key, label, a, b, step = .05) => `<label class="set"><div><b>${label}</b></div><input type="range" min="${a}" max="${b}" step="${step}" value="${s[key]}" data-k="${key}" style="--v:${(s[key] - a) / (b - a)}"></label>`;
  const HELP = { easy: 'The game helps you stay on: it lines you up with rails, landings and ramps.', normal: 'Some help on landings and rails. You have to turn the right way yourself.', real: 'No help. Land straight and keep your balance, or fall.' };
  const body = () => `<div class="sets"><section><h2>${word('Skating')}</h2>${seg('stance', 'Stance', [['regular', 'Regular'], ['goofy', 'Goofy']], s.stance === 'goofy' ? 'Right foot in front.' : 'Left foot in front.')}${seg('assist', 'Help', [['easy', 'Easy'], ['normal', 'Normal'], ['real', 'Real']], HELP[s.assist])}${seg('camera', 'Camera', [['near', 'Close'], ['mid', 'Normal'], ['far', 'Far'], ['low', 'Low']])}${range('look', 'Look speed', .4, 2)}${yes('invert', 'Invert up and down')}</section>
    <section><h2>${word('Sound')}</h2>${range('sfx', 'Board and park', 0, 1)}${range('music', 'Music', 0, 1)}${yes('musicOn', 'Headphones', 'You skate with music on.')}</section>
    <section><h2>${word('Screen')}</h2>${seg('quality', 'Picture', [['auto', 'Auto'], ['low', 'Fast'], ['mid', 'Good'], ['high', 'Best']], 'Auto keeps it smooth on your device.')}${yes('speed', 'Show speed')}${yes('goals', 'Show the next challenge')}${yes('calm', 'Less motion', 'Calmer camera and menus.')}</section>
    <section class="only-touch"><h2>${word('Touch')}</h2>${range('size', 'Button size', .8, 1.3)}${range('opacity', 'Button strength', .35, 1)}${yes('left', 'Left-handed', 'Stick on the right, buttons on the left.')}${yes('buzz', 'Vibration')}</section>
    <section><h2>${word('Start over')}</h2>${ask ? `<div class="ask"><p>This forgets every landed trick, finished challenge and best line. It cannot be undone.</p><div>${sticker('Keep my progress', 'keep', 'go')}${sticker('Forget everything', 'wipe', 'bad')}</div></div>` : `<div class="set"><div><b>Progress</b><p>${rules.landedCount ?? 0} tricks landed, ${(rules.challenges || []).filter(c => c.done).length} challenges done.</p></div>${sticker('Reset progress', 'ask')}</div>`}</section></div>`;
  const again = () => { const b = el.querySelector('.body'), y = b.scrollTop, f = document.activeElement?.dataset, k = f?.k ? `[data-k="${f.k}"]${f.v ? `[data-v='${f.v}']` : ''}` : f?.do ? `[data-do="${f.do}"]` : ''; b.innerHTML = body(); b.scrollTop = y; wire(); (k ? b.querySelector(k) : null)?.focus({ preventScroll: true }); };
  const wire = () => { for (const r of el.querySelectorAll('input[type=range]')) r.addEventListener('input', () => { const a = +r.min, b = +r.max; r.style.setProperty('--v', (r.value - a) / (b - a)); ui.set(r.dataset.k, +r.value); }); };
  return { name: 'settings', html: () => frame('Settings').replace('data-scroll></div>', `data-scroll>${body()}</div>`), open(e) { el = e; ask = false; again(); }, track: () => again(),
    do: { set: b => { ui.set(b.dataset.k, JSON.parse(b.dataset.v)); again(); }, ask: () => { ask = true; again(); ui.focusFirst(el.querySelector('.ask')); }, keep: () => { ask = false; again(); }, wipe: () => { rules.resetProgress?.(); act({ type: 'reset' }); ask = false; again(); ui.flash('Clean slate. Go get them all again.'); } } };
}

export function createHow(ui) {
  const { input } = ui; let el;
  const body = () => { const d = input.device, g = n => sign(n, d), way = ds => ds.map(q => `<span class="stickdir">${arrow(q)}</span>`).join('');
    const rows = [['Push and roll', `${g('move')} ${way([1])}`, 'Up to push. Left and right to lean and turn. Down to brake.'], ['Ollie', g('ollie'), 'Hold to crouch, let go to pop. Hold longer to go higher.'], ['Flip tricks', `${g('flip')} ${way([7, 3, 5])}`, 'With a direction. Left is a kickflip, right a heelflip, down a shove-it. Press twice quickly for the harder one.'], ['Grabs', `${g('grab')} ${way([1, 3, 5, 7])}`, 'In the air: hold it, and let go before you land.'], ['Grinds and slides', g('grind'), 'In the air near a rail, a ledge or the top of a ramp. Tip left and right to stay balanced.'], ['Manual', g('grind'), 'Hold it while you roll on flat ground to ride on two wheels.'], ['Spin', `${g('move')} ${way([7, 3])}`, 'Left or right in the air. Land the way you are rolling.'], ['Your board', g('board'), 'Always there: the skateboard comes to your hand and you can walk and climb. Press again to put it down and ride.'], ['Nollie and switch', g('stanceKey'), 'Changes which end of the board you pop.'], ['Special', g('special'), 'Fill the bar with good lines, then press it with a direction for a signature trick.'], ['Look around', d.kind === 'touch' ? '<b class="sg sg-touch">DRAG</b>' : g('look'), 'Drag on an empty part of the screen.'], ['Back to a start', g('respawn'), d.kind === 'touch' ? 'Pause and pick a place on the map.' : 'Puts you back on your feet.']];
    return `<div class="how-in">${sticker('Show me in the park', 'teach', 'go', '', 'play')}<div class="hw">${rows.map(([t, s, x]) => `<div class="hr"><div class="hs">${d.kind === 'touch' && t === 'Back to a start' ? '<b class="sg sg-touch">PAUSE</b>' : s}</div><div><b>${t}</b><p>${x}</p></div></div>`).join('')}</div>${d.kind === 'touch' ? '<p class="tipp">One thumb is enough for a flip trick: put it on FLIP and swipe the way you want.</p>' : ''}<p class="tipp">Do tricks one after another without a pause between them. A manual or a grind links them into one line, and every new trick makes the whole line worth more.</p>${boardSide}</div>`; };
  return { name: 'how', html: () => frame('How to play').replace('data-scroll></div>', `data-scroll>${body()}</div>`), open(e) { el = e; }, device() { el.querySelector('.body').innerHTML = body(); }, do: { teach: () => ui.teach() } };
}

/** The first run: one thing at a time, and it waits until you have done it. */
export function createTeacher(ui) {
  const { bus, root, input } = ui; let on = false, i = 0, t = 0, still = 0; const el = document.createElement('div'); el.className = 'teach'; root.appendChild(el); let did = {};
  const STEPS = [
    ['move', 'Push off', d => d.kind === 'keys' ? `Hold ${sign('W', d)}` : `${sign('move', d)} up`, 'Get rolling.', S => S.speed > 2.2], ['move', 'Turn', d => d.kind === 'keys' ? `${sign('A', d)} and ${sign('D', d)}` : `${sign('move', d)} left and right`, 'Lean into it. Carve both ways.', (S, m) => { if (S.lean > .4) m.l = 1; if (S.lean < -.4) m.r = 1; return m.l && m.r; }],
    ['ollie', 'Ollie', d => `Hold ${sign('ollie', d)}, then let go`, 'Hold it longer to pop higher.', (S, m) => m.land && m.pop], ['flip', 'Flip the board', d => d.kind === 'touch' ? `Swipe left on ${sign('flip', d)}` : d.kind === 'keys' ? `Hold ${sign('A', d)}, press ${sign('flip', d)}` : `${sign('move', d)} left and ${sign('flip', d)}`, 'That is a kickflip.', (S, m) => m.trick === 'flip' && m.land],
    ['grab', 'Grab it', d => `${sign('ollie', d)} high, then hold ${sign('grab', d)}`, 'Let go before you land. A ramp gives you more time.', (S, m) => m.trick === 'grab'], ['grind', 'Grind', d => `Ollie to a rail or ledge and hold ${sign('grind', d)}`, 'Rails and ledges are all over the park. Come at them at a slant.', (S, m) => m.grind],
    ['grind', 'Manual', d => `Hold ${sign('grind', d)} on flat ground`, 'Two wheels. Tip left and right to stay up.', (S, m) => m.manual], ['board', 'Pick it up', d => `${sign('board', d)}`, 'You can always do this, even after a fall.', (S, m) => m.hand], ['board', 'And put it down', d => `${sign('board', d)} again`, 'Off you go.', (S, m) => m.down],
  ];
  for (const [n, f] of Object.entries({ pop: () => { did.pop = 1; did.land = 0; }, land: () => { did.land = 1; }, trick: e => { did.trick = e.kind === 'grab' ? 'grab' : 'flip'; did.land = 0; }, grindStart: () => { did.grind = 1; }, manualStart: () => { did.manual = 1; }, boardHand: () => { did.hand = 1; }, boardDown: () => { did.down = 1; } })) bus.on(n, e => { if (on) f(e || {}); });
  function show() {
    if (i >= STEPS.length) { stop(true); return; } const [b, title, how, more] = STEPS[i]; did = {}; t = 0; still = 0;
    el.innerHTML = `<div class="th-n">${STEPS.map((_, k) => `<i class="${k < i ? 'was' : k === i ? 'now' : ''}"></i>`).join('')}</div><h2>${word(title, { rough: 1.6 })}</h2><p class="th-do">${how(input.device)}</p><p>${more}</p><button class="stk mini" data-skip="1">${i === STEPS.length - 1 ? 'Done' : 'Next'}</button><button class="stk mini flat" data-skip="all">Stop</button>`; el.className = 'teach on'; input.flash(b); ui.act({ type: 'tutorial', step: i, name: title });
  }
  function stop(done) { if (!on) return; on = false; root.classList.remove('teaching'); el.className = 'teach'; input.flash(''); ui.act({ type: 'tutorial', step: -1 }); ui.set('taught', true); if (done) ui.hud.say('Go skate!'); }
  el.addEventListener('click', e => { const b = e.target.closest('[data-skip]'); if (!b) return; ui.bus.emit('ui', { what: 'ok' }); if (b.dataset.skip === 'all') stop(); else { i++; show(); } });
  return { get on() { return on; }, start() { on = true; i = 0; root.classList.add('teaching'); show(); }, stop, show: () => on && show(), hide(h) { el.classList.toggle('hide', h); }, update(S, dt) { if (!on) return; t += dt; if (still > 0) { if ((still -= dt) <= 0) { i++; show(); } return; } if (t > .4 && STEPS[i][4](S, did)) { still = .9; el.classList.add('yes'); ui.bus.emit('ui', { what: 'sticker' }); input.flash(''); } } };
}
