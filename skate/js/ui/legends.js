// Pages about real skaters: words and dates only. No pictures, and nobody here has anything to do with the game.
import { word } from './letters.js'; import { ICON } from './art.js'; import { esc, frame, sticker, site } from './kit.js';

/** How a 900 goes: up one side, two and a half turns above the ramp, down the same side. Drawn for this page. */
const diagram = () => {
  const pts = [[0, 96, 178, 'He pumps for all the speed he can get'], [180, 118, 104, 'Head and shoulders throw the spin; he grabs and tucks up small'], [360, 146, 58, 'One turn. The wall goes out of sight'], [540, 176, 44, 'One and a half: as far as a McTwist'], [720, 204, 62, 'Two turns. He looks for the wall and moves his weight back'], [900, 224, 112, 'Two and a half. Let go, stand up, roll away']];
  const man = (a, x, y, i) => `<g transform="translate(${x} ${y})"><circle r="17"/><g transform="rotate(${a % 360})"><path class="d-b" d="M-13 5H13"/><path class="d-m" d="M0 4L-5-3 1-7 0-12"/><circle class="d-h" cx="1" cy="-13" r="3.200"/></g><text y="29">${i + 1}</text></g>`;
  return `<svg class="nine00" viewBox="40 10 260 236" role="img" aria-label="Six moments of a 900"><path class="d-ramp" d="M52 240V140C52 200 92 236 150 236H292V246H52Z"/><path class="d-way" d="M96 178C100 60 150 20 186 34C224 50 228 84 224 122"/>${pts.map((p, i) => man(p[0], p[1], p[2], i)).join('')}</svg><ol>${pts.map(p => `<li><b>${p[0]}&deg;</b> ${esc(p[3])}</li>`).join('')}</ol>`;
};
const strip = s => String(s || '').replace(/\s*\[https?:[^\]]*\]/g, '');

