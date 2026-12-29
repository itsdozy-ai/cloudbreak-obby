// Frame sheets: node tools/anim-sheet.mjs out.png id[:view,view[:from-to]] ... [cols=10] [size=200] [side=-1] [stance=goofy] [zoom=2.1] [y=0.72]
// Each trick gets one row per view, showing evenly spaced moments of its pretend run.
import { Sheet, VIEW } from './anim-draw.mjs';
import { createAnimator } from '../js/anim/index.js';
import { stage } from '../js/anim/stage.js';
import { TRICKS } from '../js/rules/tricks.js';
import { SCENES } from './anim-scenes.mjs';
const args = process.argv.slice(2), out = args.shift(), opt = {}; const want = args.filter(a => { const m = a.match(/^(\w+)=(.*)$/); if (m) opt[m[1]] = m[2]; return !m; });
const cols = +(opt.cols || 10), rows = want.flatMap(w => { const [id, v = 'chest', span] = w.split(':'); return v.split(',').map(x => ({ id, v: x, span })); });
const sheet = new Sheet(cols, rows.length, +(opt.size || 200));
for (const r of rows) {
  const def = TRICKS.find(t => t.id === r.id), scene = SCENES[r.id]; if (!def && !scene) { console.log('no trick', r.id); continue; }
  const A = createAnimator(), run = scene ? scene(opt.stance || 'regular', A) : stage(def, { side: +opt.side || undefined, stance: opt.stance }), [a, b] = (r.span || `${run.dur * 0.18}-${run.dur * 0.93}`).split('-').map(Number), dt = 1 / 120;
  let k = 0;
  for (let t = 0; k < cols && t < run.dur + 1; t += dt) {
    const S = run.at(Math.min(t, run.dur - 1e-3)), p = A.update(S, dt);
    if (t >= a + (b - a) * k / Math.max(1, cols - 1) - dt / 2) {
      const at = [S.pos[0], S.pos[1] * 0.75 + (+opt.y || 0.72), S.pos[2]];
      const rail = run.rail && (d => d.cap([0, run.rail.y - 0.025, -1.6], [0, run.rail.y - 0.025, 1.6], 0.025, 0.025, [0.9, 0.85, 0.3])), lip = run.lip && (d => { d.cap([-1.2, -0.03, 0], [1.2, -0.03, 0], 0.03, 0.03, [0.9, 0.85, 0.3]); d.quad([-1.2, -0.03, 0], [1.2, -0.03, 0], [1.2, -0.03, 1], [-1.2, -0.03, 1], [0.7, 0.7, 0.68]); d.quad([-1.2, -0.03, 0], [1.2, -0.03, 0], [1.2, -1.2, -0.1], [-1.2, -1.2, -0.1], [0.6, 0.6, 0.62]); });
      sheet.frame(p, { ...VIEW[r.v], at, size: +(opt.zoom || 2.1), ground: run.lip ? null : 0 }, k ? t.toFixed(2) : r.id, rail || lip); k++;
    }
  }
}
sheet.save(out);
