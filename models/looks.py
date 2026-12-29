"""Skin, faces, hair and things people wear."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

from scipy.spatial import cKDTree

import human as H
from pack import Piece, join, normals
from paint import bleed, noise, picture, spread

SIZE = 1024
# Where each bit of MakeHuman's skin picture goes on ours: from (u, v, wide, tall), to
# (x, y, wide, tall) in pixels. Only what shows is ever copied: head, hands, arms, neck.
CROPS = {
    "face": ((0.634, 0.190, 0.361, 0.740), (0, 0, 600, 1024)),
    "HandL": ((0.566, 0.800, 0.200, 0.192), (604, 0, 420, 300)),
    "HandR": ((0.358, 0.800, 0.200, 0.192), (604, 304, 420, 300)),
    "arm": ((0.500, 0.100, 0.260, 0.175), (604, 608, 420, 200)),
    "neck": ((0.000, 0.030, 0.660, 0.185), (604, 812, 420, 120)),
}
USUAL = CROPS
PATCHES = {"mouth": (606, 940, 90, 80), "hair": (712, 940, 90, 80), "skin": (818, 940, 90, 80), "white": (924, 940, 90, 80)}


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def quads_of(which):
    """The body's quads, sorted into the regions above."""
    v, vt, quads, uvs, group = H.base()
    share, _ = H.weights()
    J = {n: i for i, n in enumerate(H.JOINTS)}
    body = group == "body"
    middle = vt[uvs].mean(1)
    u, w = middle[:, 0], 1 - middle[:, 1]
    head = share[:, J["Head"]][quads].mean(1)
    out = np.full(len(quads), "", dtype=object)
    out[body & (head > 0.02)] = "mouth"
    place = v[quads].mean(1)
    out[body & (head > 0.02) & ((place[:, 1] < 6.0) | (place[:, 2] < 0.5))] = "skin"
    out[body & (head > 0.02) & (w < 0.213) & (u < 0.66)] = "neck"
    fx, fy = (u - 0.634) / 0.361, (w - 0.19) / 0.74
    face = body & (head > 0.02) & (fx > 0) & (fx < 1) & (fy > 0) & (fy < 1) & ~((u > 0.74) & (w > 0.85))
    out[face] = "face"
    y = place[:, 1]
    nape = body & (head > 0.02) & (y < 6.8) & (place[:, 2] < 0.2) & (np.abs(place[:, 0]) < 0.3) & (out != "neck")
    out[nape] = "skin"
    out[body & (out == "") & (y > 5.6) & (w < 0.213) & (np.abs(v[quads][:, :, 0]).mean(1) < 1.5)] = "neck"
    for side in "LR":
        hand = share[:, J["Hand" + side]][quads].mean(1)
        arm = sum(share[:, J[k + side]] for k in ("Arm", "Fore"))[quads].mean(1)
        out[body & (hand > 0.03)] = "Hand" + side
        out[body & (arm > 0.4) & (hand <= 0.5)] = "Arm" + side
    # Wrists sit on the arms' part of the picture.
    for side in "LR":
        region = out == "Hand" + side
        (a, b, c, d), _ = USUAL["Hand" + side]
        out[region & ~((u > a) & (u < a + c) & (w > b) & (w < b + d))] = "Arm" + side
    return np.isin(out, which), out


def skin_uv(uv, region):
    """Picture corners moved from MakeHuman's layout to ours. uv has v down."""
    out = np.zeros_like(uv)
    for name in set(region):
        on = region == name
        p = uv[on].copy()
        key = name
        if name in ("ArmL", "ArmR"):
            key = "arm"
            if name == "ArmR": p[:, 0] = 0.761 - p[:, 0]
        if key in ("mouth", "skin"):
            x, y, w, h = PATCHES[key]
            out[on] = [(x + w / 2) / SIZE, (y + h / 2) / SIZE]
            continue
        (a, b, c, d), (x, y, w, h) = CROPS[key]
        p = np.clip((p - [a, b]) / [c, d], 0.002, 0.998)
        out[on] = (p * [w, h] + [x, y]) / SIZE
    return out


