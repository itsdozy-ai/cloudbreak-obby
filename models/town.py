"""Trees, bushes, street things and what gets in the way on the run.

    python town.py <gazebo_models folder> <output folder>

Playground, hydrant, mailbox, dumpster and stop sign: Nate Koenig, Cole Biesemeyer
and Ian Chen, Gazebo model library (github.com/osrf/gazebo_models), Creative Commons
Attribution 3.0, resized. Everything else is made here.
"""
import sys

import numpy as np
from PIL import Image

import looks as L
from pack import Piece, join, normals, save
from paint import noise, picture

SOURCE, OUT = sys.argv[1], sys.argv[2]
pieces = []


def add(group, name, v, f, color=None, material=None, crease=None, n=None, **more):
    if crease:
        v, f, n, _ = normals(np.asarray(v, float), f, crease)
    info = dict(more)
    if color: info["Color"] = list(color)
    if material: info["Material"] = material
    pieces.append(Piece(group, name, np.asarray(v, float), np.asarray(f), None, normals(v, f) if n is None else n, None, info))


# ---------------------------------------------------------------- trees
def leaves(rng, spots, spread, size, middle, count):
    """Folded leaves in clumps round the ends of the branches, facing out."""
    pick = rng.integers(0, len(spots), count)
    off = rng.normal(0, 1, (count, 3))
    off /= np.linalg.norm(off, axis=1, keepdims=True)
    at = spots[pick] + off * [1, 0.8, 1] * spread[pick, None] * (0.72 + 0.34 * rng.random((count, 1)))
    # Those buried inside another clump would never be seen, so they move to the outside.
    for _ in range(6):
        inside = (np.linalg.norm((at[:, None] - spots[None]) / [1, 0.8, 1], axis=2) < spread[None] * 0.66).any(1)
        many = inside.sum()
        if not many: break
        pick[inside] = rng.integers(0, len(spots), many)
        new = rng.normal(0, 1, (many, 3)); new /= np.linalg.norm(new, axis=1, keepdims=True)
        off[inside] = new
        at[inside] = spots[pick[inside]] + new * [1, 0.8, 1] * spread[pick[inside], None] * (0.72 + 0.34 * rng.random((many, 1)))
    out = (at - middle) / np.linalg.norm(at - middle, axis=1, keepdims=True) * 0.5 + off * 0.5
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    face = out + rng.normal(0, 0.42, (count, 3)) + [0, 0.3, 0]
    face /= np.linalg.norm(face, axis=1, keepdims=True)
    along = np.cross(face, rng.normal(0, 1, (count, 3)))
    along /= np.linalg.norm(along, axis=1, keepdims=True)
    side = np.cross(face, along)
    s = size * (0.7 + 0.6 * rng.random((count, 1)))
    # A spray of leaves: one outline with notches.
    p = lambda d, w, up: at + along * s * d + side * s * w + face * s * up
    v = np.stack([p(-0.9, 0, 0), p(-0.1, 0.95, -0.12), p(0.35, 0.42, 0.1), p(1.1, 0.1, -0.1), p(0.4, -0.38, 0.1), p(0.0, -0.95, -0.12)], 1).reshape(-1, 3)
    k = np.arange(count)[:, None] * 6
    f = np.concatenate([k + [0, 2, 1], k + [0, 3, 2], k + [0, 4, 3], k + [0, 5, 4]])
    # Make sure they show from outside.
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
    wrong = np.einsum("ij,ij->i", np.cross(b - a, c - a), np.tile(face, (4, 1))) < 0
    f[wrong] = f[wrong][:, ::-1]
    soft = np.repeat(out * 0.75 + face * 0.25, 6, 0)
    return v, f, soft / np.linalg.norm(soft, axis=1, keepdims=True)


