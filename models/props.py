"""What gets in the way on the run, done properly: tires, trash, carts, barriers and
the rest. Shapes, pictures and wear are all made here; nothing comes from outside.

    python props.py <output folder> [Group ...]     makes props.glb and props.json
    python props.py <output folder> shapes          measures the hitboxes and writes
                                                    src/shared/Shapes.luau

Naming groups makes only those, for a quick look. Three studs to the metre, feet at
y = 0, the front facing -z. The sizes of the carts, barriers, drum, cones,
posts, wheelbarrow, gate, mower and shopping cart were looked up; the rest are the usual ones.

How it works: each part is a mesh with corners on a `skin`, a rectangle of one of
three pictures that a function here paints. Blender then works out how much light
reaches every spot, and that is multiplied in, so parts darken where they touch.
Small parts use a `ramp` skin, which runs from dark to light: they pick their row by
the light that reaches each corner, so many parts can share a few pixels.
"""
import os
import sys

import bpy
import numpy as np
from mathutils.bvhtree import BVHTree
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, map_coordinates

from pack import Piece, normals, save, tidy

OUT = sys.argv[1]
WANT = sys.argv[2:]
SIZE = 1024
IN = 0.0762  # an inch, in studs
X, Y, Z = np.eye(3)
PI = np.pi


# ---------------------------------------------------------------- painting
def rgb(*c): return np.array(c, float) / 255


def mix(a, b, t):
    a, b = np.asarray(a, float), np.asarray(b, float)
    t = np.asarray(t, float)
    return a + (b - a) * (t[..., None] if t.ndim == 2 else t)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def line(x, at, half, soft):
    """1 on a line at `at`, fading out over `soft`."""
    return 1 - step(half, half + soft, np.abs(x - at))


def cloud(w, h, cell, seed=0, octaves=4, stretch=1.0):
    """Cloudy noise from 0 to 1 that repeats at the edges."""
    rng = np.random.default_rng(seed)
    out = np.zeros((h, w))
    for o in range(octaves):
        c = cell / 2 ** o
        if c < 0.6 and o: break
        n = gaussian_filter(rng.normal(size=(h, w)), (c * 0.5, c * 0.5 * stretch), mode="wrap")
        out += n / max(n.std(), 1e-9) * 0.55 ** o
    out /= out.std()
    return np.clip(0.5 + out * 0.2, 0, 1)


def strokes(w, h, many, long, seed, wide=1, angle=None, spread=0.5, lo=0.3):
    """Thin scratches, 0 to 1."""
    rng = np.random.default_rng(seed)
    big = Image.new("L", (w * 2, h * 2))
    d = ImageDraw.Draw(big)
    for _ in range(many):
        x, y = rng.random() * w * 2, rng.random() * h * 2
        a = rng.random() * PI if angle is None else angle + rng.normal(0, spread)
        l, bow = long * 2 * rng.uniform(0.3, 1), rng.normal(0, 0.12)
        pts = [(x + np.cos(a + bow * t) * l * t, y + np.sin(a + bow * t) * l * t) for t in np.linspace(0, 1, 6)]
        d.line(pts, fill=int(255 * rng.uniform(lo, 1)), width=wide)
    return np.asarray(big.resize((w, h), Image.LANCZOS)) / 255.0


def relief(color, height, strong=1.0, cavity=0.5, soft=3.0, way=(-0.35, -0.75)):
    """Shades a picture as if it had this height (in pixels), lit from above."""
    gy, gx = np.gradient(height)
    n = np.stack([-gx, -gy, np.ones_like(gx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    l = np.array([way[0], way[1], 0.9]); l /= np.linalg.norm(l)
    lit = (n @ l) / l[2]
    hollow = np.clip((height - gaussian_filter(height, soft)) / soft, -1, 1)
    return np.clip(color * (1 + (lit - 1) * strong + hollow * cavity)[..., None], 0, 1)


SKINS = {}


class Skin:
    def __init__(self, sheet, name, w, h, paint, ramp, flat):
        self.sheet, self.name, self.w, self.h, self.paint, self.ramp, self.flat = sheet, name, w, h, paint, ramp, flat
        self.x = self.y = 0
        SKINS[name] = self

    def place(self, uv):
        return (np.clip(uv, 0, 1) * [self.w - 1, self.h - 1] + [self.x + 0.5, self.y + 0.5]) / SIZE


def skin(sheet, name, w, h, ramp=False, flat=False, **more):
    """Marks a function as the painter of a rectangle. It gets the size, and gives
    back colors from 0 to 1. `flat` ones are lit evenly from all round, for parts
    used many ways up."""
    def keep(paint):
        Skin(sheet, name, w, h, lambda: paint(w, h, **more), ramp, flat)
        return paint
    return keep


def lay_out():
    """Finds room for every skin on its picture."""
    gap = 4
    for sheet in range(3):
        shelves, top = [], 0
        for s in sorted((s for s in SKINS.values() if s.sheet == sheet), key=lambda s: (-s.h, -s.w)):
            w, h = s.w + 2 * gap, s.h + 2 * gap
            for shelf in shelves:
                # A shelf is a list of columns, each filled downwards.
                done = False
                for col in shelf["cols"]:
                    if w <= col["w"] and col["y"] + h <= shelf["y"] + shelf["h"]:
                        s.x, s.y, done = col["x"] + gap, col["y"] + gap, True
                        col["y"] += h
                        break
                if not done and shelf["x"] + w <= SIZE and h <= shelf["h"]:
                    s.x, s.y, done = shelf["x"] + gap, shelf["y"] + gap, True
                    shelf["cols"].append({"x": shelf["x"], "w": w, "y": shelf["y"] + h})
                    shelf["x"] += w
                if done: break
            else:
                assert top + h <= SIZE, ("no room on picture", sheet, "for", s.name, top + h)
                shelves.append({"x": w, "y": top, "h": h, "cols": [{"x": 0, "w": w, "y": top + h}]})
                s.x, s.y = gap, top + gap
                top += h
        used = sum(s.w * s.h for s in SKINS.values() if s.sheet == sheet)
        print("picture %d: %d%% used, %d rows left" % (sheet, 100 * used / SIZE ** 2, SIZE - top))


# ---------------------------------------------------------------- shapes
class Part:
    """A mesh on one skin. `uv` runs from 0 to 1 over the skin."""
    def __init__(self, v, f, uv, skin, crease=40, **info):
        self.v, self.f, self.uv = np.asarray(v, float), np.asarray(f, int).reshape(-1, 3), np.asarray(uv, float)
        self.skin, self.crease, self.info = skin, crease, info
        self.least = 0.22  # corners sunk in other parts never go quite black
        self.second = None  # triangles that share the picture of others and leave the light to them

    def put(self, move=(0, 0, 0), turn=None, scale=1.0, skin=None):
        """A copy somewhere else. A negative scale mirrors."""
        s = np.broadcast_to(np.asarray(scale, float), 3)
        v = self.v * s
        if turn is not None: v = v @ np.asarray(turn).T
        f = self.f[:, ::-1] if np.prod(s) < 0 else self.f
        p = Part(v + move, f, self.uv, skin or self.skin, self.crease, **self.info)
        p.least, p.second = self.least, self.second
        return p


def spin(x=0, y=0, z=0):
    """Turn in degrees about x, then y, then z... applied right to left as Rz Ry Rx."""
    x, y, z = np.radians([x, y, z])
    rx = np.array([[1, 0, 0], [0, np.cos(x), -np.sin(x)], [0, np.sin(x), np.cos(x)]])
    ry = np.array([[np.cos(y), 0, np.sin(y)], [0, 1, 0], [-np.sin(y), 0, np.cos(y)]])
    rz = np.array([[np.cos(z), -np.sin(z), 0], [np.sin(z), np.cos(z), 0], [0, 0, 1]])
    return rz @ ry @ rx


def joined(parts):
    """Parts on the same skin as one."""
    at, v, f, uv = 0, [], [], []
    for p in parts:
        v.append(p.v); f.append(p.f + at); uv.append(p.uv); at += len(p.v)
    return Part(np.concatenate(v), np.concatenate(f), np.concatenate(uv), parts[0].skin, parts[0].crease, **parts[0].info)


def patch(P, uv, skin, crease=40, flip=False, **info):
    """A surface from rows of points. Outward when rows go up and columns go from +x to +z."""
    r, c = P.shape[:2]
    a = (np.arange(r - 1)[:, None] * c + np.arange(c - 1)).reshape(-1)
    b, d, e = a + 1, a + c, a + c + 1
    f = np.concatenate([np.stack([a, d, b], 1), np.stack([b, d, e], 1)])
    if flip: f = f[:, ::-1]
    p = P.reshape(-1, 3)
    q = np.linalg.norm(np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]), axis=1) > 1e-9
    return Part(p, f[q], np.asarray(uv).reshape(-1, 2), skin, crease, **info)


def lengths(p):
    """How far along each point of a line is, from 0 to 1."""
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(np.asarray(p, float), axis=0), axis=1))])
    return d / d[-1]


def revolve(profile, sides, skin, u=(0, 1), v=(0, 1), repeat=1, vs=None, crease=40, wave=None, arc=(0, 2 * PI), **info):
    """Turned on a lathe about y. `profile` is (radius, height), going up the outside.
    `wave(angle, row)` changes the radius."""
    profile = np.asarray(profile, float)
    t = lengths(profile) if vs is None else np.asarray(vs, float)
    parts, each = [], sides // repeat
    for k in range(repeat):
        a = arc[0] + (arc[1] - arc[0]) * (k + np.linspace(0, 1, each + 1)) / repeat
        A, R = np.meshgrid(a, np.arange(len(profile)))
        r = profile[R, 0] * (1 if wave is None else wave(A, R))
        P = np.stack([np.cos(A) * r, profile[R, 1], np.sin(A) * r], -1)
        U, V = np.meshgrid(np.linspace(u[0], u[1], each + 1), v[0] + (v[1] - v[0]) * t)
        parts.append(patch(P, np.stack([U, V], -1), skin, crease, **info))
    return joined(parts)


def loop(w, d, r, k=3, more=1):
    """A rectangle with round corners, half sizes w by d, from the back middle (+z)
    round by -x, the front and +x, and home. `more` points along each straight side."""
    r = min(r, w * 0.999, d * 0.999)
    pts = []
    corners = [(-1, 1, PI / 2), (-1, -1, PI), (1, -1, 1.5 * PI), (1, 1, 0)]
    half = [(0, d)]
    for n, (sx, sz, a0) in enumerate(corners):
        ring = [(sx * (w - r) + np.cos(a) * r, sz * (d - r) + np.sin(a) * r) for a in a0 + np.linspace(0, PI / 2, k)]
        if pts:
            a, b = np.array(pts[-1]), np.array(ring[0])
            pts += [tuple(a + (b - a) * t) for t in np.linspace(0, 1, more + 2)[1:-1]]
        pts += ring
    return np.array(half + pts + half)


def loft(rows, skin, k=3, more=1, u=None, v=None, crease=40, cap=False, bend=None, **info):
    """Stacked round-cornered rectangles: (height, half width, half depth, middle z, corner[, middle x])."""
    rows = [tuple(r) + (0,) * (6 - len(r)) for r in rows]
    P = np.array([[(x + r[5], r[0], z + r[3]) for x, z in loop(r[1], r[2], r[4], k, more)] for r in rows])
    if u is None:
        ref = np.argmax([r[1] + r[2] for r in rows])
        u = lengths(P[ref])
    if v is None: v = lengths(np.array([(r[0], (r[1] + r[2])) for r in rows]))
    U, V = np.meshgrid(u, v)
    if bend is not None: P = bend(P)
    out = patch(P, np.stack([U, V], -1), skin, crease, **info)
    return out


def tube(path, radius, sides, skin, u=None, crease=60, caps=True, flat=1.0, frame=None, long=1.0, v=None, twist=0.0, **info):
    """A pipe along a path, for ramp skins: u runs along it, `long` studs to the skin's width."""
    path = np.asarray(path, float)
    n = len(path)
    radius = np.broadcast_to(np.asarray(radius, float), (n,))
    ahead = np.gradient(path, axis=0)
    ahead /= np.maximum(np.linalg.norm(ahead, axis=1, keepdims=True), 1e-9)
    side = np.cross(ahead[0], frame if frame is not None else (0.31, 0.9, 0.3))
    side /= max(np.linalg.norm(side), 1e-9)
    P = np.zeros((n, sides + 1, 3))
    for i in range(n):
        side = side - ahead[i] * (side @ ahead[i])
        side /= max(np.linalg.norm(side), 1e-9)
        up = np.cross(ahead[i], side)
        for j in range(sides + 1):
            a = -(j % sides) / sides * 2 * PI + twist
            P[i, j] = path[i] + radius[i] * (np.cos(a) * side + np.sin(a) * up * flat)
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]) / long
    if u is None:
        start = (path[0] @ [3.1, 7.7, 5.3]) % 0.4
        u = start + d
        if u[-1] > 1: u = np.abs((u + 1) % 2 - 1)  # back and forth
    else:
        u = u[0] + (u[1] - u[0]) * d / d[-1]
    if v is None:
        uv = np.stack(np.meshgrid(np.zeros(sides + 1) + 0.5, u), -1)[..., ::-1]
    else:
        uv = np.stack(np.meshgrid(np.linspace(v[0], v[1], sides + 1), u), -1)[..., ::-1]
    body = patch(P, uv, skin, crease, **info)
    if not caps: return body
    v, f, w = [body.v], [body.f], [body.uv]
    at = len(body.v)
    for row, way in ((0, 1), (n - 1, -1)):
        ring = P[row, :-1]
        v.append(ring); w.append(uv[row, :-1])
        t = np.array([[at, at + j, at + j + 1] for j in range(1, sides - 1)])
        if len(t): f.append(t if way > 0 else t[:, ::-1])
        at += sides
    return Part(np.concatenate(v), np.concatenate(f), np.concatenate(w), skin, crease, **info)


def smooth_path(points, each=4):
    """A curve through points (Catmull-Rom)."""
    p = np.asarray(points, float)
    q = np.concatenate([[2 * p[0] - p[1]], p, [2 * p[-1] - p[-2]]])
    out = []
    for i in range(1, len(q) - 2):
        for t in np.linspace(0, 1, each, endpoint=False):
            a, b, c, d = q[i - 1], q[i], q[i + 1], q[i + 2]
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [p[-1]])


def rbox(size, skin, bevel=0.02, faces=None, long=1.0, crease=60, second=(), **info):
    """A box with rounded edges, middle at 0. `faces` gives each side ('+x' ...) its own
    rectangle (u0, v0, u1, v1) of the skin; without it, u runs along the longest way.
    Sides named in `second` use the same bit of picture as another."""
    s = np.asarray(size, float) / 2
    b = min(bevel, *(s * 0.98))
    v, f, uv = [], [], []
    axis = int(np.argmax(size))
    order = {0: (2, 1), 1: (0, 2), 2: (0, 1)}
    # Three rectangles a side each way, joined by bevels.
    corner, shy = {}, []
    def add(p, face):
        v.append(p)
        if faces:
            name = "+-"[int(face[1] < 0)] + "xyz"[face[0]]
            u0, v0, u1, v1 = faces.get(name) or faces.get(name[1]) or faces["all"]
            a, c = order[face[0]]
            # Seen from outside, u goes right and v goes down.
            right = {"+x": -1, "-x": 1, "+z": 1, "-z": -1, "+y": 1, "-y": 1}[name]
            down = {"+y": 1, "-y": -1}.get(name, -1)
            U = 0.5 + 0.5 * right * p[a] / s[a]
            W = 0.5 + 0.5 * down * p[c] / s[c]
            uv.append((u0 + (u1 - u0) * U, v0 + (v1 - v0) * W))
        else:
            uv.append(((p[axis] + s[axis]) / long % 2, 0.5))
        return len(v) - 1
    ids = {}
    for ax in range(3):
        a, c = order[ax]
        for way in (1, -1):
            q = []
            for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                p = np.zeros(3); p[ax] = way * s[ax]; p[a] = i * (s[a] - b); p[c] = j * (s[c] - b)
                n = add(p, (ax, way)); q.append(n)
                key = [0, 0, 0]; key[ax] = way; key[a] = i; key[c] = j
                corner.setdefault(tuple(key), {})[ax] = n
            f += [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]
            shy += ["+-"[way < 0] + "xyz"[ax] in second] * 2
    if b > 1e-6:
        for ax in range(3):  # edges running along ax
            a, c = [x for x in range(3) if x != ax]
            for i in (-1, 1):
                for j in (-1, 1):
                    k0, k1 = [0, 0, 0], [0, 0, 0]
                    k0[ax], k1[ax] = -1, 1
                    k0[a] = k1[a] = i; k0[c] = k1[c] = j
                    p, q = corner[tuple(k0)], corner[tuple(k1)]
                    f += [[p[a], q[a], q[c]], [p[a], q[c], p[c]]]
        for key, three in corner.items():
            f.append([three[0], three[1], three[2]])
    v, f, uv = np.array(v), np.array(f), np.array(uv)
    if not faces: uv[:, 0] = np.where(uv[:, 0] > 1, 2 - uv[:, 0], uv[:, 0])
    middle = v[f].mean(1)
    wrong = np.einsum("ij,ij->i", np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), middle / s) < 0
    f[wrong] = f[wrong][:, ::-1]
    p = Part(v, f, uv, skin, crease, **info)
    if second: p.second = np.array(shy + [False] * (len(f) - len(shy)))
    return p


def fan(ring, middle, uv_ring, uv_middle, skin, crease=40, flip=False, **info):
    """A cap: a ring of points (closed, last same as first or not) to a middle."""
    ring = np.asarray(ring, float)
    n = len(ring)
    v = np.concatenate([ring, [middle]])
    uv = np.concatenate([np.asarray(uv_ring, float), [uv_middle]])
    f = np.array([[j, n, (j + 1) % n] for j in range(n)])
    if flip: f = f[:, ::-1]
    p = v[f]
    keep = np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1) > 1e-9
    return Part(v, f[keep], uv, skin, crease, **info)


PROPS, STAGE = {}, []


def prop(name):
    """Marks a function that gives the parts of one prop."""
    def keep(make):
        PROPS[name] = make
        return make
    return keep


def stage(make):
    """Parts made only so that a shared skin is lit fairly. They are not in the pack."""
    STAGE.append(make)
    return make


def neon(part, color, name="Lamp", material="Neon", **more):
    """A part with no picture: glowing or see-through things."""
    return Part(part.v, part.f, part.uv, None, part.crease, Name=name, Color=list(color), Material=material, **more)


# ---------------------------------------------------------------- tires
RUBBER = rgb(46, 45, 45)
DUST = rgb(116, 104, 88)


@skin(0, "tread", 512, 132, flat=True)
def tread(w, h):
    """A third of the way round a worn all-season tire, 8 inches across."""
    x, y = np.meshgrid(np.arange(w), np.linspace(-1, 1, h))
    wave = 0.018 * np.sin(x / w * 2 * PI * 16)
    a = np.abs(y + wave * (np.abs(y) < 0.4))
    high = np.ones((h, w))
    high -= np.maximum(line(a, 0.17, 0.045, 0.02), line(a, 0.50, 0.05, 0.02))
    pitch = w / 24
    # Shoulder blocks: curved slots running out over the edge.
    bow = x + np.sign(y) * 10 * np.maximum(a - 0.5, 0) ** 1.3 + (y > 0) * pitch / 2
    slot = line((bow % pitch) - pitch / 2, 0, 1.8, 1.6) * step(0.54, 0.58, a)
    fine = line(((bow + pitch / 2) % pitch) - pitch / 2, 0, 0.4, 1.0) * step(0.56, 0.6, a) * 0.55
    # The ribs between the grooves: slanted half slots and fine cuts.
    slant = x + 26 * y
    rib = (a > 0.22) & (a < 0.45)
    half = line((slant % pitch) - pitch / 2, 0, 1.3, 1.4) * rib * step(0.27, 0.31, a)
    cut = line(((slant + pitch / 2) % pitch) - pitch / 2, 0, 0.3, 0.9) * rib * 0.5
    core = line((x + 14 * y) % (pitch / 2) - pitch / 4, 0, 0.3, 0.9) * (a < 0.11) * 0.5
    high -= np.maximum.reduce([slot, fine, half, cut, core])
    high = np.clip(gaussian_filter(high, 0.6, mode="wrap"), 0, 1)
    wear = cloud(w, h, 60, 3)
    color = mix(rgb(24, 23, 23), rgb(74, 71, 68), high)
    color = mix(color, DUST * 0.8, (0.18 + 0.5 * step(0.45, 0.75, wear)) * high * 0.75)
    color = mix(color, DUST * 0.45, (1 - high) * step(0.4, 0.7, cloud(w, h, 24, 4)) * 0.6)
    color = color * (0.9 + 0.2 * cloud(w, h, 3, 5, 2))[..., None]
    return relief(color, high * 3.2, 0.7, 0.55, 2.5)


@skin(0, "sidewall", 512, 104, flat=True)
def sidewall(w, h):
    """From the bead (top) out to the shoulder."""
    x, y = np.meshgrid(np.arange(w), np.linspace(0, 1, h))
    high = np.zeros((h, w))
    for at, half, tall in ((0.05, 0.012, 1.4), (0.12, 0.008, 0.8), (0.23, 0.02, 1.6), (0.29, 0.006, 0.7), (0.62, 0.007, 0.8), (0.66, 0.007, 0.8), (0.70, 0.02, 1.5)):
        high += line(y, at, half, 0.012) * tall
    ribs = 0.5 + 0.5 * np.cos(x / w * 2 * PI * 110)
    high += ribs * 1.0 * step(0.735, 0.745, y) * (1 - step(0.83, 0.84, y))
    # The shoulder blocks carry on down the edge.
    pitch = w / 24
    block = line((x % pitch) - pitch / 2, 0, 1.8, 1.6) * step(0.885, 0.90, y)
    high += (step(0.865, 0.88, y) * 1.8) - block * 1.8
    # A shallow band where the maker's name would go, left bare.
    high -= 0.5 * step(0.32, 0.34, y) * (1 - step(0.58, 0.6, y))
    dirt = cloud(w, h, 40, 7) * 0.7 + cloud(w, h, 9, 8) * 0.3
    color = mix(rgb(52, 51, 51), rgb(68, 66, 64), cloud(w, h, 18, 9))
    color = mix(color, DUST * 0.85, step(0.42, 0.8, dirt) * 0.55)
    rub = step(0.55, 0.78, cloud(w, h, 14, 10, 3, 5)) * line(y, 0.72, 0.05, 0.08)
    color = mix(color, rgb(132, 126, 118), rub * 0.6)
    crack = strokes(w, h, 90, 9, 11, 1, 0, 0.25) * step(0.3, 0.6, y)
    color = mix(color, rgb(28, 27, 27), crack * 0.5)
    return relief(gaussian_filter(color, (0, 0.4, 0)), high, 0.9, 0.35, 3)


@skin(0, "liner", 128, 40, flat=True)
def liner(w, h):
    color = mix(rgb(24, 24, 25), rgb(44, 42, 40), cloud(w, h, 14, 12))
    y = np.linspace(0, 1, h)[:, None] * np.ones(w)
    return color * (0.75 + 0.5 * np.abs(y - 0.5))[..., None]


def tire(sides=36, under=True, over=True, inside=True):
    """205/65R16: 26 inches tall, 8 wide, lying flat with its middle at 0."""
    R, W, B = 13 * IN, 4.1 * IN, 8.05 * IN
    wall = np.array([(B, W * 0.86), (B + 0.07, W * 1.04), (R * 0.84, W * 1.09), (R * 0.962, W * 0.86)])
    crown = np.array([(R * 0.962, -W * 0.86), (R * 0.996, -W * 0.52), (R * 0.996, W * 0.52), (R * 0.962, W * 0.86)])
    parts = [revolve(crown, sides, "tread", repeat=3, crease=60)]
    if over: parts.append(revolve(wall[::-1], sides, "sidewall", repeat=3, v=(1, 0), crease=60))
    if under: parts.append(revolve(wall * [1, -1], sides, "sidewall", repeat=3, crease=60))
    if inside:
        hole = np.array([(B, W * 0.86), (R * 0.85, W * 0.72), (R * 0.85, -W * 0.72), (B, -W * 0.86)])
        parts.append(revolve(hole, sides, "liner", repeat=3, crease=60))
    return parts


@stage
def lone_tire():
    return [p.put((0, 5, 0)) for p in tire()]


@prop("Tires")
def tires():
    wide = 4.1 * IN * 1.09
    out = [p.put((-0.42, wide, 0.02)) for p in tire(33)]
    out += [p.put((-0.36, wide * 3 - 0.03, -0.05), spin(1.5, 40, 1.2)) for p in tire(33)]
    # The third leans on the other two, its foot out to the side.
    lean = 66
    a = np.radians(lean)
    foot = 13 * IN * np.sin(a) + wide * np.cos(a)
    out += [p.put((1.12, foot - 0.02, 0.10), spin(0, 14, 0) @ spin(0, 0, lean) @ spin(0, 25, 0)) for p in tire(36)]
    return out


@prop("TireStack")
def tire_stack():
    rng = np.random.default_rng(4)
    wide = 4.1 * IN * 1.09
    out, y = [], wide
    for k in range(5):
        x, z = [(0.03, 0.02), (-0.07, 0.05), (0.09, -0.04), (-0.02, -0.08), (0.12, 0.05)][k]
        turn = spin(0, 0, [0, 0.8, -1.2, 1.0, -2.2][k]) @ spin(rng.normal(0, 0.6), rng.random() * 120, 0)
        out += [p.put((x, y, z), turn) for p in tire(27 if k < 4 else 33, under=k in (0, 2), over=True, inside=k > 2)]
        y += wide * 2 - 0.035
    return out


