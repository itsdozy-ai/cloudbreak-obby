"""Lighter, even skin, and the fine things a video is too coarse to show: pores, single hairs in the brows, stubble, creases in the lips."""
import cv2
import numpy as np
from scipy.ndimage import gaussian_filter as G

TONE = np.array([226, 178, 146.]); OUT = 2048
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def lighter(a):
    lum = a @ [.3, .59, .11]; r, g, b = (a[..., k] for k in range(3)); skin = ss(60, 105, lum) * ss(1.12, 1.3, r / (b + 1)) * ss(1.05, 1.18, r / (g + 1))
    w = G(skin, 60) + 1e-4; m = np.stack([(G(a[..., k] * skin, 60) + 1e-4 * TONE[k]) / w for k in range(3)], -1); want = TONE * ((m @ [.3, .59, .11] / 145) ** .45)[..., None]
    lips = ss(1.62, 1.95, G(r, 1.5) / (G(g, 1.5) + 1)); o = a * (1 + (want / m - 1) * .9 * (G(skin, 1.5) * (1 - .35 * lips))[..., None]); return np.where(o > 225, 225 + 30 * (1 - np.exp(-(o - 225) / 30)), o), skin, lips

def noise(r, k, stretch=(1, 1)): return cv2.resize(r.standard_normal((int(k * stretch[1]), int(k * stretch[0]))).astype(np.float32), (OUT, OUT), interpolation=cv2.INTER_CUBIC)

def finish(bgr, seed=8):
    r = np.random.default_rng(seed); a, skin, lips = lighter(bgr[..., ::-1].astype(float)); up = lambda x: cv2.resize(x.astype(np.float32), (OUT, OUT), interpolation=cv2.INTER_CUBIC)
    o, skin, lips = up(a), np.clip(up(skin), 0, 1) * (1 - np.clip(up(lips), 0, 1)), np.clip(up(lips), 0, 1); o += (o - cv2.GaussianBlur(o, (0, 0), 3.0)) * .55 + (cv2.GaussianBlur(o, (0, 0), 3) - cv2.GaussianBlur(o, (0, 0), 14)) * .18      # crisper
    # The edge of the jaw, where two views meet: only the soft colour stays, so that no line shows.
    v, u = np.mgrid[:OUT, :OUT] / OUT; w = np.abs(u - .5); flat = np.maximum(ss(.085, .125, w) * ss(.55, .60, v), ss(.750, .765, v)); k = cv2.GaussianBlur(skin, (0, 0), 1) ** 2 * (1 - ss(.30, .34, w) * (v < .60)); wide = cv2.GaussianBlur(k, (0, 0), 56) + 1e-3; calm = cv2.GaussianBlur((o * k[..., None]).astype(np.float32), (0, 0), 56) / wide[..., None]
    m = (flat * np.clip(wide * 2, 0, 1))[..., None]; calm = calm * .35 + TONE * (calm @ [.3, .59, .11] / (TONE @ [.3, .59, .11]))[..., None] * .65; o = o * (1 - m) + calm * m; skin = np.maximum(skin, m[..., 0])
    # Pores: little pits, more of them by the nose and on the cheeks; and very soft uneven colour.
    pits = np.zeros((OUT, OUT), np.float32); n = 60000; x, y = r.uniform(0, OUT * 16, n), r.uniform(0, OUT * 16, n)
    for i in range(n): cv2.circle(pits, (int(x[i]), int(y[i])), int(r.uniform(9, 20)), float(r.uniform(.3, 1)), -1, cv2.LINE_AA, 4)
    pits = cv2.GaussianBlur(pits, (0, 0), .8); lit = np.roll(pits, 2, 0); v, u = np.mgrid[:OUT, :OUT] / OUT; cheek = .45 + .55 * np.exp(-(((u - .5) / .17) ** 2 + ((v - .47) / .13) ** 2) ** 2)
    o *= (1 + skin * (cheek * (lit * .045 - pits * .085) + noise(r, 700) * .012 + noise(r, 1500) * .012))[..., None]; o *= 1 + (skin * noise(r, 60))[..., None] * np.array([.008, -.012, -.014])
    mole = np.zeros((OUT, OUT), np.float32)
    for _ in range(14): cv2.circle(mole, (int(r.uniform(.24, .76) * OUT * 16), int(r.uniform(.28, .66) * OUT * 16)), int(r.uniform(14, 28)), float(r.uniform(.15, .5)), -1, cv2.LINE_AA, 4)
    o *= 1 - (cv2.GaussianBlur(mole, (0, 0), 1.2) * skin * .5)[..., None] * np.array([.6, .8, .9])
    # Creases in the lips.
    crease = cv2.GaussianBlur(np.maximum(noise(r, 60, (6, 1)) - .5, 0), (0, 0), .8); o *= 1 - (lips * crease * .10)[..., None]
    # Hairs: wherever the picture is dark between skin (brows, moustache, beard edge, temples) draw single strokes along it.
    lum = o @ np.array([.3, .59, .11], np.float32); wide = cv2.GaussianBlur(lum, (0, 0), 26); face = (np.abs(u - .5) < .255) & (v > .16) & (v < .76); dark = np.clip((wide - lum) / 70, 0, 1) * face
    w = np.abs(u - .5); where = ((v > .315) & (v < .368) & (w > .05) & (w < .20)) | ((v > .535) & (v < .625) & (w < .11) & ~((v < .553) & (w > .03))) | ((v > .665) & (v < .76) & (w < .09)) | ((v < .345) & (w > .20))      # brows, moustache, beard, temples
    dark = dark * cv2.GaussianBlur(where.astype(np.float32), (0, 0), 5) * (1 - lips)
    hair = np.zeros((OUT, OUT), np.float32); ys, xs = np.where(dark > .22); p = dark[ys, xs]; pick = r.choice(len(xs), 4200, p=p / p.sum())
    for i in pick:
        px, py = xs[i], ys[i]; side = np.sign(px / OUT - .5); f = py / OUT
        ang = (-.35 if f < .40 else 1.15) + r.normal(0, .28); d = np.array([np.cos(ang) * side, np.sin(ang)]); L = r.uniform(9, 22); q = np.array([px, py], float); bend = r.normal(0, .02)
        for _ in range(4): e = q + d * L / 4; cv2.line(hair, tuple(int(k * 16) for k in q), tuple(int(k * 16) for k in e), float(r.uniform(.5, 1)), 1, cv2.LINE_AA, 4); q = e; c, s = np.cos(bend * 5), np.sin(bend * 5); d = np.array([d[0] * c - d[1] * s, d[0] * s + d[1] * c])
    o = o * (1 - hair[..., None] * .55) + np.array([34, 25, 22]) * hair[..., None] * .55
    return np.clip(o, 0, 255).round().astype(np.uint8)[..., ::-1]

def arms(c):
    m = np.median(c, 0); return np.clip(c * (1 + (TONE / 255 / m - 1) * .93), 0, .98)
