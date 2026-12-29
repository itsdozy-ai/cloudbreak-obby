"""Puts the whole skater into assets/skater.bin and its pictures.
    python build.py <folder with fuse.pkl, det.pkl and the frames> [look]
Run detect.py, fuse.py and skin.py in that folder first."""
import json
import os
import pickle
import sys

import cv2
import numpy as np

import body, cloth, detail, gear, hair, head, save, smile
from shapes import smooth

S = sys.argv[1]; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets'); os.makedirs(OUT, exist_ok=True); B = body.B
g = pickle.load(open(S + '/grid.pkl', 'rb')); lm, _, _ = head.face(S + '/fuse.pkl'); nv, nu = g['P'].shape[:2]; parts = []
def add(name, material, m, w=None, bone=None):
    m = dict(m); n = len(m['pos']); w = m.pop('w', w); 
    if w is None: w = np.zeros((n, len(B))); w[:, B[bone]] = 1
    col = m.get('color', np.ones((n, 3))); sh = m.pop('shade', np.ones(n)); m['color'] = np.c_[np.broadcast_to(col, (n, 3)), sh]; m['w'] = w; m.setdefault('uv', np.zeros((n, 2))); m = cloth.tidy(m); parts.append(dict(name=name, material=material, **m))

skin = cv2.imread(S + '/skin.png'); tone = np.median(skin[830:900, 300:700].reshape(-1, 3), 0)[::-1] / 255; print('skin tone', tone.round(3)); skin = detail.finish(skin); cv2.imwrite(S + '/skin2.png', skin); tone = detail.arms(np.array([tone]))[0]
P = g['P'].reshape(-1, 3); N = np.nan_to_num(g['N'], nan=0).reshape(-1, 3); N[:nu] = [0, 1, 0]; g['N'] = N.reshape(g['P'].shape); uv = np.stack(np.meshgrid((np.arange(nu) * 1023 / (nu - 1) + .5) / 1024, (np.arange(nv) * 1023 / (nv - 1) + .5) / 1024), -1).reshape(-1, 2)
d = lambda p: np.where(p[..., 1] > 0, head.skull(p), 1); sh = body.shade(d, P, N, .06); sh = sh * (1 - .35 * smooth(P[:, 1], 1.575, 1.548) * smooth(P[:, 2], .0, .05)); keep = save.grid_index(nv, nu).reshape(-1, 3);
for name, q, n, a, tri in smile.parts(g, lm, uv, keep, sh): add('head' if name == 'skin' else name, name, dict(pos=q.reshape(-1, 3), nor=n.reshape(-1, 3), uv=uv, index=tri, shade=a), body.weights('head', P))
# Eyelids for blinking: a patch over each eye wearing the skin from just above it. One half way down, one closed.
key = lambda p: np.stack([np.arctan2(p[..., 0], p[..., 2] - head.AX) * head.SCALE, p[..., 1]], -1)
for name, down in (('lid1', .55), ('lid2', 1.0)):
    for lid in (head.LID_R, head.LID_L):
        e = key(lm[lid]); c = e.mean(0); e = c + (e - c) * [1.10, 1.25]; nx, ny = 15, 7; xs = np.linspace(e[:, 0].min(), e[:, 0].max(), nx); up = e[np.argsort(e[:, 0])]
        hi = np.array([max([p[1] for p in np.array([a + (b - a) * t for a, b in zip(e, np.roll(e, -1, 0)) for t in np.linspace(0, 1, 9)]) if abs(p[0] - x) < .0016] or [c[1]]) for x in xs]); lo = np.array([min([p[1] for p in np.array([a + (b - a) * t for a, b in zip(e, np.roll(e, -1, 0)) for t in np.linspace(0, 1, 9)]) if abs(p[0] - x) < .0016] or [c[1]]) for x in xs])
        t = np.linspace(0, 1, ny)[:, None]; Y = hi - (hi - lo) * t * down; TH = np.broadcast_to(xs / head.SCALE, Y.shape); from scipy.interpolate import griddata
        kg = key(g['P'][30:100]).reshape(-1, 2); near = (np.abs(kg - c) < .05).all(1); pick = lambda q, V: griddata(kg[near], V[near], q.reshape(-1, 2), method='linear')
        q = np.stack([TH * head.SCALE, Y], -1); pos = pick(q, g['P'][30:100].reshape(-1, 3)); nor = pick(q, np.nan_to_num(g['N'][30:100]).reshape(-1, 3)); nor /= np.linalg.norm(nor, axis=1)[:, None]; bulge = (np.sin(np.pi * t * .9) * np.ones(nx)).reshape(-1)
        src = np.stack([TH * head.SCALE, hi + .0010 + (hi - lo) * .45 * (1 - np.abs(t * 1.0 - .1))], -1); luv = pick(src, uv.reshape(nv, nu, 2)[30:100].reshape(-1, 2)); lash = np.where(np.broadcast_to(t > .97, Y.shape), .18, 1).reshape(-1)
        add(name, name, dict(pos=pos + nor * (.0007 + .0009 * bulge)[:, None], nor=nor, uv=luv, index=save.grid_index(ny, nx), color=np.repeat(lash[:, None], 3, 1)), bone='head')
