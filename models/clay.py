"""People made only of plain rounded parts, shaped after the detailed ones.

    python clay.py <folder with the packs> <who> [<who> ...]

For each person it finds the few dozen egg shapes that best fill every piece of the
detailed body, colors them from its pictures, and writes course/crew/<who>.json.
These are the people the game uses until the detailed ones have been uploaded.
Needs jax as well as what people.py needs.
"""
import json
import os
import sys

import jax
import jax.numpy as jnp
import numpy as np
import trimesh
from scipy.cluster.vq import kmeans2
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.abspath(__file__))
rng = np.random.default_rng(4)
# Details nobody sees from far away.
FINE = {"Print", "Beard", "BeardCurl", "Glint", "Pupil", "EarIn", "Nostril", "Socket", "UnderLid", "Lid", "Straps", "Chain", "Pendant", "Stud", "Hoops", "CordL", "CordR", "Glasses", "NeckBand", "HemEdge", "Badge", "CapBadge", "ZipPull", "PoliceFront", "MouthRest"}


def turned(q):
    """Quaternions to matrices whose columns are the egg's axes."""
    q = q / jnp.linalg.norm(q, axis=-1, keepdims=True)
    w, x, y, z = q[..., 0], q[..., 1], q[..., 2], q[..., 3]
    return jnp.stack([jnp.stack([1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], -1), jnp.stack([2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], -1), jnp.stack([2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)], -1)], -2)


def away(p, x):
    """About how far points are from each egg."""
    c, r, q = p[:, :3], jnp.exp(p[:, 3:6]), p[:, 6:]
    local = jnp.einsum("nkj,kji->nki", x[:, None] - c[None], turned(q))
    a = jnp.linalg.norm(local / r + 1e-9, axis=-1)
    b = jnp.linalg.norm(local / r ** 2 + 1e-9, axis=-1)
    return a * (a - 1) / b


def loss(p, skin, near, depth, soft, most):
    join = lambda d: -soft * jax.nn.logsumexp(-d / soft, axis=1)
    on, off = join(away(p, skin)), join(away(p, near))
    r = jnp.exp(p[:, 3:6])
    thin = jnp.sum(jnp.clip(jnp.max(r, 1) / jnp.min(r, 1) - most, 0) ** 2)
    return jnp.mean(jnp.sqrt(on ** 2 + 1e-6)) + 0.6 * jnp.mean(jnp.sqrt((off - depth) ** 2 + 1e-6)) + 2e-3 * thin


step = jax.jit(jax.value_and_grad(loss))


@jax.jit
def adam(p, m, v, i, rate, *args):
    _, g = step(p, *args)
    m, v = 0.9 * m + 0.1 * g, 0.99 * v + 0.01 * g * g
    return p - rate * (m / (1 - 0.9 ** i)) / (jnp.sqrt(v / (1 - 0.99 ** i)) + 1e-8), m, v


def fit(points, normals, k, rounds=420, most=4.0, soft=0.008):
    """The k eggs that together come closest to a surface."""
    size = np.ptp(points, axis=0).max()
    pick = rng.choice(len(points), 700)
    skin = points[pick]
    depth = rng.uniform(-0.10, 0.09, 700) * size
    near = points[pick] + normals[pick] * depth[:, None]
    # How deep those really are, going by the closest bit of surface.
    dist, at = cKDTree(points).query(near)
    depth = dist * np.sign(np.einsum("ij,ij->i", near - points[at], normals[at]) + 1e-12)
    inner = points - normals * size * 0.08
    middle, mine = kmeans2(inner, k, minit="++", seed=3)
    p = np.zeros((k, 10))
    for j in range(k):
        own = points[mine == j] if (mine == j).sum() > 3 else points
        p[j, :3] = middle[j]
        p[j, 3:6] = np.log(np.clip(own.std(0) * 1.3, size * 0.03, size))
        p[j, 6] = 1
    p[:, 6:] += rng.normal(0, 0.02, (k, 4))
    scale = lambda z: jnp.asarray(z / size, jnp.float32)
    p[:, :3] /= size
    p[:, 3:6] -= np.log(size)
    p = jnp.asarray(p, jnp.float32)
    m = v = jnp.zeros_like(p)
    a, b, c = scale(skin), scale(near), scale(depth)
    for i in range(1, rounds + 1):
        rate = 0.02 if i < rounds * 0.5 else 0.008 if i < rounds * 0.8 else 0.003
        p, m, v = adam(p, m, v, i, rate, a, b, c, max(soft, 0.02) if i < rounds * 0.5 else soft, most)
    p = np.asarray(p, float)
    return [(p[j, :3] * size, np.exp(p[j, 3:6]) * size, np.asarray(turned(jnp.asarray(p[j, 6:])))) for j in range(k)]


