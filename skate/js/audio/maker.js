// Hands out sound-making work: to a second thread when the page may have one, otherwise a bit at a time here.
import { makeSound } from './sounds.js'; import { makeNote } from './instruments.js';
export function createMaker() {
  let worker = null, ids = 0, alive = false; const waiting = new Map(), queue = []; let busy = false;
  const local = job => { queue.push(job); if (!busy) turn(); };
  function turn() {
    const job = queue.shift(); if (!job) { busy = false; return; } busy = true;
    const go = () => { try { job.ok(job.kind === 'note' ? makeNote(job.name, job.arg) : makeSound(job.name, job.arg)); } catch (e) { job.no(e); } setTimeout(turn, 12); };
    if (typeof requestIdleCallback === 'function') requestIdleCallback(go, { timeout: 120 }); else setTimeout(go, 12);
  }
  const giveUp = () => { if (!worker) return; try { worker.terminate(); } catch {} worker = null; for (const j of waiting.values()) local(j); waiting.clear(); };
  try {
    worker = new Worker(new URL('./worker.js', import.meta.url), { type: 'module' });
    worker.onmessage = e => { alive = true; const j = waiting.get(e.data.id); waiting.delete(e.data.id); if (j) e.data.error ? j.no(new Error(e.data.error)) : j.ok(e.data.ch); };
    worker.onerror = giveUp; setTimeout(() => { if (!alive && waiting.size) giveUp(); }, 6000);
  } catch { worker = null; }
  return (kind, name, arg) => new Promise((ok, no) => { const job = { id: ++ids, kind, name, arg, ok, no }; if (worker) { waiting.set(job.id, job); worker.postMessage({ id: job.id, kind, name, arg }); } else local(job); });
}