# ---------------------------------------------------------------- trash bags
def bag_shape(seed, wide=1.0, tall=1.0, frames=34, rows=56, cols=84):
    """A tied bag of trash: plastic with more skin than it needs, let fall over lumps of
    rubbish by Blender's cloth. Gives a grid of points from the knot down to the ground."""
    keep = os.path.join(OUT, "bag-%d.npy" % seed)
    if os.path.exists(keep): return np.load(keep)
    rng = np.random.default_rng(seed)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene

    def mesh(name, v, f):
        m = bpy.data.meshes.new(name)
        m.from_pydata(np.asarray(v).tolist(), [], np.asarray(f).tolist())
        o = bpy.data.objects.new(name, m)
        scene.collection.objects.link(o)
        return o

    # In here z is up and sizes are in tenths of a metre, which keeps the cloth steady.
    R, H = 3.1 * wide, 4.3 * tall
    t = np.linspace(0, 1, rows)[:, None]
    a = np.arange(cols) / cols * 2 * PI
    # From the neck, out over the shoulders, down and under.
    r = np.interp(t[:, 0], [0, 0.05, 0.12, 0.25, 0.42, 0.6, 0.78, 0.9, 1], [0.07, 0.10, 0.30, 0.68, 0.95, 1.0, 0.9, 0.55, 0.02])[:, None] * R
    z = np.interp(t[:, 0], [0, 0.05, 0.12, 0.25, 0.42, 0.6, 0.78, 0.9, 1], [0.92, 0.86, 0.83, 0.78, 0.58, 0.32, 0.07, 0.012, 0.01])[:, None] * H
    pleat = 1 + 0.05 * np.sin(a * 11 + rng.random() * 6) * np.exp(-t * 5) + 0.04 * np.sin(a * 17 + 1) * np.exp(-t * 3)
    v = np.stack([np.cos(a) * r * pleat, np.sin(a) * r * pleat, z * np.ones(cols)], -1) * 1.06
    v += rng.normal(0, 0.012, v.shape)
    i, j = np.meshgrid(np.arange(rows - 1), np.arange(cols), indexing="ij")
    k = (j + 1) % cols
    f = np.stack([i * cols + j, (i + 1) * cols + j, (i + 1) * cols + k, i * cols + k], -1).reshape(-1, 4)
    bag = mesh("bag", v.reshape(-1, 3), f)
    # What is inside: a big soft lump, and boxes, tubs and bottles pushing out.
    lumps = []
    def ball(at, size, square):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=12)
        o = bpy.context.active_object
        p = np.array([q.co for q in o.data.vertices])
        p = np.sign(p) * np.abs(p) ** square
        turn = np.linalg.qr(rng.normal(size=(3, 3)))[0]
        p = (p * size) @ turn.T + at
        p[:, 2] = np.maximum(p[:, 2], 0.03)
        o.data.vertices.foreach_set("co", p.astype(np.float32).reshape(-1))
        o.modifiers.new("hit", "COLLISION")
        o.collision.thickness_outer = 0.05
        o.collision.cloth_friction = 6
        lumps.append(o)
    ball([0, 0, H * 0.36], np.array([0.72 * R, 0.70 * R, 0.33 * H]), 1.0)
    for n in range(9):
        b = n * 2.4 + rng.random()
        s = R * rng.uniform(0.26, 0.42)
        ball([np.cos(b) * R * 0.47, np.sin(b) * R * 0.47, H * rng.uniform(0.18, 0.56)], np.array([s, s * rng.uniform(0.6, 1), s * rng.uniform(0.5, 1)]), 0.55 if n % 2 else 0.9)
    floor = mesh("floor", [(-9, -9, 0), (9, -9, 0), (9, 9, 0), (-9, 9, 0)], [(0, 1, 2, 3)])
    floor.modifiers.new("hit", "COLLISION")
    pin = bag.vertex_groups.new(name="pin")
    pin.add(list(range(cols * 2)), 1.0, "REPLACE")
    c = bag.modifiers.new("cloth", "CLOTH")
    s = c.settings
    s.quality, s.mass = 8, 0.06
    s.tension_stiffness = s.compression_stiffness = 30
    s.shear_stiffness, s.bending_stiffness = 14, 0.02
    s.tension_damping = s.compression_damping = s.shear_damping = 6
    s.air_damping = 2
    s.vertex_group_mass, s.pin_stiffness = "pin", 1
    s.shrink_min = -0.12
    s.use_pressure, s.uniform_pressure_force = True, -0.9
    c.collision_settings.distance_min = 0.03
    c.collision_settings.use_self_collision = False
    c.point_cache.frame_end = frames
    for frame in range(1, frames + 1):
        scene.frame_set(frame)
    done = bag.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
    out = np.zeros(rows * cols * 3, np.float32)
    done.vertices.foreach_get("co", out)
    out = out.reshape(rows, cols, 3).astype(float)
    out = np.stack([out[..., 0], out[..., 2], -out[..., 1]], -1) * 0.3
    # The knot, and the loose end of the neck fanned out over it.
    a = np.arange(cols) / cols * 2 * PI
    foot = out[1].mean(0)
    top = []
    for r, y, ruffle, lean in ((0.05, 0.13, 0.1, 0), (0.17, 0.26, 0.45, 0.4), (0.255, 0.37, 0.5, 1.0), (0.27, 0.375, 0.5, 1.0), (0.19, 0.27, 0.4, 0.4), (0.075, 0.165, 0.15, 0), (0.055, 0.14, 0.1, 0), (0.10, 0.10, 0.12, 0), (0.115, 0.055, 0.15, 0), (0.07, 0.01, 0.12, 0)):
        w = 1 + ruffle * (0.55 * np.sin(a * 3 + seed) + 0.35 * np.sin(a * 7 + seed * 2.1) + 0.2 * np.sin(a * 12 + seed * 3.3))
        lift = ruffle * 0.10 * np.sin(a * 2 + seed * 1.7) + ruffle * 0.06 * np.sin(a * 5 + seed)
        top.append(np.stack([np.cos(a) * r * w * 1.25 + lean * 0.05, y + lift, np.sin(a) * r * w * 0.85 - lean * 0.03], -1) + foot)
    top = np.array(top)
    fine = np.linspace(0, len(top) - 1, 28)
    low = np.floor(fine).astype(int).clip(0, len(top) - 2)
    top = top[low] + (top[low + 1] - top[low]) * (fine - low)[:, None, None]
    out = np.concatenate([top, out[1:]])
    np.save(keep, out)
    return out


KNOT = 28   # how many rows of a bag are its knot
CORE = 0.36 # and how much of the picture, out from the middle


def bag_radius(rows):
    """How far out on the picture each row of a bag is, 0 to 1."""
    rest = np.linspace(0, 1, rows - KNOT + 1)[1:]
    return np.concatenate([np.linspace(0.03, CORE, KNOT), CORE + (1 - CORE) * np.interp(rest, [0, 0.55, 0.85, 1], [0, 0.72, 0.95, 1])])


def paint_bag(w, h, seed):
    grid = bag_shape(seed)
    rows, cols = grid.shape[:2]
    wrap = np.concatenate([grid[:, -1:], grid, grid[:, :1]], 1)
    down = np.gradient(grid, axis=0)
    round_ = (wrap[:, 2:] - wrap[:, :-2]) / 2
    n = np.cross(round_, -down)
    n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)
    n *= np.sign(np.einsum("ijk,ijk->", n[KNOT + 4:], grid[KNOT + 4:] - grid[KNOT + 4:].mean((0, 1))))
    # Hollows: how far each spot lies below its neighbours.
    smooth = np.stack([gaussian_filter(grid[..., k], 2.2, mode=("nearest", "wrap")) for k in range(3)], -1)
    hollow = np.einsum("ijk,ijk->ij", grid - smooth, n) / 0.03
    y, x = np.mgrid[0:h, 0:w]
    x, y = (x + 0.5) / w * 2 - 1, (y + 0.5) / h * 2 - 1
    r, a = np.hypot(x, y), np.arctan2(y, x) % (2 * PI)
    row = np.interp(np.clip(r, 0, 1), bag_radius(rows), np.arange(rows))
    col = a / (2 * PI) * cols
    look = lambda g: map_coordinates(np.concatenate([g, g[:, :3]], 1), [row, col], order=1)
    n = np.stack([look(n[..., k]) for k in range(3)], -1)
    deep = look(hollow)
    # Fine creases the cloth was too coarse for.
    crease = sum(np.abs(cloud(w, h, c, seed + c, 1) - 0.5) * q for c, q in ((34, 1.0), (17, 0.7), (8, 0.35)))
    gy, gx = np.gradient(crease)
    tx = np.stack([-np.sin(a), 0 * a, np.cos(a)], -1)
    ty = np.cross(n, tx)
    n = n + tx * (gx * 3.0)[..., None] + ty * (gy * 3.0)[..., None]
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    shine = np.zeros((h, w))
    for k, (turn, up, much, sharp) in enumerate([(t, 36, 0.60, 70) for t in (20, 95, 160, 235, 310)] + [(t, 62, 0.40, 60) for t in (55, 130, 200, 275, 350)] + [(0, 90, 0.10, 5)]):
        t, u = np.radians([turn, up])
        l = np.array([np.cos(t) * np.cos(u), np.sin(u), np.sin(t) * np.cos(u)])
        shine += much * np.clip(n @ l, 0, 1) ** sharp
    dust = step(0.5, 0.85, cloud(w, h, 40, seed + 50)) * np.clip(n[..., 1], 0, 1)
    color = mix(rgb(24, 24, 27), rgb(82, 77, 70), dust * 0.35)
    color = color + shine[..., None] * rgb(196, 202, 214)
    return np.clip(color * (1 + np.clip(deep, -1.2, 0.6) * 0.5)[..., None], 0, 1)


for _k in (1, 2): skin(0, "bag%d" % _k, 252, 252, seed=_k)(paint_bag)


def bag(seed, goal=430):
    """One bag with few triangles, standing at the middle."""
    from cloth import thin
    grid = bag_shape(seed)
    rows, cols = grid.shape[:2]
    r = bag_radius(rows)[:, None]
    a = np.arange(cols + 1) / cols * 2 * PI
    uv = np.stack([0.5 + 0.5 * r * np.cos(a), 0.5 + 0.5 * r * np.sin(a)], -1)
    p = patch(np.concatenate([grid, grid[:, :1]], 1), uv, "bag%d" % seed, None)
    if np.einsum("ij,ij->i", p.v[p.f[:, 0]], np.cross(p.v[p.f[:, 1]], p.v[p.f[:, 2]])).sum() < 0: p.f = p.f[:, ::-1]
    v, f, w = thin(p.v, p.f, p.uv, goal)
    return Part(v, f, w, "bag%d" % seed, 180)


def unburied(parts, deep=0.05):
    """Drops triangles nobody can see: inside another bag, or flat on the ground."""
    trees = [(BVHTree.FromPolygons(p.v.tolist(), p.f.tolist()), p.v[p.v[:, 1] < p.v[:, 1].min() + 0.8].mean(0)) for p in parts]
    for n, p in enumerate(parts):
        keep = []
        for tri in p.f:
            q = p.v[tri]
            hidden = q[:, 1].max() < 0.03
            for m, (tree, c) in enumerate(trees):
                if m == n or hidden: continue
                hidden = True
                for s in q:
                    long = np.linalg.norm(s - c)
                    hit = tree.ray_cast(c.tolist(), ((s - c) / long).tolist())[3]
                    if hit is None or long > hit - deep: hidden = False
            keep.append(not hidden)
        p.f = p.f[np.array(keep)]
    return parts


@prop("Bags")
def bags():
    a, b = bag(1, 560), bag(2, 560)
    c, d = bag(1, 430), bag(2, 430)
    return unburied([a.put((-0.86, -0.03, 0.12), spin(y=25), 0.98), b.put((0.86, -0.03, 0.18), spin(y=200), 0.96), d.put((0.02, -0.03, -0.80), spin(y=80), 0.92),
                     a.put((-0.02, 0.80, -0.06), spin(8, 130, -7), 0.80), c.put((1.24, 0.14, -0.78), spin(4, 260, -16), 0.66)])


# ---------------------------------------------------------------- wheeled carts
GREEN, BLUE = rgb(50, 86, 62), rgb(36, 84, 148)
# The 96-gallon kind is 45 inches tall, 28 wide and 34 deep with its handle.
# Rows of the body: height, half width, half depth, middle z, corner.
BIN = [(0.10, 0.70, 0.70, -0.13, 0.20), (0.15, 0.76, 0.76, -0.13, 0.24), (0.80, 0.83, 0.86, -0.09, 0.25), (1.60, 0.915, 0.97, -0.04, 0.26), (2.30, 0.985, 1.055, 0, 0.27),
       (2.34, 1.02, 1.09, 0, 0.29), (2.86, 1.035, 1.115, 0, 0.29), (2.90, 1.075, 1.155, 0, 0.31), (3.06, 1.075, 1.155, 0, 0.31)]
BIN_V = 1 - lengths([(r[0], r[1] + r[2]) for r in BIN])
HALF = 0.5  # the picture runs from the back middle to the front middle; the other side is its mirror


def plastic(w, h, base, seed):
    """Old polyethylene: faded, faintly mottled."""
    color = base * (0.93 + 0.16 * cloud(w, h, 70, seed))[..., None] * (0.97 + 0.06 * cloud(w, h, 2.2, seed + 1, 2))[..., None]
    chalk = step(0.45, 0.9, cloud(w, h, 90, seed + 2))
    return mix(color, base * 0.6 + 0.24, chalk * 0.28)


def paint_bin(w, h, base, seed):
    s, v = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
    y = np.interp(v, BIN_V[::-1], [r[0] for r in BIN][::-1])  # height in studs
    px = h / 3.1  # pixels to the stud
    color = plastic(w, h, base, seed)
    color = mix(color, base * 0.6 + 0.24, step(1.2, 3.0, y) * 0.16)  # the sun gets the top more
    high = np.zeros((h, w))
    # The pocket the truck's arm grips, on the front, with a lip round it.
    front = np.clip((s - 0.76) / 0.24, 0, 1)
    pocket = step(0.12, 0.2, front) * step(1.98, 2.03, y) * (1 - step(2.24, 2.29, y))
    high -= pocket * 5
    color = color * (1 - 0.45 * pocket)[..., None]
    # Moulded steps and a parting line.
    high += line(y, 1.86, 0.02, 0.02) * 1.2 * step(0.70, 0.74, s) - line(y, 0.42, 0.01, 0.015) * 1.0
    # A raised square panel on the side where a town would put its name: left blank.
    side = np.maximum(np.abs(s - 0.5) / 0.115, np.abs(y - 1.62) / 0.36)
    high += (1 - step(0.97, 1.0, side)) * 1.4 - (1 - step(0.90, 0.93, side)) * 0.9
    # Dents: soft hollows with a stressed, paler rim.
    for x0, y0, a, b, deep in ((0.60, 0.95, 0.06, 0.24, 6), (0.33, 0.62, 0.03, 0.12, 3), (0.90, 1.2, 0.05, 0.18, 3)):
        d = np.hypot((s - x0) / a, (y - y0) / b)
        high -= deep * np.exp(-d * d * 1.6)
        color = mix(color, base * 0.5 + 0.38, np.exp(-((d - 1.05) / 0.22) ** 2) * 0.20 * cloud(w, h, 9, seed + 5))
    # Scuffs: pale scratches low down and at the corners, gouges from the truck's arm.
    low = 1 - step(0.2, 1.6, y)
    corner = np.maximum(line(s, 0.255, 0.012, 0.03), line(s, 0.745, 0.012, 0.03))
    scuff = strokes(w, h, 240, 26, seed + 6, 1, 0.1, 0.35) * np.clip(low * 0.8 + corner * 0.9 + 0.08, 0, 1)
    scuff += strokes(w, h, 70, 40, seed + 7, 2, 0, 0.12) * step(1.7, 1.95, y) * (1 - step(2.3, 2.5, y)) * step(0.45, 0.6, s)
    color = mix(color, base * 0.45 + 0.46, np.clip(scuff, 0, 1) * 0.62)
    high -= np.clip(scuff, 0, 1) * 0.8
    # Runs of old juice from the lip, and mud splashed up from the ground.
    runs = step(0.56, 0.85, cloud(w, h, 7, seed + 8, 2, 1) * 0.35 + gaussian_filter(np.random.default_rng(seed).random((1, w)), (0, 1.5)).repeat(h, 0) * 0.65 / 0.62)
    color = mix(color, rgb(30, 28, 22), runs * step(1.0, 2.7, y) * (1 - step(2.84, 2.9, y)) * 0.30)
    mud = cloud(w, h, 26, seed + 9) * 0.6 + cloud(w, h, 5, seed + 10, 2) * 0.4
    # Each half mirrors the other, so nothing blotchy may touch the middle: it would make a figure.
    clear = step(0.03, 0.17, np.minimum(s, 1 - s))
    mud = 0.42 + (mud - 0.42) * clear
    splash = step(0.42, 0.72, mud + (0.55 - y) * 0.75)
    color = mix(color, rgb(112, 98, 78), splash * 0.62)
    spots = step(0.72, 0.8, cloud(w, h, 3.2, seed + 11, 1)) * (1 - step(0.5, 1.3, y))
    color = mix(color, rgb(104, 90, 70), spots * clear * 0.6)
    color = mix(color, rgb(26, 26, 22), line(y, 2.885, 0.012, 0.03) * 0.5)
    return relief(color, gaussian_filter(high, 0.7), 0.95, 0.5, 4)


def paint_lid(w, h, base, seed):
    x, z = np.meshgrid(np.linspace(-1, 1, w), np.linspace(-1, 1, h))  # front at the top
    color = plastic(w, h, base * 0.93, seed + 20)
    r = np.maximum(np.abs(x), np.abs(z))
    high = np.zeros((h, w))
    # A sunken field with fine ribs front to back.
    field = step(0.66, 0.70, np.maximum(np.abs(x), np.abs(z * 0.98)))
    high += field * 2.6
    for at in np.linspace(-0.54, 0.54, 8):
        high += line(x, at, 0.022, 0.03) * (1 - field) * 1.8
    high -= line(r, 0.86, 0.006, 0.012) * 1.5
    grit = step(0.45, 0.8, cloud(w, h, 30, seed + 21) + (1 - field) * 0.12)
    color = mix(color, rgb(122, 112, 94), grit * 0.36)
    color = mix(color, base * 0.45 + 0.46, strokes(w, h, 110, 30, seed + 22) * 0.45)
    leafy = step(0.74, 0.80, cloud(w, h, 6, seed + 23, 2)) * (1 - field)
    color = mix(color, rgb(58, 44, 30), leafy * 0.5)
    return relief(color, gaussian_filter(high, 0.8), 0.9, 0.5, 4)


for _n, _c, _s in (("green", GREEN, 100), ("blue", BLUE, 200)):
    skin(0, _n + "bin", 420, 330, base=_c, seed=_s)(paint_bin)
    skin(0, _n + "lid", 208, 216, base=_c, seed=_s)(paint_lid)
    skin(0, _n, 96, 28, ramp=True, base=_c * 1.02, seed=_s + 40)(plastic)


@skin(0, "black", 96, 28, ramp=True)
def black(w, h):
    """Black plastic and dirty steel."""
    c = mix(rgb(38, 38, 40), rgb(58, 56, 54), cloud(w, h, 20, 31))
    return c * (0.9 + 0.2 * cloud(w, 1, 2, 32, 2))[..., None]


@skin(0, "hub", 192, 72, flat=True)
def hub(w, h):
    """Half of a blown plastic wheel, from its middle (top) out over the tread."""
    x, y = np.meshgrid(np.arange(w) / w * 3, np.linspace(0, 1, h))
    spoke = np.abs((x % 1) - 0.5) * 2
    high = line(y, 0.06, 0.05, 0.02) * 3
    window = step(0.14, 0.18, y) * (1 - step(0.42, 0.46, y)) * (1 - step(0.55, 0.68, spoke))
    high -= window * 4
    high += line(y, 0.52, 0.02, 0.02) * 2
    lug = np.abs(((x * 8 + (y > 0.86) * 0.5) % 1) - 0.5) * 2
    high -= step(0.72, 0.76, y) * step(0.80, 0.9, lug) * 2.5
    color = mix(rgb(40, 40, 42), rgb(60, 58, 56), cloud(w, h, 20, 33))
    dirt = step(0.4, 0.75, cloud(w, h, 12, 34) + (y - 0.6) * 0.35)
    color = mix(color, rgb(112, 99, 80), dirt * 0.6) * (1 - 0.45 * window)[..., None]
    color = mix(color, rgb(120, 78, 48), line(y, 0.0, 0.05, 0.02) * 0.5)
    return relief(color, high, 0.8, 0.5, 3)


def cart_wheel(r, wide, sides=16):
    """Standing on the ground plane of its own axle: axle along x, outside at +x."""
    p = [(0.0, 0.62), (0.16, 0.62), (0.20, 0.34), (0.66, 0.30), (0.74, 0.48), (0.93, 0.5), (1.0, 0.36), (1.0, -0.36), (0.93, -0.5), (0.3, -0.42)]
    vs = [0, 0.11, 0.15, 0.46, 0.54, 0.70, 0.76, 1.0, 0.9, 0.5]
    a = revolve([(q * r, t * wide) for q, t in p][::-1], sides, "hub", repeat=2, vs=vs[::-1], crease=50)
    return a.put(turn=spin(z=-90))


@stage
def lone_wheel():
    return [cart_wheel(0.40, 0.14).put((0, 5, 6))]


def fold(p):
    """The other half of a cart is the mirror of the first."""
    p.uv[:, 0] = 1 - np.abs(1 - 2 * p.uv[:, 0])
    return p


def bin_body(color, plain=False):
    """The body with ribs, the bar in front, handle, axle and wheels. `plain` leaves out what a tipped one hides."""
    ripple = lambda P: P + np.stack([-0.05 * np.sign(P[..., 0]) * np.exp(-((P[..., 1] - 0.95) / 0.35) ** 2 - ((P[..., 2] + 0.25) / 0.4) ** 2) * (P[..., 0] < 0), 0 * P[..., 0], 0.035 * np.exp(-((P[..., 1] - 1.2) / 0.4) ** 2 - ((P[..., 0] - 0.4) / 0.4) ** 2) * (P[..., 2] < -0.5)], -1)
    parts = [fold(loft(BIN, color + "bin", 4, 1 if plain else 2, v=BIN_V, bend=ripple, crease=42))]
    base = loop(*BIN[0][1:3], BIN[0][4], 4, 2)
    n = len(base) - 1
    ring = np.stack([base[:, 0], np.full(n + 1, BIN[0][0]), base[:, 1] + BIN[0][3]], 1)[:-1]
    parts.append(fan(ring, (0, BIN[0][0], BIN[0][3]), np.tile([0.5, 0.3], (n, 1)), (0.5, 0.3), "black", flip=True))
    # Ribs down the sides and front.
    def rib(face, t, y0, y1, wide=0.05, tall=0.04):
        def at(y, off, out):
            hw, hd, zc = (np.interp(y, [r[0] for r in BIN], [r[c] for r in BIN]) for c in (1, 2, 3))
            if face == "z": return np.array([t * hw + off, y, zc - hd - out])
            return np.array([face * (hw + out), y, zc + t * hd + off])
        rows = []
        for y, o, s in ((y0 - 0.03, -0.01, 0.6), (y0, tall, 1), ((y0 + y1) / 2, tall, 1), (y1, tall, 1), (y1 + 0.03, -0.01, 0.6)):
            rows.append([at(y, -wide * s, -0.012), at(y, -wide * 0.55 * s, o), at(y, wide * 0.55 * s, o), at(y, wide * s, -0.012)])
        P = np.array(rows)
        mid = np.array([0.79 if face == "z" else 0.5 - t * 0.2])
        uv = np.stack([mid + (np.arange(4) - 1.5)[None, :] * 0.008 + np.zeros((5, 1)), np.interp(P[..., 1], [r[0] for r in BIN], BIN_V)], -1)
        return patch(P, uv, color + "bin", 30, flip=face in (1, "z"))
    for s in (-1,) if plain else (-1, 1):
        parts += [rib(s, -0.52, 0.5, 2.24), rib(s, 0.50, 0.95, 2.24)]
    parts += [rib("z", t, 0.45, 1.84) for t in (-0.55, 0.55)]
    # The lift bar across the pocket.
    z = -1.05
    parts.append(tube([(-0.66, 2.13, z + 0.02), (-0.60, 2.13, z - 0.05), (0.60, 2.13, z - 0.05), (0.66, 2.13, z + 0.02)], 0.042, 8, color, crease=70, caps=False))
    # The handle: a bar out behind the rim, held by arms.
    parts.append(tube([(-0.80, 3.0, 1.10), (-0.80, 3.05, 1.36), (-0.72, 3.06, 1.42), (0.72, 3.06, 1.42), (0.80, 3.05, 1.36), (0.80, 3.0, 1.10)], 0.058, 8, color, crease=70, caps=False))
    for x in (-0.80, 0, 0.80):
        parts.append(rbox((0.10, 0.20, 0.30), color, 0 if plain else 0.02).put((x, 2.95, 1.25), spin(x=-14)))
    # Axle and wheels, with the arches the axle runs through.
    parts.append(tube([(-0.93, 0.40, 0.70), (0.93, 0.40, 0.70)], 0.035, 6, "black"))
    for s in (-1, 1):
        w = cart_wheel(0.40, 0.17, 12 if plain else 16)
        parts.append(w.put((s * 0.90, 0.40, 0.70), scale=(s, 1, 1)))
        parts.append(rbox((0.10, 0.34, 0.30), color, 0).put((s * 0.62, 0.42, 0.66)))
    return parts


# The lid: height above the rim, half width, half depth, corner, and how far out on the picture.
LID = [(-0.17, 1.125, 1.215, 0.33, 1.0), (0.0, 1.135, 1.225, 0.33, 0.90), (0.05, 1.10, 1.19, 0.31, 0.85), (0.115, 0.98, 1.05, 0.26, 0.77), (0.19, 0.84, 0.90, 0.22, 0.70), (0.165, 0.78, 0.84, 0.2, 0.655), (0.225, 0.40, 0.44, 0.1, 0.34)]


def bin_lid(color, plain=False):
    """Hinge line at the middle of its own axes: y up, the lid reaching towards -z."""
    base = 0.17
    P, U = [], []
    for y, w, d, c, out in LID:
        l = loop(w, d, c, 5, 1)
        n = l / [w, d]
        P.append(np.stack([l[:, 0], np.full(len(l), y), l[:, 1]], 1))
        U.append(0.5 + 0.5 * n * out)
    P, U = np.array(P), np.array(U)
    lid = patch(P, U, color + "lid", 42)
    n = P.shape[1] - 1
    top = fan(P[-1][:-1], (0, 0.24, 0), U[-1][:-1], (0.5, 0.5), color + "lid", 30)
    # Its underside, seen when it is open.
    under = fan(P[0][:-1], (0, 0.02, 0), np.tile([0.4, 0.5], (n, 1)), (0.6, 0.5), "black", 30, flip=True)
    parts = [lid, top] if plain else [lid, top, under]
    soft = lambda b: 0 if plain else b
    # The grip in front, and two hinges that hook round the handle.
    parts.append(rbox((0.62, 0.05, 0.10), color, soft(0.02)).put((0, -0.15, -1.25)))
    for x in (-0.42, 0.42):
        parts.append(rbox((0.26, 0.10, 0.30), color, soft(0.03)).put((x, -0.04, 1.32), spin(x=20)))
    return [p.put((0, 0, -1.42)) for p in parts]


def cart(color):
    return bin_body(color) + [p.put((0, 3.16, 1.42), spin(x=-0.6, z=0.5)) for p in bin_lid(color)]


@prop("Trash")
def trash(): return cart("green")


@prop("Recycling")
def recycling(): return cart("blue")


def crushed(profile, sides, skin, seed, much=0.12, **more):
    """A can, cup or bottle somebody has stood on."""
    p = revolve(profile, sides, skin, crease=50, **more)
    rng = np.random.default_rng(seed)
    a, b = rng.normal(0, 1, 3), rng.normal(0, 1, 3)
    size = np.ptp(p.v, axis=0).max()
    p.v = p.v + a * (np.sin(p.v @ b / size * 9)[:, None]) * much * size * 0.25
    p.v[:, 0] *= 1 - much
    return p


def wad(size, seed):
    """Paper screwed up into a ball."""
    rng = np.random.default_rng(seed)
    p = revolve([(0.0, -1), (0.62, -0.75), (1, -0.1), (0.8, 0.55), (0.0, 1)], 5, "paper", crease=10)
    _, same = np.unique(np.round(p.v, 4), axis=0, return_inverse=True)
    push = 1 + rng.normal(0, 0.17, same.max() + 1)
    p.v = p.v * push[same.reshape(-1)][:, None] * size * [1, 0.8, 0.9]
    return p


@skin(0, "paper", 96, 64)
def paper(w, h):
    c = rgb(222, 218, 208) * (0.86 + 0.2 * cloud(w, h, 14, 61))[..., None]
    c = mix(c, rgb(150, 118, 78), step(0.6, 0.8, cloud(w, h, 18, 62)) * 0.6)
    return relief(c, np.abs(cloud(w, h, 12, 63, 2) - 0.5) * 9, 0.6, 0.3)


