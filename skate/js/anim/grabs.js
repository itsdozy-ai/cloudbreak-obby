// Grabs. Each has a figure (what the body does: the tweak) on top of the jump, and a hand that really holds the board.
import { clamp, smooth, lerp } from '../core/math.js';
import { toward } from './figure.js';
import { handOnEdge } from './deck.js';

// The hand that is not holding is up and out for balance.
const FRONT_UP = { fOut: 0.39, fUp: 0.17, fFwd: 0.04, fElb: 0.2 }, BACK_UP = { bOut: 0.39, bUp: 0.20, bFwd: -0.04, bElb: 0.2 };
const TUCK = { hipH: 0.485, hipFwd: 36, chFwd: 46, bdY: 0.05, lkDown: 28, ffHeel: 0, bfHeel: 0, ffZ: 0.18, bfZ: -0.245, ffKnee: 14, bfKnee: 14 };
const back = (more) => ({ ...TUCK, ...FRONT_UP, ...more }), front = (more) => ({ ...TUCK, ...BACK_UP, ...more });
// Knees point down, shins and board swing up behind him, back arched.
const ARCH = { hipH: 0.62, hipFwd: -18, chFwd: -8, hipX: -0.03, bdX: 0.32, bdY: 0.27, bdRoll: 68, bal: 0.25, ffKnee: 6, bfKnee: 6, lkDown: 12 };

