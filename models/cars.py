"""Parked cars and the police cruisers.

Shapes and pictures: Nate Koenig and Ian Chen, Gazebo model library
(github.com/osrf/gazebo_models), Creative Commons Attribution 3.0. Changed:
repainted, badges removed, resized to 3 studs to the metre.

    python cars.py <gazebo_models folder> <output folder>
"""
import sys

import numpy as np
import trimesh
from PIL import Image, ImageDraw, ImageFilter

from pack import Piece, join, save
from paint import picture, shape, spread

SOURCE, OUT = sys.argv[1], sys.argv[2]
# file, picture, wheels' picture, real length in metres, which end is the front, wheel hubs to clean
KINDS = {
    "Hatch": ("hatchback/meshes/hatchback.obj", "hatchback/materials/textures/hatchback.png", "hatchback/materials/textures/wheels3.png", 4.1, -1),
    "Sedan": ("prius_hybrid/meshes/Hybrid.obj", "prius_hybrid/materials/textures/Hybrid.png", "prius_hybrid/materials/textures/Wheels3.png", 4.6, -1),
    "Truck": ("pickup/meshes/pickup.dae", "pickup/materials/textures/pickup_diffuse.jpg", "pickup/materials/textures/wheels2.jpg", 5.7, 1),
    "Suv": ("suv/meshes/suv.obj", "suv/materials/textures/suv.png", "suv/materials/textures/wheels_01.png", 4.8, 1),
}
# Where the glass is on each picture (as if it were 600 pixels across).
GLASS = {
    "Hatch": [[(163, 72), (206, 92), (213, 215), (207, 300), (181, 436), (146, 372), (137, 230), (144, 130)], [(219, 318), (306, 324), (306, 474), (196, 441)], [(447, 410), (540, 414), (546, 481), (447, 481)]],
    "Sedan": [[(135, 62), (170, 92), (177, 250), (166, 380), (150, 427), (124, 360), (124, 180)], [(185, 309), (259, 309), (259, 452), (170, 442)], [(153, 58), (259, 52), (259, 128), (163, 106)]],
    "Truck": [], "Suv": [],
}
# Lamps and grilles, which keep their own color.
KEEP = {
    "Hatch": [[(155, 498), (240, 560), (306, 566), (306, 600), (180, 600), (155, 540)]],
    "Sedan": [[(160, 476), (190, 540), (188, 552), (164, 540)]],
    "Truck": [[(544, 428), (592, 428), (592, 486), (544, 486)], [(76, 306), (116, 306), (116, 386), (76, 386)], [(370, 386), (536, 386), (536, 484), (370, 484)]],
    "Suv": [[(385, 378), (514, 378), (514, 412), (385, 412)], [(508, 280), (560, 280), (560, 330), (508, 330)]],
}
PAINTS = {
    "Hatch": {"Silver": (0.62, 0.64, 0.67), "Blue": (0.09, 0.17, 0.34), "Red": (0.42, 0.05, 0.06), "Police": (0.93, 0.94, 0.95)},
    "Sedan": {"White": (0.9, 0.9, 0.88), "Black": (0.075, 0.078, 0.085), "Gray": (0.27, 0.285, 0.3)},
    "Truck": {"White": (0.88, 0.88, 0.86), "Red": (0.36, 0.04, 0.05), "Navy": (0.06, 0.09, 0.16)},
    "Suv": {"Black": (0.09, 0.09, 0.1), "Green": (0.16, 0.2, 0.15)},
}


def load(kind):
    path, _, _, length, front = KINDS[kind]
    scene = trimesh.load(SOURCE + "/" + path, process=False)
    parts = {}
    for name in scene.graph.nodes_geometry:
        turn, geometry = scene.graph[name]
        mesh = scene.geometry[geometry]
        v = trimesh.transform_points(mesh.vertices, turn)
        n = mesh.vertex_normals @ turn[:3, :3].T
        key = geometry if geometry not in parts else geometry + name
        parts[key] = [np.array(v), np.array(mesh.faces), np.array(mesh.visual.uv), np.array(n)]
    everything = np.concatenate([p[0] for p in parts.values()])
    lo, hi = everything.min(0), everything.max(0)
    by = length * 3 / (hi - lo)[1]
    for p in parts.values():
        for k in (0, 3):
            a = p[k] - ((lo + hi) / 2 * [1, 1, 0] + [0, 0, lo[2]] if k == 0 else 0)
            # Up is z in these files. Turn it to y up, front to -z.
            p[k] = np.stack([a[:, 0] * front, a[:, 2], -a[:, 1] * front], 1) * (by if k == 0 else 1)
        p[2] = np.stack([p[2][:, 0], 1 - p[2][:, 1]], 1)
    return parts


