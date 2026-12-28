"""The inside of the ride: two rows of leather seats facing each other behind the
driver, with door panels, windows, a headliner and a dash. The curb side is left
open, for the camera and for the door that swings.
"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from pack import Piece, join, normals

FLOOR, SEAT, TOP, WALL = 1.3, 2.8, 5.9, 2.78  # just inside the shell of the car
ROWS = {"A": (0.9, 1), "B": (5.05, -1), "Front": (-1.55, -1)}  # hips, and which way they face
SIDE = 1.5


def turn_x(a):
    return np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])


def pad(center, size, r, turn=None, puff=0.0, steps=2):
    """A cushion: a box with round edges, its top and front a little full."""
    half = np.array(size) / 2
    r = min(r, *(half * 0.98))
    line = np.concatenate([np.linspace(0, 0.2, steps + 1)[:-1], [0.2, 0.5, 0.8] if puff else [0.2, 0.8], np.linspace(0.8, 1, steps + 1)[1:]])
    k = len(line)
    v, f = [], []
    for axis in range(3):
        for way in (-1, 1):
            a, b = (axis + 1) % 3, (axis + 2) % 3
            at = len(v)
            for i in line:
                for j in line:
                    p = np.zeros(3)
                    p[axis] = way * half[axis]
                    # Points bunch up near the edges, where it curves.
                    p[a], p[b] = [(-h + r * u / 0.2) if u < 0.2 else (h - r * (1 - u) / 0.2) if u > 0.8 else (-h + r) + (2 * h - 2 * r) * (u - 0.2) / 0.6 for u, h in ((i, half[a]), (j, half[b]))]
                    core = np.clip(p, -(half - r), half - r)
                    out = p - core
                    away = np.linalg.norm(out)
                    q = core + out / away * r if away > 0 else p
                    full = (1 - (q[a] / half[a]) ** 2) * (1 - (q[b] / half[b]) ** 2)
                    q[axis] += way * puff * max(full, 0)
                    v.append(q)
            for i in range(k - 1):
                for j in range(k - 1):
                    q = [at + i * k + j, at + (i + 1) * k + j, at + (i + 1) * k + j + 1, at + i * k + j + 1]
                    if way < 0:
                        q = q[::-1]
                    f += [(q[0], q[1], q[2]), (q[0], q[2], q[3])]
    v = np.array(v)
    if turn is not None:
        v = v @ turn.T
    return v + center, np.array(f)


def tube(points, r, around=8, closed=False):
    """A bent rod through some points."""
    points = np.array(points, float)
    n = len(points)
    v, f = [], []
    for i, p in enumerate(points):
        ahead = points[(i + 1) % n] - points[i - 1] if closed else points[min(i + 1, n - 1)] - points[max(i - 1, 0)]
        ahead /= np.linalg.norm(ahead)
        side = np.cross(ahead, [0, 1, 0] if abs(ahead[1]) < 0.9 else [1, 0, 0])
        side /= np.linalg.norm(side)
        up = np.cross(side, ahead)
        for k in range(around):
            a = 2 * np.pi * k / around
            v.append(p + r * (np.cos(a) * side + np.sin(a) * up))
    for i in range(n if closed else n - 1):
        for k in range(around):
            a, b = i * around + k, i * around + (k + 1) % around
            c, d = ((i + 1) % n) * around + k, ((i + 1) % n) * around + (k + 1) % around
            f += [(a, c, b), (b, c, d)]
    return np.array(v), np.array(f)


def sheet(line, z0, z1, flip=False):
    """A curved panel: a line across the car, drawn from one z to another."""
    v = np.array([(x, y, z) for x, y in line for z in (z0, z1)])
    f = []
    for i in range(len(line) - 1):
        a, b, c, d = 2 * i, 2 * i + 1, 2 * i + 2, 2 * i + 3
        f += [(a, b, c), (b, d, c)]
    f = np.array(f)
    return v, f[:, ::-1] if flip else f


def map_picture():
    """What the driver's screen shows: streets, a lake and the way home."""
    im = Image.new("RGB", (512, 320), (24, 28, 36))
    d = ImageDraw.Draw(im)
    d.polygon([(40, 190), (120, 160), (190, 200), (170, 270), (70, 280)], fill=(28, 62, 92))
    for a, b, w in (((0, 120), (512, 90), 12), ((260, 0), (300, 320), 14), ((0, 300), (512, 250), 8), ((400, 0), (380, 320), 8), ((100, 0), (130, 150), 6)):
        d.line([a, b], fill=(62, 70, 84), width=w)
    d.line([(292, 262), (272, 105), (396, 97), (404, 20)], fill=(64, 140, 255), width=11, joint="curve")
    d.polygon([(292, 240), (276, 276), (292, 268), (308, 276)], fill=(240, 244, 250))
    d.rectangle((0, 0, 512, 34), fill=(14, 60, 48))
    for x, w in ((16, 70), (100, 120), (420, 74)):
        d.rounded_rectangle((x, 12, x + w, 22), 4, fill=(206, 232, 222))
    return im.filter(ImageFilter.GaussianBlur(0.6))


