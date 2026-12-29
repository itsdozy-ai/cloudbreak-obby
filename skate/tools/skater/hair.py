"""His hair: short springy curls on top, tapering to skin at the sides, in layers like an onion.
Each layer shows a slice through thousands of small curls."""
import cv2
import numpy as np
from scipy.ndimage import map_coordinates

import head
from shapes import noise, smooth

TOP = np.array([0, 1.70, -.012]); REACH = np.radians(128); LAYERS, ACROSS, TUFTS = 12, 512, 1100
def flat(p):
    """A round map of the scalp, seen from the crown: 0..1 both ways."""
    d = p - TOP; d = d / np.linalg.norm(d, axis=-1, keepdims=True); a = np.arccos(np.clip(d[..., 1], -1, 1)); h = np.hypot(d[..., 0], d[..., 2]) + 1e-9
    return np.stack([.5 + d[..., 0] / h * a / REACH / 2, .5 + d[..., 2] / h * a / REACH / 2], -1)
def unflat(q): 
    x, z = (q[..., 0] - .5) * 2 * REACH, (q[..., 1] - .5) * 2 * REACH; a = np.hypot(x, z); return np.stack([np.sin(a) * x / np.maximum(a, 1e-9), np.cos(a), np.sin(a) * z / np.maximum(a, 1e-9)], -1)

def length(p):
    """How long the hair is at a spot on the head, in metres. Nothing below the hairline."""
    deg = np.degrees(np.abs(np.arctan2(p[..., 0], p[..., 2] - head.AX))); y = p[..., 1]
    line = np.interp(deg, [0, 20, 36, 44, 52, 60, 68, 76, 84, 96, 112, 130, 155, 180], [1.7475, 1.7475, 1.7440, 1.7380, 1.7200, 1.7020, 1.6880, 1.6800, 1.6800, 1.6850, 1.6600, 1.6330, 1.6220, 1.6200])
    fade = np.interp(deg, [0, 36, 50, 62, 80, 110, 180], [.004, .006, .020, .045, .062, .078, .085])        # how far up it takes to reach full length
    t = np.clip((y - line) / fade, 0, 1); full = .020 + .027 * smooth(y, 1.722, 1.775)
    L = full * t ** 1.25; L = L * smooth(y - line, -.001, .003) * (1 + .16 * noise(p, .022, 3)) + .002 * (y > line) 
    band = np.exp(-((p[..., 2] - BAND_Z) / .017) ** 4) * smooth(y, 1.70, 1.74); return np.where(y > line - .001, L * (1 - band) + np.minimum(L, .013) * band, 0)
BAND_Z = -.004

def slices(P_at, seed=2):
    """Pictures of the layers. Black curls; the colour carries how deep in we are."""
    r = np.random.default_rng(seed); S = ACROSS; out = np.zeros((LAYERS, S, S, 2), np.float32); mm = 2 * REACH * .098 / S      # metres a dot
    pts = []; cellsize = .0068 / (2 * REACH * .098); n = int(1 / cellsize)
    for i in range(n):
        for j in range(n): pts.append(((i + r.uniform(.1, .9)) * cellsize, (j + r.uniform(.1, .9)) * cellsize))
    pts = np.array(pts); L = length(P_at(pts)); keep = L > .0045; pts, L = pts[keep], L[keep]
    lean = r.normal(0, .0050, (len(pts), 2)) / (2 * REACH * .098); ph = r.uniform(0, 6.28, len(pts)); full = r.uniform(.74, 1.08, len(pts)); tone = r.uniform(.6, 1.25, len(pts)); big = r.uniform(.8, 1.25, len(pts))
    for k in range(LAYERS):
        h = (k + .3) / LAYERS; al = np.zeros((S * 2, S * 2), np.float32); co = np.zeros_like(al)
        for m in range(len(pts)):
            if h > full[m]: continue
            t = h / full[m]; rad = .0052 * big[m] * np.sqrt(max(1 - t ** 2.2, 0)) * (.38 + .62 * min(1, L[m] / .02)) / mm * 2
            turns = 2.2 * L[m] / .03; a = ph[m] + t * turns * 6.28; c = (pts[m] + lean[m] * t * L[m] / .03) * S * 2 + np.array([np.cos(a), np.sin(a)]) * .0016 / mm * 2
            if rad < .5: continue
            cv2.circle(al, (int(c[0] * 16), int(c[1] * 16)), int(rad * 16), 1., -1, cv2.LINE_AA, 4); cv2.circle(co, (int(c[0] * 16), int(c[1] * 16)), int(rad * 16), tone[m] * (.45 + .55 * h), -1, cv2.LINE_AA, 4)
            for e in range(2):                                   # little gaps and strands inside each curl
                b = a * 1.7 + e * 3.1; q = c + np.array([np.cos(b), np.sin(b)]) * rad * .55; cv2.circle(co, (int(q[0] * 16), int(q[1] * 16)), max(8, int(rad * .30 * 16)), tone[m] * (1.0 if e else .22) * (.5 + .7 * h), -1, cv2.LINE_AA, 4)
        fine = cv2.resize(r.random((S, S)).astype(np.float32), (S * 2, S * 2)); al = np.clip(al - (fine > .80 - .22 * h) * .75 * (h > .25), 0, 1)
        out[k, ..., 0] = cv2.resize(co, (S, S), interpolation=cv2.INTER_AREA); out[k, ..., 1] = cv2.resize(al, (S, S), interpolation=cv2.INTER_AREA)
    return out

