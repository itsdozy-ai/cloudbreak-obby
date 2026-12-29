// The interface: touch controls, what is on the screen while skating, and all the menus.
//   const input = createInput(root), U = createUi({root, bus, rules, input, onAction, park});
//   each frame: const I = input.update(dt); ... U.update(S, dt);
// The game is held while U.held is true. Every wish of the player that the interface cannot fulfil itself goes to onAction.
import { createInput } from './input.js'; import { createHud } from './hud.js'; import { createBook } from './book.js'; import { createLegends } from './legends.js';
import { createTitle, createPause, createGoals, createSettings, createHow, createTeacher } from './screens.js'; import { textures } from './art.js'; import { esc } from './kit.js'; import { word } from './letters.js';
export { createInput };

const KEY = 'skate.ui.1';
export const DEFAULTS = { stance: 'regular', assist: 'easy', camera: 'mid', look: 1, invert: false, sfx: .9, music: .7, musicOn: true, quality: 'auto', speed: false, goals: true, calm: false, size: 1, opacity: .85, left: false, buzz: true, taught: false };

export function createUi({ root, bus, rules, input, onAction = () => {}, park = null }) {
  const doc = root.ownerDocument, win = doc.defaultView, settings = { ...DEFAULTS };
  try { if (win.matchMedia('(prefers-reduced-motion: reduce)').matches) settings.calm = true; const s = JSON.parse(win.localStorage.getItem(KEY)); for (const k in DEFAULTS) if (s && typeof s[k] === typeof DEFAULTS[k]) settings[k] = s[k]; } catch { /* no storage here: start fresh */ }
  let saveT = 0; const save = () => { clearTimeout(saveT); saveT = setTimeout(() => { try { win.localStorage.setItem(KEY, JSON.stringify(settings)); } catch { /* fine */ } }, 250); };
  root.classList.add('ui'); const tx = textures(doc); for (const k in tx) root.style.setProperty('--tx-' + k, tx[k]);
  const act = a => { try { return onAction(a); } catch (e) { console.error('[ui]', a.type, e); } };

  let state = 'title', stack = [], S = null, seeing = false; const track = {};
  const ui = {
    root, bus, rules, input, act, settings, track, get park() { return park; }, get S() { return S; }, get musicOn() { return settings.musicOn; },
    narrow: () => root.clientWidth < 700 && root.clientHeight > root.clientWidth, go, play, resume, title, teach, flash, focusFirst,
    set(k, v) { if (settings[k] === v) return; settings[k] = v; save(); apply(k); act({ type: 'setting', key: k, value: v }); }, see(on) { seeing = on; root.classList.toggle('seeing', on); },
  };
  const hud = ui.hud = createHud({ root, bus, rules, settings });
  const screens = { title: createTitle(ui), pause: createPause(ui), book: createBook(ui), legends: createLegends(ui), goals: createGoals(ui), settings: createSettings(ui), how: createHow(ui) }, teacher = createTeacher(ui);
  const layer = doc.createElement('div'); layer.className = 'screens'; root.appendChild(layer); const note = doc.createElement('div'); note.className = 'flash'; note.setAttribute('role', 'status'); root.appendChild(note);

  function apply(k) {
    if (!k || k === 'calm') root.classList.toggle('calm', settings.calm); if (!k || /size|opacity|left|buzz|invert|look/.test(k)) input.set({ size: settings.size, opacity: settings.opacity, left: settings.left, buzz: settings.buzz, invert: settings.invert, look: settings.look });
    root.classList.toggle('lefty', settings.left); hud.apply();
  }

  // ------------------------------------------------------------------ screens on top of one another
  const top = () => stack[stack.length - 1];
  function open(name, o) { const s = screens[name], el = doc.createElement('div'); el.className = 'scr s-' + name; el.innerHTML = s.html(o); layer.appendChild(el); const under = top(); if (under) { under.last = doc.activeElement; under.el.classList.add('under'); under.el.inert = true; } stack.push({ s, el, name }); s.open?.(el, o || {}); mode(); requestAnimationFrame(() => el.classList.add('in')); if (input.device.kind !== 'touch') focusFirst(el); }
  function shut() { const t = stack.pop(); if (!t) return; t.s.close?.(); t.el.classList.remove('in'); t.el.classList.add('out'); t.el.inert = true; setTimeout(() => t.el.remove(), settings.calm ? 0 : 180); const u = top(); if (u) { u.el.classList.remove('under'); u.el.inert = false; if (u.s.track || u.name === 'pause') u.s.track?.(track); if (u.last?.isConnected && input.device.kind !== 'touch') u.last.focus({ preventScroll: true }); } mode(); }
  function clear() { while (stack.length) shut(); }
  function mode() { const m = stack.length > 0; input.menu = m; root.dataset.state = state; root.classList.toggle('menu', m); teacher.hide(m); }
  function go(name, o) { if (top()?.name === name && !o) return; const i = stack.findIndex(s => s.name === name); if (i >= 0 && name !== 'title') { const [q] = stack.splice(i, 1); q.s.close?.(); q.el.remove(); } bus.emit('ui', { what: 'open' }); open(name, o); }
  function back() { const t = top(); if (!t || t.name === 'title') return; bus.emit('ui', { what: 'back' }); if (t.s.back?.()) return; shut(); if (!stack.length && state === 'game') act({ type: 'resume' }); }
  function play() { state = 'game'; hud.reset(); clear(); act({ type: 'play' }); if (!settings.taught) teacher.start(); }
  function pause() { if (state !== 'game' || stack.length) return; open('pause'); act({ type: 'pause' }); }
  function resume(quiet) { clear(); if (!quiet) act({ type: 'resume' }); else act({ type: 'resume', quiet: true }); }
  function title() { teacher.stop(); clear(); state = 'title'; act({ type: 'title' }); open('title'); }
  function teach() { settings.taught = false; clear(); if (state !== 'game') { state = 'game'; hud.reset(); act({ type: 'play' }); } else act({ type: 'resume' }); teacher.start(); }
  function flash(text) { note.innerHTML = `<span>${esc(text)}</span>`; note.classList.remove('on'); void note.offsetWidth; note.classList.add('on'); }

  // ------------------------------------------------------------------ clicks, focus, arrows
  let first = true; const wakeUp = () => { act({ type: 'gesture', first }); first = false; }; for (const t of ['pointerup', 'click', 'keydown']) win.addEventListener(t, wakeUp, { capture: true, passive: true });
  layer.addEventListener('click', e => { const b = e.target.closest('[data-do]'); if (!b || b.disabled) return; const t = top(); if (!t || !t.el.contains(b)) return; const what = b.dataset.do; if (what === 'back') return back(); const f = t.s.do?.[what]; if (!f) return; bus.emit('ui', { what: what === 'play' || what === 'teach' ? 'big' : /^(set|music|bank|slotCtx|done)$/.test(what) ? 'toggle' : what === 'put' ? 'sticker' : /^(go|toTrick)$/.test(what) ? '' : 'ok' }); input.buzz(8); f(b, e); });
  layer.addEventListener('focusin', e => { const b = e.target.closest('button,input,[tabindex]'); if (b) top()?.s.focus?.(b); }); layer.addEventListener('pointerover', e => { if (e.pointerType !== 'mouse') return; const b = e.target.closest('.mi,.pin'); if (b && b !== doc.activeElement) b.focus({ preventScroll: true }); });
  const REACH = 'button:not([disabled]),input,[tabindex="0"]'; const seen = e => { const r = e.getBoundingClientRect(); return r.width > 0 && r.height > 0 && !e.closest('[hidden]'); };
  function focusFirst(el) { const t = [...el.querySelectorAll('.mi,.on,.row,.stk,' + REACH)].find(e => e.matches(REACH) && !e.matches('.ib-back,input:not([type=range])') && seen(e)) || el.querySelector(REACH); t?.focus({ preventScroll: true }); }
  /** To the nearest thing in that direction. */
  function step(dir) {
    const t = top(); if (!t) return; const all = [...t.el.querySelectorAll(REACH)].filter(seen), now = doc.activeElement; if (!all.includes(now)) return focusFirst(t.el);
    if (now.type === 'range' && (dir === 'left' || dir === 'right')) { const d = +now.step || .05; now.value = +now.value + (dir === 'right' ? 1 : -1) * d * 2; now.dispatchEvent(new win.Event('input')); return; }
    const a = now.getBoundingClientRect(), v = dir === 'up' || dir === 'down', s = dir === 'down' || dir === 'right' ? 1 : -1; let best = null, bd = 1e9;
    for (const e of all) { if (e === now) continue; const r = e.getBoundingClientRect(), gap = v ? (s > 0 ? r.top - a.bottom : a.top - r.bottom) : (s > 0 ? r.left - a.right : a.left - r.right); if (gap < -Math.min(v ? a.height : a.width, v ? r.height : r.width) * .55) continue; const mid = v ? (r.top + r.bottom - a.top - a.bottom) / 2 * s : (r.left + r.right - a.left - a.right) / 2 * s; if (mid <= 2) continue; const off = v ? Math.max(0, r.left - a.right, a.left - r.right) + Math.abs(r.left - a.left) * .12 : Math.max(0, r.top - a.bottom, a.top - r.bottom) * 2.5 + Math.abs(r.top + r.bottom - a.top - a.bottom) * .3; const d = Math.max(0, gap) + off * 2; if (d < bd) { bd = d; best = e; } }
    if (best) { best.focus({ preventScroll: true }); best.scrollIntoView({ block: 'nearest', inline: 'nearest' }); bus.emit('ui', { what: 'move' }); } else if (now.closest('[data-scroll]')) now.closest('[data-scroll]').scrollTop += v ? s * 60 : 0;
  }
  input.on('nav', (n, again) => {
    const t = top(); if (!t) return; if (n === 'leave') return step('down'); if (n === 'back') return again ? undefined : back(); if (n === 'ok') { const e = doc.activeElement; if (e && t.el.contains(e)) e.click(); else focusFirst(t.el); return; }
    if (n === 'prev' || n === 'next') { const c = [...t.el.querySelectorAll('.chip,.lv,.tp > .seg button')].filter(seen), i = c.findIndex(e => e.classList.contains('on')); if (c.length) { const q = c[(i + (n === 'next' ? 1 : -1) + c.length) % c.length]; q.click(); } return; } if (n === 'alt') { t.el.querySelector('[data-do="watch"]')?.click(); return; }
    if (n === 'pageUp' || n === 'pageDown') { const p = doc.activeElement?.closest('[data-scroll]') || t.el.querySelector('[data-scroll]'); if (p) p.scrollTop += (n === 'pageDown' ? .8 : -.8) * p.clientHeight; return; } step(n);
  });
  input.on('scroll', d => { const p = top()?.el.querySelector('.page[data-scroll]') || top()?.el.querySelector('[data-scroll]'); if (p) p.scrollTop += d; });
  input.on('button', n => { if (n === 'pause') pause(); else if (n === 'book' && state === 'game' && !stack.length) { act({ type: 'pause' }); open('book'); } });
  input.on('hidden', () => { if (state === 'game') pause(); });
  input.on('device', d => { root.dataset.dev = d.kind; for (const t of stack) t.s.device?.(d); teacher.show(); });
  input.on('layout', l => { root.classList.toggle('wide', l.wide); root.style.setProperty('--mid0', l.mid[0] + 'px'); root.style.setProperty('--mid1', l.mid[1] + 'px'); root.style.setProperty('--ctop', l.h - l.controls.top + 'px'); clearTimeout(ui.lt); ui.lt = setTimeout(() => { for (const t of stack) t.s.resize?.(); hud.fit(); }, 60); });
  root.dataset.dev = input.device.kind;
  bus.on('track', t => { Object.assign(track, t); for (const s of stack) if (s.name === 'pause') s.s.track(); });

  // ------------------------------------------------------------------ light knocks in the hand
  bus.on('pop', () => input.buzz(10, .25)); bus.on('land', ({ v = 3 }) => input.buzz(Math.min(40, 10 + v * 4), Math.min(.8, .2 + v * .07))); bus.on('grindStart', () => input.buzz(18, .4)); bus.on('bail', () => input.buzz([40, 30, 50], .9)); bus.on('challenge', () => input.buzz([15, 40, 15], .4)); bus.on('special', ({ on }) => on && input.buzz(30, .5));

  /** The words on the buttons follow what they do now. */
  function labels() {
    const m = S.mode, foot = m === 'walk', down = m === 'bail' || m === 'getup', slow = Math.abs(S.speed || 0) < .7, L = input.label, held = S.board === 'hand', G = S.ground || {}, near = S.nearEdge || 0;
    L('ollie', foot ? 'JUMP' : down ? 'GET UP' : m === 'grind' || m === 'lip' || m === 'plant' || m === 'wall' ? 'POP' : 'OLLIE', m === 'air');
    L('flip', 'FLIP', foot || down); L('grab', m === 'air' ? 'GRAB' : m === 'ride' || m === 'manual' ? (slow ? 'STAND' : 'PLANT') : m === 'stance' ? 'NEXT' : 'GRAB', foot || down || m === 'grind' || m === 'lip');
    L('grind', m === 'air' ? (G.vert ? 'LIP' : 'GRIND') : m === 'manual' ? 'MANUAL' : m === 'lip' || m === 'plant' ? 'HOLD' : m === 'ride' && (G.slope || 0) > .5 ? 'LIP' : m === 'ride' ? 'MANUAL' : 'GRIND', foot || down, m === 'grind' || m === 'manual' || !!near);
    L('board', foot && held ? 'PUT DOWN' : S.board === 'feet' ? 'PICK UP' : 'GET BOARD', false, foot && held); const sp = (rules.hud?.special ?? S.special ?? 0) >= 1; L('special', 'SPECIAL', !sp, sp); L('stanceKey', S.pop > 0 ? 'NOSE' : 'TAIL', foot || down, S.pop > 0);
  }
  let t10 = 0;
  const U = {
    settings, el: root, hud, open: (n, o) => go(n, o), play, pause, resume: () => resume(), title, teach, back,
    get state() { return state; }, /** True while the game should stand still (menus over a run). On the title it may live on behind. */ get held() { return state === 'game' && stack.length > 0; }, get menu() { return stack.length > 0; }, get watching() { return seeing; }, get teaching() { return teacher.on; }, get screen() { return top()?.name || ''; },
    update(s, dt) { S = s || S; if (!S) return; const playing = state === 'game' && !stack.length; hud.update(S, dt, playing); if (playing) { teacher.update(S, dt); if ((t10 -= dt) <= 0) { t10 = .08; labels(); } } },
    /** Puts the balance meter over the skater's head: a point on the screen, in page pixels. */
    balanceAt: (x, y) => hud.place(x, y), say: hud.say, toast: hud.toast, flash, setPark(p) { park = p; },
  };
  apply(); open('title'); void word; return U;
}