export function createLegends(ui) {
  const { rules } = ui, H = rules.hawk || {}, all = rules.skaters || []; let who = null, tab = 'story', era = '', query = '', el = null;
  const eras = ['60s', '70s', '80s', '90s', '2000s', '2010s', '2020s'], order = e => eras.indexOf(e);
  const active = (s, e) => { const [a, b = a] = String(s.era || '').split('-').map(x => x === 'present' ? '2020s' : x); return order(a) <= order(e) && order(e) <= order(b); };
  const trickOf = n => rules.tricks.find(t => t.name.toLowerCase() === String(n).toLowerCase() || (t.aka || []).some(a => a.toLowerCase() === String(n).toLowerCase()));
  const link = n => { const t = trickOf(n); return t ? sticker(n, 'toTrick', 'tag', `data-id="${t.id}"`) : `<span class="stk tag flat">${esc(n)}</span>`; };
  const goals = ids => (Array.isArray(ids) ? ids : [ids]).map(id => (rules.challenges || []).find(c => c.id === id)).filter(Boolean).map(c => `<div class="goal ${c.done ? 'done' : ''}"><i>${c.done ? ICON.tick : ''}</i><div><b>${esc(c.name)}</b><p>${esc(c.text)}</p></div></div>`).join('');
  const NOTE = `<p class="note">${esc(rules.note || 'Text tributes with public facts. Nobody shown here is part of this game or endorses it.')}</p>`;

  const html = () => frame('Legends').replace('<div class="body" data-scroll></div>', `<div class="body two"><section class="list"><div class="finder"><label class="find">${ICON.search}<input type="search" placeholder="Find a skater" aria-label="Find a skater" autocomplete="off" spellcheck="false"></label></div><div class="chips" role="group" aria-label="Years"><button class="chip on" data-do="era" data-v="">All years</button>${eras.map(e => `<button class="chip" data-do="era" data-v="${e}">${e}</button>`).join('')}</div><div class="rows" data-scroll></div></section><section class="page" data-scroll></section></div>`);
  function list() {
    const q = query.toLowerCase().trim(), hit = all.filter(s => (!era || active(s, era)) && (!q || [s.name, s.country, ...(s.signature || [])].join(' ').toLowerCase().includes(q))), hawk = (!q || 'tony hawk 900'.includes(q)) && (!era || order(era) >= 2);
    el.querySelector('.rows').innerHTML = (hawk ? `<button class="hawk ${who === 'hawk' ? 'on' : ''}" data-do="who" data-v="hawk"><small>The one who landed the 900</small>${word('Tony Hawk', { rough: 2, hop: 6 })}</button>` : '') + hit.map(s => `<button class="row wide ${who === s.name ? 'on' : ''}" data-do="who" data-v="${esc(s.name)}"><span class="rn">${esc(s.name)}<small>${esc(s.signature?.[0] || s.country || '')}</small></span><em>${esc(s.era || '')}</em></button>`).join('') + (hit.length || hawk ? '' : '<p class="none">No skater with that name here.</p>') + NOTE;
    for (const c of el.querySelectorAll('.chip')) c.classList.toggle('on', c.dataset.v === era);
  }
  function hawk(p) {
    const N = H.the900 || {}, T = { story: 'His story', tricks: 'His tricks', nine: 'The 900' };
    const body = tab === 'story' ? `<ol class="years">${(H.timeline || []).map((t, i, a) => `<li>${i && a[i - 1].year === t.year ? '<b class="same"></b>' : `<b>${word(String(t.year))}</b>`}<p>${esc(t.what)}</p></li>`).join('')}</ol>`
      : tab === 'tricks' ? `<p>He made up or was first to land dozens of tricks. The red ones are in your trick book: tap to see them.</p><ul class="inv">${(H.tricks || []).map(t => { const q = trickOf(t.name); return `<li>${q ? sticker(t.name, 'toTrick', 'tag', `data-id="${q.id}"`) : `<span class="stk tag flat">${esc(t.name)}</span>`}${t.year ? `<em>${t.year}</em>` : ''}<p>${esc(strip(t.what))}</p></li>`; }).join('')}</ul>${Array.isArray(H.style) ? `<h3>How he skates</h3><ul class="facts">${H.style.map(f => `<li>${esc(strip(f?.text || f))}</li>`).join('')}</ul>` : ''}`
        : `<div class="n9"><div class="n9d">${diagram()}</div><p class="lead">${esc(strip(N.how))}</p><h3>What is known about that night</h3><ul class="facts">${(N.facts || []).map(f => `<li>${esc(strip(f?.what || f?.text || f))}</li>`).join('')}</ul>${H.goals ? `<h3>Try it yourself</h3>${goals(H.goals)}` : ''}</div>`;
    p.innerHTML = `<div class="tp hawkp"><h2>${word('Tony Hawk', { rough: 2, hop: 6 })}</h2><p class="facts1">Born ${H.born || 1968}, ${esc(H.country || 'USA')}. Skates ${esc(H.stance || 'goofy')}.</p><div class="seg">${Object.entries(T).map(([k, l]) => `<button class="${k === tab ? 'on' : ''}" data-do="tab" data-v="${k}">${l}</button>`).join('')}</div>${body}<p class="src">Sources: ${[...new Set([...(H.timeline || []), ...(H.tricks || [])].map(t => site(t.source)).filter(Boolean))].slice(0, 9).map(esc).join(', ')}</p>${NOTE}</div>`;
  }
  function page() {
    const p = el.querySelector('.page'); if (!who) { who = 'hawk'; } p.scrollTop = 0; if (who === 'hawk') return hawk(p); const s = all.find(q => q.name === who);
    p.innerHTML = `<div class="tp"><div class="tp-h"><span class="tp-f">${esc(s.era || '')}</span></div><h2>${word(s.name, { rough: 1.8 })}</h2><p class="facts1">${[s.born ? 'Born ' + esc(s.born) : '', esc(s.country || ''), s.stance ? 'skates ' + esc(s.stance) : ''].filter(Boolean).join(', ')}</p><p class="lead">${esc(s.knownFor || s.known_for || '')}</p>
      ${s.signature?.length ? `<h3>Known for</h3><div class="tags">${s.signature.map(link).join('')}</div>` : ''}${s.first ? `<h3>First</h3><p>${esc(s.first)}</p>` : ''}${s.goal ? `<h3>Skate like that</h3>${goals(s.goal)}` : ''}${site(s.source) ? `<p class="src">Source: ${esc(site(s.source))}</p>` : ''}${NOTE}</div>`;
  }
  return {
    name: 'legends', html, open(e, o = {}) { el = e; const inp = el.querySelector('input'); inp.value = query; inp.addEventListener('input', () => { query = inp.value; list(); }); if (o.who) { who = o.who; } page(); list(); el.classList.toggle('detail', !!o.who); },
    back() { if (el.classList.contains('detail') && ui.narrow()) { el.classList.remove('detail'); return true; } return false; },
    do: { era: b => { era = b.dataset.v; list(); el.querySelector('.rows').scrollTop = 0; }, who: b => { who = b.dataset.v; tab = 'story'; page(); for (const r of el.querySelectorAll('.rows [data-do]')) r.classList.toggle('on', r.dataset.v === who); el.classList.add('detail'); if (ui.narrow()) ui.focusFirst(el.querySelector('.page')); }, tab: b => { tab = b.dataset.v; page(); el.querySelector(`.seg [data-v="${tab}"]`)?.focus({ preventScroll: true }); }, toTrick: b => ui.go('book', { id: b.dataset.id }) },
  };
}
