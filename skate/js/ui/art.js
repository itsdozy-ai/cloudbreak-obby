// The drawings of the interface: the logo, stickers, button signs. All paths drawn for this game.
// Paint colours: bone, vermilion, marigold, teal, grip black. They are set in css/game.css.
import { outline } from './letters.js';

/** The logo: SK8TE. Fat cut letters; the 8 is two wheels, the upper one with a sleepy eye; all of it rides a board. */
export function logo(cls = '') {
  const L = [['S', 'lg-red', 6, 4], ['K', 'lg-gold', 160, -2], ['T', 'lg-teal', 470, 2], ['E', 'lg-red', 622, -3]].map(([c, col, x, turn]) => { const o = outline(c, { rough: 1.5, lean: .06 }); return { col, d: o.d, t: `translate(${x} 22) rotate(${turn} 60 90) scale(${(132 / o.w).toFixed(3)} 1.84)` }; });
  const all = (cl, w) => L.map(l => `<path class="${cl}" d="${l.d}" transform="${l.t}" fill-rule="evenodd" stroke-width="${w}"/>`).join(''), wheels = r => `<circle cx="384" cy="64" r="${68 + r}"/><circle cx="384" cy="172" r="${76 + r}"/>`;
  return `<svg class="logo ${cls}" viewBox="-24 -36 828 372" role="img" aria-label="SK8TE">
  <g class="lg-back" transform="translate(12 13)">${all("", 21)}${wheels(16)}</g>
  <g class="lg-board"><path class="lg-truck" d="M150 276h34v22h-34zM590 268h34v22h-34z"/><circle cx="167" cy="306" r="24"/><circle cx="607" cy="298" r="24"/><circle class="lg-hub" cx="167" cy="306" r="8"/><circle class="lg-hub" cx="607" cy="298" r="8"/>
  <path class="lg-deck" d="M4 232C20 254 52 262 90 262L684 254C726 252 756 240 772 216C780 220 784 228 782 236C766 266 732 278 688 280L92 288C46 288 14 274 -6 248C-8 240 -4 234 4 232Z"/></g>
  <g class="lg-edge">${all("", 18)}${wheels(13)}</g>${L.map(l => `<path class="${l.col} lg-fat" d="${l.d}" transform="${l.t}" fill-rule="evenodd" stroke-width="6.5"/>`).join('')}
  <g><g class="lg-wheel">${wheels(0)}</g><circle class="lg-core" cx="384" cy="172" r="42"/><circle class="lg-iris" cx="384" cy="172" r="25"/><circle class="lg-pupil" cx="384" cy="172" r="10"/>
  <circle class="lg-core" cx="384" cy="62" r="42"/><circle class="lg-iris" cx="384" cy="68" r="25"/><circle class="lg-pupil" cx="386" cy="74" r="11"/><path class="lg-lid" d="M341 62C342 34 362 19 384 19C406 19 426 34 427 62C412 70 398 72 384 72C370 72 356 70 341 62Z"/><path class="lg-lash" d="M339 60C354 70 370 73 384 73C400 73 414 70 429 60"/></g>
  <path class="lg-shine" d="M330 36C336 22 346 12 358 7M322 150C328 134 338 122 350 116"/></svg>`;
}