def curls(seed=6):
    """Four pictures of a few springs of hair, with the light catching their bends."""
    r = np.random.default_rng(seed); S = ACROSS * 2; out = np.zeros((4, ACROSS, ACROSS, 2), np.float32)
    for k in range(4):
        al = np.zeros((S, S), np.float32); co = np.zeros_like(al)
        for m in range(10):
            t = np.linspace(0, 1, 90); foot = np.array([.5 + r.normal(0, .10), .97]); tip = np.array([.5 + r.normal(0, .23), r.uniform(.10, .42)]); wide = r.uniform(.035, .065); turns = r.uniform(2.2, 4.2); ph = r.uniform(0, 6.28); a = ph + t * turns * 6.28
            c = foot + (tip - foot) * t[:, None] + np.stack([np.cos(a), np.sin(a) * .8], 1) * wide * (.35 + .65 * t[:, None]); near = np.sin(a) * .5 + .5; c = np.clip(c, .03, .97) * S; dark = r.uniform(.6, 1.15)
            for i in range(89):
                p, q = (tuple(int(v * 16) for v in c[j]) for j in (i, i + 1)); th = max(3, int(S * .030 * (1 - .55 * t[i]))); cv2.line(al, p, q, 1., th, cv2.LINE_AA, 4); cv2.line(co, p, q, float(dark * (.22 + .60 * near[i] ** 1.5 + .55 * near[i] ** 9) * (.45 + .55 * t[i])), th, cv2.LINE_AA, 4)
        out[k, ..., 0] = cv2.resize(co, (ACROSS, ACROSS), interpolation=cv2.INTER_AREA); out[k, ..., 1] = cv2.resize(al, (ACROSS, ACROSS), interpolation=cv2.INTER_AREA)
    return out

def tufts(p, grow, L, index, count, seed=11):
    """Curls that stand out of the mass: two crossed cards each, spread evenly over the scalp."""
    r = np.random.default_rng(seed); P, G, l = p.reshape(-1, 3), grow.reshape(-1, 3), L.reshape(-1); T = index[(l[index] > .006).all(1)]; area = np.linalg.norm(np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]), axis=1); got = []
    pick = r.choice(len(T), count * 6, p=area / area.sum()); w = r.dirichlet([1, 1, 1], count * 6); at = (P[T[pick]] * w[..., None]).sum(1); g = (G[T[pick]] * w[..., None]).sum(1); h = (l[T[pick]] * w).sum(1); keep = []
    for i in range(len(at)):
        if len(keep) < count and (not keep or (np.linalg.norm(at[keep] - at[i], axis=1)).min() > .0052): keep.append(i)
    pos, nor, uv, idx, shade = [], [], [], [], []
    for i in keep:
        n = g[i] / np.linalg.norm(g[i]); d = n + r.normal(0, .38, 3); d /= np.linalg.norm(d); s = np.cross(d, r.normal(0, 1, 3)); s /= np.linalg.norm(s); e = np.cross(d, s); tall = min(.015, h[i] * .7) * r.uniform(.8, 1.2); foot = at[i] + n * h[i] * r.uniform(.50, .70); cell = r.integers(4); wide = tall * .62; tone = r.uniform(.75, 1.05)
        for side in (s, e):
            b = len(pos) * 4; pos.append([foot - side * wide, foot + side * wide, foot - side * wide + d * tall, foot + side * wide + d * tall]); nor.append([n] * 4); m = .01; cx, cy = cell % 4, 3
            uv.append([[(cx + m) / 4, (cy + 1 - m) / 4], [(cx + 1 - m) / 4, (cy + 1 - m) / 4], [(cx + m) / 4, (cy + m) / 4], [(cx + 1 - m) / 4, (cy + m) / 4]]); idx += [[b, b + 1, b + 2], [b + 1, b + 3, b + 2]]; shade.append([.55 * tone, .55 * tone, tone, tone])
    print('tufts', len(keep)); return np.array(pos).reshape(-1, 3), np.array(nor).reshape(-1, 3), np.array(uv).reshape(-1, 2), np.array(idx), np.array(shade).reshape(-1)