@skin(0, "can", 96, 64)
def can(w, h):
    x, y = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
    metal = rgb(176, 178, 180) * (0.75 + 0.5 * cloud(w, 1, 8, 64, 2))[..., None]
    c = mix(metal, rgb(38, 112, 92), step(0.16, 0.18, y) * (1 - step(0.82, 0.84, y)))
    c = mix(c, rgb(214, 208, 190), line(y, 0.5, 0.07, 0.01))
    return relief(c, np.abs(cloud(w, h, 16, 65, 2) - 0.5) * 26, 0.9, 0.5)


for _n, _c in (("white", rgb(212, 212, 206)), ("clear", rgb(120, 142, 146)), ("tan", rgb(172, 138, 98))):
    skin(0, _n, 64, 24, ramp=True, base=_c, seed=71)(plastic)


def rest(p, y=0.0):
    """Sets a part down with its lowest corner at a height."""
    p.v[:, 1] += y - p.v[:, 1].min()
    return p


@prop("TippedTrash")
def tipped():
    shell = bin_body("green", True)
    # The inside, open to the street.
    inner = [(r[0], r[1] - 0.05, r[2] - 0.05, r[3], r[4]) for r in (BIN[0], BIN[2], BIN[3], BIN[6], BIN[8])]
    inside = loft(inner, "green", 3, 0, crease=42)
    inside.f = inside.f[:, ::-1]
    base = loop(*inner[0][1:3], inner[0][4], 3, 0)[:-1]
    floor = fan(np.stack([base[:, 0], np.full(len(base), 0.12), base[:, 1] - 0.13], 1), (0, 0.12, -0.13), np.tile([0.2, 0.5], (len(base), 1)), (0.8, 0.5), "green")
    a, b = loop(*BIN[8][1:3], BIN[8][4], 4, 2), loop(BIN[8][1] - 0.05, BIN[8][2] - 0.05, BIN[8][4], 4, 2)
    rim = patch(np.stack([np.stack([l[:, 0], np.full(len(l), 3.06), l[:, 1]], 1) for l in (a, b)]), np.stack(np.meshgrid(np.linspace(0, 1, len(a)), [0.5, 0.5]), -1), "green")
    turn = spin(y=-38) @ spin(z=-92.2)
    out = [p.put(turn=turn) for p in shell + [inside, floor, rim]]
    low = min(p.v[:, 1].min() for p in out)
    middle = np.array([-1.40, -low, -0.86])
    out = [p.put(middle) for p in out]
    mouth = middle + turn @ [0, 3.06, 0]
    ahead = np.array([np.cos(np.radians(38)), 0, np.sin(np.radians(38))])
    left = np.array([-ahead[2], 0, ahead[0]])
    spot = lambda f, l, y: mouth * [1, 0, 1] + ahead * f + left * l + [0, y, 0]
    # One hinge has let go, so the lid lies on the ground by the mouth.
    g = ahead * 0.8 + left * 0.62
    out += [p.put(spot(-0.06, 0.95, 0.51), spin(y=np.degrees(np.arctan2(-g[0], -g[2]))) @ spin(x=-6.5, z=3)) for p in bin_lid("green", True)]
    out.append(rest(bag(2, 330).put(spot(0.10, -0.42, 0), spin(y=-40) @ spin(x=62), 0.74)))
    out.append(rest(bag(1, 110).put(spot(-1.30, -0.16, 0), spin(y=-40) @ spin(x=75), 0.64), 0.09))
    # Litter: a jug, a bottle, cans, a cup, a flat food box and paper, all blank.
    jug = loft([(0.0, 0.20, 0.20, 0, 0.10), (0.03, 0.235, 0.235, 0, 0.12), (0.42, 0.235, 0.235, 0, 0.12), (0.62, 0.10, 0.10, 0, 0.08), (0.74, 0.075, 0.075, 0, 0.07), (0.741, 0.0, 0.0, 0, 0)], "white", 2, 0, crease=60)
    out.append(jug.put(spot(0.92, 0.52, 0.62), spin(y=20) @ spin(x=88)))
    out.append(tube([(0, 0.40, 0.26), (0, 0.50, 0.24), (0, 0.62, 0.12)], 0.035, 5, "white").put(spot(0.92, 0.52, 0.62), spin(y=20) @ spin(x=88)))
    bottle = crushed([(0, 0), (0.10, 0.01), (0.11, 0.05), (0.098, 0.2), (0.11, 0.36), (0.10, 0.48), (0.045, 0.60), (0.045, 0.66), (0, 0.66)], 7, "clear", 3, 0.10)
    out.append(bottle.put(spot(1.18, -1.05, 0.09), spin(y=75) @ spin(x=90)))
    tin = [(0, 0), (0.075, 0.005), (0.10, 0.03), (0.10, 0.34), (0.08, 0.37), (0, 0.365)]
    out.append(crushed(tin, 8, "can", 5, 0.25, v=(1, 0)).put(spot(1.36, 0.02, 0.085), spin(y=-60) @ spin(x=92)))
    out.append(crushed(tin, 8, "can", 8, 0.34, v=(1, 0)).put(spot(0.80, -1.10, 0.20), spin(y=10) @ spin(x=90)))
    cup = crushed([(0, 0), (0.105, 0.0), (0.15, 0.46), (0.165, 0.47), (0.165, 0.50), (0.15, 0.515), (0, 0.515)], 9, "paper", 9, 0.12, v=(1, 0))
    out.append(cup.put(spot(1.30, -0.36, 0.14), spin(y=140) @ spin(x=84)))
    out.append(rbox((1.0, 0.12, 1.0), "tan", 0).put(spot(0.72, -1.22, 0.06), spin(1, 30, 1.5)))
    out.append(rbox((1.0, 0.03, 1.0), "tan", 0).put(spot(0.36, -1.46, 0.42), spin(1, 30, 1.5) @ spin(x=48)))
    for n, (f, l, s) in enumerate(((1.62, 0.22, 0.13), (1.10, 0.05, 0.10), (1.55, -0.75, 0.12))):
        out.append(wad(s, 20 + n).put(spot(f, l, s * 0.7), spin(n * 40, n * 70, 0)))
    for p in out[-13:]: rest(p, max(p.v[:, 1].min(), 0))
    return [p.put((0, 0, -0.7)) for p in out]


# ---------------------------------------------------------------- cones, drums, barricades
ORANGE, WHITE, AMBER = rgb(222, 88, 28), rgb(226, 226, 220), (255, 170, 44)
CONE = [(0.415, 0.085), (0.37, 0.14), (0.272, 0.92), (0.284, 0.925), (0.243, 1.24), (0.229, 1.245), (0.206, 1.40), (0.218, 1.405), (0.156, 1.86), (0.142, 1.865), (0.107, 2.06), (0.118, 2.075), (0.112, 2.13), (0.085, 2.13), (0.075, 1.95)]
CONE_V = 1 - lengths(CONE)

for _n, _c in (("orange", ORANGE), ("whiteB", WHITE), ("steel", rgb(150, 152, 152)), ("blackB", rgb(48, 47, 47)), ("wood", rgb(168, 128, 84)), ("yellow", rgb(198, 150, 40))):
    skin(1, _n, 96, 24, ramp=True, base=_c, seed=90)(plastic)


def sheeting(w, h, seed):
    """Reflective film: a faint honeycomb, scratched and dusty. Multiplies a color."""
    x, y = np.meshgrid(np.arange(w), np.arange(h))
    hexes = np.minimum(np.abs(np.sin(x * PI / 7)), np.abs(np.sin((x * 0.5 + y * 0.87) * PI / 7)))
    return (0.93 + 0.10 * step(0.05, 0.35, hexes)) * (0.88 + 0.16 * cloud(w, h, 40, seed))


def wear(color, w, h, seed, tar=0.5, pale=0.5, dirt=0.4):
    """Black rubs, pale scratches and dust over anything bright."""
    color = mix(color, rgb(40, 38, 36), strokes(w, h, int(w * h / 1100), 26, seed, 2, 0, 0.5) * step(0.5, 0.75, cloud(w, h, 40, seed + 1)) * tar)
    color = mix(color, np.clip(np.asarray(color) * 0.5 + 0.48, 0, 1), strokes(w, h, int(w * h / 700), 20, seed + 2) * pale * 0.6)
    return mix(color, rgb(110, 98, 80), step(0.45, 0.85, cloud(w, h, 34, seed + 3)) * dirt)


@skin(1, "cone", 300, 250)
def cone_skin(w, h):
    s, v = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
    y = np.interp(v, CONE_V[::-1], [c[1] for c in CONE][::-1])
    color = ORANGE * (0.9 + 0.2 * cloud(w, h, 60, 91))[..., None]
    color = mix(color, rgb(240, 140, 92), step(0.45, 0.9, cloud(w, h, 80, 92)) * 0.35)
    band = np.maximum(step(0.918, 0.928, y) * (1 - step(1.238, 1.246, y)), step(1.398, 1.408, y) * (1 - step(1.858, 1.866, y)))
    color = mix(color, rgb(232, 233, 230) * sheeting(w, h, 93)[..., None], band)
    color = wear(color, w, h, 94, 0.75, 0.6, 0.3)
    color = mix(color, rgb(86, 76, 62), step(0.36, 0.95, cloud(w, h, 16, 95) * 0.7 + cloud(w, h, 4, 88, 2) * 0.3 + (0.4 - y) * 0.6) * 0.75)
    color = mix(color, rgb(20, 18, 18), step(0.985, 1.0, 1 - v) * 0.0 + (v < 0.045) * 0.85)
    high = band * 1.0 - strokes(w, h, 8, 60, 96, 3) * 0.9
    return relief(color, gaussian_filter(high, 0.6), 0.8, 0.4)


@skin(1, "conebase", 150, 150)
def cone_base(w, h):
    x, y = np.meshgrid(np.linspace(-1, 1, w), np.linspace(-1, 1, h))
    color = mix(rgb(46, 45, 45), rgb(72, 68, 63), cloud(w, h, 26, 97))
    color = mix(color, rgb(122, 108, 88), step(0.4, 0.8, cloud(w, h, 18, 98)) * 0.55)
    color = mix(color, ORANGE * 0.75, line(np.hypot(x, y), 0.70, 0.05, 0.02) * 0.8)
    color = mix(color, rgb(128, 122, 114), strokes(w, h, 60, 22, 99) * 0.5)
    return relief(color, -line(np.maximum(np.abs(x), np.abs(y)), 0.88, 0.01, 0.02) * 2, 0.8, 0.5)


def flat_loft(rows, skin, k=4, more=0, crease=40, uv=1.0):
    """Like loft, but the picture is laid on from above, with the edges folded out."""
    P, U, reach = [], [], max(max(r[1], r[2]) for r in rows)
    out, grow = [], 0.0
    for n, r in enumerate(rows):
        if n: grow += abs(rows[n - 1][0] - r[0])
        out.append(grow)
    total = reach + out[-1]
    for r, g in zip(rows, out):
        l = loop(r[1], r[2], r[4], k, more)
        m = l + np.sign(l) * 0 + l / np.maximum(np.linalg.norm(l, axis=1, keepdims=True), 1e-9) * (out[-1] - g)
        P.append(np.stack([l[:, 0], np.full(len(l), r[0]), l[:, 1] + r[3]], 1))
        U.append(0.5 + 0.5 * m / total * uv)
    P, U = np.array(P), np.array(U)
    n = P.shape[1] - 1
    top = fan(P[-1][:-1], (0, P[-1][0, 1], rows[-1][3]), U[-1][:-1], (0.5, 0.5), skin, crease)
    return [patch(P, U, skin, crease), top]


def cone():
    body = revolve(CONE, 20, "cone", vs=CONE_V, crease=50)
    base = flat_loft([(0.0, 0.525, 0.525, 0, 0.10), (0.055, 0.535, 0.535, 0, 0.10), (0.085, 0.50, 0.50, 0, 0.09), (0.09, 0.44, 0.44, 0, 0.09)], "conebase", 3)
    foot = loop(0.525, 0.525, 0.10, 3, 0)[:-1]
    under = fan(np.stack([foot[:, 0], 0 * foot[:, 0], foot[:, 1]], 1), (0, 0.03, 0), np.tile([0.3, 0.5], (len(foot), 1)), (0.7, 0.5), "blackB", flip=True)
    return [body, *base, under]


@prop("Cones")
def cones():
    out = [p.put((-1.18, 0, -0.10), spin(y=12)) for p in cone()]
    out += [p.put((0.06, 0, 0.22), spin(y=-24) @ spin(z=-1.5)) for p in cone()]
    # Knocked over: it lies on its side with the edge of its base on the ground.
    tilt = np.degrees(np.arctan2(0.535 - 0.11, 2.1))
    fallen = [p.put((0, 0, 0), spin(y=28) @ spin(z=-90 - tilt) @ spin(y=8)) for p in cone()]
    low = min(p.v[:, 1].min() for p in fallen)
    out += [p.put((0.92, -low, -0.30)) for p in fallen]
    return [p.put((-0.35, 0, 0)) for p in out]


def lamp(top=False):
    """A barricade light: battery box, black rim and a round amber lens both ways. Lens middle at 0."""
    parts = [revolve([(0.262, -0.115), (0.292, -0.10), (0.292, 0.10), (0.262, 0.115), (0.235, 0.07)], 16, "blackB", u=(0, 1), crease=30).put(turn=spin(x=90)),
             revolve([(0.235, -0.07), (0.262, -0.115)], 16, "blackB", crease=30).put(turn=spin(x=90)),
             rbox((0.34, 0.30, 0.22), "yellow", 0.03).put((0, -0.40, 0)), rbox((0.18, 0.10, 0.14), "blackB", 0).put((0, -0.27, 0))]
    glass = []
    for s in (-1, 1):
        dome = revolve([(0.236, 0.075), (0.19, 0.115), (0.09, 0.135), (0.0, 0.14)], 14, None, crease=60)
        glass.append(neon(dome.put(turn=spin(x=90 * s)), AMBER))
        parts.append(rbox((0.46, 0.022, 0.03), "blackB", 0).put((0, 0, 0.135 * s)))
        parts.append(rbox((0.022, 0.46, 0.03), "blackB", 0).put((0, 0, 0.135 * s)))
    return parts + glass


DRUM = [(0.80, 0.06), (0.86, 0.10), (0.86, 0.40), (0.815, 0.44), (0.81, 0.90), (0.845, 0.93), (0.845, 0.97), (0.79, 1.00), (0.785, 1.44), (0.82, 1.47), (0.82, 1.51), (0.765, 1.54), (0.76, 1.98), (0.795, 2.01), (0.795, 2.05), (0.74, 2.08), (0.735, 2.52), (0.76, 2.55), (0.75, 2.62), (0.68, 2.69), (0.60, 2.69), (0.57, 2.63)]
DRUM_V = 1 - lengths(DRUM)


@skin(0, "drum", 470, 246)
def drum_skin(w, h):
    s, v = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
    y = np.interp(v, DRUM_V[::-1], [c[1] for c in DRUM][::-1])
    color = ORANGE * (0.92 + 0.16 * cloud(w, h, 60, 111))[..., None]
    for k, (a, b) in enumerate(((0.445, 0.895), (1.005, 1.435), (1.545, 1.975), (2.085, 2.515))):
        on = step(a, a + 0.012, y) * (1 - step(b - 0.012, b, y))
        film = (rgb(232, 233, 230) if k % 2 == 0 else rgb(240, 104, 36)) * sheeting(w, h, 112 + k)[..., None]
        color = mix(color, film, on)
        color = mix(color, color * 0.5, on * line(s, 0.31 + 0.2 * k, 0.001, 0.002))  # where the film overlaps
    color = wear(color, w, h, 116, 0.9, 0.7, 0.25)
    dent = np.exp(-((s - 0.18) / 0.05) ** 2 - ((y - 1.7) / 0.3) ** 2) + 0.8 * np.exp(-((s - 0.62) / 0.06) ** 2 - ((y - 0.9) / 0.25) ** 2)
    color = mix(color, rgb(94, 82, 66), step(0.36, 0.95, cloud(w, h, 18, 118) * 0.7 + cloud(w, h, 4, 87, 2) * 0.3 + (0.6 - y) * 0.6) * 0.75)
    color = mix(color, rgb(58, 50, 42), np.maximum.reduce([line(y, a, 0.008, 0.02) for a in (0.44, 0.92, 1.0, 1.46, 1.54, 2.0, 2.08, 2.54)]) * 0.35)
    return relief(color, -dent * 7 - strokes(w, h, 9, 60, 119, 3) * 0.9, 0.8, 0.4, 4)


@skin(0, "drumtop", 120, 120)
def drum_top(w, h):
    x, y = np.meshgrid(np.linspace(-1, 1, w), np.linspace(-1, 1, h))
    r = np.hypot(x, y)
    color = ORANGE * (0.85 + 0.2 * cloud(w, h, 30, 121))[..., None]
    color = mix(color, rgb(92, 80, 62), step(0.35, 0.8, cloud(w, h, 14, 122) + step(0.5, 1, r) * 0.2) * 0.7)
    return relief(color, line(r, 0.55, 0.03, 0.03) * 2, 0.8, 0.5)


@prop("Drum")
def drum():
    def bash(p):
        d = np.exp(-((np.arctan2(p.v[:, 2], p.v[:, 0]) - 1.13) / 0.4) ** 2 - ((p.v[:, 1] - 1.7) / 0.4) ** 2)
        p.v = p.v * (1 - 0.07 * d[:, None] * [1, 0, 1])
        return p
    out = [bash(revolve(DRUM, 26, "drum", vs=DRUM_V, crease=35))]
    a = np.arange(26) / 26 * 2 * PI
    ring = np.stack([np.cos(a) * 0.57, np.full(26, 2.63), np.sin(a) * 0.57], 1)
    out.append(fan(ring, (0, 2.62, 0), np.stack([0.5 + 0.5 * np.cos(a), 0.5 + 0.5 * np.sin(a)], 1), (0.5, 0.5), "drumtop"))
    # The ring of old tire that keeps it from blowing over.
    out.append(revolve([(1.06, 0.0), (1.12, 0.04), (1.13, 0.15), (1.07, 0.21), (0.90, 0.225), (0.84, 0.18)], 26, "sidewall", v=(1, 0.3), repeat=2, crease=60))
    # Moulded grip on top, and the light bolted to it.
    for s in (-1, 1): out.append(rbox((0.10, 0.17, 0.30), "tan", 0.03).put((s * 0.30, 2.70, 0)))
    out[-1].skin = out[-2].skin = "tangerine"
    out += [p.put((0, 3.19, 0), spin(y=8), skin={"blackB": "black", "yellow": "ochre"}.get(p.skin)) for p in lamp()]
    return out


skin(0, "tangerine", 64, 20, ramp=True, base=ORANGE, seed=123)(plastic)
skin(0, "ochre", 64, 20, ramp=True, base=rgb(198, 150, 40), seed=124)(plastic)


def paint_rail(w, h, seed):
    x, y = np.meshgrid(np.arange(w) / w * 5.8, np.arange(h) / h * 0.62)
    wide = 0.457  # six inches, slanting at 45 degrees
    d = ((x + y) / (wide * 2 ** 0.5)) % 2
    orange = step(0, 0.02, d) * (1 - step(1, 1.02, d))
    color = mix(rgb(232, 233, 230), rgb(236, 96, 30), orange) * sheeting(w, h, seed)[..., None]
    edge = np.minimum(y, 0.62 - y)
    color = mix(color, rgb(206, 204, 196), 1 - step(0.028, 0.036, edge))
    color = wear(color, w, h, seed + 1, 1.0, 0.7, 0.35)
    # Bolts through to the legs, with a little rust run below each.
    high = np.zeros((h, w))
    for bx in (0.45, 5.35):
        for by in (0.16, 0.46):
            r = np.hypot(x - bx, y - by)
            color = mix(color, rgb(122, 78, 48), np.clip(line(x, bx, 0.012, 0.03) * step(by, by + 0.02, y) * (1 - step(by + 0.05, by + 0.16, y)), 0, 1) * 0.55)
            color = mix(color, rgb(150, 148, 142), 1 - step(0.030, 0.038, r))
            high += (1 - step(0.028, 0.040, r)) * 2.5
    high -= strokes(w, h, 7, 70, seed + 6, 3, 0, 0.3) * 0.9
    return relief(color, high, 0.8, 0.4)


for _k in (1, 2): skin(1, "rail%d" % _k, 512, 60, seed=130 + _k * 10)(paint_rail)


@skin(1, "sandbag", 170, 130)
def sandbag_skin(w, h):
    x, y = np.meshgrid(np.arange(w), np.arange(h))
    weave = np.sin(x * PI / 2.0) * np.sin(y * PI / 2.0)
    color = rgb(176, 158, 120) * (0.86 + 0.2 * cloud(w, h, 30, 151))[..., None] * (1 + 0.07 * weave)[..., None]
    color = mix(color, rgb(98, 84, 62), step(0.45, 0.8, cloud(w, h, 24, 152)) * 0.6)
    folds = np.abs(cloud(w, h, 26, 153, 2, 1.6) - 0.5) * 30
    seam = line(x, w * 0.5, 1.2, 1.5)
    color = mix(color, rgb(120, 102, 72), seam * 0.6)
    return relief(color, folds + seam * 1.5 + weave * 0.3, 0.9, 0.5, 4)


def sandbag(seed):
    """Forty pounds of sand slumped over the foot of a barricade; long way along z."""
    rng = np.random.default_rng(seed)
    rows, cols = 9, 13
    t = np.linspace(0, 1, rows)
    P = np.zeros((rows, cols, 3))
    for i, k in enumerate(t):
        fat = np.interp(k, [0, 0.05, 0.16, 0.5, 0.80, 0.88, 0.92, 1], [0.05, 0.6, 0.95, 1, 0.80, 0.22, 0.26, 0.55])
        z = (k - 0.5) * 1.55
        for j in range(cols):
            a = (j % (cols - 1)) / (cols - 1) * 2 * PI
            x, y = np.sign(np.cos(a)) * abs(np.cos(a)) ** 0.8 * 0.42 * fat, np.sign(np.sin(a)) * abs(np.sin(a)) ** 0.8 * 0.19 * fat
            P[i, j] = (x, 0.20 + y + 0.10 * np.exp(-(z / 0.28) ** 2) - 0.02, z)
    P[:, :-1] += rng.normal(0, 0.014, (rows, cols - 1, 3))
    P[:, -1] = P[:, 0]
    P[..., 1] = np.maximum(P[..., 1], 0.005)
    U = np.stack(np.meshgrid(np.linspace(0, 1, cols), t), -1)
    return patch(P, U, "sandbag", 80, flip=True)


@prop("Barrier")
def barrier():
    out = []
    lean = np.degrees(np.arctan2(0.50, 1.9))
    for n, side in enumerate((-1, 1)):
        one = []
        for z in (-1, 1):
            leg = lambda y: 0.09 + 0.50 * (1 - y / 1.9)
            for x in (-2.48, 2.48):
                one.append(rbox((0.15, 1.98, 0.045), "steel", 0.0).put((x, 0.97, z * (leg(0.97) - 0.03)), spin(x=-z * lean)))
            for y, k in ((1.58, 1 if n == 0 else 2), (0.80, 2 if n == 0 else 1)):
                board = rbox((5.8, 0.60, 0.075), "rail%d" % k, 0.016, {"+z": (0, 0, 1, 1), "-z": (1, 0, 0, 1), "+y": (0, 0, 1, 0.03), "-y": (0, 0.97, 1, 1), "+x": (0.99, 0, 1, 1), "-x": (0, 0, 0.01, 1)}, second=("-z",))
                one.append(board.put((0, y, z * (leg(y) + 0.045)), spin(x=-z * lean) @ (spin(y=180) if z < 0 else np.eye(3))))
        for x in (-2.48, 2.48):
            one.append(rbox((0.05, 0.10, 0.98), "steel", 0).put((x + 0.08, 0.24, 0)))
            one.append(rbox((0.24, 0.06, 0.24), "steel", 0).put((x, 1.93, 0)))
        one += [p.put((side * 2.15, 2.105, 0)) for p in lamp()]
        one.append(sandbag(2 + n).put((-side * 2.40, 0.10, 0.04), spin(y=6 - 14 * n)))
        one.append(sandbag(5 + n).put((side * 2.42, 0.10, -0.06), spin(y=184 + 10 * n)))
        out += [p.put((side * 3.03, 0, side * 0.07), spin(y=side * 1.2)) for p in one]
    return out


# ---------------------------------------------------------------- posts at the side of the path
POST = [(0.17, 0.10), (0.165, 0.16), (0.145, 0.30), (0.145, 2.30), (0.153, 2.31), (0.153, 2.72), (0.145, 2.73), (0.145, 3.74), (0.153, 3.75), (0.153, 4.16), (0.145, 4.17), (0.145, 4.76), (0.115, 4.86), (0.07, 4.90)]
POST_V = 1 - lengths(POST)


@skin(1, "post", 96, 400)
def post_skin(w, h):
    s, v = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
    y = np.interp(v, POST_V[::-1], [c[1] for c in POST][::-1])
    color = ORANGE * (0.92 + 0.16 * cloud(w, h, 60, 161))[..., None]
    for a, b in ((2.305, 2.725), (3.745, 4.165)):
        color = mix(color, rgb(234, 235, 232) * sheeting(w, h, 162)[..., None], step(a, a + 0.01, y) * (1 - step(b - 0.01, b, y)))
    color = wear(color, w, h, 163, 0.9, 0.6, 0.3)
    color = mix(color, rgb(92, 80, 64), step(0.36, 0.95, cloud(w, h, 16, 165) * 0.7 + cloud(w, h, 4, 86, 2) * 0.3 + (0.75 - y) * 0.4) * 0.75)
    return relief(color, -strokes(w, h, 6, 40, 166, 3) * 0.9, 0.7, 0.4)


def handle_loop(y, r, up, skin, thick):
    a = np.linspace(-0.35, PI + 0.35, 11)
    return tube(np.stack([np.cos(a) * r, y + np.sin(a) * up, 0 * a], 1), thick, 6, skin, crease=70, caps=False)


@prop("TapePosts")
def tape_posts():
    one = [revolve(POST, 14, "post", vs=POST_V, crease=50), handle_loop(4.93, 0.075, 0.13, "orange", 0.032)]
    base = [(0.0, 0.62, 0.62, 0, 0.34), (0.07, 0.62, 0.62, 0, 0.34), (0.10, 0.58, 0.58, 0, 0.32), (0.115, 0.22, 0.22, 0, 0.2)]
    one += flat_loft(base, "conebase", 2)
    out = [p.put((-6, 0, 0), spin(y=10) @ spin(z=0.8)) for p in one]
    return out + [p.put((6, 0, 0), spin(y=100) @ spin(x=1.2)) for p in one]


