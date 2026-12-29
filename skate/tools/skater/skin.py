"""The head's picture: his skin, taken from daylight frames of his videos seen from three sides,
lined up on the 3D face, matched in colour, with most of the light and shade taken out."""
import pickle
import sys

import cv2
import numpy as np
from scipy.interpolate import RBFInterpolator
from scipy.ndimage import map_coordinates
from scipy.optimize import least_squares
from scipy.spatial.transform import Rotation as R

import head

SIZE = 1024

def camera(lm, L, w, h, f):
    """Where the camera was for one frame."""
    def proj(p, X):
        q = X @ R.from_rotvec(p[:3]).as_matrix().T + p[3:]; k = f / -q[:, 2]
        return np.c_[w / 2 + q[:, 0] * k, h / 2 - q[:, 1] * k], q
    X0 = lm.mean(0); best = None
    for yaw in (-50, -25, 0, 25, 50):
        r0 = R.from_euler('y', yaw, degrees=True); d = f * .15 / np.ptp(L[:, 0])
        t = np.array([(L[:, 0].mean() - w / 2) / f * d, -(L[:, 1].mean() - h / 2) / f * d, -d]) - r0.apply(X0)
        s = least_squares(lambda p: ((proj(p, lm)[0] - L) / 5).ravel(), np.r_[r0.as_rotvec(), t], loss='soft_l1')
        if best is None or s.cost < best.cost: best = s
    return best.x, proj

def smooth(x, a, b): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def blur(a, m, s):
    """Blur that only sees where m is set."""
    k = cv2.GaussianBlur(m.astype(np.float32), (0, 0), s); q = cv2.GaussianBlur((a * (m[..., None] if a.ndim == 3 else m)).astype(np.float32), (0, 0), s)
    return q / np.maximum(k[..., None] if a.ndim == 3 else k, 1e-4)

def lay(lm, g, det, frame, folder, f):
    head_normals.g = g; cv2.setNumThreads(1)
    """One frame spread over the head's picture: colours, and how squarely each spot faced the camera."""
    o = det[frame]; im = cv2.imread(folder + '/' + frame).astype(np.float32) / 255; h, w = im.shape[:2]
    cam, proj = camera(lm[:468], o['L'][:468, :2], w, h, f if h == 1280 else f * h / 1280 * 1.15)
    P = g['big']; N = g['bigN']; flat = P.reshape(-1, 3)
    at, q = proj(cam, flat); seen, _ = proj(cam, lm[:468])
    th, _ = head.polar(lm[:468]); key = np.c_[th * head.SCALE, lm[:468, 1]]
    n = head_normals(lm); rot = R.from_rotvec(cam[:3]).as_matrix(); eye = -rot.T @ cam[3:]
    v = eye - lm[:468]; v /= np.linalg.norm(v, axis=1)[:, None]; ok = (n * v).sum(1) > .15
    fix = RBFInterpolator(key[ok], (o['L'][:468, :2] - seen)[ok], kernel='thin_plate_spline', smoothing=1e-5, neighbors=50)
    t2, _ = head.polar(flat); k2 = np.c_[t2 * head.SCALE, flat[:, 1]]
    lo, hi = key[ok].min(0) - .004, key[ok].max(0) + .004; near = np.clip(k2, lo, hi); far = np.linalg.norm(k2 - near, axis=1)
    at = at + fix(near) * np.exp(-(far / .03) ** 2)[:, None]
    c = np.stack([map_coordinates(im[..., i], [at[:, 1], at[:, 0]], order=1, mode='constant', cval=0) for i in range(3)], -1).reshape(SIZE, SIZE, 3)
    v = eye - flat; v /= np.linalg.norm(v, axis=1)[:, None]; face = (N.reshape(-1, 3) * v).sum(1).reshape(SIZE, SIZE)
    at = at.reshape(SIZE, SIZE, 2); inside = smooth(np.minimum.reduce([at[..., 0], w - at[..., 0], at[..., 1], h - at[..., 1]]), 2, 25)
    print(frame, 'yaw', round(np.degrees(np.arctan2(eye[0], eye[2]))), 'residual px', np.abs(o['L'][:468, :2] - seen)[ok].mean().round(1))
    return c, face * (inside > 0), inside

def head_normals(lm):
    g = head_normals.g; th, _ = head.polar(lm[:468]); y = lm[:468, 1]
    d = ((g['P'][None, ::2, ::2] - lm[:468, None, None]) ** 2).sum(-1).reshape(468, -1).argmin(1)
    return g['N'][::2, ::2].reshape(-1, 3)[d]

