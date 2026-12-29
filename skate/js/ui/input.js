// Thumbs, keys, mouse and controllers, all turned into one small object that the game reads each frame.
import { clamp, damp, TAU } from '../core/math.js';
import { word } from './letters.js'; import { boardSide, deckShape, ICON } from './art.js';

export const NAMES = ['ollie', 'flip', 'grab', 'grind', 'board', 'stanceKey', 'special', 'camera', 'pause', 'respawn'];
const TOUCH = 1, KEY = 2, PAD = 4;
const KEYS = { Space: 'ollie', KeyJ: 'flip', KeyK: 'grab', KeyL: 'grind', KeyE: 'board', KeyQ: 'stanceKey', KeyF: 'special', KeyC: 'camera', KeyR: 'respawn', Escape: 'pause', KeyP: 'pause', Tab: 'book' };
const MOVES = { KeyW: [0, 1], KeyS: [0, -1], KeyA: [-1, 0], KeyD: [1, 0], ArrowUp: [0, 1], ArrowDown: [0, -1], ArrowLeft: [-1, 0], ArrowRight: [1, 0] };
const PADS = { 0: 'ollie', 1: 'grab', 2: 'flip', 3: 'grind', 4: 'stanceKey', 5: 'board', 6: 'stanceKey', 7: 'special', 8: 'respawn', 9: 'pause', 11: 'camera' };
const SWIPE = 15, WAIT = .085; // pixels that make a swipe; seconds a trick button waits to see whether one comes
/** Stick to one of eight directions: 1 up, then clockwise. 0: in the middle. */
export const dirOf = (x, y, dead = .38) => Math.hypot(x, y) < dead ? 0 : (Math.round(Math.atan2(x, y) / (TAU / 8)) + 8) % 8 + 1;

