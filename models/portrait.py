"""A head seen up close: finer mesh, its own picture, and hair laid strand by strand.

Everything is drawn from the numbers below. Places are given on MakeHuman's plain
base head (tens of centimetres: chin 6.16, mouth 6.60, eyes 7.31, crown 8.49, face
towards +z), so they stay put however the head is shaped or posed.
"""
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

import cloth
import human as H
import looks as L
from pack import Piece, normals
from paint import noise, picture, spread

smooth, SIZE = L.smooth, L.SIZE


# ---------------------------------------------------------------- mesh
def finer(v, f, uv, n, c, which, bulge=0.7):
    """Cuts the triangles in `which` in four, with the new corners lifted onto a smooth
    curve. c rides along (places on the base head). Edges at the border of `which` stay
    where they were, so whatever is next door still meets them."""
    rest, f = f[~which], f[which]
    e = np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), axis=1)
    pairs, back = np.unique(e, axis=0, return_inverse=True)
    back = back.reshape(-1)
    _, same = np.unique(np.round(v, 5), axis=0, return_inverse=True)
    same = same.reshape(-1)
    spots = np.sort(same[pairs], axis=1)
    _, which = np.unique(spots, axis=0, return_inverse=True)
    which = which.reshape(-1)
    open_ = np.bincount(which[back], minlength=which.max() + 1)[which] == 1
    a, b = pairs[:, 0], pairs[:, 1]
    mid = (v[a] + v[b]) / 2
    lift = -(((mid - v[a]) * n[a]).sum(1)[:, None] * n[a] + ((mid - v[b]) * n[b]).sum(1)[:, None] * n[b]) / 2
    # Never far, or sharp folds would turn over.
    far = np.linalg.norm(lift, axis=1) * bulge
    most = np.linalg.norm(v[a] - v[b], axis=1) * 0.11
    new = mid + lift * (bulge * np.minimum(1, most / np.maximum(far, 1e-9)) * ~open_)[:, None]
    m = back.reshape(3, -1) + len(v)
    out = np.concatenate([rest] + [np.stack(t, 1) for t in ((f[:, 0], m[0], m[2]), (m[0], f[:, 1], m[1]), (m[2], m[1], f[:, 2]), (m[0], m[1], m[2]))])
    return np.concatenate([v, new]), out, np.concatenate([uv, (uv[a] + uv[b]) / 2]), np.concatenate([c, (c[a] + c[b]) / 2])


def shared_normals(v, f, others):
    """Normals that agree with the pieces next door."""
    vs, fs, at = [v], [f], len(v)
    for ov, of in others:
        vs.append(ov); fs.append(of + at); at += len(ov)
    return normals(np.concatenate(vs), np.concatenate(fs))[:len(v)]


def held(v, rest, others):
    """A face that has moved, but still meets the head round its edge."""
    return np.where((cKDTree(others).query(rest)[0] < 1e-5)[:, None], rest, v)


def tree(v, f):
    from mathutils.bvhtree import BVHTree
    return BVHTree.FromPolygons([tuple(p) for p in v], [tuple(int(k) for k in t) for t in f])