def skin_mesh(v, which, floor, rest, race=None):
    """Corners, triangles, picture corners and joint shares for some of the skin."""
    base_v, vt, quads, uvs, _ = H.base()
    share, _ = H.weights()
    keep, region = quads_of(which)
    # Corners are kept apart where regions meet, since the picture jumps there.
    q, t, r = quads[keep], uvs[keep], region[keep]
    names = sorted(set(r))
    code = np.array([names.index(x) for x in r])
    keys = np.stack([q.reshape(-1), t.reshape(-1), np.repeat(code, 4)], 1)
    unique, back = np.unique(keys, axis=0, return_inverse=True)
    back = back.reshape(-1, 4)
    f = np.concatenate([back[:, [0, 1, 2]], back[:, [0, 2, 3]]])
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
    source = unique[:, 0]
    uv = np.stack([vt[unique[:, 1], 0], 1 - vt[unique[:, 1], 1]], 1)
    uv = skin_uv(uv, np.array([names[c] for c in unique[:, 2]], dtype=object))
    points = rest.pose(H.studs(v, rest.floor), share)[source] if rest else v[source]
    return points, f, uv, share[source], source


_canon = None
def canon():
    """For each pixel of the face, where it is on the plain base head."""
    global _canon
    if _canon is None:
        v = H.base()[0]
        p, f, uv, _, _ = skin_mesh(v, ["face"], 0, None)
        _canon = spread(Piece("", "", p, f, uv, normals(p, f)), SIZE)
    return _canon


_used = None
def used():
    """The parts of the picture that head, neck, arms and hands really show."""
    global _used
    if _used is None:
        _, region = quads_of([])
        _used = np.zeros((SIZE, SIZE), bool)
        v, vt, quads, uvs, _ = H.base()
        for name in ("face", "neck", "HandL", "HandR", "ArmL", "ArmR"):
            if ("arm" if name.startswith("Arm") else name) not in CROPS: continue
            q = uvs[region == name]
            uv = np.stack([vt[q][..., 0], 1 - vt[q][..., 1]], -1)
            flat = skin_uv(uv.reshape(-1, 2), np.repeat(region[region == name], 4)).reshape(-1, 4, 2) * SIZE
            im = Image.new("1", (SIZE, SIZE))
            d = ImageDraw.Draw(im)
            for four in flat:
                d.polygon([tuple(p) for p in four], fill=1)
            _used |= np.asarray(im)
    return _used


def hairline(place, dark):
    """Where hair grows, by the place on the plain base head."""
    x, y, z = np.abs(place[..., 0]), place[..., 1], place[..., 2]
    front = 7.93 + 0.05 * np.clip(x / 0.35, 0, 1) - 0.45 * smooth(0.42, 0.66, x)
    grown = (y > front) & (z > 0.2)
    sides = (z < 0.74) & (z > 0.2) & (y > 7.42)
    painted = (dark < 0.115) & (y > 6.8) & (z < 0.6)
    return grown | sides | painted


class close_up:
    """While this is open, the head has a picture all to itself, with almost twice the
    detail. Hands and arms stay on the usual one."""
    LAYOUT = ({"face": ((0.634, 0.190, 0.361, 0.740), (0, 0, 1024, 900)), "neck": ((0.000, 0.030, 0.660, 0.185), (0, 904, 600, 118))},
              {"mouth": (612, 916, 90, 96), "hair": (714, 916, 90, 96), "skin": (816, 916, 90, 96), "white": (918, 916, 90, 96)})
    kept = {}

    def swap(self):
        global CROPS, PATCHES, _canon, _used, _sources
        now = CROPS, PATCHES, _canon, _used, _sources
        CROPS, PATCHES, _canon, _used, _sources = self.other
        self.other = now

    def __enter__(self):
        self.other = close_up.kept.get("head", (*close_up.LAYOUT, None, None, {}))
        self.swap()

    def __exit__(self, *_):
        close_up.kept["head"] = (CROPS, PATCHES, _canon, _used, _sources)
        self.swap()


def on_face(uv):
    """Which picture corners lie on the part that shows the face."""
    x, y, w, h = CROPS["face"][1]
    return (uv[:, 0] < (x + w) / SIZE) & (uv[:, 1] < (y + h) / SIZE)