export function createInput(root) {
  const doc = root.ownerDocument, win = doc.defaultView;
  const I = { x: 0, y: 0, cx: 0, cy: 0, pressed: {}, released: {}, dir: 0 }; for (const n of NAMES) { I[n] = false; I.pressed[n] = I.released[n] = false; }
  const held = Object.fromEntries(NAMES.map(n => [n, 0])), queue = []; // who holds each button; what happened since the last frame
  const opts = { size: 1, opacity: .85, left: false, buzz: true, invert: false, look: 1 };
  let menu = true, dev = { kind: win.matchMedia?.('(pointer: coarse)').matches ? 'touch' : 'keys', pad: 'letters' }, look = [0, 0], blocked = new Set(), lastDir = 0, dirT = 0, listeners = {};
  const say = (n, ...a) => listeners[n]?.(...a);
  const device = (kind, pad) => { if (dev.kind === kind && (!pad || dev.pad === pad)) return; dev = { kind, pad: pad || dev.pad }; layer.dataset.dev = kind; say('device', dev); if (kind === 'touch') layout(); };

  function hold(name, who, on) {
    if (name === 'book') { if (on) say('button', 'book'); return; }
    const was = held[name]; held[name] = on ? was | who : was & ~who;
    if (!was && held[name]) { if (menu) blocked.add(name); else { queue.push([name, 1]); if (name === 'pause') say('button', 'pause'); } } else if (was && !held[name]) { if (blocked.has(name)) blocked.delete(name); else if (!menu) queue.push([name, 0]); }
  }
  /** Lets go of everything: when the page loses the keyboard, a call comes in, or a menu opens. */
  function drop() { for (const n of NAMES) if (held[n]) { held[n] = 0; if (!blocked.has(n)) queue.push([n, 0]); } blocked.clear(); moves.clear(); keyX = keyY = 0; for (const f of fingers.values()) f.off?.(); fingers.clear(); stick.x = stick.y = 0; showStick(null); look[0] = look[1] = 0; mouse = null; dirT = 0; for (const b of Object.values(B)) b.el.classList.remove('on'); }

  // ------------------------------------------------------------------ the touch layer
  const layer = doc.createElement('div'); layer.className = 'touch'; layer.setAttribute('aria-hidden', 'true'); layer.dataset.dev = dev.kind;
  const B = {}; // name -> {el, x, y, r}: middle and reach of every button, in page pixels
  const mk = (name, cls, html) => { const el = doc.createElement('div'); el.className = 'tb ' + cls; el.dataset.b = name; el.innerHTML = html; layer.appendChild(el); B[name] = { el, x: 0, y: 0, r: 0, label: el.querySelector('.tl') }; };
  for (const [n, t] of [['ollie', 'OLLIE'], ['flip', 'FLIP'], ['grab', 'GRAB'], ['grind', 'GRIND']]) mk(n, 'tb-big tb-' + n, `<i></i><span class="tl">${word(t)}</span>`);
  mk('board', 'tb-board', `${deckShape}${boardSide}<span class="tl">${word('PICK UP')}</span>`);
  mk('special', 'tb-special', `<i></i><span class="tl">${word('SPECIAL')}</span>`); mk('stanceKey', 'tb-small', `<i></i>${ICON.stance}<span class="tl">${word('STANCE')}</span>`);
  mk('camera', 'tb-top', `<i></i>${ICON.camera}`); mk('pause', 'tb-top', `<i></i>${ICON.pause}`);
  const ring = doc.createElement('div'); ring.className = 'stick'; ring.innerHTML = '<i></i><b></b>'; layer.appendChild(ring); const knob = ring.querySelector('b');
  root.appendChild(layer);
  const stick = { x: 0, y: 0, R: 54, home: [90, 300] }; let box = { w: 0, h: 0 }, fingers = new Map();

  function layout() {
    const r = layer.getBoundingClientRect(), cs = win.getComputedStyle(layer), inset = ['Top', 'Right', 'Bottom', 'Left'].map(k => parseFloat(cs['padding' + k]) || 0), W = r.width, H = r.height; if (!W || !H) return;
    box = { w: W, h: H, x: r.left, y: r.top }; const wide = W > H, room = Math.min(W, H), s = opts.size * clamp(room / 390, .88, 1.3), k = Math.min(s, (W * .62) / 216, (H - 130) / 216);
    const m = wide ? 16 : 14, right = Math.max(m, inset[1] + (inset[1] ? 4 : 0)), left = Math.max(m, inset[3] + (inset[3] ? 4 : 0)), bottom = Math.max(wide ? 14 : 22, inset[2] + 8), top = Math.max(10, inset[0] + 4);
    const side = opts.left ? left : right, X = x => opts.left ? x : W - x, d = 67 * k, cx = side + 104 * k, cy = H - bottom - 104 * k;
    const put = (n, x, y, w, h = w, reach = 1) => { const b = B[n]; b.x = X(x); b.y = y; b.r = Math.max(w, h) / 2 * reach; b.w = w; b.h = h; b.el.style.cssText = `width:${w}px;height:${h}px;transform:translate(${(X(x) - w / 2).toFixed(1)}px,${(y - h / 2).toFixed(1)}px)`; };
    put('ollie', cx, cy + d, 80 * k, 80 * k, 1.12); put('grind', cx, cy - d, 70 * k, 70 * k, 1.1); put('flip', cx + (opts.left ? -d : d), cy, 70 * k, 70 * k, 1.1); put('grab', cx + (opts.left ? d : -d), cy, 70 * k, 70 * k, 1.1);
    const up = cy - 104 * k - 12 * k, bh = Math.max(46, 48 * k), bw = Math.max(116, 124 * k);
    if (wide) { put('board', side + bw / 2, Math.max(top + 74, up - bh / 2), bw, bh); const xx = side + 236 * k + 6; put('special', xx, H - bottom - 32 * k - 62 * k, 60 * k); put('stanceKey', xx, H - bottom - 25 * k, Math.max(46, 48 * k)); }
    else { put('board', side + bw / 2, up - bh / 2, bw, bh); const sp = Math.max(48, 54 * k), st = Math.max(44, 46 * k); put('special', side + bw + 8 + sp / 2, up - bh / 2, sp); put('stanceKey', side + bw + 16 + sp + st / 2, up - bh / 2, st); }
    for (const [i, n] of ['pause', 'camera'].entries()) { const x = right + 23 + i * 54; put(n, opts.left ? W - x : x, top + 23, 46); } // always at the top right
    stick.R = 54 * s; const hx = (opts.left ? right : left) + 68 * s + (wide ? 22 : 0); stick.home = [opts.left ? W - hx : hx, H - bottom - (wide ? 84 : 104) * s]; ring.style.width = ring.style.height = stick.R * 2 + 'px'; ring.style.margin = `${-stick.R}px`; showStick(null);
    layer.style.setProperty('--op', opts.opacity); say('layout', { w: W, h: H, wide, mid: wide ? (() => { const a = (opts.left ? right : left) + 150 * s + 22, z = W - side - 266 * k - 16; return opts.left ? [W - z, W - a] : [a, z]; })() : [0, W], controls: { left: opts.left, reach: 216 * k + side, top: up - bh, bottom } });
  }
  function showStick(f) { const [x, y] = f ? f.base : stick.home; ring.style.transform = `translate(${x.toFixed(1)}px,${y.toFixed(1)}px)`; knob.style.transform = `translate(${(stick.x * stick.R * .78).toFixed(1)}px,${(-stick.y * stick.R * .78).toFixed(1)}px)`; ring.classList.toggle('on', !!f); }
  const near = (x, y) => { let best = null, bd = 0; for (const n in B) { const b = B[n]; if (b.hidden) continue; const dx = Math.abs(x - b.x), dy = Math.abs(y - b.y), q = b.w > b.h * 1.5 ? Math.max(dx / (b.w / 2 + 6), dy / (b.h / 2 + 6)) : Math.hypot(dx, dy) / (Math.max(24, b.r) + 5); if (q < 1 && (!best || q < bd)) { best = n; bd = q; } } return best; };
  const at = e => [e.clientX - box.x, e.clientY - box.y];
  const press = (n, dir) => { if (dir) { lastDir = dir; dirT = .3; } hold(n, TOUCH, true); B[n].el.classList.add('on'); }, letGo = n => { hold(n, TOUCH, false); B[n].el.classList.remove('on'); };

  function down(e) {
    say('touch'); if (e.pointerType === 'mouse') { if (dev.kind === 'touch') device('keys'); mouse = { id: e.pointerId, x: e.clientX, y: e.clientY }; try { layer.setPointerCapture(e.pointerId); } catch {} return; }
    device('touch'); e.preventDefault(); const [x, y] = at(e); try { layer.setPointerCapture(e.pointerId); } catch {}
    const n = near(x, y), f = { id: e.pointerId, x, y, x0: x, y0: y, t: 0 };
    if (n) {
      f.kind = 'button'; f.name = n; f.off = () => letGo(f.name);
      if (n === 'flip' || n === 'grab' || n === 'grind') { B[n].el.classList.add('on'); if (Math.hypot(stick.x, stick.y) > .45) press(n); else f.wait = true; f.off = () => { if (!f.wait) letGo(n); else B[n].el.classList.remove('on'); }; } else press(n);
      if (n !== 'pause' && n !== 'camera') buzz(6);
    } else if ((x < box.w * .5) !== opts.left && ![...fingers.values()].some(q => q.kind === 'stick')) { f.kind = 'stick'; const R = stick.R, pad = 8; f.base = [clamp(x, R + pad, box.w - R - pad), clamp(y, R + 60, box.h - R - pad)]; aim(f, x, y); }
    else f.kind = 'look';
    fingers.set(e.pointerId, f);
  }
  function aim(f, x, y) {
    let dx = x - f.base[0], dy = y - f.base[1], l = Math.hypot(dx, dy); const R = stick.R * .86;
    if (l > R * 1.45) { const k = 1 - R * 1.45 / l; f.base[0] += dx * k; f.base[1] += dy * k; dx = x - f.base[0]; dy = y - f.base[1]; l = Math.hypot(dx, dy); } // the ring comes along with a long thumb
    const v = clamp((l / R - .13) / .87), q = l ? v / l : 0; stick.x = dx * q; stick.y = -dy * q; showStick(f);
  }
  function move(e) {
    if (mouse && e.pointerId === mouse.id) { look[0] += (e.clientX - mouse.x) * .0052 * opts.look; look[1] += (mouse.y - e.clientY) * .0042 * opts.look; mouse.x = e.clientX; mouse.y = e.clientY; return; }
    const f = fingers.get(e.pointerId); if (!f) return; const [x, y] = at(e), dx = x - f.x, dy = y - f.y; f.x = x; f.y = y;
    if (f.kind === 'stick') aim(f, x, y);
    else if (f.kind === 'look') { const k = 2.6 / Math.min(box.w, box.h) * opts.look; look[0] += dx * k; look[1] -= dy * k * .8; }
    else if (f.wait && Math.hypot(x - f.x0, y - f.y0) > SWIPE) { f.wait = false; press(f.name, dirOf(x - f.x0, f.y0 - y, 1)); }
    else if (f.name === 'ollie') { const n = near(x, y); if (n === 'flip' || n === 'grab' || n === 'grind') { letGo('ollie'); f.name = n; f.off = () => letGo(n); press(n); } } // a thumb rolled off the ollie button onto a trick
  }
  function up(e) {
    if (mouse && e.pointerId === mouse.id) { mouse = null; return; } const f = fingers.get(e.pointerId); if (!f) return; fingers.delete(e.pointerId);
    if (f.kind === 'stick') { stick.x = stick.y = 0; showStick(null); } else if (f.kind === 'button') { if (f.wait && e.type === 'pointerup') { f.wait = false; press(f.name); } if (f.wait) B[f.name].el.classList.remove('on'); else letGo(f.name); }
  }
  let mouse = null;
  layer.addEventListener('pointerdown', down); layer.addEventListener('pointermove', move); for (const t of ['pointerup', 'pointercancel', 'lostpointercapture']) layer.addEventListener(t, up);
  // No zooming, scrolling, selecting, long-press menus or pull-to-refresh while playing.
  for (const t of ['touchstart', 'touchmove', 'touchend']) layer.addEventListener(t, e => { if (e.cancelable) e.preventDefault(); }, { passive: false });
  for (const t of ['contextmenu', 'selectstart', 'dragstart']) root.addEventListener(t, e => { if (e.target.tagName !== 'INPUT') e.preventDefault(); }); for (const t of ['gesturestart', 'gesturechange', 'dblclick']) doc.addEventListener(t, e => e.preventDefault(), { passive: false });
  layer.addEventListener('wheel', e => { say('wheel', e.deltaY); }, { passive: true });

  // ------------------------------------------------------------------ keyboard
  const moves = new Set(); let keyX = 0, keyY = 0; const typing = e => e.target && /^(INPUT|TEXTAREA|SELECT)$/.test(e.target.tagName) && e.target.type !== 'range' && e.target.type !== 'checkbox';
  const NAV = { ArrowUp: 'up', ArrowDown: 'down', ArrowLeft: 'left', ArrowRight: 'right', KeyW: 'up', KeyS: 'down', KeyA: 'left', KeyD: 'right', Escape: 'back', Backspace: 'back', BracketLeft: 'prev', BracketRight: 'next', PageUp: 'pageUp', PageDown: 'pageDown' };
  win.addEventListener('keydown', e => {
    if (e.ctrlKey || e.metaKey || e.altKey) return;
    if (menu) { if (typing(e)) { if (e.code === 'Escape' || e.code === 'ArrowDown' || e.code === 'Enter') { e.preventDefault(); say('nav', 'leave'); } return; } const n = NAV[e.code]; if (KEYS[e.code] || n) device('keys'); /* marked as held first, so the press that starts the game is not also an ollie */ if (KEYS[e.code] && KEYS[e.code] !== 'book' && !e.repeat) hold(KEYS[e.code], KEY, true); if (n) { e.preventDefault(); say('nav', n, e.repeat); } else if (e.code === 'Space' || e.code === 'Enter') { e.preventDefault(); if (!e.repeat) say('nav', 'ok'); } else if (e.code === 'Tab') { e.preventDefault(); say('nav', e.shiftKey ? 'up' : 'down'); } return; }
    if (MOVES[e.code] || KEYS[e.code]) { e.preventDefault(); device('keys'); } if (e.repeat) return;
    if (MOVES[e.code]) moves.add(e.code); else if (KEYS[e.code]) hold(KEYS[e.code], KEY, true);
  });
  win.addEventListener('keyup', e => { moves.delete(e.code); const n = KEYS[e.code]; if (n && n !== 'book' && held[n] & KEY) hold(n, KEY, false); });
  for (const t of ['blur', 'pagehide']) win.addEventListener(t, drop); doc.addEventListener('visibilitychange', () => { if (doc.hidden) { drop(); say('hidden'); } });

  // ------------------------------------------------------------------ controllers
  const padWas = []; let padAxes = [0, 0, 0, 0], navT = 0, navDir = '';
  const kindOf = id => /054c|sony|dualsense|dualshock|playstation|^wireless controller/i.test(id) ? 'shapes' : /057e|nintendo|joy-?con|pro controller/i.test(id) ? 'swapped' : 'letters';
  const soft = (x, y) => { const l = Math.hypot(x, y); if (l < .16) return [0, 0]; const k = Math.min(1, (l - .16) / .78) / l; return [x * k, y * k]; };
  let pad = null;
  function readPad(dt) {
    let list = []; try { list = win.navigator.getGamepads?.() || []; } catch {} const all = Array.from(list).filter(p => p && p.connected); const now = all.find(p => p.buttons.some(b => b.pressed)) || (pad && all.find(p => p.index === pad.index)) || all[0] || null;
    if (!now) { if (pad) { pad = null; padAxes = [0, 0, 0, 0]; padWas.forEach((w, i) => { if (w && PADS[i]) hold(PADS[i], PAD, false); padWas[i] = false; }); } return; } pad = now;
    const b = i => { const q = now.buttons[i]; return !!q && (q.pressed || q.value > .35); }; let [x, y] = soft(now.axes[0] || 0, now.axes[1] || 0); const [rx, ry] = soft(now.axes[2] || 0, now.axes[3] || 0);
    if (b(12) || b(13) || b(14) || b(15)) { x = (b(15) ? 1 : 0) - (b(14) ? 1 : 0); y = (b(13) ? 1 : 0) - (b(12) ? 1 : 0); const l = Math.hypot(x, y) || 1; x /= l; y /= l; }
    padAxes = [x, -y, rx, -ry]; const any = now.buttons.some(q => q.pressed) || Math.hypot(x, y, rx, ry) > .4; if (any) device('pad', kindOf(now.id));
    for (let i = 0; i < now.buttons.length; i++) { const on = b(i); if (on === !!padWas[i]) continue; padWas[i] = on; if (menu && on) { if (i === 0) say('nav', 'ok'); else if (i === 1 || i === 9) say('nav', 'back'); else if (i === 4) say('nav', 'prev'); else if (i === 5) say('nav', 'next'); else if (i === 3) say('nav', 'alt'); } if (PADS[i]) hold(PADS[i], PAD, on); }
    if (menu) { const d = Math.hypot(x, y) < .5 ? '' : Math.abs(x) > Math.abs(y) ? (x > 0 ? 'right' : 'left') : y > 0 ? 'down' : 'up'; navT -= dt; if (d !== navDir) { navDir = d; navT = .38; if (d) say('nav', d); } else if (d && navT < 0) { navT = .11; say('nav', d, true); } if (Math.abs(ry) > .2) say('scroll', ry * dt * 900); }
  }
  win.addEventListener('gamepaddisconnected', () => readPad(0));

  function buzz(ms, strong = .3) {
    if (!opts.buzz) return; if (dev.kind === 'pad' && pad) { try { pad.vibrationActuator?.playEffect?.('dual-rumble', { duration: Math.min(200, ms * 2.5), strongMagnitude: strong, weakMagnitude: strong * .8 })?.catch?.(() => {}); } catch {} } else if (dev.kind === 'touch') { try { win.navigator.vibrate?.(ms); } catch {} }
  }
  const ro = win.ResizeObserver ? new win.ResizeObserver(() => { layout(); }) : null; if (ro) ro.observe(layer); else win.addEventListener('resize', layout); win.addEventListener('orientationchange', () => setTimeout(layout, 250));

  const labels = {};
  const In = {
    I, el: layer, opts, layout, buzz, drop,
    get device() { return dev; },
    /** While a menu is up the game gets nothing, and arrows, sticks and buttons move about the menu instead. */
    get menu() { return menu; }, set menu(v) { if (v === menu) return; drop(); menu = v; layer.classList.toggle('off', v); if (!v) { for (const n of NAMES) if (held[n]) blocked.add(n); padWas.forEach((w, i) => { if (w && PADS[i]) { held[PADS[i]] |= PAD; blocked.add(PADS[i]); } }); } },
    on: (n, f) => { listeners[n] = f; },
    set(o) { Object.assign(opts, o); layout(); },
    /** What a button does right now. off: it does nothing. */
    label(name, text, off = false, lit = false) { const k = text + off + lit; if (labels[name] === k) return; labels[name] = k; const b = B[name]; if (!b) return; if (b.label && text) b.label.innerHTML = word(text); b.el.classList.toggle('dim', off); b.el.classList.toggle('lit', lit); },
    show(name, v) { const b = B[name]; if (b.hidden === !v) return; b.hidden = !v; b.el.classList.toggle('gone', !v); },
    flash(name) { for (const n in B) B[n].el.classList.toggle('hint', n === name); ring.classList.toggle('hint', name === 'move'); },
    update(dt) {
      readPad(dt); for (const f of fingers.values()) if (f.wait && (f.t += Math.min(dt, .034)) > WAIT) { f.wait = false; press(f.name); }
      const P = I.pressed, R = I.released; for (const n of NAMES) P[n] = R[n] = false;
      // One change per button and frame, so that a tap shorter than a frame is still seen going down and up.
      for (let i = 0; i < queue.length;) { const [n, on] = queue[i]; if (P[n] || R[n]) { i++; continue; } if (on) { P[n] = true; I[n] = true; } else { R[n] = I[n]; I[n] = false; } queue.splice(i, 1); }
      let kx = 0, ky = 0; for (const c of moves) { kx += MOVES[c][0]; ky += MOVES[c][1]; } kx = clamp(kx, -1, 1); ky = clamp(ky, -1, 1); const kl = Math.hypot(kx, ky) || 1; kx /= Math.max(1, kl); ky /= Math.max(1, kl);
      keyX = damp(keyX, kx, kx ? 13 : 20, dt); keyY = damp(keyY, ky, ky ? 13 : 20, dt); if (!kx && Math.abs(keyX) < .02) keyX = 0; if (!ky && Math.abs(keyY) < .02) keyY = 0;
      if (menu) { I.x = I.y = I.cx = I.cy = 0; I.dir = 0; look[0] = look[1] = 0; return I; }
      I.x = clamp(stick.x + keyX + padAxes[0], -1, 1); I.y = clamp(stick.y + keyY + padAxes[1], -1, 1); const l = Math.hypot(I.x, I.y); if (l > 1) { I.x /= l; I.y /= l; }
      const v = opts.invert ? -1 : 1; I.cx = look[0] + padAxes[2] * Math.abs(padAxes[2]) * 3.4 * dt * opts.look; I.cy = (look[1] + padAxes[3] * Math.abs(padAxes[3]) * 2.4 * dt * opts.look) * v; look[0] = look[1] = 0;
      dirT -= dt; I.dir = dirT > 0 ? lastDir : kx || ky ? dirOf(kx, ky) : dirOf(I.x, I.y); return I;
    },
  };
  layer.classList.add('off'); layout(); return In;
}