def wheels_picture(kind):
    im = Image.open(SOURCE + "/" + KINDS[kind][2]).convert("RGB").resize((512, 512), Image.LANCZOS)
    a = np.asarray(im) / 255.0
    soft = np.asarray(im.filter(ImageFilter.GaussianBlur(5))) / 255.0
    ys, xs = np.mgrid[0:512, 0:512]
    for cx, cy in ((128, 128), (384, 128), (384, 384), (128, 384)):
        away = np.hypot(xs - cx, ys - cy)
        # No maker's marks: plain hub caps, smooth tire walls.
        hub, wall = away < 13, (away > 78) & (away < 128)
        a[hub] = 0.42 - 0.012 * away[hub][:, None]
        a[wall] = soft[wall]
    return picture(a ** 1.05)


def body_picture(kind, paint, piece):
    im = Image.open(SOURCE + "/" + KINDS[kind][1]).convert("RGB").resize((1024, 1024), Image.LANCZOS)
    a = np.asarray(im) / 255.0
    glass = np.zeros(a.shape[:2])
    for points in GLASS[kind]:
        glass = np.maximum(glass, shape(1024, points, 1024 / 600, 1.2))
    most, least = a.max(2), a.min(2)
    colorful = np.clip(((most - least) / np.maximum(most, 0.05) - 0.25) * 6, 0, 1)
    light = a.mean(2, keepdims=True)
    color = np.ones(a.shape) * paint
    place, _, _ = spread(piece, 1024)
    if paint == PAINTS["Hatch"]["Police"]:
        # Black fenders and hood round white doors.
        x, y, z = place[..., 0], place[..., 1], place[..., 2]
        dark = ((z < -2.1) | (z > 2.9)) & (y < 3.35)
        color[dark] = 0.055
    # Shine: bright spots stay bright, whatever the paint.
    painted = color * np.clip(light * 1.04, 0, 1) ** 1.15 + np.clip(light - 0.9, 0, 1) * 0.35
    for points in KEEP[kind]:
        colorful = np.maximum(colorful, shape(1024, points, 1024 / 600, 1.2))
    out = painted * (1 - colorful[..., None]) + a * colorful[..., None]
    trim = light[..., 0] < 0.2
    out[trim] = a[trim] * 0.8
    tint = 0.035 + 0.1 * np.clip(light - 0.35, 0, 1) * np.array([0.85, 0.95, 1.1])
    out = out * (1 - glass[..., None]) + tint * glass[..., None]
    return picture(out)


pieces = []
for kind in KINDS:
    parts = load(kind)
    body, wheel, extra = [], [], []
    for name, (v, f, uv, n) in parts.items():
        p = Piece(kind, "Body", v, f, uv, n)
        low = name.lower()
        (wheel if "wheel" in low or name == "geom-Truck_1" else extra if low == "windows" else body).append(p) if low != "hybrid_interior" else None
    body = join(body, "Body")
    hub = join(wheel, "Wheels")
    hub.image = wheels_picture(kind)
    print(kind, np.ptp(body.v, axis=0).round(2), "body", len(body.f), "wheels", len(hub.f), "extra", [(e.name, len(e.f)) for e in extra])
    for paint, color in PAINTS[kind].items():
        group = kind + paint
        pieces.append(Piece(group, "Body", body.v, body.f, body.uv, body.n, body_picture(kind, color, body), {"Material": "SmoothPlastic", "Reflectance": 0.06, "Color": [round(c * 255) for c in color]}))
        for e in extra:
            pieces.append(Piece(group, "Glass", e.v, e.f, None, e.n, None, {"Color": [16, 19, 24], "Material": "SmoothPlastic", "Reflectance": 0.12}))
        if paint == "Police":
            # Four wheels that turn.
            middle = hub.v[hub.f].mean(1)
            for side, sx in (("L", -1), ("R", 1)):
                for end, sz in (("F", -1), ("B", 1)):
                    mine = hub.f[(np.sign(middle[:, 0]) == sx) & (np.sign(middle[:, 2]) == sz)]
                    pieces.append(Piece(group, "Wheel" + end + side, hub.v, mine, hub.uv, hub.n, hub.image, {"Color": [30, 30, 32], "Spins": True}))
        else:
            pieces.append(Piece(group, "Wheels", hub.v, hub.f, hub.uv, hub.n, hub.image, {"Color": [30, 30, 32]}))
save(pieces, OUT + "/cars")
