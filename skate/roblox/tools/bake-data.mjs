// Writes the park's riding surface, edges and starts as data that Roblox can read: node tools/bake-data.mjs
import fs from 'node:fs'; import path from 'node:path'; import { buildPark } from '../../js/park/index.js'; import { createWorld } from '../../js/sim/index.js';
const OUT = path.resolve(import.meta.dirname, '../src/data'), P = buildPark(), S = P.solid;
const num = v => Number.isInteger(v) ? String(v) : String(+v.toFixed(5));
export const lua = v => v === null || v === undefined ? 'nil' : typeof v === 'number' ? num(v) : typeof v === 'string' ? JSON.stringify(v) : typeof v === 'boolean' ? String(v) : Array.isArray(v) || ArrayBuffer.isView(v) ? (v.length ? `{[0]=${[...v].map(lua).join(',')}}` : '{}') : `{${Object.entries(v).filter(([, x]) => typeof x !== 'function').map(([k, x]) => `[${JSON.stringify(k)}]=${lua(x)}`).join(',')}}`;
const PART = 180000; // the longest text Roblox takes in one script
let n = 0; const pack = (name, bytes) => { const t = Buffer.from(bytes.buffer, bytes.byteOffset, bytes.byteLength).toString('base64'); const l = []; for (let i = 0; i < t.length; i += PART) { const f = `${name}${l.length + 1}`; fs.writeFileSync(path.join(OUT, f + '.luau'), `return "${t.slice(i, i + PART)}"\n`); l.push(f); n++; } return { parts: l.length, bytes: bytes.byteLength }; };
if (S.pos.length / 3 > 65535) throw new Error('too many points for 16 bit numbers');
for (const f of fs.readdirSync(OUT)) fs.unlinkSync(path.join(OUT, f));
const info = { pos: pack('Pos', new Float32Array(S.pos)), nor: pack('Nor', Int16Array.from(S.nor, v => Math.round(v * 32767))), index: pack('Index', Uint16Array.from(S.index)), mat: pack('Mat', new Uint8Array(S.mat)), mats: S.mats, tree: (() => { const t = createWorld(S, []).tree(); return { nodes: t.first.length, used: t.order.length, order: pack('Order', Uint32Array.from(t.order)), box: pack('Box', new Float32Array(t.box)), first: pack('First', Uint32Array.from(t.first)), many: pack('Many', new Uint8Array(t.many)) }; })(), points: S.pos.length / 3, triangles: S.index.length / 3 };
fs.writeFileSync(path.join(OUT, 'Park.luau'), `return {solid=${lua(info)},\nedges=${lua(P.edges)},\nspawns=${lua(P.spawns)},\nzones=${lua(P.zones)},\nbounds=${lua(P.bounds)}}\n`);
console.log(n, 'parts', fs.statSync(path.join(OUT, 'Park.luau')).size, 'bytes in Park.luau');