h, atlas = hair.make(g); shade = h.pop('shade'); add('hair', 'hair', dict(**h, shade=shade), bone='head')
# The goatee: the same curls, small, on the chin.
x, y, z = P.T; go = smooth(1.5815 - 11 * x ** 2 - y, -.0005, .0085) * smooth(np.abs(x), .0245, .015) * smooth(z, .060, .074); quads = save.grid_index(nv, nu).reshape(-1, 3); quads = quads[(go[quads] > .05).any(1)]; gp, gn, gu, gi, gs = [], [], [], [], []
for k in range(7):
    t = (k + .5) / 7; ly, lx = divmod(int(1 + t * 10), 4); q = np.clip(np.stack([.5 + x * 3.4, .62 + (y - 1.57) * 3.4 + (z - .09) * 2.4], 1), .02, .98); gp.append(P + (N * .75 + [0, -.45, .15]) * (go * t * .0095)[:, None]); gn.append(N); gu.append((q + [lx, ly]) / 4); gi.append(quads + k * len(P)); gs.append(np.full(len(P), .45 + .5 * t))
add('goatee', 'hair', dict(pos=np.concatenate(gp), nor=np.concatenate(gn), uv=np.concatenate(gu), index=np.concatenate(gi), shade=np.concatenate(gs)), bone='head')
for m in gear.make(1.8055 + .012): 
    n, bo = m.pop('name'), m.pop('bone'); 
    if n == 'lobe': m['color'][:] = tone; m['uv'] = np.zeros((len(m['pos']), 2))
    add(n, {'phones': 'phones', 'lobe': 'arm', 'gold': 'gold', 'metal': 'silver'}[n], m, bone=bo)
m = gear.stud(lm[358] * .55 + lm[1] * .22 + lm[279] * .23 + [.0015, .002, .0], S); print('stud', m['pos'].mean(0)); add('stud', 'silver', {k: m[k] for k in ('pos', 'nor', 'index', 'color')}, bone='head')
b = body.make()
def under(x, y):
    z = np.full(len(x), .25); 
    for _ in range(60): z = z - body.shirt(np.stack([x, y, z], -1)) * .7
    return z
def behind(x, y):
    z = np.full(len(x), -.25)
    for _ in range(60): z = z + body.shirt(np.stack([x, y, z], -1)) * .7
    return z
for m in gear.chain(under, behind): add('chain', 'silver', {k: m[k] for k in ('pos', 'nor', 'index', 'color')}, body.weights('shirt', m['pos']))
m = b['shirt']; at, uv, F = cloth.side_uv(m['pos'], m['nor'], m['index']); add('shirt', 'tee', dict(pos=m['pos'][at], nor=m['nor'][at], uv=uv, index=F, shade=m['shade'][at], w=m['w'][at]))
m = b['jeans']; at, uv, F = cloth.leg_uv(m['pos'], m['index']); p = m['pos']; worn = .62 + .30 * smooth(p[:, 2], .0, .09) * np.exp(-((p[:, 1] - .66) / .22) ** 2) + .20 * smooth(p[:, 2], .02, .08) * np.exp(-((p[:, 1] - .50) / .06) ** 2) + .10 * smooth(p[:, 1], .10, .06); c = np.stack([worn * .96, worn, worn * 1.02], 1).clip(0, 1); add('jeans', 'denim', dict(pos=p[at], nor=m['nor'][at], uv=uv, index=F, color=c[at], shade=m['shade'][at], w=m['w'][at]))
m = b['arm']; p = np.abs(m['pos']) * [1, 0, 0] + m['pos'] * [0, 1, 1]; palm = smooth((m['nor'] * [1, 1, 1] * np.where(m['pos'][:, :1] < 0, [-1, 1, 1], 1)) @ body.PALM, .2, .8) * smooth((p - body.J['handL']) @ body.H, -.005, .015); tip = smooth((p - body.J['fingersL']) @ body.H, .045, .07) * (1 - palm); c = tone * (1 + body.noise(m['pos'], .02, 5)[:, None] * .04) * (1 - palm[:, None]) + (tone * [1.12, 1.14, 1.18]) * palm[:, None]; c = c * (1 + tip[:, None] * [.06, .04, .06]); add('arms', 'arm', dict(pos=m['pos'], nor=m['nor'], index=m['index'], color=c.clip(0, 1), shade=m['shade'], w=m['w']))
m = b['shoe']; add('shoes', 'shoe', m)