def make(grid):
    P, N = grid['P'], np.nan_to_num(grid['N'], nan=0); N[0] = [0, 1, 0]; nv, nu = P.shape[:2]
    ui = np.linspace(0, nu - 1, 57); vi = np.linspace(0, .74 * (nv - 1), 34); vv, uu = np.meshgrid(vi, ui, indexing='ij')
    s = lambda T: np.stack([map_coordinates(T[..., k], [vv, uu], order=1) for k in range(3)], -1); p, n = s(P), s(N); n /= np.linalg.norm(n, axis=-1, keepdims=True); L = length(p); q = flat(p)
    # where on the head a spot of the round map is
    big = P[:int(.76 * nv)].reshape(-1, 3); bq = flat(big); from scipy.spatial import cKDTree; tree = cKDTree(bq); at = lambda uv: big[tree.query(uv)[1]]
    pic = slices(at); C = 4; atlas = np.zeros((ACROSS * C, ACROSS * C, 4), np.uint8)
    pic = np.concatenate([pic, curls()])
    for k in range(16):
        y, x = divmod(k, C); t = pic[k, ..., 0]; col = np.stack([16 + 40 * t, 14 + 35 * t, 14 + 33 * t], -1); a = atlas[y * ACROSS:(y + 1) * ACROSS, x * ACROSS:(x + 1) * ACROSS]; a[..., :3] = np.clip(col, 0, 255)[..., ::-1]; a[..., 3] = np.clip(pic[k, ..., 1] * 255, 0, 255)
    grow = n + np.array([0, .30, 0]) * smooth(p[..., 1], 1.70, 1.76)[..., None]; grow /= np.linalg.norm(grow, axis=-1, keepdims=True)
    pos, nor, uv, idx, shade = [], [], [], [], []; w = len(ui); i = np.arange((len(vi) - 1) * w).reshape(len(vi) - 1, w)[:, :-1].ravel(); quads = np.concatenate([np.stack([i, i + w, i + 1], 1), np.stack([i + 1, i + w, i + w + 1], 1)])
    lv = L.reshape(-1)
    for k in range(LAYERS):
        h = (k + .3) / LAYERS; a = p + grow * (L * h * (1 + .10 * noise(p, .016, 7)))[..., None]; y, x = divmod(k, C); m = 1.5 / ACROSS; t = (np.clip(q, m, 1 - m) + [x, y]) / C
        f = quads[(lv[quads] > .0012).any(1)]; f = f[(np.abs(q.reshape(-1, 2)[f] - q.reshape(-1, 2)[f][:, :1]).max((1, 2)) < .2)]
        idx.append(f + len(pos) * len(lv)); pos.append(a.reshape(-1, 3)); nor.append(grow.reshape(-1, 3)); uv.append(t.reshape(-1, 2)); shade.append(np.full(len(lv), .30 + .70 * h ** .8))
    a, b, c, d, e = tufts(p, grow, L, quads, TUFTS); idx.append(d + sum(len(q) for q in pos)); pos.append(a); nor.append(b); uv.append(c); shade.append(e)
    return dict(pos=np.concatenate(pos), nor=np.concatenate(nor), uv=np.concatenate(uv), index=np.concatenate(idx), shade=np.concatenate(shade)), atlas
