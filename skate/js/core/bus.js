// Messages between the parts of the game. See CONTRACT.md for every message.
export function createBus() {
  const heard = new Map();
  return {
    on(name, fn) { if (!heard.has(name)) heard.set(name, new Set()); heard.get(name).add(fn); return () => heard.get(name).delete(fn); },
    emit(name, data = {}) { for (const n of [name, '*']) for (const fn of heard.get(n) || []) { try { fn(data, name); } catch (e) { console.error('[bus]', name, e); } } },
  };
}
