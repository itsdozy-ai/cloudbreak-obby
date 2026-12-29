// The skater's bones, and where each joint is when the model stands in its rest pose:
// feet on y=0, facing +Z, left side +X, arms 40 degrees out from straight down. Metres.
import { v3 } from './math.js';
const L = [ // name, parent, rest position (left side; the right side is mirrored)
  ['hips', null, [0, 0.980, 0.000]],
  ['spine', 'hips', [0, 1.090, -0.005]],
  ['chest', 'spine', [0, 1.260, -0.015]],
  ['neck', 'chest', [0, 1.500, -0.025]],
  ['head', 'neck', [0, 1.590, -0.005]],
  ['clavL', 'chest', [0.025, 1.450, 0.000]],
  ['armL', 'clavL', [0.185, 1.445, -0.020]],
  ['foreL', 'armL', [0.368, 1.227, -0.025]],
  ['handL', 'foreL', [0.538, 1.024, -0.005]],
  ['fingersL', 'handL', [0.594, 0.951, 0.005]],
  ['thumbL', 'handL', [0.541, 0.997, 0.028]],
  ['clavR', 'chest'], ['armR', 'clavR'], ['foreR', 'armR'], ['handR', 'foreR'], ['fingersR', 'handR'], ['thumbR', 'handR'],
  ['thighL', 'hips', [0.095, 0.930, 0.000]],
  ['shinL', 'thighL', [0.105, 0.505, 0.010]],
  ['footL', 'shinL', [0.110, 0.090, -0.020]],
  ['toeL', 'footL', [0.125, 0.030, 0.110]],
  ['thighR', 'hips'], ['shinR', 'thighR'], ['footR', 'shinR'], ['toeR', 'footR'],
];
export const BONES = L.map(b => b[0]);
/** Bone name to number. */
export const B = Object.fromEntries(BONES.map((n, i) => [n, i]));
export const COUNT = BONES.length;
export const PARENT = L.map(b => b[1] === null ? -1 : B[b[1]]);
export const REST = L.map(b => b[2] || (p => [-p[0], p[1], p[2]])(L[B[b[0].slice(0, -1) + 'L']][2]));
/** Bone number to the same bone on the other side. */
export const MIRROR = BONES.map(n => /[LR]$/.test(n) ? B[n.slice(0, -1) + (n.endsWith('L') ? 'R' : 'L')] : B[n]);
/** From the parent joint to this joint in the rest pose. */
export const OFFSET = REST.map((p, i) => PARENT[i] < 0 ? p : v3.sub(p, REST[PARENT[i]]));
export const LENGTH = OFFSET.map(v3.len);
/** The bottom of the shoe under the ankle, and how far the ankle is above it. */
export const ANKLE = 0.090, SOLE = { heel: -0.085, toe: 0.195, half: 0.048 }; // z behind and ahead of the ankle, half width
/** A pose: where every joint is, and how every bone is turned away from the rest pose (both in the world). */
export const newPose = () => ({ p: REST.map(p => [...p]), q: REST.map(() => [0, 0, 0, 1]), board: { p: [0, 0, 0], q: [0, 0, 0, 1] } });
