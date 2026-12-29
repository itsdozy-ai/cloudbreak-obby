// Decides how sharp the picture may be so the game stays smooth. Pure numbers, no WebGL: it is told how
// long each frame took and answers with a step on a ladder. Changes are rare and small.

/** The ladder, worst first. scale: of the screen's own pixels. shadow: pixels across one shadow map. */
export const STEPS = [
  { scale: 0.45, shadow: 1024 }, { scale: 0.55, shadow: 1024 }, { scale: 0.65, shadow: 1024 }, { scale: 0.75, shadow: 1024 },
  { scale: 0.85, shadow: 1024 }, { scale: 0.92, shadow: 1536 }, { scale: 1, shadow: 1536 }, { scale: 1, shadow: 2048 },
];

export function createGovernor({ step, min = 0, max = STEPS.length - 1 }) {
  let list = [], since = 0, roof = max, roofT = 0, wait = 20, before = null, capped = 0, raised = false;
  const g = {
    step, frame: 16.7,
    /** ms since the last picture. Returns true when `step` changed. */
    tick(ms) {
      if (ms > 250 || ms <= 0) { list.length = 0; return false; } // the page was hidden, or loading
      since += ms / 1000; roofT -= ms / 1000; capped -= ms / 1000;
      g.frame += (ms - g.frame) * 0.05; list.push(ms);
      if (list.length < 50) return false;
      const s = list.slice().sort((a, b) => a - b), mid = s[25], slow = s.filter(v => v > 21).length / s.length;
      list.length = 0;
      if (since < 1.2) return false; // let the last change settle
      if ((mid > 18.5 || slow > 0.3) && capped <= 0) {
        // Phones saving power show 30 pictures a second whatever we do. If going far down did not help at all, go back up and leave it.
        if (before && (g.step <= min || before.step - g.step >= 5) && before.step > g.step && mid > before.mid * 0.95) { g.step = before.step; before = null; capped = 300; since = 0; return true; }
        if (g.step <= min) return false;
        if (raised) { roof = Math.max(min, g.step - 1); roofT = wait; wait = Math.min(600, wait * 2); } // that was one too many
        if (!before) before = { mid, step: g.step };
        g.step = Math.max(min, g.step - (mid > 27 ? 2 : 1)); raised = false; since = 0; return true;
      }
      if (mid <= 18.5) before = null;
      if (roofT <= 0) roof = max;
      if (mid < 17.6 && slow < 0.04 && g.step < roof && since > 8) { g.step++; since = 0; raised = true; return true; }
      if (since > 8) raised = false; // it has held
      return false;
    },
  };
  return g;
}