def lump(rng, center, size, rows=6, cols=9, rough=0.16):
    v, f = [], []
    for i in range(rows + 1):
        for j in range(cols):
            a, b = i / rows * np.pi, j / cols * 2 * np.pi
            r = 1 + rng.normal(0, rough) * (0 < i < rows)
            v.append([np.sin(a) * np.cos(b) * r, np.cos(a) * r, np.sin(a) * np.sin(b) * r])
    for i in range(rows):
        for j in range(cols):
            a, b, c, d = i * cols + j, i * cols + (j + 1) % cols, (i + 1) * cols + (j + 1) % cols, (i + 1) * cols + j
            f += [[a, b, c], [a, c, d]]
    return np.array(v) * size + center, np.array(f)


def broadleaf(group, seed, tall, wide, count, size, clumps=26, low=0.30, flat=1.0):
    rng = np.random.default_rng(seed)
    far = group.startswith("Far")
    bend = rng.normal(0, 0.03, 2) * tall
    along = np.linspace(0, 1, 9)
    trunk = np.array([[bend[0] * t ** 2, tall * 0.80 * t - 0.8, bend[1] * t ** 2] for t in along])
    thick = tall * 0.022
    wood = [L.tube(trunk, thick * np.array([1.75, 1.15, 1.0, 0.92, 0.82, 0.68, 0.5, 0.34, 0.18]), 8)]
    crown = tall * (1 - low)
    middle = np.array([bend[0] * 0.6, tall * low + crown * 0.47, bend[1] * 0.6])
    # Clumps of leaves spaced evenly over an egg-shaped crown, then pushed about.
    k = np.arange(clumps) + 0.5
    y = 1 - 2 * k / clumps
    a = k * np.pi * (3 - 5 ** 0.5) + rng.random() * 6
    r = np.sqrt(1 - y * y) * np.where(y < 0, 1.0, 1 - 0.18 * y)
    spots = np.stack([np.cos(a) * r, y, np.sin(a) * r], 1) * (0.70 + rng.normal(0, 0.09, (clumps, 1)))
    spots = spots * [wide / 2 * flat, crown / 2, wide / 2 * flat] + middle + rng.normal(0, 0.035, (clumps, 3)) * wide
    spread = wide * (0.185 + 0.05 * rng.random(clumps))
    for n, spot in enumerate(spots):
        if far and n % 3: continue
        away = np.linalg.norm((spot - middle)[[0, 2]])
        h = np.clip((spot[1] - away * 0.75 + 0.8) / (tall * 0.80), low * 0.85, 0.9)
        start = np.array([np.interp(h, along, trunk[:, c]) for c in range(3)])
        half = (start + spot) / 2 + [0, away * 0.08, 0] + rng.normal(0, 0.03, 3) * away
        w = thick * 0.42 * (1.15 - h) * (0.6 + away / wide)
        wood.append(L.tube([start, half, spot], [w, w * 0.6, w * 0.2], 5))
    core = [lump(rng, middle, np.array([wide * 0.30 * flat, crown * 0.33, wide * 0.30 * flat]), 7, 11, 0.1)]
    hearts = core + [lump(rng, p, np.array([1, 0.8, 1]) * q * 0.74, 5 if far else 7, 7 if far else 10, 0.1) for p, q in zip(spots, spread)]
    hv, hf = L.merge(hearts)
    lv, lf, ln = leaves(rng, spots, spread, size, middle, count)
    v, f = L.merge(wood)
    add(group, "Wood", v, f, (92, 78, 66), "Wood")
    out = hv - middle
    add(group, "Heart", hv, hf, (50, 70, 37), "Grass", n=out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-6), Shade=0.7)
    lit(group, lv, lf, ln, rng, ((62, 85, 44), (84, 109, 55)))


def lit(group, lv, lf, ln, rng, tones):
    """Leaves in two greens: the lighter one mostly where the light falls."""
    many = len(lv) // 6
    score = ln[::6, 1] + rng.normal(0, 0.6, many)
    light = np.tile(score > np.percentile(score, 60), 4)
    for name, keep, tone in (("Leaves", ~light, tones[0]), ("Lit", light, tones[1])):
        used, back = np.unique(lf[keep], return_inverse=True)
        add(group, name, lv[used], back.reshape(-1, 3), tone, "Grass", n=ln[used])