def cabin(group="Cabin"):
    leather, dark, trim, lining, carpet, metal, led = [], [], [], [], [], [], []
    for row, (hip, way) in ROWS.items():
        lean = turn_x(-0.14 * way)
        for x in (-SIDE, SIDE):
            # The seat: two long cushions with a seam down the middle, and a raised edge.
            for dx in (-0.36, 0.36):
                leather.append(pad((x + dx, SEAT - 0.27, hip + way * 0.12), (0.73, 0.56, 1.8), 0.17, puff=0.05))
            for dx in (-0.86, 0.86):
                dark.append(pad((x + dx, SEAT - 0.24, hip + way * 0.1), (0.32, 0.68, 1.84), 0.15))
            # The back: three flutes, wings, and a headrest on two posts.
            foot = np.array([x, SEAT + 0.02, hip - way * 0.52])
            up = lean @ [0, 1, 0]
            for dx in (-0.46, 0, 0.46):
                leather.append(pad(foot + up * 1.24 + [dx, 0, 0], (0.47, 2.3, 0.4), 0.16, lean, 0.04))
            for dx in (-0.84, 0.84):
                dark.append(pad(foot + up * 1.16 + [dx, 0, way * 0.05], (0.3, 2.12, 0.52), 0.14, lean))
            dark.append(pad(foot + up * 1.2 - lean @ [0, 0, way * 0.2], (1.8, 2.34, 0.26), 0.12, lean))
            leather.append(pad(foot + up * 2.72, (0.98, 0.52, 0.34), 0.15, lean, 0.04))
            for dx in (-0.2, 0.2):
                metal.append(tube([foot + up * 2.3 + [dx, 0, 0], foot + up * 2.6 + [dx, 0, 0]], 0.035))
            trim.append(pad((x, FLOOR + 0.34, hip - way * 0.12), (1.5, 0.72, 1.25), 0.08))
        if row != "Front":
            dark.append(pad((0, SEAT + 0.42, hip - way * 0.02), (0.66, 0.3, 1.2), 0.12))
            trim.append(pad((0, SEAT - 0.2, hip - way * 0.1), (0.7, 1.0, 1.2), 0.08))
    trim.append(pad((0, SEAT - 0.1, -1.7), (0.9, 1.1, 2.6), 0.16))

    # Floor and headliner, curving into the sides.
    carpet.append(sheet([(-WALL, FLOOR), (WALL + 0.2, FLOOR)], -3.4, 6.5))
    for z in (2.55, 3.4):
        for x in (-1.45, 1.45):
            carpet.append(pad((x, FLOOR + 0.03, z), (2.2, 0.08, 0.8), 0.03))
    arc = [(-WALL, TOP - 0.56), (-WALL + 0.05, TOP - 0.34), (-WALL + 0.17, TOP - 0.17), (-WALL + 0.38, TOP - 0.06), (-2.0, TOP - 0.02), (0, TOP), (2.0, TOP - 0.02), (WALL - 0.1, TOP - 0.05)]
    lining.append(sheet(arc, -2.35, 6.5, True))

    # The street side: panels below, windows above, posts between.
    trim.append(pad((-WALL, 2.2, 1.5), (0.16, 1.4, 9.9), 0.05))
    dark.append(pad((-WALL - 0.02, 3.5, 1.5), (0.2, 1.3, 9.9), 0.08))
    trim.append(pad((-WALL + 0.03, 4.14, 1.5), (0.3, 0.2, 9.9), 0.09))
    gaps = [(-2.4, -0.2), (0.3, 3.2), (3.7, 5.9)]
    for z in (0.0, 3.4, 6.05):
        lining.append(pad((-WALL + 0.02, 4.8, z + 0.05), (0.22, 1.4, 0.52 if z < 6 else 0.6), 0.09))
    for a, b in gaps[1:] + gaps[:1]:
        mid, long = (a + b) / 2, b - a
        dark.append(pad((-WALL + 0.2, 3.35, mid), (0.42, 0.2, min(1.7, long * 0.6)), 0.09))      # armrest
        metal.append(pad((-WALL + 0.14, 3.75, mid + 0.55), (0.1, 0.12, 0.46), 0.045))            # handle
        ring = [(-WALL + 0.1, 2.35 + 0.34 * np.sin(t), mid - 0.55 + 0.34 * np.cos(t)) for t in np.linspace(0, 2 * np.pi, 25)[:-1]]
        metal.append(tube(ring, 0.025, 6, True))                                                 # speaker
        led.append(tube([(-WALL + 0.11, 2.95, a + 0.1), (-WALL + 0.11, 2.95, b - 0.1)], 0.022, 6))
    led.append(tube([(-WALL + 0.13, TOP - 0.3, -2.2), (-WALL + 0.13, TOP - 0.3, 6.3)], 0.02, 6))
    # The back wall.
    trim.append(pad((0, 3.2, 6.4), (2 * WALL - 0.1, 1.9, 0.16), 0.05))
    lining.append(pad((0, 5.6, 6.28), (2 * WALL - 0.3, 0.5, 0.16), 0.08))

    # The dash, the wheel and the screen.
    lean = turn_x(-0.5)
    trim.append(pad((0, 3.5, -3.5), (2 * WALL, 1.5, 1.1), 0.3))
    dark.append(pad((0, 4.2, -3.45), (2 * WALL, 0.28, 1.2), 0.13))
    dark.append(pad((-SIDE, 4.36, -3.2), (1.3, 0.3, 0.6), 0.15))
    ring = np.array([(0.62 * np.cos(t), 0.62 * np.sin(t), 0) for t in np.linspace(0, 2 * np.pi, 33)[:-1]]) @ lean.T + [-SIDE, 3.95, -2.72]
    dark.append(tube(ring, 0.062, 8, True))
    dark.append(pad((-SIDE, 3.95, -2.76), (0.46, 0.36, 0.16), 0.07, lean))
    for a in (0, np.pi, -np.pi / 2):
        end = np.array([0.6 * np.cos(a), 0.6 * np.sin(a), 0]) @ lean.T
        dark.append(tube([(-SIDE, 3.95, -2.76), np.array([-SIDE, 3.95, -2.72]) + end], 0.05))
    trim.append(tube([(-SIDE, 3.92, -2.8), (-SIDE, 3.6, -3.3)], 0.1))
    trim.append(pad((0, 4.05, -3.0), (1.36, 0.88, 0.08), 0.035, turn_x(-0.2)))

    made = []

    def add(name, bits, color, material, **more):
        whole = []
        for v, f in bits:
            nv, nf, nn, _ = normals(v, f, 50)
            whole.append(Piece(group, name, nv, nf, None, nn))
        one = join(whole, name)
        one.uv = None
        one.more = dict({"Color": color, "Material": material}, **more)
        made.append(one)

    add("Leather", leather, [118, 80, 54], "Leather")
    add("Edging", dark, [38, 35, 35], "Leather")
    add("Trim", trim, [44, 43, 45], "SmoothPlastic")
    add("Lining", lining, [140, 135, 128], "Fabric")
    add("Carpet", carpet, [36, 35, 37], "Fabric")
    add("Metal", metal, [172, 174, 178], "Metal", Reflectance=0.12)
    add("Glow", led, [112, 128, 255], "Neon")
    add("DomeLens", [pad((0, TOP - 0.02, 3.0), (1.0, 0.08, 0.6), 0.035)], [255, 232, 204], "Neon")
    glass = []
    for a, b in gaps:
        glass.append(sheet([(-WALL, 4.2), (-WALL, 5.44)], a - 0.1, b + 0.1, True))
    v = np.array([(x, y, z) for x in (-WALL, WALL) for y, z in ((4.15, 6.4), (5.42, 6.3))])
    glass.append((v, np.array([(0, 1, 2), (1, 3, 2)])))
    v = np.array([(x, y, z) for x in (-WALL, WALL) for y, z in ((4.72, -3.08), (5.86, -2.42))])
    glass.append((v, np.array([(0, 2, 1), (1, 2, 3)])))
    add("Glass", glass, [70, 80, 92], "Glass", Transparency=0.62)
    # The screen carries its own light.
    at = np.array([(x, y, 0.05) for x in (-0.62, 0.62) for y in (-0.38, 0.38)]) @ turn_x(-0.2).T + [0, 4.05, -3.0]
    made.append(Piece(group, "Screen", at, np.array([(0, 2, 1), (1, 2, 3)]), np.array([(0, 1), (0, 0), (1, 1), (1, 0)], float), np.tile(turn_x(-0.2) @ [0, 0, 1], (4, 1)), map_picture(), {"Color": [255, 255, 255], "Material": "SmoothPlastic"}))
    return made
