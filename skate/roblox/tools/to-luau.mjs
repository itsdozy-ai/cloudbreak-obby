// Turns the game's own JavaScript (physics, animation, trick rules) into Luau for Roblox.
//   node tools/to-luau.mjs      (needs `acorn` to read JavaScript; set NODE_PATH or ACORN to its folder)
// Arrays keep counting from 0: {[0]=a, b, c}. What JavaScript has and Luau has not lives in src/logic/js.luau.
import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module';
const acorn = createRequire(process.env.ACORN || import.meta.url)('acorn');
const HERE = path.resolve(import.meta.dirname, '..'), JS = path.resolve(HERE, '../js'), OUT = path.join(HERE, 'src/logic');
const FILES = ['core', 'sim', 'anim', 'rules', 'play'].flatMap(d => fs.readdirSync(path.join(JS, d)).filter(f => f.endsWith('.js')).map(f => d + '/' + f));
// Places where + puts text together although the code alone does not show it (seen while the tests ran).
const JOINS = new Set(fs.existsSync(path.join(HERE, 'tools/joins.json')) ? JSON.parse(fs.readFileSync(path.join(HERE, 'tools/joins.json'))) : []);
// Files that import each other cannot do so in Luau: they meet in the table that links.luau keeps for them.
const DEPS = Object.fromEntries(FILES.map(f => [f, [...fs.readFileSync(path.join(JS, f), 'utf8').matchAll(/^(?:import|export)\b[^;'"]*?from\s*['"]([^'"]+)['"]/gm)].map(m => path.posix.normalize(path.posix.join(path.posix.dirname(f), m[1])))]));
const reach = f => { const s = new Set(), go = g => { for (const d of DEPS[g]) if (!s.has(d)) { s.add(d); go(d); } }; go(f); return s; }, REACH = Object.fromEntries(FILES.map(f => [f, reach(f)]));
const ringOf = f => FILES.filter(g => REACH[f].has(g) && REACH[g].has(f)), ORDER = []; { const seen = new Set(), go = f => { if (seen.has(f)) return; seen.add(f); DEPS[f].forEach(go); ORDER.push(f); }; ['sim/index.js', 'anim/index.js', 'rules/index.js', ...FILES].forEach(go); }
const RESERVED = new Set('and break do else elseif end false for function if in local nil not or repeat return then true until while continue type export self math string table bit32 script game workspace tostring tonumber pairs ipairs next select unpack error pcall require assert print warn J task os buffer'.split(' '));
const name = n => n === 'undefined' ? 'nil' : n === 'NaN' ? '(0/0)' : n === 'Infinity' ? 'math.huge' : RESERVED.has(n) ? n + '_' : n.replace(/\$/g, '_S');
const isId = k => /^[A-Za-z_]\w*$/.test(k) && !['and', 'break', 'do', 'else', 'elseif', 'end', 'false', 'for', 'function', 'if', 'in', 'local', 'nil', 'not', 'or', 'repeat', 'return', 'then', 'true', 'until', 'while'].includes(k);
const str = s => '"' + s.replace(/[\\"\n\r\0]/g, c => ({ '\\': '\\\\', '"': '\\"', '\n': '\\n', '\r': '\\r', '\0': '\\0' })[c]) + '"';
const MATH = { abs: 'math.abs', sin: 'math.sin', cos: 'math.cos', sqrt: 'math.sqrt', atan2: 'math.atan2', exp: 'math.exp', floor: 'math.floor', ceil: 'math.ceil', tan: 'math.tan', pow: 'math.pow', max: 'math.max', min: 'math.min', sign: 'math.sign', log: 'math.log', random: 'math.random' };
const BUILTIN = new Set('map filter push slice set fill test includes get forEach replace some find flat has join startsWith indexOf splice reduce toLowerCase toUpperCase endsWith reverse charAt pop flatMap shift trim delete findIndex values keys entries sort toFixed exec split unshift every add clear subarray padStart match concat at'.split(' '));
const LISTS = new Set('Float32Array Float64Array Int32Array Uint8Array Uint32Array Uint16Array Int16Array Int8Array Array'.split(' '));
const BOOL = new Set(['===', '!==', '==', '!=', '<', '>', '<=', '>=', 'in', 'instanceof']);

const names_ = p => !p ? [] : p.type === 'Identifier' ? [p.name] : p.type === 'ArrayPattern' ? p.elements.flatMap(names_) : p.type === 'ObjectPattern' ? p.properties.flatMap(q => names_(q.value || q.argument)) : names_(p.left || p.argument);
const fnType = n => n.type === 'ArrowFunctionExpression' || n.type === 'FunctionExpression' || n.type === 'FunctionDeclaration', inner = s => s.type === 'ExportNamedDeclaration' ? s.declaration : s;
/** Everything directly inside a piece of code. */
const kids = n => { const l = []; for (const k in n) { const v = n[k]; if (Array.isArray(v)) { for (const x of v) if (x && x.type) l.push(x); } else if (v && v.type) l.push(v); } return l; };
/** Finds out for every name which declaration it means. A binding: {name, kind, init, writes, refs: [{id, up}]}. Returns {of: name in the code -> binding, own: declaration -> its bindings, top}. */
function scopes(ast) {
  const of = new Map(), own = new Map(), top = new Map(), over = new Map();
  const add = (sc, id, kind, decl, init = null) => { const b = { name: id.name, kind, decl, init, writes: 0, refs: [] }; sc.set(id.name, b); of.set(id, b); if (!own.has(decl)) own.set(decl, []); own.get(decl).push(b); return b; };
  const ids = p => !p ? [] : p.type === 'Identifier' ? [p] : p.type === 'ArrayPattern' ? p.elements.flatMap(ids) : p.type === 'ObjectPattern' ? p.properties.flatMap(q => ids(q.value || q.argument)) : ids(p.left || p.argument);
  const declare = (sc, list) => { for (const s0 of list) { const s = inner(s0); if (!s) continue; if (s.type === 'VariableDeclaration') for (const d of s.declarations) for (const id of ids(d.id)) add(sc, id, s.kind, d, d.id === id ? d.init : null); else if (s.type === 'FunctionDeclaration') add(sc, s.id, 'function', s, s); else if (s.type === 'ClassDeclaration') add(sc, s.id, 'class', s); else if (s.type === 'ImportDeclaration') for (const q of s.specifiers) { const b = add(sc, q.local, 'import', q); b.from = s.source.value; b.want = q.type === 'ImportNamespaceSpecifier' ? '*' : q.imported ? q.imported.name : 'default'; } } };
  const find = (chain, n) => { for (let i = chain.length - 1; i >= 0; i--) if (chain[i].has(n)) return chain[i].get(n); return null; };
  const ref = (id, up, chain, write) => { const b = find(chain, id.name); if (b) { of.set(id, b); b.refs.push({ id, up }); if (write) b.writes++; } };
  const pattern = (p, up, chain, write) => { if (!p) return; if (p.type === 'Identifier') { if (write) ref(p, up, chain, true); return; } if (p.type === 'ArrayPattern') p.elements.forEach(e => pattern(e, p, chain, write)); else if (p.type === 'ObjectPattern') p.properties.forEach(q => { if (q.computed) go(q.key, q, chain); pattern(q.value || q.argument, p, chain, write); }); else if (p.type === 'AssignmentPattern') { pattern(p.left, p, chain, write); go(p.right, p, chain); } else if (p.type === 'RestElement') pattern(p.argument, p, chain, write); else go(p, up, chain); };
  const list = (l, up, chain) => l.forEach(s => go(s, up, chain));
  const go = (n, up, chain) => {
    if (!n) return; over.set(n, up);
    if (n.type === 'Identifier') return ref(n, up, chain, false);
    if (fnType(n)) { const sc = new Map(); for (const p of n.params) for (const id of ids(p)) add(sc, id, 'param', n); const c = [...chain, sc]; n.params.forEach(p => pattern(p, n, c, false)); over.set(n.body, n); if (n.body.type === 'BlockStatement') { declare(sc, n.body.body); list(n.body.body, n.body, c); } else go(n.body, n, c); return; }
    switch (n.type) {
      case 'MemberExpression': go(n.object, n, chain); if (n.computed) go(n.property, n, chain); return;
      case 'Property': case 'MethodDefinition': case 'PropertyDefinition': if (n.computed) go(n.key, n, chain); go(n.value, n, chain); return;
      case 'BlockStatement': { const sc = new Map(); declare(sc, n.body); return list(n.body, n, [...chain, sc]); }
      case 'SwitchStatement': { go(n.discriminant, n, chain); const sc = new Map(); for (const c of n.cases) declare(sc, c.consequent); const c2 = [...chain, sc]; for (const c of n.cases) { go(c.test, c, c2); list(c.consequent, c, c2); } return; }
      case 'ForStatement': case 'ForOfStatement': case 'ForInStatement': { const sc = new Map(), first = n.type === 'ForStatement' ? n.init : n.left; if (first && first.type === 'VariableDeclaration') declare(sc, [first]); const c = [...chain, sc]; if (first) go(first, n, c); if (n.type === 'ForStatement') { go(n.test, n, c); go(n.update, n, c); } else go(n.right, n, chain); return go(n.body, n, c); }
      case 'CatchClause': { const sc = new Map(); for (const id of ids(n.param)) add(sc, id, 'let', n); return go(n.body, n, [...chain, sc]); }
      case 'VariableDeclarator': pattern(n.id, n, chain, false); return go(n.init, n, chain);
      case 'AssignmentExpression': if (n.left.type === 'Identifier') ref(n.left, n, chain, true); else if (n.left.type === 'MemberExpression') go(n.left, n, chain); else pattern(n.left, n, chain, true); return go(n.right, n, chain);
      case 'UpdateExpression': if (n.argument.type === 'Identifier') ref(n.argument, n, chain, true); else go(n.argument, n, chain); return;
      case 'ClassDeclaration': return go(n.body, n, chain); case 'ClassBody': return list(n.body, n, chain);
      case 'ImportDeclaration': return; case 'ExportNamedDeclaration': if (n.declaration) return go(n.declaration, n, chain); if (!n.source) for (const q of n.specifiers) ref(q.local, q, chain, false); return;
      default: for (const k of kids(n)) go(k, n, chain);
    }
  };
  declare(top, ast.body); list(ast.body, ast, [top]); return { of, own, top, over };
}
// What each file holds, read once. Functions of core/math.js are copied into the files that use them: there Luau can melt them into the code around.
const READ = {}, MATHS = {};
const read = f => {
  if (READ[f]) return READ[f]; let src = fs.readFileSync(path.join(JS, f), 'utf8');
  // Real skaters' names stay out of the Roblox game: their pages, their goals, and who made up which trick.
  if (f === 'rules/skaters.js') src = 'export const NOTE = "", SKATERS = [], HAWK = null;';
  if (f === 'rules/challenges.js') src = src.replace(/^const L = \(id, who[^\n]*\n/m, '').replace(/^\/\/ Tributes[^\n]*\n/m, '').replace(/^L\('[^\n]*\n/gm, '');
  if (f === 'rules/tricks.js') src = src.replace(/"(by|year|source|note|about|first)":("(?:[^"\\]|\\.)*"|\d+|null),?/g, '').replace(/,}/g, '}');
  const ast = acorn.parse(src, { ecmaVersion: 2023, sourceType: 'module' }); return READ[f] = { src, ast, ...scopes(ast) };
};
const join = (f, from) => path.posix.normalize(path.posix.join(path.posix.dirname(f), from));
/** What an exported name of a file stands for: {math: 'v3' | 'clamp' ...} or {num: 1.5}, or nothing worth knowing. */
function origin(f, want, deep = 0) {
  if (deep > 6 || !f.startsWith('core/') && !FILES.includes(f)) return null; const R = read(f);
  for (const n of R.ast.body) if (n.type === 'ExportNamedDeclaration' && !n.declaration) for (const q of n.specifiers) if (q.exported.name === want) { if (n.source) return origin(join(f, n.source.value), q.local.name, deep + 1); const b = R.top.get(q.local.name); return b ? meaning(f, b, deep + 1) : null; }
  const b = R.top.get(want); return b ? meaning(f, b, deep + 1) : null;
}
function meaning(f, b, deep = 0) {
  if (b.writes) return null; if (b.kind === 'import') return b.want === '*' ? null : origin(join(f, b.from), b.want, deep);
  if (f === 'core/math.js' && (b.name === 'v3' || b.name === 'quat' || MATHS[b.name])) return { math: b.name };
  if (b.kind !== 'const') return null; const R = read(f), of = n => { const q = n && n.type === 'Identifier' && R.of.get(n); return q && q !== b ? meaning(f, q, deep + 1) : null; }, part = (g, k) => g && (g.math === 'v3' || g.math === 'quat') && MATHS[g.math + '.' + k] ? { math: g.math + '.' + k } : null;
  if (!b.init) { const d = b.decl; if (d.type !== 'VariableDeclarator' || d.id.type !== 'ObjectPattern') return null; const q = d.id.properties.find(q => q.value && q.value.name === b.name && !q.computed); return q ? part(of(d.init), q.key.name) : null; } // const { add } = v3
  if (b.init.type === 'Identifier') { const m = of(b.init); if (m) return m; }
  if (b.init.type === 'MemberExpression' && !b.init.computed) { const m = part(of(b.init.object), b.init.property.name); if (m) return m; }
  const v = sum(f, b.init, deep); return v !== null ? { num: v } : null;
}
/** The number a piece of code always gives, or null. */
function sum(f, n, deep = 0) {
  if (deep > 8) return null; if (n.type === 'Literal') return typeof n.value === 'number' ? n.value : null;
  if (n.type === 'UnaryExpression' && n.operator === '-') { const v = sum(f, n.argument, deep + 1); return v === null ? null : -v; }
  if (n.type === 'BinaryExpression') { const a = sum(f, n.left, deep + 1), b = sum(f, n.right, deep + 1); if (a === null || b === null) return null; return n.operator === '+' ? a + b : n.operator === '-' ? a - b : n.operator === '*' ? a * b : n.operator === '/' ? a / b : null; }
  if (n.type === 'MemberExpression' && !n.computed && n.object.name === 'Math' && n.property.name === 'PI') return Math.PI;
  if (n.type === 'Identifier') { const b = read(f).of.get(n), m = b && !b.writes && (b.kind === 'const' || b.kind === 'import') ? meaning(f, b, deep + 1) : null; return m && m.num !== undefined ? m.num : null; }
  return null;
}
const number = v => v < 0 || Object.is(v, -0) ? `(${v})` : String(v);
{ // the sums themselves: fresh: gives a new list each time; keeps: hands on or stores one of its lists
  const R = read('core/math.js'), put = (key, fn) => { if (fnType(fn) && !['rng'].includes(key) && fn.params.every(p => p.type === 'Identifier' || p.type === 'AssignmentPattern' && p.right.type === 'Literal')) MATHS[key] = { key, fn }; };
  for (const [k, b] of R.top) if (b.init && fnType(b.init)) put(k, b.init);
  for (const g of ['v3', 'quat']) for (const p of R.top.get(g).init.properties) put(g + '.' + p.key.name, p.value);
  const gives = n => { const l = [], go = q => { if (fnType(q)) return; if (q.type === 'ReturnStatement') l.push(q.argument); else kids(q).forEach(go); }; if (n.body.type === 'BlockStatement') kids(n.body).forEach(go); else l.push(n.body); return l; };
  const keyOf = c => c.type === 'MemberExpression' && !c.computed && ['v3', 'quat'].includes(c.object.name) ? c.object.name + '.' + c.property.name : c.name;
  const made = n => n && (n.type === 'ArrayExpression' ? n.elements.every(e => e && e.type !== 'SpreadElement') && n.elements.length : n.type === 'ConditionalExpression' ? made(n.consequent) && made(n.alternate) : n.type === 'CallExpression' && MATHS[keyOf(n.callee)] ? fresh(MATHS[keyOf(n.callee)]) : false);
  const fresh = m => { if (m.fresh === undefined) { m.fresh = false; const l = gives(m.fn); m.fresh = l.length > 0 && l.reduce((a, e) => a && made(e), true); } return m.fresh; };
  for (const m of Object.values(MATHS)) fresh(m);
  for (const m of Object.values(MATHS)) m.keeps = !!m.fn.params.some(p => R.of.get(p.left || p).refs.some(({ id, up }) => up.type === 'ReturnStatement' || up === m.fn || up.type === 'ConditionalExpression' && up.test !== id || up.type === 'ArrayExpression' || up.type === 'AssignmentExpression' && up.right === id || up.type === 'VariableDeclarator' && up.id.type === 'Identifier'));
}
// Little helpers that are written into a file when it uses them.
const HELP = {
  T: 'local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end',
  either: 'local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end', nn: 'local function J_nn(a, b) if a ~= nil then return a end return b end',
  under: 'local function J_under(v) return math.ceil(v) - 1 end', hypot2: 'local function J_hypot2(a, b) return math.sqrt(a * a + b * b) end', hypot3: 'local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end', hypot4: 'local function J_hypot4(a, b, c, d) return math.sqrt(a * a + b * b + c * c + d * d) end',
  len: 'local function J_len(t) if type(t) == "string" then return #t end local n = t.n; if type(n) == "number" then return n end return if t[0] ~= nil then #t + 1 else #t end',
  copy: 'local function J_copy(t) if type(t) == "table" and t[0] ~= nil and t.n == nil and not t.isMap then return table.clone(t) end return J.join(J.list(t)) end',
  each: 'local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end\nlocal function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end',
  set1: 'local function J_set1(o, a) o[0] = a; return o end', set2: 'local function J_set2(o, a, b) o[0], o[1] = a, b; return o end', set3: 'local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end', set4: 'local function J_set4(o, a, b, c, d) o[0], o[1], o[2], o[3] = a, b, c, d; return o end',
};
const GETTERS = new Set(FILES.flatMap(f => [...fs.readFileSync(path.join(JS, f), 'utf8').matchAll(/(?<![\w.])get ([A-Za-z_]\w*)\(\)|defineProperty\(\w+, '(\w+)'/g)].map(m => m[1] || m[2])));
class Maker {
  constructor(file) { this.file = file; this.tmp = 0; this.strs = [new Map()]; this.exported = []; this.live = new Map(); this.kit = new Map(); this.owner = this; this.pre = '_s'; this.reg = 0; this.regs = 0; this.fixed = new Map(); this.names = read(file); this.src = this.names.src; this.known = new Map(); }
  /** A helper from HELP, written into this file. */
  help(k) { const w = this.owner; if (!w.kit.has('J_' + k)) w.kit.set('J_' + k, HELP[k]); return 'J_' + k; }
  // ---------------------------------------------------------------- the sums of core/math.js
  means(b) { if (!this.known.has(b)) this.known.set(b, meaning(this.file, b)); return this.known.get(b); }
  /** The number a name always stands for, when it comes from another file. */
  numOf(n) { const b = this.names.of.get(n); if (!b || !(b.kind === 'import' || this.owner !== this && this.names.top.get(b.name) === b)) return null; const m = this.means(b); return m && m.num !== undefined ? m.num : null; }
  /** Which sum a call means, or null. */
  sumOf(c) {
    if (this.file === 'core/math.js' && this.owner === this) return null;
    if (c.type === 'Identifier') { const b = this.names.of.get(c), m = b && this.means(b); return m && m.math && MATHS[m.math] || null; }
    if (c.type !== 'MemberExpression' || c.computed || c.optional || c.object.type !== 'Identifier') return null;
    const b = this.names.of.get(c.object), m = b && this.means(b); return m && (m.math === 'v3' || m.math === 'quat') && MATHS[m.math + '.' + c.property.name] || null;
  }
  /** Writes a sum into this file. into: the one that fills a list it is given instead of making one. */
  copyOf(m, into) {
    const w = this.owner, id = (m.key.includes('.') ? m.key.replace('.', '_') : '_' + m.key) + (into ? 'To' : ''); if (w.kit.has(id)) return id;
    const k = new Maker('core/math.js'); k.owner = w; k.pre = `_${id}`; k.into = into; k.regs = 0; const text = k.fn(m.fn); // the sums it uses come first
    w.kit.set(id, [...k.lists(), `local function ${id}(${into ? 'o' + (m.fn.params.length ? ', ' : '') : ''}${text.slice('function('.length)}`].join('\n')); return id;
  }
  lists() { const l = []; for (let i = 1; i <= this.regs; i++) l.push(`local ${this.pre}${i} = {[0] = 0, 0, 0, 0}`); return l; }
  slot() { const r = ++this.reg; if (r > this.regs) this.regs = r; return this.pre + r; }
  /** No code of our own runs inside this: a list lent to it cannot be written over meanwhile. */
  quiet(n) {
    if (!n) return true; if (n.type === 'CallExpression') { const c = n.callee; return !n.optional && (c.type === 'MemberExpression' && c.object.name === 'Math' || !!this.sumOf(c)) && n.arguments.every(q => q.type !== 'SpreadElement' && this.quiet(q)); }
    if (n.type === 'MemberExpression') return !(n.computed ? false : GETTERS.has(n.property.name)) && this.quiet(n.object) && (!n.computed || this.quiet(n.property));
    return ['Literal', 'Identifier', 'ThisExpression', 'TemplateLiteral', 'BinaryExpression', 'LogicalExpression', 'UnaryExpression', 'ConditionalExpression', 'ArrayExpression', 'ChainExpression'].includes(n.type) && n.operator !== 'delete' && kids(n).every(q => this.quiet(q));
  }
  /** A new small list that nobody else has hold of: may be written into a lent one. */
  makes(n) {
    if (n.type === 'ArrayExpression') return n.elements.length > 0 && n.elements.length < 5 && n.elements.every(e => e && e.type !== 'SpreadElement');
    if (n.type === 'ConditionalExpression') return this.makes(n.consequent) && this.makes(n.alternate);
    if (n.type !== 'CallExpression' || n.optional) return false; const m = this.sumOf(n.callee); return !!m && !!m.fresh && !n.arguments.some(q => q.type === 'SpreadElement');
  }
  fixedList(n) { // [0, 1, 0]: made once
    const v = n.elements.map(e => sum(this.file, e)); if (v.includes(null)) return null;
    const w = this.owner, text = `{[0] = ${v.map(number).join(', ')}}`; if (!w.fixed.has(text)) { if (w.fixed.size > 45) return null; w.fixed.set(text, `_k${w.fixed.size + 1}`); w.kit.set('_k' + w.fixed.size, `local _k${w.fixed.size} = ${text}`); } return w.fixed.get(text);
  }
  fill(n, r) {
    if (n.type === 'ConditionalExpression') return `(if ${this.cond(n.test)} then ${this.fill(n.consequent, r)} else ${this.fill(n.alternate, r)})`;
    if (n.type === 'CallExpression') return this.sum(n, r);
    const last = n.elements[n.elements.length - 1], v = n.elements.map(e => this.x(e)); if (/^(Call|Conditional)/.test(last.type)) v[v.length - 1] = `(${v[v.length - 1]})`; return `${this.help('set' + v.length)}(${r}, ${v.join(', ')})`;
  }
  /** A list that is only looked at by what it is handed to. later: what is worked out before it is looked at. */
  lent(n, later = []) {
    if (n.type === 'ArrayExpression' && this.makes(n)) { const k = this.fixedList(n); if (k) return k; }
    if (!this.makes(n) || !later.every(q => this.quiet(q))) return this.x(n); return this.fill(n, this.slot());
  }
  /** A call of a sum. into: the list it fills, if any. */
  sum(n, into) {
    const m = this.sumOf(n.callee), id = this.copyOf(m, !!into), a = n.arguments, at = this.reg; if (a.some(q => q.type === 'SpreadElement')) return `${id}(${this.args(a)})`;
    const l = a.map((q, i) => m.keeps ? this.x(q) : this.lent(q, a.slice(i + 1))); this.reg = at; return `${id}(${[...(into ? [into] : []), ...l].join(', ')})`;
  }
  /** return, inside a sum that fills the list o. */
  give(n) {
    if (n.type === 'ConditionalExpression') return `if ${this.cond(n.test)} then ${this.give(n.consequent)} else ${this.give(n.alternate)} end`;
    if (n.type === 'CallExpression') return `return ${this.sum(n, 'o')}`; if (n.type !== 'ArrayExpression') this.bad(n);
    return `${n.elements.map((_, i) => `o[${i}]`).join(', ')} = ${n.elements.map(e => this.x(e)).join(', ')}; return o`;
  }
  t() { return '_t' + ++this.tmp; }
  bad(n, why) { throw new Error(`${this.file}: ${why || n.type} at ${this.src.slice(n.start, n.start + 90)}`); }
  // ---------------------------------------------------------------- what kind of value
  kind(n) {
    switch (n.type) {
      case 'Literal': return n.regex ? 'obj' : typeof n.value === 'string' ? 'str' : typeof n.value === 'boolean' ? 'bool' : typeof n.value === 'number' ? 'num' : 'nil';
      case 'TemplateLiteral': return 'str';
      case 'ArrayExpression': case 'ObjectExpression': case 'ArrowFunctionExpression': case 'FunctionExpression': case 'NewExpression': return 'obj';
      case 'UnaryExpression': return n.operator === '!' ? 'bool' : n.operator === 'typeof' ? 'str' : 'num';
      case 'BinaryExpression': if (BOOL.has(n.operator)) return 'bool'; if (n.operator !== '+') return 'num'; { const a = this.kind(n.left), b = this.kind(n.right); return a === 'str' || b === 'str' || JOINS.has(this.file + ': ' + this.src.slice(n.start, n.end)) ? 'str' : a === 'num' && b === 'num' ? 'num' : '?'; }
      case 'LogicalExpression': { const a = this.kind(n.left), b = this.kind(n.right); return a === b ? a : '?'; }
      case 'ConditionalExpression': { const a = this.kind(n.consequent), b = this.kind(n.alternate); return a === b ? a : (a === 'str' || b === 'str') ? 'str?' : '?'; }
      case 'CallExpression': { const c = n.callee; if (c.type === 'MemberExpression' && !c.computed) { if (c.object.name === 'Math') return 'num'; const p = c.property.name; if (/^(includes|some|every|has|test|startsWith|endsWith)$/.test(p)) return 'bool'; if (/^(join|toLowerCase|toUpperCase|charAt|replace|trim|toFixed)$/.test(p)) return 'str'; } if (c.name === 'String') return 'str'; if (c.name === 'Number') return 'num'; return '?'; }
      case 'Identifier': { const b = this.names.of.get(n); if (!b || b.kind !== 'const' || b.writes || !b.init || b.asked) return '?'; b.asked = true; const k = this.kind(b.init); b.asked = false; return ['num', 'bool', 'obj', 'str'].includes(k) ? k : '?'; }
      default: return '?';
    }
  }
  pure(n) { return n.type === 'Identifier' || n.type === 'Literal' || n.type === 'ThisExpression' || n.type === 'MemberExpression' && !n.optional && this.pure(n.object) && (!n.computed || this.pure(n.property)); }
  /** As a yes or no: 0, "" and nil count as no. */
  cond(n) {
    if (n.type === 'LogicalExpression' && n.operator !== '??') return `(${this.cond(n.left)} ${n.operator === '&&' ? 'and' : 'or'} ${this.cond(n.right)})`;
    if (n.type === 'UnaryExpression' && n.operator === '!') return `not ${this.cond(n.argument)}`;
    const k = this.kind(n), e = this.x(n); if (k === 'bool' || k === 'obj') return e; if (k === 'num') return `(${e} ~= 0)`;
    return n.type === 'Identifier' ? `(${e} and ${e} ~= 0 and ${e} ~= "")` : `${this.help('T')}(${e})`;
  }
  // ---------------------------------------------------------------- expressions
  key(p) { return p.computed ? `[${this.x(p.key)}]` : p.key.type === 'Identifier' ? (isId(p.key.name) ? p.key.name : `[${str(p.key.name)}]`) : typeof p.key.value === 'number' ? `[${p.key.value}]` : isId(p.key.value) ? p.key.value : `[${str(p.key.value)}]`; }
  member(n, obj) {
    if (obj === undefined && n.computed && n.object.type === 'CallExpression' && this.makes(n.object) && this.quiet(n.property)) { const t = `${this.fill(n.object, this.slot())}[${this.x(n.property)}]`; this.reg--; return t; }
    const o = obj ?? this.x(n.object), b = n.object.type === 'Identifier' || n.object.type === 'MemberExpression' || n.object.type === 'CallExpression' || n.object.type === 'ThisExpression' ? o : `(${o})`;
    if (!n.computed) { const p = n.property.name; if (p === 'length') return `${this.help('len')}(${o})`; if (p === 'size') return `J.size(${o})`; return isId(p) ? `${b}.${p}` : `${b}[${str(p)}]`; }
    return `${b}[${this.x(n.property)}]`;
  }
  args(a) { return a.some(x => x.type === 'SpreadElement') ? `J.unpack(${this.list(a)})` : a.map(x => this.x(x)).join(', '); }
  /** A list written out where it is gone through at once: says its length if something in it may be missing. */
  gone(n) { const l = this.x(n); return n.type === 'ArrayExpression' && !/, n = \d+}$/.test(l) && l.startsWith('{[0]') && n.elements.some(e => !['num', 'str', 'obj'].includes(this.kind(e))) ? l.slice(0, -1) + `, n = ${n.elements.length}}` : l; }
  list(e) {
    if (!e.length) return '{}'; if (e.length === 1 && e[0] && e[0].type === 'SpreadElement') return `${this.help('copy')}(${this.x(e[0].argument)})`;
    if (e.some(x => x && x.type === 'SpreadElement')) return `J.join(${e.map(x => x.type === 'SpreadElement' ? `J.list(${this.x(x.argument)})` : this.list([x])).join(', ')})`;
    const v = e.map(x => x ? this.x(x) : 'nil'), last = e[e.length - 1]; if (/^(Call|Conditional)/.test(last.type)) v[v.length - 1] = `(${v[v.length - 1]})`;
    const holes = v.includes('nil') ? `, n = ${v.length}` : ''; return `{[0] = ${v.join(', ')}${holes}}`;
  }
  iife(body) { return `(function() ${body} end)()`; }
  x(n) {
    switch (n.type) {
      case 'Identifier': if (n.name === 'Boolean') return 'J.T'; if (n.name === 'String') return 'J.str'; if (n.name === 'Number') return 'J.num'; { const v = this.numOf(n); if (v !== null) return number(v); } return this.live.get(n.name) || name(n.name);
      case 'ThisExpression': return 'self';
      case 'ChainExpression': return this.x(n.expression);
      case 'Literal': if (n.regex) return `J.regex(${str(n.regex.pattern)}, ${str(n.regex.flags)})`; return n.value === null ? 'nil' : typeof n.value === 'string' ? str(n.value) : String(n.value);
      case 'TemplateLiteral': { const p = []; n.quasis.forEach((q, i) => { if (q.value.cooked) p.push(str(q.value.cooked)); if (i < n.expressions.length) p.push(`J.str(${this.x(n.expressions[i])})`); }); return p.length ? `(${p.join(' .. ')})` : '""'; }
      case 'ArrayExpression': return this.list(n.elements);
      case 'ObjectExpression': return this.object(n);
      case 'ArrowFunctionExpression': case 'FunctionExpression': return this.fn(n);
      case 'MemberExpression': {
        if (n.object.name === 'Math') return { PI: 'math.pi', SQRT1_2: '0.7071067811865476', SQRT2: '1.4142135623730951', E: '2.718281828459045' }[n.property.name] || MATH[n.property.name] || `J.${n.property.name}`;
        if (n.object.name === 'Number') return n.property.name === 'isFinite' ? 'J.finite' : 'math.huge';
        if (n.optional) { if (this.pure(n.object)) return `(if ${this.x(n.object)} then ${this.member(n)} else nil)`; const t = this.t(); return this.iife(`local ${t} = ${this.x(n.object)}; return if ${t} then ${this.member(n, t)} else nil`); }
        if (this.chained(n.object)) { const t = this.t(); return this.iife(`local ${t} = ${this.x(n.object)}; return if ${t} then ${this.member(n, t)} else nil`); }
        return this.member(n);
      }
      case 'CallExpression': return this.call(n);
      case 'NewExpression': {
        const c = n.callee.name; if (LISTS.has(c)) return `J.zeros(${n.arguments.map(a => this.x(a)).join(', ')}${c === 'Array' ? ', true' : ''})`; if (c === 'Map' || c === 'Set') return `J.${c}(${this.args(n.arguments)})`; if (c === 'Error') return this.x(n.arguments[0]);
        return `${name(c)}.new(${this.args(n.arguments)})`;
      }
      case 'UnaryExpression': {
        if (n.operator === '!') return `(not ${this.cond(n.argument)})`; const a = this.x(n.argument);
        if (n.operator === '-') return `-${n.argument.type === 'Literal' || n.argument.type === 'Identifier' ? a : `(${a})`}`; if (n.operator === '+') return `J.num(${a})`; if (n.operator === 'typeof') return `J.typeof(${a})`; if (n.operator === '~') return `(-${a} - 1)`; if (n.operator === 'void') return 'nil'; return this.bad(n);
      }
      case 'BinaryExpression': {
        const a = this.x(n.left), b = this.x(n.right), ka = this.kind(n.left), kb = this.kind(n.right);
        switch (n.operator) {
          case '===': case '==': return `(${a} == ${b})`; case '!==': case '!=': return `(${a} ~= ${b})`;
          case '+': return n.start !== undefined && this.kind(n) === 'str' || ka.startsWith('str') || kb.startsWith('str') ? `(${ka === 'str' ? a : `J.str(${a})`} .. ${kb === 'str' ? b : `J.str(${b})`})` : `(${a} + ${b})`;
          case '%': return `math.fmod(${a}, ${b})`; case '**': return `(${a} ^ ${b})`; case 'in': return `(${b}[${a}] ~= nil)`;
          case '|': return b === '0' ? `J.int(${a})` : `J.bor(${a}, ${b})`; case '&': return `J.band(${a}, ${b})`; case '^': return `J.bxor(${a}, ${b})`; case '<<': return `J.shl(${a}, ${b})`; case '>>': return `J.sar(${a}, ${b})`; case '>>>': return `J.shr(${a}, ${b})`;
          default: return `(${a} ${n.operator} ${b})`;
        }
      }
      case 'LogicalExpression': {
        const ka = this.kind(n.left), a = this.x(n.left), b = this.x(n.right);
        if (n.operator === '??') return this.pure(n.left) ? `(if ${a} ~= nil then ${a} else ${b})` : this.lazy(a, b, n.right, this.help('nn'), t => `if ${t} ~= nil then ${t} else`);
        if (ka === 'bool' && this.kind(n.right) === 'bool') return `(${a} ${n.operator === '&&' ? 'and' : 'or'} ${b})`;
        if (n.operator === '&&') return ka === 'bool' || !this.pure(n.left) && ['obj', 'num', 'bool'].includes(this.kind(n.right)) ? `(if ${this.cond(n.left)} then ${b} else false)` : this.pure(n.left) ? `(if ${this.cond(n.left)} then ${b} else ${a})` : `(if ${this.cond(n.left)} then ${b} else nil)`;
        if (ka === 'bool' || ka === 'obj') return `(${a} or ${b})`;
        return this.pure(n.left) ? `(if ${this.cond(n.left)} then ${a} else ${b})` : this.lazy(a, b, n.right, this.help('either'), t => `if ${this.help('T')}(${t}) then ${t} else`);
      }
      case 'ConditionalExpression': return `(if ${this.cond(n.test)} then ${this.x(n.consequent)} else ${this.x(n.alternate)})`;
      case 'AssignmentExpression': { const s = this.assign(n), tail = n.left.type === 'ArrayPattern' || n.left.type === 'ObjectPattern' ? 'nil' : this.x(n.left); return this.iife(`${s}; return ${tail}`); }
      case 'UpdateExpression': { const a = this.x(n.argument), o = n.operator[0]; if (n.prefix) return this.iife(`${a} = ${a} ${o} 1; return ${a}`); const t = this.t(); return this.iife(`local ${t} = ${a}; ${a} = ${t} ${o} 1; return ${t}`); }
      case 'SequenceExpression': { const l = n.expressions; return this.iife(`${l.slice(0, -1).map(e => this.effect(e)).join('; ')}; return ${this.x(l[l.length - 1])}`); }
      default: return this.bad(n);
    }
  }
  chained(n) { return n.type === 'MemberExpression' && (n.optional || this.chained(n.object)) || n.type === 'CallExpression' && (n.optional || this.chained(n.callee)); }
  lazy(a, b, right, helper, test) { if (this.pure(right) || ['num', 'str', 'nil', 'bool'].includes(this.kind(right)) && right.type !== 'CallExpression') return `${helper}(${a}, ${b})`; const t = this.t(); return this.iife(`local ${t} = ${a}; return ${test(t)} ${b}`); }
  object(n) {
    const spread = n.properties.some(p => p.type === 'SpreadElement'), get = n.properties.filter(p => p.kind === 'get'), rest = n.properties.filter(p => p.kind !== 'get');
    const body = ps => `{${ps.map(p => p.shorthand ? `${p.key.name in {} ? '' : isId(p.key.name) ? p.key.name : `[${str(p.key.name)}]`} = ${this.x(p.value.type === 'AssignmentPattern' ? p.value.left : p.value)}` : `${this.key(p)} = ${p.method ? this.fn(p.value) : this.x(p.value)}`).join(', ')}}`;
    let out; if (!spread) out = body(rest); else { const parts = [], whole = r => { const soft = parts.length ? r.filter(p => !p.computed && !['num', 'str', 'obj', 'bool'].includes(this.kind(p.value))).map(p => str(String(p.key.name ?? p.key.value))) : []; return soft.length ? `J.all(${body(r)}, {${soft.join(', ')}})` : body(r); }; let run = []; for (const p of rest) if (p.type === 'SpreadElement') { if (run.length) parts.push(whole(run)); run = []; parts.push(this.x(p.argument)); } else run.push(p); if (run.length) parts.push(whole(run)); out = `J.assign({}, ${parts.join(', ')})`; }
    return get.length ? `J.getters(${out}, ${body(get)})` : out;
  }
  /** An object whose missing values must still wipe what was there: names all it holds. */
  whole(n) { if (n.type !== 'ObjectExpression' || n.properties.some(p => p.type === 'SpreadElement' || p.computed)) return this.x(n); const soft = n.properties.filter(p => !['num', 'str', 'obj', 'bool'].includes(this.kind(p.value))).map(p => str(String(p.key.name ?? p.key.value))); return soft.length ? `J.all(${this.x(n)}, {${soft.join(', ')}})` : this.x(n); }
  call(n) {
    const c = n.callee; if (!n.optional && this.sumOf(c)) return this.sum(n);
    if (n.optional) { const t = this.t(); return this.iife(`local ${t} = ${this.x(c)}; return if ${t} then ${t}(${this.args(n.arguments)}) else nil`); }
    if (c.type === 'MemberExpression' && !c.computed && c.object.type !== 'ThisExpression') {
      const o = c.object, p = c.property.name, a = this.args(n.arguments);
      if (o.name === 'Math') { if (p === 'hypot' && n.arguments.length > 1 && n.arguments.length < 5 && !n.arguments.some(q => q.type === 'SpreadElement')) return `${this.help('hypot' + n.arguments.length)}(${a})`; if (p === 'round') return `math.floor(${a} + 0.5)`; if (p === 'max' || p === 'min' || MATH[p] || true) { const f = MATH[p] || `J.${p}`; return `${p === 'acos' || p === 'asin' ? 'math.' + p : f}(${a})`; } }
      if (o.name === 'Object' && p === 'assign' && !n.arguments.some(q => q.type === 'SpreadElement')) return `J.assign(${n.arguments.map((q, i) => i ? this.whole(q) : this.x(q)).join(', ')})`;
      if (o.name === 'Object') return `J.${{ assign: 'assign', fromEntries: 'fromEntries', keys: 'keys', values: 'vals', entries: 'entries', defineProperty: 'define', freeze: 'same' }[p] || this.bad(n)}(${a})`;
      if (o.name === 'Array') return `J.${{ isArray: 'isArray', from: 'from' }[p] || this.bad(n)}(${a})`;
      if (/^(Float|Int|Uint)\d+Array$/.test(o.name || '')) return `J.${p === 'from' ? 'from' : 'of'}(${a})`;
      if (o.name === 'JSON') return `J.${p}(${a})`; if (o.name === 'console') return `J.log(${a})`; if (o.name === 'Number') return `J.finite(${a})`;
      if (o.type === 'Super') return this.bad(n);
      if (BUILTIN.has(p) && !['v3', 'quat'].includes(o.name)) { const ob = this.gone(o); if (c.optional || this.chained(o)) { const t = this.t(); return this.iife(`local ${t} = ${ob}; return if ${t} then J.m_${p}(${t}${a ? ', ' + a : ''}) else nil`); } if (p === 'slice' && !a) return `${this.help('copy')}(${ob})`; return `J.m_${p}(${ob}${a ? ', ' + a : ''})`; }
      if (c.optional || this.chained(o)) { const t = this.t(); return this.iife(`local ${t} = ${this.x(o)}; return if ${t} then ${t}.${p}(${a}) else nil`); }
      return `${this.member(c)}(${a})`;
    }
    const a = this.args(n.arguments), f = c.name;
    if (f === 'String') return `J.str(${a})`; if (f === 'Number') return `J.num(${a})`; if (f === 'Boolean') return `J.T(${a})`; if (f === 'isFinite') return `J.finite(${a})`; if (f === 'isNaN') return `J.nan(${a})`;
    return /Function/.test(c.type) ? `(${this.x(c)})(${a})` : `${this.x(c)}(${a})`;
  }
  // ---------------------------------------------------------------- functions
  /** Does a function always answer with a list that is taken apart at once? Then it answers with the values themselves. */
  many(b) {
    if (!this.lots_) { // all that could, less those with a use that needs the list, until nothing changes
      const N = this.names, l = this.lots_ = new Map(), over = n => N.over.get(n), holder = n => { let q = over(n); if (q && q.type === 'ReturnStatement') { do q = over(q); while (q && !fnType(q)); return q; } return q && fnType(q) && q.body === n ? q : null; };
      const answers = f => { const r = [], go = q => { if (fnType(q)) return; if (q.type === 'ReturnStatement') r.push(q.argument); else kids(q).forEach(go); }; if (f.body.type === 'BlockStatement') kids(f.body).forEach(go); else r.push(f.body); return r; };
      const owner = f => f.type === 'FunctionDeclaration' ? N.of.get(f.id) : over(f) && over(f).type === 'VariableDeclarator' && over(f).id.type === 'Identifier' ? N.of.get(over(f).id) : null;
      for (const q of new Set(N.of.values())) if (q.init && fnType(q.init) && !q.writes && ['const', 'function'].includes(q.kind) && q.refs.length) { const r = answers(q.init); if (r.length && r.every(Boolean)) l.set(q, { r, size: 0 }); }
      for (let more = true; more;) {
        more = false;
        for (const [q, g] of l) {
          const size = g.r.map(e => e.type === 'ArrayExpression' ? e.elements.every(x => x && x.type !== 'SpreadElement') && e.elements.length : e.type === 'CallExpression' && !e.optional && e.callee.type === 'Identifier' && l.has(N.of.get(e.callee)) ? l.get(N.of.get(e.callee)).size || -1 : 0), known = size.filter(x => x !== -1);
          const fits = known.length ? known.every(x => x > 1 && x === known[0]) : true; if (known.length && known[0] !== g.size) { g.size = known[0]; more = true; }
          const good = fits && q.refs.every(({ id, up }) => {
            if (up.type !== 'CallExpression' || up.callee !== id || up.optional) return false; const h = holder(up); if (h) return l.has(owner(h)); const d = over(up), p = d && (d.type === 'VariableDeclarator' && d.init === up ? d.id : d.type === 'AssignmentExpression' && d.right === up && d.operator === '=' ? d.left : null);
            return !!p && p.type === 'ArrayPattern' && (!g.size || p.elements.length <= g.size) && p.elements.every(e => !e || e.type === 'Identifier' || d.type === 'AssignmentExpression' && e.type === 'MemberExpression'); });
          if (!good) { l.delete(q); more = true; }
        }
      }
      for (const [q, g] of l) if (!g.size) l.delete(q);
    }
    return !!b && this.lots_.has(b);
  }
  asked(n) { return n && n.type === 'CallExpression' && n.callee.type === 'Identifier' && this.many(this.names.of.get(n.callee)); }
  fn(n, self) {
    const ps = [], pre = []; for (const p of n.params) {
      if (p.type === 'Identifier') ps.push(name(p.name)); else if (p.type === 'RestElement') { ps.push('...'); pre.push(`local ${name(p.argument.name)} = J.pack(...)`); }
      else if (p.type === 'AssignmentPattern' && p.left.type === 'Identifier') { const v = name(p.left.name); ps.push(v); pre.push(`if ${v} == nil then ${v} = ${this.x(p.right)} end`); }
      else { const t = this.t(); ps.push(t); if (p.type === 'AssignmentPattern') { pre.push(`if ${t} == nil then ${t} = ${this.x(p.right)} end`); pre.push(...this.unpack(p.left, t)); } else pre.push(...this.unpack(p, t)); }
    }
    if (self) ps.unshift('self'); const save = this.sw, was = this.lots; this.sw = 0; { const d = n.id ? this.names.of.get(n.id) : (this.names.own.get(this.names.over.get(n)) || [])[0]; this.lots = !!d && d.init === n && this.many(d); }
    const body = n.body.type === 'BlockStatement' ? this.block(n.body.body) : this.into ? this.give(n.body) : this.lots ? this.back(n.body) : n.expression || true ? (/^(Assignment|Update)Expression$/.test(n.body.type) ? this.effect(n.body) + `; return ${n.body.left && n.body.left.type.endsWith('Pattern') ? 'nil' : this.x(n.body.left || n.body.argument)}` : 'return ' + this.x(n.body)) : ''; this.sw = save; this.lots = was;
    return `function(${ps.join(', ')}) ${pre.concat(this.close(n), body).join('\n')} end`;
  }
  /** A little function marked @inline in its comment: written out where it is asked for, which saves the call. Gives its binding, or null. */
  melt(n) {
    if (!n || n.type !== 'CallExpression' || n.optional || n.callee.type !== 'Identifier') return null; const N = this.names, b = N.of.get(n.callee); if (!b || !b.init || !fnType(b.init) || b.writes) return null;
    if (b.melts === undefined) {
      const f = b.init, at = f.type === 'FunctionDeclaration' ? f : N.over.get(N.over.get(f)); b.melts = /@inline[^\n]*\*\/\s*$/.test(this.src.slice(0, at.start));
      if (b.melts) { const back = q => q.type === 'ReturnStatement' || !fnType(q) && kids(q).some(back), l = f.body.type === 'BlockStatement' ? f.body.body : []; if (!f.params.every(q => q.type === 'Identifier') || l.some((q, i) => back(q) && !(i === l.length - 1 && q.type === 'ReturnStatement'))) this.bad(f, 'cannot be written out in place'); }
    }
    return b.melts && !(this.melting ||= new Set()).has(b) && n.arguments.length === b.init.params.length && n.arguments.every(a => a.type !== 'SpreadElement') ? b : null;
  }
  /** Writes such a function out. to: the names that take its answer. Its own names get a number, so that they cannot be mistaken for others. */
  melted(n, to) {
    const N = this.names, b = this.melt(n), f = b.init, tail = '_i' + (this.owner.melts = (this.owner.melts || 0) + 1), args = n.arguments.map(a => this.x(a)), mine = new Map(), pre = [[], []];
    const walk = q => { if (q.type === 'Identifier') { const c = N.of.get(q); if (c && c.decl.start >= f.start && c.decl.end <= f.end) { if (!mine.has(c)) mine.set(c, []); mine.get(c).push(q); } } else kids(q).forEach(walk); }; f.params.forEach(walk); walk(f.body);
    const was = [...mine].map(([c]) => [c, c.name]), call = (c, v) => { c.name = v; for (const q of mine.get(c)) q.name = v; };
    for (const c of mine.keys()) call(c, name(c.name) + tail);
    f.params.forEach((q, i) => { const c = N.of.get(q), a = n.arguments[i], from = a.type === 'Identifier' && N.of.get(a); if (!c.writes && from && !from.writes && /^[A-Za-z_]\w*$/.test(args[i])) call(c, args[i]); else { pre[0].push(name(c.name)); pre[1].push(args[i]); } });
    this.melting.add(b); const list = f.body.type === 'BlockStatement' ? f.body.body : [{ type: 'ReturnStatement', argument: f.body }], last = list[list.length - 1], a = last && last.type === 'ReturnStatement' ? last.argument : null, out = [];
    if (pre[0].length) out.push(`local ${pre[0].join(', ')} = ${pre[1].join(', ')}`); out.push(this.block(a ? list.slice(0, -1) : list));
    if (a && to.length) out.push(this.melt(a) ? this.melted(a, to) : `${to.join(', ')} = ${a.type === 'ArrayExpression' && this.many(b) ? this.back(a).slice(7) : this.x(a)}`);
    this.melting.delete(b); was.forEach(([c, v]) => call(c, v)); return `do ${out.filter(Boolean).join('\n')} end`;
  }
  /** Lists and objects from outside that a function asks for again and again: fetched once, at its start. */
  close(n) {
    if (n.body.type !== 'BlockStatement') return []; const N = this.names, w = new Map(), in_ = [n];
    const go = (q, k) => { if (fnType(q)) return; if (q.type === 'Identifier') { const b = N.of.get(q); if (b && !b.writes && (b.kind === 'const' || b.kind === 'let' || b.kind === 'param' && b.decl !== n) && !in_.some(f => b.decl.start >= f.start && b.decl.end <= f.end)) w.set(b, (w.get(b) || 0) + k); return; }
      const m = this.melt(q); if (m && in_.length < 8 && !in_.includes(m.init)) { in_.push(m.init); q.arguments.forEach(c => go(c, k)); kids(m.init.body).forEach(c => go(c, k)); in_.pop(); return; } const more = /^(For|While|DoWhile)/.test(q.type) ? k * 6 : k; kids(q).forEach(c => go(c, more)); }; kids(n.body).forEach(c => go(c, 1));
    const l = [...w].filter(([b, k]) => k > 3 && !this.live.has(b.name) && !(b.init && fnType(b.init)) && !(this.means(b) || {}).math && !(b.init && sum(this.file, b.init) !== null) && !b.refs.some(({ id, up }) => up.type === 'CallExpression' && up.callee === id && !b.init)).map(([b]) => name(b.name));
    return l.length > 40 ? [] : l.map(v => `local ${v} = ${v}`);
  }
  back(n) { if (n.type === 'CallExpression') return `return ${this.x(n)}`; const v = n.elements.map(e => this.x(e)); if (/^(Call|Conditional)/.test(n.elements[v.length - 1].type)) v[v.length - 1] = `(${v[v.length - 1]})`; return `return ${v.join(', ')}`; }
  /** Names out of a list or an object: returns statements. set: into names that exist. */
  unpack(p, from, set = false) {
    const out = [], put = (q, v) => { if (q.type === 'AssignmentPattern') { const t = this.t(); out.push(`local ${t} = ${v}; if ${t} == nil then ${t} = ${this.x(q.right)} end`); return put(q.left, t); } if (q.type === 'Identifier') out.push(`${set === true || set && set.has(q.name) ? '' : 'local '}${name(q.name)} = ${v}`); else if (q.type === 'MemberExpression') out.push(`${this.x(q)} = ${v}`); else { const t = this.t(); out.push(`local ${t} = ${v}`); out.push(...this.unpack(q, t, set)); } };
    if (p.type === 'ArrayPattern') { if (set !== true && p.elements.length > 1 && p.elements.every(e => e && e.type === 'Identifier' && !(set && set.has(e.name)))) return [`local ${p.elements.map(e => name(e.name)).join(', ')} = ${p.elements.map((e, i) => `${from}[${i}]`).join(', ')}`]; p.elements.forEach((e, i) => { if (!e) return; if (e.type === 'RestElement') put(e.argument, `J.m_slice(${from}, ${i})`); else put(e, `${from}[${i}]`); }); }
    else { const used = []; for (const q of p.properties) { if (q.type === 'RestElement') { put(q.argument, `J.without(${from}, {${used.map(u => `[${str(u)}] = true`).join(', ')}})`); continue; } used.push(q.key.name); put(q.value, isId(q.key.name) ? `${from}.${q.key.name}` : `${from}[${str(q.key.name)}]`); } }
    return out;
  }
  // ---------------------------------------------------------------- statements
  assign(n) {
    if (n.left.type === 'ArrayPattern' && this.asked(n.right)) return `${n.left.elements.every(Boolean) ? '' : 'local _\n'}${n.left.elements.map(e => e ? this.x(e) : '_').join(', ')} = ${this.x(n.right)}`;
    if (n.left.type.endsWith('Pattern')) { if (n.left.type === 'ArrayPattern' && n.right.type === 'ArrayExpression' && n.left.elements.length === n.right.elements.length && !n.right.elements.some(e => e.type === 'SpreadElement')) return `${n.left.elements.map(e => this.x(e)).join(', ')} = ${n.right.elements.map(e => this.x(e)).join(', ')}`; const t = this.t(); return [`local ${t} = ${this.x(n.right)}`, ...this.unpack(n.left, t, true)].join('; '); }
    const l = n.left.type === 'MemberExpression' && !n.left.computed && n.left.property.name === 'length' ? null : this.x(n.left); if (l === null) return `J.cut(${this.x(n.left.object)}, ${this.x(n.right)})`; const op = n.operator;
    if (op === '=') { if (n.right.type === 'AssignmentExpression' && !n.right.left.type.endsWith('Pattern')) return `${this.assign(n.right)}; ${l} = ${this.x(n.right.left)}`; return `${l} = ${this.x(n.right)}`; }
    if (op === '||=') return `if not ${this.cond(n.left)} then ${l} = ${this.x(n.right)} end`; if (op === '&&=') return `if ${this.cond(n.left)} then ${l} = ${this.x(n.right)} end`; if (op === '??=') return `if ${l} == nil then ${l} = ${this.x(n.right)} end`;
    return `${l} = ${this.x({ type: 'BinaryExpression', operator: op.slice(0, -1), left: n.left, right: n.right, start: n.start, end: n.end })}`;
  }
  effect(n) {
    if (this.melt(n)) return this.melted(n, []);
    switch (n.type) {
      case 'AssignmentExpression': return this.assign(n);
      case 'UpdateExpression': return `${this.x(n.argument)} = ${this.x(n.argument)} ${n.operator[0]} 1`;
      case 'SequenceExpression': return n.expressions.map(e => this.effect(e)).join('; ');
      case 'LogicalExpression': return n.operator === '&&' ? `if ${this.cond(n.left)} then ${this.effect(n.right)} end` : `if not ${this.cond(n.left)} then ${this.effect(n.right)} end`;
      case 'ConditionalExpression': return `if ${this.cond(n.test)} then ${this.effect(n.consequent)} else ${this.effect(n.alternate)} end`;
      case 'UnaryExpression': if (n.operator === 'delete') return `${this.x(n.argument)} = nil`; if (n.operator === 'void') return ''; return `local _ = ${this.x(n)}`;
      case 'Literal': return '';
      default: { const e = this.x(n); return /^(CallExpression|ChainExpression)$/.test(n.type) && !e.startsWith('(if') && !/^[(]/.test(e) ? e : `local _ = ${e}`; }
    }
  }
  /** Everything a piece of code refers to by name. */
  uses(n) { if (!this.used) this.used = new Map(); let u = this.used.get(n); if (!u) { u = new Set(); const go = q => { if (q.type === 'Identifier') { const b = this.names.of.get(q); if (b) u.add(b); } else kids(q).forEach(go); }; if (n) go(n); this.used.set(n, u); } return u; }
  /** JavaScript knows every function of a block from its start. Here each is written just before the first thing that needs it, so that it can see the
   *  names above it as they are; what it needs from further down is made known by name first. */
  block(list) {
    const N = this.names, out = [], late = new Set(), fns = new Map(), vars = new Map(), begun = new Map(), done = new Set();
    for (const s0 of list) { const s = inner(s0); if (!s) continue; if (s.type === 'FunctionDeclaration') fns.set(N.of.get(s.id), s); else if (s.type === 'ClassDeclaration') vars.set(N.of.get(s.id), false); else if (s.type === 'VariableDeclaration') for (const d of s.declarations) for (const b of N.own.get(d) || []) vars.set(b, false); }
    const soon = b => { if (vars.get(b) === false) { vars.set(b, true); late.add(b.name); out.push(`local ${name(b.name)}`); } };
    const place = b => {
      if (done.has(b)) return; const f = fns.get(b), id = name(b.name); if (begun.has(b)) { if (!begun.get(b)) { begun.set(b, true); out.push(`local ${id}`); } return; }
      begun.set(b, false); const u = this.uses(f); for (const q of u) if (q !== b && fns.has(q)) place(q); u.forEach(soon); done.add(b);
      const t = this.fn(f); out.push(begun.get(b) ? `${id} = ${t}` : `local function ${id}${t.slice('function'.length)}`);
    };
    const need = (u, but) => { for (const b of u) if (fns.has(b)) place(b); else if (!but || !but.includes(b)) soon(b); };
    for (const s0 of list) {
      const s = inner(s0); if (!s || s.type === 'FunctionDeclaration') continue;
      if (s.type === 'VariableDeclaration') for (const d of s.declarations) {
        const own = N.own.get(d) || []; need(this.uses(d), own); const again = own.filter(b => d.init && this.uses(d.init).has(b)), itself = d.id.type === 'Identifier' && d.init && fnType(d.init) && !own[0].writes && vars.get(own[0]) === false;
        if (again.length && !itself) again.forEach(soon); const r = itself ? `local function ${name(d.id.name)}${this.fn(d.init).slice('function'.length)}` : this.declare(d, late, s0 === s); own.forEach(b => vars.set(b, true)); if (r) out.push(r);
      } else {
        const own = s.type === 'ClassDeclaration' ? [N.of.get(s.id)] : null; need(this.uses(s), own); const r = this.s(s, late); if (own) vars.set(own[0], true); if (r) out.push(r);
        if (s.type === 'ReturnStatement' || s.type === 'BreakStatement' || s.type === 'ContinueStatement') return out.join('\n');
      }
    }
    for (const b of fns.keys()) place(b);
    return out.join('\n');
  }
  /** One `const x = ...`. drop: names that only stand for sums need not be written. */
  declare(d, late = new Set(), drop = false) {
    const N = this.names, idle = b => { const m = this.means(b); return !!(m && m.math && MATHS[m.math]) && b.refs.every(({ id, up }) => up.type === 'CallExpression' && up.callee === id && !up.optional); };
    let to = d.id; if (drop && this.owner === this && this.file !== 'core/math.js') { const own = N.own.get(d) || []; if (own.length && own.every(idle)) return ''; if (to.type === 'ObjectPattern' && own.some(idle) && to.properties.every(q => q.value && q.value.type === 'Identifier')) to = { ...to, properties: to.properties.filter(q => !idle(N.of.get(q.value))) }; }
    if (this.melt(d.init) && (to.type === 'Identifier' || to.type === 'ArrayPattern' && this.asked(d.init) && to.elements.every(e => !e || e.type === 'Identifier'))) { const l = (to.elements || [to]).map(e => e ? name(e.name) : this.t()), fresh = (to.elements || [to]).map((e, i) => e && late.has(e.name) ? null : l[i]).filter(Boolean); return `${fresh.length ? `local ${fresh.join(', ')}\n` : ''}${this.melted(d.init, l)}`; }
    if (to.type === 'Identifier') { const v = name(to.name); return late.has(to.name) ? (d.init ? `${v} = ${this.x(d.init)}` : '') : `local ${v}${d.init ? ` = ${this.x(d.init)}` : ''}`; }
    if (to.type === 'ArrayPattern' && this.asked(d.init)) { const l = to.elements.map(e => e ? name(e.name) : '_'), old = to.elements.filter(e => e && late.has(e.name)); return old.length ? `${to.elements.filter(e => e && !late.has(e.name)).map(e => `local ${name(e.name)}\n`).join('')}${l.join(', ')} = ${this.x(d.init)}` : `local ${l.join(', ')} = ${this.x(d.init)}`; }
    const simple = d.init.type === 'Identifier' && this.numOf(d.init) === null, t = simple ? this.x(d.init) : this.t(); let v = ''; if (!simple) { if (to.type === 'ArrayPattern' && d.init.type === 'CallExpression' && this.makes(d.init) && to.elements.every(e => !e || e.type === 'Identifier')) { v = this.fill(d.init, this.slot()); this.reg--; } else v = this.x(d.init); }
    return [simple ? '' : `local ${t} = ${v}`, ...this.unpack(to, t, late)].filter(Boolean).join('\n');
  }
  body(n) { return n.type === 'BlockStatement' ? this.block(n.body) : this.block([n]); }
  s(n, late = new Set()) {
    switch (n.type) {
      case 'ImportDeclaration': case 'EmptyStatement': return '';
      case 'ExpressionStatement': return n.directive ? '' : this.effect(n.expression);
      case 'BlockStatement': return `do ${this.block(n.body)} end`;
      case 'VariableDeclaration': return n.declarations.map(d => this.declare(d, late)).filter(Boolean).join('\n');
      case 'ReturnStatement': if (!n.argument) return 'return'; if (this.into) return this.give(n.argument); if (this.lots) return this.back(n.argument); if (/^(AssignmentExpression|UnaryExpression)$/.test(n.argument.type) && n.argument.operator === 'void') return `${this.effect(n.argument.argument)}; return`; return `return ${this.x(n.argument)}`;
      case 'IfStatement': return `if ${this.cond(n.test)} then ${this.body(n.consequent)}${n.alternate ? n.alternate.type === 'IfStatement' ? '\nelse' + this.s(n.alternate) : `\nelse ${this.body(n.alternate)}\nend` : '\nend'}`;
      case 'WhileStatement': return `while ${this.cond(n.test)} do ${this.body(n.body)}\nend`;
      case 'DoWhileStatement': return `repeat ${this.body(n.body)}\nuntil not ${this.cond(n.test)}`;
      case 'BreakStatement': return 'break'; case 'ContinueStatement': return 'continue';
      case 'ThrowStatement': return `error(${this.x(n.argument)})`;
      case 'TryStatement': { const t = this.t(), b = this.block(n.block.body), c = n.handler ? this.block(n.handler.body.body) : '', p = n.handler?.param; return `local ${t}, ${t}e = pcall(function() ${b} end)\nif not ${t} then ${p ? `local ${name(p.name)} = ${t}e ` : ''}${c} end${/return/.test(b) ? `\nif ${t} and ${t}e ~= nil then return ${t}e end` : ''}`; }
      case 'ForStatement': return this.loop(n);
      case 'ForOfStatement': { const v = n.left.declarations[0].id, l = this.gone(n.right), t = v.type === 'Identifier' ? name(v.name) : this.t(); const flat = n.right.type === 'ArrayExpression', k = flat && n.right.elements.length && n.right.elements.every(e => e && e.type !== 'SpreadElement') ? this.fixedList(n.right) : null, h = this.help('each'); return `for _, ${t} in ${flat ? `J_next, ${k || l}, -1` : `${h}(${l})`} do ${v.type === 'Identifier' ? '' : this.unpack(v, t).join('\n') + '\n'}${this.body(n.body)}\nend`; }
      case 'ForInStatement': return `for _, ${name(n.left.declarations[0].id.name)} in J.each(J.keys(${this.x(n.right)})) do ${this.body(n.body)}\nend`;
      case 'SwitchStatement': { const t = this.t(); let out = `local ${t} = ${this.x(n.discriminant)}\n`, tests = [], open = false, last = ''; for (const c of n.cases) { if (c.test) tests.push(`${t} == ${this.x(c.test)}`); else tests = null; if (!c.consequent.length) continue; const l = c.consequent.filter(s => s.type !== 'BreakStatement'), b = this.block(l); if (tests) { out += `${open ? 'else' : ''}if ${tests.join(' or ')} then ${b}\n`; open = true; } else last = b; tests = []; } return out + (last ? `else ${last}\n` : '') + 'end'; }
      case 'ClassDeclaration': return this.cls(n).slice(late.has(n.id.name) ? 'local '.length : 0);
      default: return this.bad(n);
    }
  }
  cls(n) {
    const C = name(n.id.name), m = n.body.body, make = m.find(q => q.kind === 'constructor'), rest = m.filter(q => q.kind === 'method');
    return `local ${C} = {}\n${C}.new = function(...) local self = {}\n${rest.map(q => (l => `self.${q.key.name} = function(${l.join(', ')}) return ${C}.${q.key.name}(${['self', ...l].join(', ')}) end`)(q.value.params.some(p => p.type === 'RestElement') ? ['...'] : q.value.params.map((_, i) => 'a' + i))).join('\n')}\n${make ? `${C}.make(self, ...)` : ''}\nreturn self end\n${make ? `${C}.make = ${this.fn(make.value, true)}\n` : ''}${rest.map(q => `${C}.${q.key.name} = ${this.fn(q.value, true)}`).join('\n')}`;
  }
  loop(n) {
    const i = n.init, d = i && i.type === 'VariableDeclaration' ? i.declarations : null, v = d && d[0].id.name, T = n.test, U = n.update, code = this.src.slice(n.body.start, n.body.end);
    if (d && d.length === 1 && T && T.type === 'BinaryExpression' && T.left.name === v && ['<', '<=', '>', '>='].includes(T.operator) && U && (U.type === 'UpdateExpression' || U.type === 'AssignmentExpression' && /^[+-]=$/.test(U.operator) && U.right.type === 'Literal') && !new RegExp(`(?<![\\w.])${v}\\s*([+\\-*/]?=[^=]|\\+\\+|--)|(\\+\\+|--)${v}`).test(code) && !/\.(push|splice|pop|shift)\(/.test(code) && !(T.right.type === 'Identifier' && new RegExp(`(?<![\\w.])${T.right.name}\\s*([+\\-*/]?=[^=]|\\+\\+|--)`).test(code))) {
      const st = U.type === 'UpdateExpression' ? 1 : U.right.value, by = (U.operator[0] === '-' ? -1 : 1) * st, end = this.x(T.right), lim = T.operator.length === 2 ? end : Number.isInteger(by) ? (by > 0 ? (T.right.type === 'MemberExpression' && !T.right.computed && T.right.property.name === 'length' ? `${end} - 1` : `${this.help('under')}(${end})`) : `J.over(${end})`) : `${end} ${by > 0 ? '-' : '+'} 1e-12`;
      return `for ${name(v)} = ${this.x(d[0].init)}, ${/^\d+$/.test(end) && T.operator === '<' ? end - 1 : lim}${by === 1 ? '' : ', ' + by} do ${this.body(n.body)}\nend`;
    }
    const f = this.t(), up = U ? this.effect(U) : ''; return `do ${i ? (d ? this.s(i) : this.effect(i)) : ''}\nlocal ${f} = false\nwhile true do\nif ${f} then ${up} end\n${f} = true\n${T ? `if not ${this.cond(T)} then break end\n` : ''}do ${this.body(n.body)} end\nend end`;
  }
  file_() {
    const a = this.names.ast, head = ['--!native', '--!optimize 2', '-- Made by tools/to-luau.mjs from js/' + this.file + '. Change that file, not this one.', `local J = require(${this.need('js')})`], ex = [];
    const ring = ringOf(this.file), declared = new Set(), own = p => { if (!p) return; if (p.type === 'Identifier') declared.add(p.name); else if (p.type === 'ArrayPattern') p.elements.forEach(own); else if (p.type === 'ObjectPattern') p.properties.forEach(q => own(q.value || q.argument)); else own(p.left || p.argument); };
    const walk = n => { if (!n || typeof n !== 'object') return; if (Array.isArray(n)) return n.forEach(walk); if (n.type === 'VariableDeclarator') own(n.id); if (n.params) n.params.forEach(own); if (n.type === 'FunctionDeclaration') own(n.id); for (const k in n) if (n[k] && typeof n[k] === 'object') walk(n[k]); }; if (ring.length) walk(a.body);
    for (const n of a.body) {
      const from = n.source && path.posix.normalize(path.posix.join(path.posix.dirname(this.file), n.source.value)).replace(/\.js$/, '');
      if (n.type === 'ImportDeclaration' && ring.includes(from + '.js')) { const t = this.t(); head.push(`local ${t} = require(${this.need('links')})("${from}")`); for (const s of n.specifiers) { if (s.type === 'ImportNamespaceSpecifier') { head.push(`local ${name(s.local.name)} = ${t}`); continue; } if (declared.has(s.local.name)) this.bad(n, 'a local name hides ' + s.local.name); this.live.set(s.local.name, `${t}.${s.imported.name}`); } continue; }
      if (from && n.type === 'ImportDeclaration') for (const g of ringOf(from + '.js').length ? ORDER.filter(g => ringOf(from + '.js').includes(g) && g !== from + '.js') : []) head.push(`require(${this.need(g.slice(0, -3))})`);
      if (n.type === 'ImportDeclaration') { const t = this.t(); head.push(`local ${t} = require(${this.need(from)})`); for (const s of n.specifiers) head.push(s.type === 'ImportNamespaceSpecifier' ? `local ${name(s.local.name)} = ${t}` : `local ${name(s.local.name)} = ${t}.${s.imported?.name || 'default'}`); }
      if (n.type === 'ExportNamedDeclaration') { if (n.source) { const t = this.t(); head.push(`local ${t} = require(${this.need(from)})`); for (const s of n.specifiers) ex.push(`${s.exported.name} = ${t}.${s.local.name}`); } else if (n.declaration) { const D = n.declaration; if (D.type === 'VariableDeclaration') for (const v of D.declarations) for (const q of v.id.type === 'Identifier' ? [v.id] : v.id.type === 'ObjectPattern' ? v.id.properties.map(p => p.value) : v.id.elements) ex.push(`${q.name} = ${name(q.name)}`); else ex.push(`${D.id.name} = ${name(D.id.name)}`); } else for (const s of n.specifiers) ex.push(`${s.exported.name} = ${name(s.local.name)}`); }
    }
    const code = this.block(a.body.filter(n => n.type !== 'ImportDeclaration' && !(n.type === 'ExportNamedDeclaration' && !n.declaration))), all = code + '\n' + ex.join('\n');
    const used = head.slice(4).filter(l => { const m = /^local (\w+) = _t\d+\.\w+$/.exec(l); return !m || new RegExp(`(?<![\\w.])${m[1]}(?!\\w)`).test(all); }); // names whose sums were copied in are no longer asked for
    const tail = ring.length ? [`local out = require(${this.need('links')})("${this.file.slice(0, -3)}")`, ...ex.map(e => 'out.' + e), 'return out'] : [`return {${ex.join(', ')}}`];
    return [...head.slice(0, 4), ...this.kit.values(), ...this.lists(), ...used, code, ...tail].join('\n') + '\n';
  }
  need(p) { const up = this.file.split('/').length; return 'script' + '.Parent'.repeat(up) + p.split('/').map(q => q === 'index' ? '.main' : /^\w+$/.test(q) ? '.' + q : `[${str(q)}]`).join(''); }
}
const only = process.argv[2]; let n = 0;
for (const f of FILES) { if (only && !f.includes(only)) continue; const m = new Maker(f), out = path.join(OUT, f.replace(/index\.js$/, 'main.js').replace(/\.js$/, '.luau')); fs.mkdirSync(path.dirname(out), { recursive: true }); fs.writeFileSync(out, m.file_()); n++; }
console.log(n + ' files turned into Luau');