def main(folder, out):
    lm, _, _ = head.face(folder + '/fuse.pkl'); f = pickle.load(open(folder + '/fuse.pkl', 'rb'))['f']; det = pickle.load(open(folder + '/det.pkl', 'rb'))
    g = head.build(lm); g['N'] = head.normals(g['P']); head_normals.g = g; nv, nu = g['P'].shape[:2]
    jj, ii = np.meshgrid(np.linspace(0, nu - 1, SIZE), np.linspace(0, nv - 1, SIZE)); 
    g['big'] = np.stack([map_coordinates(g['P'][..., k], [ii, jj], order=1) for k in range(3)], -1); n = np.stack([map_coordinates(g['N'][..., k], [ii, jj], order=1) for k in range(3)], -1)
    g['bigN'] = n / np.linalg.norm(n, axis=-1, keepdims=True); pickle.dump(g | {'F': None}, open(folder + '/grid.pkl', 'wb'))
    th, _ = head.polar(g['big']); y = g['big'][..., 1]; deg = np.degrees(th)
    from multiprocessing import Pool
    with Pool(4) as p: src = dict(zip(FRAMES, p.starmap(lay, [(lm, {k: g[k] for k in ('P', 'N', 'big', 'bigN')}, det, k, folder, f) for k in FRAMES])))
    np.savez_compressed(folder + '/laid.npz', **{k.replace('/', '_'): np.concatenate([c, a[..., None], i[..., None]], -1).astype(np.float16) for k, (c, a, i) in src.items()}, th=th.astype(np.float32), y=y.astype(np.float32), z=g['big'][..., 2].astype(np.float32))
    sheet = np.hstack([cv2.resize(c * (a > .1)[..., None], (640, 640)) for c, a, i in src.values()]); cv2.imwrite(out, sheet * 255)

FRAMES = ['f3/127.jpg', 'f3/090.jpg', 'f4/031.jpg', 'f4/084.jpg', 'f4/080.jpg']

