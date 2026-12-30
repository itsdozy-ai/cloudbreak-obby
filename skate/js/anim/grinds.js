// Grinds and slides. How the board lies on the edge comes from the trick's data (contact, yaw, pitch, tilt);
// here is the body for each: where the weight is, which leg is straight, where the shoulders open to.
// The frame's origin is where the board touches the edge, +Z along it.
import { v3, clamp, smooth } from '../core/math.js';
import { fig, mix, toward, nudge } from './figure.js';
import { seat, twistWith, balancing, feetUnder, onBoard, REST_ON } from './seat.js';
import { hold } from './grabs.js';
import { lie } from './holds.js';
import { handTurn } from './deck.js';

const BASE = fig({ hipH: 0.70, hipFwd: 18, chFwd: 21, chYaw: -50, fOut: 0.41, fUp: -0.14, fFwd: 0.10, bOut: 0.41, bUp: -0.12, bFwd: 0.02, fElb: 0.1, bElb: 0.1, lkDown: 20, ffZ: 0.17, bfZ: -0.25 });
const BACK = { bfZ: -0.325, ffZ: 0.16, hipZ: -0.02 }, NOSE = { ffZ: 0.315, bfZ: -0.20, ffYaw: -58 };

export const GRINDS = {
  '50-50-grind': {},
  '5-0-grind': { ...BACK, hipH: 0.68, chFwd: 16, fUp: -0.02, bUp: -0.10, w: 0.12 },
  nosegrind: { ...NOSE, hipH: 0.66, chFwd: 27, chSide: -5, bUp: 0.02, w: 0.88 },
  'smith-grind': { bfZ: -0.27, ffZ: 0.215, hipH: 0.62, hipFwd: 22, chFwd: 27, chSide: -2, hipSide: 4, fUp: -0.20, bUp: 0.02, bOut: 0.44, bfKnee: 14, w: 0.18 },
  'feeble-grind': { bfZ: -0.28, ffZ: 0.21, hipH: 0.64, chFwd: 24, fUp: -0.10, bUp: 0.0, bfKnee: 12, w: 0.2 },
  'crooked-grind': { ...NOSE, hipH: 0.61, chFwd: 31, hipFwd: 24, chSide: -6, bUp: 0.08, bOut: 0.44, fUp: -0.18, ffKnee: 14, w: 0.86 },
  'overcrook-grind': { ...NOSE, hipH: 0.61, chFwd: 26, hipFwd: 20, chSide: -5, bUp: 0.08, bOut: 0.44, ffKnee: 14, w: 0.86 },
  'salad-grind': { ...BACK, hipH: 0.66, chFwd: 15, fUp: 0.04, w: 0.12 },
  'suski-grind': { ...BACK, hipH: 0.65, chFwd: 20, fUp: 0.0, w: 0.12 },
  'losi-grind': { ffZ: 0.24, bfZ: -0.24, hipH: 0.62, chFwd: 22, chSide: 4, fUp: 0.0, ffKnee: 16, w: 0.8 },
  'willy-grind': { ffZ: 0.24, bfZ: -0.24, hipH: 0.62, chFwd: 27, chSide: 4, fUp: 0.0, ffKnee: 16, w: 0.8 },
  'layback-grind': { ...BACK, hipH: 0.40, hipFwd: -10, chFwd: -26, chYaw: -40, chSide: 22, hipZ: -0.10, fUp: 0.10, fOut: 0.40, w: 0.1 },
  'one-foot-nosegrind': { ...NOSE, hipH: 0.72, chFwd: 26, w: 0.92, bUp: 0.05, bfOn: 0 },
  boardslide: { hipH: 0.60, hipFwd: 24, chFwd: 24, fOut: 0.44, bOut: 0.44, fUp: -0.06, bUp: -0.04, ffZ: 0.20, bfZ: -0.24, w: 0.5 },
  noseslide: { ...NOSE, hipH: 0.62, hipFwd: 24, chFwd: 26, bUp: 0.0, w: 0.74 },
  tailslide: { ...BACK, ffZ: 0.17, hipH: 0.60, hipFwd: 24, chFwd: 26, fUp: -0.02, w: 0.26 },
  bluntslide: { bfZ: -0.325, ffZ: 0.14, hipH: 0.60, hipFwd: 28, chFwd: 30, fUp: -0.02, bUp: 0.02, w: 0.22 },
  'noseblunt-slide': { ffZ: 0.325, bfZ: -0.14, hipH: 0.60, hipFwd: 28, chFwd: 32, fUp: -0.06, bUp: 0.06, w: 0.78 },
  darkslide: { hipH: 0.62, hipFwd: 22, chFwd: 24, fOut: 0.46, bOut: 0.46, fUp: 0.02, bUp: 0.04, w: 0.5 },
  'primo-slide': { hipH: 0.68, hipFwd: 16, chFwd: 20, fOut: 0.46, bOut: 0.46, fUp: 0.0, bUp: 0.02, ffZ: 0.17, bfZ: -0.17, w: 0.5 },
  'coco-slide': { hipH: 0.62, hipFwd: 18, chFwd: 22, fOut: 0.46, bOut: 0.46, fUp: 0.04, bUp: 0.02, ffZ: 0.17, bfZ: -0.17, w: 0.5 },
  'casper-slide': { hipH: 0.72, hipFwd: 14, chFwd: 20, fOut: 0.44, bOut: 0.44, fUp: -0.02, bUp: 0.0 },
  'crail-slide': { ...BACK, ffZ: 0.20, hipH: 0.50, hipFwd: 36, chFwd: 60, fUp: 0.16, fFwd: -0.10, w: 0.35 },
  bertslide: { hipH: 0.34, hipFwd: 40, chFwd: 48, chSide: 0, ffZ: 0.20, bfZ: -0.24, fUp: 0.02, w: 0.45 },
  'layback-slide': { hipX: 0.24, hipZ: -0.12, hipH: 0.52, hipFwd: 0, ffKnee: 30, bfKnee: -50, chFwd: -8, chSide: 24, fUp: 0.10, w: 0.3 },
};
const SAME = { hurricane: 'feeble-grind', sugarcane: 'smith-grind', barley: 'willy-grind', bennett: 'willy-grind' };
export function grindPose(def) {
  const id = def.move.pose && def.move.pose !== def.id ? def.move.pose : def.id, m = def.move;
  if (GRINDS[id]) return id;
  for (const k in SAME) if (id.startsWith(k)) return SAME[k];
  if (/50-50/.test(id)) return '50-50-grind'; if (/boardslide|lipslide|natas/.test(id)) return 'boardslide'; if (/tailslide/.test(id)) return 'tailslide';
  return m.contact === 'nose' ? 'noseslide' : m.contact === 'tail' ? 'tailslide' : m.contact === 'middle' ? 'boardslide' : m.contact === 'front-truck' ? 'nosegrind' : m.contact === 'back-truck' ? '5-0-grind' : '50-50-grind';
}

