"""Heads for clay.py: skin, features, hair and whatever is worn."""
import numpy as np
from scipy.spatial import cKDTree
from scipy.cluster.vq import kmeans2
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

# How many strands, pieces to a strand, how fat, and how much the hair under them puffs out.
CURLY = {"Kyree": (190, 1, 1.75, 0), "Mike": (130, 1, 2.0, 0.045), "Raman": (62, 3, 1.85, 0.03), "Damari": (69, 3, 1.9, 0.02), "Neighbor": (80, 1, 2.1, 0.07), "OfficerB": (20, 1, 1.8, 0)}
# Hair that is one full shape already takes more eggs than the usual 7.
FULL = {"Kyree": 18}


# How thick the hair is above the lip, beside the mouth and on the chin.
BEARDS = {
    "Kyree": {"lip": 0.62, "chin": 0.92}, "Damari": {"lip": 0.42, "chin": 0.30}, "Mike": {"lip": 0.75, "side": 0.6, "chin": 0.85},
    "Raman": {"lip": 0.9, "side": 0.35, "chin": 0.42}, "OfficerA": {"lip": 0.75, "tint": (96, 66, 44)}, "Driver": {"lip": 0.6, "chin": 0.6},
}
BROWS = {"Raman": 1.35, "Mike": 1.15, "OfficerB": 0.7, "Neighbor": 0.65}
BROW_TINTS = {"OfficerA": (92, 64, 44), "OfficerC": (62, 50, 46)}


def light(c):
    return np.asarray(c, float) @ [0.3, 0.59, 0.11]


