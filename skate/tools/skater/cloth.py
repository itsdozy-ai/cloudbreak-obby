"""Pictures for the clothes, drawn here: the tee with its own lettering, and denim."""
import cv2
import numpy as np

# Letters as strokes on a 4 by 6 board, drawn fat and slanted.
LETTERS = {'D': [[(0, 0), (0, 6), (2.2, 6), (3.6, 4.6), (3.6, 1.4), (2.2, 0), (0, 0)]], 'O': [[(1.2, 0), (0, 1.3), (0, 4.7), (1.2, 6), (2.5, 6), (3.7, 4.7), (3.7, 1.3), (2.5, 0), (1.2, 0)]], 'Z': [[(0, 6), (3.7, 6), (0, 0), (3.8, 0)]], 'Y': [[(0, 6), (1.9, 3), (3.8, 6)], [(1.9, 3), (1.9, 0)]],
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
    """Left half: the front, right half: the back. Half a metre across each, 0.72 high, from y 1.53 down."""
    im = np.zeros((size, size, 3), np.float32) + [.150, .142, .140]; im *= (1 + cloudy(size, 1, ((40, .05), (200, .04), (size, .07))))[..., None]
    m = size / 1.0; W = int(size / 2); at = lambda x, y: (W / 2 + x * W / .5, (1.53 - y) * size / .72); mint = np.array([.70, .89, .62]); 
    ink = np.zeros((size, size), np.float32); inner = np.zeros_like(ink); s = .0148 * W / .5; x, y = at(-.142, 1.185); word(ink, 'DOZY', x, y, s, 1.75, arch=.55); word(inner, 'DOZY', x, y, s, .30, arch=.55)
    rows = np.arange(size)[:, None]; stripe = .5 + .5 * np.sin(rows * 2 * np.pi / 7.); fillv = np.clip(ink * (.25 + .75 * (stripe > .32)), 0, 1) * (1 - inner * .9)
    x, y = at(-.128, 1.140); small = np.zeros_like(ink); word(small, 'SKATE', x, y, .0082 * W / .5, .95, slant=.16, gap=5.6); fillv = np.maximum(fillv, small)
    wide = np.zeros_like(ink); x, y = at(-.142, 1.115); cv2.line(wide, (int(x), int(y)), (int(x + .30 * W / .5), int(y)), 1., 5, cv2.LINE_AA); fillv = np.maximum(fillv, wide)
    b = np.zeros_like(ink); x, y = at(-.075, 1.375); word(b, 'DOZY', x + W, y, .0076 * W / .5, 1.25); fillv = np.maximum(fillv, b)
    crack = np.clip(1.0 - np.maximum(cloudy(size, 5, ((160, .5), (420, .5))) - 1.25, 0) * 1.5, .35, 1); a = (fillv * crack * .94)[..., None]; im = im * (1 - a) + mint[::-1] * a
    return (np.clip(im, 0, 1) * 255).astype(np.uint8)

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