export function grinding(P, K) {
  const S = K.S, g = S.grind; if (S.modeT < 0.25) K.rate = 21; mix(BASE, BASE, 1, P); if (!g?.def) return;
  const m = g.def.move, id = grindPose(g.def), side = (g.side || 1) * K.mx, t = g.t ?? S.modeT;
  if (id === 'coffin-50-50' || /coffin/.test(g.def.id)) { seat(P, REST_ON['both-trucks'], 0, 0, 0, {}); lie(P, K); return; }
  const { w = 0.5, ...body } = GRINDS[id]; toward(P, body, 1);
  // Yaw: + the front end goes over to the far side of the edge. The edge is on his `side`.
  const yaw = (m.yaw ?? (m.angle || 0) * (m.over === 'near' ? -1 : 1)) * side, over = m.over === 'near' ? 1 : -1;
  const nose = (m.pitch || 0) + Math.sin(K.time * 2.3) * 0.8, tilt = (m.tilt || 0) >= 60 ? m.tilt : (m.tilt || 0) * over * side;
  const blunt = Math.abs(m.pitch || 0) > 35, c = m.contact === 'edge' ? [-0.105, 0.09, 0] : blunt ? REST_ON[m.contact === 'nose' ? 'noseblunt' : 'blunt'] : REST_ON[m.contact] || REST_ON['both-trucks'];
  twistWith(P, yaw, Math.abs(yaw) > 60 ? 0.84 : 0.55, Math.abs(yaw) > 60 ? (yaw > 0 ? 0.50 : 0.40) : 0.2);
  if (id === 'casper-slide') { seat(P, REST_ON.tailtip, yaw, nose, 180, { w: 0.2, pull: 0.2 }); casperFeet(P, K); }
  else if (id === 'darkslide') { P.ffZ = 0.29; P.bfZ = -0.29; seat(P, c, yaw, nose, 180, { w: 0.5 }); feetUnder(K, { z: 0.29, yaw: -70 }, { z: -0.29, yaw: -88 }); }
  else if (id === 'primo-slide' || id === 'coco-slide') { seat(P, c, yaw, id === 'coco-slide' ? 12 : 0, m.tilt || 90, { w: 0.5, pull: 0.2 }); edgeFeet(P, K); }
  else seat(P, c, yaw, nose, tilt, { w, pull: 0.55 });
  P.lkYaw = clamp(-4, P.chYaw - 76, P.chYaw + 76); // eyes down the rail
  if (K.ct < 0) P.lkYaw = clamp(-172, P.chYaw - 76, P.chYaw + 76);
  // Sinks into it on contact.
  nudge(P, { hipH: -0.13, chFwd: 8, fUp: 0.08, bUp: 0.08 }, smooth(0, 0.07, t) * (1 - smooth(0.10, 0.45, t)));
  if (id === 'one-foot-nosegrind') Object.assign(P, { bpX: 0.02, bpY: P.hipH + 0.105 - 0.42, bpZ: P.hipZ - 0.66, bpYaw: -70, bpDown: 30 });
  if (id === 'crail-slide') hold(K, 1, 'nose', 0, { open: 0.6 });
  if (id === 'layback-grind' || id === 'layback-slide') press(K, 1, [0.30, id === 'layback-grind' ? 0.02 : 0.0, -0.62]);
  if (id === 'bertslide') press(K, 1, [-0.46, 0, -0.08 + (yaw > 0 ? 0.5 : -0.5) * 0.2]);
  balancing(P, K, 'x');
}

