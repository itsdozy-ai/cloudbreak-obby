// Works out sounds on another thread, so that the picture never waits for them.
import { makeSound } from './sounds.js'; import { makeNote } from './instruments.js';
onmessage = e => { const { id, kind, name, arg } = e.data; try { const ch = kind === 'note' ? makeNote(name, arg) : makeSound(name, arg); postMessage({ id, ch }, [...new Set(ch.map(x => x.buffer))]); } catch (err) { postMessage({ id, error: String(err) }); } };
