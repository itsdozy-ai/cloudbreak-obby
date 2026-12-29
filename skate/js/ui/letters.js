// Our own alphabet, drawn for this game: heavy, narrow letters with cut corners, as if sliced out of grip tape.
// Every letter is an outline 100 high, made of straight cuts only: M L H V Z.
const A = {
  A: [60, 'M0 100L16 0H44L60 100H39L37 81H23L21 100ZM26 63H34L30 30Z'], B: [58, 'M0 0H40L55 13V38L48 49L58 61V86L43 100H0ZM21 19H34V40H21ZM21 58H36V81H21Z'],
  C: [56, 'M14 0H42L56 14V37H35V19H21V81H35V63H56V86L42 100H14L0 86V14Z'], D: [58, 'M0 0H42L58 16V84L42 100H0ZM21 19H37V81H21Z'],
  E: [48, 'M0 0H48V19H21V40H43V58H21V81H48V100H0Z'], F: [46, 'M0 0H46V19H21V42H42V60H21V100H0Z'],
  G: [58, 'M14 0H43L57 14V33H36V19H21V81H37V63H28V46H58V100H43L40 92L33 100H14L0 86V14Z'], H: [58, 'M0 0H21V39H37V0H58V100H37V58H21V100H0Z'],
  I: [21, 'M0 0H21V100H0Z'], J: [52, 'M31 0H52V86L38 100H14L0 86V62H20V81H31Z'], K: [60, 'M0 0H21V36L36 0H59L39 47L60 100H37L25 66L21 74V100H0Z'],
  L: [46, 'M0 0H21V81H46V100H0Z'], M: [76, 'M0 0H24L38 48L52 0H76V100H56V44L44 84H32L20 44V100H0Z'], N: [60, 'M0 0H22L40 50V0H60V100H39L20 48V100H0Z'],
  O: [58, 'M14 0H44L58 14V86L44 100H14L0 86V14ZM21 19H37V81H21Z'], P: [56, 'M0 0H42L56 14V48L42 62H21V100H0ZM21 19H35V43H21Z'],
  Q: [60, 'M14 0H44L58 14V84L64 96L52 107L44 100H14L0 86V14ZM21 19H37V81H21Z'], R: [58, 'M0 0H42L56 14V46L47 56L58 100H36L28 62H21V100H0ZM21 19H35V43H21Z'],
  S: [54, 'M14 0H41L54 13V33H34V18H20V34L54 62V87L41 100H13L0 87V65H20V82H34V70L0 42V13Z'], T: [52, 'M0 0H52V19H37V100H15V19H0Z'],
  U: [58, 'M0 0H21V81H37V0H58V86L44 100H14L0 86Z'], V: [60, 'M0 0H22L30 66L38 0H60L44 100H16Z'], W: [86, 'M0 0H21L27 62L35 6H51L59 62L65 0H86L72 100H50L43 48L36 100H14Z'],
  X: [60, 'M0 0H23L30 28L37 0H60L43 49L60 100H37L30 71L23 100H0L17 49Z'], Y: [58, 'M0 0H22L29 36L36 0H58L40 60V100H18V60Z'], Z: [52, 'M0 0H52V20L24 81H52V100H0V80L28 19H0Z'],
  0: [56, 'M14 0H42L56 14V86L42 100H14L0 86V14ZM20 19H36V81H20Z'], 1: [38, 'M10 0H34V100H13V24H0V12Z'], 2: [54, 'M14 0H40L54 14V42L24 81H54V100H0V78L33 38V19H20V36H0V14Z'],
  3: [54, 'M13 0H41L54 13V38L46 49L54 60V87L41 100H13L0 87V66H20V82H33V59H17V41H33V18H20V34H0V13Z'], 4: [58, 'M22 0H46V60H58V78H46V100H26V78H0V62ZM26 60V32L17 60Z'],
  5: [54, 'M2 0H51V19H21V36H41L54 49V86L40 100H14L0 86V66H20V82H33V54H1Z'], 6: [54, 'M14 0H41L54 13V31H34V18H20V38H41L54 51V87L41 100H13L0 87V14ZM20 55H34V82H20Z'],
  7: [50, 'M0 0H50V20L30 100H8L28 19H0Z'], 8: [54, 'M13 0H41L54 13V38L46 49L54 60V87L41 100H13L0 87V60L8 49L0 38V13ZM20 18H34V40H20ZM20 58H34V82H20Z'],
  9: [54, 'M13 0H41L54 13V86L40 100H13L0 87V69H20V82H34V62H13L0 49V13ZM20 18H34V45H20Z'],
  '-': [30, 'M0 42H30V59H0Z'], '.': [20, 'M0 79H20V100H0Z'], ',': [20, 'M0 79H20V100L10 114H0L6 100H0Z'], '!': [21, 'M0 0H21L18 66H3ZM0 79H21V100H0Z'],
  '?': [52, 'M13 0H39L52 13V44L36 60V68H16V50L32 38V18H20V34H0V13ZM16 79H36V100H16Z'], "'": [16, 'M0 0H16L12 34H4Z'], '+': [40, 'M12 30H28V42H40V58H28V70H12V58H0V42H12Z'],
  '/': [44, 'M28 0H44L16 100H0Z'], ':': [20, 'M0 24H20V44H0ZM0 74H20V94H0Z'], '&': [62, 'M16 0H38L50 12V32L38 45L44 55L48 46H62L55 72L62 100H40L38 92L30 100H12L0 88V62L12 48L4 34V12ZM22 17H32V30L26 35L22 28ZM20 62L31 80L28 83H20Z'],
  '(': [30, 'M12 0H30L21 20V80L30 100H12L0 78V22Z'], ')': [30, 'M0 0H18L30 22V78L18 100H0L9 80V20Z'], '%': [70, 'M50 0H64L20 100H6ZM0 6H26V46H0ZM10 16H16V36H10ZM44 54H70V94H44ZM54 64H60V84H54Z'],
};
const cache = new Map();
const plain = t => String(t).normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/[\u2018\u2019]/g, "'").replace(/[\u2013\u2014]/g, '-').toUpperCase();
/** A small steady wobble, so that repeated letters are not twins. */
const jig = (i, k) => { const x = Math.sin(i * 127.1 + k * 311.7) * 43758.5453; return x - Math.floor(x) - .5; };