const P = (d, box = 24, more = '') => `<svg class="ico" viewBox="0 0 ${box} ${box}" aria-hidden="true">${more}<path d="${d}"/></svg>`;
export const ICON = {
  pause: P('M5 3h5v18H5zM14 3h5v18h-5z'), back: P('M10 3v6h11v6H10v6L1 12z'), next: P('M3 3l10 7V3l8 9-8 9v-7L3 21z'), prev: P('M21 3l-10 7V3l-8 9 8 9v-7l10 7z'),
  play: P('M5 2l16 10L5 22z'), close: P('M5 2l7 7 7-7 3 3-7 7 7 7-3 3-7-7-7 7-3-3 7-7-7-7z'), tick: P('M2 12l4-4 4 4L20 3l3 4-13 14z'), search: `<svg class="ico" viewBox="0 0 24 24" aria-hidden="true"><path fill-rule="evenodd" d="M10 1a9 9 0 0 1 7.3 14.3L23 21l-2.6 2.6-5.7-5.7A9 9 0 1 1 10 1zm0 3.6a5.4 5.4 0 1 0 0 10.8 5.4 5.4 0 0 0 0-10.8z"/></svg>`,
  camera: P('M2 6h5l2-3h6l2 3h5v14H2zM12 8.2a4.6 4.6 0 1 0 .1 0zM12 11a1.9 1.9 0 1 1-.1 0z'), stance: P('M8 1l1 5H5.6C4 8 3.4 10 3.6 13L0 13.4C-.2 9.6 .8 6.6 3 4zM16 23l-1-5h3.4c1.6-2 2.2-4 2-7l3.600-.4c.2 3.800-.8 6.800-3 9.400zM9 9h6v6H9z'),
  head: P('M12 2C6 2 2 6.500 2 12v7h6v-8H5.500C5.800 7.800 8.400 5.400 12 5.400S18.200 7.800 18.500 11H16v8h6v-7C22 6.500 18 2 12 2z'), pin: P('M12 1a8 8 0 0 1 8 8c0 5-5 9-8 14C9 18 4 14 4 9a8 8 0 0 1 8-8zm0 5a3 3 0 1 0 .1 0z'), slow: P('M12 2a10 10 0 1 1-.1 0zM10.500 6v7l5 3.500 1.700-2.500-3.700-2.500V6z'), turnL: P('M9 1v4c7 0 13 3 13 8 0 4-4 7-9 8v-4c3-.6 5-2 5-4 0-2.600-4-4-9-4v4L1 7z'), turnR: P('M15 1v4C8 5 2 8 2 13c0 4 4 7 9 8v-4c-3-.6-5-2-5-4 0-2.600 4-4 9-4v4l8-6z'), again: P('M12 3a9 9 0 1 0 9 9h-3.600A5.400 5.400 0 1 1 12 6.600V10l7-5-7-5z'), lock: P('M6 10V7a6 6 0 0 1 12 0v3h2v12H4V10zm3.200 0h5.600V7a2.800 2.800 0 0 0-5.600 0z'),
};
/** A skateboard from the side, for the board button; tilted when it is in the hand. */
export const boardSide = `<svg class="bside" viewBox="0 0 120 40" aria-hidden="true"><path class="bs-deck" d="M2 6C8 5 12 8 18 11C22 13 26 13 30 13H90C94 13 98 13 102 11C108 8 112 5 118 6C118 11 113 13 107 17C102 20 97 21 90 21H30C23 21 18 20 13 17C7 13 2 11 2 6Z"/><path class="bs-truck" d="M26 20h14l-3 7h-8zM80 20h14l-3 7h-8z"/><circle class="bs-wheel" cx="33" cy="30" r="8"/><circle class="bs-wheel" cx="87" cy="30" r="8"/><circle class="bs-hub" cx="33" cy="30" r="2.600"/><circle class="bs-hub" cx="87" cy="30" r="2.600"/></svg>`;
/** A deck seen from below: the shape of the board button. */
export const deckShape = `<svg class="deckshape" viewBox="0 0 220 72" preserveAspectRatio="none" aria-hidden="true"><path d="M36 2H184C206 2 218 16 218 36S206 70 184 70H36C14 70 2 56 2 36S14 2 36 2Z"/></svg>`;
/** One swipe of a wide brush, stretched behind the chosen line of a menu. */
export const swipe = `<svg class="swipe" viewBox="0 0 300 60" preserveAspectRatio="none" aria-hidden="true"><path d="M6 14C2 9 10 7 22 8L70 4 128 7 190 2 262 6C280 5 297 8 292 13L298 20 288 25 296 33 284 38 293 46C290 52 276 52 262 51L196 57 122 52 60 58 18 54C8 54 2 51 7 46L1 39 9 33 3 25 10 21Z"/></svg>`;
/** An arrow for a stick direction 1..8 (0: a dot). */
export const arrow = d => d ? `<svg class="arr" viewBox="-12 -12 24 24" aria-hidden="true"><path transform="rotate(${(d - 1) * 45})" d="M0-10L8 0H3.500V9H-3.500V0H-8Z"/></svg>` : '<svg class="arr dot" viewBox="-12 -12 24 24" aria-hidden="true"><circle r="4.500"/></svg>';