def lifted(egg, floor):
    """Squashes an egg upward so that nothing of it hangs below a height."""
    c, r, t = egg
    half = np.sqrt(((t[1] * r) ** 2).sum())
    if c[1] - half >= floor:
        return egg
    top = c[1] + half
    if top - floor < 0.03:
        return None
    size = np.diag([1, (top - floor) / 2 / half, 1])
    u, s, _ = np.linalg.svd(size @ t @ np.diag(r))
    if np.linalg.det(u) < 0:
        u[:, 2] *= -1
    return np.array([c[0], (top + floor) / 2, c[2]]), s, u


def patch(points, normals, thick, fat=1.9):
    """One flat egg lying on a bit of surface."""
    c = points.mean(0)
    n = normals.mean(0)
    n /= np.linalg.norm(n) + 1e-9
    flat = points - c - np.outer((points - c) @ n, n)
    _, s, axes = np.linalg.svd(flat, full_matrices=False)
    x, y = axes[0], np.cross(n, axes[0])
    r = np.array([np.std(flat @ x) * fat, np.std(flat @ y) * fat, thick])
    return c, np.maximum(r, 0.004), np.stack([x, y, np.cross(x, y)], 1)


def blob(points, fat=1.75):
    """One egg round some points."""
    c = points.mean(0)
    _, s, axes = np.linalg.svd(points - c, full_matrices=False)
    x, y = axes[0], axes[1]
    turn = np.stack([x, y, np.cross(x, y)], 1)
    return c, np.maximum(((points - c) @ turn).std(0) * fat, 0.006), turn


class Mesh:
    def __init__(self, geometry, info):
        self.info, self.name, self.joint = info, info["Name"], info.get("Joint")
        self.v = np.asarray(geometry.vertices, float) - np.array(info["Shift"])
        self.f = np.asarray(geometry.faces)
        self.color = np.array(info.get("Color") or [200, 200, 200], float)
        material = getattr(geometry.visual, "material", None)
        image = getattr(material, "baseColorTexture", None)
        self.image = None if image is None else np.asarray(image.convert("RGB"), float)
        self.uv = getattr(geometry.visual, "uv", None)

    def sample(self, count, faces=None):
        f = self.f if faces is None else self.f[faces]
        a, b, c = self.v[f[:, 0]], self.v[f[:, 1]], self.v[f[:, 2]]
        n = np.cross(b - a, c - a)
        area = np.linalg.norm(n, axis=1) + 1e-12
        i = rng.choice(len(f), count, p=area / area.sum())
        s, t = np.sqrt(rng.random(count)), rng.random(count)
        w = np.stack([1 - s, s * (1 - t), s * t], 1)
        points = w[:, :1] * a[i] + w[:, 1:2] * b[i] + w[:, 2:] * c[i]
        color = np.tile(self.color, (count, 1))
        if self.image is not None and self.uv is not None:
            uv = np.einsum("nk,nkj->nj", w, np.asarray(self.uv)[f[i]])
            h, wide = self.image.shape[:2]
            color = self.image[np.clip(((1 - uv[:, 1]) * h).astype(int), 0, h - 1), np.clip((uv[:, 0] * wide).astype(int), 0, wide - 1)]
        return points, n[i] / area[i, None], color


