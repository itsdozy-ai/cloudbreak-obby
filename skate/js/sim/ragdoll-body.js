// What the falling body is made of: 17 stiff parts with the weight of real ones (72 kg together),
// the joints between them with how far a person can bend, and the round shapes that touch things.
import { v3, quat, PI } from '../core/math.js';
import { B, REST } from '../core/rig.js';

const DEG = PI / 180;
const at = (a, b, t) => v3.lerp(REST[B[a]], REST[B[b]], t);

/** The parts, named after the bone they carry. Collar bones, fingers, thumbs and toes only follow. */
export const PARTS = ['hips', 'spine', 'chest', 'neck', 'head', 'armL', 'foreL', 'handL', 'armR', 'foreR', 'handR', 'thighL', 'shinL', 'footL', 'thighR', 'shinR', 'footR'];
export const P = Object.fromEntries(PARTS.map((n, i) => [n, i]));
/** Which sort of part this is, for sounds and dust. */
export const KIND = PARTS.map(n => ({ hips: 'hips', spine: 'back', chest: 'chest', neck: 'head', head: 'head', arm: 'arm', fore: 'arm', hand: 'hand', thigh: 'leg', shin: 'leg', foot: 'foot' })[n.replace(/[LR]$/, '')]);

const mir = p => [-p[0], p[1], p[2]];
const both = (list, name) => list.flatMap(e => [[name + 'L', ...e], [name + 'R', mir(e[0]), e[1], e[2]]]);
const HAND = v3.norm(v3.sub(REST[B.fingersL], REST[B.handL]));
const alongHand = d => v3.mad(REST[B.handL], HAND, d);
const FOOT = REST[B.footL];
const underFoot = (x, y, z) => [FOOT[0] + x, y, FOOT[2] + z];

// Balls that cover the body: part, middle (rest pose), radius, grip. Close enough together that a rail
// or the edge of a step cannot slip in between.
const SHOE = 0.75, CLOTH = 0.5, SKIN = 0.6;
const cover = [
  ['hips', [0.085, 0.960, -0.005], 0.105, CLOTH], ['hips', [-0.085, 0.960, -0.005], 0.105, CLOTH], ['hips', [0.06, 0.905, -0.035], 0.095, CLOTH], ['hips', [-0.06, 0.905, -0.035], 0.095, CLOTH],
  ['spine', [0.055, 1.10, -0.005], 0.108, CLOTH], ['spine', [-0.055, 1.10, -0.005], 0.108, CLOTH], ['spine', [0.06, 1.19, -0.01], 0.108, CLOTH], ['spine', [-0.06, 1.19, -0.01], 0.108, CLOTH],
  ['chest', [0.075, 1.29, -0.015], 0.112, CLOTH], ['chest', [-0.075, 1.29, -0.015], 0.112, CLOTH], ['chest', [0.085, 1.38, -0.015], 0.108, CLOTH], ['chest', [-0.085, 1.38, -0.015], 0.108, CLOTH],
  ['chest', [0.165, 1.435, -0.018], 0.062, CLOTH], ['chest', [-0.165, 1.435, -0.018], 0.062, CLOTH],
  ['neck', [0, 1.550, -0.015], 0.056, SKIN],
  ['head', [0, 1.700, 0.000], 0.100, SKIN], ['head', [0, 1.640, 0.045], 0.068, SKIN], ['head', [0.070, 1.675, 0.000], 0.050, SKIN], ['head', [-0.070, 1.675, 0.000], 0.050, SKIN], // the last two: headphones
  ...both([[at('armL', 'foreL', 0.3), 0.052, CLOTH], [at('armL', 'foreL', 0.65), 0.047, CLOTH], [at('armL', 'foreL', 1), 0.042, CLOTH]], 'arm'),
  ...both([[at('foreL', 'handL', 0.3), 0.042, SKIN], [at('foreL', 'handL', 0.62), 0.037, SKIN], [at('foreL', 'handL', 0.93), 0.032, SKIN]], 'fore'),
  ...both([[alongHand(0.055), 0.030, SKIN], [alongHand(0.105), 0.024, SKIN], [alongHand(0.145), 0.020, SKIN]], 'hand'),
  ...both([[at('thighL', 'shinL', 0.14), 0.086, CLOTH], [at('thighL', 'shinL', 0.4), 0.080, CLOTH], [at('thighL', 'shinL', 0.64), 0.072, CLOTH], [at('thighL', 'shinL', 0.85), 0.064, CLOTH]], 'thigh'),
  ...both([[at('shinL', 'footL', 0.01), 0.058, CLOTH], [at('shinL', 'footL', 0.2), 0.057, CLOTH], [at('shinL', 'footL', 0.4), 0.055, CLOTH], [at('shinL', 'footL', 0.6), 0.049, CLOTH], [at('shinL', 'footL', 0.8), 0.044, CLOTH]], 'shin'),
  ...both([[underFoot(0, 0.043, -0.042), 0.043, SHOE], [underFoot(0.004, 0.048, 0.03), 0.047, SHOE], [underFoot(0.022, 0.037, 0.105), 0.037, SHOE], [underFoot(-0.012, 0.037, 0.110), 0.037, SHOE], [underFoot(0.008, 0.034, 0.160), 0.034, SHOE]], 'foot'),
];