def hollows(v, n, bvh, reach=0.13, rays=56):
    """How open to the sky each corner is, from 0 (deep in a fold) to 1."""
    from mathutils import Vector
    rng = np.random.default_rng(1)
    d = rng.normal(0, 1, (rays, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True)
    out = np.ones(len(v))
    for i in range(len(v)):
        way = d + n[i] * 1.02
        way /= np.linalg.norm(way, axis=1, keepdims=True)
        p, hit = Vector(v[i] + n[i] * 0.0025), 0.0
        for w in way:
            far = bvh.ray_cast(p, Vector(w), reach)[3]
            if far is not None: hit += 1 - far / reach * 0.6
        out[i] = 1 - hit / rays
    return out


# ---------------------------------------------------------------- strands on the picture
class Pen:
    """Draws hairs on the picture of the face by where they are on the head."""
    def __init__(self, place, on, seed=1):
        self.place, self.on, self.rng = place, on, np.random.default_rng(seed)
        self.dx, self.dy = np.gradient(place, axis=1), np.gradient(place, axis=0)
        self.area = np.linalg.norm(np.cross(self.dx, self.dy), axis=-1) * on
        self.area = np.minimum(self.area, np.percentile(self.area[on], 99))

    def roots(self, mask, count):
        p = (np.clip(mask, 0, 1) * self.area).reshape(-1)
        k = self.rng.choice(len(p), count, p=p / p.sum())
        return np.stack([k % SIZE, k // SIZE], 1) + self.rng.random((count, 2)), mask.reshape(-1)[k]

    def draw(self, roots, way, long, wide=1.0, steps=5, dark=(0.55, 1.0), up=3):
        """way(place, t) gives each hair's direction; long and wide are in tens of cm and pixels."""
        n = len(roots)
        at, long, wide = roots.copy(), np.broadcast_to(long, (n,)), np.broadcast_to(wide, (n,))
        path = [at.copy()]
        for k in range(steps - 1):
            i = np.clip(at, 0, SIZE - 1).astype(int)
            a, b, p = self.dx[i[:, 1], i[:, 0]], self.dy[i[:, 1], i[:, 0]], self.place[i[:, 1], i[:, 0]]
            w = way(p, k / (steps - 1))
            w = w / np.maximum(np.linalg.norm(w, axis=1, keepdims=True), 1e-9)
            aa, bb, ab, wa, wb = (a * a).sum(1), (b * b).sum(1), (a * b).sum(1), (w * a).sum(1), (w * b).sum(1)
            det = np.maximum(aa * bb - ab ** 2, 1e-12)
            step = np.stack([wa * bb - wb * ab, wb * aa - wa * ab], 1) / det[:, None]
            size = np.linalg.norm(step, axis=1, keepdims=True)
            step *= np.minimum(1, 900 / np.maximum(size, 1e-9))
            at = at + step * (long / (steps - 1))[:, None]
            path.append(at.copy())
        path = np.stack(path, 1) * up
        im = Image.new("L", (SIZE * up, SIZE * up))
        d = ImageDraw.Draw(im)
        for one, w, s in zip(path, wide * up, self.rng.uniform(*dark, n)):
            for k in range(steps - 1):
                d.line([tuple(one[k]), tuple(one[k + 1])], fill=int(255 * s), width=max(1, int(round(w * (1 - 0.65 * k / (steps - 1))))))
        return np.asarray(im.resize((SIZE, SIZE), Image.BOX)) / 255.0 * self.on


# ---------------------------------------------------------------- where hair grows
def fringe(c):
    """The edge of the hair: a wide, gently arched line across the brow that rounds off
    at the corners, comes down the temples, and a tall fade over the ears and round the
    nape. Gives how far inside the front edge a place is, and how full the hair is
    there (0 to 1)."""
    x, y, z = np.abs(c[..., 0]), c[..., 1], c[..., 2]
    front = 8.075 - 0.20 * x ** 2 - 0.55 * np.maximum(x - 0.40, 0) ** 2
    temple = np.interp(y, [7.30, 7.42, 7.52, 7.60, 7.68, 7.76, 7.90, 8.10], [0.50, 0.58, 0.68, 0.80, 0.88, 0.91, 0.915, 0.90])
    # The two lines melt into each other, which rounds the corner.
    a, b, soft = y - front, (temple - z) * 0.85, 0.042
    inside = soft * np.logaddexp(a / soft, b / soft)
    side = smooth(-0.12, 0.20, z)
    low = 6.87 + 0.44 * side
    full = np.clip((y - low) / (0.38 + 0.36 * side), 0, 1)
    return inside, full


def brow_mask(c, o):
    x, y = np.abs(c[..., 0]), c[..., 1]
    t = (x - 0.097) / (0.545 - 0.097)
    k = np.clip(t, 0, 1)
    middle = o["brow_y"] + np.interp(k, [0, 0.35, 0.66, 0.85, 1], [0.012, 0.022, 0.025, 0.006, -0.034])
    half = o["brow"] * np.interp(k, [0, 0.12, 0.5, 0.72, 1], [0.45, 0.86, 1.0, 0.80, 0.22])
    d = (y - middle) / half
    return (c[..., 2] > 0.75) * smooth(-0.08, 0.26, t) * smooth(1.04, 0.90, t) * smooth(1.25, 0.72, np.abs(d)), t, d


def goatee_mask(c):
    """A round patch on the chin only, wrapping under it."""
    x, y, z = np.abs(c[..., 0]), c[..., 1], c[..., 2]
    r = np.sqrt((x / 0.222) ** 2 + (np.maximum(y - 6.215, 0) / 0.145) ** 2 + (np.minimum(y - 6.215, 0) / 0.30) ** 2)
    return smooth(1.10, 0.80, r) * smooth(0.98, 1.12, z)


def soul_mask(c):
    """The soft tuft under the lip, wider at the top."""
    x, y, z = np.abs(c[..., 0]), c[..., 1], c[..., 2]
    wide = np.interp(y, [6.37, 6.42, 6.48], [0.026, 0.040, 0.062])
    return smooth(wide * 1.3, wide * 0.4, x) * smooth(6.492, 6.462, y) * smooth(6.345, 6.40, y) * (z > 1.2)


def mustache_mask(c):
    """Thin, parted under the nose, following the lip down past its corners."""
    x, y, z = np.abs(c[..., 0]), c[..., 1], c[..., 2]
    line = np.interp(x, [0, 0.05, 0.10, 0.17, 0.23, 0.275, 0.31], [6.742, 6.756, 6.752, 6.724, 6.680, 6.628, 6.590])
    half = np.interp(x, [0, 0.05, 0.12, 0.20, 0.27, 0.31], [0.012, 0.020, 0.026, 0.025, 0.018, 0.008])
    return (z > 1.0) * smooth(1.25, 0.6, np.abs(y - line) / half) * smooth(0.012, 0.050, x) * smooth(0.300, 0.235, x)


def lip_masks(c):
    """The upper lip, the lower lip, and how far across the mouth a place is."""
    x, y, z = np.abs(c[..., 0]), c[..., 1], c[..., 2]
    k = np.clip(x / 0.232, 0, 1.2)
    top = 6.604 + (0.100 + 0.016 * np.exp(-((x - 0.055) / 0.035) ** 2)) * np.sqrt(np.clip(1 - k ** 1.7, 0, 1))
    bottom = 6.596 - 0.098 * np.sqrt(np.clip(1 - k ** 2.2, 0, 1))
    soft = 0.012
    whole = smooth(-soft, soft, top - y) * smooth(-soft, soft, y - bottom) * smooth(1.04, 0.94, k) * (z > 1.15)
    split = smooth(6.590, 6.612, y)
    return whole * split, whole * (1 - split), k


_lids = None
def lids():
    """The edges of the eyelids, on the base head: corner numbers for each eye, going
    round, and which of them are on the upper lid."""
    global _lids
    if _lids is None:
        v, _, quads, _, _ = H.base()
        q = quads[L.quads_of(["face"])[1] == "face"]
        edges = np.sort(np.concatenate([q[:, [k, (k + 1) % 4]] for k in range(4)]), axis=1)
        one, count = np.unique(edges, axis=0, return_counts=True)
        middle = lambda k: np.abs(np.abs(v[k, 0]) - 0.31) + np.abs(v[k, 1] - 7.29) * 2 < 0.24
        ring = {int(k) for k in one[count == 1].reshape(-1) if middle(int(k))}
        seen = set(ring)
        for _ in range(3): # the skin turns in under the lid for three rows
            ring = {int(k) for a, b in one for k in (a, b) if (int(a) in ring or int(b) in ring)} - seen
            seen |= ring
        _lids = []
        for s in (-1, 1):
            k = np.array([i for i in ring if np.sign(v[i, 0]) == s])
            p = v[k] - v[k].mean(0)
            k = k[np.argsort(np.arctan2(p[:, 1] * 2.5, p[:, 0] * s))]
            _lids.append((k, v[k, 1] > np.interp(np.abs(v[k, 0]), [0.175, 0.44], [7.262, 7.300])))
    return _lids


def lid_lines():
    """Fine points along both upper lids and both lower lids of the base head."""
    v = H.base()[0]
    up, low = [], []
    for k, top in lids():
        for i in range(len(k)):
            j = (i + 1) % len(k)
            t = np.linspace(0, 1, 12)[:, None]
            (up if top[i] or top[j] else low).append(v[k[i]] * (1 - t) + v[k[j]] * t)
    return np.concatenate(up), np.concatenate(low)


# ---------------------------------------------------------------- the picture
UNDER = np.array([0.93, 0.90, 0.88]) # skin below the jaw, a little darker than the face


def paint(o, open_sky):
    """Returns the function that L.skin_picture calls to finish the face by hand."""
    def hand(a, place, facing, on, tone):
        x, y, z = place[..., 0], place[..., 1], place[..., 2]
        side = np.abs(x)
        pen = Pen(place, on, 11)
        rng = np.random.default_rng(12)
        hair = np.array(o["hair"]) / 255.0
        def ink(mask, color, strength=1.0):
            nonlocal a
            m = np.clip(mask * strength, 0, 1)[..., None]
            a = a * (1 - m) + np.asarray(color) / 255.0 * m
        def tint(mask, by):
            nonlocal a
            a = a * (1 + (np.array(by) - 1) * mask[..., None])
        def blob(cx, cy, wx, wy, near=0.8):
            return on * (z > near) * np.exp(-((side - cx) / wx) ** 2 - ((y - cy) / wy) ** 2)
        # The source's own shading is kept, but gently: evened out over large distances.
        weight = gaussian_filter(on.astype(float), 26)
        broad = np.stack([gaussian_filter(a[..., k] * on, 26) for k in range(3)], -1) / np.maximum(weight, 1e-3)[..., None]
        a = np.where(on[..., None], a / np.maximum(broad, 0.02) * (0.42 * broad + 0.58 * tone), a)
        # Living skin: broad warm and cool patches, small blotches, pores, a few freckles.
        tint(on * (noise(on.shape, 120, 21, 2) - 0.5) * 2, (1.05, 1.02, 0.97))
        tint(on * (noise(on.shape, 26, 22, 3) - 0.5) * 2, (1.05, 1.00, 0.96))
        fine = rng.random(on.shape)
        pores = gaussian_filter(fine, 0.9) - gaussian_filter(fine, 2.6)
        pores /= pores.std()
        oily = blob(0, 6.98, 0.24, 0.16) + blob(0.33, 6.95, 0.20, 0.18) * 0.8 + blob(0, 7.75, 0.4, 0.2) * 0.5
        a *= (1 + on * pores * (0.012 + 0.020 * np.clip(oily, 0, 1)))[..., None]
        for cx, cy, r in ((0.38, 7.02, 0.007), (-0.31, 7.10, 0.006), (-0.47, 6.86, 0.007), (0.52, 7.16, 0.006), (0.19, 7.66, 0.005), (-0.24, 6.98, 0.005), (0.30, 6.80, 0.006)):
            ink(on * (z > 0.8) * np.exp(-((x - cx) ** 2 + (y - cy) ** 2) / r ** 2), tone * 255 * 0.52, 0.45)
        # Color by place: redder nose, cheeks and ears, golden brow, deeper round the
        # mouth and eyes, and the light rolling off towards the jaw.
        tint(blob(0, 6.95, 0.19, 0.10, 1.3), (1.045, 0.975, 0.955))
        tint(blob(0.40, 6.98, 0.19, 0.16), (1.06, 0.97, 0.94))
        tint(blob(0, 7.74, 0.42, 0.20), (1.05, 1.045, 1.02))
        tint(blob(0.33, 7.20, 0.17, 0.055), (0.95, 0.92, 0.92))
        tint(blob(0.30, 7.40, 0.19, 0.05), (0.97, 0.94, 0.92))
        tint(blob(0.0, 6.66, 0.33, 0.17), (0.95, 0.92, 0.90))
        under = np.maximum(smooth(6.62, 6.30, y - side * 0.25) * smooth(0.0, 0.3, z), smooth(7.05, 6.80, y) * smooth(0.45, 0.15, z))
        tint(on * np.maximum(under, smooth(6.45, 6.25, y)), UNDER)
        a = np.where(on[..., None], a, (0.35 * a + 0.65 * tone) * UNDER)
        tint(on * smooth(0.72, 0.45, z) * (y < 7.4) * (y > 6.75), (1.01, 0.97, 0.955))
        nape = (0.85 * on * smooth(6.98, 6.84, y) * smooth(0.50, 0.25, z))[..., None]
        a = a * (1 - nape) + tone * UNDER * nape
        # Folds and hollows, worked out from the head's real shape.
        lid = blob(0.31, 7.345, 0.17, 0.045) # seen in full when the eyes close
        shut = np.clip(1 - open_sky, 0, 1) * (1 - 0.75 * np.clip(lid * 1.3, 0, 1))
        a = a * (1 - 0.7 * np.clip(lid * 1.4, 0, 1)[..., None]) + tone * [0.90, 0.86, 0.85] * 0.7 * np.clip(lid * 1.4, 0, 1)[..., None]
        a = np.where(on[..., None], a * (1 - np.clip(shut[..., None] * np.array([0.62, 0.78, 0.86]) * 0.95, 0, 0.93)), a)
        # Shine on the high points.
        shine = blob(0, 7.18, 0.045, 0.16, 1.3) * 0.7 + blob(0, 7.00, 0.07, 0.05, 1.4) + blob(0.43, 7.16, 0.12, 0.05) * 0.6 + blob(0, 7.72, 0.30, 0.12) * 0.45 + blob(0, 6.735, 0.018, 0.03, 1.4) * 0.3
        a = a + (shine * o.get("shine", 0.05))[..., None] * np.array([1.0, 0.92, 0.82])
        # Lips: fuller and pinker below, a darker edge above, fine creases.
        upper, lower, across = lip_masks(place)
        upper, lower = upper * on, lower * on
        crease = noise(on.shape, 5, 31, 2)
        lines = np.interp((x * 260) % 256, np.arange(256), rng.random(256))
        grain = 1 + 0.10 * (lines - 0.5) + 0.12 * (crease - 0.5)
        top, low = np.array(o["lips"][0]) / 255.0, np.array(o["lips"][1]) / 255.0
        rim = np.clip(gaussian_filter(upper + lower, 3.0), 0, 1)
        ink(rim * (1 - rim) * 4 * (upper + lower < 0.98), tone * 255 * [0.72, 0.60, 0.58], 0.38)
        for mask, color, k in ((upper, top, 0.80), (lower, low, 0.84)):
            deep = color * (1 - 0.22 * smooth(0.45, 1.0, across))[..., None]
            light = np.clip(a.mean(2) / max(tone.mean(), 0.05), 0.55, 1.25)[..., None] ** 0.8
            m = (mask * k)[..., None]
            a = a * (1 - m) + deep * grain[..., None] * light * m
        a += (lower * np.exp(-((y - 6.535) / 0.022) ** 2 - (x / 0.11) ** 2) * 0.075)[..., None]
        ink(on * (z > 1.15) * np.exp(-((y - 6.601) / 0.010) ** 2) * smooth(0.245, 0.215, side), (70, 30, 28), 0.72)
        # Eyelids: the dark line of the lashes, and a soft crease above.
        near = on & (z > 0.9) & (np.abs(side - 0.31) < 0.25) & (np.abs(y - 7.29) < 0.2)
        for line, wide, k in zip(lid_lines(), (0.0085, 0.007), (0.88, 0.36)):
            far = np.full(on.shape, 9.0)
            far[near] = cKDTree(line).query(place[near])[0]
            ink(np.exp(-(far / wide) ** 2), (30, 19, 16), k)
        fold = on * (z > 0.9) * np.exp(-((y - (7.398 - 1.5 * (side - 0.32) ** 2)) / 0.010) ** 2) * smooth(0.13, 0.20, side) * smooth(0.53, 0.45, side)
        ink(fold, tone * 255 * 0.45, 0.40)
        # Eyebrows, hair by hair.
        mask, t, d = brow_mask(place, o)
        mask = mask * on
        inner = 0.45 + 0.55 * smooth(0.02, 0.34, t)
        haze = mask * inner * smooth(1.15, -0.1, d) # thin along the top edge
        ink(gaussian_filter(haze, 3.0), hair * 255 + [34, 20, 13], 0.62)
        def way(p, s):
            sd = np.sign(p[:, 0])
            k = np.clip((np.abs(p[:, 0]) - 0.097) / 0.448, 0, 1)
            _, _, up = brow_mask(p, o)
            lean = np.interp(k, [0, 0.12, 0.4, 0.75, 1], [1.5, 0.75, 0.30, -0.10, -0.45]) - 0.45 * up * smooth(0.1, 0.5, k)
            return np.stack([sd, lean + rngs[:len(p)], 0 * k], 1)
        n = 1150
        rngs = rng.normal(0, 0.16, n)
        roots, _ = pen.roots(mask ** 1.3 * inner * smooth(1.3, -0.3, d), n)
        ink(pen.draw(roots, way, rng.uniform(0.040, 0.075, n), 0.95, dark=(0.25, 0.85)), hair * 255 + [14, 7, 4], 0.86)
        # Mustache, the tuft under the lip, the goatee, and a day's shadow on the jaw.
        lean = rng.normal(0, 0.35, (6000, 3))
        def fall(p, s):
            sd = np.sign(p[:, 0])
            return np.stack([sd * 0.75, -0.65 - 0.9 * smooth(0.15, 0.3, np.abs(p[:, 0])), 0 * sd], 1) + lean[:len(p)] * 0.6
        def down(p, s):
            return np.stack([-0.5 * p[:, 0], np.full(len(p), -1.0), -0.6 * (p[:, 1] < 6.25)], 1) + lean[:len(p)] * (0.8 + s)
        mask = mustache_mask(place) * on
        ink(gaussian_filter(mask, 2.0), hair * 255 + [34, 13, 5], 0.24 * o["mustache"])
        roots, _ = pen.roots(mask, 620)
        ink(pen.draw(roots, fall, rng.uniform(0.022, 0.045, 620), 1.1, dark=(0.4, 0.95)), hair * 255, o["mustache"])
        mask = soul_mask(place) * on
        roots, _ = pen.roots(mask, 160)
        ink(pen.draw(roots, down, rng.uniform(0.02, 0.04, 160), 1.0, dark=(0.3, 0.9)), hair * 255, 0.72)
        ink(gaussian_filter(mask, 2.5), hair * 255 + [34, 16, 8], 0.30)
        mask = goatee_mask(place) * on
        ink(gaussian_filter(mask, 2.0), hair * 255 + 8, 0.80)
        roots, _ = pen.roots(np.clip(gaussian_filter(mask, 3.0), 0, 1), 3000)
        ink(pen.draw(roots, down, rng.uniform(0.03, 0.06, 3000), 1.2, dark=(0.5, 1.0)), hair * 255 * 0.8, 1.0)
        jaw = on * smooth(6.60, 6.42, y - side * 0.42) * (z > 0.35) * smooth(0.25, 0.6, z) * (1 - goatee_mask(place)) * smooth(0.30, 0.36, np.hypot(side, (y - 6.6) * 1.6)) + mustache_mask(place) * 0.0
        jaw = np.clip(jaw + on * (z > 1) * smooth(0.36, 0.30, side) * smooth(6.86, 6.80, y) * smooth(6.71, 6.75, y) * 0.6, 0, 1)
        ink(gaussian_filter(jaw, 4), tone * 255 * [0.62, 0.62, 0.66], 0.8 * o["stubble"])
        roots, _ = pen.roots(jaw, 2600)
        ink(pen.draw(roots, down, 0.010, 0.9, 2, dark=(0.3, 0.8)), hair * 255 + 16, 2.2 * o["stubble"])
        # The hair's own skin: dark under the curls, and clipped shorter and shorter
        # down the fade until only skin is left.
        inside, full = fringe(place)
        edge = smooth(-0.006, 0.016, inside + 0.012 * (noise(on.shape, 9, 41, 2) - 0.5)) * on
        faded = np.clip(full / 0.46, 0, 1) + 0.10 * (noise(on.shape, 34, 42, 2) - 0.5) * (full > 0)
        ink(gaussian_filter(edge * smooth(0.05, 1.0, faded) ** 1.1, 1.6), hair * 255 * (1.1 - 0.85 * smooth(0.45, 1.0, faded))[..., None], 0.97)
        n = 15000
        short = edge * smooth(0.0, 0.45, full) * smooth(0.85, 0.5, full)
        roots, dense = pen.roots(short, n)
        spin = rng.normal(0, 1, (n, 3))
        ink(pen.draw(roots, lambda p, s: spin[:len(p)] + [0, -0.6, 0], rng.uniform(0.004, 0.009, n) + 0.010 * dense, 0.9, 3, dark=(0.25, 0.75)), hair * 255, 0.80)
        n = 1500
        roots, _ = pen.roots(on * smooth(0.035, 0.0, np.abs(inside - 0.004)) * np.clip(full * 1.4, 0, 1) * (y > 7.62), n)
        spin = rng.normal(0, 0.8, (n, 3))
        ink(pen.draw(roots, lambda p, s: spin[:len(p)] + [0, 0.9, 0], rng.uniform(0.012, 0.030, n), 1.0, 3, dark=(0.4, 0.95)), hair * 255, 0.9)
        return np.clip(a, 0, 1)
    return hand


def sky_picture(v, f, uv, sky):
    """Spreads one number per corner over the picture."""
    out, _, on = spread(Piece("", "", np.repeat(sky[:, None], 3, 1), f, uv, None), SIZE)
    return np.where(on, out[..., 0], 1.0)


# ---------------------------------------------------------------- strands in the round
def scatter(c, f, v, mask, count, seed):
    """Spots on a mesh, thicker where mask(place on the base head) is high. They are
    kept as triangle and share, so they can follow the face when it moves."""
    rng = np.random.default_rng(seed)
    m = mask(c[f].mean(1))
    size = np.linalg.norm(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), axis=1) * np.clip(m, 0, 1)
    k = rng.choice(len(f), count, p=size / size.sum())
    return k, rng.dirichlet((1, 1, 1), count)


def bristles(v, f, n, spots, way, long, thick, seed, steps=4, curl=0.35, sink=0.003):
    """Tapered hairs standing on a mesh. way(place, out) gives their direction."""
    k, w = spots
    rng = np.random.default_rng(seed)
    p, out = (v[f[k]] * w[..., None]).sum(1), (n[f[k]] * w[..., None]).sum(1)
    items = []
    for i in range(len(p)):
        d = way(p[i], out[i], rng); d = d / np.linalg.norm(d)
        a = np.cross(d, rng.normal(0, 1, 3)); a /= np.linalg.norm(a)
        t = np.linspace(0, 1, steps)
        size = long[i] if np.ndim(long) else long * rng.uniform(0.7, 1.25)
        path = p[i] - out[i] * sink + d * (t * size)[:, None] + a * (np.sin(t * 2.6) * size * curl * rng.uniform(-1, 1))[:, None]
        items.append(L.tube(path, thick * (1.0 - 0.75 * t), 3))
    return L.merge(items)


def whiskers(v, f, n, c, rest, o):
    """Brows, mustache and goatee as real hairs, rooted at the same spots on every face.
    rest is the face at rest as (v, f, c): the spots are picked there once."""
    rv, rf, rc = rest
    items = []
    def add(mask, count, way, long, thick, seed, steps=4, curl=0.35):
        k = scatter(rc, rf, rv, mask, count, seed)
        place = (rc[rf[k[0]]] * k[1][..., None]).sum(1)
        ways = iter(place)
        items.append(bristles(v, f, n, k, lambda p, out, rng: way(next(ways), out, rng), long, thick, seed, steps, curl))
    # In the game people face -z, and x runs the other way from the base head.
    def chin(q, out, rng):
        return np.array([0.4 * q[0], -1.0, 0.25 * (q[1] < 6.25)]) + out * 0.8 + rng.normal(0, 0.55, 3)
    def lip(q, out, rng):
        return np.array([-0.75 * np.sign(q[0]), -0.8, 0]) + out * 0.25 + rng.normal(0, 0.15, 3)
    add(lambda p: goatee_mask(p) ** 1.3, 240, chin, 0.0165, 0.0028, 2, 3, 0.9)
    add(soul_mask, 12, chin, 0.0085, 0.0014, 4, 3, 0.5)
    add(mustache_mask, 44, lip, 0.0085, 0.0011, 3, 3)
    v1, f1 = L.merge(items)
    # Lit as a soft mass, not as so many wires.
    away = v1 - (v[:, :].min(0) + v[:, :].max(0)) / 2 - [0, 0, 0.12]
    n1 = 0.55 * normals(v1, f1) + 0.85 * away / np.linalg.norm(away, axis=1, keepdims=True)
    return v1, f1, n1 / np.linalg.norm(n1, axis=1, keepdims=True)


def lashes(v, n, at):
    """Upper lashes. v and n are the whole face; at finds a base corner on it."""
    base, items, rng = H.base()[0], [], np.random.default_rng(9)
    for k, top in lids():
        k = np.array([i for i, t in zip(k, top) if t])
        k = k[np.argsort(np.abs(base[k, 0]))] # from the nose outwards
        here = np.array([at[int(i)] for i in k])
        t = np.linspace(2.0, len(k) - 1.0, 26)
        i = np.minimum(t.astype(int), len(k) - 2)
        w = (t - i)[:, None]
        p, out = v[here[i]] * (1 - w) + v[here[i + 1]] * w, n[here[i]] * (1 - w) + n[here[i + 1]] * w
        side = -np.sign(base[k[0], 0])
        for q, o, s in zip(p, out, t / len(k)):
            d = np.array([side * (s - 0.35) * 0.9, -0.05, -1.0]) + o * 0.3 + rng.normal(0, 0.12, 3)
            d /= np.linalg.norm(d)
            long = (0.008 + 0.008 * np.sin(np.pi * min(1, s * 0.85))) * rng.uniform(0.8, 1.15)
            items.append(L.tube([q - d * 0.002, q + d * long * 0.55 + [0, -0.001, 0], q + d * long + [0, 0.0035, 0]], [0.0011, 0.0008, 0.0003], 3))
    return L.merge(items)


TONGUE = (974, 26, 46, 60) # a free corner of the head's picture

LOWER = (40, 350, 60, 30) # and another, for the lower teeth and their gum

def tongue_patch(image):
    """The tongue, pink and darker towards the edges, and a row of lower teeth."""
    x, y, w, h = LOWER
    u, t = np.linspace(-1, 1, w)[None, :], np.linspace(0, 1, h)[:, None]
    gaps = 1 - 0.38 * np.exp(-((np.abs((u * 4.5) % 1 - 0.5) - 0.5) / 0.07) ** 2)
    teeth = np.array([0.86, 0.81, 0.73]) * (gaps * (1 - 0.35 * np.abs(u) ** 2) * (0.92 + 0.08 * t))[..., None]
    gum = np.array([0.56, 0.25, 0.25]) * (1 - 0.3 * np.abs(u) ** 2)[..., None] * np.ones((h, w, 1))
    edge = 0.60 + 0.07 * np.abs(np.cos(u * 4.5 * np.pi))
    m = smooth(-0.04, 0.04, t - edge)[..., None]
    image.paste(picture(teeth * (1 - m) + gum * m), (x, y))
    x, y, w, h = TONGUE
    u = np.linspace(-1, 1, w)
    a = np.array([0.66, 0.30, 0.29]) * ((1 - 0.25 * u ** 2 - 0.20 * np.exp(-(u / 0.10) ** 2)) * (0.9 + 0.2 * noise((h, w), 5, 8, 2)))[..., None]
    image.paste(picture(a), (x, y))


def lower_teeth(v, tip):
    """A neat row of lower teeth along MakeHuman's lower jaw of teeth (v), up to height tip."""
    row = v[np.abs(v[:, 0]) < 0.24]
    x = np.linspace(-0.215, 0.215, 15)
    front = [row[np.abs(row[:, 0] - k) < 0.022][:, 2].max() for k in x]
    front = np.polyval(np.polyfit(x, front, 4), x)
    rows, uv = [], []
    px, py, w, h = LOWER
    for down, back, t in ((0.004, 0.030, 0.06), (0.0, 0.010, 0.02), (0.010, 0.0, 0.12), (0.060, 0.0, 0.62), (0.125, 0.004, 0.97)):
        rows.append(np.stack([x * (1 - back * 0.8), np.full(len(x), tip - down), front - back], 1))
        uv.append(np.stack([(px + 1 + (x / 0.43 + 0.5) * (w - 2)), np.full(len(x), py + 1 + t * (h - 2))], 1) / SIZE)
    n, f = len(x), []
    for i in range(len(rows) - 1):
        for j in range(n - 1):
            a, b, c, d = i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j
            f += [[a, d, c], [a, c, b]]
    return np.concatenate(rows), np.array(f), np.concatenate(uv)


def tongue_uv(v):
    x, y, w, h = TONGUE
    k = (v - v.min(0)) / np.maximum(np.ptp(v, axis=0), 1e-6)
    return np.stack([x + 3 + k[:, 0] * (w - 6), y + 3 + k[:, 2] * (h - 6)], 1) / SIZE


def eye_picture(source):
    """Dark brown eyes, worked up from MakeHuman's: ringed iris, warm white."""
    a = np.asarray(source.convert("RGB").resize((512, 512), Image.LANCZOS)) / 255.0
    ys, xs = np.mgrid[0:512, 0:512] + 0.5
    for cx, cy in ((149, 363), (361.5, 152.5)):
        r = np.hypot(xs - cx, ys - cy)
        turn = np.arctan2(ys - cy, xs - cx)
        rays = 0.5 + 0.5 * np.interp((turn + np.pi) / (2 * np.pi) * 180, np.arange(181), np.random.default_rng(4).random(181))
        inner = smooth(20, 30, r) * (1 - 0.75 * smooth(44, 59, r))
        iris = np.array([0.075, 0.040, 0.027]) + inner[..., None] * rays[..., None] * np.array([0.20, 0.105, 0.055])
        iris *= (0.05 + 0.95 * smooth(17, 23, r))[..., None]
        white = a * np.array([0.93, 0.90, 0.87]) * (1 - 0.30 * smooth(85, 150, r))[..., None] * (1 - 0.25 * smooth(74, 58, r))[..., None]
        near = r < 156
        m = smooth(61, 56, r)[..., None]
        a = np.where(near[..., None], white * (1 - m) + iris * m, a)
        glint = np.exp(-(((xs - cx + 17) / 6.5) ** 2 + ((ys - cy + 20) / 6.5) ** 2) ** 2)
        a = a * (1 - 0.75 * glint[..., None]) + 0.75 * glint[..., None]
    a[442:, 442:] = a[4, 4]
    return picture(a)


# ---------------------------------------------------------------- hair
def ball_mesh(times):
    """An even ball of triangles."""
    g = (1 + 5 ** 0.5) / 2
    v = np.array([[-1, g, 0], [1, g, 0], [-1, -g, 0], [1, -g, 0], [0, -1, g], [0, 1, g], [0, -1, -g], [0, 1, -g], [g, 0, -1], [g, 0, 1], [-g, 0, -1], [-g, 0, 1]], float)
    f = np.array([[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]])
    v /= np.linalg.norm(v, axis=1, keepdims=True)
    for _ in range(times):
        e = np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), axis=1)
        pairs, back = np.unique(e, axis=0, return_inverse=True)
        m = back.reshape(3, -1) + len(v)
        v = np.concatenate([v, v[pairs].sum(1)])
        v /= np.linalg.norm(v, axis=1, keepdims=True)
        f = np.concatenate([np.stack(t, 1) for t in ((f[:, 0], m[0], m[2]), (m[0], f[:, 1], m[1]), (m[2], m[1], f[:, 2]), (m[0], m[1], m[2]))])
    return v, f