class Maker:
    def __init__(self, folder, who):
        base = os.path.join(folder, who)
        info = {p["Id"]: p for p in json.load(open(base + ".json"))}
        scene = trimesh.load(base + ".glb", process=False)
        self.pieces = {info[k]["Name"]: Mesh(g, info[k]) for k, g in scene.geometry.items() if k in info}
        self.info = {p["Name"]: p for p in info.values()}
        self.joints = json.load(open(base + ".joints.json"))
        self.parts = []

    def put(self, name, joint, egg, color, shape="Egg", **more):
        c, r, turn = egg
        self.parts.append({"n": name, "j": joint, "at": [round(float(x), 4) for x in c], "size": [round(float(x) * 2, 4) for x in r], "turn": [round(float(x), 4) for x in np.asarray(turn).reshape(-1)], "color": [int(np.clip(x, 0, 255)) for x in color], "shape": shape, **({"Fine": True} if name in FINE else {}), **more})

    def gather(self, names, count=6000):
        found = [self.pieces[n] for n in names if n in self.pieces]
        if not found:
            return None
        areas = np.array([np.linalg.norm(np.cross(m.v[m.f[:, 1]] - m.v[m.f[:, 0]], m.v[m.f[:, 2]] - m.v[m.f[:, 0]]), axis=1).sum() for m in found])
        got = [m.sample(max(200, int(count * a / areas.sum()))) for m, a in zip(found, areas)]
        return [np.concatenate(x) for x in zip(*got)]

    def body(self, name, joint, names, k, material=None, even=0.0, most=4.0, above=None, under=None, floor=None, **more):
        """Fills some pieces with k eggs, each colored like the skin nearest to it."""
        got = self.gather(names)
        if got is None:
            return
        points, normals, color = got
        if above is not None:
            keep = points[:, 1] > above
            points, normals, color = points[keep], normals[keep], color[keep]
        if under is not None:
            keep = ((points - under[0][0]) @ under[0][1])[:, 1] < under[1]
            points, normals, color = points[keep], normals[keep], color[keep]
        if joint in ("Chest", "Body"): # the same on both sides
            flip = np.array([-1.0, 1, 1])
            points, normals, color = np.concatenate([points, points * flip]), np.concatenate([normals, normals * flip]), np.concatenate([color, color])
        eggs = fit(points, normals, k, most=most)
        if floor is not None:
            eggs = [e for e in (lifted(e, floor) for e in eggs) if e]
        gap = np.stack([np.asarray(away(jnp.asarray(np.concatenate([c, np.log(r), quat(t)])[None], jnp.float32), jnp.asarray(points, jnp.float32)))[:, 0] for c, r, t in eggs], 1)
        mine = np.argmin(np.abs(gap), 1)
        whole = np.median(color, 0)
        for j, egg in enumerate(eggs):
            own = mine == j
            if own.sum() < 3:
                continue # buried in the others
            tone = np.median(color[own], 0) * (1 - even) + whole * even
            self.put(name, joint, egg, tone, **({"material": material} if material else {}), **more)
        print("  %-10s %2d eggs, off by %.3f" % (name, k, np.abs(np.min(gap, 1)).mean()))


def quat(m):
    m = np.asarray(m, float)
    k = np.array([[m[0, 0] - m[1, 1] - m[2, 2], 0, 0, 0], [m[0, 1] + m[1, 0], m[1, 1] - m[0, 0] - m[2, 2], 0, 0], [m[0, 2] + m[2, 0], m[1, 2] + m[2, 1], m[2, 2] - m[0, 0] - m[1, 1], 0], [m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1], m.trace()]]) / 3
    w, v = np.linalg.eigh(k)
    x, y, z, s = v[:, -1]
    return np.array([s, x, y, z])


