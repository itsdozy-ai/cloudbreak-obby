// Small WebGL2 helpers: building shader programs with readable errors, and picture targets.

/** Compiles, but does not wait: some phones and desktops build shaders in the background. */
export function startProgram(gl, vs, fs, defs, name) {
  const cut = src => src.replace('//DEFINES', defs.map(d => '#define ' + d).join('\n'));
  const make = (type, src) => { const s = gl.createShader(type); gl.shaderSource(s, src); gl.compileShader(s); return s; };
  const p = { name, src: [cut(vs), cut(fs)], ready: false, broken: false };
  p.vs = make(gl.VERTEX_SHADER, p.src[0]); p.fs = make(gl.FRAGMENT_SHADER, p.src[1]);
  p.id = gl.createProgram(); gl.attachShader(p.id, p.vs); gl.attachShader(p.id, p.fs); gl.linkProgram(p.id);
  return p;
}

/** Waits for the program, finds its uniforms. On failure prints the lines round the mistake. */
export function finishProgram(gl, p, report) {
  p.ready = true;
  if (!gl.getProgramParameter(p.id, gl.LINK_STATUS)) {
    if (gl.isContextLost()) { p.ready = false; return false; }
    p.broken = true;
    const parts = [];
    [p.vs, p.fs].forEach((s, i) => {
      if (gl.getShaderParameter(s, gl.COMPILE_STATUS)) return;
      const log = gl.getShaderInfoLog(s) || '', lines = p.src[i].split('\n'), at = +(/ERROR: \d+:(\d+)/.exec(log) || [])[1] || 1;
      parts.push(`${i ? 'fragment' : 'vertex'} shader: ${log.trim()}\n` + lines.slice(Math.max(0, at - 4), at + 3).map((l, k) => `${Math.max(0, at - 4) + k + 1 === at ? '>' : ' '} ${Math.max(0, at - 4) + k + 1}: ${l}`).join('\n'));
    });
    if (!parts.length) parts.push('link: ' + gl.getProgramInfoLog(p.id));
    report(new Error(`Shader "${p.name}" failed\n` + parts.join('\n')));
    return false;
  }
  p.u = {}; p.block = {}; gl.useProgram(p.id);
  for (let i = 0, n = gl.getProgramParameter(p.id, gl.ACTIVE_UNIFORMS); i < n; i++) {
    const a = gl.getActiveUniform(p.id, i), l = a && gl.getUniformLocation(p.id, a.name); if (l) p.u[a.name.replace('[0]', '')] = l;
  }
  ['Frame', 'Bones'].forEach((b, i) => { const k = gl.getUniformBlockIndex(p.id, b); if (k !== gl.INVALID_INDEX) gl.uniformBlockBinding(p.id, k, i); });
  Object.entries(UNITS).forEach(([n, k]) => { if (p.u[n]) gl.uniform1i(p.u[n], k); });
  gl.deleteShader(p.vs); gl.deleteShader(p.fs); p.src = null;
  return true;
}
/** Which texture place each sampler reads. */
export const UNITS = { t_map: 0, t_nor: 1, t_orm: 2, t_glow: 3, t_noise: 4, t_env: 5, t_shadow: 6, t_src: 7, t_bloom: 8 };

/** A picture that can be drawn into and then read. */
export function colorTarget(gl, w, h, internal) {
  const tex = gl.createTexture(), fbo = gl.createFramebuffer();
  gl.activeTexture(gl.TEXTURE15); gl.bindTexture(gl.TEXTURE_2D, tex); gl.texStorage2D(gl.TEXTURE_2D, 1, internal, w, h);
  for (const [k, v] of [[gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE]]) gl.texParameteri(gl.TEXTURE_2D, k, v);
  gl.bindFramebuffer(gl.FRAMEBUFFER, fbo); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, tex, 0);
  const ok = gl.checkFramebufferStatus(gl.FRAMEBUFFER) === gl.FRAMEBUFFER_COMPLETE;
  return { tex, fbo, w, h, ok, free() { gl.deleteTexture(tex); gl.deleteFramebuffer(fbo); } };
}