def evenly(many):
    """Directions spread evenly over a ball."""
    k = np.arange(many) + 0.5
    a, b = np.arccos(1 - 2 * k / many), np.pi * (1 + 5 ** 0.5) * k
    return np.stack([np.cos(b) * np.sin(a), np.cos(a), np.sin(b) * np.sin(a)], 1)


class Crown:
    """The scalp as seen from the middle of the head: for any direction, the place on
    the skin, the way out, and the matching place on the base head."""
    def __init__(self, v, f, n, c):
        self.v, self.f, self.n, self.c, self.bvh = v, f, n, c, tree(v, f)
        top = v[c[:, 1] > 7.6]
        self.middle = np.array([0, top[:, 1].min(), (top[:, 2].min() + top[:, 2].max()) / 2])

    def cast(self, d):
        from mathutils import Vector
        p, out, c = np.zeros((len(d), 3)), np.zeros((len(d), 3)), np.zeros((len(d), 3))
        ok = np.zeros(len(d), bool)
        for i, one in enumerate(d):
            at, _, k, _ = self.bvh.ray_cast(Vector(self.middle), Vector(one))
            if at is None: continue
            tri = self.f[k]
            a, b, e = self.v[tri]
            q = np.array(at)
            m = np.stack([b - a, e - a], 1)
            s, *_ = np.linalg.lstsq(m, q - a, rcond=None)
            w = np.array([1 - s.sum(), s[0], s[1]])
            p[i], out[i], c[i], ok[i] = q, w @ self.n[tri], w @ self.c[tri], True
        return p, out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9), c, ok


