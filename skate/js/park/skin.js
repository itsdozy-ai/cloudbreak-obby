// Turns the park's triangles into one smooth skin to roll on.
/** The smooth skin of the park: one point per place and direction. Also used by the shade baker. */
export function skin(M) {
  const n = M.vp.length, map = new Map(), of = new Int32Array(n), pos = [], nor = [];
  for (let i = 0; i < n; i++) {
    const p = M.vp[i], x = M.vn[i * 3], y = M.vn[i * 3 + 1], z = M.vn[i * 3 + 2], key = p * 1.6e10 + (Math.round(x * 600 + 1000.37) * 2500 + Math.round(y * 600 + 1000.37)) * 2500 + Math.round(z * 600 + 1000.37); let k = map.get(key);
    if (k === undefined) { k = pos.length / 3; map.set(key, k); pos.push(M.P[p * 3], M.P[p * 3 + 1], M.P[p * 3 + 2]); nor.push(x, y, z); } of[i] = k;
  }
  const mats = M.mats, index = new Uint32Array(M.T.length); for (let i = 0; i < index.length; i++) index[i] = of[M.T[i]];
  return { pos: new Float32Array(pos), nor: new Float32Array(nor), index, mat: Uint8Array.from(M.tm), mats: [...mats], of };
}