/** Signs for what is in the player's hands. Shapes for one kind of controller, letters for the others. */
const KEYS = { ollie: 'Space', flip: 'J', grab: 'K', grind: 'L', board: 'E', stanceKey: 'Q', special: 'F', camera: 'C', respawn: 'R', pause: 'Esc', book: 'Tab', move: 'WASD', look: 'Mouse' };
const shape = d => `<svg class="padsign" viewBox="-12 -12 24 24" aria-hidden="true"><path d="${d}"/></svg>`;
const PADS = {
  shapes: { ollie: shape('M-6-6L6 6M6-6L-6 6'), flip: shape('M-6-6H6V6H-6Z'), grab: shape('M0-7A7 7 0 1 1-.1-7Z'), grind: shape('M0-7L7 5H-7Z'), stanceKey: 'L1', board: 'R1', special: 'R2', respawn: 'Select', camera: 'R3', pause: 'Start', book: 'Start' },
  letters: { ollie: 'A', flip: 'X', grab: 'B', grind: 'Y', stanceKey: 'LB', board: 'RB', special: 'RT', respawn: 'Back', camera: 'R3', pause: 'Start', book: 'Start' },
  swapped: { ollie: 'B', flip: 'Y', grab: 'A', grind: 'X', stanceKey: 'L', board: 'R', special: 'ZR', respawn: '-', camera: 'R3', pause: '+', book: '+' },
};
const NAMES = { ollie: 'OLLIE', flip: 'FLIP', grab: 'GRAB', grind: 'GRIND', board: 'BOARD', stanceKey: 'STANCE', special: 'SPECIAL', camera: 'CAMERA', respawn: 'RESPAWN', pause: 'PAUSE', book: 'TRICK BOOK' };
/** The sign for a button on the device in use: {kind:'touch'|'keys'|'pad', pad:'shapes'|'letters'|'swapped'}. */
export function sign(name, dev) {
  if (dev.kind === 'touch') return `<b class="sg sg-touch sg-${name}">${name === 'move' ? 'LEFT THUMB' : name === 'look' ? 'DRAG' : NAMES[name] || name}</b>`;
  if (dev.kind === 'pad') { const t = name === 'move' ? 'Left stick' : name === 'look' ? 'Right stick' : PADS[dev.pad || 'letters'][name]; return `<b class="sg sg-pad sg-${name}">${t}</b>`; }
  return `<b class="sg sg-key">${KEYS[name] || name}</b>`;
}

/** Grip tape: black grit, drawn once into a small tile that repeats. Splats: a fine spray of paint. */
export function textures(doc) {
  const tile = (n, draw) => { const c = doc.createElement('canvas'); c.width = c.height = n; const g = c.getContext('2d'); draw(g, n); try { return `url(${c.toDataURL('image/png')})`; } catch { return 'none'; } };
  let seed = 7; const r = () => { seed = seed * 16807 % 2147483647; return seed / 2147483647; };
  const grip = tile(192, (g, n) => { const im = g.createImageData(n, n); for (let i = 0; i < n * n; i++) { const a = r(), v = a > .985 ? 74 + r() * 60 : a > .8 ? 34 + r() * 16 : 19 + r() * 9; im.data[i * 4] = v * 1.02; im.data[i * 4 + 1] = v; im.data[i * 4 + 2] = v * .97; im.data[i * 4 + 3] = 255; } g.putImageData(im, 0, 0); });
  const paper = tile(160, (g, n) => { const im = g.createImageData(n, n); for (let i = 0; i < n * n; i++) { const a = r(), v = a > .994 ? 150 : 236 + r() * 12; im.data[i * 4] = v + 4; im.data[i * 4 + 1] = v - 6; im.data[i * 4 + 2] = v - 26; im.data[i * 4 + 3] = 255; } g.putImageData(im, 0, 0); });
  const spray = tile(256, (g, n) => { for (let i = 0; i < 2600; i++) { const a = r() * 6.283, d = (r() + r() + r()) / 3 * n * .62, s = r() ** 4 * 2.6 + .5; g.fillStyle = `rgba(255,255,255,${.35 + r() * .65})`; g.beginPath(); g.arc(n / 2 + Math.cos(a) * d, n / 2 + Math.sin(a) * d, s, 0, 7); g.fill(); } });
  return { grip, paper, spray };
}