export const GRABS = {
  'indy-grab': back({ chYaw: -62, chSide: 8 }),
  'mute-grab': front({ chYaw: -84, chSide: -8, ffKnee: 4 }),
  melon: front({ chYaw: -42, chSide: -10, hipZ: -0.05, bdZ: 0.05, bdNose: 4, bfKnee: 18 }),
  'method-air': { ...ARCH, ...BACK_UP, bUp: 0.36, chYaw: -46, hipYaw: -70, chSide: -14, lkYaw: 6 },
  stalefish: back({ chYaw: -92, chSide: 12, hipH: 0.47, bdNose: 5, bdX: -0.03, hipX: 0.03, bfKnee: -6, bElb: 0.3 }),
  tailgrab: back({ chYaw: -76, chSide: 20, hipZ: -0.13, hipSide: 8, bdNose: -13, bdZ: 0.06, hipH: 0.50, fUp: 0.26 }),
  nosegrab: front({ chYaw: -62, chSide: -18, hipZ: 0.12, hipSide: -8, bdNose: 16, bdZ: -0.05, hipH: 0.50 }),
  'lien-air': front({ chYaw: -60, chSide: -14, chFwd: 60, hipFwd: 44, bdRoll: -16, bdNose: 10, bdYaw: 8, hipX: 0.04 }),
  'roast-beef': back({ chYaw: -70, chFwd: 62, hipFwd: 46, hipH: 0.50, ffKnee: 30, bfKnee: 26, bdNose: 8, bdZ: 0.03 }),
  'crail-grab': back({ chYaw: -34, chSide: -14, chFwd: 56, hipZ: 0.09, bdNose: 18, bdZ: -0.04, fOut: 0.36, fUp: 0.26, fFwd: -0.18 }),
  'japan-air': { ...ARCH, ...BACK_UP, bUp: 0.34, chYaw: -80, hipYaw: -84, chSide: -16, chFwd: 6, hipH: 0.56, bdRoll: 54, bdX: 0.24, bdNose: 6, ffKnee: -8, bfKnee: -8 },
  'slob-air': front({ chYaw: -84, chSide: -8, bdNose: -8, bdZ: 0.10, hipZ: -0.08, hipH: 0.53 }),
  'backside-air': front({ chYaw: -40, chSide: -9, bdNose: 6 }),
  'frontside-air': back({ chYaw: -52, chSide: 8, bdNose: 5 }),
  airwalk: { hipH: 0.76, hipFwd: 12, chFwd: 26, chYaw: -40, chSide: -8, hipYaw: -55, hipZ: -0.02, ...BACK_UP, ffOn: 0, bfOn: 0, bdZ: 0.10, bdY: 0.28, bdX: -0.10, bdNose: 28, bdRoll: -12, fpX: 0.16, fpY: 0.30, fpZ: 0.62, fpYaw: -22, fpDown: -4, bpX: 0.12, bpY: 0.34, bpZ: -0.62, bpYaw: -40, bpDown: 46, lkDown: 24 },
  benihana: back({ chYaw: -80, chSide: 22, hipH: 0.56, hipZ: -0.06, bdNose: 10, bdY: 0.12, bdZ: 0.06, bfOn: 0, bpX: 0.10, bpY: -0.02, bpZ: -0.44, bpYaw: -60, bpDown: 40, fUp: 0.28 }),
  madonna: front({ chYaw: -52, chSide: -10, hipH: 0.58, bdY: 0.14, bdNose: 14, hipZ: -0.04, ffOn: 0, fpX: 0.26, fpY: -0.06, fpZ: 0.24, fpYaw: -50, fpDown: 42 }),
  'judo-air': front({ chYaw: -48, chSide: -4, hipH: 0.56, bdY: 0.10, bdNose: 10, bdRoll: -10, hipZ: -0.05, ffOn: 0, fpX: -0.32, fpY: 0.40, fpZ: 0.62, fpYaw: -40, fpDown: -8, bUp: 0.26 }),
  'christ-air': { hipH: 0.86, hipFwd: -4, chFwd: -2, chSide: 0, chYaw: -72, hipYaw: -76, bal: 0.3, ffOn: 0, bfOn: 0, fpX: 0.02, fpY: 0.08, fpZ: 0.09, fpYaw: -80, fpDown: 42, bpX: 0.02, bpY: 0.08, bpZ: -0.08, bpYaw: -84, bpDown: 42, bdX: 0.08, bdY: 1.36, bdZ: 0.86, bdYaw: 0, bdNose: 6, bdRoll: 78, bOut: 0.53, bUp: 0.08, bFwd: 0.0, bElb: 0.2, lkDown: 14, ffKnee: 0, bfKnee: 0 },
  crossbone: front({ chYaw: -54, chSide: -16, hipZ: -0.14, hipX: 0.03, hipH: 0.55, bdZ: 0.10, bdYaw: 26, bdNose: -10, bdRoll: -18, bdX: -0.08, ffKnee: 22, bfKnee: -8 }),
  'seatbelt-grab': front({ chYaw: -104, chSide: 8, chFwd: 54, hipZ: -0.02, bdNose: -5 }),
  'rocket-air': { hipH: 0.60, hipFwd: 34, hipZ: -0.17, chYaw: -30, hipYaw: -46, chFwd: 40, bal: 0.35, bdNose: 52, bdZ: -0.02, bdY: 0.10, ffZ: -0.175, bfZ: -0.335, ffYaw: -40, bfYaw: -58, ffKnee: 16, bfKnee: 8, lkDown: 20 },
  'tuck-knee': back({ hipH: 0.58, hipFwd: 0, chFwd: 12, chYaw: -72, chSide: 16, bdRoll: 34, bdX: 0.14, bdY: 0.14, bfKnee: -34, ffKnee: 12, bfHeel: 24, fUp: 0.34 }),
  'del-mar-indy': { ...ARCH, ...FRONT_UP, chYaw: -76, hipYaw: -86, chSide: 16, chFwd: 4, fUp: 0.34, bdNose: -4 },
  stiffy: back({ hipH: 0.66, hipFwd: 42, chFwd: 74, hipX: 0.16, bdX: -0.38, bdY: 0.10, bdRoll: -26, ffKnee: 0, bfKnee: 0, fUp: 0.10, fOut: 0.48, bal: 0.2 }),
  'indy-nosebone': back({ hipH: 0.57, hipZ: -0.16, bdNose: -20, bdZ: 0.14, chYaw: -58, chSide: 10, ffKnee: 0, bfKnee: 18, fUp: 0.10, fFwd: 0.1 }),
  cannonball: { ...TUCK, hipH: 0.43, chFwd: 66, hipFwd: 46, chYaw: -78, chSide: 0, lkDown: 34, ffKnee: 20, bfKnee: 20, ffZ: 0.15, bfZ: -0.20 },
  'body-jar': front({ chYaw: -60, chSide: -16, hipZ: 0.04, bdNose: 20, hipH: 0.52 }),
  // Named airs with a hand.
  mctwist: front({ hipH: 0.44, chYaw: -84, chFwd: 58, chSide: -10, hipFwd: 42, bOut: 0.16, bUp: -0.12, bFwd: 0.30, bElb: 0 }),
  'indy-540': back({ hipH: 0.45, chFwd: 52, chYaw: -66, fOut: 0.18, fUp: -0.06, fFwd: 0.30, fElb: 0 }),
  'stalefish-540': back({ hipH: 0.45, chYaw: -92, chSide: 12, bdX: -0.03, bfKnee: -6, bElb: 0.3, fOut: 0.18, fUp: -0.06, fFwd: 0.30, fElb: 0 }),
  'varial-540': { ...TUCK, hipH: 0.60, chFwd: 46, chYaw: -70, chSide: -8, ffOn: 0, bfOn: 0, fpX: 0.10, fpY: 0.42, fpZ: 0.17, fpYaw: -66, fpDown: 14, bpX: 0.10, bpY: 0.42, bpZ: -0.20, bpYaw: -84, bpDown: 14, bdY: 0.06, bdX: -0.10, ...BACK_UP, bUp: 0.05 },
  'tailgrab-one-foot-540': back({ chYaw: -76, chSide: 20, hipZ: -0.10, hipH: 0.50, bdNose: -6, bdY: 0.10, ffOn: 0, fpX: -0.10, fpY: 0.20, fpZ: 0.55, fpYaw: -40, fpDown: 14, fUp: 0.05, fFwd: 0.2 }),
  'varial-air': { ...TUCK, hipH: 0.62, chFwd: 48, chYaw: -84, chSide: 10, ffOn: 0, bfOn: 0, fpX: 0.02, fpY: 0.44, fpZ: 0.18, fpYaw: -66, fpDown: 10, bpX: 0.02, bpY: 0.44, bpZ: -0.18, bpYaw: -84, bpDown: 10, bdY: 0.06, bdX: 0.06, ...FRONT_UP },
  'fingerflip-air': { ...TUCK, hipH: 0.66, chFwd: 44, chYaw: -46, chSide: -14, ffOn: 0, bfOn: 0, fpX: 0.10, fpY: 0.46, fpZ: 0.14, fpYaw: -60, fpDown: 10, bpX: 0.08, bpY: 0.46, bpZ: -0.24, bpYaw: -84, bpDown: 10, bdY: 0.06, ...BACK_UP },
  'saran-wrap': front({ hipH: 0.60, chYaw: -56, chFwd: 40, bdNose: 34, hipZ: -0.10, bdY: 0.10 }),
};
const SAME = { 'frontside-540': 'indy-540', 'rodeo-flip': 'indy-540', 720: 'mctwist', 900: 'mctwist', 1080: 'mctwist', 1260: 'mctwist', 'kickflip-mctwist': 'mctwist', '360-varial-mctwist': 'varial-540', 'varial-720': 'varial-540', '360-varial': 'varial-air', 'sal-flip': 'fingerflip-air', 'kickflip-indy': 'indy-grab', 'heelflip-indy': 'indy-grab', 'dozy-dream': 'indy-540', sleepwalker: 'stalefish-540', 'heelflip-varial-lien': 'lien-air', 'ollie-airwalk': 'airwalk' };
/** When a trick has no figure of its own: by the edge and the hand. */
const byEdge = mv => mv.edge === 'nose' ? 'nosegrab' : mv.edge === 'tail' ? 'tailgrab' : mv.edge === 'heel' ? (mv.hand === 'back' ? 'stalefish' : 'melon') : mv.hand === 'back' ? 'indy-grab' : 'mute-grab';
export const grabPose = def => { const id = def.move.pose || def.id; return GRABS[id] ? id : SAME[id] || SAME[def.id] || (GRABS[def.id] ? def.id : byEdge(def.move)); };