def paint_cabinet(w, h, door):
    x, y = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
    base = rgb(196, 156, 48)
    color = base * (0.9 + 0.18 * cloud(w, h, 70, 171 + door))[..., None]
    high = np.zeros((h, w))
    edge = lambda a, b, c, d, q=0.008: np.minimum(np.minimum(x - a, b - x), np.minimum(y - c, d - y) * h / w)
    if door:
        gap = np.abs(edge(0.08, 0.92, 0.05, 0.95))
        high -= (1 - step(0.004, 0.012, gap)) * 4
        color = mix(color, rgb(30, 26, 18), (1 - step(0.002, 0.012, gap)) * 0.75)
        for k in range(7):  # louvres
            at = 0.13 + k * 0.022
            in_ = step(0.22, 0.24, x) * (1 - step(0.76, 0.78, x))
            color = mix(color, rgb(18, 16, 12), line(y, at, 0.003, 0.003) * in_ * 0.9)
            high += line(y, at - 0.006, 0.004, 0.004) * in_ * 3
        lock = np.hypot(x - 0.83, (y - 0.50) * h / w)
        high += (1 - step(0.040, 0.05, lock)) * 3
        color = mix(color, rgb(168, 168, 164), 1 - step(0.038, 0.046, lock))
        color = mix(color, rgb(24, 24, 24), line(x, 0.83, 0.004, 0.004) * line((y - 0.50) * h / w, 0, 0.018, 0.004))
        for at in (0.16, 0.84):  # hinges
            on = (1 - step(0.0, 0.01, np.abs(x - 0.075) - 0.022)) * (1 - step(0.0, 0.004, np.abs(y - at) - 0.032))
            high += on * 3
            color = mix(color, base * 0.8, on * 0.5)
    else:
        high += (1 - step(0.0, 0.01, -edge(0.12, 0.88, 0.07, 0.93))) * -1.5
    color = mix(color, base * 0.5 + 0.45, strokes(w, h, 90, 24, 173 + door) * 0.5)
    # Paint scraped to rusty steel low down where bumpers reach.
    bare = step(0.74, 0.82, cloud(w, h, 18, 175 + door) + line(y, 0.72, 0.10, 0.12) * 0.14)
    rim = step(0.68, 0.75, cloud(w, h, 18, 175 + door) + line(y, 0.72, 0.10, 0.12) * 0.14)
    color = mix(color, rgb(126, 72, 38), rim * 0.8)
    color = mix(color, rgb(94, 82, 74), bare * 0.8)
    high -= rim * 1.2
    streak = gaussian_filter(np.random.default_rng(178).random((1, w)), (0, 1.5)).repeat(h, 0)
    color = mix(color, rgb(84, 62, 34), step(0.55, 0.8, streak + 0.12 * y) * 0.45)
    color = mix(color, rgb(88, 78, 62), step(0.45, 0.8, cloud(w, h, 18, 179) + (y - 0.92) * 2.2) * 0.8)
    return relief(color, high, 0.9, 0.5)


skin(1, "door", 136, 330, door=1)(paint_cabinet)
skin(1, "panel", 136, 330, door=0)(paint_cabinet)


@skin(1, "arm", 500, 40)
def arm_skin(w, h):
    """A third of the arm: red and white in turn, a foot or so each."""
    x, y = np.meshgrid(np.arange(w) / w * 4, np.linspace(0, 1, h))
    d = x % 2
    color = mix(rgb(232, 232, 228), rgb(186, 32, 30), step(0, 0.02, d) * (1 - step(1, 1.02, d))) * sheeting(w, h, 181)[..., None]
    color = wear(color, w, h, 182, 0.7, 0.6, 0.35)
    color = mix(color, rgb(70, 62, 52), step(0.80, 1.0, y) * 0.35 + step(0.12, 0, y) * 0.1)
    return color


@skin(1, "concrete", 128, 100)
def concrete(w, h):
    c = rgb(150, 146, 138) * (0.8 + 0.3 * cloud(w, h, 40, 191))[..., None] * (0.92 + 0.16 * cloud(w, h, 2.4, 192, 2))[..., None]
    pits = step(0.74, 0.8, cloud(w, h, 4, 193, 1))
    c = mix(c, rgb(84, 78, 70), step(0.5, 0.85, cloud(w, h, 24, 194)) * 0.5)
    return relief(c, -pits * 0.8, 0.8, 0.4)


@prop("GatePost")
def gate_post():
    x0 = -6.6
    out = [rbox((1.75, 0.30, 1.75), "concrete", 0.05, {"all": (0, 0, 1, 0.45), "y": (0, 0, 1, 1)}).put((x0, 0.15, 0))]
    for a in (-1, 1):
        for b in (-1, 1):
            out.append(tube([(x0 + a * 0.70, 0.28, b * 0.70), (x0 + a * 0.70, 0.40, b * 0.70)], 0.04, 6, "steel"))
    out.append(rbox((1.42, 0.08, 1.42), "steel", 0.01).put((x0, 0.33, 0)))
    out.append(rbox((1.24, 3.24, 1.24), "door", 0.03, {"+z": (0, 0, 1, 1), "-z": (1, 0, 0, 1), "+y": (0, 0, 1, 0.01), "-y": (0, 0.99, 1, 1), "+x": (0.99, 0, 1, 1), "-x": (0, 0, 0.01, 1)}, second=("-z",)).put((x0, 1.98, 0)))
    q = np.array([[(-0.623, y, z) for z in (0.59, -0.59)] for y in (-1.59, 1.59)])
    for turn in (-90, 0, 180):  # plain panels on the other three sides
        out.append(patch(q, np.array([[(0, 1), (1, 1)], [(0, 0), (1, 0)]], float), "panel").put((x0, 1.98, 0), spin(y=turn)))
    # A lid with a drip edge, a little proud of the box and falling to the back.
    out.append(loft([(3.56, 0.68, 0.68, 0, 0.06), (3.70, 0.69, 0.69, 0, 0.06), (3.73, 0.66, 0.66, 0, 0.06), (3.80, 0.42, 0.42, 0, 0.05), (3.81, 0.0, 0.0, 0, 0)], "yellow", 3, 0, crease=30).put((x0, 0, 0)))
    # The shaft, its flange and the clamp that holds the arm.
    y = 3.62
    out.append(tube([(x0 + 0.5, 3.30, 0.0), (x0 + 0.72, 3.30, 0.0), (x0 + 0.74, 3.30, 0.0)], [0.24, 0.24, 0.20], 14, "steel", crease=40))
    out.append(tube([(x0 + 0.72, 3.30, 0.0), (x0 + 0.92, 3.30, 0.0)], 0.10, 10, "steel", crease=40))
    for z in (-0.10, 0.10):
        out.append(rbox((0.40, 0.72, 0.05), "blackB", 0.01).put((x0 + 0.98, 3.52, z)))
        out.append(rbox((0.95, 0.30, 0.04), "blackB", 0.01).put((x0 + 1.32, 3.72, z)))
        for bx in (1.02, 1.60):
            for by in (3.65, 3.79):
                out.append(tube([(x0 + bx, by, z * 1.1), (x0 + bx, by, z * 1.55)], 0.03, 6, "steel"))
    # The arm itself: twelve studs, drooping very slightly, with a rubber edge below.
    droop = lambda x: 3.72 - 0.05 * ((x + 5.5) / 12) ** 2
    for a, b in ((-1.45, 2.55), (-5.45, -1.45), (2.55, 6.55)):
        turn = np.degrees(np.arctan2(droop(b) - droop(a), b - a))
        u = 1
        arm = rbox((b - a, 0.34, 0.12), "arm", 0.018, {"+z": (0, 0, u, 1), "-z": (u, 0, 0, 1), "+y": (0, 0, u, 0.1), "-y": (0, 0.9, u, 1), "+x": (u - 0.01, 0, u, 1), "-x": (0, 0, 0.01, 1)}, second=("-z",))
        out.append(arm.put(((a + b) / 2, (droop(a) + droop(b)) / 2, 0), spin(z=turn)))
        out.append(rbox((b - a, 0.06, 0.09), "blackB", 0).put(((a + b) / 2, (droop(a) + droop(b)) / 2 - 0.195, 0), spin(z=turn)))
    out.append(rbox((0.05, 0.38, 0.16), "blackB", 0.01).put((6.56, droop(6.56), 0)))
    for x in (-3.95, 0.05, 4.05):
        for s in (-1, 1):
            out.append(revolve([(0.082, 0.06), (0.078, 0.085), (0.062, 0.09)], 10, "blackB", crease=30).put((x, droop(x), 0), spin(x=90 * s)))
            out.append(neon(revolve([(0.064, 0.084), (0.0, 0.098)], 10, None, crease=60).put((x, droop(x), 0), spin(x=90 * s)), (206, 26, 20), "Reflectors"))
    return out


# ---------------------------------------------------------------- moving boxes
CARD = rgb(190, 148, 102)


def board(w, h, seed, flute=0.0):
    """Corrugated cardboard: the ridges underneath just show, and it is never clean."""
    x, y = np.meshgrid(np.arange(w), np.arange(h))
    color = CARD * (0.95 + 0.08 * cloud(w, h, 70, seed))[..., None] * (0.96 + 0.08 * cloud(w, h, 2.4, seed + 1, 2, 3))[..., None]
    fleck = strokes(w, h, w * h // 160, 4, seed + 2, 1, 0, 0.6)
    color = mix(color, CARD * 0.6, fleck * 0.22)
    ridge = 0.5 + 0.5 * np.sin(x * 2 * PI / 3.4)
    return color * (0.965 + 0.06 * ridge)[..., None]


def age(color, w, h, seed, high):
    x, y = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
    edge = np.minimum(np.minimum(x, 1 - x) * w, np.minimum(y, 1 - y) * h)
    rub = (1 - step(1, 5, edge + 5 * (cloud(w, h, 9, seed + 3) - 0.5)))
    color = mix(color, rgb(212, 180, 138), rub * 0.55)
    corner = np.hypot(np.minimum(x, 1 - x) * w, np.minimum(y, 1 - y) * h)
    color = mix(color, rgb(110, 82, 54), (1 - step(4, 20, corner + 8 * (cloud(w, h, 7, seed + 4) - 0.5))) * 0.5)
    stain = step(0.60, 0.64, cloud(w, h, 46, seed + 5) + 0.12 * y)
    ring = stain * (1 - step(0.66, 0.72, cloud(w, h, 46, seed + 5) + 0.12 * y))
    color = mix(color, rgb(126, 94, 62), stain * 0.07 + ring * 0.12)
    crease = strokes(w, h, 5, 60, seed + 6, 2) * 0.7
    color = mix(color, rgb(206, 172, 130), crease * 0.35)
    high = high - crease * 0.9 + (cloud(w, h, 60, seed + 7, 2) - 0.5) * 3.5
    color = mix(color, rgb(96, 78, 58), step(0.5, 0.85, cloud(w, h, 15, seed + 8) + (y - 0.86) * 1.2) * 0.45)
    return relief(color, high, 0.75, 0.5, 4)


def tape(color, high, on, along, seed):
    """Brown packing tape: shiny, with air trapped under it."""
    h, w = on.shape
    film = mix(rgb(196, 150, 92), rgb(236, 208, 160), step(0.45, 0.85, cloud(w, h, 16, seed, 2, 6 if along == "x" else 0.2)))
    film = film * (0.92 + 0.16 * cloud(w, h, 22, seed + 1, 2, 5 if along == "x" else 0.2))[..., None]
    return mix(color, film, on * 0.94), high + on * 1.0


@skin(1, "cardside", 226, 176)
def card_side(w, h):
    x, y = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
    color, high = board(w, h, 201), np.zeros((h, w))
    # A soft crease where it was folded flat, and one torn patch showing the ridges.
    high -= line(x, 0.31, 0.003, 0.012) * 1.6
    torn = step(0.70, 0.72, cloud(w, h, 26, 203) - np.hypot((x - 0.74) / 0.22, (y - 0.62) / 0.2) * 0.2)
    ribs = 0.5 + 0.5 * np.sin(x * w * 2 * PI / 5)
    color = mix(color, rgb(150, 112, 74) * (0.75 + 0.45 * ribs)[..., None], torn)
    high -= torn * 1.5
    color, high = tape(color, high, line(x, 0.5, 0.062, 0.003) * (1 - step(0.26, 0.275, y + 0.02 * np.sin(x * 160))), "y", 204)
    return age(color, w, h, 205, high)


@skin(1, "cardend", 176, 176)
def card_end(w, h):
    x, y = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
    color, high = board(w, h, 211), np.zeros((h, w))
    grip = np.hypot(np.maximum(np.abs(x - 0.5) - 0.10, 0), y - 0.30)
    color = mix(color, rgb(34, 24, 16), 1 - step(0.040, 0.048, grip))
    high += line(grip, 0.052, 0.004, 0.01) * 1.5
    return age(color, w, h, 215, high)


@skin(1, "cardtop", 226, 176)
def card_top(w, h):
    x, y = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
    color, high = board(w, h, 221), np.zeros((h, w))
    color = mix(color, rgb(46, 32, 20), line(y, 0.5, 0.003, 0.004) * 0.85)
    high -= line(y, 0.5, 0.004, 0.02) * 3
    color, high = tape(color, high, line(y, 0.5, 0.075, 0.004), "x", 224)
    color = mix(color, rgb(120, 86, 54), line(y, 0.5, 0.002, 0.008) * 0.5)
    return age(color, w, h, 225, high)


@skin(1, "cardflap", 226, 84)
def card_flap(w, h):
    x, y = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
    color, high = board(w, h, 231) * 0.97, -line(y, 0.94, 0.01, 0.03) * 2.0
    rest = line(y, 0.10, 0.10, 0.01) * step(0.55, 0.57, x) * 0.5
    color = mix(color, rgb(206, 172, 122), rest)
    return age(color, w, h, 235, high)


@skin(1, "flute", 226, 12)
def flute(w, h):
    """The cut edge: a wavy sheet between two flat ones."""
    x, y = np.meshgrid(np.arange(w), np.linspace(-1, 1, h))
    wave = np.sin(x * 2 * PI / 7.5) * 0.62
    on = np.maximum(line(y, wave, 0.16, 0.22), line(np.abs(y), 0.95, 0.14, 0.1))
    return mix(rgb(70, 48, 30), rgb(204, 168, 122), on)


def softbox(size, faces, n=5, bevel=0.03, seed=0, dent=0.03, open_top=False):
    """A box with worn round corners and sides that are not quite flat."""
    s = np.asarray(size, float) / 2
    ticks = lambda a: np.concatenate([[-s[a], -s[a] + bevel * 0.9], np.linspace(-s[a] + bevel, s[a] - bevel, n - 1)[1:-1], [s[a] - bevel * 0.9, s[a]]])
    rng = np.random.default_rng(seed)
    bumps = [(rng.normal(size=3), rng.random() * 6, rng.uniform(2, 4)) for _ in range(5)]
    parts = []
    for ax, a, c, names in ((0, 2, 1, "x"), (2, 0, 1, "z"), (1, 0, 2, "y")):
        for way in (1, -1):
            name = "+-"[way < 0] + names
            if (open_top and name == "+y") or name == "-y": continue
            A, C = np.meshgrid(ticks(a), ticks(c))
            P = np.zeros(A.shape + (3,))
            P[..., ax], P[..., a], P[..., c] = way * s[ax], A, C
            inner = np.clip(P, -(s - bevel), s - bevel)
            off = P - inner
            P = inner + off / np.maximum(np.linalg.norm(off, axis=-1, keepdims=True), 1e-9) * bevel
            right = {"+x": -1, "-x": 1, "+z": 1, "-z": -1, "+y": 1}[name]
            down = 1 if ax == 1 else -1
            uv = np.stack([0.5 + 0.5 * right * A / s[a], 0.5 + 0.5 * down * C / s[c]], -1)
            p = patch(P, uv, faces.get(name) or faces[names], 50)
            q = p.v[p.f]
            if (np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])[:, ax] * way).sum() < 0: p.f = p.f[:, ::-1]
            parts.append(p)
    top = s[1]
    for p in parts:
        v = p.v
        push = sum(np.sin(v @ d * f + o) for d, o, f in bumps)[:, None] / 5
        soft = np.prod([1 - (np.abs(v[:, k]) / s[k]) ** 6 * 0.55 for k in range(3)], axis=0)[:, None]
        p.v = v + push * dent * (v / s) * soft
        p.v[:, 1] += top
    return parts


def closed_box(size, seed, **more):
    return softbox(size, {"x": "cardend", "z": "cardside", "y": "cardtop"}, seed=seed, **more)


def flap(long, deep, thick=0.028):
    """Hinged along its -z... the edge at z = 0, reaching to -z, long way along x."""
    a = [(0, 0), (deep * 0.12, 0.006), (deep, 0.0)]
    parts = []
    for y, way in ((thick / 2, 1), (-thick / 2, -1)):
        P = np.array([[(x, y + q[1], -q[0]) for x in (-long / 2, 0, long / 2)] for q in a])
        U = np.array([[(u, 1 - q[0] / deep) for u in (0, 0.5, 1)] for q in a])
        parts.append(patch(P, U, "cardflap", 40, flip=way > 0))
    for (x0, z0), (x1, z1) in ((((-long / 2), -deep), (long / 2, -deep)), ((long / 2, -deep), (long / 2, 0)), ((-long / 2, 0), (-long / 2, -deep))):
        P = np.array([[(x0, y, z0), (x1, y, z1)] for y in (-thick / 2, thick / 2)])
        far = np.hypot(x1 - x0, z1 - z0) / long
        parts.append(patch(P, np.array([[(0, 1), (far, 1)], [(0, 0), (far, 0)]], float), "flute", 30, flip=False))
    return parts


@prop("Boxes")
def boxes():
    out = [p.put((-0.86, 1.33, -0.04), spin(0, -17, 1.0)) for p in closed_box((1.36, 0.92, 1.06), 7, dent=0.05)]
    out += [p.put((-0.80, 0, 0.02), spin(y=5)) for p in closed_box((1.86, 1.36, 1.42), 1)]
    # The open one: walls you can see the inside of, and four flaps.
    w, h, d = 1.42, 1.20, 1.30
    one = softbox((w, h, d), {"x": "cardend", "z": "cardside", "y": "cardtop"}, 5, 0.025, 11, 0.03, True)
    t = 0.028
    for ax, half, wide in ((0, w / 2 - t, d), (2, d / 2 - t, w)):
        for way in (1, -1):
            P = np.zeros((2, 2, 3))
            k = wide / 2 - t
            P[:, :, 1] = [[0.05, 0.05], [h - 0.01, h - 0.01]]
            P[..., ax], P[..., 2 - ax] = way * half, [[-k, k], [-k, k]]
            p = patch(P, np.array([[(0, 0.9), (1, 0.9)], [(0, 0.1), (1, 0.1)]]), "tanB", 30)
            q = p.v[p.f]
            if (np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])[:, ax] * way).sum() > 0: p.f = p.f[:, ::-1]
            one.append(p)
    for long, deep, turn, at, open_ in ((w - 0.03, 0.62, 0, (0, h, -d / 2 + 0.01), -38), (w - 0.03, 0.62, 180, (0, h, d / 2 - 0.01), -62), (d - 0.05, 0.60, 90, (-w / 2 + 0.01, h, 0), 24), (d - 0.05, 0.60, -90, (w / 2 - 0.01, h, 0), -30)):
        one += [p.put(at, spin(y=turn) @ spin(x=open_)) for p in flap(long, deep)]
    # Things in it, packed in newsprint.
    one.append(rbox((1.30, 0.04, 1.18), "tanB", 0).put((0, 0.70, 0)))
    for k, (x, y, z, s) in enumerate(((-0.35, 0.86, -0.3, 0.30), (0.30, 0.90, -0.34, 0.27), (-0.05, 0.96, 0.12, 0.31), (0.42, 0.84, 0.30, 0.25), (-0.44, 0.82, 0.34, 0.24))):
        one.append(wad(s, 40 + k).put((x, y, z), spin(k * 50, k * 80, 0)))
    out += [p.put((1.10, 0, 0.12), spin(y=-19)) for p in one]
    return out


skin(1, "tanB", 64, 24, ramp=True, base=CARD * 0.95, seed=236)(plastic)


# ---------------------------------------------------------------- basketballs
@skin(1, "leather", 200, 200, flat=True)
def leather(w, h):
    """An eighth of a ball in each half of the square; the rest are its mirrors."""
    x, y = np.meshgrid((np.arange(w) + 0.5) / w, (np.arange(h) + 0.5) / h)
    over = x + y > 1
    a, b = np.where(over, 1 - x, x), np.where(over, 1 - y, y)
    c = np.clip(1 - a - b, 0, 1)
    d = np.stack([a, b, c], -1)
    d /= np.linalg.norm(d, axis=-1, keepdims=True)
    # Two seams go right round. The third is a long loop on each side.
    far = np.arccos(np.clip(d[..., 0], -1, 1))
    turn = np.arctan2(d[..., 1], d[..., 2])
    loop_ = np.radians(47 + 11 * np.cos(2 * turn))
    seam = np.minimum.reduce([np.arcsin(d[..., 0]), np.arcsin(d[..., 1]), np.abs(far - loop_) * 0.95]) * 0.362
    pebble = cloud(w, h, 2.1, 241, 1)
    high = gaussian_filter(step(0.40, 0.64, pebble), 0.5) * 0.8
    base = np.where(over[..., None], rgb(176, 88, 44), rgb(200, 104, 48))
    color = base * (0.86 + 0.22 * cloud(w, h, 40, 242))[..., None]
    worn = step(0.5, 0.85, cloud(w, h, 26, 243) + over * 0.10)
    color = mix(color, rgb(122, 66, 40), worn * 0.45)
    color = mix(color, rgb(98, 80, 60), step(0.6, 0.9, cloud(w, h, 14, 244)) * 0.3)
    color = color * (0.93 + 0.09 * step(0.4, 0.62, pebble))[..., None]
    groove = 1 - step(0.010, 0.017, seam)
    color = mix(color, rgb(26, 21, 19), groove)
    color = mix(color, base * 0.62, line(seam, 0.021, 0.003, 0.006) * 0.5)
    return relief(color, high * (1 - groove) - gaussian_filter(groove, 0.7) * 3, 0.7, 0.4, 2)


def basketball(r=4.75 * IN, n=5, old=False):
    """Nine and a half inches across."""
    v, f, uv, at = [], [], [], 0
    for sx in (1, -1):
        for sy in (1, -1):
            for sz in (1, -1):
                ids = {}
                for i in range(n + 1):
                    for j in range(n + 1 - i):
                        b = np.array([i, j, n - i - j]) / n
                        # Even steps along the edges make rounder outlines.
                        e = np.sin(b * PI / 2)
                        p = e / np.linalg.norm(e)
                        q = p / p.sum()
                        ids[i, j] = at; at += 1
                        v.append(p * [sx, sy, sz])
                        t = np.array([q[0], q[1]])
                        uv.append(1 - t if old else t)
                for i in range(n):
                    for j in range(n - i):
                        tris = [(ids[i, j], ids[i + 1, j], ids[i, j + 1])]
                        if i + j < n - 1: tris.append((ids[i + 1, j], ids[i + 1, j + 1], ids[i, j + 1]))
                        f += [t if sx * sy * sz > 0 else t[::-1] for t in tris]
    return Part(np.array(v) * r, np.array(f), np.array(uv), "leather", 180)


@stage
def lone_ball():
    return [basketball(old=o).put((3 + o * 2, 5, 6)) for o in (False, True)]


@prop("BallRack")
def ball_rack():
    rng = np.random.default_rng(12)
    r = 4.75 * IN
    out = []
    bar = lambda path, thick=0.042, sides=8: out.append(tube(path, thick, sides, "steelB", crease=70))
    # End frames: a bent hoop of pipe on two casters, tied by a foot rail.
    for s in (-1, 1):
        x = s * 2.93
        hoop = smooth_path([(x, 0.24, 0.62), (x, 0.60, 0.56), (x, 1.55, 0.44), (x, 1.98, 0.30), (x, 2.06, 0), (x, 1.98, -0.30), (x, 1.55, -0.44), (x, 0.60, -0.56), (x, 0.24, -0.62)], 2)
        bar(hoop, 0.05, 8)
        bar([(x, 0.40, -0.58), (x, 0.40, 0.58)])
        bar([(x, 1.38, -0.46), (x, 1.38, 0.46)])
        for z in (-1, 1):
            wheel = revolve([(0.03, 0.045), (0.09, 0.045), (0.105, 0.03), (0.105, -0.03), (0.09, -0.045), (0.03, -0.045)], 12, "blackB", crease=40)
            out.append(wheel.put((x + s * 0.03, 0.105, z * 0.66), spin(y=rng.random() * 160) @ spin(z=90)))
            out.append(rbox((0.10, 0.14, 0.13), "steelB", 0.0).put((x, 0.21, z * 0.635)))
    rows = []
    for y, z, many in ((0.62, 0.235, 7), (1.50, 0.235, 7)):
        for s in (-1, 1): bar([(-2.95, y - 0.10, s * z), (2.95, y - 0.10, s * z)], 0.040, 8)
        lift = np.sqrt((r + 0.040) ** 2 - z ** 2)
        for k in range(many): rows.append((-2.28 + k * 0.76, y - 0.10 + lift, 0))
    bar([(-2.95, 1.98, 0.32), (2.95, 1.98, 0.32)][:0] or [(-2.93, 0.40, -0.40), (2.93, 0.40, -0.40)], 0.032, 6)
    for k, at in enumerate(rows):
        if k in (4, 11): continue  # somebody has them
        turn = np.linalg.qr(rng.normal(size=(3, 3)))[0]
        if np.linalg.det(turn) < 0: turn[:, 0] *= -1
        out.append(basketball(old=k % 3 == 1).put(np.array(at) , turn))
    # One has rolled off and sits by the foot of the rack.
    out.append(basketball(old=True).put((0.62, r, 0.86), spin(40, 70, 10)))
    return out


skin(1, "steelB", 96, 24, ramp=True, base=rgb(98, 104, 112), seed=246)(plastic)


# ---------------------------------------------------------------- wheelbarrow
def paint_tray(w, h, inside):
    x, y = np.meshgrid(np.linspace(-1, 1, w), np.linspace(-1, 1, h))
    base = rgb(152, 40, 32)
    r = np.maximum(np.abs(x), np.abs(y))
    color = base * (0.86 + 0.24 * cloud(w, h, 50, 251))[..., None]
    grind = strokes(w, h, 260 if inside else 90, 46, 252 + inside, 1, 0, 0.35 if inside else 1.5)
    rough = cloud(w, h, 22, 254) * 0.7 + cloud(w, h, 5, 255) * 0.3
    worn = rough + (1 - step(0.2, 0.75, r)) * (0.22 if inside else 0.0) + line(r, 0.97, 0.02, 0.05) * 0.16
    color = mix(color, rgb(128, 68, 38), step(0.56, 0.64, worn) * 0.85)
    color = mix(color, rgb(112, 104, 100), step(0.66, 0.80, worn) * 0.75)
    color = mix(color, rgb(186, 178, 172), grind * (0.55 if inside else 0.35))
    if inside:  # dried mud in the bottom
        mud = step(0.45, 0.8, cloud(w, h, 26, 256) + 0.35 * (1 - step(0.15, 0.62, r)))
        color = mix(color, rgb(104, 84, 62), mud * 0.7)
    high = -line(r, 0.60 if inside else 0.62, 0.006, 0.03) * 1.5 - step(0.56, 0.64, worn) * 0.8
    return relief(color, high + (cloud(w, h, 34, 257) - 0.5) * 5, 0.8, 0.4)


skin(1, "trayin", 260, 190, inside=True)(paint_tray)
skin(1, "trayout", 260, 190, inside=False)(paint_tray)


@skin(1, "leaf", 96, 96, flat=True)
def leaf_skin(w, h):
    """Fallen leaves in four colors, one to a corner."""
    x, y = np.meshgrid(np.linspace(0, 2, w, endpoint=False), np.linspace(0, 2, h, endpoint=False))
    tones = np.array([[rgb(196, 116, 46), rgb(212, 164, 66)], [rgb(156, 84, 42), rgb(134, 112, 56)]])
    color = tones[y.astype(int), x.astype(int)]
    u, v = x % 1 * 2 - 1, y % 1
    vein = np.maximum(line(u, 0, 0.02, 0.05), line((v * 5 + np.abs(u) * 2.2) % 1 - 0.5, 0, 0.03, 0.10) * 0.5)
    color = color * (0.8 + 0.35 * cloud(w, h, 10, 258))[..., None]
    return mix(color, color * 0.55 + 0.12, vein * 0.8)