def evergreen(group, seed, tall, wide, whorls, boughs):
    rng = np.random.default_rng(seed)
    v, f = L.tube([[0, -0.8, 0], [0, tall * 0.5, 0], [0, tall, 0]], [tall * 0.022, tall * 0.013, 0.03], 7)
    add(group, "Wood", v, f, (84, 68, 56), "Wood")
    lv, lf, ln = [], [], []
    at = 0
    for i in range(whorls):
        t = i / (whorls - 1)
        h = tall * (0.13 + 0.85 * t)
        reach = wide / 2 * (1 - t) ** 0.82 + 0.35
        many = max(5, int(boughs * (1 - 0.45 * t)))
        for k in range(many):
            a = (k + (i % 2) * 0.5) / many * 2 * np.pi + rng.normal(0, 0.12)
            long = reach * (0.82 + 0.3 * rng.random())
            ahead = np.array([np.cos(a), 0, np.sin(a)])
            side = np.array([-np.sin(a), 0, np.cos(a)])
            steps = 5
            spine = [np.array([0, h, 0]) + ahead * long * s + np.array([0, 0.10 * long * np.sin(s * 2.4) - 0.42 * long * s ** 1.6, 0]) for s in np.linspace(0.05, 1, steps)]
            half = [long * w for w in (0.05, 0.24, 0.30, 0.22, 0.0)]
            for s in range(steps - 1):
                # Each step is a pair of drooping needles' worth, so the edge is ragged.
                p, q = spine[s], spine[s + 1]
                for d in (-1, 1):
                    tip = q + side * d * half[s + 1] * 1.15 + ahead * long * 0.04 - [0, long * 0.07, 0]
                    root = p + side * d * half[s] * 0.35
                    lv += [p, tip, q, root]
                    lf += [[at, at + 1, at + 2], [at, at + 3, at + 1]]
                    n = np.array([0, 0.8, 0]) + ahead * 0.55 + side * d * 0.2
                    ln += [n / np.linalg.norm(n)] * 4
                    at += 4
    lv, lf, ln = np.array(lv), np.array(lf), np.array(ln)
    a, b, c = lv[lf[:, 0]], lv[lf[:, 1]], lv[lf[:, 2]]
    down = np.cross(b - a, c - a)[:, 1] < 0
    lf[down] = lf[down][:, ::-1]
    add(group, "Leaves", lv, lf, (42, 66, 46), "Grass", n=ln)
    rows = [(tall * (0.10 + 0.88 * t), wide / 2 * 0.46 * (1 - t) ** 0.9 + 0.05) for t in np.linspace(0, 1, 9)]
    ring = np.linspace(0, 2 * np.pi, 11)[:-1]
    hv = np.array([[np.cos(a) * r * (1 + 0.12 * rng.normal()), y, np.sin(a) * r * (1 + 0.12 * rng.normal())] for y, r in rows for a in ring])
    hf = np.array([t for i in range(8) for j in range(10) for t in ([i * 10 + j, (i + 1) * 10 + j, (i + 1) * 10 + (j + 1) % 10], [i * 10 + j, (i + 1) * 10 + (j + 1) % 10, i * 10 + (j + 1) % 10])] + [t for j in range(1, 9) for t in ([0, j, j + 1],)])
    add(group, "Heart", hv, hf, (24, 40, 28), "Grass", Shade=0.55)


broadleaf("OakA", 11, 34, 25, 2300, 0.95)
broadleaf("OakB", 23, 38, 22, 2300, 0.95, 28, 0.32)
broadleaf("OakC", 37, 30, 27, 2300, 0.95, 26, 0.27, 1.04)
broadleaf("FarA", 41, 34, 25, 480, 2.0, 16)
broadleaf("FarB", 59, 38, 22, 480, 2.0, 16, 0.32)
evergreen("Pine", 5, 40, 17, 24, 13)
evergreen("FarPine", 6, 40, 17, 14, 8)
for name, seed, count in (("BushA", 3, 1050), ("BushB", 4, 1050)):
    rng = np.random.default_rng(seed)
    a = np.arange(9) * 2.4
    d = np.sqrt(np.arange(9) / 9) * 1.35
    spots = np.stack([np.cos(a) * d, 1.15 + 0.35 * (1.3 - d) + rng.normal(0, 0.12, 9), np.sin(a) * d], 1)
    spread = np.full(9, 1.05)
    lv, lf, ln = leaves(rng, spots, spread, 0.25, np.array([0, 0.4, 0]), count)
    hv, hf = L.merge([lump(rng, p, np.array([0.76, 0.62, 0.76]), 5, 8) for p in spots])
    lit(name, lv, lf, ln, rng, ((72, 94, 50), (98, 122, 64)))
    add(name, "Heart", hv, hf, (42, 56, 32), "Grass", Shade=0.62)

