// The trick book: every trick, how it is done, which buttons do it now, and a skater who shows it.
import { word } from './letters.js'; import { ICON, arrow, sign } from './art.js';
import { esc, frame, sticker, FAMILIES, hard, site, icon } from './kit.js';

const CTX = { flip: ['Flip', 'in the air or rolling', 'flip'], grab: ['Grab', 'in the air', 'grab'], grind: ['Grind', 'at a rail or ledge', 'grind'], manual: ['Grind', 'on flat ground', 'grind'], lip: ['Grind', 'at the top of a ramp', 'grind'], foot: ['Grab', 'while rolling on the ground', 'grab'], stance: ['Grab', 'while nearly standing still', 'grab'], special: ['Special', 'with a full meter', 'special'] };
const AROUND = [8, 1, 2, 7, 0, 3, 6, 5, 4]; // the nine places of the stick, as they lie on the screen

export function createBook(ui) {
  const { rules, act, input } = ui, all = rules.tricks; let chosen = all.find(t => t.id === 'kickflip') || all[0], family = '', done = '', query = '', watching = false, slot = null, speed = 1, rows = null, el = null, sort = 'book';
  const isDone = t => !!rules.landed?.(t.id), name = f => FAMILIES.find(q => q[0] === f)?.[1] || f;
  const norm = s => s.toLowerCase().replace(/[^a-z0-9]/g, '');

  function html() {
    const fams = FAMILIES.filter(([f]) => all.some(t => t.family === f)), n = all.filter(isDone).length;
    return frame('Trick book', { tools: `<span class="count"><b>${n}</b> of ${all.length} landed</span>` }).replace('data-scroll></div>', '></div>').replace('<div class="body" >', `<div class="body two">
      <section class="list"><div class="finder"><label class="find">${ICON.search}<input type="search" placeholder="Find a trick" aria-label="Find a trick" autocomplete="off" autocorrect="off" spellcheck="false" enterkeyhint="search"></label>
        <button class="stk pick" data-do="done">Show all</button></div>
        <div class="chips" role="group" aria-label="Kind of trick"><button class="chip on" data-do="family" data-v="">All</button>${fams.map(([f, l]) => `<button class="chip" data-do="family" data-v="${f}">${l}</button>`).join('')}</div>
        <div class="rows" data-scroll></div></section><section class="page" data-scroll></section>`);
  }
  function build(list) {
    list.innerHTML = FAMILIES.map(([f, l]) => { const t = all.filter(q => q.family === f).sort((a, b) => a.difficulty - b.difficulty); return t.length ? `<div class="fam" data-f="${f}"><h2>${word(l, { rough: 1.5 })}</h2>${t.map(q => `<button class="row" data-do="trick" data-id="${q.id}"><i class="dn"></i><span class="rn">${esc(q.name)}</span>${q.signature ? '<em>signature</em>' : ''}${hard(q.difficulty)}</button>`).join('')}</div>` : ''; }).join('') + '<p class="none">Nothing with that name. Try fewer letters, or another kind of trick.</p>';
    rows = [...list.querySelectorAll('.row')].map(r => { const t = rules.byId[r.dataset.id]; return { r, t, fam: r.parentNode, words: norm([t.name, ...(t.aka || []), t.by || ''].join(' ')) }; });
  }
  function filter() {
    const q = norm(query); let n = 0; const live = new Set();
    for (const { r, t, fam, words } of rows) { const ok = (!family || t.family === family) && (!done || (done === 'yes') === isDone(t)) && (!q || words.includes(q)); r.hidden = !ok; r.classList.toggle('got', isDone(t)); r.classList.toggle('on', t === chosen); if (ok) { n++; live.add(fam); } }
    for (const f of el.querySelectorAll('.fam')) f.hidden = !live.has(f); el.querySelector('.none').hidden = n > 0;
    for (const c of el.querySelectorAll('.chip')) c.classList.toggle('on', c.dataset.v === family); el.querySelector('.pick').textContent = done === 'yes' ? 'Landed' : done === 'no' ? 'Not yet' : 'Show all';
  }
  const press = (c, dir, bank) => { const d = input.device; return `<span class="combo">${sign(CTX[c][2], d)}${bank ? '<small>twice</small>' : ''}${dir ? `<small>and</small><span class="stickdir">${arrow(dir)}</span>` : ''}</span>`; };
  function buttons(t) {
    const w = rules.where ? rules.where(t.id) : [], d = input.device; const line = rules.howTo ? rules.howTo(t.id) : '';
    if (w.length) return `<ul class="does">${w.slice(0, 3).map(s => `<li>${press(s.context, s.dir, s.bank)}<span>${CTX[s.context][1]}</span></li>`).join('')}</ul>`;
    if (t.auto) return `<p class="auto">${esc(t.auto)}</p>`; if (t.variant || t.stance) return `<p class="auto">${esc(line)}</p>`; void d; return `<p class="auto">${esc(line || 'It is not on a button yet.')}</p>`;
  }
  function page() {
    const t = chosen, p = el.querySelector('.page'); if (slot) return slots(p);
    const ctx = (rules.contexts || []).filter(c => rules.fits?.(c, t.id));
    p.innerHTML = `<div class="tp"><div class="tp-h"><span class="tp-f">${name(t.family)}</span>${isDone(t) ? `<span class="stamp">${ICON.tick} Landed</span>` : ''}</div><h2>${word(t.name, { rough: 1.6 })}</h2>
      <div class="tp-m">${hard(t.difficulty)}<span>${t.difficulty}/10</span></div>
      <div class="acts">${sticker('Watch it', 'watch', 'go', '', 'play')}${ctx.length ? sticker('Put it on a button', 'slots') : ''}</div>
      <h3>In the game</h3>${buttons(t)}<h3>On a real board</h3><p class="how">${esc(t.how)}</p>
      ${t.by || t.year ? `<h3>First done by</h3><p>${esc(t.by || 'Nobody knows for sure')}${t.year ? `, ${t.year}` : ''}</p>` : ''}${t.aka?.length ? `<p class="aka">Also called ${esc(t.aka.join(', '))}</p>` : ''}${site(t.source) ? `<p class="src">Source: ${esc(site(t.source))}</p>` : ''}</div>`;
    p.scrollTop = 0;
  }
  function slots(p) {
    const t = chosen, ctx = rules.contexts.filter(c => rules.fits(c, t.id)); if (!ctx.includes(slot.c)) slot.c = ctx[0]; const S = rules.slots[slot.c];
    p.innerHTML = `<div class="tp"><div class="tp-h">${sticker('Done', 'slotsDone', '', '', 'back')}</div><h2 class="small">${word(t.name)}</h2><p>Choose where it goes. It takes the place of the trick that is there now.</p>
      ${ctx.length > 1 ? `<div class="seg">${ctx.map(c => `<button class="${c === slot.c ? 'on' : ''}" data-do="slotCtx" data-v="${c}">${{ flip: 'Flip', grab: 'Grab', grind: 'Grind', manual: 'Manual', lip: 'Lip', foot: 'Foot plant', stance: 'Freestyle', special: 'Special' }[c]}</button>`).join('')}</div>` : ''}
      <p class="where">${sign(CTX[slot.c][2], input.device)} ${CTX[slot.c][1]}</p>
      <div class="seg"><button class="${slot.b ? '' : 'on'}" data-do="bank" data-v="0">One tap</button><button class="${slot.b ? 'on' : ''}" data-do="bank" data-v="1">Two quick taps</button></div>
      <div class="nine">${AROUND.map(d => { const id = S[d][slot.b], q = rules.byId[id]; return `<button class="${id === t.id ? 'on' : ''}" data-do="put" data-v="${d}">${arrow(d)}<span>${esc(q ? q.name : 'Free')}</span></button>`; }).join('')}</div></div>`;
  }
  /** The free part of the screen, where the skater shows the trick. */
  function area() { const s = el.querySelector('.stage').getBoundingClientRect(); return { x: s.left, y: s.top, w: s.width, h: s.height }; }
  function show() { requestAnimationFrame(() => { if (watching) act({ type: 'preview', def: chosen, speed, area: area() }); }); }
  function watch(on) {
    if (on === watching) return; watching = on; el.classList.toggle('watching', on); ui.see(on); if (on) { slot = null; page(); show(); } else act({ type: 'previewStop' });
  }
  return {
    name: 'book', html,
    open(e, o = {}) {
      el = e; slot = null; watching = false; speed = 1; const st = document.createElement('div'); st.className = 'stage'; st.innerHTML = `<div class="st-top"><strong></strong></div><div class="st-bar">${icon('turnL', 'turnL', 'Turn left')}${icon('again', 'replay', 'Play it again')}<button class="stk" data-do="slow">Full speed</button>${icon('turnR', 'turnR', 'Turn right')}</div>`; el.appendChild(st);
      let from = null; st.addEventListener('pointerdown', q => { if (q.target.closest('button')) return; from = [q.clientX, q.clientY]; st.setPointerCapture(q.pointerId); }); st.addEventListener('pointermove', q => { if (!from) return; act({ type: 'previewTurn', dx: (q.clientX - from[0]) * .009, dy: (q.clientY - from[1]) * .006 }); from = [q.clientX, q.clientY]; }); for (const k of ['pointerup', 'pointercancel']) st.addEventListener(k, () => { from = null; });
      build(el.querySelector('.rows')); const inp = el.querySelector('input'); inp.value = query; inp.addEventListener('input', () => { query = inp.value; filter(); });
      if (o.id && rules.byId[o.id]) chosen = rules.byId[o.id]; if (o.id) { family = ''; done = ''; query = inp.value = ''; } filter(); page(); el.classList.toggle('detail', !!o.id); if (o.id) rows.find(r => r.t === chosen)?.r.scrollIntoView({ block: 'center' }); else el.querySelector('.row.on')?.scrollIntoView({ block: 'center' });
    },
    close() { watch(false); }, back() { if (watching) { watch(false); return true; } if (slot) { slot = null; page(); return true; } if (el.classList.contains('detail') && ui.narrow()) { el.classList.remove('detail'); return true; } return false; },
    resize() { if (watching) show(); }, device() { if (el) page(); },
    do: {
      family: b => { family = b.dataset.v; filter(); el.querySelector('.rows').scrollTop = 0; b.scrollIntoView({ inline: 'center', block: 'nearest' }); }, done: () => { done = done === '' ? 'no' : done === 'no' ? 'yes' : ''; filter(); },
      trick: b => { chosen = rules.byId[b.dataset.id]; slot = null; for (const r of rows) r.r.classList.toggle('on', r.t === chosen); page(); el.classList.add('detail'); if (ui.narrow()) ui.focusFirst(el.querySelector('.page')); },
      watch: () => { if (watching) show(); else watch(true); }, replay: () => show(), slow: b => { speed = speed === 1 ? .5 : speed === .5 ? .25 : 1; b.textContent = { 1: 'Full speed', .5: 'Half speed', .25: 'Quarter speed' }[speed]; act({ type: 'previewSpeed', value: speed }); }, turnL: () => act({ type: 'previewTurn', dx: -.55, dy: 0 }), turnR: () => act({ type: 'previewTurn', dx: .55, dy: 0 }),
      slots: () => { watch(false); const w = rules.where?.(chosen.id)?.[0]; slot = { c: w?.context || rules.contexts.find(c => rules.fits(c, chosen.id)), b: w?.bank || 0 }; page(); ui.focusFirst(el.querySelector('.page')); }, slotsDone: () => { slot = null; page(); }, slotCtx: b => { slot.c = b.dataset.v; page(); }, bank: b => { slot.b = +b.dataset.v; page(); },
      put: b => { const d = +b.dataset.v; if (rules.setSlot(slot.c, d, slot.b, chosen.id)) { page(); ui.flash(`${chosen.name} is on ${CTX[slot.c][0]}${d ? ' + ' + rules.dirs[d] : ''}${slot.b ? ', two taps' : ''}`); el.querySelector(`.nine [data-v="${d}"]`)?.focus({ preventScroll: true }); } else ui.flash('It does not fit there.'); },
    },
  };
}