/** One outline for a whole word: {d, w}. hop: letters sit unevenly, rough: corners a little off, as cut by hand. */
export function outline(text, { gap = 7, lean = .16, hop = 0, rough = 0 } = {}) {
  text = plain(text); let x = 0, d = ''; [...text].forEach((c, i) => {
    if (c === ' ') { x += 26; return; } const g = A[c] || A['-'], dy = hop * jig(i, 1), tw = hop * jig(i, 2) * .004; let px = 0, py = 0, n = 0;
    d += g[1].replace(/([MLHVZ])([-\d. ]*)/g, (_, k, v) => { if (k === 'Z') return 'Z'; const a = v.trim().split(' ').map(Number); if (k === 'H') px = a[0]; else if (k === 'V') py = a[0]; else [px, py] = a; n++; const jx = px + rough * jig(i * 31 + n, 3), jy = py + rough * jig(i * 31 + n, 4); return `${k === 'M' ? 'M' : 'L'}${+(x + jx - jy * tw + (100 - jy) * lean).toFixed(1)} ${+(jy + dy + jx * tw).toFixed(1)}`; });
    x += g[0] + gap;
  });
  return { d, w: Math.max(1, x - gap + 100 * lean) };
}
/** The word as a picture that keeps its shape on every phone. `edge`: width of a cut-out border behind it.
 *  Coloured by CSS: the letters by `color`, the border by --edge, a hard shadow by --drop. */
export function word(text, { cls = '', edge = 0, drop = 0, hidden = false, ...o } = {}) {
  const key = text + '|' + cls + edge + drop + hidden + JSON.stringify(o); let s = cache.get(key); if (s) return s;
  const { d, w } = outline(text, o), m = edge + 1, H = 100 + (o.hop || 0);
  s = `<svg class="word ${cls}" viewBox="${-m} ${-m - (o.hop || 0) / 2} ${(w + 2 * m + drop).toFixed(0)} ${H + 2 * m + drop}" style="aspect-ratio:${((w + 2 * m + drop) / (H + 2 * m + drop)).toFixed(3)}" ${hidden ? 'aria-hidden="true"' : `role="img" aria-label="${String(text).replace(/"/g, '&quot;')}"`}>`
    + (drop ? `<path class="wd" d="${d}" transform="translate(${drop} ${drop})"${edge ? ` stroke-width="${edge * 2}"` : ''}/>` : '') + (edge ? `<path class="we" d="${d}" stroke-width="${edge * 2}"/>` : '') + `<path class="wf" fill-rule="evenodd" d="${d}"/></svg>`;
  if (cache.size > 600) cache.clear(); cache.set(key, s); return s;
}
/** Ten digits as shapes to be reused by the score, which then changes without any text layout. */
export const digits = () => `<svg class="defs" aria-hidden="true" width="0" height="0">${'0123456789'.split('').map(c => `<symbol id="dg${c}" viewBox="-2 -2 76 104"><path fill-rule="evenodd" d="${outline(c, { gap: 0 }).d}"/></symbol>`).join('')}</svg>`;