def bits(mesh):
    """The separate bits of a mesh, as lists of triangles, biggest first."""
    _, same = np.unique(np.round(mesh.v, 4), axis=0, return_inverse=True)
    f = same.reshape(-1)[mesh.f]
    n = same.max() + 1
    link = coo_matrix((np.ones(len(f) * 2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), shape=(n, n))
    _, label = connected_components(link, directed=False)
    own = label[f[:, 0]]
    out = [np.where(own == i)[0] for i in np.unique(own)]
    return sorted(out, key=len, reverse=True)


def patches(p, name, points, normals, colors, k, thick, fat=1.9, joint="Head", **more):
    import clay
    if len(points) < k * 6:
        return
    _, mine = kmeans2(points, k, minit="++", seed=2)
    for j in range(k):
        own = mine == j
        if own.sum() > 5:
            p.put(name, joint, clay.patch(points[own], normals[own], thick, fat), np.median(colors[own], 0), **more)


def along(points, k):
    """Cuts a long thin bit into k lengths."""
    c = points - points.mean(0)
    way = np.linalg.svd(c, full_matrices=False)[2][0]
    t = np.argsort(np.argsort(c @ way)) * k // len(points)
    return [points[t == j] for j in range(k)]


def egg(at, size, turn=None):
    return np.array(at, float), np.array(size, float) / 2, np.eye(3) if turn is None else turn


def tilt(z):
    return np.array([[np.cos(z), -np.sin(z), 0], [np.sin(z), np.cos(z), 0], [0, 0, 1]])


def head(p):
    import clay
    skull, face = p.pieces["Skull"], p.pieces["FaceRest"]
    who = skull.info["Group"]
    loose = bits(face)
    a, b = skull.sample(9000), face.sample(12000, loose[0])
    tone = np.array(skull.color)
    eye = {s: p.pieces["Eye" + s] for s in "LR"}
    unit = np.ptp(eye["R"].v, axis=0)[0]
    mid = {s: (e.v.max(0) + e.v.min(0)) / 2 for s, e in eye.items()}
    level = mid["R"][1]
    mouth = (p.pieces["Teeth"].v.max(0) + p.pieces["Teeth"].v.min(0)) / 2
    # The picture's face has the inside of the mouth too: only what is in front counts.
    ahead_ = np.zeros(len(b[0]))
    tree = cKDTree(b[0][:, :2])
    for i, near in enumerate(tree.query_ball_point(b[0][:, :2], 0.014)):
        ahead_[i] = b[0][near][:, 2].min()
    shown = (b[0][:, 2] - ahead_ < 0.035) | (np.abs(b[0][:, 0]) > 0.17)
    b = [k[shown] for k in b]
    points, normals, _ = [np.concatenate(x) for x in zip(a, b)]
    x, y, z = points.T
    broad = np.percentile(np.abs(x[(y > level + 0.1)]), 98)
    chin = b[0][:, 1].min()
    # A few big smooth shapes for the head; nose, ears and eyes are added after.
    ears = (np.abs(x) > broad * 0.93) & (y < level + 0.08) & (y > mouth[1] - 0.03)
    crown, back = points[:, 1].max(), points[y > level][:, 2].max()
    front = points[np.abs(y - (level + 0.10)) < 0.05][:, 2].min()
    deep = (back - front) / 2
    gate_z = b[0][(np.abs(b[0][:, 0]) < 0.03) & (np.abs(b[0][:, 1] - mouth[1]) < 0.03)][:, 2].min()

    def across(h):
        return np.percentile(np.abs(b[0][np.abs(b[0][:, 1] - h) < 0.02][:, 0]), 97)

    jaw = min(across(mouth[1]), broad * 0.90)
    top, bottom = level + 0.20, chin + 0.012
    face_front = min(front + 0.012, gate_z + 0.030)
    middle = lambda *at: np.array(at, float)
    eggs = [
        (middle(0, (crown + level) / 2 - 0.01, (front + back) / 2), middle(broad * 0.96, (crown - level) / 2 + 0.03, deep * 0.98), np.eye(3)),
        (middle(0, (top + bottom) / 2, face_front + 0.27), middle(broad * 0.93, (top - bottom) / 2, 0.27), np.eye(3)),
        (middle(0, mouth[1] + 0.045, gate_z + 0.30), middle(jaw * 0.95, 0.185, 0.265), np.eye(3)),
        (middle(0, chin + 0.075, gate_z + 0.150), middle(jaw * 0.62, 0.072, 0.122), np.eye(3)),
    ]
    for one in eggs:
        p.put("Head", "Head", one, tone)
    for name, joint, low_, high_ in (("Neck", "Head", 0.0, 0.26), ("Throat", "Chest", -0.20, 0.02)):
        at = np.array(p.joints["Head"])
        ring = points[(np.abs(y - at[1] - 0.04) < 0.05)]
        r = np.percentile(np.abs(ring[:, 0]), 85) * (0.95 if name == "Neck" else 1.0)
        z_ = (np.percentile(ring[:, 2], 8) + np.percentile(ring[:, 2], 92)) / 2
        lean = np.array([[1, 0, 0], [0, 0.985, 0.17], [0, -0.17, 0.985]])
        p.put(name, joint, (np.array([0, at[1] + (low_ + high_) / 2, z_]), np.array([r, (high_ - low_) / 2, r]), lean), tone * 0.95, "Tube")
        if name == "Throat": # a ball the head turns on, so a bent neck has no edge
            p.put(name, joint, (np.array([0, at[1] + 0.02, z_]), np.array([r, r * 0.8, r]) * 1.01, np.eye(3)), tone * 0.95)

    def ahead(px, py):
        """How far forward the smooth head comes at a spot, and which way it faces."""
        best, way = 9.0, np.array([0, 0, -1.0])
        for c, r, t in eggs:
            # |T'(o + s d - c) / r| = 1 with d straight back
            o = t.T @ (np.array([px, py, -2.0]) - c) / r
            d = t.T @ np.array([0, 0, 1.0]) / r
            A, B, C = d @ d, 2 * o @ d, o @ o - 1
            D = B * B - 4 * A * C
            if D > 0:
                s = (-B - np.sqrt(D)) / (2 * A)
                if -2.0 + s < best:
                    best = -2.0 + s
                    way = t @ ((o + s * d) / r)
        return best, way / np.linalg.norm(way)

    def onto(name, px, py, size, color, lift=0.0, lean=0.0, **more):
        """Lays a small egg on the face, turned the way the face turns there."""
        pz, n = ahead(px, py)
        if pz > 5:
            return
        x_ = np.cross([0, 1.0, 0], n)
        x_ /= np.linalg.norm(x_)
        if x_[0] < 0:
            x_ = -x_
        y_ = np.cross(n, x_)
        if y_[1] < 0:
            y_ = -y_
        cx, cy = np.cos(lean) * x_ + np.sin(lean) * y_, -np.sin(lean) * x_ + np.cos(lean) * y_
        p.put(name, "Head", (np.array([px, py, pz]) + n * lift, np.array(size) / 2, np.stack([cx, cy, np.cross(cx, cy)], 1)), color, **more)

    brow_tint = np.array(p.pieces["Hair"].color) * 0.9 if "Hair" in p.pieces else np.array(BROW_TINTS.get(who, (34, 25, 22)))
    bright, base = light(b[2]), light(tone)
    warm = b[2][:, 0] / np.maximum(b[2][:, 1], 1)
    x, y, z = b[0].T
    for s, side in (("L", -1), ("R", 1)):
        ex = mid[s][0]
        lean = 0.07 * side
        onto("Socket", ex, level, [unit * 1.40, unit * 0.98, 0.030], tone * 0.92, -0.006, lean)
        onto("Eye", ex, level, [unit * 0.98, unit * 0.46, 0.036], (226, 221, 214), 0.004, lean)
        onto("Iris", ex, level + 0.002, [unit * 0.44, unit * 0.43, 0.014], (62, 38, 26), 0.017, 0)
        onto("Pupil", ex, level + 0.002, [unit * 0.19, unit * 0.19, 0.008], (10, 8, 8), 0.022, 0)
        onto("Glint", ex + 0.007, level + 0.010, [0.008, 0.008, 0.004], (255, 255, 255), 0.026, 0, material="Neon")
        onto("Lid", ex, level + unit * 0.33, [unit * 1.12, unit * 0.28, 0.050], tone * 0.80, 0.004, lean)
        onto("Lash", ex, level + unit * 0.205, [unit * 1.00, unit * 0.075, 0.050], (24, 17, 16), 0.004, lean)
        onto("UnderLid", ex, level - unit * 0.29, [unit * 1.02, unit * 0.20, 0.042], tone * 0.90, 0.002, lean)
        onto("Shut", ex, level + 0.002, [unit * 1.08, unit * 0.46, 0.056], tone * 0.82, 0.004, lean, Face="Blink")
        # Brows: up from the nose, over, and down to a point.
        for i, (bx, by, w, h, way) in enumerate(((0.045, 0.073, 0.062, 0.026, 0.22), (0.072, 0.081, 0.070, 0.027, 0.14), (0.100, 0.084, 0.070, 0.024, -0.04), (0.128, 0.079, 0.062, 0.018, -0.24), (0.150, 0.071, 0.046, 0.012, -0.40))):
            onto("Brow", side * bx * unit / 0.09, level + by * unit / 0.09, [w, h * BROWS.get(who, 1), 0.016], brow_tint, 0.003, way * side)
        # Ears: a rim, a lobe and a hollow.
        q = points[ears & (np.sign(points[:, 0]) == side)]
        if len(q) > 80:
            c, size = (q.max(0) + q.min(0)) / 2, np.ptp(q, axis=0)
            c[0] = side * (broad * 0.965)
            turn = clay.turned(np.array([1.0, -0.10, 0.12 * side, 0]))
            turn = np.asarray(turn, float)
            p.put("Ear", "Head", (c, np.array([0.040, size[1] * 0.46, min(size[2], 0.17) * 0.5]), turn), tone * 0.96)
            p.put("EarIn", "Head", (c + [side * 0.024, 0.012, -0.012], np.array([0.020, size[1] * 0.26, 0.042]), turn), tone * 0.72)
    # The nose, from the real one's bridge, tip and wings.
    on = (np.abs(x) < 0.012) & (y > mouth[1] + 0.05) & (y < level)
    tip = b[0][on][b[0][on][:, 2].argmin()]
    wing = (np.abs(x) > 0.02) & (np.abs(x) < 0.085) & (np.abs(y - tip[1]) < 0.035) & (z < tip[2] + 0.085)
    half = np.percentile(np.abs(x[wing]), 90) if wing.sum() > 30 else 0.055
    start = np.array([0, level + 0.005, ahead(0, level)[0] + 0.018])
    end = tip + [0, 0.018, 0.036]
    long = end - start
    turn = clay.upright(-long)
    p.put("Bridge", "Head", ((start + end) / 2, np.array([0.030, np.linalg.norm(long) * 0.66, 0.030]), turn), tone * 1.02)
    p.put("Tip", "Head", egg(tip + [0, 0.004, 0.036], [half * 1.30, 0.066, 0.076]), tone * 1.03)
    for side in (-1, 1):
        p.put("Wing", "Head", egg([side * half * 0.66, tip[1] - 0.004, tip[2] + 0.062], [half * 0.74, 0.046, 0.074]), tone * 0.99)
        p.put("Nostril", "Head", egg([side * half * 0.42, tip[1] - 0.024, tip[2] + 0.040], [half * 0.42, 0.014, 0.030]), tone * 0.40)
    # The mouth.
    red = (np.abs(x) < 0.115) & (np.abs(y - mouth[1]) < 0.075) & (z < mouth[2] + 0.02) & (warm > np.median(warm) * 1.10) & (bright > base * 0.35)
    many = red.sum() > 60
    gate = np.median(y[red]) if many else mouth[1]
    wide = np.clip(np.percentile(np.abs(x[red]), 92) if many else 0.080, 0.066, 0.088)
    tall = np.clip(np.ptp(np.percentile(y[red], [6, 94])) if many else 0.06, 0.055, 0.080)
    pink = np.median(b[2][red], 0) if many else tone * [0.85, 0.62, 0.6]
    for i in (-1, 1):
        onto("LipTop", i * wide * 0.34, gate + tall * 0.21, [wide * 1.22, tall * 0.42, 0.040], pink * 0.84, 0.002, -0.15 * i)
    onto("LipBottom", 0, gate - tall * 0.24, [wide * 1.45, tall * 0.56, 0.046], pink * 1.02, 0.002)
    onto("MouthRest", 0, gate, [wide * 1.7, 0.006, 0.043], pink * 0.36, 0.002, Face="Rest")
    for name, w, h, teeth in (("Ah", 1.15, 0.85, True), ("Oh", 0.74, 0.90, False), ("Ee", 1.5, 0.50, True), ("Shock", 1.0, 1.2, True), ("Mad", 1.45, 0.66, True)):
        onto("Mouth" + name, 0, gate - tall * 0.08, [wide * w, tall * h, 0.050], (44, 18, 18), 0.004, Face=name)
        if teeth:
            onto("Teeth" + name, 0, gate + tall * (h * 0.5 - 0.32), [wide * w * 0.70, tall * 0.20, 0.046], (232, 226, 214), 0.008, Face=name)
    # Beards: small overlapping dots on the skin, darker where the hair is thicker.
    beard = BEARDS.get(who, {})
    lip, dark_hair = tall / 2, np.array(beard.get("tint", (30, 22, 21)), float)
    gap = 0.025
    for row, py in enumerate(np.arange(chin - 0.02, gate + 0.14, gap * 0.87)):
        for px in np.arange(-0.231, 0.232, gap) + (row % 2) * gap / 2:
            u, d = abs(px), py - gate
            thick = 0.0
            if abs(d - (lip + 0.017 - 1.6 * u * u)) < 0.013 and 0.006 < u < wide * 1.22:
                thick = max(thick, beard.get("lip", 0))
            if wide * 1.08 < u < wide * 1.42 and -0.11 < d < lip + 0.004:
                thick = max(thick, beard.get("side", 0))
            if d < -lip - 0.022 and u < 0.115 + (d + lip) * 0.1:
                thick = max(thick, beard.get("chin", 0))
            if thick > 0:
                onto("Beard", px, py, [0.043, 0.043, 0.008], tone * (1 - thick) + dark_hair * thick, 0.0)
    tufts = [t for t in loose[2:] if 20 < len(t) < 60]
    dice = np.random.default_rng(5)
    for t in tufts[:: max(1, len(tufts) // 36)]:
        p.put("BeardCurl", "Head", clay.blob(face.v[np.unique(face.f[t])], 2.1), np.array([30, 23, 22]) * dice.uniform(0.7, 1.4), material="Fabric")
    # Hair cut close, on the smooth head.
    sides = (light(a[2]) < base * 0.60) & (a[0][:, 1] > mouth[1] + 0.02) & (a[1][:, 1] > -0.5) & ~((a[0][:, 1] < level + 0.20) & (a[0][:, 2] < front + 0.16))
    if who in FULL: # painted shade inside the ears is not hair
        for one in [q for q in p.parts if q["n"] == "Ear"]:
            sides &= np.abs(a[0] - one["at"]).max(1) > np.max(one["size"]) * 0.62
    if sides.sum() > 100:
        q, n, c = a[0][sides], a[1][sides], np.minimum(a[2][sides], 70)
        _, mine = kmeans2(q, 26, minit="++", seed=2)
        for j in range(26):
            own = mine == j
            if own.sum() > 8:
                p.put("Shave", "Head", clay.patch(q[own], n[own], 0.026, 2.25), np.median(c[own], 0), material="Fabric")
    if "Hair" in p.pieces:
        hair(p, who)


def hair(p, who):
    import clay
    mesh = p.pieces["Hair"]
    loose = bits(mesh)
    count, cut, fat, puff = CURLY.get(who, (60, 2, 1.8, 0))
    q = mesh.sample(4000, loose[0])
    color = np.array(mesh.color)
    for one in clay.fit(q[0] + q[1] * puff, q[1], FULL.get(who, 7), 400, most=2.5, soft=0.02):
        p.put("Hair", "Head", one, color * 0.75, material="Fabric")
    strands = [b for b in loose[1:] if len(b) > 20] or loose[1:]
    middles = np.array([mesh.v[np.unique(mesh.f[b])].mean(0) for b in strands])
    if len(strands) > count: # a spread of them: always the one farthest from those already picked
        chosen, gap = [0], np.linalg.norm(middles - middles[0], axis=1)
        while len(chosen) < count:
            chosen.append(int(gap.argmax()))
            gap = np.minimum(gap, np.linalg.norm(middles - middles[chosen[-1]], axis=1))
        strands = [strands[i] for i in chosen]
    dice, middle = np.random.default_rng(7), middles.mean(0)
    for b in strands:
        tone = color * dice.uniform(0.75, 1.9) * (0.62 if who in FULL else 1)
        for piece in along(mesh.v[np.unique(mesh.f[b])], cut):
            if len(piece) > 3:
                c, r, t = clay.blob(piece, fat)
                order = np.argsort(-r)
                r, t = r[order], t[:, order]
                t[:, 2] = np.cross(t[:, 0], t[:, 1])
                if cut == 1: # a tight curl, as a soft knob
                    r = np.array([np.clip(r[0], 0.036, 0.060), np.clip(r[1], 0.032, 0.046), np.clip(r[2], 0.028, 0.042)])
                    c = c - (c - middle) * 0.06
                else:
                    r = np.array([r[0] * 1.15, np.clip(r[1], 0.014, 0.034), np.clip(r[2], 0.014, 0.034)])
                p.put("Curl", "Head", (c, r, t), tone, material="Fabric")


def ring(p, name, joint, color, middle, wide, deep, tall, count=28, open_=0.0):
    """Upright slats that overlap all the way round a neck, leaning in a little."""
    for i in range(count):
        t = (i + 0.5) / count * 2 * np.pi
        out = np.array([np.sin(t) / wide, 0, -np.cos(t) / deep])
        out /= np.linalg.norm(out)
        up = np.array([0, 1.0, 0]) - out * 0.16
        up /= np.linalg.norm(up)
        c = middle + np.array([np.sin(t) * wide, -open_ * max(0, np.cos(t)) ** 2, -np.cos(t) * deep])
        p.put(name, joint, (c, np.array([8.5 * wide / count, tall / 2, 0.020]), np.stack([np.cross(up, out), up, out], 1)), np.array(color) * (1 + 0.05 * (i % 2)), material="Fabric")


def extras(p):
    import clay
    if "Collar" not in p.pieces and "Hood" not in p.pieces and "TopChest" in p.pieces:
        neck = [q for q in p.parts if q["n"] == "Throat"][0]
        r = neck["size"][0] / 2
        ring(p, "NeckBand", "Chest", p.pieces["TopChest"].color * 0.97, np.array(p.joints["Head"]) + [0, -0.115, 0.012], r * 1.12, r * 1.12, 0.075, 18, 0.055)
    if "Vest" in p.pieces:
        v = p.pieces["Vest"].v
        y = v[:, 1].max() - 0.42
        row = v[(np.abs(v[:, 0]) < 0.25) & (np.abs(v[:, 1] - y) < 0.08)]
        p.put("PoliceBack", "Chest", egg([0, y, row[:, 2].max() + 0.012], [0.62, 0.17, 0.01]), (240, 242, 246), "Sign", Text="POLICE", Side="Back")
        p.put("PoliceFront", "Chest", egg([0.2, y + 0.02, row[:, 2].min() - 0.012], [0.30, 0.085, 0.01]), (240, 242, 246), "Sign", Text="POLICE", Side="Front")
    # name: how many eggs, material
    fitted = {"Hood": (9, "Fabric"), "Vest": (12, "Fabric"), "Cap": (7, "Fabric"), "Visor": (3, None), "Brim": (3, "Fabric"), "Straps": (0, "Fabric")}
    for name, (k, material) in fitted.items():
        if name in p.pieces and k:
            p.body(name, p.pieces[name].joint, [name], k, material, 0.7)
        elif name in p.pieces:
            m = p.pieces[name]
            q = m.sample(4000)
            patches(p, name, *q, 22, 0.022, 2.0, m.joint, material=material)
    if "Collar" in p.pieces:
        m = p.pieces["Collar"]
        q, _, _ = m.sample(4000)
        low, high = np.percentile(q[:, 1], [2, 96])
        band = q[q[:, 1] > low + (high - low) * 0.5]
        cx, cz = np.percentile(np.abs(band[:, 0]), 90), np.percentile(band[:, 2], [6, 94])
        ring(p, "Collar", m.joint, m.color, np.array([0, (low + high) / 2 - 0.02, cz.mean()]), cx * 0.90, np.ptp(cz) * 0.45, (high - low) * 1.2, 20, 0.05)
    for name, k in (("CordL", 4), ("CordR", 4), ("Chain", 0), ("Pendant", 1), ("Glasses", 0), ("Stud", 1), ("Hoops", 2)):
        if name not in p.pieces:
            continue
        m = p.pieces[name]
        metal = {"material": m.info["Material"]} if m.info.get("Material") else {}
        if k:
            for piece in along(m.v, k):
                p.put(name, m.joint, clay.blob(piece, 1.7), m.color, **metal)
        else:
            q = m.sample(2500)
            n = {"Chain": 22, "Glasses": 26}[name]
            _, mine = kmeans2(q[0], n, minit="++", seed=1)
            for j in range(n):
                if (mine == j).sum() > 5:
                    p.put(name, m.joint, clay.blob(q[0][mine == j], 1.8), m.color, **metal)
    for name, grow in (("Belt", 0.96), ("CapBand", 1.0)):
        if name in p.pieces:
            m = p.pieces[name]
            q = m.v
            if name == "Belt": # the buckle and pouches stick out further than the belt
                lo, hi = np.percentile(q[:, 1], [25, 60])
                q = m.sample(3000)[0]
                q = np.concatenate([q, q * [-1, 1, 1]])
                q = q[(q[:, 1] > lo) & (q[:, 1] < lo + 0.13)]
            lo, hi = np.percentile(q, 2, 0), np.percentile(q, 98, 0)
            p.put(name, m.joint, egg((lo + hi) / 2, (hi - lo) * [grow, 1, grow]), m.color, "Tube", material=m.info.get("Material") or "SmoothPlastic")
    for name in ("ZipPull", "Badge", "CapBadge", "Radio"):
        if name in p.pieces:
            m = p.pieces[name]
            lo, hi = m.v.min(0), m.v.max(0)
            p.put(name, m.joint, egg((lo + hi) / 2, hi - lo), m.color, "Block" if name in ("Radio", "ZipPull") else "Egg", **({"material": m.info["Material"]} if m.info.get("Material") else {}))
    for name, piece in p.info.items():
        if piece.get("Block"):
            p.put(name, piece["Joint"], egg(piece["Middle"], piece["Size"]), piece["Color"], piece["Block"], material=piece["Material"])