@skin(1, "leafbed", 150, 150)
def leaf_bed(w, h):
    """Leaves lying over one another, those underneath darker."""
    rng = np.random.default_rng(259)
    y, x = np.mgrid[0:h, 0:w].astype(float)
    color = np.ones((h, w, 3)) * rgb(40, 28, 18)
    tones = [rgb(168, 98, 40), rgb(182, 138, 56), rgb(132, 72, 38), rgb(116, 96, 50), rgb(148, 84, 34)]
    many = 230
    for k in range(many):
        a, s = rng.random() * 2 * PI, rng.uniform(9, 14)
        dx, dy = x - rng.uniform(0, w), y - rng.uniform(0, h)
        u, t = (dx * np.cos(a) + dy * np.sin(a)) / s, (dy * np.cos(a) - dx * np.sin(a)) / s
        edge = np.abs(t) / np.maximum(0.46 * (1 - u * u) * (1.15 - 0.4 * u), 1e-3)
        on = (1 - step(0.85, 1.05, edge)) * (np.abs(u) < 1)
        under = (1 - step(0.9, 1.7, edge)) * (np.abs(u) < 1.08)
        color = color * (1 - 0.45 * under)[..., None]
        vein = np.maximum(line(t, 0, 0.015, 0.05), line((u * 4 + np.abs(t) * 3) % 1 - 0.5, 0, 0.04, 0.12) * 0.35)
        one = tones[rng.integers(5)] * rng.uniform(0.75, 1.1) * (0.45 + 0.55 * k / many)
        color = mix(color, one * (0.88 + 0.22 * t - 0.22 * vein)[..., None], on)
    return color


@stage
def lone_leaves():
    q = np.array([[(x, 0, z) for x in (-1, 1)] for z in (1, -1)], float)
    return [patch(q, np.array([[(0, 1), (1, 1)], [(0, 0), (1, 0)]], float), "leaf").put((26, 5, 6))]


def leaf(size, kind, rng):
    """A curled leaf of six triangles, stalk at +z."""
    out = np.array([(0, 0, 1.0), (0.52, 0.12, 0.30), (0.40, 0.16, -0.38), (0, 0.04, -1.0), (-0.40, 0.16, -0.38), (-0.52, 0.12, 0.30), (0, 0, 0)])
    out[:, 1] += rng.uniform(-0.1, 0.35) * out[:, 2] ** 2 + rng.normal(0, 0.05, 7)
    f = np.array([(6, 0, 1), (6, 1, 2), (6, 2, 3), (6, 3, 4), (6, 4, 5), (6, 5, 0)])
    uv = np.stack([0.5 + out[:, 0] * 0.8, 0.5 + out[:, 2] * 0.45], 1) * 0.5 + np.array([(0, 0), (0.5, 0), (0, 0.5), (0.5, 0.5)])[kind % 4]
    v = np.concatenate([out, out])
    return Part(v * size, np.concatenate([f, f[:, ::-1] + 7]), np.concatenate([uv, uv]), "leaf", 180)


def small_tire(r, wide, bead, sides=18, tread_="tread"):
    """A little pneumatic tire lying flat."""
    w = wide / 2
    crown = [(r * 0.93, -w * 0.72), (r, -w * 0.30), (r, w * 0.30), (r * 0.93, w * 0.72)]
    wall = np.array([(bead, w * 0.62), ((bead + r) / 2, w * 1.0), (r * 0.93, w * 0.72)])
    return [revolve(crown, sides, tread_, repeat=3, crease=70), revolve(wall[::-1], sides, "sidewall", repeat=3, v=(1, 0), crease=70), revolve(wall * [1, -1], sides, "sidewall", repeat=3, crease=70)]


@prop("Wheelbarrow")
def wheelbarrow():
    """Six cubic feet: 60 inches from the grips to the front of the wheel, 27 high. Nose towards +x here."""
    rng = np.random.default_rng(3)
    out = []
    # The tray, pressed from one sheet with a rolled edge. (height, half length, half width, middle x, corner)
    rows = [(1.13, 0.60, 0.44, -0.12, 0.20), (1.18, 0.68, 0.52, -0.11, 0.22), (1.56, 1.00, 0.74, 0.0, 0.32), (1.93, 1.30, 0.93, 0.08, 0.42), (1.965, 1.345, 0.965, 0.08, 0.44), (1.935, 1.36, 0.98, 0.08, 0.45)]
    def shell(rows, skin, flip, reach):
        P, U = [], []
        for y, a, b, mx, c in rows:
            l = loop(a, b, c, 4, 1)
            lift = 0.16 * np.clip((l[:, 0]) / 1.3, 0, 1) ** 2 * step(1.2, 1.95, y)
            P.append(np.stack([l[:, 0] + mx, y + lift, l[:, 1]], 1))
            far = 0.45 + 0.55 * step(1.13, 1.97, y) if y != rows[-1][0] or flip else 1.0
            U.append(0.5 + 0.5 * far * l / [a, b])
        P, U = np.array(P), np.array(U)
        p = patch(P, U, skin, 45, flip=flip)
        base = fan(P[0][:-1], P[0][:-1].mean(0), U[0][:-1], (0.5, 0.5), skin, 45, flip=not flip)
        return [p, base]
    out += shell(rows, "trayout", False, 1)
    thin = 0.022
    inner = [(1.15, 0.59, 0.43, -0.12, 0.20), (1.20, 0.66, 0.50, -0.11, 0.22), (1.57, 0.985, 0.725, 0.0, 0.32), (1.945, 1.29, 0.915, 0.08, 0.42), (1.967, 1.343, 0.963, 0.08, 0.44)]
    out += shell(inner, "trayin", True, 1)
    # Two long wooden handles that come together at the wheel.
    r = 0.60
    axle = np.array([1.52, r, 0])
    for s in (-1, 1):
        a, b = np.array([1.66, r + 0.04, s * 0.20]), np.array([-2.52, 1.74, s * 0.80])
        way = (b - a) / np.linalg.norm(b - a)
        frame = np.array([0, 1.0, 0])
        beam = tube([a, a + (b - a) * 0.5, b - way * 0.55], 0.075, 4, "wood", u=(0, 1), crease=30, frame=frame, twist=PI / 4)
        grip = tube([b - way * 0.55, b - way * 0.46, b - way * 0.40, b - way * 0.03, b], [0.075, 0.055, 0.058, 0.058, 0.035], 8, "blackB", crease=50, frame=frame)
        out += [beam, grip]
        # Bent steel legs, a brace, and bolts through the tray.
        on = lambda t: a + (b - a) * t
        p, q = on(0.40), on(0.66)
        foot = [p + [0.0, -0.05, 0], (p + [-0.12, 0, 0]) * [1, 0, 1] + [0, 0.30, 0], (p + [-0.22, 0, s * 0.02]) * [1, 0, 1] + [0, 0.035, 0], (q + [0.10, 0, 0]) * [1, 0, 1] + [0, 0.035, 0], (q + [0.02, 0, 0]) * [1, 0, 1] + [0, 0.30, 0], q + [0, -0.05, 0]]
        out.append(tube(foot, 0.045, 6, "steel", crease=50, flat=0.7))
        out.append(rbox((0.55, 0.07, 0.12), "wood", 0).put(on(0.46) + [0, 0.07, 0], spin(z=-14)))
        out.append(tube([on(0.10) + [0, 0.05, -s * 0.03], on(0.13) + [-0.02, 0.20, 0], np.array([1.02, 1.62, s * 0.42])], 0.032, 5, "steel", crease=70, flat=0.5))
        out.append(rbox((0.24, 0.14, 0.03), "steel", 0).put(axle + [0.02, 0.0, s * 0.20]))
        # The hoop that keeps the wheel off things in front.
    hoop = smooth_path([(1.62, r + 0.05, 0.22), (2.02, r + 0.02, 0.21), (2.22, r + 0.0, 0.12), (2.26, r, 0), (2.22, r, -0.12), (2.02, r + 0.02, -0.21), (1.62, r + 0.05, -0.22)], 1)
    out.append(tube(hoop, 0.035, 6, "steel", crease=70))
    out.append(tube([q * [1, 0, -1] + [0.03, 0.62, 0], q * [1, 0, 1] + [0.03, 0.62, 0]], 0.03, 6, "steel"))
    # Wheel: a fat ribbed tire on a pressed steel rim.
    wheel = small_tire(r, 0.32, 0.33, 21)
    disc = [(0.0, 0.17), (0.07, 0.17), (0.075, 0.07), (0.24, 0.06), (0.30, 0.13), (0.345, 0.12)]
    for s in (1, -1): wheel.append(revolve([(a, b * s) for a, b in (disc if s < 0 else disc[::-1])], 15, "whiteB", crease=35))
    out += [p.put(axle, spin(x=90) @ spin(y=20)) for p in wheel]
    out.append(tube([axle - [0, 0, 0.26], axle + [0, 0, 0.26]], 0.035, 6, "steel"))
    # Raked-up leaves, a few on the edge and on the ground.
    for k in range(34):
        a, d = rng.random() * 2 * PI, rng.random() ** 0.6
        x, z = np.cos(a) * d * 0.80 - 0.02, np.sin(a) * d * 0.56
        y = 1.62 + 0.42 * (1 - d * d) + rng.random() * 0.06
        if k > 30: x, z, y = [(-0.9, 1.15, 0.03), (0.3, -1.25, 0.03), (1.0, 1.0, 0.03)][k - 31]
        out.append(leaf(rng.uniform(0.13, 0.20), k, rng).put((x, y, z), spin(rng.normal(0, 24) * (k <= 30), rng.random() * 360, rng.normal(0, 24) * (k <= 30))))
    # A mat of leaves underneath fills the tray.
    ring = loop(0.93, 0.68, 0.30, 3, 0)[:-1]
    heap = fan(np.stack([ring[:, 0], np.full(len(ring), 1.58), ring[:, 1]], 1), (0, 1.98, 0), 0.5 + 0.48 * ring / np.abs(ring).max(), (0.5, 0.5), "leafbed", 60)
    out.append(heap)
    return [p.put((0.12, 0, 0), spin(y=-24)) for p in out]


# ---------------------------------------------------------------- birdbath
STONE = rgb(158, 152, 140)
BATH = [(0.98, 0.0), (1.02, 0.03), (1.02, 0.16), (0.96, 0.22), (0.84, 0.25), (0.82, 0.33), (0.72, 0.40), (0.52, 0.46), (0.42, 0.58), (0.37, 0.80), (0.33, 1.30), (0.31, 1.80), (0.33, 2.02), (0.43, 2.12), (0.45, 2.20), (0.38, 2.27), (0.44, 2.36), (0.76, 2.50), (1.10, 2.68), (1.30, 2.86), (1.36, 2.92), (1.38, 3.00), (1.35, 3.08), (1.27, 3.10)]
BATH_V = 1 - lengths(BATH)


def weathered(w, h, seed, up):
    """Old cast concrete: sandy, stained, with lichen and moss where wet sits. `up` is a map of how wet."""
    color = STONE * (0.80 + 0.30 * cloud(w, h, 60, seed))[..., None] * (0.90 + 0.2 * cloud(w, h, 2.2, seed + 1, 2))[..., None]
    grain = cloud(w, h, 2.6, seed + 2, 1)
    color = mix(color, rgb(206, 200, 186), step(0.66, 0.8, grain) * 0.35)
    color = mix(color, rgb(88, 84, 76), step(0.45, 0.85, cloud(w, h, 30, seed + 3)) * 0.45)
    lichen = step(0.70, 0.76, cloud(w, h, 14, seed + 4, 3))
    color = mix(color, rgb(190, 192, 160), lichen * 0.45)
    fuzz = cloud(w, h, 16, seed + 5) * 0.6 + cloud(w, h, 4, seed + 6, 2) * 0.4
    moss = step(0.56, 0.86, fuzz + up)
    color = mix(color, mix(rgb(60, 70, 38), rgb(98, 106, 58), cloud(w, h, 4, seed + 7, 2)), moss * 0.72)
    high = moss * 1.6 - step(0.80, 0.88, cloud(w, h, 4.5, seed + 8, 1)) * 0.8 + grain * 0.5
    return color, high


@skin(2, "bath", 512, 330)
def bath_skin(w, h):
    s, v = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
    y = np.interp(v, BATH_V[::-1], [b[1] for b in BATH][::-1])
    wet = np.interp(y, [0, 0.12, 0.3, 0.5, 1.0, 2.0, 2.2, 2.32, 2.6, 2.9, 3.1], [0.20, 0.06, 0.16, 0.05, -0.12, -0.10, 0.02, 0.12, -0.02, -0.04, 0.06])
    color, high = weathered(w, h, 301, wet)
    # Dark runs down from the lip, where it overflows.
    run = gaussian_filter(np.random.default_rng(302).random((1, w)), (0, 2.5), mode="wrap")
    run = step(0.52, 0.60, run.repeat(h, 0) + 0.05 * (cloud(w, h, 20, 303) - 0.5))
    color = mix(color, rgb(58, 56, 46), run * step(2.3, 2.7, y) * 0.55 + run * step(0.5, 1.9, y) * (1 - step(1.9, 2.3, y)) * 0.25)
    shaft = step(0.58, 0.80, y) * (1 - step(1.80, 2.02, y))
    hollow = 0.5 - 0.5 * np.cos(s * 3 * 8 * 2 * PI)
    color = color * (1 - 0.42 * shaft * hollow ** 2)[..., None]
    crack = strokes(w, h, 5, 110, 304, 2) * step(0.5, 0.8, y)
    color = mix(color, rgb(48, 44, 38), crack * 0.7)
    return relief(color, high - crack * 2, 0.85, 0.5)


@skin(2, "bowl", 220, 220)
def bowl_skin(w, h):
    x, y = np.meshgrid(np.linspace(-1, 1, w), np.linspace(-1, 1, h))
    r = np.hypot(x, y)
    color, high = weathered(w, h, 311, 0.10 * line(r, 0.86, 0.03, 0.08) - 0.06)
    color = mix(color, rgb(54, 62, 40), (1 - step(0.80, 0.90, r)) * 0.62)  # slime below the water line
    color = mix(color, rgb(206, 202, 190), line(r, 0.90, 0.006, 0.02) * 0.35)
    return relief(color, high, 0.8, 0.5)


@skin(2, "water", 200, 200)
def water_skin(w, h):
    """Still water at night: dark, a little sky in it, scum at the edge and two fallen leaves."""
    x, y = np.meshgrid(np.linspace(-1, 1, w), np.linspace(-1, 1, h))
    r = np.hypot(x, y)
    color = mix(rgb(44, 58, 58), rgb(20, 32, 40), 1 - step(0.2, 1.0, r))
    sky = step(0.5, 0.85, cloud(w, h, 60, 321, 2, 2.4))
    color = mix(color, rgb(122, 148, 168), sky * 0.40)
    ring = np.hypot(x - 0.25, y + 0.2)
    color = mix(color, rgb(150, 172, 188), np.maximum(line(ring, 0.22, 0.006, 0.02), line(ring, 0.36, 0.004, 0.02) * 0.6) * 0.2)
    color = mix(color, rgb(96, 104, 58), step(0.70, 0.84, cloud(w, h, 9, 322) * 0.6 + cloud(w, h, 3, 323, 2) * 0.4 + 0.30 * step(0.80, 1.0, r)) * 0.6)
    for lx, ly, turn, tone in ((-0.42, 0.30, 0.7, rgb(150, 96, 40)), (0.50, 0.42, 2.2, rgb(124, 72, 34)), (-0.1, -0.62, 1.4, rgb(168, 130, 52))):
        u, t = (x - lx) * np.cos(turn) + (y - ly) * np.sin(turn), -(x - lx) * np.sin(turn) + (y - ly) * np.cos(turn)
        on = 1 - step(0.8, 1.0, np.hypot(u / 0.15, t / (0.075 * (1.2 - u * 2))))
        color = mix(color, rgb(10, 14, 14), np.roll(on, (3, 2), (0, 1)) * 0.5)
        color = mix(color, tone * (1 - 0.4 * line(t, 0, 0.004, 0.01))[..., None], on)
    return color


@prop("Birdbath")
def birdbath():
    def flutes(A, R):
        y = np.array([b[1] for b in BATH])[R]
        column = step(0.58, 0.80, y) * (1 - step(1.80, 2.02, y))
        leaves = step(2.36, 2.5, y) * (1 - step(2.68, 2.86, y))
        return 1 + 0.075 * column * np.cos((A + PI / 2) * 8) + 0.022 * leaves * np.cos(A * 16)
    # The shaft is a third as far round as the rest, so it takes a third of the picture.
    # Its seam is on the far side.
    a, b = 7, 14
    out = []
    for i, j, u in ((0, a + 1, 1), (a, b + 1, 1 / 3), (b, len(BATH), 1)):
        w = lambda A, R, i=i: flutes(A, R + i)
        out.append(revolve(BATH[i:j], 32, "bath", u=(0, u), vs=BATH_V[i:j], wave=w, crease=48, arc=(-PI / 2, 1.5 * PI)))
    inner = [(1.27, 3.10), (1.20, 3.05), (1.12, 2.96), (0.95, 2.86)]
    a = np.linspace(0, 2 * PI, 33)
    P = np.array([[(np.cos(t) * r, y, np.sin(t) * r) for t in a] for r, y in inner])
    U = 0.5 + 0.5 * P[..., [0, 2]] / 1.27
    out.append(patch(P, U, "bowl", 60))
    ring = np.stack([np.cos(a[:-1:2]) * 1.17, np.full(16, 3.005), np.sin(a[:-1:2]) * 1.17], 1)
    out.append(fan(ring, (0, 3.005, 0), 0.5 + 0.5 * ring[:, [0, 2]] / 1.17, (0.5, 0.5), "water"))
    return out


# ---------------------------------------------------------------- kettle grill
for _n, _c in (("steelC", rgb(146, 148, 150)), ("blackC", rgb(46, 46, 47)), ("chrome", rgb(176, 180, 184)), ("woodC", rgb(140, 98, 60)), ("red", rgb(158, 34, 28)), ("rust", rgb(128, 78, 46)), ("gray", rgb(108, 108, 106))):
    skin(2, _n, 96, 24, ramp=True, base=_c, seed=330)(plastic)
LID_ = [(0.90, 0.0), (0.915, 0.02), (0.905, 0.10), (0.865, 0.24), (0.76, 0.41), (0.60, 0.55), (0.40, 0.65), (0.18, 0.70), (0.0, 0.71)]
POT = [(0.0, -0.70), (0.22, -0.685), (0.46, -0.61), (0.68, -0.44), (0.82, -0.22), (0.875, -0.04), (0.905, 0.0), (0.90, 0.02)]


def enamel(w, h, seed, pot):
    """Black porcelain enamel: a soft shine up top, chips, grease and ash."""
    s, v = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
    color = rgb(40, 40, 44) * (0.9 + 0.2 * cloud(w, h, 50, seed))[..., None]
    if not pot:
        # Sky and street lamps smeared round the dome.
        glow = np.exp(-((v - 0.34) / 0.10) ** 2) * (0.35 + 0.65 * step(0.35, 0.8, cloud(w, h, 60, seed + 1, 2, 2)))
        color = mix(color, rgb(168, 176, 190), glow * 0.8)
        color = mix(color, rgb(206, 210, 216), np.exp(-((v - 0.50) / 0.03) ** 2) * step(0.4, 0.75, cloud(w, h, 40, seed + 2, 2, 3)) * 0.55)
        grease = gaussian_filter(np.random.default_rng(seed).random((1, w)), (0, 1.6), mode="wrap").repeat(h, 0)
        color = mix(color, rgb(84, 62, 40), step(0.56, 0.72, grease) * step(0.55, 1.0, v) * 0.6)
    else:
        color = mix(color, rgb(118, 112, 104), step(0.45, 0.9, cloud(w, h, 26, seed + 3) + v * 0.25) * 0.40)
        color = mix(color, rgb(150, 156, 166), np.exp(-((v - 0.16) / 0.06) ** 2) * 0.25)
    chip = step(0.90, 0.94, cloud(w, h, 4, seed + 4, 2) + line(v, 0.985 if not pot else 0.02, 0.01, 0.05) * 0.16)
    color = mix(color, rgb(112, 72, 48), chip * 0.75)
    color = mix(color, rgb(150, 146, 140), strokes(w, h, 40, 26, seed + 5) * 0.35)
    return relief(color, -chip * 0.7, 0.8, 0.3)


skin(2, "dome", 300, 150, seed=341, pot=False)(enamel)
skin(2, "pot", 300, 130, seed=351, pot=True)(enamel)


@skin(2, "vent", 100, 100)
def vent(w, h):
    """The turning damper on the lid: a dull steel disc with three holes."""
    x, y = np.meshgrid(np.linspace(-1, 1, w), np.linspace(-1, 1, h))
    r, a = np.hypot(x, y), np.arctan2(y, x)
    color = rgb(150, 150, 148) * (0.8 + 0.3 * cloud(w, h, 16, 361))[..., None]
    color = mix(color, rgb(96, 74, 54), step(0.5, 0.85, cloud(w, h, 14, 362)) * 0.6)
    high = np.zeros((h, w))
    for k in range(3):
        d = np.hypot(x - 0.55 * np.cos(k * 2.094 + 0.5), y - 0.55 * np.sin(k * 2.094 + 0.5))
        color = mix(color, rgb(12, 12, 12), 1 - step(0.20, 0.24, d))
        high += line(d, 0.27, 0.02, 0.03) * 1.5
    high += (1 - step(0.12, 0.17, r)) * 2.5
    return relief(color, high, 0.9, 0.4)


@prop("Grill")
def grill():
    """A 22-inch kettle on four legs with two wheels: 40 inches to the top of its handle."""
    out = []
    y0 = 2.18  # the seam between pot and lid
    out.append(revolve(np.array(LID_) + [0, y0 + 0.02], 26, "dome", v=(1, 0), crease=50))
    out.append(revolve(np.array(POT) + [0, y0], 26, "pot", v=(1, 0), crease=50))
    out.append(revolve([(0.915, y0 - 0.02), (0.93, y0), (0.915, y0 + 0.03)], 26, "steelC", u=(0, 1), crease=60))
    # Lid handle in front: wood on two steel arms, with a heat shield.
    top = y0 + 0.02
    a = np.radians(52)
    for s in (-1, 1):
        out.append(tube([(s * 0.20, top + 0.60, 0.50), (s * 0.21, top + 0.80, 0.60), (s * 0.21, top + 0.84, 0.62)], 0.022, 5, "chrome", crease=60))
    out.append(tube([(-0.30, top + 0.84, 0.62), (-0.26, top + 0.84, 0.62), (0, top + 0.845, 0.625), (0.26, top + 0.84, 0.62), (0.30, top + 0.84, 0.62)], [0.03, 0.048, 0.055, 0.048, 0.03], 8, "woodC", u=(0, 1), crease=60))
    # Damper on the lid's far side and its little knob.
    n = np.array([0, np.sin(np.radians(62)), -np.cos(np.radians(62))])
    ring = np.linspace(0, 2 * PI, 15)[:-1]
    e1 = np.array([1.0, 0, 0]); e2 = np.cross(n, e1)
    c = np.array([0, top + 0.625, -0.44])
    disc = np.array([c + n * 0.035 + (e1 * np.cos(t) + e2 * -np.sin(t)) * 0.17 for t in ring])
    out.append(fan(disc, c + n * 0.04, 0.5 + 0.48 * np.stack([np.cos(ring), np.sin(ring)], 1), (0.5, 0.5), "vent", 30))
    rim = np.array([[c + n * h_ + (e1 * np.cos(t) + e2 * -np.sin(t)) * 0.17 for t in np.append(ring, 0)] for h_ in (-0.05, 0.035)])
    out.append(patch(rim, np.stack(np.meshgrid(np.linspace(0, 1, 15), [0.4, 0.6]), -1), "steelC", 30))
    out.append(tube([c + n * 0.03, c + n * 0.12], [0.03, 0.045], 8, "blackC", crease=50))
    # Side handles.
    for s in (-1, 1):
        for z in (-0.17, 0.17):
            out.append(tube([(s * 0.86, y0 - 0.13, z), (s * 1.02, y0 - 0.12, z)], 0.02, 5, "chrome"))
        out.append(tube([(s * 1.03, y0 - 0.12, -0.24), (s * 1.03, y0 - 0.12, -0.20), (s * 1.035, y0 - 0.12, 0), (s * 1.03, y0 - 0.12, 0.20), (s * 1.03, y0 - 0.12, 0.24)], [0.026, 0.042, 0.046, 0.042, 0.026], 8, "woodC", u=(0, 1), crease=60))
    # Four splayed legs of tube with sockets; two end in wheels, two in caps.
    feet = []
    for sx in (-1, 1):
        for sz in (-1, 1):
            hi, lo = np.array([sx * 0.50, y0 - 0.52, sz * 0.42]), np.array([sx * 0.70, 0.30 if sz < 0 else 0.03, sz * 0.62])
            out.append(tube([hi, lo], 0.038, 8, "steelC", crease=60))
            out.append(tube([hi + (hi - lo) * 0.04, hi - (hi - lo) * 0.09], 0.052, 8, "blackC", crease=50))
            if sz > 0: out.append(tube([lo + (hi - lo) * 0.05, lo - [0, 0.03, 0]], 0.05, 8, "blackC", crease=50))
            feet.append(hi + (lo - hi) * 0.78)
    out.append(tube([(-0.78, 0.28, -0.62), (0.78, 0.28, -0.62)], 0.024, 6, "steelC"))
    for s in (-1, 1):
        w = revolve([(0.0, 0.075), (0.05, 0.075), (0.07, 0.03), (0.17, 0.03), (0.20, 0.055), (0.26, 0.05), (0.28, 0.03), (0.28, -0.03), (0.26, -0.05), (0.20, -0.055), (0.0, -0.05)][::-1], 18, "blackC", crease=35)
        out.append(w.put((s * 0.79, 0.28, -0.62), spin(z=-90 * s)))
        cap = revolve([(0.0, 0.082), (0.17, 0.034)][::-1], 14, "gray", crease=30)
        out.append(cap.put((s * 0.79, 0.28, -0.62), spin(z=-90 * s)))
    # A wire shelf between the legs.
    y = feet[0][1]
    fx, fz = abs(feet[0][0]), abs(feet[0][2])
    out.append(tube([(-fx, y, -fz), (fx, y, -fz), (fx, y, fz), (-fx, y, fz), (-fx, y, -fz)], 0.02, 5, "steelC", crease=30))
    for k in range(9):
        x = -fx + 2 * fx * (k + 0.5) / 9
        out.append(tube([(x, y, -fz), (x, y, fz)], 0.011, 3, "steelC", caps=False))
    # Ash catcher: a pan hung under the pot on a spring wire, and the vane that sweeps it.
    out.append(revolve([(0.0, 1.13), (0.20, 1.13), (0.30, 1.17), (0.33, 1.24), (0.335, 1.25), (0.31, 1.25), (0.27, 1.18), (0.0, 1.16)], 18, "gray", crease=50))
    for t in (0.4, 2.5, 4.6): out.append(tube([(np.cos(t) * 0.32, 1.24, np.sin(t) * 0.32), (np.cos(t) * 0.26, 1.56, np.sin(t) * 0.26)], 0.012, 4, "steelC", caps=False))
    out.append(tube([(0, 1.16, 0), (0, 1.52, 0)], 0.03, 6, "steelC"))
    out.append(tube([(0.0, 1.42, 0.0), (0.50, 1.38, 0.32), (0.60, 1.37, 0.38)], [0.014, 0.014, 0.035], 5, "blackC"))
    return out