def height(c):
    """How far the hair stands off the scalp, in studs: loose on top, close at the sides,
    and rising bit by bit from the front edge, so there is no shelf over the forehead."""
    y, z = c[..., 1], c[..., 2]
    inside, full = fringe(c)
    tall = np.interp(y, [6.95, 7.15, 7.35, 7.55, 7.75, 7.95, 8.15, 8.35, 8.5], [0.010, 0.022, 0.030, 0.032, 0.044, 0.070, 0.096, 0.110, 0.114])
    tall = tall + 0.018 * smooth(0.25, -0.1, z) * smooth(7.0, 7.4, y) * smooth(8.45, 8.1, y) + 0.026 * smooth(0.5, 0.9, z) * smooth(7.95, 8.25, y)
    rise = 0.12 + 0.88 * np.clip(inside / 0.34, 0, 1) ** 0.62
    return tall * smooth(0.18, 1.0, full) * rise * (inside > 0)


def round_fringe(c):
    """fringe() for a plain head from looks.py: the painted hairline there, no fade."""
    x, y, z = np.abs(c[..., 0]), c[..., 1], c[..., 2]
    front = 7.93 + 0.05 * np.clip(x / 0.35, 0, 1) - 0.45 * smooth(0.42, 0.66, x)
    a, b, soft = y - front, (0.76 - z) * 0.85, 0.03
    low = 6.95 + 0.45 * smooth(0.02, 0.24, z)
    return soft * np.logaddexp(a / soft, b / soft), np.clip((y - low) / 0.26, 0, 1)


