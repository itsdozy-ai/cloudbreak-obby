"""Pictures for the clothes, drawn here: the tee with its own lettering, and denim."""
import cv2
import numpy as np

# Letters as strokes on a 4 by 6 board, drawn fat and slanted.
LETTERS = {'8': [[(1.2, 3.1), (.3, 4), (.3, 5.1), (1.2, 6), (2.5, 6), (3.4, 5.1), (3.4, 4), (2.5, 3.1), (1.2, 3.1), (0, 2.1), (0, 1), (1.1, 0), (2.6, 0), (3.7, 1), (3.7, 2.1), (2.5, 3.1)]], 'D': [[(0, 0), (0, 6), (2.2, 6), (3.6, 4.6), (3.6, 1.4), (2.2, 0), (0, 0)]], 'O': [[(1.2, 0), (0, 1.3), (0, 4.7), (1.2, 6), (2.5, 6), (3.7, 4.7), (3.7, 1.3), (2.5, 0), (1.2, 0)]], 'Z': [[(0, 6), (3.7, 6), (0, 0), (3.8, 0)]], 'Y': [[(0, 6), (1.9, 3), (3.8, 6)], [(1.9, 3), (1.9, 0)]],
           'S': [[(3.6, 5), (2.6, 6), (1, 6), (0, 5), (0, 4), (1, 3.1), (2.7, 2.9), (3.7, 2), (3.7, 1), (2.7, 0), (1, 0), (0, 1)]], 'K': [[(0, 0), (0, 6)], [(3.6, 6), (0, 2.6)], [(1.4, 3.8), (3.8, 0)]], 'A': [[(0, 0), (1.9, 6), (3.8, 0)], [(.8, 2), (3, 2)]], 'T': [[(0, 6), (3.8, 6)], [(1.9, 6), (1.9, 0)]], 'E': [[(3.5, 6), (0, 6), (0, 0), (3.5, 0)], [(0, 3.1), (3, 3.1)]]}
def word(im, text, x, y, size, fat, slant=.16, gap=5.0, arch=0.):
    n = len(text)
    for i, c in enumerate(text):
        for line in LETTERS[c]:
            pts = []
            for a, b in line: u = i * gap + a; lift = arch * (1 - ((u - n * gap / 2 + .5) / (n * gap / 2)) ** 2); pts.append([(x + (u + b * slant) * size), (y - (b * (1 + lift * .5) + lift * 1.2) * size)])
            cv2.polylines(im, [np.round(np.array(pts) * 16).astype(np.int32)], False, 1., int(fat * size), cv2.LINE_AA, 4)
def cloudy(s, seed, sizes): r = np.random.default_rng(seed); return sum(cv2.resize(r.standard_normal((k, k)).astype(np.float32), (s, s), interpolation=cv2.INTER_CUBIC) * a for k, a in sizes)

