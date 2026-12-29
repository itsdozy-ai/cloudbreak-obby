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
class Maker {
  constructor(file) { this.file = file; this.tmp = 0; this.strs = [new Map()]; this.exported = []; this.live = new Map(); }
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
      default: return '?';
    }
  }
  pure(n) { return n.type === 'Identifier' || n.type === 'Literal' || n.type === 'ThisExpression' || n.type === 'MemberExpression' && !n.optional && this.pure(n.object) && (!n.computed || this.pure(n.property)); }
  /** As a yes or no: 0, "" and nil count as no. */
  cond(n) {
    if (n.type === 'LogicalExpression' && n.operator !== '??') return `(${this.cond(n.left)} ${n.operator === '&&' ? 'and' : 'or'} ${this.cond(n.right)})`;
    if (n.type === 'UnaryExpression' && n.operator === '!') return `not ${this.cond(n.argument)}`;
    const k = this.kind(n), e = this.x(n); if (k === 'bool' || k === 'obj') return e; if (k === 'num') return `(${e} ~= 0)`;
    return n.type === 'Identifier' ? `(${e} and ${e} ~= 0 and ${e} ~= "")` : `J.T(${e})`;
  }
  // ---------------------------------------------------------------- expressions
  key(p) { return p.computed ? `[${this.x(p.key)}]` : p.key.type === 'Identifier' ? (isId(p.key.name) ? p.key.name : `[${str(p.key.name)}]`) : typeof p.key.value === 'number' ? `[${p.key.value}]` : isId(p.key.value) ? p.key.value : `[${str(p.key.value)}]`; }
  member(n, obj) {
    const o = obj ?? this.x(n.object), b = n.object.type === 'Identifier' || n.object.type === 'MemberExpression' || n.object.type === 'CallExpression' || n.object.type === 'ThisExpression' ? o : `(${o})`;
    if (!n.computed) { const p = n.property.name; if (p === 'length') return `J.len(${o})`; if (p === 'size') return `J.size(${o})`; return isId(p) ? `${b}.${p}` : `${b}[${str(p)}]`; }
    return `${b}[${this.x(n.property)}]`;
  }
  args(a) { return a.some(x => x.type === 'SpreadElement') ? `J.unpack(${this.list(a)})` : a.map(x => this.x(x)).join(', '); }
  /** A list written out where it is gone through at once: says its length if something in it may be missing. */
  gone(n) { const l = this.x(n); return n.type === 'ArrayExpression' && !/, n = \d+}$/.test(l) && l.startsWith('{[0]') && n.elements.some(e => !['num', 'str', 'obj'].includes(this.kind(e))) ? l.slice(0, -1) + `, n = ${n.elements.length}}` : l; }
  list(e) {
    if (!e.length) return '{}';
    if (e.some(x => x && x.type === 'SpreadElement')) return `J.join(${e.map(x => x.type === 'SpreadElement' ? `J.list(${this.x(x.argument)})` : this.list([x])).join(', ')})`;
    const v = e.map(x => x ? this.x(x) : 'nil'), last = e[e.length - 1]; if (/^(Call|Conditional)/.test(last.type)) v[v.length - 1] = `(${v[v.length - 1]})`;
    const holes = v.includes('nil') ? `, n = ${v.length}` : ''; return `{[0] = ${v.join(', ')}${holes}}`;
  }
  iife(body) { return `(function() ${body} end)()`; }
  x(n) {
    switch (n.type) {
      case 'Identifier': if (n.name === 'Boolean') return 'J.T'; if (n.name === 'String') return 'J.str'; if (n.name === 'Number') return 'J.num'; return this.live.get(n.name) || name(n.name);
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
        if (n.operator === '??') return this.pure(n.left) ? `(if ${a} ~= nil then ${a} else ${b})` : this.lazy(a, b, n.right, 'J.nn', t => `if ${t} ~= nil then ${t} else`);
        if (ka === 'bool' && this.kind(n.right) === 'bool') return `(${a} ${n.operator === '&&' ? 'and' : 'or'} ${b})`;
        if (n.operator === '&&') return ka === 'bool' || !this.pure(n.left) && ['obj', 'num', 'bool'].includes(this.kind(n.right)) ? `(if ${this.cond(n.left)} then ${b} else false)` : this.pure(n.left) ? `(if ${this.cond(n.left)} then ${b} else ${a})` : `(if ${this.cond(n.left)} then ${b} else nil)`;
        if (ka === 'bool' || ka === 'obj') return `(${a} or ${b})`;
        return this.pure(n.left) ? `(if ${this.cond(n.left)} then ${a} else ${b})` : this.lazy(a, b, n.right, 'J.either', t => `if J.T(${t}) then ${t} else`);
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
    const c = n.callee;
    if (n.optional) { const t = this.t(); return this.iife(`local ${t} = ${this.x(c)}; return if ${t} then ${t}(${this.args(n.arguments)}) else nil`); }
    if (c.type === 'MemberExpression' && !c.computed && c.object.type !== 'ThisExpression') {
      const o = c.object, p = c.property.name, a = this.args(n.arguments);
      if (o.name === 'Math') { if (p === 'round') return `math.floor(${a} + 0.5)`; if (p === 'max' || p === 'min' || MATH[p] || true) { const f = MATH[p] || `J.${p}`; return `${p === 'acos' || p === 'asin' ? 'math.' + p : f}(${a})`; } }
      if (o.name === 'Object' && p === 'assign' && !n.arguments.some(q => q.type === 'SpreadElement')) return `J.assign(${n.arguments.map((q, i) => i ? this.whole(q) : this.x(q)).join(', ')})`;
      if (o.name === 'Object') return `J.${{ assign: 'assign', fromEntries: 'fromEntries', keys: 'keys', values: 'vals', entries: 'entries', defineProperty: 'define', freeze: 'same' }[p] || this.bad(n)}(${a})`;
      if (o.name === 'Array') return `J.${{ isArray: 'isArray', from: 'from' }[p] || this.bad(n)}(${a})`;
      if (/^(Float|Int|Uint)\d+Array$/.test(o.name || '')) return `J.${p === 'from' ? 'from' : 'of'}(${a})`;
      if (o.name === 'JSON') return `J.${p}(${a})`; if (o.name === 'console') return `J.log(${a})`; if (o.name === 'Number') return `J.finite(${a})`;
      if (o.type === 'Super') return this.bad(n);
      if (BUILTIN.has(p) && !['v3', 'quat'].includes(o.name)) { const ob = this.gone(o); if (c.optional || this.chained(o)) { const t = this.t(); return this.iife(`local ${t} = ${ob}; return if ${t} then J.m_${p}(${t}${a ? ', ' + a : ''}) else nil`); } return `J.m_${p}(${ob}${a ? ', ' + a : ''})`; }
      if (c.optional || this.chained(o)) { const t = this.t(); return this.iife(`local ${t} = ${this.x(o)}; return if ${t} then ${t}.${p}(${a}) else nil`); }
      return `${this.member(c)}(${a})`;
    }
    const a = this.args(n.arguments), f = c.name;
    if (f === 'String') return `J.str(${a})`; if (f === 'Number') return `J.num(${a})`; if (f === 'Boolean') return `J.T(${a})`; if (f === 'isFinite') return `J.finite(${a})`; if (f === 'isNaN') return `J.nan(${a})`;
    return /Function/.test(c.type) ? `(${this.x(c)})(${a})` : `${this.x(c)}(${a})`;
  }
  // ---------------------------------------------------------------- functions
  fn(n, self) {
    const ps = [], pre = []; for (const p of n.params) {
      if (p.type === 'Identifier') ps.push(name(p.name)); else if (p.type === 'RestElement') { ps.push('...'); pre.push(`local ${name(p.argument.name)} = J.pack(...)`); }
      else if (p.type === 'AssignmentPattern' && p.left.type === 'Identifier') { const v = name(p.left.name); ps.push(v); pre.push(`if ${v} == nil then ${v} = ${this.x(p.right)} end`); }
      else { const t = this.t(); ps.push(t); if (p.type === 'AssignmentPattern') { pre.push(`if ${t} == nil then ${t} = ${this.x(p.right)} end`); pre.push(...this.unpack(p.left, t)); } else pre.push(...this.unpack(p, t)); }
    }
    if (self) ps.unshift('self'); const save = this.sw; this.sw = 0;
    const body = n.body.type === 'BlockStatement' ? this.block(n.body.body) : n.expression || true ? (/^(Assignment|Update)Expression$/.test(n.body.type) ? this.effect(n.body) + `; return ${n.body.left && n.body.left.type.endsWith('Pattern') ? 'nil' : this.x(n.body.left || n.body.argument)}` : 'return ' + this.x(n.body)) : ''; this.sw = save;
    return `function(${ps.join(', ')}) ${pre.concat(body).join('\n')} end`;
  }
  /** Names out of a list or an object: returns statements. set: into names that exist. */
  unpack(p, from, set = false) {
    const out = [], put = (q, v) => { if (q.type === 'AssignmentPattern') { const t = this.t(); out.push(`local ${t} = ${v}; if ${t} == nil then ${t} = ${this.x(q.right)} end`); return put(q.left, t); } if (q.type === 'Identifier') out.push(`${set === true || set && set.has(q.name) ? '' : 'local '}${name(q.name)} = ${v}`); else if (q.type === 'MemberExpression') out.push(`${this.x(q)} = ${v}`); else { const t = this.t(); out.push(`local ${t} = ${v}`); out.push(...this.unpack(q, t, set)); } };
    if (p.type === 'ArrayPattern') { if (set !== true && p.elements.length > 1 && p.elements.every(e => e && e.type === 'Identifier' && !(set && set.has(e.name)))) return [`local ${p.elements.map(e => name(e.name)).join(', ')} = ${p.elements.map((e, i) => `${from}[${i}]`).join(', ')}`]; p.elements.forEach((e, i) => { if (!e) return; if (e.type === 'RestElement') put(e.argument, `J.m_slice(${from}, ${i})`); else put(e, `${from}[${i}]`); }); }
    else { const used = []; for (const q of p.properties) { if (q.type === 'RestElement') { put(q.argument, `J.without(${from}, {${used.map(u => `[${str(u)}] = true`).join(', ')}})`); continue; } used.push(q.key.name); put(q.value, isId(q.key.name) ? `${from}.${q.key.name}` : `${from}[${str(q.key.name)}]`); } }
    return out;
  }
  // ---------------------------------------------------------------- statements
  assign(n) {
    if (n.left.type.endsWith('Pattern')) { if (n.left.type === 'ArrayPattern' && n.right.type === 'ArrayExpression' && n.left.elements.length === n.right.elements.length && !n.right.elements.some(e => e.type === 'SpreadElement')) return `${n.left.elements.map(e => this.x(e)).join(', ')} = ${n.right.elements.map(e => this.x(e)).join(', ')}`; const t = this.t(); return [`local ${t} = ${this.x(n.right)}`, ...this.unpack(n.left, t, true)].join('; '); }
    const l = n.left.type === 'MemberExpression' && !n.left.computed && n.left.property.name === 'length' ? null : this.x(n.left); if (l === null) return `J.cut(${this.x(n.left.object)}, ${this.x(n.right)})`; const op = n.operator;
    if (op === '=') { if (n.right.type === 'AssignmentExpression' && !n.right.left.type.endsWith('Pattern')) return `${this.assign(n.right)}; ${l} = ${this.x(n.right.left)}`; return `${l} = ${this.x(n.right)}`; }
    if (op === '||=') return `if not ${this.cond(n.left)} then ${l} = ${this.x(n.right)} end`; if (op === '&&=') return `if ${this.cond(n.left)} then ${l} = ${this.x(n.right)} end`; if (op === '??=') return `if ${l} == nil then ${l} = ${this.x(n.right)} end`;
    return `${l} = ${this.x({ type: 'BinaryExpression', operator: op.slice(0, -1), left: n.left, right: n.right, start: n.start, end: n.end })}`;
  }
  effect(n) {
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
  /** Functions are made known first, as in JavaScript, where they may be used above their place. */
  block(list, top = false) {
    const fns = list.map(s => s.type === 'ExportNamedDeclaration' ? s.declaration : s).filter(s => s && s.type === 'FunctionDeclaration'), late = new Set(), out = [];
    // Names used inside earlier functions but declared later need to exist first.
    const decl = []; list.forEach((s, i) => { const d = s.type === 'ExportNamedDeclaration' ? s.declaration : s; if (d && d.type === 'VariableDeclaration') for (const v of d.declarations) for (const q of names_(v.id)) decl.push([q, d.start]); });
    const text = this.src, first = {}; for (const [v, at] of decl) { const before = text.slice(list[0].start, at), fnText = fns.map(f => text.slice(f.start, f.end)).join('\n'); if (new RegExp(`(?<![\\w$])(?<!(?<!\\.\\.)\\.)${v.replace(/\$/g, '\\$')}(?![\\w$])`).test((top ? '' : before) + fnText) || top && new RegExp(`(?<![\\w$])(?<!(?<!\\.\\.)\\.)${v.replace(/\$/g, '\\$')}(?![\\w$'])`).test(before.replace(/\/\/.*|\/\*[^]*?\*\//g, ''))) first[v] = late.add(v); }
    // A function that calls itself by name also has to know it.
    for (const s of list) { const d = s.type === 'ExportNamedDeclaration' ? s.declaration : s; if (d && d.type === 'VariableDeclaration') for (const v of d.declarations) if (v.id.type === 'Identifier' && v.init && new RegExp(`(?<![\\w$])(?<!(?<!\\.\\.)\\.)${v.id.name}(?![\\w$])`).test(text.slice(v.init.start, v.init.end))) late.add(v.id.name); }
    const names = [...fns.map(f => name(f.id.name)), ...[...late].map(name)]; for (let i = 0; i < names.length; i += 40) out.push(`local ${names.slice(i, i + 40).join(', ')}`);
    for (const f of fns) out.push(`${name(f.id.name)} = ${this.fn(f)}`);
    for (const s of list) { const d = s.type === 'ExportNamedDeclaration' ? s.declaration : s; if (d && d.type === 'FunctionDeclaration') continue; const r = this.s(d || s, late); if (r) out.push(r); if (d && (d.type === 'ReturnStatement' || d.type === 'BreakStatement' || d.type === 'ContinueStatement')) break; }
    return out.join('\n');
  }
  body(n) { return n.type === 'BlockStatement' ? this.block(n.body) : this.block([n]); }
  s(n, late = new Set()) {
    switch (n.type) {
      case 'ImportDeclaration': case 'EmptyStatement': return '';
      case 'ExpressionStatement': return n.directive ? '' : this.effect(n.expression);
      case 'BlockStatement': return `do ${this.block(n.body)} end`;
      case 'VariableDeclaration': return n.declarations.map(d => { if (d.id.type === 'Identifier') { const v = name(d.id.name); return late.has(d.id.name) ? (d.init ? `${v} = ${this.x(d.init)}` : '') : `local ${v}${d.init ? ` = ${this.x(d.init)}` : ''}`; } const simple = d.init.type === 'Identifier', t = simple ? name(d.init.name) : this.t(); return [simple ? '' : `local ${t} = ${this.x(d.init)}`, ...this.unpack(d.id, t, late)].filter(Boolean).join('\n'); }).join('\n');
      case 'ReturnStatement': if (!n.argument) return 'return'; if (/^(AssignmentExpression|UnaryExpression)$/.test(n.argument.type) && n.argument.operator === 'void') return `${this.effect(n.argument.argument)}; return`; return `return ${this.x(n.argument)}`;
      case 'IfStatement': return `if ${this.cond(n.test)} then ${this.body(n.consequent)}${n.alternate ? n.alternate.type === 'IfStatement' ? '\nelse' + this.s(n.alternate) : `\nelse ${this.body(n.alternate)}\nend` : '\nend'}`;
      case 'WhileStatement': return `while ${this.cond(n.test)} do ${this.body(n.body)}\nend`;
      case 'DoWhileStatement': return `repeat ${this.body(n.body)}\nuntil not ${this.cond(n.test)}`;
      case 'BreakStatement': return 'break'; case 'ContinueStatement': return 'continue';
      case 'ThrowStatement': return `error(${this.x(n.argument)})`;
      case 'TryStatement': { const t = this.t(), b = this.block(n.block.body), c = n.handler ? this.block(n.handler.body.body) : '', p = n.handler?.param; return `local ${t}, ${t}e = pcall(function() ${b} end)\nif not ${t} then ${p ? `local ${name(p.name)} = ${t}e ` : ''}${c} end${/return/.test(b) ? `\nif ${t} and ${t}e ~= nil then return ${t}e end` : ''}`; }
      case 'ForStatement': return this.loop(n);
      case 'ForOfStatement': { const v = n.left.declarations[0].id, l = this.gone(n.right), t = v.type === 'Identifier' ? name(v.name) : this.t(); return `for _, ${t} in J.each(${l}) do ${v.type === 'Identifier' ? '' : this.unpack(v, t).join('\n') + '\n'}${this.body(n.body)}\nend`; }
      case 'ForInStatement': return `for _, ${name(n.left.declarations[0].id.name)} in J.each(J.keys(${this.x(n.right)})) do ${this.body(n.body)}\nend`;
      case 'SwitchStatement': { const t = this.t(); let out = `local ${t} = ${this.x(n.discriminant)}\n`, tests = [], open = false, last = ''; for (const c of n.cases) { if (c.test) tests.push(`${t} == ${this.x(c.test)}`); else tests = null; if (!c.consequent.length) continue; const l = c.consequent.filter(s => s.type !== 'BreakStatement'), b = this.block(l); if (tests) { out += `${open ? 'else' : ''}if ${tests.join(' or ')} then ${b}\n`; open = true; } else last = b; tests = []; } return out + (last ? `else ${last}\n` : '') + 'end'; }
      case 'ClassDeclaration': return this.cls(n);
      default: return this.bad(n);
    }
  }
  cls(n) {
    const C = name(n.id.name), m = n.body.body, make = m.find(q => q.kind === 'constructor'), rest = m.filter(q => q.kind === 'method');
    return `local ${C} = {}\n${C}.new = function(...) local self = {}\n${rest.map(q => `self.${q.key.name} = function(...) return ${C}.${q.key.name}(self, ...) end`).join('\n')}\n${make ? `${C}.make(self, ...)` : ''}\nreturn self end\n${make ? `${C}.make = ${this.fn(make.value, true)}\n` : ''}${rest.map(q => `${C}.${q.key.name} = ${this.fn(q.value, true)}`).join('\n')}`;
  }
  loop(n) {
    const i = n.init, d = i && i.type === 'VariableDeclaration' ? i.declarations : null, v = d && d[0].id.name, T = n.test, U = n.update, code = this.src.slice(n.body.start, n.body.end);
    if (d && d.length === 1 && T && T.type === 'BinaryExpression' && T.left.name === v && ['<', '<=', '>', '>='].includes(T.operator) && U && (U.type === 'UpdateExpression' || U.type === 'AssignmentExpression' && /^[+-]=$/.test(U.operator) && U.right.type === 'Literal') && !new RegExp(`(?<![\\w.])${v}\\s*([+\\-*/]?=[^=]|\\+\\+|--)|(\\+\\+|--)${v}`).test(code) && !/\.(push|splice|pop|shift)\(/.test(code) && !(T.right.type === 'Identifier' && new RegExp(`(?<![\\w.])${T.right.name}\\s*([+\\-*/]?=[^=]|\\+\\+|--)`).test(code))) {
      const st = U.type === 'UpdateExpression' ? 1 : U.right.value, by = (U.operator[0] === '-' ? -1 : 1) * st, end = this.x(T.right), lim = T.operator.length === 2 ? end : Number.isInteger(by) ? (by > 0 ? `J.under(${end})` : `J.over(${end})`) : `${end} ${by > 0 ? '-' : '+'} 1e-12`;
      return `for ${name(v)} = ${this.x(d[0].init)}, ${/^\d+$/.test(end) && T.operator === '<' ? end - 1 : lim}${by === 1 ? '' : ', ' + by} do ${this.body(n.body)}\nend`;
    }
    const f = this.t(), up = U ? this.effect(U) : ''; return `do ${i ? (d ? this.s(i) : this.effect(i)) : ''}\nlocal ${f} = false\nwhile true do\nif ${f} then ${up} end\n${f} = true\n${T ? `if not ${this.cond(T)} then break end\n` : ''}do ${this.body(n.body)} end\nend end`;
  }
  file_(src) {
    // Real skaters' names stay out of the Roblox game: their pages, their goals, and who made up which trick.
    if (this.file === 'rules/skaters.js') src = 'export const NOTE = "", SKATERS = [], HAWK = null;';
    if (this.file === 'rules/challenges.js') src = src.replace(/^const L = \(id, who[^\n]*\n/m, '').replace(/^\/\/ Tributes[^\n]*\n/m, '').replace(/^L\('[^\n]*\n/gm, '');
    if (this.file === 'rules/tricks.js') src = src.replace(/"(by|year|source|note|about|first)":("(?:[^"\\]|\\.)*"|\d+|null),?/g, '').replace(/,}/g, '}');
    this.src = src; const a = acorn.parse(src, { ecmaVersion: 2023, sourceType: 'module' }), head = ['--!native', '--!optimize 2', '-- Made by tools/to-luau.mjs from js/' + this.file + '. Change that file, not this one.', `local J = require(${this.need('js')})`], ex = [];
    const ring = ringOf(this.file), declared = new Set(), own = p => { if (!p) return; if (p.type === 'Identifier') declared.add(p.name); else if (p.type === 'ArrayPattern') p.elements.forEach(own); else if (p.type === 'ObjectPattern') p.properties.forEach(q => own(q.value || q.argument)); else own(p.left || p.argument); };
    const walk = n => { if (!n || typeof n !== 'object') return; if (Array.isArray(n)) return n.forEach(walk); if (n.type === 'VariableDeclarator') own(n.id); if (n.params) n.params.forEach(own); if (n.type === 'FunctionDeclaration') own(n.id); for (const k in n) if (n[k] && typeof n[k] === 'object') walk(n[k]); }; if (ring.length) walk(a.body);
    for (const n of a.body) {
      const from = n.source && path.posix.normalize(path.posix.join(path.posix.dirname(this.file), n.source.value)).replace(/\.js$/, '');
      if (n.type === 'ImportDeclaration' && ring.includes(from + '.js')) { const t = this.t(); head.push(`local ${t} = require(${this.need('links')})("${from}")`); for (const s of n.specifiers) { if (s.type === 'ImportNamespaceSpecifier') { head.push(`local ${name(s.local.name)} = ${t}`); continue; } if (declared.has(s.local.name)) this.bad(n, 'a local name hides ' + s.local.name); this.live.set(s.local.name, `${t}.${s.imported.name}`); } continue; }
      if (from && n.type === 'ImportDeclaration') for (const g of ringOf(from + '.js').length ? ORDER.filter(g => ringOf(from + '.js').includes(g) && g !== from + '.js') : []) head.push(`require(${this.need(g.slice(0, -3))})`);
      if (n.type === 'ImportDeclaration') { const t = this.t(); head.push(`local ${t} = require(${this.need(from)})`); for (const s of n.specifiers) head.push(s.type === 'ImportNamespaceSpecifier' ? `local ${name(s.local.name)} = ${t}` : `local ${name(s.local.name)} = ${t}.${s.imported?.name || 'default'}`); }
      if (n.type === 'ExportNamedDeclaration') { if (n.source) { const t = this.t(); head.push(`local ${t} = require(${this.need(from)})`); for (const s of n.specifiers) ex.push(`${s.exported.name} = ${t}.${s.local.name}`); } else if (n.declaration) { const D = n.declaration; if (D.type === 'VariableDeclaration') for (const v of D.declarations) for (const q of v.id.type === 'Identifier' ? [v.id] : v.id.type === 'ObjectPattern' ? v.id.properties.map(p => p.value) : v.id.elements) ex.push(`${q.name} = ${name(q.name)}`); else ex.push(`${D.id.name} = ${name(D.id.name)}`); } else for (const s of n.specifiers) ex.push(`${s.exported.name} = ${name(s.local.name)}`); }
    }
    if (ring.length) return [...head, this.block(a.body.filter(n => n.type !== 'ImportDeclaration' && !(n.type === 'ExportNamedDeclaration' && !n.declaration)), true), `local out = require(${this.need('links')})("${this.file.slice(0, -3)}")`, ...ex.map(e => 'out.' + e), 'return out'].join('\n') + '\n';
    const list = a.body.filter(n => n.type !== 'ImportDeclaration' && !(n.type === 'ExportNamedDeclaration' && !n.declaration));
    return [...head, this.block(list, true), `return {${ex.join(', ')}}`].join('\n') + '\n';
  }
  need(p) { const up = this.file.split('/').length; return 'script' + '.Parent'.repeat(up) + p.split('/').map(q => q === 'index' ? '.main' : /^\w+$/.test(q) ? '.' + q : `[${str(q)}]`).join(''); }
}
const only = process.argv[2]; let n = 0;
for (const f of FILES) { if (only && !f.includes(only)) continue; const m = new Maker(f), out = path.join(OUT, f.replace(/index\.js$/, 'main.js').replace(/\.js$/, '.luau')); fs.mkdirSync(path.dirname(out), { recursive: true }); fs.writeFileSync(out, m.file_(fs.readFileSync(path.join(JS, f), 'utf8'))); n++; }
console.log(n + ' files turned into Luau');