# ---------------------------------------------------------------- shopping cart
@skin(2, "wire", 200, 26, ramp=True)
def wire(w, h):
    """Zinc-plated wire with rust breaking through."""
    c = rgb(186, 190, 194) * (0.88 + 0.2 * cloud(w, 1, 7, 401, 2))[..., None]
    return mix(c, rgb(132, 80, 46), step(0.58, 1.0, cloud(w, 1, 9, 402, 3)) * 0.8)


def caster(turn):
    """Five-inch wheel in a pressed fork; the top of its stem at (0, 0.46, 0)."""
    tire = revolve([(0.05, 0.042), (0.13, 0.042), (0.15, 0.035), (0.185, 0.03), (0.19, 0.0), (0.185, -0.03), (0.15, -0.035), (0.13, -0.042), (0.05, -0.042)], 14, "gray", crease=45)
    out = [tire.put((0, 0.19, 0.07), spin(z=90))]
    for s in (-1, 1):
        out.append(rbox((0.018, 0.25, 0.13), "wire", 0).put((s * 0.062, 0.265, 0.045), spin(x=16)))
    out += [rbox((0.15, 0.025, 0.17), "wire", 0).put((0, 0.385, 0.01)), tube([(0, 0.38, 0), (0, 0.47, 0)], 0.045, 7, "wire", crease=50), tube([(-0.085, 0.19, 0.07), (0.085, 0.19, 0.07)], 0.028, 6, "steelC")]
    return [p.put(turn=spin(y=turn)) for p in out]


@prop("Cart")
def shopping_cart():
    """41 inches long and tall, 23 wide. The handle is at +z."""
    out = []
    TR, TF = np.array([0.84, 2.88, 1.12]), np.array([0.66, 2.70, -1.62])   # top corners, right side
    BR, BF = np.array([0.72, 1.60, 1.00]), np.array([0.54, 1.86, -1.40])   # bottom corners
    flip = np.array([-1, 1, 1])
    def bash(p):
        """Somebody has driven into it: the right side is pushed in near the front, and it all leans."""
        p = np.asarray(p, float)
        d = np.exp(-((p[..., 2] + 0.55) / 0.5) ** 2 - ((p[..., 1] - 2.5) / 0.6) ** 2) * (p[..., 0] > 0.2)
        e = np.exp(-((p[..., 2] - 0.2) / 0.4) ** 2 - ((p[..., 1] - 2.2) / 0.4) ** 2) * (p[..., 0] < -0.2)
        up = np.clip(p[..., 1] - 1.5, 0, 2)
        return p + np.stack([-0.20 * d + 0.08 * e + 0.03 * up, -0.07 * d, 0 * d], -1)
    thin = 0.0125
    def rod(path, r=thin, sides=3, skin="wire"):
        p = tube(bash(path), r, sides, skin, long=2.4, caps=sides > 3, crease=180 if sides == 3 else 70)
        p.least = 0.5
        out.append(p)
    lerp = lambda a, b, t: a + (b - a) * t
    # Hoops from side to side, bent under the floor.
    for t in np.linspace(0.02, 0.98, 27):
        T, B = lerp(TR, TF, t), lerp(BR, BF, t)
        mid = lerp(T, B, 0.45)
        rod([T, mid, B, B * flip, mid * flip, T * flip])
    # Long wires along the floor and up the front.
    for t in np.linspace(-0.92, 0.92, 12):
        rod([BR * [t, 1, 1], BF * [t, 1, 1], TF * [t, 1, 1]])
    # Level wires round three sides.
    for t in (0.16, 0.42, 0.70, 1.0):
        a, b = lerp(TR, BR, t), lerp(TF, BF, t)
        rod([a, lerp(a, b, 0.4), lerp(a, b, 0.72), b, b * flip, lerp(a, b, 0.72) * flip, lerp(a, b, 0.4) * flip, a * flip], 0.0165)
    # Heavy rim, and the band round the front that takes the knocks.
    rim = [TR, lerp(TR, TF, 0.4), lerp(TR, TF, 0.62), lerp(TR, TF, 0.8), TF + [0, 0, 0.06], TF * [0.9, 1, 1]]
    rod(rim + [p * flip for p in rim[::-1]], 0.030, 6)
    # The back gate, which swings up when carts are pushed together.
    for t in np.linspace(-0.94, 0.94, 12): rod([TR * [t, 1, 1] - [0, 0.02, 0.04], BR * [t, 1, 1] + [0, 0.03, -0.06]])
    for t in (0.28, 0.62, 0.97): rod([lerp(TR, BR, t) * [0.95, 1, 1] - [0, 0, 0.05], lerp(TR, BR, t) * [-0.95, 1, 1] - [0, 0, 0.05]], 0.0165)
    rod([TR - [0, 0.02, 0.04], TR * flip - [0, 0.02, 0.04]], 0.024, 6)
    # Child seat: a plastic seat folded down, its wire back, and the flap that hangs behind.
    seat = rbox((1.24, 0.045, 0.52), "red", 0.015).put((0, 2.26, 0.72), spin(x=4))
    back = rbox((1.22, 0.44, 0.035), "red", 0.012).put((0, 2.50, 0.985), spin(x=-6))
    out += [Part(bash(p.v), p.f, p.uv, p.skin, p.crease) for p in (seat, back)]
    A, B = np.array([0.66, 2.24, 0.46]), np.array([0.70, 2.86, 0.20])
    for t in np.linspace(-0.92, 0.92, 9): rod([A * [t, 1, 1], B * [t, 1, 1]])
    for t in (0.0, 0.5): rod([lerp(A, B, t), lerp(A, B, t) * flip], 0.0165)
    rod([A, B, B * flip, A * flip], 0.020, 5)
    # Frame: from the handle down the back to the rear wheels, then along to the front ones.
    for s in (1, -1):
        m = np.array([s, 1, 1])
        rail = smooth_path(np.array([(0.85, 3.02, 1.46), (0.85, 2.86, 1.22), (0.79, 1.70, 1.08), (0.78, 0.72, 1.02), (0.76, 0.52, 0.86), (0.66, 0.50, 0.0), (0.52, 0.47, -1.12), (0.50, 0.46, -1.24)]) * m, 2)
        rod(rail, 0.042, 7)
        rod([np.array([0.74, 0.52, 0.55]) * m, np.array([0.73, 1.10, 0.34]) * m, np.array([0.66, 1.70, 0.10]) * m], 0.034, 6)
        out += [p.put((s * 0.77, 0, 0.94)) for p in caster(8 * s)] + [tube([(s * 0.77, 0.46, 0.94), (s * 0.77, 0.60, 0.94)], 0.055, 7, "wire", crease=50)]
        out += [p.put((s * 0.50, 0, -1.18)) for p in caster(-24 if s > 0 else 41)]
        out.append(rbox((0.10, 0.14, 0.14), "blackC", 0.02).put(bash(np.array([s * 0.85, 3.02, 1.46]))))
        # Rubber bumpers on the front corners.
        out.append(tube(bash([TF * m + [0, -0.07, 0.0], TF * m + [0, 0.05, 0.0]]), 0.055, 8, "blackC", crease=50))
    for z, x, y in ((0.86, 0.76, 0.52), (-0.10, 0.65, 0.50), (-1.12, 0.52, 0.47)): rod([(-x, y, z), (x, y, z)], 0.030, 6)
    for t in np.linspace(-0.75, 0.75, 7): rod([(t * 0.76, 0.545, 0.86), (t * 0.52, 0.50, -1.12)], 0.0150)
    # The handle: a steel bar in a plastic sleeve.
    out.append(tube(bash([(-0.80, 3.02, 1.46), (-0.76, 3.02, 1.46), (0, 3.02, 1.46), (0.76, 3.02, 1.46), (0.80, 3.02, 1.46)]), [0.05, 0.066, 0.068, 0.066, 0.05], 9, "red", u=(0, 1), crease=60))
    return out


# ---------------------------------------------------------------- lawn tractor
PAINT = rgb(158, 34, 28)


def clippings(color, w, h, seed, much, where=1.0):
    """Cut grass stuck on, some green and some dried."""
    fresh = strokes(w, h, int(w * h / 70 * much), 6, seed, 2, None) * where
    dry = strokes(w, h, int(w * h / 110 * much), 6, seed + 1, 2, None) * where
    color = mix(color, rgb(150, 140, 86), step(0.3, 0.6, dry) * 0.85)
    return mix(color, rgb(86, 112, 48), step(0.3, 0.6, fresh) * 0.85)


@skin(2, "hood", 330, 256)
def hood_skin(w, h):
    """Across the hood from edge to edge (u) and from the nose (top) to the dash."""
    s, v = np.meshgrid(np.linspace(-1, 1, w), np.linspace(0, 1, h))
    a = np.abs(s)
    color = PAINT * (0.90 + 0.14 * cloud(w, h, 70, 411))[..., None]
    sheen = np.exp(-((a - 0.30) / 0.09) ** 2) * (0.6 + 0.4 * cloud(w, h, 50, 412, 2, 0.4))
    color = mix(color, rgb(232, 170, 160), sheen * 0.34)
    color = mix(color, rgb(236, 206, 200), np.exp(-(a / 0.05) ** 2) * 0.18)
    high = np.zeros((h, w))
    high += line(a, 0.40, 0.012, 0.03) * 2 - line(a, 0.16, 0.006, 0.02) * 1.5
    # Slots that let the engine breathe, on both sides.
    for k in range(6):
        at = 0.46 + k * 0.062
        slot = line(v, at + (a - 0.72) * 0.10, 0.014, 0.008) * step(0.60, 0.62, a) * (1 - step(0.82, 0.84, a))
        color = mix(color, rgb(16, 14, 14), slot)
        high -= slot * 3
    seam = line(v, 0.17, 0.003, 0.004)
    color = mix(color, rgb(34, 14, 12), seam)
    high -= seam * 2
    color = mix(color, rgb(206, 150, 140), strokes(w, h, 120, 24, 413) * 0.4)
    color = mix(color, rgb(112, 98, 78), step(0.45, 0.85, cloud(w, h, 26, 415) + (a - 0.72) * 0.7) * 0.5)
    color = clippings(color, w, h, 416, 0.35, step(0.55, 0.95, a) * 0.9 + 0.12)
    return relief(color, high, 0.8, 0.4)


@skin(2, "grille", 220, 170)
def grille_skin(w, h):
    x, y = np.meshgrid(np.linspace(-1, 1, w), np.linspace(0, 1, h))
    a = np.abs(x)
    color = PAINT * (0.86 + 0.14 * cloud(w, h, 40, 421))[..., None]
    high = np.zeros((h, w))
    # A black mesh in the middle, lamps above it on either side.
    hole = lambda cx, cy, rx, ry, p=4: (np.abs((a - cx) / rx) ** p + np.abs((y - cy) / ry) ** p) ** (1 / p)
    mesh = hole(0.0, 0.66, 0.70, 0.22, 9)
    lampd = hole(0.50, 0.25, 0.32, 0.15, 4)
    for d, tone in ((mesh, rgb(22, 22, 23)), (lampd, rgb(36, 36, 38))):
        color = mix(color, tone, 1 - step(0.97, 1.0, d))
        high += line(d, 1.04, 0.02, 0.03) * 2.5
    bars = np.maximum(line((y * 14) % 1, 0.5, 0.20, 0.12), line((x * 9) % 1, 0.5, 0.07, 0.10))
    on = 1 - step(0.90, 0.94, mesh)
    color = mix(color, rgb(74, 74, 75), on * bars)
    high += on * bars * 2
    glass = 1 - step(0.82, 0.86, lampd)
    lens = mix(rgb(170, 174, 176), rgb(236, 238, 232), 0.5 + 0.5 * np.cos(a * 70)) * (0.72 + 0.5 * np.exp(-(((a - 0.44) / 0.10) ** 2 + ((y - 0.21) / 0.05) ** 2)))[..., None]
    color = mix(color, lens, glass)
    color = mix(color, rgb(112, 98, 78), step(0.45, 0.85, cloud(w, h, 22, 422) + (y - 0.8) * 0.5) * 0.45)
    color = clippings(color, w, h, 423, 0.35, step(0.4, 1.0, y))
    return relief(color, high, 0.8, 0.4)


@skin(2, "fender", 256, 220)
def fender_skin(w, h):
    x, y = np.meshgrid(np.linspace(-1, 1, w), np.linspace(0, 1, h))
    a = np.abs(x)
    color = PAINT * (0.88 + 0.16 * cloud(w, h, 60, 431))[..., None]
    color = mix(color, rgb(226, 150, 140), np.exp(-((a - 0.80) / 0.05) ** 2) * 0.25 + np.exp(-((y - 0.34) / 0.04) ** 2) * 0.12)
    high = -line(a, 0.44, 0.008, 0.02) * 2
    step_ = 1 - step(0.13, 0.15, y)   # the front edge is a black grip strip for boots
    tread_ = np.maximum(line((x * 12 + y * 30) % 1, 0.5, 0.12, 0.1), line((x * 12 - y * 30) % 1, 0.5, 0.12, 0.1))
    color = mix(color, mix(rgb(40, 40, 41), rgb(66, 64, 62), tread_), step_)
    high += step_ * tread_ * 1.6
    color = mix(color, rgb(210, 160, 150), strokes(w, h, 90, 26, 432) * 0.4)
    color = mix(color, rgb(116, 102, 80), step(0.42, 0.85, cloud(w, h, 22, 433) + step_ * 0.12) * 0.5)
    color = clippings(color, w, h, 434, 0.55, 0.35 + 0.65 * step(0.3, 0.9, a))
    return relief(color, high, 0.8, 0.4)


@skin(2, "deck", 512, 74)
def deck_skin(w, h):
    x, y = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
    color = PAINT * (0.80 + 0.2 * cloud(w, h, 50, 441))[..., None]
    bare = cloud(w, h, 20, 442) * 0.7 + cloud(w, h, 5, 443) * 0.3 + (y - 0.55) * 0.25
    color = mix(color, rgb(122, 72, 42), step(0.56, 0.66, bare) * 0.85)
    color = mix(color, rgb(104, 92, 74), step(0.4, 0.8, cloud(w, h, 16, 444) + (y - 0.4) * 0.4) * 0.6)
    color = clippings(color, w, h, 445, 1.6)
    return relief(color, -step(0.56, 0.66, bare) * 0.8 + line(y, 0.12, 0.03, 0.05) * 1.5, 0.8, 0.4)


@skin(2, "vinyl", 200, 180)
def vinyl(w, h):
    """The seat: black vinyl, stitched and worn."""
    x, y = np.meshgrid(np.linspace(-1, 1, w), np.linspace(-1, 1, h))
    color = rgb(50, 49, 50) * (0.86 + 0.24 * cloud(w, h, 40, 451))[..., None]
    grain = cloud(w, h, 2.4, 452, 1)
    r = np.maximum(np.abs(x), np.abs(y))
    seam = line(r, 0.70, 0.006, 0.02)
    ribs = line(((y + 1) * 3.0) % 1, 0.0, 0.02, 0.10) * (1 - step(0.66, 0.70, r))
    high = grain * 0.5 - seam * 3 - ribs * 3 + line(r, 0.75, 0.03, 0.03) * 1.2
    color = mix(color, rgb(150, 150, 152), np.exp(-((y + 0.42) / 0.16) ** 2) * step(0.35, 0.8, cloud(w, h, 30, 453)) * 0.30)
    color = mix(color, rgb(92, 88, 82), step(0.5, 0.85, cloud(w, h, 18, 454)) * 0.35)
    return relief(color, high, 0.8, 0.5)


@skin(2, "turf", 330, 84, flat=True)
def turf(w, h):
    """A third of a turf tire: staggered little blocks, packed with grass."""
    x, y = np.meshgrid(np.arange(w) / w, np.linspace(-1, 1, h))
    row = (y + 1) * 3.5
    k = np.floor(row)
    cell = (x * 15 + (k % 2) * 0.5) % 1
    slope = 0.10 * np.where(k % 2 == 0, 1, -1) * (row % 1 - 0.5)
    block = (1 - step(0.34, 0.42, np.abs(cell - 0.5 + slope))) * (1 - step(0.34, 0.44, np.abs(row % 1 - 0.5)))
    lug = (1 - step(0.30, 0.38, np.abs(cell - 0.5))) * step(0.80, 0.84, np.abs(y))
    block = np.maximum(block * (np.abs(y) < 0.86), lug)
    color = mix(rgb(24, 24, 23), rgb(70, 67, 63), block) * (0.85 + 0.3 * cloud(w, h, 30, 461))[..., None]
    color = mix(color, rgb(104, 92, 72), step(0.45, 0.8, cloud(w, h, 14, 462)) * 0.5)
    color = clippings(color, w, h, 463, 0.55, 0.35 + 0.65 * (1 - block))
    return relief(color, block * 3, 0.8, 0.5, 3)


@stage
def lone_turf():
    return [p.put((11, 5, 6)) for p in small_tire(0.76, 0.60, 0.32, 24, "turf")]


skin(2, "lens", 48, 20, ramp=True, base=rgb(236, 40, 30), seed=471)(plastic)
skin(2, "cream", 96, 24, ramp=True, base=rgb(206, 196, 164), seed=470)(plastic)


def across(rows, cols, skin, u=(0, 1), v=(0, 1), crease=45, sharp=2.6, vs=None):
    """A shell over the top, from section to section along z: (z, half width, bottom, top, roundness)."""
    P = np.zeros((len(rows), cols, 3))
    t = np.linspace(0, 1, cols)
    for i, r in enumerate(rows):
        z, w, lo, hi = r[:4]
        p = r[4] if len(r) > 4 else sharp
        a = PI * (1 - t)
        c, s = np.cos(a), np.sin(a)
        k = (np.abs(c) ** p + np.abs(s) ** p) ** (-1 / p)
        # Straight sides below, rounded over the top.
        shoulder = lo + (hi - lo) * 0.45
        x, y = c * k * w, shoulder + s * k * (hi - shoulder)
        x[0], x[-1], y[0], y[-1] = -w, w, lo, lo
        P[i] = np.stack([x, y, np.full(cols, z)], 1)
    U, V = np.meshgrid(u[0] + (u[1] - u[0]) * t, v[0] + (v[1] - v[0]) * (lengths([(r[0], r[3]) for r in rows]) if vs is None else np.asarray(vs)))
    p = patch(P, np.stack([U, V], -1), skin, crease)
    n = np.cross(p.v[p.f[:, 1]] - p.v[p.f[:, 0]], p.v[p.f[:, 2]] - p.v[p.f[:, 0]])
    if (n[:, 1]).sum() < 0: p.f = p.f[:, ::-1]
    return p