def tee(size=1024):
    """Left half: the front, right half: the back. Half a metre across each, 0.72 high, from y 1.53 down. The print is his own: a dozing moon with headphones."""
    k = 2; size *= k; r = np.random.default_rng(12); im = np.zeros((size, size, 3), np.float32) + [.150, .142, .140]; im *= (1 + cloudy(size, 1, ((40, .05), (200, .04), (1024, .05))))[..., None]
    yy, xx = np.mgrid[:size, :size]; im *= (1 + .07 * np.sin(xx * np.pi / 2.5) * (.5 + .5 * np.sin(yy * np.pi / 3)))[..., None]                     # the knit
    W = size // 2; u = W / .5; at = lambda x, y: (W / 2 + x * u, (1.53 - y) * size / .72); v = size / .72
    cream, mint, amber, night = ([.80, .90, .95], [.64, .82, .40], [.28, .62, .93], [.42, .26, .22])
    def put(mask, col): nonlocal im; crack = np.clip(1 - np.maximum(CR - 1.3, 0) * 1.4, .4, 1); m = (np.clip(mask, 0, 1) * crack * .95)[..., None]; im = im * (1 - m) + np.array(col) * m
    CR = cloudy(size, 5, ((160, .5), (900, .5))); new = lambda: np.zeros((size, size), np.float32); P = lambda x, y: tuple(int(q * 16) for q in at(x, y)); ell = lambda m, x, y, rx, ry, val=1., th=-1, a0=0, a1=360, rot=0: cv2.ellipse(m, tuple(int(q) for q in at(x, y)), (int(rx * u), int(ry * v)), rot, a0, a1, val, th, cv2.LINE_AA)
    disc = new(); ell(disc, 0, 1.262, .098, .098); put(disc, night)
    moon = new(); ell(moon, -.004, 1.266, .068, .068); ell(moon, .030, 1.280, .054, .054, 0.); put(moon, amber)
    eye = new(); ell(eye, -.040, 1.262, .012, .009, 1., 5 * k, 10, 170); put(eye, [.12, .10, .12])
    cups = new(); ell(cups, -.004, 1.270, .078, .080, 1., 7 * k, 195, 330); put(cups, cream); cups = new(); ell(cups, -.072, 1.252, .015, .024); put(cups, cream); cups = new(); ell(cups, -.074, 1.252, .008, .014); put(cups, mint)
    zed = new(); 
    for x, y, q in ((.030, 1.262, .0030), (.050, 1.283, .0040), (.068, 1.309, .0052)): word(zed, 'Z', *at(x, y), q * u, 1.15, slant=0)
    put(zed, cream)
    dots = new(); 
    for x, y in ((-.075, 1.318), (.010, 1.345), (.080, 1.262), (.020, 1.190), (-.052, 1.188)): ell(dots, x, y, .0022, .0022)
    put(dots, cream)
    name = new(); word(name, 'SK8TE', *at(-.122, 1.085), .0102 * u, 1.45, slant=0); put(name, cream); small = new(); word(small, 'DOZY', *at(-.046, 1.050), .0043 * u, 1.0, slant=0, gap=6.); put(small, mint)
    back = new(); word(back, 'DOZY', *(np.array(at(-.052, 1.395)) + [W, 0]), .0054 * u, 1.45, slant=0); put(back, cream)
    for y in (1.488, 1.484): 
        q = int(at(0, y)[1]); im[q:q + 2, ::1] *= np.where(np.arange(size) % 12 < 8, 1.35, .9)[None, :, None]                       # stitching under the collar
    im = cv2.resize(np.clip(im, 0, 1), (size // k, size // k), interpolation=cv2.INTER_AREA); return (im * 255).astype(np.uint8)

def denim(size=512):
    y, x = np.mgrid[0:size, 0:size]; r = np.random.default_rng(3); twill = .5 + .5 * np.sin((x + y) * 2 * np.pi / 6.); warp = np.tile(cv2.GaussianBlur(r.standard_normal((1, size)).astype(np.float32), (0, 0), .7), (size, 1)); slub = cv2.GaussianBlur(np.tile(r.standard_normal((size, size)).astype(np.float32), (3, 3)), (0, 0), sigmaX=.6, sigmaY=9)[size:2 * size, size:2 * size]
    v = .60 + .13 * twill + .05 * warp + .45 * slub + .03 * r.standard_normal((size, size)); return (np.clip(np.stack([v * 1.16, v * .98, v * .80], -1) * .86, 0, 1) * 255).astype(np.uint8)

def side_uv(P, N, F):
    """Front triangles use the left half of the tee's picture, back ones the right half."""
    back = N[F].mean(1)[:, 2] < 0; n = len(P); uv = lambda flip: np.stack([np.clip(((-P[:, 0] if flip else P[:, 0]) + .25) / .5, .004, .996) * .5 + (.5 if flip else 0), np.clip((1.53 - P[:, 1]) / .72, .003, .997)], 1)
    return np.r_[np.arange(n), np.arange(n)], np.r_[uv(False), uv(True)], F + np.where(back, n, 0)[:, None]
def leg_uv(P, F, tile=.17):
    side = np.where(P[:, 0] >= 0, 1, -1); a = np.arctan2((np.abs(P[:, 0]) - .10), P[:, 2]) ; uv = np.stack([a * .095 / tile, -P[:, 1] / tile], 1); cross = np.ptp(a[F], axis=1) > np.pi; n = len(P); F = F.copy(); lowa = a[F] < 0; F[cross] = np.where(lowa[cross], F[cross] + n, F[cross])
    return np.r_[np.arange(n), np.arange(n)], np.r_[uv, uv + [2 * np.pi * .095 / tile, 0]], F
def tidy(m):
    """Drops corners that nothing uses."""
    use, F = np.unique(m['index'], return_inverse=True); return {k: (F.reshape(-1, 3) if k == 'index' else v[use] if isinstance(v, np.ndarray) else v) for k, v in m.items()}