def tube(points, low, high, frame, grow=1.0):
    """A round or oval cylinder round the points between two heights along a frame's y."""
    c, turn = frame
    q = (points - c) @ turn
    q = q[(q[:, 1] > low) & (q[:, 1] < high)]
    a, b = np.percentile(q[:, 0], [2, 98]), np.percentile(q[:, 2], [2, 98])
    middle = c + turn @ np.array([a.mean(), (low + high) / 2, b.mean()])
    return middle, np.array([np.ptp(a) * grow, high - low, np.ptp(b) * grow]) / 2, turn


def upright(way):
    """A frame whose y runs along a limb, up."""
    y = way / np.linalg.norm(way)
    x = np.cross(y, [0, 0, 1.0])
    x /= np.linalg.norm(x)
    return np.stack([x, y, np.cross(x, y)], 1)


def clothes(p):
    top = "Uniform" if "UniformChest" in p.pieces else "Top"
    cloth, at = "Fabric", {k: np.array(v) for k, v in p.joints.items()}
    hem = np.percentile(p.pieces["TopBody"].v[:, 1], 3) if top == "Top" else None
    p.body("Chest", "Chest", [top + "Chest"], 9, cloth, 0.6, most=3, floor=hem and hem + 0.05)
    legs = [n for n in ("PantsBody", "UniformBody") if n in p.pieces]
    p.body("Hips", "Body", legs, 5, cloth, 0.8, most=3)
    if top == "Top":
        # The bottom of a shirt hangs straight and ends in a clean edge.
        q, _, color = p.gather(["TopBody", "TopChest"])
        q = np.concatenate([q, q * [-1, 1, 1]])
        waist = (np.zeros(3), np.eye(3))
        tone = np.median(color, 0)
        c, r, _ = tube(q, hem, hem + 0.44, waist, 0.90)
        p.put("Hem", "Body", (c, r, np.eye(3)), tone, "Tube", material=cloth)
        p.put("Waist", "Body", (c + [0, r[1], 0], r * [1.02, 0.9, 1.02], np.eye(3)), tone, material=cloth) # rounds it off when they lean
        p.put("HemEdge", "Body", tube(q, hem + 0.02, hem + 0.045, waist, 0.91), tone * 0.8, "Tube", material=cloth)
    for s in "LR":
        arm = (at["Arm" + s], upright(at["Arm" + s] - at["Fore" + s]))
        shin = (at["Shin" + s], upright(at["Shin" + s] - at["Foot" + s]))
        p.body("Arm", "Arm" + s, [top + "Arm" + s], 3, cloth, 0.6, most=3)
        if top + "Fore" + s in p.pieces:
            p.body("Fore", "Fore" + s, [top + "Fore" + s], 3, cloth, 0.6, most=4)
            m = p.pieces[top + "Fore" + s]
            fore = (at["Fore" + s], upright(at["Fore" + s] - at["Hand" + s]))
            end = ((m.v - fore[0]) @ fore[1])[:, 1].min()
            q, _, color = m.sample(3000)
            p.put("Cuff", "Fore" + s, tube(q, end, end + 0.11, fore), np.median(color, 0) * 0.86, "Tube", material=cloth)
            sleeve = None
        else:
            m = p.pieces[top + "Arm" + s]
            sleeve = ((m.v - arm[0]) @ arm[1])[:, 1].min()
            q, _, color = m.sample(3000)
            p.put("Sleeve", "Arm" + s, tube(q, sleeve, sleeve + 0.30, arm), np.median(color, 0), "Tube", material=cloth)
        p.body("Leg", "Leg" + s, ["PantsLeg" + s, "UniformLeg" + s], 3, cloth, 0.6, most=4)
        p.body("Shin", "Shin" + s, ["PantsShin" + s, "UniformShin" + s], 3, cloth, 0.6, most=4)
        got = p.gather(["PantsShin" + s, "UniformShin" + s])
        low = np.percentile(((got[0] - shin[0]) @ shin[1])[:, 1], 1)
        p.put("Cuff", "Shin" + s, tube(got[0], low, low + 0.36, shin, 0.94), np.median(got[2], 0), "Tube", material=cloth)
        if "SkinArm" + s in p.pieces:
            high = None if sleeve is None else (arm, sleeve + 0.16)
            p.body("SkinArm", "Arm" + s, ["SkinArm" + s], 2, None, 1, most=4, under=high)
            p.body("SkinFore", "Fore" + s, ["SkinFore" + s], 3, None, 1, most=5)
        p.body("SkinHand" + s, "Hand" + s, ["SkinHand" + s], 8, None, 1, most=5)
        p.body("FistHand" + s, "Hand" + s, ["FistHand" + s], 6, None, 1, most=3, Fist=True)
        shoe(p, s)
    prints(p, top)