@prop("Mower")
def mower():
    """A 42-inch lawn tractor: 72 inches long, wheelbase 48, front tires 15 by 6, back ones 20 by 8."""
    out = []
    # Hood: nose low and rounded, rising to the dash.
    rows = [(-2.72, 0.52, 1.16, 1.72, 3.2), (-2.68, 0.62, 1.08, 1.86, 3.4), (-2.56, 0.70, 1.04, 1.97, 3.4), (-2.20, 0.745, 1.02, 2.09, 3.0), (-1.60, 0.76, 1.02, 2.20, 2.8), (-0.95, 0.765, 1.02, 2.29, 2.7), (-0.42, 0.76, 1.02, 2.33, 2.7), (-0.36, 0.72, 1.02, 2.29, 2.7)]
    hood = across(rows, 17, "hood")
    out.append(hood)
    # The face, fitted to the hood's first section.
    first = hood.v[:17] * [1, 1, 1]
    q = np.concatenate([first, [[0, 1.40, -2.735]]])
    lo, hi = q.min(0), q.max(0)
    uv = np.stack([1 - (q[:, 0] - lo[0]) / (hi[0] - lo[0]), 1 - (q[:, 1] - lo[1]) / (hi[1] - lo[1])], 1)
    f = np.array([(j, 17, (j + 1) % 17) for j in range(17)])
    n = np.cross(q[f[:, 1]] - q[f[:, 0]], q[f[:, 2]] - q[f[:, 0]])[:, 2]
    f[n > 0] = f[n > 0][:, ::-1]
    out.append(Part(q, f, uv, "grille", 30))
    # Bumper bar and frame.
    out.append(tube([(-0.58, 0.92, -2.50), (-0.58, 0.96, -2.80), (-0.50, 0.97, -2.88), (0.50, 0.97, -2.88), (0.58, 0.96, -2.80), (0.58, 0.92, -2.50)], 0.045, 7, "blackC", crease=70))
    out.append(rbox((1.16, 0.34, 4.6), "blackC", 0.02).put((0, 0.92, -0.20)))
    out.append(rbox((0.9, 0.5, 1.5), "blackC", 0.03).put((0, 0.88, 1.50)))
    # Dash: a black plastic tower the wheel stands on, with a key switch and a throttle.
    out.append(across([(-0.40, 0.70, 1.00, 2.36, 3.6), (-0.20, 0.66, 1.00, 2.50, 3.6), (0.02, 0.56, 1.00, 2.40, 3.4), (0.14, 0.50, 1.00, 1.95, 3.2), (0.18, 0.46, 1.00, 1.30, 3.2)], 11, "blackC", crease=35))
    out[-1].uv[:, 1] = 0.5
    out.append(tube([(0.40, 2.38, -0.06), (0.41, 2.58, 0.00)], 0.022, 5, "steelC")); out.append(tube([(0.41, 2.56, 0.0), (0.415, 2.66, 0.02)], 0.045, 7, "red", crease=60))
    out.append(tube([(-0.36, 2.36, -0.02), (-0.36, 2.44, 0.02)], 0.05, 8, "chrome", crease=40))
    # Steering column and wheel.
    turn = spin(x=38)
    middle = np.array([0, 2.86, 0.36])
    out.append(tube([(0, 2.30, -0.10), middle - turn @ [0, 0.05, 0]], [0.09, 0.06], 8, "blackC", crease=60))
    a = np.linspace(0, 2 * PI, 23)
    ring = np.stack([np.cos(a) * 0.50, 0 * a + 0.03, np.sin(a) * 0.50], 1)
    out.append(tube(ring, 0.050, 7, "blackC", crease=80, caps=False).put(middle, turn))
    for t in (90, 210, 330):
        b = np.radians(t)
        out.append(tube([(0, -0.03, 0), (np.cos(b) * 0.25, 0.0, np.sin(b) * 0.25), (np.cos(b) * 0.48, 0.03, np.sin(b) * 0.48)], [0.055, 0.045, 0.04], 5, "blackC", flat=0.5, crease=70, caps=False).put(middle, turn))
    out.append(revolve([(0.13, -0.05), (0.13, 0.0), (0.09, 0.035), (0.0, 0.04)], 12, "blackC", crease=50).put(middle, turn))
    # Fenders and foot boards, one pressing: (z, half width, edge height, top).
    pan = [(-0.36, 1.32, 0.96, 1.02), (0.42, 1.34, 0.96, 1.03), (0.60, 1.34, 1.06, 1.14), (0.76, 1.33, 1.34, 1.46), (0.98, 1.33, 1.50, 1.68), (1.50, 1.33, 1.56, 1.76), (2.10, 1.32, 1.52, 1.74), (2.46, 1.28, 1.38, 1.62), (2.62, 1.18, 1.18, 1.40), (2.66, 1.10, 1.00, 1.10)]
    P, U = [], []
    v = lengths([(r[0], r[3]) for r in pan])
    for (z, w, e, t_), k in zip(pan, v):
        xs = np.array([-1, -0.985, -0.93, -0.80, -0.45, -0.38, 0, 0.38, 0.45, 0.80, 0.93, 0.985, 1]) * w
        hump = 0.07 * step(0.8, 1.2, z) * (1 - step(2.2, 2.6, z))
        ys = np.array([e, e + (t_ - e) * 0.55, e + (t_ - e) * 0.90, t_, t_, t_ + hump, t_ + hump, t_ + hump, t_, t_, e + (t_ - e) * 0.90, e + (t_ - e) * 0.55, e])
        P.append(np.stack([xs, ys, np.full(13, z)], 1))
        U.append(np.stack([np.linspace(0, 1, 13) * 0.0 + 0.5 + 0.5 * np.array([-1, -0.95, -0.88, -0.76, -0.45, -0.36, 0, 0.36, 0.45, 0.76, 0.88, 0.95, 1]), np.full(13, k)], 1))
    pan_ = patch(np.array(P), np.array(U), "fender", 45)
    if np.cross(pan_.v[pan_.f[:, 1]] - pan_.v[pan_.f[:, 0]], pan_.v[pan_.f[:, 2]] - pan_.v[pan_.f[:, 0]])[:, 1].sum() < 0: pan_.f = pan_.f[:, ::-1]
    under = Part(pan_.v - [0, 0.03, 0], pan_.f[:, ::-1], np.tile([0.5, 0.5], (len(pan_.v), 1)), "blackC", 45)
    out += [pan_, under]
    # Tail lamps and a hitch plate.
    for s in (-1, 1):
        out.append(rbox((0.42, 0.18, 0.05), "blackC", 0.02).put((s * 0.76, 1.44, 2.605), spin(x=-34)))
        out.append(rbox((0.34, 0.11, 0.05), "lens", 0.015).put((s * 0.76, 1.455, 2.63), spin(x=-34)))
    out.append(rbox((0.46, 0.04, 0.34), "steelC", 0).put((0, 0.78, 2.40)))
    # The seat, a cushion and a back in one bucket, on springs.
    cushion = softbox((1.36, 0.30, 1.18), {"x": "vinyl", "z": "vinyl", "y": "vinyl"}, 4, 0.10, 3, 0.05)
    rest_ = softbox((1.32, 1.14, 0.26), {"x": "vinyl", "z": "vinyl", "y": "vinyl"}, 4, 0.10, 5, 0.05)
    for p in rest_:
        p.v[:, 2] += 0.16 * (p.v[:, 0] / 0.66) ** 2 * -1 + 0.05 * (p.v[:, 1] - 0.6) ** 2
        p.v[:, 0] *= 1 - 0.14 * step(0.7, 1.2, p.v[:, 1])
    for p in cushion:
        top = step(0.12, 0.28, p.v[:, 1])
        p.v[:, 1] += top * (0.10 * (p.v[:, 0] / 0.68) ** 4 - 0.03)
    out += [p.put((0, 1.88, 1.18), spin(x=-4)) for p in cushion] + [p.put((0, 2.04, 1.74), spin(x=10)) for p in rest_]
    out.append(rbox((0.7, 0.12, 0.8), "blackC", 0).put((0, 1.86, 1.25)))
    # Lever for the height of the deck.
    out.append(tube([(1.02, 1.62, 0.92), (1.06, 2.05, 0.80)], 0.028, 5, "steelC")); out.append(tube([(1.055, 2.02, 0.81), (1.075, 2.20, 0.76)], [0.05, 0.042], 7, "blackC", crease=60))
    # Mowing deck: two round blades' worth of pressed steel.
    def outline(grow):
        t = np.linspace(0, 2 * PI, 29)
        x, z = np.cos(t), np.sin(t)
        r = 0.80 + grow
        return np.stack([x * r + np.sign(np.round(x, 6)) * 0.64, 0 * x, z * r * (1 - 0.10 * np.exp(-(x / 0.35) ** 2)) + 0.06 + 0.12 * np.sign(np.round(x, 6))], 1)
    levels = [(0.24, 0.02), (0.30, 0.0), (0.60, 0.0), (0.66, -0.03), (0.70, -0.12)]
    P = np.array([outline(g) + [0, y, 0] for y, g in levels])
    U = np.stack(np.meshgrid(np.linspace(0, 1, 29), [1, 0.86, 0.2, 0.08, 0.0]), -1)
    out.append(patch(P, U, "deck", 40))
    lid = P[-1][:-1]
    out.append(fan(lid, (0, 0.74, 0.06), np.stack([0.5 + lid[:, 0] * 0.3, 0.5 + lid[:, 2] * 0.45], 1), (0.5, 0.5), "deck", 40))
    for s in (-1, 1): out.append(revolve([(0.26, 0.70), (0.25, 0.84), (0.20, 0.87), (0.0, 0.87)], 12, "blackC", crease=40).put((s * 0.90, 0, 0.06 + s * 0.12)))
    # The chute that throws the grass out to the side.
    chute = loft([(0.0, 0.20, 0.44, 0, 0.05), (0.04, 0.22, 0.46, 0, 0.05), (0.09, 0.18, 0.40, 0, 0.05), (0.095, 0, 0, 0, 0)], "blackC", 2, 0, crease=40)
    out.append(chute.put((1.52, 0.52, 0.18), spin(z=-34)))
    for s in (-1, 1):
        out.append(tube([(s * 1.20 - 0.05, 0.12, -0.92), (s * 1.20 + 0.05, 0.12, -0.92)], 0.12, 10, "blackC", crease=40))
        out.append(rbox((0.05, 0.36, 0.10), "steelC", 0).put((s * 1.12, 0.30, -0.90)))
        out.append(rbox((0.05, 0.10, 0.46), "steelC", 0).put((s * 1.12, 0.46, -0.72)))
    # Axles and the steering links.
    out.append(tube([(-0.80, 0.62, -1.95), (0, 0.74, -1.95), (0.80, 0.62, -1.95)], 0.07, 6, "blackC"))
    out.append(tube([(-0.78, 0.50, -1.74), (0.78, 0.50, -1.74)], 0.025, 5, "steelC"))
    out.append(tube([(-0.9, 0.76, 1.60), (0.9, 0.76, 1.60)], 0.10, 8, "blackC"))
    # Wheels: turf tires on cream steel rims. The front ones are turned a little.
    def wheel(r, wide, rim, sides, out_):
        w = wide / 2
        parts = small_tire(r, wide, rim, sides, "turf")
        face = [(rim + 0.015, w * 0.62), (rim - 0.02, w * 0.66), (rim - 0.05, w * 0.30), (rim * 0.45, w * 0.22), (rim * 0.40, w * 0.42), (0.05, w * 0.46), (0.0, w * 0.46)]
        parts.append(revolve(face, sides * 2 // 3 // 3 * 3, "cream", crease=35))
        parts.append(revolve([(0.0, -w * 0.2), (rim, -w * 0.5)], sides // 2, "blackC", crease=35))
        return [p.put(turn=spin(z=-90 * out_)) for p in parts]
    for s in (-1, 1):
        out += [p.put((s * 0.98, 0.57, -1.95), spin(y=-9)) for p in wheel(0.57, 0.44, 0.25, 18, s)]
        out += [p.put((s * 1.03, 0.76, 1.60)) for p in wheel(0.76, 0.60, 0.33, 24, s)]
    return out


# ---------------------------------------------------------------- broken limb
BARK_LONG = 4.6  # studs of bark up the picture


@skin(2, "bark", 256, 400, flat=True)
def bark_skin(w, h):
    """Oak: long rough plates with deep cracks between. Repeats both ways."""
    y, x = np.mgrid[0:h, 0:w].astype(float)
    push = (cloud(w, h, 50, 501, 3) - 0.5) * 26
    def crack(cell, seed, long):
        n = gaussian_filter(np.random.default_rng(seed).normal(size=(h, w)), (cell * long, cell), mode="wrap")
        n = map_coordinates(n / n.std(), [y, (x + push) % w], order=1, mode="wrap")
        return np.abs(n)
    a, b = crack(4.6, 502, 6.0), crack(3.4, 503, 1.6)
    plate = step(0.0, 0.62, a) * (0.62 + 0.38 * step(0.0, 0.35, b))
    rough = cloud(w, h, 5, 504, 3, 0.5)
    high = plate * 6 + rough * 2.6
    color = mix(rgb(52, 43, 36), rgb(126, 112, 98), plate)
    color = color * (0.76 + 0.46 * rough)[..., None]
    color = mix(color, rgb(150, 140, 126), step(0.62, 0.85, cloud(w, h, 9, 505, 3)) * plate * 0.4)
    lichen = step(0.66, 0.76, cloud(w, h, 22, 506) * 0.7 + cloud(w, h, 5, 507, 2) * 0.3) * plate
    color = mix(color, rgb(142, 152, 118), lichen * 0.55)
    return relief(color, gaussian_filter(high, 0.6, mode="wrap"), 0.75, 0.35, 4)


@skin(2, "split", 200, 200, flat=True)
def split_skin(w, h):
    """Fresh torn wood: pale, in long fibres, darker towards the bark (right edge)."""
    y, x = np.mgrid[0:h, 0:w].astype(float)
    fibre = gaussian_filter(np.random.default_rng(511).normal(size=(h, w)), (26, 1.1), mode="wrap")
    fibre = 0.5 + 0.22 * fibre / fibre.std()
    coarse = gaussian_filter(np.random.default_rng(512).normal(size=(h, w)), (40, 4), mode="wrap")
    coarse = 0.5 + 0.25 * coarse / coarse.std()
    color = mix(rgb(176, 132, 82), rgb(236, 206, 158), np.clip(fibre * 0.6 + coarse * 0.4, 0, 1))
    color = mix(color, rgb(146, 92, 52), step(0.66, 0.85, coarse) * 0.6)
    color = mix(color, rgb(84, 58, 38), step(0.90, 0.98, x / w) * 0.8)
    color = mix(color, rgb(104, 70, 44), step(0.72, 0.86, fibre) * 0.5)
    return relief(color, fibre * 5 + coarse * 4, 0.9, 0.5, 3)


@stage
def lone_wood():
    """Bark and torn wood lit on their own, in the open."""
    q = np.array([[(x, 0, z) for x in (-1, 1)] for z in (1, -1)], float)
    uv = np.array([[(0, 1), (1, 1)], [(0, 0), (1, 0)]], float)
    return [patch(q, uv, k).put((16 + n * 4, 5, 6)) for n, k in enumerate(("bark", "split"))]


def branch(points, radius, sides, rng, rough=0.05, each=3, start=0.0, wide=None, wave=None):
    """A limb of bark along a curve through `points`, with a radius for each."""
    path = smooth_path(points, each)
    n = len(path)
    r = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(radius)), radius)
    long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    # The picture runs up and back down again; the turns fall on corners.
    turns = max(1, round(long[-1] / BARK_LONG))
    if long[-1] > BARK_LONG * 0.8:
        want = np.linspace(0, long[-1], max(n, turns * 3) // turns * turns + 1)
        path = np.stack([np.interp(want, long, path[:, k]) for k in range(3)], 1)
        r, long, n = np.interp(want, long, r), want, len(want)
        v = np.abs((long / long[-1] * turns + 1) % 2 - 1)
        v[np.isclose(v, 0) | np.isclose(v, 1)] = np.round(v[np.isclose(v, 0) | np.isclose(v, 1)])
    else:
        v = start + long / BARK_LONG
        v = np.abs((v + 1) % 2 - 1)
    p = tube(path, r, sides, "bark", crease=80, caps=False)
    u0 = rng.random() * 0.4 if wide else 0.0
    around = min(1.0, wide or 1.0)
    p.uv = np.stack(np.meshgrid(u0 + around * (1 - np.abs(np.linspace(-1, 1, sides + 1)) if wide else np.linspace(0, 1, sides + 1)), v), -1).reshape(-1, 2)
    # Lumps: pushed out from the middle by smooth noise.
    grid = p.v.reshape(n, sides + 1, 3)
    bump = gaussian_filter(rng.normal(size=(n, sides)), (0.7, 0.7), mode=("nearest", "wrap"))
    bump = bump / max(bump.std(), 1e-9) * rough
    bump = np.concatenate([bump, bump[:, :1]], 1)
    grid += (grid - path[:, None]) * bump[..., None]
    p.v = grid.reshape(-1, 3)
    return p, path, r


def shards(center, along, radius, many, long, rng, lean=0.25):
    """Splinters standing out of a break: thin blades of pale wood with ragged tips."""
    along = np.asarray(along, float) / np.linalg.norm(along)
    e1 = np.cross(along, [0.2, 0.3, 1.0]); e1 /= np.linalg.norm(e1)
    e2 = np.cross(along, e1)
    v, f, uv, at = [], [], [], 0
    for k in range(many):
        a = k * 2.4 + rng.random()
        d = radius * np.sqrt((k + 0.5) / many) * 0.94
        out = e1 * np.cos(a) + e2 * np.sin(a)
        side = np.cross(along, out)
        l = long * rng.uniform(0.35, 1.0) * (0.6 + 0.6 * d / radius)
        w, t = radius * rng.uniform(0.16, 0.34), radius * rng.uniform(0.07, 0.14)
        root = center + out * d - along * radius * 0.25
        way = along + out * rng.normal(0, lean) + side * rng.normal(0, lean)
        q = [root - side * w - out * t, root + side * w - out * t, root + side * w + out * t, root - side * w + out * t]
        m = root + way * l * 0.62
        q += [m - side * w * 0.62, m + side * w * 0.55, m + out * t * 0.7]
        q += [root + way * l + side * rng.normal(0, w * 0.5)]
        f += [(at + i, at + j, at + k_) for i, j, k_ in ((3, 2, 6), (3, 6, 4), (2, 1, 5), (2, 5, 6), (1, 0, 4), (1, 4, 5), (0, 3, 4), (4, 6, 7), (6, 5, 7), (5, 4, 7))]
        u0 = rng.uniform(0.0, 0.7)
        uv += [(u0, 1), (u0 + 0.2, 1), (u0 + 0.2, 1), (u0, 1), (u0, 0.4), (u0 + 0.2, 0.4), (u0 + 0.1, 0.4), (u0 + 0.1, 0.02)]
        v += q
        at += 8
    v, f = np.array(v), np.array(f)
    c = v.reshape(-1, 8, 3).mean(1)[f[:, 0] // 8]
    n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    wrong = np.einsum("ij,ij->i", n, v[f].mean(1) - c) < 0
    f[wrong] = f[wrong][:, ::-1]
    return Part(v, f, np.array(uv), "split", 25)


def torn_end(ring, along, rng, rough, uv_out=0.95):
    """Closes a broken end with ragged pale wood. `ring` is the last loop of bark."""
    c = ring.mean(0)
    along = np.asarray(along, float) / np.linalg.norm(along)
    n = len(ring)
    inner = c + (ring - c) * 0.55 + along * rng.uniform(-0.3, 1.0, n)[:, None] * rough
    a = np.arange(n) / n * 2 * PI
    v = np.concatenate([ring, inner, [c + along * rough * 0.2]])
    uv = np.concatenate([np.stack([np.full(n, uv_out), a / 6.3], 1), np.stack([np.full(n, 0.55), a / 6.3], 1), [(0.2, 0.5)]])
    f = []
    for j in range(n):
        k = (j + 1) % n
        f += [(j, k, n + k), (j, n + k, n + j), (n + j, n + k, 2 * n)]
    f = np.array(f)
    m = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]) @ along
    f[m < 0] = f[m < 0][:, ::-1]
    return Part(v, f, uv, "split", 25)


@prop("Limb")
def limb():
    """An oak snapped in a storm four studs up: the trunk stands at the left, and the top
    has come down across the path, still hanging by a strip, its far fork on the ground."""
    rng = np.random.default_rng(17)
    out = []
    # The standing trunk, spreading into roots. Its rim is torn, higher at the back.
    x0 = -10.55
    ys = [-0.6, 0.0, 0.35, 0.9, 1.7, 2.6, 3.4, 3.95]
    rs = [1.42, 1.18, 0.98, 0.86, 0.79, 0.76, 0.74, 0.73]
    sides = 30
    a = np.linspace(0, 2 * PI, sides + 1)
    P = np.zeros((len(ys), sides + 1, 3))
    rag = rng.uniform(-0.28, 0.35, sides); rag = np.append(rag, rag[0])
    for i, (y, r) in enumerate(zip(ys, rs)):
        root = np.exp(-(y + 0.3) / 0.45) if y > -0.3 else 1
        rr = r * (1 + 0.20 * root * np.cos(a * 5 + 0.7) + 0.05 * np.sin(a * 3 + y) + np.append(*(lambda q: (q, q[:1]))(rng.normal(0, 0.022, sides))))
        P[i] = np.stack([x0 + np.cos(a) * rr + 0.05 * y, np.full(sides + 1, y) + (rag - 0.35 * np.cos(a) if i == len(ys) - 1 else 0), np.sin(a) * rr], 1)
    v = np.array([0.0, 0.13, 0.21, 0.33, 0.5, 0.7, 0.87, 1.0])
    out.append(patch(P, np.stack(np.meshgrid((np.linspace(0, 2, sides + 1) + 1) % 2, v), -1) * 0 + np.stack(np.meshgrid(1 - np.abs(np.linspace(-1, 1, sides + 1)), v), -1), "bark", 70))
    top = P[-1][:-1]
    out.append(torn_end(top, X * 0.15 + Y, rng, 0.34))
    c = top.mean(0)
    out.append(shards(c + [-0.12, 0.05, 0], Y + X * -0.05, 0.66, 13, 1.25, rng, 0.10))
    # The fallen part. Its butt rests on the torn rim.
    points = [(-10.15, 4.36, 0.02), (-8.7, 4.46, 0.12), (-6.4, 4.48, 0.28), (-4.0, 4.33, 0.05), (-1.8, 4.26, -0.18), (0.6, 4.36, -0.05), (3.0, 4.42, 0.18), (5.6, 4.36, 0.02), (8.0, 4.20, -0.28), (9.3, 4.30, -0.50)]
    radius = [0.60, 0.53, 0.47, 0.42, 0.38, 0.335, 0.285, 0.225, 0.13, 0.05]
    main, path, r = branch(points, radius, 18, rng, 0.05, 2)
    out.append(main)
    first = main.v[:18]
    ahead = path[0] - path[1]
    out.append(torn_end(first, ahead, rng, 0.22))
    out.append(shards(path[0] - 0.05 * ahead, ahead + [0, 0.25, 0], 0.50, 11, 0.85, rng, 0.16))
    # Strips of bark and fibre that did not let go, from the rim over to the limb.
    for z, w in ((0.34, 0.15), (-0.30, 0.19), (0.02, 0.12)):
        q = np.array([(-10.95 + 0.2 * w, 3.7, z * 1.2), (-10.72, 4.45, z * 1.15), (-10.35, 4.78, z), (-9.8, 4.86, z * 0.85), (-9.2, 4.87, z * 0.6)])
        s = tube(q, [w, w, w * 0.9, w * 0.7, w * 0.3], 5, "split", crease=60, flat=0.35, frame=(0, 1, 0))
        s.uv = np.stack([s.uv[:, 1] * 0 + np.linspace(0.1, 0.5, len(s.uv)) % 0.6, s.uv[:, 0]], 1)
        out.append(s)
    at = lambda x: np.array([np.interp(x, path[:, 0], path[:, k]) for k in range(3)])
    thick = lambda x: float(np.interp(x, path[:, 0], r))
    # The fork that holds the far end up, well clear of the path.
    prop_ = [at(5.7), (6.5, 3.72, 0.42), (7.25, 2.35, 0.70), (7.75, 1.0, 0.86), (8.15, -0.05, 0.98)]
    out.append(branch(prop_, [0.19, 0.165, 0.135, 0.10, 0.05], 8, rng, 0.05, 2, wide=0.5)[0])
    out.append(branch([(7.25, 2.35, 0.70), (8.0, 1.9, 0.35), (8.8, 0.9, 0.2), (9.3, 0.0, 0.1)], [0.10, 0.08, 0.055, 0.02], 6, rng, 0.05, 1, wide=0.35)[0])
    # Side branches: up and out, never down over the path. (from x, direction, length, thickness)
    ends = []
    for x, way, long, fat in ((-7.6, (0.55, 0.75, 0.75), 2.3, 0.20), (-5.3, (0.70, 0.45, -0.85), 2.5, 0.19), (-3.0, (0.75, 0.70, 0.50), 2.1, 0.16), (-0.9, (0.80, 0.25, -0.80), 2.3, 0.16), (1.2, (0.75, 0.75, 0.55), 1.9, 0.14), (3.2, (0.85, 0.40, -0.65), 2.0, 0.12), (4.7, (0.80, 0.55, 0.65), 1.8, 0.11), (6.4, (0.9, 0.5, -0.45), 1.7, 0.10), (7.6, (0.9, 0.35, 0.6), 1.4, 0.07)):
        way = np.array(way) / np.linalg.norm(way)
        a = at(x)
        bow = np.array([rng.normal(0, 0.10), 0.14, rng.normal(0, 0.10)])
        q = [a, a + way * long * 0.45 + bow * long * 0.5, a + way * long + bow * long * 0.55]
        side, p, _ = branch(q, [fat, fat * 0.68, fat * 0.20], 7, rng, 0.06, 2, rng.random(), wide=0.35)
        out.append(side)
        ends.append((p, fat))
    # Twigs.
    for p, fat in ends:
        for t in (0.42, 0.68, 0.95):
            i = t * (len(p) - 1)
            a = p[int(i)] + (p[min(int(i) + 1, len(p) - 1)] - p[int(i)]) * (i % 1)
            way = (p[-1] - p[0]) / np.linalg.norm(p[-1] - p[0]) * 0.8 + rng.normal(0, 0.55, 3)
            way[1] = abs(way[1]) * 0.7 + 0.05
            way /= np.linalg.norm(way)
            l = rng.uniform(0.6, 1.05)
            q = [a, a + way * l * 0.5 + rng.normal(0, 0.05, 3), a + way * l + [0, 0.10 * l, 0] + rng.normal(0, 0.08, 3)]
            w = tube(q, [fat * 0.30, fat * 0.20, 0.008], 4, "bark", crease=90, caps=False)
            w.uv = np.stack([w.uv[:, 1] * 0 + 0.3 + 0.1 * (np.arange(len(w.uv)) % 5) / 4, w.uv[:, 0]], 1)
            out.append(w)
    # Snapped stubs with pale ends.
    for x, way, long, fat in ((-9.0, (0.1, 0.9, -0.5), 0.55, 0.17), (-4.2, (0.2, 1.0, 0.35), 0.42, 0.13), (2.2, (0.3, 0.8, -0.6), 0.36, 0.10)):
        way = np.array(way) / np.linalg.norm(way)
        a = at(x) + way * thick(x) * 0.6
        s, p, _ = branch([a, a + way * long], [fat * 1.15, fat], 7, rng, 0.05, 2, rng.random(), wide=0.35)
        out.append(s)
        out.append(torn_end(s.v[-8:-1], way, rng, 0.06))
        out.append(shards(p[-1], way, fat * 0.8, 3, 0.28, rng, 0.2))
    # Chips where it came down.
    for k in range(6):
        b = shards(np.zeros(3), X, 0.16, 1, 0.5, rng, 0.1)
        out.append(b.put((-9.3 + rng.normal(0, 0.5), 0.05, rng.normal(0, 0.9)), spin(y=rng.random() * 360)))
    return out


# ---------------------------------------------------------------- what you can bump into
def block(at, size, turn=None): return ("Block", np.array(size, float), np.array(at, float), np.eye(3) if turn is None else turn)


def ball(at, wide): return ("Ball", np.full(3, float(wide)), np.array(at, float), np.eye(3))


def rod(a, b, wide):
    """A cylinder from a to b. Roblox's run along their own x."""
    a, b = np.array(a, float), np.array(b, float)
    x = (b - a) / np.linalg.norm(b - a)
    y = np.cross(Z if abs(x[2]) < 0.9 else Y, x); y /= np.linalg.norm(y)
    return ("Cylinder", np.array([np.linalg.norm(b - a), wide, wide]), (a + b) / 2, np.stack([x, y, np.cross(x, y)], 1))


def placed(shapes, move=(0, 0, 0), turn=np.eye(3), scale=1.0):
    return [(k, s * scale, turn @ (p * scale) + move, turn @ r) for k, s, p, r in shapes]


def cart_solids():
    """A cart standing up: the body in steps as it widens, lid, handle and wheels."""
    out = [block((0, 0.50, -0.11), (1.62, 0.78, 1.60)), block((0, 1.30, -0.06), (1.76, 0.82, 1.84)), block((0, 2.05, -0.02), (1.94, 0.68, 2.06)), block((0, 2.72, 0), (2.10, 0.66, 2.24))]
    return out + [rod((s * 0.82, 0.40, 0.70), (s * 0.98, 0.40, 0.70), 0.80) for s in (-1, 1)] + [rod((-0.80, 3.05, 1.42), (0.80, 3.05, 1.42), 0.15)]


def shapes():
    s = {}
    W, R = 4.1 * IN, 13 * IN
    def tire_solids(c, way, down=0.0):
        """The tread, and a smaller, fatter one for the sidewalls."""
        c, way = np.array(c, float), np.array(way, float)
        return [rod(c - way * W * 0.84, c + way * W * 0.84, R * 1.95), rod(c - way * (W * 1.08 - down), c + way * W * 1.08, R * 1.74)]
    a = np.radians(66)
    lean = spin(0, 14, 0) @ spin(0, 0, 66) @ Y
    s["Tires"] = tire_solids((-0.42, W * 1.09, 0.02), Y) + tire_solids((-0.36, W * 3.27 - 0.03, -0.05), Y) + tire_solids((1.12, R * np.sin(a) + W * 1.09 * np.cos(a) - 0.02, 0.10), lean)
    s["TireStack"], y = [], W * 1.09
    for k, (x, z) in enumerate(((0.03, 0.02), (-0.07, 0.05), (0.09, -0.04), (-0.02, -0.08), (0.12, 0.05))):
        s["TireStack"] += tire_solids((x, y, z), spin(0, 0, [0, 0.8, -1.2, 1.0, -2.2][k]) @ Y)
        y += W * 2.18 - 0.035
    # A bag is a squat drum with a dome on it.
    sack = [rod((0, 0.03, 0), (0, 0.66, 0), 1.62), rod((0, 0.60, 0), (0, 0.96, 0), 1.16), rod((0, 0.9, 0), (0, 1.25, 0), 0.40)]
    s["Bags"] = placed(sack, (-0.86, -0.03, 0.12), spin(y=25), 0.98) + placed(sack, (0.86, -0.03, 0.18), spin(y=200), 0.96) + placed(sack[:1], (0.02, -0.03, -0.80), spin(y=80), 0.92) + placed(sack, (-0.02, 0.80, -0.06), spin(8, 130, -7), 0.80) + placed(sack[:2], (1.24, 0.14, -0.78), spin(4, 260, -16), 0.66)
    s["Trash"] = cart_solids() + [block((0, 3.19, -0.02), (2.20, 0.34, 2.36))]
    s["Recycling"] = s["Trash"]
    turn = spin(y=-38) @ spin(z=-92.2)
    mouth = np.array([-1.40, 1.06, -1.56]) + turn @ [0, 3.06, 0]
    ahead = np.array([np.cos(np.radians(38)), 0, np.sin(np.radians(38))])
    left = np.array([-ahead[2], 0, ahead[0]])
    spot = lambda f, l, y: mouth * [1, 0, 1] + ahead * f + left * l + [0, y, 0]
    g = ahead * 0.8 + left * 0.62
    flat = spin(y=np.degrees(np.arctan2(-g[0], -g[2])))
    cart = cart_solids()
    s["TippedTrash"] = placed(cart[:5] + cart[6:7], (-1.40, 1.06, -1.56), turn) + [block(spot(-0.06, 0.95, 0.24) + flat @ [0, 0, -1.2], (2.1, 0.34, 2.2), flat), ball(spot(0.10, -0.35, 0.45), 0.9), ball(spot(0.92, 0.52, 0.5), 0.42), block(spot(0.72, -1.22, 0.07), (0.98, 0.12, 0.98), spin(1, 30, 1.5)), block(spot(0.36, -1.46, 0.42), (0.98, 0.05, 0.98), spin(1, 30, 1.5) @ spin(x=48))]
    s["Boxes"] = [block((-0.80, 0.68, 0.02), (1.86, 1.36, 1.42), spin(y=5)), block((-0.86, 1.79, -0.04), (1.36, 0.92, 1.06), spin(0, -17, 1)), block((1.10, 0.60, 0.12), (1.42, 1.20, 1.30), spin(y=-19))]
    turn = spin(y=-19)
    for hinge, deep, way, at in (((0, 1.20, 0.64), 0.62, 180, -62), ((0.70, 1.20, 0), 0.60, -90, -30), ((-0.70, 1.20, 0), 0.60, 90, 24), ((0, 1.20, -0.64), 0.62, 0, -38)):
        r = turn @ spin(y=way) @ spin(x=at)
        s["Boxes"].append(block(np.array([1.10, 0, 0.12]) + turn @ np.array(hinge) + r @ [0, 0, -deep / 2], (1.32, 0.06, deep), r))
    d = 9.5 * IN
    lift = lambda y: y - 0.10 + np.sqrt((d / 2 + 0.040) ** 2 - 0.235 ** 2)
    row = lambda y, i, j: rod((-2.28 + 0.76 * i - 0.30, lift(y), 0), (-2.28 + 0.76 * j + 0.30, lift(y), 0), 0.59)
    s["BallRack"] = [row(0.62, 0, 3), row(0.62, 5, 6), row(1.50, 0, 3), row(1.50, 5, 6), ball((0.62, d / 2, 0.86), d)]
    s["BallRack"] += [block((0, y, 0), (5.80, 0.10, 0.46)) for y in (0.52, 1.40)]
    for x in (-2.93, 2.93): s["BallRack"] += [rod((x, 0.02, 0.63), (x, 1.95, 0.36), 0.13), rod((x, 0.02, -0.63), (x, 1.95, -0.36), 0.13)]
    s["Barrier"] = []
    tip = np.degrees(np.arctan2(0.50, 1.9))
    for n, side in enumerate((-1, 1)):
        t, m = spin(y=side * 1.2), np.array([side * 3.03, 0, side * 0.07])
        one = [block((0, 1.58, 0), (5.70, 0.56, 0.30)), block((0, 0.80, 0.42), (5.80, 0.60, 0.09), spin(x=-tip)), block((0, 0.80, -0.42), (5.80, 0.60, 0.09), spin(x=tip)), rod((side * 2.15, 2.105, -0.12), (side * 2.15, 2.105, 0.12), 0.58)]
        one += [block((-side * 2.40, 0.31, 0.04), (0.74, 0.36, 1.20), spin(y=6 - 14 * n)), block((side * 2.42, 0.31, -0.06), (0.74, 0.36, 1.20), spin(y=4 + 10 * n))]
        s["Barrier"] += placed(one, m, t)
    cone_ = [block((0, 0.045, 0), (1.05, 0.09, 1.05)), rod((0, 0.09, 0), (0, 0.75, 0), 0.68), rod((0, 0.75, 0), (0, 1.40, 0), 0.51), rod((0, 1.40, 0), (0, 2.13, 0), 0.33)]
    fall = np.degrees(np.arctan2(0.535 - 0.11, 2.1))
    r = spin(y=28) @ spin(z=-90 - fall)
    s["Cones"] = placed(cone_, (-1.53, 0, -0.10), spin(y=12)) + placed(cone_, (-0.29, 0, 0.22), spin(y=-24) @ spin(z=-1.5)) + placed(cone_, (0.57, 0.535 * np.cos(np.radians(fall)), -0.30), r)
    way = spin(y=-24)
    barrow = [block((0.05, 1.77, 0), (2.44, 0.40, 1.74)), block((-0.04, 1.36, 0), (1.72, 0.46, 1.26)), rod((1.52, 0.60, -0.15), (1.52, 0.60, 0.15), 1.20)]
    for k in (-1, 1): barrow += [rod((1.60, 0.66, k * 0.21), (-2.50, 1.735, k * 0.795), 0.13), rod((-0.13, 0.96, k * 0.44), (-0.24, 0.02, k * 0.46), 0.10), rod((-1.09, 1.30, k * 0.60), (-1.02, 0.02, k * 0.60), 0.10), rod((-1.02, 0.035, k * 0.60), (-0.24, 0.035, k * 0.46), 0.09)]
    s["Wheelbarrow"] = placed(barrow, (0.12, 0, 0), way)
    s["Drum"] = [rod((0, 0, 0), (0, 0.21, 0), 2.22), rod((0, 0.21, 0), (0, 1.30, 0), 1.66), rod((0, 1.30, 0), (0, 2.68, 0), 1.55), block((0, 2.79, 0), (0.36, 0.30, 0.24), spin(y=8)), rod(np.array([0, 3.19, 0]) + spin(y=8) @ [0, 0, -0.12], np.array([0, 3.19, 0]) + spin(y=8) @ [0, 0, 0.12], 0.58)]
    s["Birdbath"] = [rod((0, 0, 0), (0, 0.24, 0), 2.04), rod((0, 0.24, 0), (0, 0.42, 0), 1.60), rod((0, 0.42, 0), (0, 0.90, 0), 0.86), rod((0, 0.90, 0), (0, 2.34, 0), 0.72), rod((0, 2.34, 0), (0, 2.56, 0), 1.24), rod((0, 2.56, 0), (0, 2.78, 0), 1.98), rod((0, 2.78, 0), (0, 3.08, 0), 2.68)]
    top = 2.18
    s["Grill"] = [rod((0, top - 0.44, 0), (0, top + 0.30, 0), 1.74), rod((0, top + 0.30, 0), (0, top + 0.56, 0), 1.40), rod((0, top - 0.66, 0), (0, top - 0.44, 0), 1.12), rod((-0.30, top + 0.86, 0.62), (0.30, top + 0.86, 0.62), 0.12), rod((0, 1.14, 0), (0, 1.52, 0), 0.56), rod((-1.03, top - 0.12, 0), (1.03, top - 0.12, 0), 0.40)]
    for sx in (-1, 1):
        for sz in (-1, 1): s["Grill"].append(rod((sx * 0.50, top - 0.52, sz * 0.42), (sx * 0.70, 0.30 if sz < 0 else 0.0, sz * 0.62), 0.12))
        s["Grill"].append(rod((sx * 0.73, 0.28, -0.62), (sx * 0.85, 0.28, -0.62), 0.56))
    s["Cart"] = [block((0.01, 2.46, -0.24), (1.50, 0.78, 2.62), spin(x=-2)), block((0, 1.90, -0.18), (1.32, 0.40, 2.36), spin(x=-6)), rod((-0.86, 3.02, 1.46), (0.90, 3.02, 1.46), 0.15), block((0, 0.51, -0.12), (1.22, 0.08, 2.06))]
    for k in (-1, 1): s["Cart"] += [rod((k * 0.83, 3.0, 1.42), (k * 0.78, 1.7, 1.08), 0.12), rod((k * 0.79, 1.7, 1.08), (k * 0.77, 0.10, 0.95), 0.12), rod((k * 0.50, 0.19, -1.18) - np.array([0.05, 0, 0]), (k * 0.50 + 0.05, 0.19, -1.18), 0.36)]
    s["Mower"] = [block((0, 1.62, -1.50), (1.46, 1.06, 2.32)), block((0, 1.72, -0.12), (1.20, 1.36, 0.50)), block((0, 1.58, 1.58), (2.56, 0.28, 1.82)), block((0, 2.02, 1.18), (1.34, 0.30, 1.10)), block((0, 2.56, 1.70), (1.24, 0.98, 0.26), spin(x=10)),
                  rod((0, 2.36, 0.0), (0, 2.86, 0.36), 0.16), rod(np.array([0, 2.87, 0.36]) - spin(x=38) @ Y * 0.05, np.array([0, 2.87, 0.36]) + spin(x=38) @ Y * 0.06, 1.08), block((0.05, 0.62, 0.06), (2.80, 0.74, 1.40))]
    for k in (-1, 1): s["Mower"] += [rod((k * 0.76, 0.57, -1.95), (k * 1.19, 0.57, -1.95), 1.12), rod((k * 0.74, 0.76, 1.60), (k * 1.32, 0.76, 1.60), 1.50)]
    droop = 0.05 / 144
    s["GatePost"] = [block((-6.6, 0.19, 0), (1.75, 0.38, 1.75)), block((-6.6, 2.06, 0), (1.26, 3.40, 1.26)), block((-5.60, 3.56, 0), (0.62, 0.66, 0.28)), block((0.55, 3.68, 0), (12.0, 0.40, 0.14), spin(z=-0.24))]
    s["TapePosts"] = []
    for x, t in ((-6, spin(y=10) @ spin(z=0.8)), (6, spin(y=100) @ spin(x=1.2))): s["TapePosts"] += placed([rod((0, 0, 0), (0, 0.10, 0), 1.22), rod((0, 0.10, 0), (0, 4.98, 0), 0.31)], (x, 0, 0), t)
    path = [(-10.3, 4.36, 0.02, 1.12), (-8.7, 4.46, 0.12, 1.02), (-6.4, 4.48, 0.28, 0.90), (-4.0, 4.33, 0.05, 0.78), (-1.8, 4.26, -0.18, 0.72), (0.6, 4.36, -0.05, 0.63), (3.0, 4.42, 0.18, 0.52), (5.6, 4.36, 0.02, 0.38), (8.0, 4.20, -0.28, 0.2)]
    s["Limb"] = [rod((-10.55, -0.05, 0), (-10.5, 0.60, 0), 2.05), rod((-10.52, 0.60, 0), (-10.37, 4.05, 0), 1.50)]
    s["Limb"] += [rod(path[i][:3], path[j][:3], (path[i][3] + path[j][3]) / 2) for i, j in ((0, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 7), (7, 8))]
    s["Limb"] += [rod((5.75, 4.30, 0.02), (6.5, 3.72, 0.42), 0.34), rod((6.5, 3.72, 0.42), (7.25, 2.35, 0.70), 0.30), rod((7.25, 2.35, 0.70), (8.10, 0.0, 0.96), 0.19)]
    # The older ones, from town.py.
    s["Cooler"] = [block((0, 0.65, 0), (2.66, 1.30, 1.76)), block((0, 1.46, 0), (2.84, 0.34, 1.92))] + [block((k * 1.48, 0.95, 0), (0.24, 0.16, 0.92)) for k in (-1, 1)]
    s["Bench"] = [block((0, 1.42, 0.01), (6.20, 0.14, 1.62)), block((0, 2.40, 1.015), (6.20, 1.24, 0.13), spin(x=12.4))]
    for x in (-2.6, 0, 2.6): s["Bench"] += [rod((x, 0, -0.60), (x, 1.36, -0.62), 0.18), rod((x, 0, 0.92), (x, 1.36, 0.76), 0.18), rod((x, 2.09, -0.60), (x, 2.13, 0.92), 0.14)]
    s["Log"] = [rod((a, 0.95 + 0.05 * np.sin((a + b) / 2), 0.05), (b, 0.95 + 0.05 * np.sin((a + b) / 2), 0.05), 1.92 - 0.04 * (a + b) / 2) for a, b in ((-6.1, -2.0), (-2.0, 2.0), (2.0, 6.1))]
    s["Log"] += [rod((x, 0.95, 0), (x + 0.2, 0.95 + 1.5 * np.sin(a), 1.5 * np.cos(a)), 0.36) for x, a in ((-3.4, 1.2), (1.8, 1.75), (4.4, 0.5))]
    s["Goose"] = [rod((0, 1.32, -0.85), (0, 1.33, 0.75), 1.10), rod((0, 1.42, 0.75), (0, 1.55, 1.50), 0.46), rod((0, 1.36, -1.18), (0, 1.34, -0.85), 0.66), rod((0, 1.45, -1.00), (0, 2.25, -1.28), 0.40), rod((0, 2.25, -1.28), (0, 2.90, -1.44), 0.36), ball((0, 2.98, -1.62), 0.40), rod((0, 2.97, -1.80), (0, 2.92, -2.22), 0.14)]
    return s


class Fit:
    """How well some solids follow a model: how much of its outline they cover, and how far
    they stick out past it, looking from many sides."""
    ways = [(0, 0, 1), (1, 0, 0), (0, 1, 0), (1, 0, 1), (1, 0, -1), (0, 1, 1), (0, 1, -1), (1, 1, 0), (1, -1, 0), (1, 1, 1), (1, 1, -1), (1, -1, 1), (-1, 1, 1)]
    k = np.arange(200) + 0.5
    lift, turn = 1 - 2 * k / 200, k * PI * (3 - 5 ** 0.5)
    g = np.stack(np.meshgrid(*[np.linspace(-0.5, 0.5, 7)] * 3), -1).reshape(-1, 3)
    skins = {
        "Block": g[np.abs(g).max(1) > 0.499],
        "Ball": np.stack([np.cos(turn) * np.sqrt(1 - lift ** 2), lift, np.sin(turn) * np.sqrt(1 - lift ** 2)], 1) / 2,
        "Cylinder": np.array([(x, np.cos(t) * r, np.sin(t) * r) for x in np.linspace(-0.5, 0.5, 7) for t in np.linspace(0, 2 * PI, 25)[:-1] for r in ((0.5,) if abs(x) < 0.499 else (0.25, 0.5))]),
    }

    def __init__(self, v, f, unit=0.025):
        from scipy.ndimage import distance_transform_edt
        self.unit, self.views, self.top = unit, [], v[:, 1].max()
        for d in self.ways:
            d = np.array(d) / np.linalg.norm(d)
            e = np.cross(Y if abs(d[1]) < 0.9 else Z, d); e /= np.linalg.norm(e)
            frame = np.stack([e, np.cross(d, e)], 1)
            p = v @ frame
            lo = p.min(0) - 0.8
            size = np.ceil((p.max(0) + 0.8 - lo) / unit).astype(int)
            im = Image.new("L", tuple(int(x) for x in size))
            draw = ImageDraw.Draw(im)
            for tri in ((p - lo) / unit)[f]: draw.polygon([tuple(q) for q in tri], fill=1, outline=1)
            solid = np.asarray(im) > 0
            self.views.append((frame, lo, solid, distance_transform_edt(~solid) * unit, im.size))

    def points(self, one):
        kind, size, at, turn = one
        return (self.skins[kind] * size) @ turn.T + at

    def sticks(self, one):
        q, worst = self.points(one), 0
        for frame, lo, _, far, size in self.views:
            i = np.clip(((q @ frame - lo) / self.unit).astype(int), 0, np.array(size) - 1)
            worst = max(worst, far[i[:, 1], i[:, 0]].max())
        return worst

    def mask(self, one, view):
        from scipy.spatial import ConvexHull
        frame, lo, _, _, size = self.views[view]
        g = (self.points(one) @ frame - lo) / self.unit
        im = Image.new("L", size)
        ImageDraw.Draw(im).polygon([tuple(x) for x in g[ConvexHull(g).vertices]], fill=1, outline=1)
        return np.asarray(im)

    def cover(self, solids, view=0, thin=0.0):
        """`thin`: leave out of the outline whatever is thinner than this, such as wire and twigs."""
        from scipy.ndimage import distance_transform_edt
        both = sum(self.mask(one, view).astype(int) for one in solids) > 0
        solid = self.views[view][2]
        if thin:
            r = thin / 2 / self.unit
            solid = solid & (distance_transform_edt(distance_transform_edt(solid) <= r) <= r)
        return (both & solid).sum() / solid.sum()

    def better(self, solids, tries, seed=1, most=0.07):
        """Nudges each solid about until it fills as much as it can without sticking out."""
        rng = np.random.default_rng(seed)
        solids = list(solids)
        masks = [[self.mask(one, view).astype(int) for one in solids] for view in range(3)]
        total = [sum(m) for m in masks]
        area = [self.views[view][2].sum() for view in range(3)]
        for k in list(range(len(solids))) * 2:
            rest_ = [total[view] - masks[view][k] for view in range(3)]
            def score(one):
                far = self.sticks(one)
                m = [self.mask(one, view) for view in range(3)]
                fills = [(((rest_[view] + m[view]) > 0) & self.views[view][2]).sum() / area[view] for view in range(3)]
                return fills[0] + 0.4 * fills[1] + 0.4 * fills[2] - 10 * max(far - most, self.points(one)[:, 1].max() - self.top, 0), m
            best, m = score(solids[k])
            for i in range(tries // 2):
                kind, size, at, turn = solids[k]
                step_ = 0.10 * (1 - i / (tries / 2)) + 0.012
                grow = rng.normal(0, step_, 3)
                if kind == "Cylinder": grow[2] = grow[1]
                if kind == "Ball": grow[:] = grow[0]
                new = (kind, np.maximum(size + grow, 0.05), at + rng.normal(0, step_ / 2, 3), turn)
                got, mm = score(new)
                if got > best: best, m, solids[k] = got, mm, new
            for view in range(3):
                masks[view][k] = m[view].astype(int)
                total[view] = rest_[view] + masks[view][k]
        return solids


# Lumpy or spindly ones, which need a little more slack to be followed with so few solids.
LOOSE = {**dict.fromkeys(("Bags", "BallRack", "Cart", "Limb"), 0.10), **dict.fromkeys(("Barrier", "Grill", "Mower", "Wheelbarrow", "TippedTrash"), 0.085)}


def write_shapes():
    import json
    import struct
    def read(path):
        raw = open(path + ".glb", "rb").read()
        n = struct.unpack("<I", raw[12:16])[0]
        book, rest = json.loads(raw[20:20 + n]), raw[28 + n:]
        got = {}
        for mesh, info in zip(book["meshes"], json.load(open(path + ".json"))):
            one = mesh["primitives"][0]
            def grab(k, kind, wide):
                a = book["accessors"][k]; b = book["bufferViews"][a["bufferView"]]
                return np.frombuffer(rest, kind, a["count"] * wide, b["byteOffset"]).reshape(-1, wide)
            got.setdefault(info["Group"], []).append((info["Name"], grab(one["attributes"]["POSITION"], "<f4", 3) - info["Shift"], grab(one["indices"], "<u4", 1).reshape(-1, 3)))
        return got
    models = {**{k: m for k, m in read(os.path.join(OUT, "..", "out", "town")).items() if k in ("Cooler", "Bench", "Log", "Goose")}, **read(OUT + "/props")}
    models["Goose"] = [m for m in models["Goose"] if m[0] not in ("Wings", "Legs")]
    every = shapes()
    tries = 240
    text = ["--!strict", "-- What you can really bump into on each obstacle: a few plain solids that follow the", "-- detailed model closely. Made by models/props.py; change them there.", "-- Kind, size, and where it is on the model (feet at y = 0, front facing -Z). A", "-- cylinder lies along its own X, as in Roblox.", "",
            "export type Solid = { any }", "", "local Shapes: { [string]: { Solid } } = {"]
    for name, solids in every.items():
        at, v, f = 0, [], []
        for _, a, b in models[name]:
            v.append(a); f.append(b + at); at += len(a)
        v, f = np.concatenate(v).astype(float), np.concatenate(f)
        fit = Fit(v, f)
        solids = [(k, s, p, r) for k, s, p, r in fit.better(solids, tries, most=LOOSE.get(name, 0.07))]
        worst = [fit.sticks(one) for one in solids]
        assert 2 <= len(solids) <= 12, name
        print("%-12s %2d solids  covers %3.0f%% front (%3.0f%% without thin bits) %3.0f%% side %3.0f%% top  sticks out %.2f  " % ((name, len(solids)) + tuple(fit.cover(solids, *how) * 100 for how in ((0,), (0, 0.2), (1,), (2,))) + (max(worst),)), " ".join("%.2f" % w for w in worst), flush=True)
        text.append("\t%s = {" % name)
        n = lambda x: ("%.2f" % x).rstrip("0").rstrip(".").replace("-0", "0") if abs(x) < 0.005 else ("%.2f" % x).rstrip("0").rstrip(".")
        for kind, size, p, r in solids:
            a, b, c = np.arctan2(-r[1, 2], r[2, 2]), np.arcsin(np.clip(r[0, 2], -1, 1)), np.arctan2(-r[0, 1], r[0, 0])
            place = "CFrame.new(%s)" % ", ".join(n(x) for x in p)
            if max(abs(a), abs(b), abs(c)) > 1e-3: place += " * CFrame.Angles(%s)" % ", ".join(("%.3f" % x).rstrip("0").rstrip(".") if abs(x) > 5e-4 else "0" for x in (a, b, c))
            text.append('\t\t{ "%s", Vector3.new(%s), %s },' % (kind, ", ".join(n(x) for x in size), place))
        text.append("\t},")
    text += ["}", "", "return Shapes", ""]
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src", "shared", "Shapes.luau")
    open(path, "w").write("\n".join(text))




# ---------------------------------------------------------------- light
def lit(groups):
    """Works out the light on every part. Gives a picture of it for each sheet, and for
    parts on ramp skins, a number for each corner (left in part.light)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.render.threads_mode, scene.render.threads = "FIXED", 3
    white = bpy.data.materials.new("white")
    white.use_nodes = True
    tree = white.node_tree
    tree.nodes.clear()
    end, diffuse = tree.nodes.new("ShaderNodeOutputMaterial"), tree.nodes.new("ShaderNodeBsdfDiffuse")
    diffuse.inputs[0].default_value = (0.62, 0.62, 0.62, 1)
    tree.links.new(diffuse.outputs[0], end.inputs[0])
    target = tree.nodes.new("ShaderNodeTexImage")
    tree.nodes.active = target
    # A sky that is brightest overhead.
    world = bpy.data.worlds.new("sky")
    scene.world = world
    world.use_nodes = True
    w = world.node_tree
    w.nodes.clear()
    out, back = w.nodes.new("ShaderNodeOutputWorld"), w.nodes.new("ShaderNodeBackground")
    w.links.new(back.outputs[0], out.inputs[0])
    where, split, ramp = w.nodes.new("ShaderNodeTexCoord"), w.nodes.new("ShaderNodeSeparateXYZ"), w.nodes.new("ShaderNodeMapRange")
    w.links.new(where.outputs["Generated"], split.inputs[0])
    w.links.new(split.outputs["Z"], ramp.inputs["Value"])
    ramp.inputs["From Min"].default_value, ramp.inputs["From Max"].default_value = -0.2, 1
    ramp.inputs["To Min"].default_value, ramp.inputs["To Max"].default_value = 0.62, 1.18
    bright = w.links.new(ramp.outputs[0], back.inputs[1])

    half = SIZE // 2
    images = [bpy.data.images.new("light%d" % s, half, half, float_buffer=True) for s in range(3)]

    def mesh(name, parts, offs, *more):
        at, v, f, uv, n = 0, [], [], [], []
        for p, off, *which in zip(parts, offs, *more):
            v.append(p.v + off); f.append((p.f if not which or which[0] is None else p.f[which[0]]) + at); n.append(p.n); at += len(p.v)
            uv.append(SKINS[p.skin].place(p.uv) if p.skin else np.zeros((len(p.v), 2)))
        v, f, uv, n = map(np.concatenate, (v, f, uv, n))
        m = bpy.data.meshes.new(name)
        m.from_pydata(np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1).tolist(), [], f.tolist())
        layer = m.uv_layers.new(name="uv")
        flat = np.stack([uv[:, 0], 1 - uv[:, 1]], 1)
        loops = np.zeros(len(m.loops), int); m.loops.foreach_get("vertex_index", loops)
        layer.data.foreach_set("uv", flat[loops].reshape(-1))
        m.normals_split_custom_set_from_vertices(np.stack([n[:, 0], -n[:, 2], n[:, 1]], 1).tolist())
        m.materials.append(white)
        o = bpy.data.objects.new(name, m)
        scene.collection.objects.link(o)
        return o

    taken = np.zeros((3, half, half), bool)
    for flat in (True, False):
        for o in list(scene.collection.objects): bpy.data.objects.remove(o)
        back.inputs[1].default_value = 1.0
        if flat: w.links.remove(bright)
        else: bright = w.links.new(ramp.outputs[0], back.inputs[1])
        own, ramps, rest = [[], [], []], [], []
        for g, (_, parts) in enumerate(groups):
            off = np.array([(g % 6) * 30.0, 0, (g // 6) * 30.0])
            for p in parts:
                s = SKINS.get(p.skin)
                if s is not None and s.ramp:
                    if not flat: ramps.append((p, off))
                    else: rest.append((p, off, None))
                    continue
                if s is not None and s.flat == flat:
                    # The first to use a spot of the picture decides how it is lit.
                    m = Image.new("L", (half, half)); d = ImageDraw.Draw(m)
                    for tri in SKINS[p.skin].place(p.uv)[p.f] * half: d.polygon([tuple(q) for q in tri], fill=1)
                    m = np.asarray(m) > 0
                    if m.any() and (taken[s.sheet] & m).sum() < 0.4 * m.sum():
                        taken[s.sheet] |= m
                        own[s.sheet].append((p, off, None if p.second is None else ~p.second))
                        if p.second is not None: rest.append((p, off, p.second))
                        continue
                rest.append((p, off, None))
        objects = [mesh("own%d" % s, *zip(*own[s])) if own[s] else None for s in range(3)]
        spots = mesh("ramps", *zip(*ramps)) if ramps else None
        if rest: mesh("rest", *zip(*rest))
        if not flat:
            m = bpy.data.meshes.new("ground")
            m.from_pydata([(-50, 60, -0.02), (250, 60, -0.02), (250, -250, -0.02), (-50, -250, -0.02)], [], [(0, 3, 2, 1)])
            m.materials.append(white)
            scene.collection.objects.link(bpy.data.objects.new("ground", m))
        bake = scene.render.bake
        bake.use_pass_direct = bake.use_pass_indirect = True
        bake.use_pass_color = False
        scene.cycles.max_bounces = 3

        def go(o, **how):
            bpy.ops.object.select_all(action="DESELECT")
            o.select_set(True)
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, use_clear=False, margin=3, **how)

        scene.cycles.samples = 48
        for s, o in enumerate(objects):
            if o:
                target.image = images[s]
                go(o)
        if spots:
            scene.cycles.samples = 64
            layer = spots.data.color_attributes.new("light", "FLOAT_COLOR", "POINT")
            spots.data.color_attributes.active_color = layer
            go(spots, target="VERTEX_COLORS")
            got = np.zeros(len(spots.data.vertices) * 4, np.float32)
            layer.data.foreach_get("color", got)
            got, at = got.reshape(-1, 4)[:, 0].astype(float), 0
            for p, _ in ramps:
                p.light = got[at:at + len(p.v)]
                at += len(p.v)
    lights = []
    for s in range(3):
        a = np.zeros(half * half * 4, np.float32)
        images[s].pixels.foreach_get(a)
        a = a.reshape(half, half, 4)[::-1, :, 0].astype(float)
        on = taken[s].astype(float)
        a = np.where(taken[s], a, 0)
        soft = gaussian_filter(a, 0.9) / np.maximum(gaussian_filter(on, 0.9), 1e-3)
        wide = gaussian_filter(a, 4) / np.maximum(gaussian_filter(on, 4), 1e-3)
        a = np.where(gaussian_filter(on, 0.9) > 0.15, soft, np.where(gaussian_filter(on, 4) > 0.01, wide, 0.8))
        lights.append(np.clip(np.asarray(Image.fromarray(a.astype(np.float32)).resize((SIZE, SIZE), Image.BICUBIC)), 0, 1.4))
    return lights


def shade(light):
    """From light to how much of its color a spot keeps."""
    return np.clip(0.16 + 0.88 * np.clip(light, 0, 1.2) ** 0.75, 0.12, 1.08)


def main():
    lay_out()
    names = [n for n in PROPS if not WANT or n in WANT]
    groups = [("stage", make()) for make in STAGE] + [(n, PROPS[n]()) for n in names]
    for name, parts in groups:
        for p in parts:
            p.v, p.f, p.n, old = normals(p.v, p.f, p.crease)
            p.uv = p.uv[old]
        if name != "stage":
            v = np.concatenate([p.v for p in parts])
            print("%-12s %5d triangles  x %.2f..%.2f  y %.2f..%.2f  z %.2f..%.2f" % ((name, sum(len(p.f) for p in parts)) + tuple(x for a in range(3) for x in (v[:, a].min(), v[:, a].max()))))
    lights = lit(groups)
    used = {p.skin for _, parts in groups for p in parts}
    sheets = []
    for s in range(3):
        sheet = np.full((SIZE, SIZE, 3), 0.35)
        for k in SKINS.values():
            if k.sheet != s or k.name not in used: continue
            color = np.clip(np.broadcast_to(np.asarray(k.paint(), float), (k.h, k.w, 3)), 0, 1)
            if k.ramp:
                color = color * np.linspace(0.13, 1.06, k.h)[:, None, None]
            else:
                color = color * shade(lights[s][k.y:k.y + k.h, k.x:k.x + k.w])[..., None]
            wide = np.pad(color, ((4, 4), (4, 4), (0, 0)), mode="edge")
            sheet[k.y - 4:k.y + k.h + 4, k.x - 4:k.x + k.w + 4] = wide
        im = Image.fromarray((np.clip(sheet, 0, 1) * 255 + 0.5).astype(np.uint8))
        sheets.append(im)
        os.makedirs(OUT + "/look", exist_ok=True)
        im.save(OUT + "/look/props-%d.png" % (s + 1))
    pieces = []
    for name, parts in groups:
        if name == "stage": continue
        many = {}
        for p in parts:
            if p.skin is None:
                key = p.info["Name"]
                info = {k: v for k, v in p.info.items() if k != "Name"}
                uv = None
            else:
                s = SKINS[p.skin]
                uv = p.uv.copy()
                if s.ramp: uv[:, 1] = np.clip((shade(np.maximum(p.light, p.least)) - 0.13) / 0.93, 0.02, 1)
                uv = s.place(uv)
                key, info = s.sheet, {}
            many.setdefault(key, []).append((p, uv, info))
        titles = iter(("Body", "Detail", "Extra"))
        order = sorted((k for k in many if isinstance(k, int)), key=lambda k: -sum(len(p.f) for p, _, _ in many[k])) + [k for k in many if isinstance(k, str)]
        assert len(order) <= 3, (name, order)
        for key in order:
            at, v, f, uv, n = 0, [], [], [], []
            for p, w, _ in many[key]:
                v.append(p.v); f.append(p.f + at); n.append(p.n); at += len(p.v)
                if w is not None: uv.append(w)
            picture = isinstance(key, int)
            info = dict(many[key][0][2])
            if picture:
                w = np.concatenate(uv)
                px = np.clip((w * SIZE).astype(int), 0, SIZE - 1)
                info["Color"] = [int(c) for c in np.asarray(sheets[key])[px[:, 1], px[:, 0]].mean(0)]
            pieces.append(tidy(Piece(name, next(titles) if picture else key, np.concatenate(v), np.concatenate(f), np.concatenate(uv) if picture else None, np.concatenate(n), sheets[key] if picture else None, info)))
    save(pieces, OUT + "/props")


if __name__ == "__main__":
    if WANT == ["shapes"]: write_shapes()
    else: main()