/** A hand flat on something, in the rider's frame. */
export function press(K, i, p, q) {
  K.post(C => { const h = C.hand[i]; h.on = 0; h.plant = 1; h.turn = 1; h.free.p = [p[0], p[1] + 0.035, p[2]]; h.free.q = q || flatHand(C, i, p); h.curl = 4; h.flex = 0; });
}
/** Palm down, fingers pointing away from the body. */
const flatHand = (C, i, p) => { const d = v3.sub(p, C.hips.p); return handTurn(v3.norm([d[0], 0, d[2]]), [0, -1, 0], !i); };

/** Casper: the back shoe stands on the underside of the tail, the front one hooks under the nose half and holds it up. */
export function casperFeet(P, K) {
  feetUnder(K, null, { z: -0.30, yaw: -84 });
  P.ffOn = 0;
  K.post(C => { const a = onBoard(C, [0, 0.105, 0.10]), f = C.foot[0]; f.free.p = [a[0] + 0.03, a[1] - 0.015, a[2]]; f.plant = 0.5; });
  P.fpYaw = -84; P.fpDown = -8;
}
/** Board on its side: both shoes across the upper edge. */
export function edgeFeet(P, K) {
  P.ffOn = 0; P.bfOn = 0; P.fpYaw = P.bdYaw - 74; P.bpYaw = P.bdYaw - 88; P.fpDown = P.bpDown = 0; P.fpRoll = P.bpRoll = 0;
  K.post(C => { for (const [i, z] of [[0, P.ffZ], [1, P.bfZ]]) { const a = onBoard(C, [Math.sign(Math.sin(P.bdRoll * Math.PI / 180)) * 0.105, 0.085, z]), y = (i ? P.bpYaw : P.fpYaw) * Math.PI / 180; const f = C.foot[i]; f.free.p = [a[0] - Math.sin(y) * 0.05, a[1] + 0.094, a[2] - Math.cos(y) * 0.05]; } });
}