def prints(p, top):
    """Whatever is drawn on the chest, stroke by stroke."""
    m = p.pieces[top + "Chest"]
    q, n, color = m.sample(60000)
    tone = np.median(color, 0)
    off = np.abs(color - tone) @ [0.3, 0.59, 0.11]
    on = (n[:, 2] < -0.5) & (np.abs(q[:, 0]) < 0.42) & (off > (90 if tone.mean() > 120 else 42))
    if on.sum() < 150:
        return
    q, n, color = q[on], n[on], color[on]
    _, mine = kmeans2(q[:, :2], 26, minit="++", seed=6)
    for j in range(26):
        own = mine == j
        if own.sum() > 8:
            p.put("Print", "Chest", patch(q[own] + n[own] * 0.012, n[own], 0.010, 1.75), np.median(color[own], 0), material="Fabric")


def shoe(p, s):
    m = p.pieces["ShoeFoot" + s]
    q, n, color = m.sample(8000)
    floor = m.v[:, 1].min()
    tone = np.median(color[(q[:, 1] > floor + 0.12) & (q[:, 1] < floor + 0.30)], 0)
    sole = np.percentile(color[q[:, 1] < floor + 0.07] @ [0.3, 0.59, 0.11], 75)
    on = (q[:, 1] > floor + 0.05) & (q[:, 1] < floor + 0.42)
    for one in fit(q[on], n[on], 4, most=3):
        p.put("Shoe", "Foot" + s, one, tone)
    back, front = m.v[:, 2].max(), m.v[:, 2].min()
    long = back - front
    # Round the heel, and round the ball of the foot.
    for name, a, b in (("Heel", 0.0, 0.42), ("Ball", 0.30, 1.0)):
        z0, z1 = back - long * b, back - long * a
        near = q[(q[:, 2] > z0) & (q[:, 2] < z1) & (q[:, 1] < floor + 0.10)]
        x0, x1 = np.percentile(near[:, 0], [1, 99])
        p.put(name, "Foot" + s, (np.array([(x0 + x1) / 2, floor + 0.04, (z0 + z1) / 2]), np.array([(x1 - x0) / 2, 0.04, (z1 - z0) / 2]), np.eye(3)), [sole] * 3, "Tube")


def main(folder, who):
    p = Maker(folder, who)
    clothes(p)
    import clay_head
    clay_head.head(p)
    clay_head.extras(p)
    os.makedirs(os.path.join(HERE, "..", "course", "crew"), exist_ok=True)
    json.dump({"Name": next(iter(p.pieces.values())).info["Group"], "Joints": p.joints, "Parts": p.parts}, open(os.path.join(HERE, "..", "course", "crew", who + ".json"), "w"), separators=(",", ":"))
    print(who, len(p.parts), "parts")


if __name__ == "__main__":
    for one in sys.argv[2:]:
        main(sys.argv[1], one)