# Clipped evergreens for along the walls: rounder, small leaves, two pieces.
rng = np.random.default_rng(12)
a = np.arange(14) * 2.4
d = np.sqrt(np.arange(14) / 14) * 1.12
spots = np.stack([np.cos(a) * d, 1.05 + 0.75 * np.sqrt(np.maximum(1.45 - d * d, 0)), np.sin(a) * d], 1)
low = np.arange(9) * 2 * np.pi / 9
spots = np.concatenate([spots, np.stack([1.02 * np.cos(low), np.full(9, 0.62), 1.02 * np.sin(low)], 1)])
lv, lf, ln = leaves(rng, spots, np.full(23, 0.62), 0.17, np.array([0, 0.9, 0]), 1500)
hv, hf = L.merge([lump(rng, p, np.array([0.47, 0.42, 0.47]), 5, 7) for p in spots] + [lump(rng, np.array([0, 0.8, 0]), np.array([1.2, 0.8, 1.2]), 6, 10)])
add("Shrub", "Leaves", lv, lf, (62, 82, 46), "Grass", n=ln, Shade=1)
add("Shrub", "Heart", hv, hf, (40, 54, 31), "Grass", Shade=0.62)

# Cattails: arching blades with a few brown heads standing over them.
rng = np.random.default_rng(8)
blade_v, blade_f, stalk, heads = [], [], [], []
for i in range(34):
    turn, out = rng.uniform(0, 6.28), rng.uniform(0.25, 1.5)
    foot = np.array([rng.normal(0, 0.42), 0, rng.normal(0, 0.42)])
    tall, wide = rng.uniform(2.2, 4.1), rng.uniform(0.05, 0.085)
    way, side = np.array([np.cos(turn), 0, np.sin(turn)]), np.array([-np.sin(turn), 0, np.cos(turn)])
    at = sum(len(v) for v in blade_v)
    rows = []
    for t in np.linspace(0, 1, 6):
        middle = foot + way * out * t ** 2.2 + np.array([0, tall * (t - 0.12 * out * t ** 3), 0])
        rows += [middle - side * wide * (1 - t ** 3), middle + side * wide * (1 - t ** 3) + way * 0.01]
    blade_v.append(np.array(rows))
    for k in range(5):
        a, b, c, d = at + 2 * k, at + 2 * k + 1, at + 2 * k + 2, at + 2 * k + 3
        blade_f += [(a, b, c), (b, d, c), (a, c, b), (b, c, d)]


def rod(foot, top, r0, r1, sides=6):
    ring = np.array([(np.cos(t), 0, np.sin(t)) for t in np.linspace(0, 2 * np.pi, sides + 1)[:-1]])
    v = np.concatenate([foot + ring * r0, top + ring * r1, [top + [0, r1 * 0.8, 0]]])
    f = []
    for k in range(sides):
        m = (k + 1) % sides
        f += [(k, k + sides, m), (m, k + sides, m + sides), (k + sides, 2 * sides, m + sides)]
    return v, np.array(f)


for i in range(6):
    foot = np.array([rng.normal(0, 0.4), 0, rng.normal(0, 0.4)])
    top = foot + [rng.normal(0, 0.22), rng.uniform(3.3, 4.5), rng.normal(0, 0.22)]
    along = (top - foot) / np.linalg.norm(top - foot)
    stalk += [rod(foot, top, 0.025, 0.018, 4)]
    heads += [rod(top - along * 0.95, top - along * 0.3, 0.085, 0.085, 7)]