cv2.imwrite(OUT + '/skater-skin.jpg', skin, [cv2.IMWRITE_JPEG_QUALITY, 93]); cv2.imwrite(OUT + '/skater-hair.webp', atlas, [cv2.IMWRITE_WEBP_QUALITY, 88]); cv2.imwrite(OUT + '/skater-tee.jpg', cloth.tee(), [cv2.IMWRITE_JPEG_QUALITY, 90]); cv2.imwrite(OUT + '/skater-denim.jpg', cloth.denim(), [cv2.IMWRITE_JPEG_QUALITY, 88])
# One file: a line of JSON that says where everything is, then the numbers.
merged = {}
for p in parts: merged.setdefault(p['material'], []).append(p)
blob = b''; heads = []
def put(a):
    global blob
    at = len(blob); blob += a.tobytes(); blob += b'\0' * (-len(blob) % 4); return at
for mat, ps in merged.items():
    base = np.cumsum([0] + [len(p['pos']) for p in ps]); join = lambda k: np.concatenate([p[k] for p in ps]); w = join('w'); top = np.argsort(-w, 1)[:, :4]; tw = np.take_along_axis(w, top, 1); tw /= tw.sum(1, keepdims=True); q = np.round(tw * 255).astype(int); q[:, 0] += 255 - q.sum(1)
    n = len(w); heads.append(dict(material=mat, count=n, triangles=int(sum(len(p['index']) for p in ps)), pos=put(join('pos').astype('<f4')), nor=put(join('nor').astype('<f4')), uv=put(join('uv').astype('<f4')), color=put((join('color').clip(0, 1) * 255).round().astype('u1')), joints=put(top.astype('u1')), weights=put(q.astype('u1')), index=put(np.concatenate([p['index'] + o for p, o in zip(ps, base)]).reshape(-1).astype('<u4'))))
line = json.dumps(dict(tone=tone.round(4).tolist(), parts=heads)).encode(); line += b' ' * (-(len(line) + 4) % 4); open(OUT + '/skater.bin', 'wb').write(np.uint32(len(line)).tobytes() + line + blob)
print({h['material']: h['triangles'] for h in heads}, 'total', sum(h['triangles'] for h in heads), 'bytes', len(blob)); [print(f, os.path.getsize(OUT + '/' + f)) for f in sorted(os.listdir(OUT))]
if len(sys.argv) > 2:
    cv2.imwrite(S + '/tee.png', cloth.tee()); cv2.imwrite(S + '/denim.png', cloth.denim()); cv2.imwrite(S + '/hair.png', atlas); tex = dict(skin='skin2.png', lid1='none', **{f'smile{k}': 'skin2.png' for k in range(4)}, hair='hair.png', tee='tee.png', denim='denim.png'); look = []
    for m, ps in merged.items():
        if m in ('lid1', 'lid2') or m.startswith('smile') and m != 'smile' + os.environ.get('SMILE', '0'): continue
        for p in ps: q = dict(pos=p['pos'], nor=p['nor'], uv=p['uv'], index=p['index'], shine=dict(silver=5, gold=4, phones=1).get(m, .3)); q.update(dict(texture=tex[m]) if m in tex else dict(color=np.mean(p['color'][:, :3], 0).tolist())); q.update(dict(cut=.45) if m == 'hair' else {}); look.append(q)
    save.parts(S, 'all', look)