// Part: middle of the weight, weight, direction it is long in, half-length-ish and thickness for how hard it is to turn.
const make = (mid, mass, axis, len, thick) => ({ mid, mass, axis, along: mass * thick * thick * 0.5, across: mass * (len * len / 12 + thick * thick * 0.25) });
const limb = (a, b, t, mass, len, thick) => make(at(a, b, t), mass, v3.norm(v3.sub(REST[B[b]], REST[B[a]])), len, thick);
const mass = {
  hips: make([0, 0.945, -0.01], 9.5, [0, 1, 0], 0.22, 0.17), spine: make([0, 1.15, -0.01], 11, [0, 1, 0], 0.22, 0.15), chest: make([0, 1.36, -0.012], 12.5, [0, 1, 0], 0.28, 0.17),
  neck: make([0, 1.545, -0.015], 1.4, [0, 1, 0], 0.22, 0.13), head: make([0, 1.690, 0.008], 4.6, [0, 1, 0], 0.24, 0.10),
  // hands, feet and thin limbs turn a little harder than real ones: calmer, and nobody can see it
  armL: limb('armL', 'foreL', 0.45, 2.1, 0.30, 0.075), foreL: limb('foreL', 'handL', 0.45, 1.3, 0.27, 0.07), handL: make(alongHand(0.075), 0.55, HAND, 0.22, 0.10),
  thighL: limb('thighL', 'shinL', 0.43, 9.0, 0.44, 0.10), shinL: limb('shinL', 'footL', 0.43, 3.3, 0.43, 0.08), footL: make(underFoot(0.008, 0.045, 0.045), 1.15, [0, 0, 1], 0.30, 0.10),
};
export const MID = PARTS.map(n => { const o = mass[n] || mass[n.slice(0, -1) + 'L'], r = n.endsWith('R'); return r ? mir(o.mid) : o.mid; });
export const MASS = PARTS.map(n => (mass[n] || mass[n.slice(0, -1) + 'L']).mass);

export const balls = cover.map(([part, p, r, grip]) => ({ body: P[part], at: v3.sub(p, MID[P[part]]), r, grip }));
export const bodies = PARTS.map((n, i) => {
  const o = mass[n] || mass[n.slice(0, -1) + 'L'];
  return { mass: o.mass, along: o.along, across: o.across, axis: n.endsWith('R') ? mir(o.axis) : o.axis, reach: Math.max(...balls.filter(b => b.body === i).map(b => v3.len(b.at) + b.r)) };
});

// ---- joints ----
// `axis`: where the part points in the rest pose. `centre`: the middle of its range, seen from its parent.
// `u` and `w`: the two ways it bends away from the centre (+ about u, + about w). `lim`: how far, in degrees:
// [u-, u+, w-, w+, twist-, twist+]. `box`: a hinge, both bends count on their own.
// `most`: the strongest its muscles can turn it (newton metres).
const joint = (child, parent, pivot, axis, o) => {
  axis = v3.norm(axis);
  const centre = v3.norm(o.centre || axis), u = v3.norm(v3.flat(o.u, centre)), w = v3.cross(centre, u);
  // `turn` is how the part is twisted at the centre of its range compared to the shortest way there
  const ref = quat.mul(quat.axis(centre, (o.turn || 0) * DEG), quat.between(axis, centre));
  return { name: child, child: P[child], parent: P[parent], anchor: v3.sub(pivot, MID[P[parent]]), out: v3.sub(pivot, MID[P[child]]), axis, centre, u, w, ref, lim: o.lim.map(d => d * DEG), box: !!o.box, most: o.most };
};
const up = [0, 1, 0];
const list = [
  // back: u=+X bends forward, w=centre x u = -Z: + leans to the right... the range is the same both ways
  joint('spine', 'hips', REST[B.spine], up, { u: [1, 0, 0], lim: [-18, 42, -20, 20, -18, 18], most: 160 }),
  joint('chest', 'spine', REST[B.chest], up, { u: [1, 0, 0], lim: [-16, 34, -18, 18, -24, 24], most: 150 }),
  joint('neck', 'chest', REST[B.neck], up, { u: [1, 0, 0], lim: [-28, 32, -22, 22, -38, 38], most: 32 }),
  joint('head', 'neck', REST[B.head], up, { u: [1, 0, 0], lim: [-26, 24, -18, 18, -34, 34], most: 28 }),
];
for (const s of ['L', 'R']) {
  const k = s === 'L' ? 1 : -1, m = p => [p[0] * k, p[1], p[2]], b = n => REST[B[n + s]], way = (a, c) => v3.sub(b(c), b(a));
  // On the right side a turn about u keeps its sign (u is mirrored to match), w and twist change theirs.
  const lim = l => k > 0 ? l : [l[0], l[1], -l[3], -l[2], -l[5], -l[4]];
  const arm = way('arm', 'fore'), fore = way('fore', 'hand'), hand = way('hand', 'fingers'), thigh = way('thigh', 'shin'), shin = way('shin', 'foot'), foot = way('foot', 'toe');
  // Shoulder: the middle of its range is out to the side and forward. u: about the axis that lifts the arm.
  list.push(joint('arm' + s, 'chest', b('arm'), arm, { centre: m([0.80, -0.12, 0.58]), u: m([-0.58, 0, 0.80]).map((x, i) => i === 1 ? x : x * k), lim: lim([-88, 88, -104, 82, -75, 85]), most: 62 }));
  // Elbow: a hinge that takes the lower arm forward. Its twist is part of turning the palm.
  list.push(joint('fore' + s, 'arm' + s, b('fore'), fore, { u: v3.cross(fore, [0, 0, 1]), lim: lim([-7, 138, -3, 3, -56, 56]), box: true, most: 46 }));
  list.push(joint('hand' + s, 'fore' + s, b('hand'), hand, { u: [0, 0, 1], lim: lim([-68, 68, -28, 28, -56, 56]), most: 9 }));
  // Hip: u lifts the knee forward, w closes the legs (- spreads them).
  list.push(joint('thigh' + s, 'hips', b('thigh'), thigh, { centre: thigh, u: [-1, 0, 0], lim: lim([-18, 118, -48, 20, -38, 32]), most: 190 }));
  // Knee: a hinge that takes the lower leg back.
  list.push(joint('shin' + s, 'thigh' + s, b('shin'), shin, { u: v3.cross(shin, [0, 0, -1]), lim: lim([-3, 142, -3, 3, -10, 10]), box: true, most: 150 }));
  list.push(joint('foot' + s, 'shin' + s, b('foot'), foot, { u: [1, 0, 0], lim: lim([-24, 44, -16, 16, -16, 16]), most: 60 }));
}
export const joints = list;
export const J = Object.fromEntries(joints.map((j, i) => [j.name, i]));