def round_height(c):
    """height() for a full round head of longer curls."""
    inside, full = round_fringe(c)
    tall = np.interp(c[..., 1], [6.9, 7.2, 7.5, 7.9, 8.3, 8.5], [0.050, 0.088, 0.104, 0.128, 0.150, 0.158])
    return tall * smooth(0.1, 1.0, full) * (0.10 + 0.90 * smooth(0.0, 0.17, inside)) * (inside > 0)


def afro(crown, coils, seed=3, times=5, shape=None, big=1.0, solid=7400, tufts=False):
    """Tight coils over a clumped heart. Gives the heart and the coils apart, each as
    corners, triangles and picture corners (across, and up from root to tip). shape is
    a pair like (fringe, height); big makes the curls bigger and springier. tufts makes
    it loose: small pointed clumps that lean every way, with gaps between them."""
    fringe, height = shape or (globals()["fringe"], globals()["height"])
    rng = np.random.default_rng(seed)
    d, f = ball_mesh(times)
    p, n, c, ok = crown.cast(d)
    inside, full = fringe(c)
    tall = height(c)
    # Clumps: every one its own size, with gaps between, and small ones on them.
    layers = []
    sizes = ((560, 0.106, 0.60, 0.62), (2100, 0.055, 0.40, 0.6)) if tufts else ((int(420 / big), 0.135 * big ** 0.5, 0.46, 0.35), (int(1900 / big ** 2), 0.066 * big, 0.54, 0.50))
    for many, wide, share, wild in sizes:
        seeds = evenly(many) + rng.normal(0, 0.9 / many ** 0.5, (many, 3)); seeds /= np.linalg.norm(seeds, axis=1, keepdims=True)
        layers.append((cKDTree(seeds), wide, share, 1 - wild * rng.random(many)))
    leans = rng.normal(0, 0.24, (sizes[0][0], 3))
    def lumps(d):
        """How high the clumps are, and which way they lean."""
        out, way = 0, 0
        for t, wide, share, size in layers:
            far, k = t.query(d, 4)
            r = np.clip(far / wide, 0, 1)
            each = size[k] * ((1 - r ** 2) ** 0.75 if tufts else np.sqrt(1 - r ** 2))
            if tufts and share == sizes[0][2]:
                top = each.argmax(1)[:, None]
                way = leans[np.take_along_axis(k, top, 1)[:, 0]] * np.take_along_axis(each, top, 1)
            out = out + share * each.max(1)
        return out, way
    def stand(d, p, n, c, tall):
        """Where the hair's surface is, and which way it grows there."""
        up, lean = lumps(d)
        if not tufts: return p + n * (tall * (0.47 + 0.59 * up))[:, None], n
        # Up and back from the front edge, and every clump its own way.
        front = smooth(0.35, 0.95, c[:, 2]) * smooth(7.7, 8.0, c[:, 1])
        way = n + lean + np.array([0, 0.75, 0.55]) * front[:, None]
        way /= np.linalg.norm(way, axis=1, keepdims=True)
        return p + way * (tall * (0.36 + 1.10 * up))[:, None], way
    hide = smooth(-0.004, 0.028 * big ** 2, inside) * smooth(0.31, 0.50, full + 0.05 * np.sin(c[..., 2] * 31 + 3 * np.sin(c[..., 0] * 17)))
    out = stand(d, p, n, c, tall * hide)[0] - n * (0.006 * (1 - hide))[:, None]
    good = ok & (inside > -0.05) & (full > 0.22)
    f = f[good[f].all(1)]
    used, back = np.unique(f, return_inverse=True)
    thinned = cloth.thin(out[used], back.reshape(-1, 3), np.zeros((len(used), 2)), solid)
    heart = flat_sides(*thinned[:2])
    # The coils: evenly spread, small and tight, some in longer springs that break the outline.
    many = coils * 7
    d = evenly(many)
    d += rng.normal(0, 0.012, d.shape); d /= np.linalg.norm(d, axis=1, keepdims=True)
    d = d[rng.permutation(many)]
    p, n, c, ok = crown.cast(d)
    inside, full = fringe(c)
    here, grow = stand(d, p, n, c, height(c))
    good = np.where(ok & (inside > 0.010) & (full > (0.52 if tufts else 0.30)))[0]
    # Keep them apart, the first ones chosen winning.
    t = cKDTree(p[good])
    gap = 0.024 * big
    for _ in range(18):
        free, pick = np.ones(len(good), bool), []
        for i in range(len(good)):
            if free[i]:
                pick.append(i); free[t.query_ball_point(p[good[i]], gap)] = False
        if len(pick) > coils * 1.03: gap *= 1.05
        elif len(pick) < coils * 0.97: gap *= 0.955
        else: break
    good = good[pick[:coils]]
    tall = height(c)
    vs, fs, uvs, ns, at = [], [], [], [], 0
    for i in good:
        h = max(tall[i], 0.010)
        size = np.clip(h / 0.075, 0.45, 1.0)
        kind = rng.random()
        way = grow[i] * rng.uniform(0.7, 1.3) + rng.normal(0, 0.45, 3)
        base = here[i] - grow[i] * h * rng.uniform(0.04, 0.14)
        if kind < 0.24: # a spring standing out, seen from both sides: these break the outline
            steps, turns, curl, long = 7, rng.uniform(1.0, 1.6), rng.uniform(0.0055, 0.0095), rng.uniform(0.020, 0.042)
        elif kind < 0.74: # one ring lying on the clump
            steps, turns, curl, long = 6, rng.uniform(0.8, 1.05), rng.uniform(0.0060, 0.0110), 0.010
        else: # a loose hook
            steps, turns, curl, long = 4, rng.uniform(0.35, 0.6), rng.uniform(0.006, 0.011), rng.uniform(0.014, 0.030)
        long, curl = min(long * big * size, h * 0.85), curl * big
        v1, f1, n1 = spring(base, way, long, curl * (0.4 + 0.6 * size), 0.0036 * big ** 0.6 * (0.55 + 0.45 * size), turns, rng, steps)
        if kind < 0.24 and size > 0.6: f1 = np.concatenate([f1, f1[:, ::-1]])
        t_ = np.repeat(np.linspace(0, 1, steps), 2)
        n1 = 0.45 * n1 + 0.75 * n[i]
        ns.append(n1 / np.linalg.norm(n1, axis=1, keepdims=True))
        vs.append(v1); fs.append(f1 + at); at += len(v1)
        uvs.append(np.stack([0.80 + rng.random() * 0.165 + np.tile([0, 0.02], steps), 0.10 + 0.86 * t_ * rng.uniform(0.35, 1.0)], 1))
    return heart, (np.concatenate(vs), np.concatenate(fs), np.concatenate(uvs), np.concatenate(ns))