v, f = np.concatenate(blade_v), np.array(blade_f)
add("Reeds", "Blades", v, f, (118, 126, 66), "Grass", n=np.tile([0.0, 1.0, 0.0], (len(v), 1)))
sv, sf = L.merge(stalk)
add("Reeds", "Stalks", sv, sf, (140, 130, 82), "Grass")
hv, hf = L.merge(heads)
add("Reeds", "Heads", hv, hf, (92, 60, 38), "Fabric")


# ---------------------------------------------------------------- street things from the library
def library(group, path, image, height, name="Body", quarter=0, box=None):
    import trimesh
    scene = trimesh.load(SOURCE + "/" + path, process=False)
    v, f, uv, n, at = [], [], [], [], 0
    for node in scene.graph.nodes_geometry:
        turn, geometry = scene.graph[node]
        m = scene.geometry[geometry]
        p = trimesh.transform_points(m.vertices, turn)
        v.append(p); f.append(np.asarray(m.faces) + at); at += len(p)
        uv.append(np.asarray(m.visual.uv)); n.append(m.vertex_normals @ turn[:3, :3].T)
    v, f, uv, n = map(np.concatenate, (v, f, uv, n))
    # z is up over there.
    tip = lambda a: np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1)
    if np.ptp(v[:, 1]) > np.ptp(v[:, 2]) and box != "z": tip = lambda a: a
    v, n = tip(v), tip(n)
    c, s = [(1, 0), (0, 1), (-1, 0), (0, -1)][quarter]
    r = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
    v, n = v @ r.T, n @ r.T
    v = v * height / np.ptp(v[:, 1])
    lo, hi = v.min(0), v.max(0)
    v = v - [(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]
    im = Image.open(SOURCE + "/" + image).convert("RGB")
    im.thumbnail((512, 512), Image.LANCZOS)
    uv = np.stack([uv[:, 0] % 1.0000001, (1 - uv[:, 1]) % 1.0000001], 1)
    px = np.clip((uv * [im.width, im.height]).astype(int), 0, [im.width - 1, im.height - 1])
    color = np.asarray(im)[px[:, 1], px[:, 0]].mean(0)
    pieces.append(Piece(group, name, v, f, uv, n, im, {"Color": [int(x) for x in color]}))
    print(group, len(f), "triangles", np.ptp(v, axis=0).round(1))


library("Playground", "playground/meshes/playground.dae", "playground/meshes/playground_diffuse.jpg", 11.5, box="z")
library("Hydrant", "fire_hydrant/meshes/fire_hydrant.dae", "fire_hydrant/meshes/fire_hydrant_diffuse.png", 2.5, box="z")
library("Mailbox", "mailbox/meshes/mailbox.dae", "mailbox/meshes/Mailbox_Diffuse.png", 3.8, box="z")
library("StopSign", "stop_sign/meshes/stop_sign.dae", "stop_sign/meshes/StopSign_Diffuse.png", 8.4, box="z")
library("Dumpster", "dumpster/meshes/dumpster.dae", "dumpster/materials/textures/Dumpster_Diffuse.png", 4.6, box="z")


# ---------------------------------------------------------------- made here
def ring(points_of, rows, cols, caps=True):
    """A closed tube from rows of rounded rectangles: points_of(row) gives (y or z frame, half width, half depth, corner)."""
    v, f = [], []
    for r in range(rows):
        origin, ax, ay, w, h, k = points_of(r)
        for c in range(cols):
            a = (c + 0.5) / cols * 2 * np.pi
            x, y = np.cos(a), np.sin(a)
            p = 2 / k
            v.append(origin + ax * w * np.sign(x) * abs(x) ** p + ay * h * np.sign(y) * abs(y) ** p)
    for r in range(rows - 1):
        for c in range(cols):
            a, b, d, e = r * cols + c, r * cols + (c + 1) % cols, (r + 1) * cols + (c + 1) % cols, (r + 1) * cols + c
            f += [[a, b, d], [a, d, e]]
    if caps:
        for c in range(1, cols - 1):
            f += [[0, c + 1, c], [(rows - 1) * cols, (rows - 1) * cols + c, (rows - 1) * cols + c + 1]]
    v, f = np.array(v), np.array(f)
    if np.einsum("ij,ij->i", v[f[:, 0]], np.cross(v[f[:, 1]], v[f[:, 2]])).sum() < 0: f = f[:, ::-1]
    return v, f


X, Y, Z = np.eye(3)


def slab(rows, cols=20, k=7):
    """Upright shape from (height, center z, half width, half depth)."""
    return ring(lambda r: (np.array([0, rows[r][0], rows[r][1]]), X, Z, rows[r][2], rows[r][3], k), len(rows), cols)


def wheel(x, y, z, r, wide):
    v, f = L.tube([[x - wide / 2, y, z], [x - wide / 2 + 0.03, y, z], [x + wide / 2 - 0.03, y, z], [x + wide / 2, y, z]], [r * 0.86, r, r, r * 0.86], 18)
    return v, f


# A two-wheeled trash cart, the kind every curb has on pickup night. The handle side faces +z.
for group, color, lid in (("Trash", (38, 62, 48), (30, 48, 38)), ("Recycling", (32, 74, 132), (26, 60, 108))):
    v, f = slab([(0.35, 0.05, 0.86, 0.78), (0.42, 0.05, 0.92, 0.84), (1.8, 0.0, 1.0, 0.98), (2.95, -0.02, 1.07, 1.10), (3.0, -0.02, 1.16, 1.20), (3.14, -0.02, 1.16, 1.20), (3.15, -0.02, 1.05, 1.1)])
    add(group, "Body", v, f, color, "Plastic", 35)
    v, f = slab([(3.15, -0.05, 1.18, 1.24), (3.24, -0.05, 1.20, 1.27), (3.40, 0.0, 1.10, 1.12), (3.47, 0.02, 0.9, 0.9)])
    bar = L.tube([[-1.0, 3.1, 1.2], [-1.0, 3.12, 1.48], [1.0, 3.12, 1.48], [1.0, 3.1, 1.2]], 0.075, 7)
    add(group, "Lid", *L.merge([(v, f), bar]), lid, "Plastic", 35)
    add(group, "Wheels", *L.merge([wheel(s * 0.98, 0.42, 0.78, 0.42, 0.24) for s in (-1, 1)]), (24, 24, 26), "Rubber", 40)

# A Canada goose, wings half open and neck stretched.
def goose():
    body = [(-1.30, 1.35, 0.05, 0.05), (-1.15, 1.40, 0.26, 0.24), (-0.8, 1.38, 0.48, 0.46), (-0.3, 1.30, 0.60, 0.58), (0.3, 1.30, 0.60, 0.54), (0.8, 1.40, 0.45, 0.38), (1.2, 1.52, 0.26, 0.17), (1.55, 1.60, 0.14, 0.05), (1.6, 1.6, 0.05, 0.03)]
    v, f = ring(lambda r: (np.array([0, body[r][1], body[r][0]]), X, Y, body[r][2], body[r][3], 2.2), len(body), 14)
    add("Goose", "Body", v, f, (122, 104, 86), "Fabric")
    v, f = L.merge([lump(np.random.default_rng(1), np.array([0, 1.18, -0.78]), np.array([0.44, 0.40, 0.42]), 7, 11, 0), lump(np.random.default_rng(1), np.array([0, 1.38, 1.22]), np.array([0.25, 0.16, 0.34]), 6, 9, 0)])
    add("Goose", "Breast", v, f, (206, 194, 174), "Fabric")
    neck = np.array([[0, 1.45, -0.95], [0, 1.85, -1.22], [0, 2.30, -1.28], [0, 2.72, -1.36], [0, 2.98, -1.52], [0, 3.04, -1.75], [0, 2.99, -1.95]])
    v, f = L.tube(neck, np.array([0.27, 0.19, 0.155, 0.16, 0.20, 0.17, 0.08]), 10)
    bill = L.tube([[0, 2.98, -1.90], [0, 2.95, -2.08], [0, 2.92, -2.24]], [0.10, 0.075, 0.04], 6, flat=0.6)
    tail = L.tube([[0, 1.60, 1.45], [0, 1.63, 1.85]], [0.18, 0.12], 6, flat=0.25)
    add("Goose", "Black", *L.merge([(v, f), bill, tail]), (26, 25, 27), "SmoothPlastic")
    add("Goose", "Cheek", *lump(np.random.default_rng(2), np.array([0, 2.93, -1.56]), np.array([0.212, 0.125, 0.135]), 6, 10, 0), (236, 234, 228), "SmoothPlastic")
    wings = []
    for s in (-1, 1):
        for k in range(9):
            t = k / 8
            root = np.array([s * (0.42 + 0.72 * t), 1.72 + 0.62 * t, -0.42 + 0.10 * t])
            tip = root + np.array([s * (0.30 + 0.28 * t), 0.02 - 0.12 * (1 - t), 1.15 - 0.45 * t])
            wide = 0.17
            across = np.array([s * 0.8, 0.45, 0.1]) * wide
            q = np.array([root - across, root + across, tip + across * 0.8, tip - across * 0.8, root - across + [0, 0.05, 0], root + across + [0, 0.05, 0], tip + across * 0.8 + [0, 0.03, 0], tip - across * 0.8 + [0, 0.03, 0]])
            wings.append((q, np.array([[0, 1, 2], [0, 2, 3], [4, 6, 5], [4, 7, 6], [0, 4, 5], [0, 5, 1], [1, 5, 6], [1, 6, 2], [2, 6, 7], [2, 7, 3], [3, 7, 4], [3, 4, 0]])))
        wings.append(L.tube([[s * 0.36, 1.62, -0.5], [s * 0.8, 2.0, -0.48], [s * 1.18, 2.36, -0.32]], [0.16, 0.12, 0.05], 6))
    add("Goose", "Wings", *L.merge(wings), (98, 82, 68), "Fabric", 40)
    legs = []
    for s in (-1, 1):
        legs.append(L.tube([[s * 0.24, 0.95, 0.05], [s * 0.26, 0.45, 0.12], [s * 0.26, 0.05, 0.02]], [0.07, 0.05, 0.05], 5))
        legs.append((np.array([[s * 0.26, 0.09, 0.08], [s * 0.26 - 0.24, 0.03, -0.42], [s * 0.26, 0.05, -0.48], [s * 0.26 + 0.24, 0.03, -0.42], [s * 0.26, 0.0, 0.1]]), np.array([[0, 2, 1], [0, 3, 2], [4, 1, 2], [4, 2, 3], [0, 1, 4], [0, 4, 3]])))
    add("Goose", "Legs", *L.merge(legs), (40, 38, 38), "SmoothPlastic")
goose()

# A fallen log right across the path, with bark ridges and stubs of branches.
rng = np.random.default_rng(8)
xs = np.linspace(-6.1, 6.1, 15)
v, f = ring(lambda r: (np.array([xs[r], 0.95 + 0.05 * np.sin(xs[r]), 0.07 * np.cos(xs[r] * 0.8)]), Y, Z, 0.95 - 0.02 * xs[r], 0.95 - 0.02 * xs[r], 2), 15, 20, False)
d = v - np.stack([v[:, 0], np.full(len(v), 0.95), np.zeros(len(v))], 1)
v += d * (rng.normal(0, 0.045, 20)[np.arange(len(v)) % 20] + rng.normal(0, 0.015, len(v)))[:, None]
stubs = [L.tube([[x, 0.95, 0], [x + 0.2, 0.95 + 1.5 * np.sin(a), 1.5 * np.cos(a)]], [0.24, 0.13], 7) for x, a in ((-3.4, 1.2), (1.8, 1.75), (4.4, 0.5))]
add("Log", "Bark", *L.merge([(v, f), *stubs]), (86, 68, 54), "Wood", 50)
ends = []
for x in (-6.1, 6.1):
    c = np.linspace(0, 2 * np.pi, 21)[:-1]
    r = 0.95 - 0.02 * x
    q = np.concatenate([[[x * 1.004, 0.95, 0]], np.stack([np.full(20, x * 1.001), 0.95 + 0.05 * np.sin(x) + np.sin(c) * r, np.cos(c) * r], 1)])
    t = np.array([[0, 1 + k, 1 + (k + 1) % 20] for k in range(20)])
    ends.append((q, t if x < 0 else t[:, ::-1]))
v, f = L.merge(ends)
out = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])[:, 0] * np.sign(v[f[:, 0], 0])
f[out < 0] = f[out < 0][:, ::-1]
add("Log", "Rings", v, f, (178, 142, 100), "Wood", 30)