// ---- body against itself ----
const cap = (part, from, to, r) => ({ body: P[part], from: v3.sub(from, MID[P[part]]), to: v3.sub(to, MID[P[part]]), r });
const caps = {
  hips: cap('hips', [-0.07, 0.945, -0.01], [0.07, 0.945, -0.01], 0.105), spine: cap('spine', [-0.05, 1.15, -0.01], [0.05, 1.15, -0.01], 0.11),
  chest: cap('chest', [-0.075, 1.34, -0.014], [0.075, 1.34, -0.014], 0.115), head: cap('head', [0, 1.66, 0.01], [0, 1.70, 0.0], 0.098),
};
for (const s of ['L', 'R']) {
  const f = s === 'L' ? x => x : mir;
  caps['arm' + s] = cap('arm' + s, f(at('armL', 'foreL', 0.6)), f(REST[B.foreL]), 0.040); caps['fore' + s] = cap('fore' + s, f(REST[B.foreL]), f(at('foreL', 'handL', 0.95)), 0.036);
  caps['hand' + s] = cap('hand' + s, f(alongHand(0.03)), f(alongHand(0.14)), 0.024);
  caps['thigh' + s] = cap('thigh' + s, f(at('thighL', 'shinL', 0.35)), f(at('thighL', 'shinL', 0.95)), 0.064); caps['shin' + s] = cap('shin' + s, f(at('shinL', 'footL', 0.03)), f(at('shinL', 'footL', 0.95)), 0.046);
  caps['foot' + s] = cap('foot' + s, f(underFoot(0, 0.045, -0.04)), f(underFoot(0.006, 0.04, 0.15)), 0.040);
}
const no = [];
for (const s of ['L', 'R']) {
  const o = s === 'L' ? 'R' : 'L';
  for (const t of ['chest', 'spine', 'hips', 'head']) no.push(['fore' + s, t], ['hand' + s, t]);
  no.push(['arm' + s, 'spine'], ['arm' + s, 'chest'], ['arm' + s, 'head'], ['thigh' + s, 'chest'], ['thigh' + s, 'head'], ['shin' + s, 'head'], ['shin' + s, 'chest'], ['foot' + s, 'hips']);
  for (const t of [s, o]) no.push(['fore' + s, 'thigh' + t], ['hand' + s, 'thigh' + t], ['fore' + s, 'shin' + t], ['hand' + s, 'shin' + t]);
  no.push(['shin' + s, 'thigh' + o], ['foot' + s, 'shin' + o]);
}
no.push(['thighL', 'thighR'], ['shinL', 'shinR'], ['footL', 'footR'], ['foreL', 'foreR'], ['handL', 'handR'], ['handL', 'foreR'], ['handR', 'foreL']);
export const pairs = no.map(([a, b]) => ({ a: caps[a], b: caps[b] }));
export const capsules = caps;