def flat_sides(v, f):
    """Lays the big square of the picture on from six sides, so curls are the same size all
    over. Gives corners, triangles, picture corners and normals."""
    n = normals(v, f)
    side = np.argmax(np.abs(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])), axis=1)
    key = f.reshape(-1) * 3 + np.repeat(side, 3)
    unique, back = np.unique(key, return_inverse=True)
    old, axis = unique // 3, unique % 3
    p = (v[old] - v.min(0)) / np.ptp(v, axis=0).max() * 0.765 + 0.006
    pick = np.array([[2, 1], [0, 2], [0, 1]])[axis]
    uv = np.take_along_axis(p, pick, 1)
    uv[:, 1] = 0.777 - uv[:, 1]
    return v[old], back.reshape(-1, 3), uv, n[old]


def spring(p, way, long, curl, thick, turns, rng, steps):
    """One curl: a thin ribbon wound round a line, its face turned up and outwards."""
    way = np.asarray(way, float); way = way / np.linalg.norm(way)
    a = np.cross(way, rng.normal(0, 1, 3)); a /= np.linalg.norm(a)
    b = np.cross(way, a)
    t = np.linspace(0, 1, steps)
    spin = t * turns * 2 * np.pi + rng.random() * 6
    out = np.cos(spin)[:, None] * a + np.sin(spin)[:, None] * b
    path = p + way * (long * t)[:, None] + out * (curl * (1 - 0.25 * t) * np.minimum(1, t * 2.5 + 0.2))[:, None]
    ahead = np.gradient(path, axis=0)
    face = 0.55 * out + 0.80 * way
    across = np.cross(ahead, face); across /= np.maximum(np.linalg.norm(across, axis=1, keepdims=True), 1e-9)
    wide = (thick * (1.1 - 0.5 * t ** 3))[:, None]
    v = np.stack([path - across * wide, path + across * wide], 1).reshape(-1, 3)
    k = np.arange(steps - 1) * 2
    f = np.concatenate([np.stack([k, k + 3, k + 1], 1), np.stack([k, k + 2, k + 3], 1)])
    u = np.cross(v[f[0, 1]] - v[f[0, 0]], v[f[0, 2]] - v[f[0, 0]])
    if u @ face[0] < 0: f = f[:, ::-1]
    return v, f, np.repeat(face, 2, 0)


