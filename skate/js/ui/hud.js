// What is on the screen while skating. Everything here is written only when it changes, and moving parts are
// moved with transforms, so the browser never has to lay out the page again during a run.
import { word, digits } from './letters.js'; import { ICON } from './art.js'; import { make, num, esc } from './kit.js';
import { clamp, damp } from '../core/math.js';

export function createHud({ root, bus, rules, settings, music }) {
  const doc = root.ownerDocument, el = make(doc, 'hud', `${digits()}
    <div class="h-score"><div class="h-num" role="img" aria-label="Score">${'<svg class="dg" viewBox="0 0 66 100"><use/></svg>'.repeat(8)}</div>
      <div class="h-sp"><i></i><span>${word('SPECIAL')}</span></div><div class="h-let"></div><div class="h-goal"></div></div>
    <div class="h-speed"><b></b><span>km/h</span></div>
    <div class="h-line"><div class="h-names"></div><div class="h-sum"></div></div>
    <div class="h-bal"><svg viewBox="-100 -100 200 74"><path class="hb-back" d="M-84-36A92 92 0 0 1 84-36"/><path class="hb-bad" d="M-84-36A92 92 0 0 1-62-67M62-67A92 92 0 0 1 84-36"/><path class="hb-good" d="M-18-90A92 92 0 0 1 18-90"/></svg><i class="hb-n"></i></div>
    <div class="h-msg"></div><div class="h-zone"></div><div class="h-toasts"></div>`);
  root.appendChild(el); const $ = s => el.querySelector(s), uses = [...el.querySelectorAll('.dg use')], cells = [...el.querySelectorAll('.dg')];
  const names = $('.h-names'), sum = $('.h-sum'), line = $('.h-line'), msg = $('.h-msg'), zone = $('.h-zone'), toasts = $('.h-toasts'), bal = $('.h-bal'), needle = $('.hb-n'), sp = $('.h-sp'), fill = $('.h-sp i'), letters = $('.h-let'), goal = $('.h-goal'), speed = $('.h-speed b');
  let shown = -1, count = 0, lineKey = '', sumKey = '', lineHold = 0, message = '', spWas = -1, letKey = '', goalId = '', goalT = 0, vWas = -1, angle = 0, balOn = false, place = null, placeKey = '', busy = 0; const wait = [];

  function score(n) { n = Math.round(n); if (n === shown) return; const s = String(n).padStart(1, '0').slice(-8), old = shown < 0 ? '' : String(shown).slice(-8); if (s.length !== old.length) cells.forEach((c, i) => c.classList.toggle('no', i < 8 - s.length)); for (let i = 0; i < s.length; i++) if (s[s.length - 1 - i] !== old[old.length - 1 - i]) uses[7 - i].setAttribute('href', '#dg' + s[s.length - 1 - i]); shown = n; }
  const again = (e, c) => { e.classList.remove(c); void e.offsetWidth; e.classList.add(c); };
  /** The names in the line. Long lines keep the last few and say how many came before. */
  function combo(h) {
    const all = h.combo, key = all.map(c => c.name).join('|') + '#' + (h.live || ''); if (key === lineKey) return; const before = lineKey; lineKey = key;
    if (!all.length && !h.live) { if (lineHold <= 0) line.classList.remove('on'); return; }
    lineHold = 0; line.className = 'h-line on'; const max = (root.clientWidth < 560 ? 2 : 3) - (h.live ? 1 : 0), cut = Math.max(0, all.length - max), last = all[all.length - 1], live = h.live && (!last || last.name !== h.live) ? h.live : '';
    const fresh = live || !before.includes(all.length ? last.name : '~') || before.split('|').length !== all.length;
    names.innerHTML = (cut ? `<em class="more">+${cut}</em>` : '') + all.slice(cut).map((c, i, a) => `<span class="nm${!live && i === a.length - 1 && fresh ? ' new' : ''}">${word(c.name, { edge: 10 })}</span>`).join('<em>+</em>') + (live ? (all.length ? '<em>+</em>' : '') + `<span class="nm live new">${word(live, { edge: 10 })}</span>` : '');
    fit();
  }
  /** Shrinks a long line of names to the space there is. Runs once when the names change, not each frame. */
  function fit() { names.style.transform = ''; const w = names.scrollWidth, room = line.clientWidth; names.style.transform = w > room ? `scale(${Math.max(.4, room / w).toFixed(3)})` : ''; }
  function total(h) { const on = h.base > 0, k = on ? h.base + 'x' + h.mult : ''; if (k === sumKey) return; sumKey = k; if (on) sum.innerHTML = word(num(h.base), { edge: 10 }) + `<b>${word('x' + (h.mult % 1 ? h.mult.toFixed(1) : h.mult), { edge: 10 })}</b>`; }
  bus.on('combo', ({ points }) => { if (!points) return; lineHold = 1.5; sum.innerHTML = word('+' + num(points), { edge: 10 }); sumKey = '-'; line.className = 'h-line on won'; });
  bus.on('comboLost', () => { if (!line.classList.contains('on')) return; lineHold = .9; sumKey = '-'; line.className = 'h-line on lost'; });

  const GOOD = /clean|best|ready|stairs|gap|letter/i, BAD = /lost|sketchy/i;
  function say(text) { if (!text || /^Goal done/.test(text) || /^Letter/.test(text)) return; msg.innerHTML = word(text, { edge: 11, drop: 6, hop: 10, rough: 2 }); msg.className = 'h-msg ' + (BAD.test(text) ? 'bad' : /special/i.test(text) ? 'gold' : GOOD.test(text) ? 'good' : ''); again(msg, 'on'); }
  bus.on('land', ({ quality }) => { if (quality === 'sketchy') say('Sketchy'); });
  bus.on('zone', ({ name }) => { if (!name) return; zone.innerHTML = word(name, { edge: 10, rough: 1.5 }) + '<i></i>'; again(zone, 'on'); });

  /** A sticker that slaps on, stays a while and peels off. They wait for one another. */
  function toast(kind, small, big, ico, ms = 2800) { if (wait.length > 3) wait.splice(0, 1); wait.push([kind, small, big, ico, ms]); next(); }
  function next() { if (busy || !wait.length) return; busy = 1; const [kind, small, big, ico, ms] = wait.shift(); const t = make(doc, 'toast t-' + kind, `${ico ? `<span class="t-i">${ICON[ico]}</span>` : ''}<div><small>${esc(small)}</small><strong>${esc(big)}</strong></div>`); toasts.appendChild(t); setTimeout(() => { t.classList.add('off'); setTimeout(() => t.remove(), 320); busy = 0; next(); }, wait.length ? Math.min(ms, 1500) : ms); }
  bus.on('challenge', ({ name }) => toast('goal', 'Challenge done', name, 'tick', 3400));
  bus.on('newTrick', ({ def }) => { if (def) toast('new', 'New in your trick book', def.name, '', 1700); });
  bus.on('track', ({ title, style }) => toast('track', style ? `Now playing, ${style}` : 'Now playing', title, 'head', 3000));
  bus.on('letter', ({ letter }) => toast('goal', 'You found a letter', letter, '', 1700));

  function update(S, dt, playing) {
    const h = rules.hud; if (!h || !playing) return;
    if (count > h.score) count = h.score; if (count !== h.score) { count = Math.abs(h.score - count) < 3 ? h.score : damp(count, h.score, 9, dt); } score(count);
    combo(h); total(h); if (lineHold > 0 && (lineHold -= dt) <= 0 && !h.combo.length && !h.live) { line.classList.remove('on'); lineKey = ''; }
    const k = Math.round(clamp(h.special ?? S.special ?? 0) * 100) / 100; if (k !== spWas) { fill.style.transform = `scaleX(${k})`; if ((k >= 1) !== (spWas >= 1)) sp.classList.toggle('full', k >= 1); spWas = k; }
    if (h.message !== message) { message = h.message; if (message) say(message); }
    if (h.letters?.length) { const q = h.letters.map(l => l.got ? 1 : 0).join(''); if (q !== letKey) { letKey = q; letters.innerHTML = h.letters.some(l => l.got) && !h.letters.every(l => l.got) ? h.letters.map(l => `<b class="${l.got ? 'got' : ''}">${word(l.letter)}</b>`).join('') : ''; } }
    const g = rules.next; if (g && settings.goals && g.id !== goalId) { goalId = g.id; goal.innerHTML = `<small>Next challenge</small>${esc(g.text)}`; again(goal, 'on'); goalT = 11; } if (goalT > 0 && (goalT -= dt) <= 0) goal.classList.remove('on');
    if (settings.speed) { const v = Math.round((S.speed || 0) * 3.6); if (v !== vWas) { vWas = v; speed.textContent = v; } }
    // Balance: the needle leans the way the skater tips.
    const m = S.mode, on = m === 'grind' || m === 'manual' || m === 'lip' || m === 'plant' || (m === 'stance' && Math.abs(S.balance || 0) > .001); if (on !== balOn) { balOn = on; bal.classList.toggle('on', on); }
    if (on) { angle = damp(angle, clamp(S.balance ?? S.grind?.balance ?? 0, -1, 1) * 62, 30, dt); needle.style.transform = `rotate(${angle.toFixed(1)}deg)`; const bad = Math.abs(angle) > 44; if (bad !== bal.bad) { bal.bad = bad; bal.classList.toggle('bad', bad); } if (place) { const q = `translate(${place[0] | 0}px,${place[1] | 0}px)`; if (q !== placeKey) bal.style.transform = placeKey = q; } } else angle = 0;
  }
  void music;
  return { el, update, say, toast, fit, place(x, y) { place = [x, y]; bal.classList.add('free'); }, apply() { el.classList.toggle('with-speed', !!settings.speed); goalId = ''; }, reset() { count = 0; score(0); lineKey = '~'; } };
}