/** Puts a hand (0 front, 1 back) on an edge. where: -1 tail .. 1 nose. */
export function hold(K, hand, edge, where, opt) {
  K.post(C => {
    const h = C.hand[hand]; h.on = 1; h.curl = 70;
    const end = edge === 'nose' || edge === 'tail';
    handOnEdge(h.held, edge, end ? 0 : clamp(where * 0.30, -0.33, 0.33), !hand, opt);
  });
}

export function grabbing(P, K, tr) {
  // Airs with a hand (McTwist, varial airs) run by their own progress; held grabs by the flight.
  const def = tr.def, mv = def.move, S = K.S, name = grabPose(def), pose = GRABS[name], T = (S.air?.t ?? 0) + (S.air?.left ?? 0.4), u = tr.p !== undefined && tr.hold === undefined ? tr.p : clamp((S.air?.t ?? 0) / Math.max(0.3, T));
  // Pulls in, tweaks harder towards the top, eases before letting go.
  const w = 0.74 + 0.26 * smooth(0.04, 0.55, tr.t) - 0.16 * smooth(0.62, 0.86, u) + 0.02 * Math.sin(tr.t * 5);
  const look = P.lkYaw, down = P.lkDown;
  toward(P, pose, w);
  // In a spin the head keeps leading.
  if (Math.abs(K.spin) > 1) { P.lkYaw = lerp(P.lkYaw, look, 0.9); P.lkDown = lerp(P.lkDown, down, 0.5); }
  else P.lkYaw = pose.lkYaw ?? clamp(K.look, P.chYaw - 74, P.chYaw + 74);
  const both = mv.hand === 'both', inside = mv.through === 'between-legs';
  if (name === 'saran-wrap') { wrap(P, K, u); return; }
  if (mv.hands || name === 'cannonball') { hold(K, 0, 'nose', 0); hold(K, 1, 'tail', 0); }
  else if (both) { K.post(C => { for (const i of [0, 1]) { const h = C.hand[i]; h.on = 1; h.curl = 70; handOnEdge(h.held, i ? 'toe' : 'heel', 0.33, !i, { open: 0.6 }); } }); }
  else hold(K, (mv.hand ? mv.hand === 'back' : name === 'indy-540') ? 1 : 0, mv.edge || 'toe', mv.where || 0, { inside, open: P.bdRoll > 40 ? 0.75 : 0.35 });
  // Boards turned by the hand: feet off, half a turn or more, feet back on.
  const rel = ((mv.shuv || 0) - (mv.body || 0)) * K.signY;
  if (mv.boardOff && (rel || mv.phases || mv.roll)) {
    const k = smooth(0.24, 0.62, u); P.bdYaw += K.spun = -rel * k;
    if (mv.phases) { const a = smooth(0, 0.5, k), b = smooth(0.5, 1, k); P.bdRoll -= 360 * mv.roll * a; P.bdNose += 360 * mv.pitch * b; K.spun = 360 * mv.pitch * b; } else if (mv.roll) P.bdRoll -= 360 * mv.roll * k;
    // One hand cannot stay on one edge through it all: let go while it turns.
    if (k > 0.02) K.post(C => { C.hand[mv.hand === 'back' ? 1 : 0].on = 0; });
  }
  if (mv.boardOff || /one-foot|beni|madonna|judo/.test(name)) { // feet back on before the grab is let go
    const give = smooth(0.62, 0.80, u); if (give > 0) { P.ffOn = u > 0.78 ? 1 : P.ffOn; P.bfOn = u > 0.78 ? 1 : P.bfOn; P.hipH = lerp(P.hipH, 0.56, give); P.chFwd = lerp(P.chFwd, Math.max(P.chFwd, 22), give); P.bdX *= 1 - give; P.bdZ *= 1 - give; P.bdY = lerp(P.bdY, 0.05, give); if (!mv.roll) P.bdRoll *= 1 - give; P.bdNose *= 1 - give; } }
}

/** Saran wrap: the front leg goes round the nose while the hands pass it from one to the other. */
function wrap(P, K, u) {
  const k = clamp((u - 0.22) / 0.5), a = k * Math.PI * 2;
  if (k > 0 && k < 1) P.ffOn = 0;
  P.fpX = 0.05 - 0.30 * Math.sin(a); P.fpZ = 0.22 + 0.30 * (1 - Math.cos(a)) / 2 + 0.06; P.fpY = 0.30 + 0.34 * (1 - Math.cos(a)) / 2; P.fpYaw = -60 + 30 * Math.sin(a / 2); P.fpDown = 10;
  if (k < 0.35 || k > 0.75) hold(K, 0, 'nose', 0); else hold(K, 1, 'nose', 0);
}