# An ice chest with a domed lid and handles.
v, f = slab([(0.0, 0, 1.22, 0.78), (0.05, 0, 1.28, 0.84), (1.25, 0, 1.38, 0.92), (1.3, 0, 1.38, 0.92)], 24, 8)
add("Cooler", "Body", v, f, (168, 36, 34), "Plastic", 35)
v, f = slab([(1.3, 0, 1.44, 0.98), (1.46, 0, 1.44, 0.98), (1.60, 0, 1.36, 0.90), (1.64, 0, 1.22, 0.76)], 24, 8)
add("Cooler", "Lid", *L.merge([(v, f), *[L.tube([[s * 1.36, 1.0, -0.4], [s * 1.56, 0.92, -0.4], [s * 1.56, 0.92, 0.4], [s * 1.36, 1.0, 0.4]], 0.07, 6) for s in (-1, 1)]]), (232, 232, 228), "Plastic", 35)

# A park bench: slats on cast legs.
slats = [(np.array([0, 1.42, z]), (6.2, 0.13, 0.36)) for z in (-0.62, -0.2, 0.22, 0.64)] + [(np.array([0, y, 0.86 + (y - 1.7) * 0.22]), (6.2, 0.34, 0.12)) for y in (1.95, 2.4, 2.85)]
from people_parts import box
add("Bench", "Slats", *L.merge([box(c, np.array(s)) for c, s in slats]), (132, 98, 68), "Wood", 30)
frames = []
for x in (-2.6, 0, 2.6):
    frames += [L.tube([[x, 0, -0.62], [x, 0.7, -0.52], [x, 1.32, -0.7]], 0.09, 6), L.tube([[x, 0, 0.95], [x, 0.7, 0.72], [x, 1.34, 0.78], [x, 3.0, 1.16]], 0.09, 6), L.tube([[x, 1.3, -0.72], [x, 1.32, 0.84]], 0.08, 6), L.tube([[x, 1.35, -0.68], [x, 2.05, -0.62], [x, 2.12, 0.9]], 0.07, 6)]
