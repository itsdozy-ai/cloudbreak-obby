// Writes the riding surface, edges and starts of every map as data that Roblox can read, and the lists of maps and boards: node tools/bake-data.mjs
import fs from 'node:fs'; import path from 'node:path'; import { buildPark } from '../../js/park/index.js'; import { buildMap, MAPS } from '../../js/park/maps.js'; import { DECKS } from '../../js/skater/decks.js'; import { createWorld } from '../../js/sim/index.js';
const OUT = path.resolve(import.meta.dirname, '../src/data'), SHARED = path.resolve(import.meta.dirname, '../src/shared');
const num = v => Number.isInteger(v) ? String(v) : String(+v.toFixed(5));
export const lua = v => v === null || v === undefined ? 'nil' : typeof v === 'number' ? num(v) : typeof v === 'string' ? JSON.stringify(v) : typeof v === 'boolean' ? String(v) : Array.isArray(v) || ArrayBuffer.isView(v) ? (v.length ? `{[0]=${[...v].map(lua).join(',')}}` : '{}') : `{${Object.entries(v).filter(([, x]) => typeof x !== 'function').map(([k, x]) => `[${JSON.stringify(k)}]=${lua(x)}`).join(',')}}`;
const list = (l, f) => `{\n${l.map(x => `\t{ ${Object.entries(f(x)).filter(([, v]) => v !== undefined && v !== null).map(([k, v]) => `${k} = ${Array.isArray(v) ? `{ ${v.map(q => JSON.stringify(q)).join(', ')} }` : JSON.stringify(v)}`).join(', ')} },`).join('\n')}\n}`;
const PART = 180000; // the longest text Roblox takes in one script
const PARK = { ClockTime: 16.1, GeographicLatitude: 34, Brightness: 2.6, ExposureCompensation: 0.1, Ambient: [71, 69, 77], OutdoorAmbient: [120, 120, 138], air: { Density: 0.27, Haze: 1.1, Glare: 0.25, Color: [204, 199, 199], Decay: [237, 194, 158] }, grade: { Contrast: 0.07, Saturation: 0.06, TintColor: [255, 250, 242] } };
const MAPS_ = [{ id: 'park', name: 'Dozy Park', about: 'The big one: bowls, a vert ramp, a mega ramp, stairs, rails and a street course.' }, ...MAPS];
fs.rmSync(OUT, { recursive: true, force: true });
for (const { id } of MAPS_) {
  const P = id === 'park' ? buildPark() : buildMap(id), S = P.solid, dir = path.join(OUT, id); fs.mkdirSync(dir, { recursive: true });
  let n = 0; const pack = (name, bytes) => { const t = Buffer.from(bytes.buffer, bytes.byteOffset, bytes.byteLength).toString('base64'); let k = 0; for (let i = 0; i < t.length; i += PART) { fs.writeFileSync(path.join(dir, `${name}${++k}.luau`), `return "${t.slice(i, i + PART)}"\n`); n++; } return { parts: k, bytes: bytes.byteLength }; };
  if (S.pos.length / 3 > 65535) throw new Error('too many points for 16 bit numbers');
  const info = { pos: pack('Pos', new Float32Array(S.pos)), nor: pack('Nor', Int16Array.from(S.nor, v => Math.round(v * 32767))), index: pack('Index', Uint16Array.from(S.index)), mat: pack('Mat', new Uint8Array(S.mat)), mats: S.mats, tree: (() => { const t = createWorld(S, []).tree(); return { nodes: t.first.length, used: t.order.length, order: pack('Order', Uint32Array.from(t.order)), box: pack('Box', new Float32Array(t.box)), first: pack('First', Uint32Array.from(t.first)), many: pack('Many', new Uint8Array(t.many)) }; })(), points: S.pos.length / 3, triangles: S.index.length / 3 };
  const start = Math.max(0, P.spawns.findIndex(s => /street east/i.test(s.name)));
  fs.writeFileSync(path.join(dir, 'Park.luau'), `return {solid=${lua(info)},\nedges=${lua(P.edges)},\nspawns=${lua(P.spawns)},\nzones=${lua(P.zones)},\nbounds=${lua(P.bounds)},\nstart=${start}${id === 'park' ? '' : `,id=${lua(id)}`}${P.low === undefined ? '' : `,low=${lua(P.low)}`},\nlook=${lua(P.look || PARK)},\nlights=${lua(P.lights || [])}}\n`);
  console.log(id, n, 'parts', fs.statSync(path.join(dir, 'Park.luau')).size, 'bytes in Park.luau');
}
fs.writeFileSync(path.join(SHARED, 'Maps.luau'), `-- Made by tools/bake-data.mjs: the places to skate.\nreturn ${list(MAPS_, m => ({ id: m.id, name: m.name, about: m.about }))}\n`);
fs.writeFileSync(path.join(SHARED, 'Decks.luau'), `-- Made by tools/bake-data.mjs from js/skater/decks.js: the boards, and how many points each one takes. No number: only for the owner of the game.\nreturn ${list(DECKS, d => ({ id: d.id, name: d.name, need: d.need, wheel: d.wheel, wheelLook: d.wheelLook, truck: d.truck, metal: d.metal, trail: d.trail, glow: d.glow, spark: d.spark }))}\n`);