def hair_picture(color, seed=1):
    """The big square is the hair's heart: thousands of tiny curls, seen from outside.
    The strip on the right is for single curls: roots at the top, in shadow, tips below."""
    rng = np.random.default_rng(seed)
    n, m, up = 1024, 800, 2
    im = Image.new("L", (m * up, m * up), 14)
    d = ImageDraw.Draw(im)
    clump = noise((m + 8, m + 8), 40, 5, 3)
    many = 52000
    for i in range(many):
        x, y = rng.random(2) * m
        lift = np.clip(i / many * 0.7 + (clump[int(y), int(x)] - 0.5) * 0.9 + rng.normal(0, 0.14), 0, 1)
        r, w, at = rng.uniform(2.0, 5.0), rng.uniform(0.75, 1.3), rng.random() * 360
        d.arc([(x - r * w) * up, (y - r / w) * up, (x + r * w) * up, (y + r / w) * up], at, at + rng.uniform(110, 280), fill=int(8 + 225 * lift ** 1.7), width=int(rng.choice([2, 3])))
    heart = np.asarray(im.resize((m, m), Image.BOX)) / 255.0
    light = np.full((n, n), 0.35)
    light[:m, :m] = 0.24 + 0.95 * heart * (0.6 + 0.7 * clump[:m, :m])
    t = np.linspace(0, 1, n)[:, None]
    strands = np.repeat(rng.random((1, n - m)), n, 0) * 0.6 + 0.4 * noise((n, n - m), 10, 6, 2)
    light[:, m:] = (0.24 + 0.80 * t ** 1.2) * (0.55 + 0.75 * strands)
    light = light[..., None]
    return picture(np.array(color) / 255.0 * light * np.array([1.0, 0.96, 0.93]) ** light)