add("Bench", "Legs", *L.merge(frames), (34, 36, 38), "Metal")

# A lamp post like the ones on the lake paths, less its glowing glass.
post = [(0, 0.55), (0.12, 0.55), (0.2, 0.42), (0.9, 0.36), (1.0, 0.24), (1.3, 0.20), (6, 0.17), (10.3, 0.14), (10.4, 0.24), (10.6, 0.24), (10.7, 0.16), (10.95, 0.34), (11.05, 0.42), (11.1, 0.42)]
v, f = L.tube([[0, y, 0] for y, _ in post], [r for _, r in post], 14)
cage = [L.tube([[np.cos(a) * 0.38, 11.05, np.sin(a) * 0.38], [np.cos(a) * 0.58, 12.6, np.sin(a) * 0.58]], 0.045, 4) for a in np.arange(6) * np.pi / 3]
hat = L.tube([[0, y, 0] for y in (12.55, 12.62, 12.72, 13.05, 13.3, 13.36, 13.5, 13.62)], [0.66, 0.74, 0.70, 0.36, 0.14, 0.09, 0.12, 0.02], 14)
add("Lamp", "Iron", *L.merge([(v, f), hat, *cage]), (30, 32, 34), "Metal", 50)
v, f = L.tube([[0, y, 0] for y in (11.1, 11.12, 12.5, 12.54)], [0.30, 0.36, 0.52, 0.45], 12)
add("Lamp", "Glass", v, f, (255, 226, 176), "Neon", Glow=True)

save(pieces, OUT + "/town")