def blend(folder, out):
    d = np.load(folder + '/laid.npz'); deg = np.degrees(d['th']); y = d['y']
    src = [d[k.replace('/', '_')].astype(np.float32) for k in FRAMES]; lin = lambda c: np.clip(c, 1e-4, 1) ** 2.2
    neck = smooth(y, 1.562, 1.552)                                 # 1 on the neck, where the chin hides it from the front
    rng = [lambda: (1 - smooth(np.abs(deg), 38, 58)) * (1 - neck),            # front
           lambda: smooth(deg, 30, 52) * (1 - smooth(deg, 88, 100)) , lambda: smooth(deg, 40, 75) * .25 * (1 - smooth(deg, 100, 112)),
           lambda: smooth(-deg, 26, 44) * (1 - smooth(-deg, 60, 78)), lambda: smooth(-deg, 38, 66) * (1 - smooth(-deg, 92, 106))]
    hairline = lambda: None
    W = []; C = []
    for c, r in zip(src, rng):
        w = r() * smooth(c[..., 3], .12, .5) * c[..., 4]; C.append(lin(c[..., :3])); W.append(w)
    # Shirt collars and shadows of the phone are not skin.
    for i, c in enumerate(C):
        lum = c.mean(-1); W[i] = W[i] * np.where((y < 1.53) & (lum < .035), 0, 1)
    for i in (2, 3, 4):                                         # the phone's shadow on his cheek and neck
        W[i] = W[i] * smooth(y, *{2: (1.625, 1.650), 3: (1.640, 1.665), 4: (1.600, 1.625)}[i])
    ref = C[0]; skin = lambda c: ((c[..., 2] > c[..., 0] * 1.25) & (c.mean(-1) > .06)).astype(np.float32)
    # Match every side view to the front one where both see skin.
    for i in (1, 3, 2, 4):
        j = 0 if i in (1, 3) else i - 1 if i != 4 else 3
        m = skin(C[i]) * skin(C[j]) * (src[i][..., 3] > .3) * (src[j][..., 3] > .3) * (y > 1.58) * (np.abs(deg) > 15)
        gain = np.array([np.median(C[j][m > 0][:, k] / C[i][m > 0][:, k]) for k in range(3)]); print(FRAMES[i], 'gain', gain.round(2), int(m.sum())); C[i] = C[i] * gain
    W = np.stack(W); 
    # Wide mixing for the soft shades, narrow for the detail, so that seams do not show and nothing doubles.
    soft = np.stack([cv2.GaussianBlur(w, (0, 0), 18) for w in W]) + 1e-7; hard = (W * 1.) ** 4 + 1e-12
    hard = np.stack([cv2.GaussianBlur(w.astype(np.float32), (0, 0), 2.5) for w in hard / hard.sum(0)]); seen = np.clip(W.sum(0) * 3, 0, 1)
    low = []; high = []
    for c, w in zip(C, W):
        b = blur(c, (w > .01).astype(np.float32) + 1e-5, 9); low.append(b); high.append(np.clip(c / np.maximum(b, 1e-4), .2, 4))
    L = sum(l * s[..., None] for l, s in zip(low, soft)) / soft.sum(0)[..., None]; H = np.exp(sum(np.log(h) * k[..., None] for h, k in zip(high, hard)) / hard.sum(0)[..., None])
    tex = L * H
    # Even out the light: divide by the broad shade of the skin, keep a third of it.
    lum = tex.mean(-1); issk = skin(tex) * seen * (tex[..., 2] < tex[..., 1] * 2.6); mid = np.median(tex[(issk > 0) & (np.abs(deg) < 60) & (y > 1.60) & (y < 1.72)], 0); print('skin', (mid ** (1 / 2.2) * 255)[::-1].round())
    sm = blur(tex, issk + 1e-6, 42); conf = np.clip(cv2.GaussianBlur(issk, (0, 0), 30) * 2.5, 0, 1)[..., None]
    even = tex * (mid / np.maximum(sm, 1e-3)) ** (.72 * conf)
    # Where no frame saw him: plain skin on the neck and hair-dark on the scalp, both with a little unevenness.
    r = np.random.default_rng(4); n = sum(cv2.resize(r.standard_normal((k, k)).astype(np.float32), (SIZE, SIZE), interpolation=cv2.INTER_CUBIC) * a for k, a in ((24, .035), (96, .025), (500, .03)))
    plain = mid * .93 * (1 + n[..., None]); hair = np.array([.016, .013, .013]) * (1 + n[..., None] * 3)
    top = 1.600 + smooth(np.abs(deg), 85, 120) * .0 ; back = smooth(y, 1.585, 1.63) * smooth(np.abs(deg), 88, 100); scalp = np.clip(np.maximum(back, smooth(y, 1.752, 1.762)), 0, 1)[..., None]
    fill = plain * (1 - scalp) + hair * scalp; a = seen[..., None] * (1 - smooth(y, 1.77, 1.785)[..., None]); a = cv2.GaussianBlur(a.astype(np.float32), (0, 0), 5)[..., None]; a = np.minimum(a, seen[..., None])
    # Under the jaw line: plain skin, so that nothing the chin was hiding is printed on the neck.
    jaw = np.interp(np.abs(deg), [0, 14, 30, 50, 75, 100], [1.561, 1.563, 1.572, 1.590, 1.606, 1.612]); under = smooth(jaw - y, -.004, .012)
    ear = np.exp(-(((np.abs(deg) - 98) / 17) ** 2 + ((y - 1.652) / .042) ** 2) ** 2)          # ears are made separately, under the headphones
    low_n = np.maximum(under, np.clip(ear * 1.6, 0, 1) * (1 - smooth(y, 1.675, 1.70)))[..., None]; even = even * (1 - low_n) + plain * low_n
    dk = even.mean(-1); hairy = smooth(dk, .11, .045) * np.maximum(smooth(y, 1.700, 1.712), smooth(np.abs(deg), 45, 60))          # hair in the pictures has blue sky in it
    grey = dk[..., None] * np.array([.90, .97, 1.13]); even = even * (1 - hairy[..., None]) + grey * hairy[..., None] * .55
    brow = smooth(dk, .16, .06) * smooth(even[..., 0] / np.maximum(even[..., 2], 1e-4), .75, 1.0) * (y > 1.68); even = even * (1 - brow[..., None]) + dk[..., None] * np.array([.42, .48, .58]) * brow[..., None]
    even = even * np.array([.86, .98, 1.03]); plain = plain * np.array([.90, .99, 1.02])
    x = np.sin(d['th']) * .095; r2 = np.random.default_rng(9); hs = cv2.GaussianBlur(cv2.resize(r2.standard_normal((SIZE // 5, SIZE)).astype(np.float32), (SIZE, SIZE)), (0, 0), .8)     # goatee
    go = smooth(.026 + hs * .002 - np.abs(x), -.002, .004) * smooth(1.584 + hs * .002 - np.abs(x) * .16 - y, -.002, .004) * smooth(d['z'], .062, .072) * (np.abs(deg) < 60)
    even = even * (1 - go[..., None] * .93) + np.array([.018, .017, .019]) * go[..., None] * .93; seen = np.maximum(seen, go)
    done = even * a + fill * (1 - a); img = np.clip(done, 0, 1) ** (1 / 2.2)
    e = (img * 255).astype(np.uint8); s = cv2.GaussianBlur(e, (0, 0), 1.6); e = cv2.addWeighted(e, 1.35, s, -.35, 0); cv2.imwrite(out, e); return e

if __name__ == '__main__':
    if len(sys.argv) < 4: main(*sys.argv[1:])
    blend(sys.argv[1], sys.argv[1] + '/skin.png')
    import save
    g = pickle.load(open(sys.argv[1] + '/grid.pkl', 'rb')); nv, nu = g['P'].shape[:2]; uv = np.stack(np.meshgrid((np.arange(nu) * (SIZE - 1) / (nu - 1) + .5) / SIZE, (np.arange(nv) * (SIZE - 1) / (nv - 1) + .5) / SIZE), -1)
    save.parts(sys.argv[1], 'h', [dict(pos=g['P'], nor=np.nan_to_num(g['N'], nan=1.), uv=uv, index=save.grid_index(nv, nu), texture='skin.png', shine=.5)])