/** Where the scene is drawn: several samples a pixel, colour and depth. */
export function sceneTarget(gl, w, h, internal, samples) {
  const fbo = gl.createFramebuffer(), color = gl.createRenderbuffer(), depth = gl.createRenderbuffer();
  const store = (rb, f) => { gl.bindRenderbuffer(gl.RENDERBUFFER, rb); if (samples) gl.renderbufferStorageMultisample(gl.RENDERBUFFER, samples, f, w, h); else gl.renderbufferStorage(gl.RENDERBUFFER, f, w, h); };
  store(color, internal); store(depth, gl.DEPTH_COMPONENT24);
  gl.bindFramebuffer(gl.FRAMEBUFFER, fbo);
  gl.framebufferRenderbuffer(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.RENDERBUFFER, color);
  gl.framebufferRenderbuffer(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.RENDERBUFFER, depth);
  const ok = gl.checkFramebufferStatus(gl.FRAMEBUFFER) === gl.FRAMEBUFFER_COMPLETE;
  return { fbo, w, h, ok, samples, free() { gl.deleteFramebuffer(fbo); gl.deleteRenderbuffer(color); gl.deleteRenderbuffer(depth); } };
}

/** Finds the best way to draw the scene that really works here: some phones claim more than they can do,
 *  so each choice draws a small test picture and reads it back. */
export function chooseFormat(gl, samples) {
  const wide = !!(gl.getExtension('EXT_color_buffer_float') || gl.getExtension('EXT_color_buffer_half_float'));
  const list = [];
  if (wide) list.push([gl.RGBA16F, samples, true]);
  list.push([gl.RGB10_A2, samples, false], [gl.RGBA8, samples, false]);
  if (wide) list.push([gl.RGBA16F, 0, true]);
  list.push([gl.RGBA8, 0, false]);
  while (gl.getError());
  for (const [format, want, hdr] of list) {
    const most = Math.max(0, ...(gl.getInternalformatParameter(gl.RENDERBUFFER, format, gl.SAMPLES) || [])), n = Math.min(want, most);
    if (want && n < 2) continue;
    const a = sceneTarget(gl, 16, 16, format, n), b = colorTarget(gl, 16, 16, format);
    let good = a.ok && b.ok;
    if (good) {
      gl.bindFramebuffer(gl.FRAMEBUFFER, a.fbo); gl.disable(gl.SCISSOR_TEST); gl.clearColor(0.25, 0.5, 0.75, 1); gl.clear(gl.COLOR_BUFFER_BIT);
      gl.bindFramebuffer(gl.READ_FRAMEBUFFER, a.fbo); gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, b.fbo); gl.blitFramebuffer(0, 0, 16, 16, 0, 0, 16, 16, gl.COLOR_BUFFER_BIT, gl.NEAREST);
      gl.bindFramebuffer(gl.FRAMEBUFFER, b.fbo);
      const px = hdr ? new Float32Array(4) : new Uint8Array(4), k = hdr ? 1 : 255;
      if (format === gl.RGB10_A2) good = !gl.getError(); // cannot be read back as bytes everywhere: trust the error check
      else { gl.readPixels(8, 8, 1, 1, gl.RGBA, hdr ? gl.FLOAT : gl.UNSIGNED_BYTE, px); good = !gl.getError() && Math.abs(px[0] / k - 0.25) < 0.02 && Math.abs(px[2] / k - 0.75) < 0.02; }
    }
    a.free(); b.free(); while (gl.getError());
    if (good) return { format, samples: n, hdr, bloom: hdr && gl.getExtension('EXT_color_buffer_float') ? gl.R11F_G11F_B10F : hdr ? gl.RGBA16F : gl.RGBA8 };
  }
  throw new Error('This device cannot draw the scene (no usable picture format).');
}
