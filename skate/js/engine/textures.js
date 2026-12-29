// Loading pictures into the graphics chip.

const sizeOf = s => [s.w || s.naturalWidth || s.videoWidth || s.width, s.h || s.naturalHeight || s.videoHeight || s.height];
const LARGEST = 2048;

/** Leaves and hair cut out of a picture: gives the see-through pixels the colour of their neighbours (no
 *  dark fringe) and makes smaller copies by hand, keeping as much leaf in each as in the full one. */
function cutoutLevels(data, w, h, cut) {
  const levels = [{ w, h, data }], share = (d, k) => { let n = 0; for (let i = 3; i < d.length; i += 4) if (d[i] * k >= cut * 255) n++; return n / (d.length / 4); };
  const want = share(data, 1), raw = [data];
  while (w > 1 || h > 1) {
    const p = raw[raw.length - 1], nw = Math.max(1, w >> 1), nh = Math.max(1, h >> 1), d = new Uint8ClampedArray(nw * nh * 4);
    for (let y = 0; y < nh; y++) for (let x = 0; x < nw; x++) {
      let r = 0, g = 0, b = 0, a = 0, n = 0;
      for (let j = 0; j < 2; j++) for (let i = 0; i < 2; i++) { const q = (Math.min(h - 1, y * 2 + j) * w + Math.min(w - 1, x * 2 + i)) * 4, k = p[q + 3] + 0.02; r += p[q] * p[q] * k; g += p[q + 1] * p[q + 1] * k; b += p[q + 2] * p[q + 2] * k; a += p[q + 3]; n += k; }
      const o = (y * nw + x) * 4; d[o] = Math.sqrt(r / n); d[o + 1] = Math.sqrt(g / n); d[o + 2] = Math.sqrt(b / n); d[o + 3] = a / 4;
    }
    raw.push(d); w = nw; h = nh; levels.push({ w, h, data: d });
  }
  // fill colour from small copies back into the holes of the larger ones
  for (let l = levels.length - 2; l >= 0; l--) {
    const c = levels[l], s = levels[l + 1], d = c.data;
    for (let y = 0; y < c.h; y++) for (let x = 0; x < c.w; x++) { const o = (y * c.w + x) * 4; if (d[o + 3] > 8) continue; const q = (Math.min(s.h - 1, y >> 1) * s.w + Math.min(s.w - 1, x >> 1)) * 4; d[o] = s.data[q]; d[o + 1] = s.data[q + 1]; d[o + 2] = s.data[q + 2]; }
  }
  for (let l = 1; l < levels.length; l++) { // stronger edges until the same share is solid
    const d = levels[l].data; let lo = 0.5, hi = 6; for (let i = 0; i < 9; i++) { const m = (lo + hi) / 2; share(d, m) < want ? lo = m : hi = m; }
    const k = Math.min(hi, 3); for (let i = 3; i < d.length; i += 4) d[i] = Math.min(255, d[i] * k);
  }
  return levels;
}

export function uploadTexture(gl, t, ext) {
  let src = typeof t.source === 'function' ? t.source() : t.source, [w, h] = sizeOf(src);
  if (!w || !h) throw new Error('E.texture: the picture has no size (is it loaded?)');
  let data = src.data && src.w ? src.data : null;
  const id = gl.createTexture(), T = gl.TEXTURE_2D; gl.activeTexture(gl.TEXTURE15); gl.bindTexture(T, id);
  gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, false); gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, false); gl.pixelStorei(gl.UNPACK_COLORSPACE_CONVERSION_WEBGL, gl.NONE); gl.pixelStorei(gl.UNPACK_ALIGNMENT, 1);
  if (!data && (Math.max(w, h) > LARGEST || t.cutout)) { // shrink, or fetch the pixels
    const k = Math.min(1, LARGEST / Math.max(w, h)), c = document.createElement('canvas'); c.width = w = Math.round(w * k); c.height = h = Math.round(h * k);
    const x = c.getContext('2d', { willReadFrequently: !!t.cutout }); x.drawImage(src, 0, 0, w, h);
    if (t.cutout) { data = x.getImageData(0, 0, w, h).data; c.width = c.height = 0; } else src = c;
  }
  const internal = t.srgb === false ? gl.RGBA8 : gl.SRGB8_ALPHA8;
  if (t.cutout) {
    const levels = cutoutLevels(new Uint8ClampedArray(data), w, h, t.cutout === true ? 0.5 : t.cutout);
    levels.forEach((l, i) => gl.texImage2D(T, i, internal, l.w, l.h, 0, gl.RGBA, gl.UNSIGNED_BYTE, new Uint8Array(l.data.buffer)));
  } else {
    if (data) gl.texImage2D(T, 0, internal, w, h, 0, gl.RGBA, gl.UNSIGNED_BYTE, new Uint8Array(data.buffer, data.byteOffset, w * h * 4));
    else gl.texImage2D(T, 0, internal, gl.RGBA, gl.UNSIGNED_BYTE, src);
    if (t.mip !== false) gl.generateMipmap(T);
  }
  const mips = t.mip !== false || t.cutout, wrap = t.repeat === false ? gl.CLAMP_TO_EDGE : gl.REPEAT;
  gl.texParameteri(T, gl.TEXTURE_MIN_FILTER, mips ? gl.LINEAR_MIPMAP_LINEAR : gl.LINEAR); gl.texParameteri(T, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
  gl.texParameteri(T, gl.TEXTURE_WRAP_S, wrap); gl.texParameteri(T, gl.TEXTURE_WRAP_T, wrap);
  if (ext.aniso && mips) gl.texParameterf(T, ext.aniso.TEXTURE_MAX_ANISOTROPY_EXT, Math.min(ext.maxAniso, t.aniso ?? 8));
  if (t.release && typeof t.source === 'function' && src.getContext) src.width = src.height = 0; // phones run out of canvas memory
  t.w = w; t.h = h; return id;
}