_sources = {}
def source(name):
    if name not in _sources:
        im = Image.open(H.EXTRAS + "/skins/textures/" + name + "_diffuse.png").convert("RGB")
        a = np.zeros((SIZE, SIZE, 3))
        for (u, v, w, h), (x, y, pw, ph) in CROPS.values():
            box = tuple(int(round(k * im.width)) for k in (u, v, u + w, v + h))
            a[y:y + ph, x:x + pw] = np.asarray(im.crop(box).resize((pw, ph), Image.LANCZOS)) / 255.0
        _sources[name] = a
    return _sources[name]


def streaks(across, along, seed):
    """Hair-like lines: fine across, long along."""
    rng = np.random.default_rng(seed)
    table = rng.random((256, 16))
    i, j = across.astype(int) % 256, along
    k = np.floor(j).astype(int)
    t = j - k
    return table[i, k % 16] * (1 - t) + table[i, (k + 1) % 16] * t


def skin_picture(tone, o):
    """tone: the cheek color. o: hair (color or None), hairline, brow, brow_color,
    stubble, mustache, goatee, beard, lips, old, shine. With hand, a function, the face
    is finished by that instead (see portrait.py)."""
    if o.get("hand"): return by_hand(np.array(tone) / 255.0, o)
    dark, light = source("young_darkskinned_male"), source(o.get("base", "young_lightskinned_male"))
    tone = np.array(tone) / 255.0
    bright = tone.mean()
    mix = float(np.clip((bright - 0.32) / 0.3, 0, 1))
    place, facing, on = canon()
    x, y, z = place[..., 0], place[..., 1], place[..., 2]
    cheek = on & (np.abs(x) > 0.2) & (np.abs(x) < 0.55) & (y > 6.55) & (y < 7.1) & (z > 0.9)
    a = np.zeros_like(dark)
    # Bring both pictures to the tone first, then mix, so detail survives from each.
    for picture_, share in ((dark, 1 - mix), (light, mix)):
        if share > 0:
            middle = np.median(picture_[cheek], axis=0)
            even = np.clip(picture_ / middle, 0, 3)
            a += share * tone * even ** (0.8 if picture_ is dark else 1.0)
    palms = np.zeros(a.shape[:2], bool)
    a = np.clip(a, 0, 1)
    # Lips.
    lx, ly = x / 0.31, (y - 6.62) / 0.115
    ly = np.where(ly > 0, ly * (1 + 0.25 * np.abs(lx)), ly)
    lip = on * smooth(1.12, 0.72, np.sqrt(lx ** 2 + ly ** 2)) * (z > 1.2)
    want = np.array(o.get("lips", tone * 255 * [0.92, 0.62, 0.62])) / 255.0
    grain = a.mean(2, keepdims=True) / np.maximum(np.asarray(Image.fromarray((a.mean(2) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(18)))[..., None] / 255.0, 0.05)
    a = a * (1 - 0.62 * lip[..., None]) + want * np.clip(grain, 0.6, 1.4) * 0.62 * lip[..., None]
    # Scalp under the hair: the dark-skinned picture already has a painted hairline.
    scalp = np.asarray(picture(np.repeat((hairline(place, dark.mean(2)) & on)[..., None], 3, 2).astype(float)).filter(ImageFilter.GaussianBlur(3)))[..., 0] / 255.0
    if o.get("hair") is not None:
        h = np.array(o["hair"]) / 255.0
        fuzz = 0.75 + 0.5 * noise((SIZE, SIZE), 6, 5, 2)[..., None]
        s = np.clip(scalp * o.get("cover", 0.92), 0, 1)[..., None]
        a = a * (1 - s) + h * fuzz * s
    else:
        s = np.clip(scalp, 0, 1)[..., None]
        a = a * (1 - s) + tone * 0.95 * s
    # The source has a hairline painted on the back of the neck, which nobody here needs.
    nape = (on * smooth(0.62, 0.42, z) * smooth(6.98, 6.80, y))[..., None]
    a = a * (1 - nape) + tone * 0.98 * nape
    speck = 0.5 * noise((SIZE, SIZE), 2, 9, 1) + 0.5 * np.random.default_rng(7).random((SIZE, SIZE))
    def ink(mask, color, strength):
        nonlocal a
        m = np.clip(mask * strength, 0, 1)[..., None]
        a = a * (1 - m) + np.array(color) / 255.0 * m
    # Eyebrows, hair by hair.
    side = np.abs(x)
    along = (side - 0.115) / (0.50 - 0.115)
    arch = 7.475 + 0.085 * np.sin(np.clip(along, 0, 1) * 2.3) - 0.05 * np.clip(along, 0, 1) ** 2 + o.get("brow_up", 0)
    thick = o.get("brow", 0.05) * (0.62 + 0.42 * np.clip(along * 2.5, 0, 1)) * (1 - 0.72 * np.clip((along - 0.45) / 0.55, 0, 1))
    d = (y - arch) / np.maximum(thick, 1e-3)
    brow = on * (z > 0.8) * smooth(-0.08, 0.22, along) * smooth(1.08, 0.7, along) * smooth(1.3, 0.35, np.abs(d))
    lines = streaks((along * 46 + d * 2.2 * (1 - along)), along * 3 + 1.5, 3)
    ink(brow * (0.40 + 0.65 * lines), o.get("brow_color", (24, 17, 15)), 1.0)
    # The lash line, a soft crease above it and shade in the corners.
    ex, ey = 0.325, 7.315
    r = np.sqrt(((side - ex) / 0.175) ** 2 + ((y - ey) / 0.075) ** 2)
    ink(on * (z > 0.9) * smooth(1.22, 1.0, r) * smooth(0.6, 0.95, r) * (0.25 + 0.75 * (y > ey)), (26, 16, 13), 0.5)
    # Facial hair.
    fuzz = np.clip(speck * 2.6 - 0.75, 0, 1)
    beard = o.get("beard_color", (20, 15, 14))
    mouth = np.sqrt((x / 0.36) ** 2 + ((y - 6.62) / 0.155) ** 2)
    front = on * (z > 0.75)
    mustache = front * smooth(0.40, 0.33, side) * smooth(6.70, 6.735, y - 0.05 * np.cos(np.clip(side / 0.36, 0, 1) * 1.57)) * smooth(6.86, 6.815, y + side * 0.24)
    corners = front * smooth(0.05, 0.02, np.abs(side - 0.335 - (6.7 - y) * 0.03)) * smooth(6.33, 6.42, y) * smooth(6.78, 6.72, y)
    chin = front * smooth(0.36, 0.26, side) * smooth(6.47, 6.40, y) * (mouth > 1.0) + front * smooth(0.075, 0.04, side) * smooth(6.54, 6.5, y) * smooth(6.38, 6.42, y)
    jaw = on * smooth(6.62, 6.42, y - side * 0.28) * smooth(5.75, 5.95, y) * (z > -0.1) * smooth(0.98, 1.1, mouth) * (z > 0.05 + (6.0 - y) * 1.5)
    shadow = np.clip(jaw + mustache * 0.9 + chin, 0, 1)
    ink(shadow * (0.35 + 0.8 * fuzz), beard, o.get("stubble", 0))
    ink(mustache * (0.55 + 0.6 * streaks(side * 170 + (y - 6.7) * 60, y * 9, 8)), beard, o.get("mustache", 0))
    ink(corners * (0.3 + 0.7 * fuzz), beard, o.get("goatee", 0) * 0.55)
    ink(np.clip(chin, 0, 1) * (0.62 + 0.45 * fuzz), beard, o.get("goatee", 0))
    ink(jaw * (0.45 + 0.7 * fuzz), beard, o.get("beard", 0))
    # Color in the cheeks and nose, and a little shine on the high points.
    warm = on * np.exp(-(((side - 0.42) / 0.2) ** 2 + ((y - 6.93) / 0.2) ** 2)) + on * np.exp(-((x / 0.14) ** 2 + ((y - 6.98) / 0.1) ** 2)) * (z > 1.4)
    a[..., 0] *= 1 + 0.07 * warm
    a[..., 1] *= 1 - 0.02 * warm
    gloss = on * np.exp(-((x / 0.35) ** 2 + ((y - 7.85) / 0.16) ** 2)) * (z > 1) + on * np.exp(-((x / 0.05) ** 2 + ((y - 7.15) / 0.25) ** 2)) * (z > 1.4)
    a = a * (1 + o.get("shine", 0.10) * gloss[..., None])
    # Nothing else of the source pictures is kept: the rest is plain skin.
    keep = used()
    grown = bleed(a, keep, 6)
    edge = np.asarray(Image.fromarray((keep * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(9))) > 0
    a = np.where(edge[..., None], grown, tone)
    return patches(a, tone, beard)


def patches(a, tone, beard, mouth=(58, 18, 20)):
    """Flat patches: inside the mouth, hair, plain skin, teeth."""
    for name, color in (("mouth", mouth), ("hair", beard), ("skin", tone * 255), ("white", (226, 218, 204))):
        px, py, w, h = PATCHES[name]
        a[py - 4:py + h + 4, px - 4:px + w + 4] = np.array(color) / 255.0 * (1 if name == "skin" else 0.85 + 0.3 * noise((h + 8, w + 8), 6, 4, 2)[..., None])
    return picture(a)


def by_hand(tone, o):
    """Bare skin from the source pictures, for o["hand"] to finish."""
    place, facing, on = canon()
    x, y, z = np.abs(place[..., 0]), place[..., 1], place[..., 2]
    a = source(o.get("base", "young_lightskinned_male"))
    cheek = on & (x > 0.2) & (x < 0.55) & (y > 6.55) & (y < 7.1) & (z > 0.9)
    a = np.clip(tone * np.clip(a / np.median(a[cheek], axis=0), 0, 3), 0, 1)
    a = o["hand"](a, place, facing, on, tone)
    keep = used()
    grown = bleed(a, keep, 6)
    edge = np.asarray(Image.fromarray((keep * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(9))) > 0
    return patches(np.where(edge[..., None], grown, tone), np.clip(tone * o.get("under", 1), 0, 1), o["hair"], (150, 60, 55))


def patch_uv(name, count, seed=1):
    x, y, w, h = PATCHES[name]
    rng = np.random.default_rng(seed)
    return (rng.random((count, 2)) * [w - 8, h - 8] + [x + 4, y + 4]) / SIZE


FACES = {
    "Rest": {},
    "Ah": dict(mouth_open=0.42, mouth_part_later=0.3),
    "Oh": dict(mouth_open=0.24, mouth_protusion=0.75, mouth_part_later=0.45),
    "Ee": dict(mouth_open=0.14, mouth_corner_puller=0.8, mouth_retraction=0.5, mouth_part_later=0.6, eyebrows_left_up=0.5, eyebrows_right_up=0.5),
    "Blink": dict(eye_left_closure=1.0, eye_right_closure=1.0),
    "Shock": dict(mouth_open=0.75, eye_left_opened_up=1, eye_right_opened_up=1, eyebrows_left_up=1.6, eyebrows_right_up=1.6, eyebrows_left_inner_up=0.8, eyebrows_right_inner_up=0.8),
    "Mad": dict(mouth_open=0.3, mouth_elevation=0.6, mouth_part_later=0.6, eyebrows_left_down=1.6, eyebrows_right_down=1.6),
}


def moving():
    """Corners of the base mesh that any expression moves."""
    out = np.zeros(len(H.base()[0]), bool)
    for units in FACES.values():
        for name in units:
            i, m = H.target("expression/units/african/" + name.replace("_", "-"))
            out[i[np.linalg.norm(m, axis=1) > 0.004]] = True
    return out


# ---------------------------------------------------------------- hair
def tube(path, radius, sides=4, twist=0.0, flat=1.0, frame=None):
    """A tube along a path, outside out; radius is a number or one per point."""
    path = np.asarray(path, float)
    n = len(path)
    radius = np.broadcast_to(radius, (n,))
    ahead = np.gradient(path, axis=0)
    ahead /= np.maximum(np.linalg.norm(ahead, axis=1, keepdims=True), 1e-9)
    side = np.cross(ahead[0], frame if frame is not None else (0.31, 0.9, 0.3))
    side /= max(np.linalg.norm(side), 1e-9)
    v = []
    for k in range(n):
        side = side - ahead[k] * (side @ ahead[k])
        side /= max(np.linalg.norm(side), 1e-9)
        up = np.cross(ahead[k], side)
        for j in range(sides):
            a = j / sides * 2 * np.pi + twist * k
            v.append(path[k] + radius[k] * (np.cos(a) * side + np.sin(a) * up * flat))
    f = []
    for k in range(n - 1):
        for j in range(sides):
            a, b, c, d = k * sides + j, k * sides + (j + 1) % sides, (k + 1) * sides + (j + 1) % sides, (k + 1) * sides + j
            f += [[a, c, d], [a, b, c]]
    for j in range(1, sides - 1):
        f += [[0, j + 1, j], [(n - 1) * sides, (n - 1) * sides + j, (n - 1) * sides + j + 1]]
    return np.array(v), np.array(f)


def merge(items):
    v, f, at = [], [], 0
    for a, b in items:
        v.append(a); f.append(b + at); at += len(a)
    return np.concatenate(v), np.concatenate(f)


class Scalp:
    """The part of a posed head that hair grows from."""
    def __init__(self, points, f, uv):
        dark = source("young_darkskinned_male").mean(2)
        place, _, on = canon()
        px = np.clip((uv * SIZE).astype(int), 0, SIZE - 1)
        spot = place[px[:, 1], px[:, 0]]
        hairy = hairline(spot, dark[px[:, 1], px[:, 0]]) & on[px[:, 1], px[:, 0]] & on_face(uv)
        # How far in from the edge of the hair each corner is, from 0 to 1.
        far, _ = cKDTree(spot[~hairy & on[px[:, 1], px[:, 0]]]).query(spot)
        self.inner = smooth(0.0, 0.30, far) * hairy
        keep_ = (on[px[:, 1], px[:, 0]] & on_face(uv) & (spot[:, 1] > 7.3) & ((np.abs(spot[:, 0]) < 0.75) | (spot[:, 1] > 7.5)))
        self.points, self.canon = points[keep_], spot[keep_]
        self.hairy, self.v, self.f = hairy, points, f[hairy[f].all(1)]
        self.n = normals(points, f)
        self.middle = (points[hairy].min(0) + points[hairy].max(0)) / 2
        self.top, self.low = points[hairy][:, 1].max(), points[hairy][:, 1].min()

    def roots(self, count, seed=1, keep=None):
        """Evenly scattered spots: place, way out, height from 0 to 1."""
        rng = np.random.default_rng(seed)
        a, b, c = (self.v[self.f[:, k]] for k in range(3))
        size = np.linalg.norm(np.cross(b - a, c - a), axis=1)
        pick = rng.choice(len(self.f), count * 14, p=size / size.sum())
        r = rng.random((count * 14, 2))
        r[r.sum(1) > 1] = 1 - r[r.sum(1) > 1]
        w = np.stack([1 - r.sum(1), r[:, 0], r[:, 1]], 1)
        p = (self.v[self.f[pick]] * w[..., None]).sum(1)
        n = (self.n[self.f[pick]] * w[..., None]).sum(1)
        n /= np.linalg.norm(n, axis=1, keepdims=True)
        gap = np.sqrt(size.sum() / count) * 0.72
        chosen = []
        for i in range(len(p)):
            if keep is not None and not keep(p[i], n[i]): continue
            if all(np.linalg.norm(p[i] - p[j]) > gap for j in chosen):
                chosen.append(i)
                if len(chosen) >= count: break
        chosen = np.array(chosen)
        self.near = (self.inner[self.f[pick]] * w).sum(1)[chosen]
        return p[chosen], n[chosen], (p[chosen][:, 1] - self.low) / (self.top - self.low)

    def shell(self, depth, seed=3, rough=0.25):
        """The hair's solid heart: the scalp, pushed out. depth(point, normal, height)."""
        used, back = np.unique(self.f, return_inverse=True)
        p, n = self.v[used], self.n[used]
        f = back.reshape(-1, 3)
        edges = np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), axis=1)
        unique, count = np.unique(edges, axis=0, return_counts=True)
        rim = np.zeros(len(p), bool)
        rim[unique[count == 1].reshape(-1)] = True
        # Corners split by the picture's seam are not a rim.
        _, same, many = np.unique(np.round(p, 5), axis=0, return_inverse=True, return_counts=True)
        rim &= many[same.reshape(-1)] == 1
        rng = np.random.default_rng(seed)
        bump = np.round(p * 9).astype(int)
        jitter = np.array([np.random.default_rng(abs(hash(tuple(b))) % 2 ** 32).random() for b in bump])
        d = np.array([depth(p[i], n[i], (p[i][1] - self.low) / (self.top - self.low)) for i in range(len(p))])
        out = p + n * (np.where(rim, 0.004, 0.004 + d * (0.12 + 0.88 * self.inner[used]) * (1 - rough + 2 * rough * jitter)))[:, None]
        return out, f


def coil(p, way, long, curl, thick, turns, rng, steps=9):
    """One springy curl."""
    way = np.asarray(way, float); way = way / np.linalg.norm(way)
    a = np.cross(way, rng.normal(0, 1, 3)); a /= np.linalg.norm(a)
    b = np.cross(way, a)
    t = np.linspace(0, 1, steps)
    spin = t * turns * 2 * np.pi * rng.choice([-1, 1]) + rng.random() * 6
    wide = curl * (0.75 + 0.5 * rng.random()) * np.minimum(1, t * 4 + 0.4)
    path = p + way * (long * t)[:, None] + (np.cos(spin) * wide)[:, None] * a + (np.sin(spin) * wide)[:, None] * b
    return tube(path, thick * (1.15 - 0.35 * t), 3)


def fro(s, count, length, curl=0.030, thick=0.0125, seed=1, turns=1.35, mess=0.42):
    """Springy curls standing out all over a soft heart of hair."""
    rng = np.random.default_rng(seed)
    items = [s.shell(lambda p, n, h: length(p, n, h) * 0.6, seed, 0.22)]
    spots = s.roots(count, seed)
    for p, n, h, near in zip(*spots, s.near):
        long = length(p, n, h)
        way = n + rng.normal(0, mess, 3) + [0, 0.15 * h, 0]
        items.append(coil(p + n * long * (0.02 + 0.42 * near), way, long * (0.95 - 0.23 * near), curl, thick, turns, rng))
    return merge(items)


def stubs(spots, out, length, thick, seed=2, bend=0.5, steps=4, droop=0.0):
    """Short tapered twists or bristles."""
    rng = np.random.default_rng(seed)
    items = []
    for p, n in zip(spots, out):
        way = n + rng.normal(0, 0.3, 3)
        way /= np.linalg.norm(way)
        side = np.cross(way, rng.normal(0, 1, 3)); side /= np.linalg.norm(side)
        t = np.linspace(0, 1, steps)
        long = length * (0.75 + 0.5 * rng.random())
        path = p - way * 0.01 + way * (t * long)[:, None] + side * (t ** 2 * long * bend)[:, None] + np.array([0, -1, 0]) * (t ** 2 * long * droop)[:, None]
        items.append(tube(path, thick * (1.05 - 0.6 * t), 3))
    return merge(items)


def twists(s, count, long, thick=0.024, seed=4):
    """Two-strand twists that fall from a middle part down round the face."""
    rng = np.random.default_rng(seed)
    items = [s.shell(lambda p, n, h: 0.035, seed, 0.1)]
    spots, out, high = s.roots(count, seed)
    half = (s.v[s.hairy].max(0) - s.v[s.hairy].min(0)) / 2 + 0.035
    for p, n, h in zip(spots, out, high):
        side = 1 if p[0] > 0 else -1
        at = p + n * 0.03
        path = [p.copy(), at.copy()]
        step = 0.062
        total = int(max(4, (long * (0.55 + 0.45 * h) * (0.9 + 0.2 * rng.random())) / step))
        # Fall away from the part, over the curve of the head, then straight down.
        lean = np.array([side * (0.9 if abs(p[0]) < 0.3 else 0.35), 0, (0.55 if p[2] > s.middle[2] - 0.05 else -0.15)])
        for _ in range(total):
            way = np.array([0, -1.0, 0]) + lean * max(0.0, (at[1] - s.middle[1]) / half[1]) * 2.2 + rng.normal(0, 0.09, 3)
            at = at + way / np.linalg.norm(way) * step
            off = (at - s.middle) / half
            if at[1] < s.middle[1]: off[1] = 0
            r = np.linalg.norm(off)
            if r < 1.03: at = s.middle * [1, 0 if at[1] < s.middle[1] else 1, 1] + [0, at[1] if at[1] < s.middle[1] else 0, 0] + off / max(r, 1e-6) * 1.03 * half * [1, 0 if at[1] < s.middle[1] else 1, 1]
            # Keep it off the face.
            if at[2] < s.middle[2] - 0.16 and at[1] < s.top - 0.22 and abs(at[0]) < half[0] * 0.93: at[0] = side * half[0] * 0.95
            path.append(at.copy())
        path = np.array(path)
        t = np.linspace(0, 1, len(path))
        fine = np.interp(np.linspace(0, 1, len(path) * 2 - 1), t, path[:, 0]), np.interp(np.linspace(0, 1, len(path) * 2 - 1), t, path[:, 1]), np.interp(np.linspace(0, 1, len(path) * 2 - 1), t, path[:, 2])
        path = np.stack(fine, 1)
        rope = thick * (1 + 0.28 * (np.arange(len(path)) % 2)) * np.linspace(1.05, 0.7, len(path))
        items.append(tube(path, rope, 4, 0.8, 0.8))
    return merge(items)


def waves(s, count, long, seed=6, lock=0.029, sides=4, steps=8, lift=0.0, loose=1.0):
    """Thick wavy hair pushed up and back off the forehead, a bit of a mess."""
    rng = np.random.default_rng(seed)
    puff = lambda h: 0.035 + 0.10 * max(0.0, h - 0.4)
    items = [s.shell(lambda p, n, h: puff(h), seed, 0.25)]
    half = np.array([0.42, 0.42, 0.42])
    spots, out, high = s.roots(count, seed)
    for p, n, h, near in zip(spots, out, high, s.near):
        p = p + n * puff(h) * lift * near # rooted near the top of the heart, or it hides them
        front = np.clip((s.middle[2] - p[2]) / 0.3, 0, 1)
        size = long * (0.45 + 0.6 * h) * (0.8 + 0.4 * rng.random())
        phase, swing = rng.random() * 6, 0.026 * (0.6 + rng.random())
        at, up = p.copy(), n.copy()
        path = [at - n * 0.01]
        # Each lock lifts off, then lies back along the head.
        for k in range(1, steps):
            t = k / (steps - 1)
            back = np.array([0.10 * np.sign(p[0]), -0.25 - 0.5 * (1 - h), 1.0])
            back -= up * (back @ up)
            back /= max(np.linalg.norm(back), 1e-6)
            rise = 1.5 * (1 - t) ** 2 * (0.35 + 0.65 * h) + 0.25 * front * h - 0.25 * t
            rise *= loose
            way = back + up * rise
            way /= np.linalg.norm(way)
            side = np.cross(up, back)
            at = at + way * size / (steps - 1) + side * np.cos(t * 7 + phase) * swing * 0.55 + up * np.sin(t * 8 + phase) * swing * 0.35
            up = at - s.middle
            up /= np.linalg.norm(up)
            path.append(at.copy())
        width = lock * np.interp(np.linspace(0, 7, steps), np.arange(8), [0.8, 1.05, 1.15, 1.12, 1.0, 0.8, 0.5, 0.14]) * (0.8 + 0.4 * rng.random())
        items.append(tube(path, width, sides, 0, 0.42, n))
    return merge(items)


def hair_picture(color, seed=1, curly=True):
    """Dark hair with lighter and darker strands or curls all through it."""
    rng = np.random.default_rng(seed)
    im = Image.new("L", (512, 512), 96)
    d = ImageDraw.Draw(im)
    for i in range(2600 if curly else 1800):
        x, y, tone = rng.random() * 560 - 24, rng.random() * 560 - 24, int(rng.choice([40, 62, 84, 128, 158, 190]))
        if curly:
            r = 5 + rng.random() * 9
            a = rng.random() * 360
            d.arc([x - r, y - r, x + r, y + r], a, a + 140 + rng.random() * 170, fill=tone, width=2)
        else:
            lean = rng.normal(0, 14)
            d.line([(x, y), (x + lean * 0.5, y + 34), (x + lean, y + 80)], fill=tone, width=2)
    shade = np.asarray(im.filter(ImageFilter.GaussianBlur(0.7))) / 110.0
    return picture(np.clip(np.array(color) / 255.0 * (0.25 + 0.85 * shade[..., None] ** 1.25), 0, 1))


def round_uv(v, middle):
    d = v - middle
    return np.stack([np.arctan2(d[:, 0], d[:, 2]) / (2 * np.pi) * 3 % 1, d[:, 1] * 3 % 1], 1)
