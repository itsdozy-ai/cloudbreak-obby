"""Everybody in the story, as jointed models with real proportions.

    MH_DATA=... MH_EXTRAS=... python people.py <output folder> [name ...]

The friends are shaped by hand to suggest the real people, with their hair and
clothes. No photographs are used in any picture.
"""
import json
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

import cloth
import figure
import human as H
import looks as L
from pack import Piece, join, normals, save
from paint import noise, picture, spread

J = {n: i for i, n in enumerate(H.JOINTS)}
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def islands(quads, count):
    e = np.concatenate([quads[:, [0, 1]], quads[:, [1, 2]], quads[:, [2, 3]]])
    _, label = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (count, count)), False)
    return label


def curl(v, amount, thumb=0.4):
    """Closes the fingers: amount is the bend of each knuckle in degrees."""
    v = v.copy()
    _, fine = H.weights()
    for side in "LR":
        for finger in range(1, 6):
            share = {}
            for k in (1, 2, 3):
                i, w = fine[f"finger{finger}-{k}.{side}"]
                one = np.zeros(len(v)); one[i] = w
                share[k] = one
            for k in (3, 2, 1):
                name = f"finger{finger}-{k}.{side}"
                p, q = H.bone(v, name), H.bone(v, name, "tail")
                along = (q - p) / np.linalg.norm(q - p)
                across = H.bone(v, f"finger5-1.{side}") - H.bone(v, f"finger2-1.{side}")
                axis = across - along * (across @ along)
                axis /= np.linalg.norm(axis)
                bend = np.radians(amount[k - 1]) * (thumb if finger == 1 else 1)
                best = min((1, -1), key=lambda s: ((H.about(axis, s * 0.5) @ along) @ np.array([1 if side == "L" else -1, 0.7, 0])))
                turn = H.about(axis, best * bend)
                w = sum(share[j] for j in range(k, 4))
                on = w > 1e-4
                v[on] += w[on, None] * ((v[on] - p) @ turn.T + p - v[on])
    return v


class Person:
    def __init__(self, name, tone, body, face=None, skin=None, eyes="brown"):
        self.name, self.pieces = name, []
        details = dict(face or {})
        self.v = H.shape(details=details, **body)
        skin_ = H.body_corners()
        self.rest = figure.Rest(self.v, 0)
        self.share, _ = H.weights()
        shoes = self.rest.pose(H.studs(self.v[skin_], 0), self.share[skin_])
        self.rest.settle(shoes[:, 1].min() - 0.035) # room for soles
        self.relaxed = curl(self.v, (16, 24, 16))
        self.body = self.rest.pose(H.studs(self.relaxed, 0), self.share)
        self.tone = tone
        self.skin = L.skin_picture(tone, skin or {})
        self.eyes = eyes
        self.head_extra = []
        self.sits = name in ("Kyree", "Damari", "Mike", "Raman", "Driver")

    # ---- helpers
    def stiff(self, v, f, uv, share, image, name, more, only=None):
        """Cuts something that bends into its stiff pieces."""
        n = normals(v, f)
        for joint, pv, pf, used in figure.split(v, f, share, self.rest, n):
            if only and joint not in only:
                continue
            if len(pf) < 2:
                continue
            self.pieces.append(Piece(self.name, name + joint, pv, pf, None if uv is None else uv[used], n[used], image, {"Joint": joint, **more}))

    def fixed(self, name, joint, v, f, color=None, uv=None, image=None, crease=None, **more):
        """Something that moves with one joint."""
        if crease:
            v, f, n, old = normals(v, f, crease)
            uv = None if uv is None else uv[old]
        else:
            n = normals(v, f)
        info = {"Joint": joint, **more}
        if color is not None:
            info["Color"] = [int(c) for c in color]
        self.pieces.append(Piece(self.name, name, v, f, uv, n, image, info))

    def wear(self, folder, name):
        return H.Wear(f"{H.EXTRAS}/{folder}/{name}/{name}.mhclo")

    # ---- skin
    def flesh(self, arms=False, faces=("Rest", "Ah", "Oh", "Ee", "Blink", "Shock"), beard=None):
        color = {"Color": [int(c) for c in self.tone], "Material": "SmoothPlastic"}
        # Neck, throat and scalp.
        moving = L.moving()
        _, region = L.quads_of(["face"])
        quads = H.base()[2]
        lively = np.zeros(len(quads), bool)
        lively[(region == "face") | (region == "mouth")] = moving[quads].any(1)[(region == "face") | (region == "mouth")]
        hold = L.quads_of
        def pick(mask):
            L.quads_of = lambda which: (mask, region)
        try:
            pick(np.isin(region, ["face", "mouth", "neck", "skin"]) & ~lively)
            v, f, uv, share, _ = L.skin_mesh(self.relaxed, None, 0, self.rest)
            # Bits of painted hair that would land on the neck become plain skin.
            low = (v[:, 1] < self.rest.at["Head"][1] + 0.10)
            seen = np.asarray(self.skin)[np.clip((uv[:, 1] * 1024).astype(int), 0, 1023), np.clip((uv[:, 0] * 1024).astype(int), 0, 1023)].mean(1) / 255.0
            odd = low & (seen < np.mean(self.tone) / 255.0 * 0.62)
            odd[np.unique(f[odd[f].any(1) & low[f].all(1)])] = True
            uv[odd] = L.patch_uv("skin", odd.sum())
            self.skull = (v, f, uv)
            head = np.zeros_like(share)
            deep = share[:, J["Head"]] > 0.02
            head[:, J["Head"]] = 1
            n = normals(v, f)
            still = deep[f].any(1)
            # The bottom of the neck that turns with the head is a plain stub inside
            # the throat, so it never shows through a collar.
            part, pivot = share[:, J["Head"]], self.rest.at["Head"]
            off = (v - pivot) * [1, 0, 1]
            far = np.linalg.norm(off, axis=1)
            ring = (part > 0.55) & (part < 0.85) & (v[:, 1] < pivot[1] + 0.25)
            r = np.percentile(far[ring], 40) if ring.sum() > 5 else 0.2
            pull = np.clip((0.7 - part) / 0.25, 0, 1)
            stub = v - off + off * (1 + (np.minimum(1, r * 0.93 / np.maximum(far, 1e-6)) - 1) * pull)[:, None]
            self.pieces.append(Piece(self.name, "Skull", stub, f[still], uv, n, self.skin, {"Joint": "Head", **color}))
            low = share[:, J["Head"]] < 0.6
            chest = low[f].all(1)
            if chest.any():
                self.pieces.append(Piece(self.name, "Throat", v * 1.0, f[chest], uv, n, self.skin, {"Joint": "Chest", **color}))
            pick(lively)
            for face in faces:
                shaped = H.express(self.relaxed, "african", **L.FACES[face])
                v, f, uv, share, source = L.skin_mesh(shaped, None, 0, self.rest)
                if face == "Rest":
                    self.face_source, self.face_mesh = source, (v, f, uv)
                parts = [Piece(self.name, "Face" + face, v, f, uv, normals(v, f), self.skin, {"Joint": "Head", "Face": face, **color})]
                if beard:
                    parts.append(beard(self, v, f, uv))
                whole = join(parts)
                self.pieces.append(whole)
            pick(np.char.startswith(region.astype(str), "Hand") | (np.char.startswith(region.astype(str), "Arm") if arms else np.zeros(len(quads), bool)))
            v, f, uv, share, _ = L.skin_mesh(self.relaxed, None, 0, self.rest)
            hands = [H.JOINTS[i] for i in range(len(H.JOINTS)) if H.JOINTS[i].startswith("Hand" if not arms else ("Hand", "Fore", "Arm"))]
            v, f, uv, share = self.lighter(v, f, uv, share, 2300 if not arms else 3000)
            self.stiff(v, f, uv, share, self.skin, "Skin", color, hands)
            fist = self.rest.pose(H.studs(curl(self.v, (62, 78, 50), 0.6), 0), self.share)
            v, f, uv, share, source = L.skin_mesh(self.relaxed, None, 0, self.rest)
            v = fist[source]
            v, f, uv, share = self.lighter(v, f, uv, share, 2300 if not arms else 3000)
            self.stiff(v, f, uv, share, self.skin, "Fist", {**color, "Fist": True}, ["HandL", "HandR"])
        finally:
            L.quads_of = hold
        # Eyes and teeth. Each eye is its own piece, so people can look around.
        w = H.Wear(H.EXTRAS + "/eyes/low-poly/low-poly.mhclo")
        ev = self.rest.pose(H.studs(w.on(self.v), 0), np.tile(np.eye(15)[J["Head"]], (len(w.fit), 1)))
        i, uv, f = H.corners(w.quads, w.uvs, w.uv)
        for side, s in (("L", -1), ("R", 1)):
            mine = f[np.sign(ev[i][f].mean(1)[:, 0]) == s]
            self.pieces.append(Piece(self.name, "Eye" + side, ev[i], mine, uv, normals(ev[i], f), EYES[self.eyes], {"Joint": "Head", "Eye": True, "Color": [230, 226, 220]}))
        w = H.Wear(H.EXTRAS + "/teeth/teeth_base/teeth_base.mhclo")
        tv = w.on(self.v)
        i, uv, f = H.corners(w.quads, w.uvs, w.uv)
        tv = self.rest.pose(H.studs(tv, 0), np.tile(np.eye(15)[J["Head"]], (len(tv), 1)))
        label = islands(w.quads, len(tv))
        middle = np.median(tv[:, 1])
        upper = np.array([tv[label == l][:, 1].mean() > middle for l in range(label.max() + 1)])[label]
        v2, f2, uv2 = cloth.thin(tv[i], f[upper[i][f].all(1)], uv, 420)
        self.pieces.append(Piece(self.name, "Teeth", v2, f2, uv2, normals(v2, f2), TEETH, {"Joint": "Head", "Color": [226, 218, 204]}))
        v, f, uv = self.skull
        fv, ff, fuv = self.face_mesh
        self.scalp = L.Scalp(np.concatenate([v, fv]), np.concatenate([f, ff + len(v)]), np.concatenate([uv, fuv]))

    def lighter(self, v, f, uv, share, goal):
        a, b, c = cloth.thin(v, f, uv, goal)
        _, near = cKDTree(v).query(a)
        return a, b, c, share[near]

    def hair(self, made, color, name="Hair"):
        v, f = made
        key = tuple(color)
        if key not in HAIRS:
            HAIRS[key] = L.hair_picture(color, curly=self.name not in ("Raman", "OfficerA", "OfficerB", "OfficerC"))
        self.fixed(name, "Head", v, f, color, L.round_uv(v, self.scalp.middle), HAIRS[key])

    # ---- clothes
    def suit(self, top, pants, paint, top_goal=3200, pants_goal=2000, extra=0.045, loose=0.012, pants_extra=0.02, pants_loose=0.006, material="Fabric"):
        """A top and pants from MakeHuman's wardrobe, hung on this body and painted.
        paint(self, place, facing, on, folds, which) gives the picture."""
        # Hands would press dents into the pants, so clothes do not feel them.
        quads = H.base()[2][H.base()[4] == "body"]
        tri = quads[(self.share[:, J["HandL"]] + self.share[:, J["HandR"]])[quads].mean(1) < 0.3]
        made = []
        for which, name in (("top", top), ("pants", pants)):
            w = self.wear("clothes", name)
            c = w.on(self.v)
            label = islands(w.quads, len(c))
            want = label[np.argmax(c[:, 1])] if which == "top" else label[np.argmin(c[:, 1])]
            keep = (label == want)[w.quads].all(1)
            quads, uvs = w.quads[keep], w.uvs[keep]
            used, back = np.unique(quads, return_inverse=True)
            quads = back.reshape(-1, 4)
            share = w.weights()[used]
            share[:, J["Chest"]] += share[:, J["Head"]]
            share[:, J["Head"]] = 0
            v = self.rest.pose(H.studs(c, 0), w.weights())[used]
            uv = np.stack([w.uv[uvs][..., 0], 1 - w.uv[uvs][..., 1]], -1)
            pin = np.zeros(len(v))
            low, high = v[:, 1].min(), v[:, 1].max()
            if which == "top":
                pin = np.clip(1 - (v[:, 1] - low) / 0.10, 0, 1) * 0.9
                for hand in ("HandL", "HandR"):
                    pin = np.maximum(pin, np.clip(1 - np.linalg.norm(v - self.rest.at[hand], axis=1) / 0.30, 0, 1))
                for arm in ("ArmL", "ArmR"):
                    pin = np.maximum(pin, 0.25 * np.clip(1.3 - np.linalg.norm(v - self.rest.at[arm], axis=1) / 0.45, 0, 1))
                collar = np.linalg.norm((v - [0, high - 0.06, self.rest.at["Head"][2]]) * [1, 0.8, 1], axis=1)
                pin = np.maximum(pin, np.clip((0.62 - collar) / 0.14, 0, 1))
            else:
                pin = np.maximum(np.clip(1 - (high - v[:, 1]) / 0.30, 0, 1), np.clip(1 - (v[:, 1] - low) / 0.14, 0, 1))
            v, quads, uv, share = cloth.drape(v, quads, self.body, tri, pin, uv, share, extra if which == "top" else pants_extra, loose if which == "top" else pants_loose)
            made.append((which, v, quads, uv, share))
        sheet, done = None, []
        for which, v, quads, uv, share in made:
            keys = np.concatenate([quads.reshape(-1, 1).astype(float), np.round(uv.reshape(-1, 2), 5)], 1)
            unique, back = np.unique(keys, axis=0, return_inverse=True)
            back = back.reshape(-1, 4)
            i, uv1 = unique[:, 0].astype(int), unique[:, 1:]
            f = np.concatenate([back[:, [0, 1, 2]], back[:, [0, 2, 3]]])
            whole = Piece("", "", v[i], f, uv1, normals(v[i], f))
            done.append((which, whole, share[i]))
            place, facing, on = spread(whole, 1024)
            # Light from above and in front, less its own blur: the folds alone.
            lit = facing @ np.array([0.15, 0.62, -0.45]) + 0.35 * np.abs(facing[..., 0])
            weight = blur(on.astype(float), 26)
            folds = np.where(on, lit - blur(np.where(on, lit, 0), 26) / np.maximum(weight, 1e-3), 0)
            layer = paint(self, place, facing, on, np.clip(folds, -0.8, 0.8), which)
            if sheet is None: sheet = np.zeros_like(layer) + 0.1
            grow = L.bleed(layer, on, 8)
            wide = blur(on.astype(float), 3) > 0.02
            sheet[wide] = grow[wide]
        image = picture(sheet)
        for which, whole, share in done:
            if which == "top":
                self.dense = whole.v
            else:
                # Pants tuck in under the hem, so they never poke through the back.
                hem = np.percentile(self.dense[:, 1], 1)
                whole.v = whole.v - whole.n * (0.05 * L.smooth(hem - 0.04, hem + 0.05, whole.v[:, 1]))[:, None]
            v, f, uv, s = self.lighter(whole.v, whole.f, whole.uv, share, top_goal if which == "top" else pants_goal)
            if which == "top":
                self.top = (v, f, uv, s)
            name, more = "Top" if which == "top" else "Pants", {"Material": material, "Color": [int(c * 255) for c in sheet[spot(uv)].mean(0)]}
            since = len(self.pieces)
            self.stiff(v, f, uv, s, image, name, more)
            if self.sits:
                self.lap(whole, share, 2600 if which == "top" else 3400, image, name, more)
                for p in self.pieces[since:]:
                    if p.more["Joint"][:3] in ("Bod", "Leg", "Shi", "Foo"):
                        p.more["Stand"] = True
        self.sheet = image

    def lap(self, whole, share, goal, image, name, more):
        """What is worn below the waist, as one seamless piece for sitting down."""
        v, f, uv, s = self.lighter(whole.v, whole.f, whole.uv, share, goal)
        n = normals(v, f)
        arms = sum(s[:, J[k]] for k in ("ArmL", "ArmR", "ForeL", "ForeR", "HandL", "HandR"))
        up = self.rest.at["Chest"][1]
        keep = (arms < 0.2) & (v[:, 1] < up + 0.14)
        out = v.copy()
        figure.under(out, v[:, 1] > up, n, (v[:, 1] - up) / 0.05, 1.6)
        f = f[keep[f].any(1) & (arms < 0.3)[f].all(1)]
        if len(f) < 2:
            return
        used, back = np.unique(f, return_inverse=True)
        sv, sn = figure.sitting(out[used], n[used], s[used], self.rest)
        self.pieces.append(Piece(self.name, "Sit" + name, sv, back.reshape(-1, 3), uv[used], sn, image, {"Joint": "Seat", "Sit": True, **more}))

    def shoes(self, name, tint=None):
        w = self.wear("clothes", name)
        c = self.rest.pose(H.studs(w.on(self.v), 0), w.weights())
        for foot in ("FootL", "FootR"):
            # Whatever goes up inside the pants leg is drawn in, clear of the cloth.
            mine = np.sign(c[:, 0]) == np.sign(self.rest.at[foot][0])
            tight = L.smooth(0.24, 0.42, c[:, 1]) * 0.35 * mine
            ankle = self.rest.at[foot] + [0, 0, 0.02]
            c[:, 0] += (ankle[0] - c[:, 0]) * tight
            c[:, 2] += (ankle[2] - c[:, 2]) * tight
        i, uv, f = H.corners(w.quads, w.uvs, w.uv)
        if (name, tint) not in SHOES:
            SHOES[(name, tint)] = shoe_picture(name, tint)
        v, f, uv = cloth.thin(c[i], f, uv, 1500)
        n = normals(v, f)
        for side, s in (("FootL", -1), ("FootR", 1)):
            mine = f[np.sign(v[f].mean(1)[:, 0]) == s]
            self.pieces.append(Piece(self.name, "Shoe" + side, v, mine, uv, n, SHOES[(name, tint)], {"Joint": side, "Color": [60, 60, 62]}))

    # ---- shapes round the neck, chest and head
    def around_neck(self, theta, y, dressed=False):
        """How far out the skin (or shirt) is from the neck's middle, going round."""
        v = self.body[H.body_corners()]
        if dressed: v = np.concatenate([v, self.dense])
        middle = self.rest.at["Head"] * [0, 0, 1]
        p = v[np.abs(v[:, 1] - y) < 0.04] - middle
        a, r = np.arctan2(p[:, 0], -p[:, 2]), np.hypot(p[:, 0], p[:, 2])
        out = []
        for t in np.atleast_1d(theta):
            gap = np.abs((a - t + np.pi) % (2 * np.pi) - np.pi)
            sel = (gap < 0.3) & (r < 0.6)
            out.append(np.percentile(r[sel], 90) if sel.any() else 0.24)
        out = np.convolve(np.pad(out, 3, "edge"), np.ones(7) / 7, "valid")
        return out, middle

    def front(self, x, y):
        """The surface of the clothes at x, y, seen from in front."""
        d = np.hypot(self.dense[:, 0] - x, self.dense[:, 1] - y)
        near = (d < 0.05) if (d < 0.05).sum() > 3 else (d < np.sort(d)[12])
        return self.dense[near][:, 2].min()

    def collar(self, base, tall, gap, color, flare=0.012, thick=0.02):
        """A collar that stands close to the neck, open at the front by gap."""
        t = np.linspace(gap, 2 * np.pi - gap, 30)
        low, m = self.around_neck(t, base, True)
        high, _ = self.around_neck(t, base + tall * 0.8)
        high = np.maximum(high + 0.022, low * 0.80)
        dip = 0.07 * np.clip(np.cos(t), 0, 1)
        rows = []
        for r, y in ((low + 0.012, -0.05), (0.45 * low + 0.55 * high + 0.02, tall * 0.35), (high + flare, tall), (high + flare - thick, tall), (0.45 * low + 0.55 * high + 0.02 - thick, tall * 0.35), (low - thick, -0.05)):
            rows.append(np.stack([np.sin(t) * r, base + y - dip, -np.cos(t) * r], 1) + m)
        self.fixed("Collar", "Chest", *skin_rows(rows, False), color, Material="Fabric")

    def hood(self, base, color):
        t = np.linspace(0.55, 2 * np.pi - 0.55, 34)
        r, m = self.around_neck(t, base, True)
        r = np.minimum(r, 0.36)
        behind = np.clip((1 - np.cos(t)) / 2, 0, 1)
        rows = []
        rng = np.random.default_rng(5)
        for a in np.linspace(0, 2 * np.pi, 11)[:-1]:
            wide = 0.045 + 0.075 * behind ** 1.5
            tall = 0.06 + 0.085 * behind ** 1.5
            wrinkle = 1 + 0.10 * np.sin(t * 9 + a * 2) * behind + rng.normal(0, 0.03, len(t))
            out = r + 0.035 + wide * 0.8 + np.cos(a) * wide * wrinkle
            y = base + 0.05 - 0.04 * behind - 0.10 * (1 - behind) + np.sin(a) * tall * wrinkle
            rows.append(np.stack([np.sin(t) * out, y, -np.cos(t) * out], 1) + m)
        self.fixed("Hood", "Chest", *skin_rows(rows, True), color, Material="Fabric")

    def cord(self, points, radius, color, name, material="Fabric", sides=5, joint="Chest", **more):
        v, f = L.tube(points, radius, sides)
        self.fixed(name, joint, v, f, color, Material=material, **more)


def spot(uv):
    p = np.clip((uv * 1024).astype(int), 0, 1023)
    return p[:, 1], p[:, 0]


def blur(a, size):
    im = Image.fromarray(a.astype(np.float32), "F")
    return np.asarray(im.filter(ImageFilter.GaussianBlur(size))) if size < 1 else fast_blur(a, size)


def fast_blur(a, size):
    from scipy.ndimage import gaussian_filter
    return gaussian_filter(a, size)


def skin_rows(rows, closed):
    """Joins rows of points into a surface; closed joins the last row to the first."""
    n, m = len(rows), len(rows[0])
    v = np.concatenate(rows)
    f = []
    for i in range(n):
        k = (i + 1) % n
        for j in range(m - 1):
            a, b, c, d = i * m + j, i * m + j + 1, k * m + j + 1, k * m + j
            f += [[a, b, c], [a, c, d]]
    # Ends.
    for j, flip in ((0, False), (m - 1, True)):
        ring = [i * m + j for i in range(n)]
        for i in range(1, n - 1):
            f.append([ring[0], ring[i], ring[i + 1]] if not flip else [ring[0], ring[i + 1], ring[i]])
    f = np.array(f)
    # Outside out: a closed shape's volume should come to more than nothing.
    if np.einsum("ij,ij->i", v[f[:, 0]], np.cross(v[f[:, 1]], v[f[:, 2]])).sum() < 0:
        f = f[:, ::-1]
    return v, f


def box(center, size, turn=None):
    c = np.array([[x, y, z] for x in (-0.5, 0.5) for y in (-0.5, 0.5) for z in (-0.5, 0.5)]) * size
    if turn is not None: c = c @ turn.T
    f = np.array([[0, 1, 3], [0, 3, 2], [4, 6, 7], [4, 7, 5], [0, 4, 5], [0, 5, 1], [2, 3, 7], [2, 7, 6], [0, 2, 6], [0, 6, 4], [1, 5, 7], [1, 7, 3]])
    return c + center, f


def ball(center, size, rows=8, cols=12):
    v, f = [], []
    for i in range(rows + 1):
        for j in range(cols):
            a, b = i / rows * np.pi, j / cols * 2 * np.pi
            v.append([np.sin(a) * np.cos(b), np.cos(a), np.sin(a) * np.sin(b)])
    for i in range(rows):
        for j in range(cols):
            a, b, c, d = i * cols + j, i * cols + (j + 1) % cols, (i + 1) * cols + (j + 1) % cols, (i + 1) * cols + j
            f += [[a, b, c], [a, c, d]]
    return np.array(v) * np.array(size) / 2 + center, np.array(f)


def shoe_picture(name, tint):
    im = Image.open(f"{H.EXTRAS}/clothes/{name}/{name}_diffuse.png").convert("RGB").resize((512, 512), Image.LANCZOS)
    a = np.asarray(im) / 255.0
    if tint is not None:
        gray = a.mean(2, keepdims=True)
        # Everything but the sole and sock takes the color, and no maker's marks.
        soft = np.asarray(im.filter(ImageFilter.MedianFilter(9))) / 255.0
        gray = 0.45 * gray + 0.55 * soft.mean(2, keepdims=True)
        a = np.clip(0.30 + 0.85 * gray, 0, 1) * np.array(tint)
    return picture(a)


def write(text, size, color=255):
    font = ImageFont.truetype(FONT, size)
    w, h = font.getbbox(text)[2:]
    im = Image.new("L", (w + 8, h + 8))
    ImageDraw.Draw(im).text((4, 2), text, fill=color, font=font)
    return np.asarray(im) / 255.0


def stamp(place, facing, on, art, x, y, wide, back=False):
    """Prints a black-and-white drawing on the chest (or back), centered at x, y."""
    h, w = art.shape
    tall = wide * h / w
    s = 1 if back else -1  # facing the wearer, their right is on the left
    u = ((place[..., 0] - x) * s / wide + 0.5) * w
    t = (0.5 - (place[..., 1] - y) / tall) * h
    ok = on & ((facing[..., 2] > 0.15) if back else (facing[..., 2] < -0.15)) & (u >= 0) & (u < w - 1) & (t >= 0) & (t < h - 1)
    out = np.zeros(on.shape)
    out[ok] = art[t[ok].astype(int), u[ok].astype(int)]
    return out


def weave(color, folds, strength=0.75, grain=0.10, cell=2, seed=2):
    """Cloth of one color, with its folds."""
    c = np.array(color) / 255.0
    lift = np.clip(1 + folds * strength * 1.5, 0.35, 1.9)[..., None]
    fuzz = 1 + grain * (noise(folds.shape, cell, seed, 1)[..., None] - 0.5) * 2
    broad = 1 + 0.045 * (noise(folds.shape, 90, seed + 1, 2)[..., None] - 0.5) * 2
    return c * lift * fuzz * broad + np.clip(folds, 0, 1)[..., None] * 0.05


def denim(place, folds, base):
    im = Image.open(H.EXTRAS + "/clothes/male_casualsuit02/male_casualsuit02_diffuse.png").convert("RGB").resize((1024, 1024), Image.LANCZOS)
    a = np.asarray(im) / 255.0
    gray = a.mean(2, keepdims=True)
    return np.clip((0.55 * a / a[600:900, 60:300].mean((0, 1)) + 0.45 * gray / gray[600:900, 60:300].mean()) * np.array(base) / 255.0 * (1 + folds[..., None] * 0.9), 0, 1)


def slacks(folds, color):
    im = Image.open(H.EXTRAS + "/clothes/male_casualsuit02/male_casualsuit02_normal.png").convert("RGB").resize((1024, 1024), Image.LANCZOS)
    bump = np.asarray(im)[..., 1] / 255.0 - 0.5
    return weave(color, folds * 0.8 + bump * 0.55, 0.8, 0.07)


EYES = {k: Image.open(f"{H.EXTRAS}/eyes/materials/{k}_eye.png").convert("RGB").resize((256, 256), Image.LANCZOS) for k in ("brown", "brownlight", "blue")}
EYES["brown"] = picture(np.asarray(EYES["brown"]) / 255.0 * [0.86, 0.80, 0.78])
TEETH = Image.open(H.EXTRAS + "/teeth/materials/teeth.png").convert("RGB").resize((256, 256), Image.LANCZOS)
HAIRS, SHOES = {}, {}
CAST = {}
def cast(f):
    CAST[f.__name__] = f
    return f


# ---------------------------------------------------------------- the four friends
def brush():
    """The two brush characters on Kyree's shirt, one above the other."""
    im = Image.new("L", (200, 420))
    d = ImageDraw.Draw(im)
    def s(points, wide):
        for a, b in zip(points, points[1:]):
            steps = 24
            for i in range(steps + 1):
                t = i / steps
                x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
                r = wide * (0.75 + 0.35 * np.sin(t * 3.1))
                d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    s([(52, 34), (150, 24)], 8); s([(60, 84), (140, 78)], 7); s([(24, 142), (178, 128)], 10); s([(100, 30), (98, 132)], 7); s([(120, 96), (142, 110)], 7)
    s([(56, 186), (136, 178)], 7); s([(96, 162), (96, 214)], 7); s([(30, 222), (176, 208)], 8); s([(160, 176), (104, 236), (26, 292)], 8)
    s([(74, 266), (72, 392)], 7); s([(74, 268), (140, 262), (138, 386)], 7); s([(78, 322), (134, 318)], 6); s([(74, 384), (136, 380)], 7)
    return np.asarray(im.filter(ImageFilter.GaussianBlur(1.2))) / 255.0


@cast
def Kyree():
    p = Person("Kyree", (188, 134, 100), dict(muscle=0.62, weight=0.60, height=0.60, race={"african": 0.75, "caucasian": 0.25}),
        {"nose/nose-width2": 0.35, "mouth/mouth-scale-horiz": 0.25, "mouth/mouth-lowerlip-volume": 0.4, "chin/chin-width": 0.2, "head/head-oval": 0.4, "eyes/@eye-scale": 0.25, "neck/neck-scale-horiz": 0.2},
        dict(hair=(26, 20, 19), mustache=0.62, goatee=0.9, stubble=0.10, brow=0.046, lips=(158, 92, 82)))
    ink = brush()
    def paint(s, place, facing, on, folds, which):
        if which == "pants": return denim(place, folds, (66, 82, 112))
        a = weave((234, 226, 204), folds, 0.42, 0.045)
        m = stamp(place, facing, on, ink, 0, s.rest.at["Chest"][1] + 0.66, 0.24)[..., None]
        return a * (1 - m * 0.95) + 0.07 * m
    p.suit("male_casualsuit04", "male_casualsuit04", paint, extra=0.02, loose=0.016)
    p.flesh(arms=True)
    p.shoes("shoes05", (0.96, 0.96, 0.95))
    p.hair(L.fro(p.scalp, 420, lambda a, n, h: 0.085 + 0.15 * h ** 1.3 + (0.03 if a[2] < p.scalp.middle[2] - 0.2 else 0)), (27, 21, 20))
    stud(p)
    return p


def stud(p):
    """A small stud on the side of the nose."""
    v = p.body[H.body_corners()]
    face = v[(np.abs(v[:, 0]) < 0.10) & (v[:, 1] > p.rest.at["Head"][1])]
    tip = face[np.argmin(face[:, 2])]
    near = v[(v[:, 0] < -0.045) & (v[:, 0] > -0.075) & (np.abs(v[:, 1] - tip[1]) < 0.03)]
    at = near[np.argmin(near[:, 2])]
    p.fixed("Stud", "Head", *ball(at + [-0.004, 0.012, -0.004], (0.018, 0.018, 0.018), 5, 6), (226, 230, 238), Material="Metal")


@cast
def Damari():
    p = Person("Damari", (166, 112, 80), dict(muscle=0.6, weight=0.72, height=0.58, race={"african": 0.9, "caucasian": 0.1}),
        {"nose/nose-width3": 0.4, "nose/nose-width2": 0.3, "mouth/mouth-scale-horiz": 0.35, "mouth/mouth-lowerlip-volume": 0.5, "mouth/mouth-upperlip-volume": 0.3, "head/head-round": 0.45, "cheek/@cheek-volume": 0.35, "eyes/@eye-height2": -0.25},
        dict(hair=(24, 18, 17), mustache=0.42, stubble=0.05, goatee=0.12, brow=0.040, lips=(160, 88, 82), shine=0.14))
    cross = Image.new("L", (300, 420)); d = ImageDraw.Draw(cross)
    def gem(points):
        d.line(points + [points[0], points[1]], fill=255, width=9, joint="curve")
    gem([(150, 170), (118, 96), (150, 20), (182, 96)]); gem([(150, 170), (76, 140), (16, 170), (76, 200)]); gem([(150, 170), (224, 140), (284, 170), (224, 200)]); gem([(150, 170), (116, 270), (150, 404), (184, 270)])
    art = np.asarray(cross.filter(ImageFilter.GaussianBlur(1.6))) / 255.0
    def paint(s, place, facing, on, folds, which):
        if which == "pants": return slacks(folds, (48, 49, 56))
        a = weave((37, 37, 42), folds, 1.0, 0.16)
        chest = s.rest.at["Chest"][1]
        m = stamp(place, facing, on, art, -0.27, chest + 0.55, 0.26)[..., None]
        a = a * (1 - m * 0.9) + np.array([0.62, 0.66, 0.72]) * m * 0.9
        # The front pocket, and the ribs at the waist and cuffs.
        x, y = np.abs(place[..., 0]), place[..., 1] - s.rest.at["Body"][1]
        edge = np.minimum(np.abs(x - np.clip(0.44 - (y - 0.05) * 0.5, 0.27, 0.44)), np.abs(y - 0.47) + (x > 0.27) * 9)
        pocket = on & (facing[..., 2] < -0.2) & (y > 0.04) & (y < 0.49) & (x < 0.46)
        a[pocket] *= (1 - 0.55 * np.exp(-(edge[pocket] / 0.012) ** 2))[:, None]
        return a
    p.suit("male_casualsuit02", "male_casualsuit02", paint, extra=0.035, loose=0.018)
    p.flesh()
    p.shoes("shoes05", (0.78, 0.80, 0.84))
    neck = p.top[0][:, 1].max()
    p.hood(neck - 0.05, (37, 37, 42))
    for s in (-1, 1):
        x = s * 0.115
        ys = np.linspace(neck - 0.10, neck - 0.46, 7)
        p.cord([[x + s * 0.012 * np.sin(i), y, p.front(x, y) - 0.016] for i, y in enumerate(ys)], 0.0115, (196, 196, 202), "Cord" + "LR"[s > 0])
    t = np.linspace(-1, 1, 33)
    chain = []
    for a in t:
        x, y = a * 0.19, neck + 0.02 - 0.36 * (1 - abs(a) ** 2.4)
        chain.append([x, y, p.front(x, y) - 0.016])
    chain = np.array(chain)
    chain[:, 2] = np.convolve(np.pad(chain[:, 2], 2, "edge"), np.ones(5) / 5, "valid")
    p.cord(chain, 0.012 * (1 + 0.35 * (np.arange(33) % 2)), (212, 168, 74), "Chain", "Metal", 5, Reflectance=0.25)
    low = chain[16]
    parts = [box(low + [0, -0.075, -0.006], (0.026, 0.12, 0.018)), box(low + [0, -0.055, -0.006], (0.078, 0.026, 0.018))]
    p.fixed("Pendant", "Chest", *L.merge(parts), (224, 184, 92), crease=30, Material="Metal", Reflectance=0.25)
    p.hair(L.twists(p.scalp, 104, 0.92), (30, 23, 22))
    stud(p)
    return p


@cast
def Mike():
    def beard(s, v, f, uv):
        # A short thick beard, made of tight curls that move with the mouth.
        place, _, on = L.canon()
        px = np.clip((uv * 1024).astype(int), 0, 1023)
        c = place[px[:, 1], px[:, 0]]
        side = np.abs(c[:, 0])
        good = on[px[:, 1], px[:, 0]] & (c[:, 2] > 0.7)
        thick = L.smooth(6.46, 6.36, c[:, 1]) * L.smooth(5.95, 6.08, c[:, 1]) * L.smooth(0.44, 0.30, side)
        thick = np.maximum(thick, L.smooth(0.085, 0.05, np.abs(side - 0.36)) * L.smooth(6.70, 6.60, c[:, 1]) * L.smooth(6.2, 6.3, c[:, 1]) * 0.6) * good
        n = normals(v, f)
        shell = f[(thick > 0.05)[f].all(1)]
        used, back = np.unique(shell, return_inverse=True)
        items = [(v[used] + n[used] * (0.026 * thick[used])[:, None] - n[used] * 0.002, back.reshape(-1, 3))]
        tri = f[(thick > 0.35)[f].all(1)]
        rng = np.random.default_rng(3)
        size = np.linalg.norm(np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]]), axis=1)
        k = rng.choice(len(tri), 230, p=size / size.sum())
        w = rng.dirichlet((1, 1, 1), 230)
        spots, out = (v[tri[k]] * w[..., None]).sum(1), (n[tri[k]] * w[..., None]).sum(1)
        for q, m in zip(spots, out):
            items.append(L.coil(q + m * 0.008, m + [0, -0.55, 0] + rng.normal(0, 0.3, 3), 0.045, 0.011, 0.0075, 1.2, rng, 6))
        tv, tf = L.merge(items)
        return Piece(s.name, "Beard", tv, tf, L.patch_uv("hair", len(tv)), normals(tv, tf), s.skin)
    p = Person("Mike", (112, 70, 50), dict(muscle=0.68, weight=0.70, height=0.68, race={"african": 1}),
        {"nose/nose-width3": 0.5, "nose/nose-width2": 0.4, "mouth/mouth-scale-horiz": 0.35, "mouth/mouth-lowerlip-volume": 0.6, "mouth/mouth-upperlip-volume": 0.5, "head/head-oval": 0.3, "forehead/forehead-scale-vert": 0.3, "neck/neck-scale-horiz": 0.35},
        dict(hair=(18, 14, 14), mustache=0.85, goatee=1, stubble=0.12, beard=0.35, brow=0.044, lips=(134, 76, 74), beard_color=(17, 13, 13), shine=0.2))
    def paint(s, place, facing, on, folds, which):
        if which == "pants": return slacks(folds, (84, 82, 72))
        a = weave((33, 34, 38), folds, 1.05, 0.10)
        return zipper(s, a, place, facing, on, 0.42)
    p.suit("male_casualsuit02", "male_casualsuit02", paint, extra=0.016, loose=0.010)
    p.flesh(beard=beard)
    p.shoes("shoes05", (0.62, 0.16, 0.15))
    neck = p.top[0][:, 1].max()
    p.collar(neck - 0.05, 0.15, 0.16, (36, 37, 42))
    pull(p, neck - 0.17)
    p.hair(L.fro(p.scalp, 520, lambda a, n, h: 0.075 + 0.085 * h, 0.017, 0.0145, 5, 1.5, 0.3), (22, 17, 17))
    return p


def zipper(s, a, place, facing, on, long):
    """A short zip down from the collar, with stitching either side."""
    top = s.rest.at["Head"][1]
    x, y = place[..., 0], place[..., 1]
    strip = on & (facing[..., 2] < -0.2) & (y > top - long - 0.15) & (np.abs(x) < 0.055)
    teeth = strip & (np.abs(x) < 0.010)
    a[strip & (np.abs(x) > 0.036) & (np.abs(x) < 0.041)] *= 0.55
    a[strip & (np.abs(x) < 0.02)] *= 0.6
    a[teeth] = np.where((np.floor(y[teeth] / 0.012) % 2 == 0)[:, None], 0.62, 0.30)
    return a


def pull(p, y):
    v, f = box((0.0, y, p.front(0, y) - 0.012), (0.024, 0.075, 0.012))
    p.fixed("ZipPull", "Chest", v, f, (190, 194, 202), crease=30, Material="Metal")


@cast
def Raman():
    p = Person("Raman", (198, 148, 114), dict(muscle=0.55, weight=0.76, height=0.56, race={"caucasian": 0.6, "asian": 0.4}),
        {"head/head-round": 0.5, "head/head-fat": 0.35, "nose/nose-width3": 0.2, "nose/nose-scale-vert": 0.2, "cheek/@cheek-volume": 0.35, "chin/chin-width": 0.25, "neck/neck-scale-horiz": 0.35},
        dict(base="middleage_lightskinned_male", hair=(28, 21, 19), mustache=1, stubble=0.42, goatee=0.35, beard=0.22, brow=0.056, lips=(176, 104, 96), beard_color=(26, 19, 18)))
    def paint(s, place, facing, on, folds, which):
        if which == "pants": return slacks(folds, (128, 112, 88))
        return zipper(s, weave((34, 34, 38), folds, 1.05, 0.12), place, facing, on, 0.55)
    p.suit("male_casualsuit02", "male_casualsuit02", paint, extra=0.022, loose=0.012)
    p.flesh()
    p.shoes("shoes05", (0.20, 0.20, 0.22))
    neck = p.top[0][:, 1].max()
    p.collar(neck - 0.06, 0.13, 0.42, (38, 38, 43), 0.035)
    pull(p, neck - 0.26)
    p.hair(L.waves(p.scalp, 330, 0.40), (36, 26, 23))
    return p


# ---------------------------------------------------------------- the police
def brow(s):
    """The height of the top of the eyebrows on a finished head."""
    c = s.scalp.canon
    near = (np.abs(c[:, 0]) < 0.35) & (np.abs(c[:, 1] - 7.60) < 0.06) & (c[:, 2] > 0.9)
    return s.scalp.points[near][:, 1].mean()


def lathe(s, rows, cols=36, bend=None):
    """Rings round the head: rows of (height, extra radius) outside the skull."""
    low = min(r[0] for r in rows)
    v = s.scalp.points
    v = v[(v[:, 1] > low - 0.02) & (np.abs(v[:, 0]) < 0.33)]
    m = (v.min(0) + v.max(0)) / 2
    half = (v.max(0) - v.min(0)) / 2
    # Heads are squarer than an ellipse, so widen the rings until nothing pokes out.
    off = (v - m) / half
    poke = np.sqrt(off[:, 0] ** 2 + off[:, 2] ** 2).max()
    half = half * np.clip(poke, 1, 1.12)
    out = []
    t = np.linspace(0, 2 * np.pi, cols + 1)
    for y, grow in rows:
        r = np.stack([np.sin(t) * max(half[0] + grow, 0.004), np.zeros(cols + 1), -np.cos(t) * max(half[2] + grow, 0.004)], 1)
        r[:, 1] = y + (bend(t, y) if bend else 0)
        out.append(r + [m[0], 0, m[2]])
    f = []
    n = cols + 1
    for i in range(len(rows) - 1):
        for j in range(cols):
            a, b, c, d = i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j
            f += [[a, c, b], [a, d, c]]
    v = np.concatenate(out)
    f = np.array(f)
    middle = np.array([m[0], np.mean([r[0] for r in rows]) - 0.1, m[2]])
    if np.einsum("ij,ij->i", v[f[:, 0]] - middle, np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])).sum() < 0: f = f[:, ::-1]
    return v, f, half, m


def visor(s, y, half, m, deep, wide, color, name="Visor", drop=0.05, **more):
    t = np.linspace(-wide, wide, 15)
    rows = []
    for out, down in ((0.0, 0.0), (0.5, 0.35), (1.0, 1.0), (1.0, 1.25), (0.5, 0.6), (0.0, 0.25)):
        reach = deep * out * np.clip(np.cos(t / wide * 1.35), 0, 1) ** 0.6
        rows.append(np.stack([np.sin(t) * (half[0] + 0.03) * (1 + 0.06 * out), np.full(15, y) - drop * down - 0.03 * (t / wide) ** 2, -np.cos(t) * (half[2] + 0.03) - reach], 1) + [m[0], 0, m[2]])
    v, f = skin_rows(rows, True)
    self = s.fixed(name, "Head", v, f, color, **more)


def police(name, tone, body, face, skin, hair=None, faces=("Rest", "Ah", "Blink", "Mad"), extra=None):
    p = Person(name, tone, body, face, skin)
    navy = np.array((33, 41, 66)) / 255.0
    im = Image.open(H.EXTRAS + "/clothes/male_casualsuit01/male_casualsuit01_diffuse.png").convert("RGB").resize((1024, 1024), Image.LANCZOS)
    bump = np.asarray(Image.open(H.EXTRAS + "/clothes/male_casualsuit01/male_casualsuit01_normal.png").convert("RGB").resize((1024, 1024), Image.LANCZOS))[..., 1] / 255.0 - 0.5
    a = np.asarray(im) / 255.0
    gray = a.mean(2)
    near = fast_blur(gray, 40)
    w = p.wear("clothes", "male_casualsuit01")
    c = p.rest.pose(H.studs(w.on(p.v), 0), w.weights())
    i, uv, f = H.corners(w.quads, w.uvs, w.uv)
    whole = Piece("", "", c[i], f, uv, normals(c[i], f))
    place, facing, on = spread(whole, 1024)
    waist = p.rest.at["Body"][1] + 0.24
    legs = place[..., 1] < waist
    cloth_ = (navy * 1.0)[None, None] * np.where(legs, 0.72, 1.0)[..., None]
    a = cloth_ * np.clip(1 + (gray / np.maximum(near, 0.05) - 1) * 0.6 + bump * 1.5, 0.35, 1.9)[..., None] * (1 + 0.08 * (noise((1024, 1024), 2, 3, 1)[..., None] - 0.5))
    belt = on & (np.abs(place[..., 1] - waist - 0.03) < 0.05)
    a[belt] = 0.05 + 0.05 * noise((1024, 1024), 4, 6, 1)[belt][:, None]
    patch = on & (np.hypot((place[..., 1] - p.rest.at["ArmL"][1] + 0.26) / 0.085, (place[..., 2] - p.rest.at["ArmL"][2]) / 0.075) < 1) & (np.abs(facing[..., 0]) > 0.6) & (np.abs(place[..., 0]) > 0.4)
    a[patch] = (0.62, 0.52, 0.24)
    # The maker's name and web address are printed in an empty corner of this one,
    # and Roblox bans accounts for web addresses. Only what is worn is kept.
    worn = fast_blur(on.astype(float), 8) > 0.001
    a = L.bleed(a, on, 8)
    a[~worn] = navy
    sheet = picture(a)
    shares = w.weights()[i]
    shares[:, J["Chest"]] += shares[:, J["Head"]]
    shares[:, J["Head"]] = 0
    p.dense, p.dense_share = whole.v, shares
    v, f, uv, s = p.lighter(whole.v, whole.f, whole.uv, shares, 6200)
    p.top = (v, f, uv, s)
    keep = s[:, J["FootL"]] + s[:, J["FootR"]] < 0.9
    f = f[keep[f].any(1)]
    p.stiff(v, f, uv, s, sheet, "Uniform", {"Material": "Fabric", "Color": [33, 41, 66]})
    p.flesh(faces=faces)
    p.shoes("shoes04")
    armor(p, waist)
    # The cap: band, flared crown, shiny peak and badge.
    y = brow(p) + 0.045
    rise = lambda t, yy: (0.045 if yy > y + 0.14 else 0.0) * np.cos(t)
    top = max(y + 0.27, p.scalp.points[:, 1].max() + 0.03)
    cv, cf, half, m = lathe(p, [(y - 0.02, 0.004), (y, 0.018), (y + 0.10, 0.020), (y + 0.12, 0.030), (y + 0.215, 0.105), (y + 0.24, 0.10), (top, 0.0), (top + 0.012, -0.14), (top + 0.014, -0.5)], bend=rise)
    p.fixed("Cap", "Head", cv, cf, (27, 33, 54), Material="Fabric", crease=50)
    bv, bf, _, _ = lathe(p, [(y - 0.022, 0.016), (y - 0.022, 0.025), (y + 0.09, 0.028), (y + 0.09, 0.016)])
    p.fixed("CapBand", "Head", bv, bf, (12, 13, 18), crease=40)
    visor(p, y + 0.005, half, m, 0.15, 1.0, (10, 10, 13), drop=0.055, Reflectance=0.12)
    p.fixed("CapBadge", "Head", *ball((0, y + 0.185, m[2] - half[2] - 0.075), (0.09, 0.11, 0.03), 6, 10), (214, 176, 82), Material="Metal", Reflectance=0.2)
    if hair:
        hair(p)
    # The flashlight runs on along the line of the right arm, and shines out of its end.
    hand, down = p.rest.at["HandR"], np.array([0, -1.0, 0])
    at = hand + (0.0, -0.27, -0.05)
    for part, off, size, color, material in (("Torch", 0.0, (0.085, 0.46, 0.085), (20, 20, 23), "Metal"), ("TorchHead", -0.27, (0.135, 0.12, 0.135), (26, 26, 30), "Metal"), ("Bulb", -0.334, (0.115, 0.02, 0.115), (255, 250, 226), "Neon")):
        p.pieces.append(block(p.name, part, "HandR", at + down * -off * 1.0 if False else at + np.array([0, off, 0]), size, color, material, "Cylinder"))
    return p


def ribbon(path, across, wide, thick):
    """A flat strap along a smooth path."""
    path = np.array(path, float)
    t, fine = np.linspace(0, 1, len(path)), np.linspace(0, 1, 11)
    curve = np.stack([np.interp(fine, t, path[:, k]) for k in range(3)], 1)
    for _ in range(2):
        curve[1:-1] = (curve[:-2] + 2 * curve[1:-1] + curve[2:]) / 4
    way = np.gradient(curve, axis=0)
    across = np.array(across, float)
    out = np.cross(way, across)
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    rows = [curve + across * wide / 2 * a + out * thick / 2 * b for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    return skin_rows(rows, True)


def block(group, name, joint, at, size, color, material, form="Block"):
    v, f = box(np.array(at), np.array(size))
    return Piece(group, name, v, f, None, None, None, {"Joint": joint, "Color": list(color), "Material": material, "Block": form})


def armor(p, waist):
    """The vest, with pouches, a radio and POLICE front and back, and the belt's gear."""
    arms = sum(p.dense_share[:, J[k]] for k in ("ArmL", "ArmR", "ForeL", "ForeR", "HandL", "HandR"))
    trunk = p.dense[arms < 0.35]
    up = p.rest.at["ArmL"][1]
    low, high = waist + 0.13, up + 0.17
    rows, cols = 17, 21
    fv, ff, fuv, edge = [], [], [], {}
    at = 0
    for half, sign in ((0, -1), (1, 1)):
        points = np.zeros((rows, cols, 3))
        for r in range(rows):
            t = r / (rows - 1)
            wide = np.interp(t, (0, 0.10, 0.5, 0.72, 1), (0.375, 0.40, 0.40, 0.33, 0.295))
            for c in range(cols):
                x = (c / (cols - 1) * 2 - 1) * wide
                # The neck is cut out as a smooth scoop.
                scoop = (0.24 if half == 0 else 0.12) * np.sqrt(max(0.0, 1 - (x / 0.185) ** 2))
                y = low + (high - scoop - low) * t
                points[r, c, :2] = x, y
        flat = points.reshape(-1, 3)
        for k in range(len(flat)):
            d = np.hypot(trunk[:, 0] - flat[k, 0], trunk[:, 1] - flat[k, 1])
            near = trunk[d < max(0.07, np.sort(d)[6])]
            flat[k, 2] = near[:, 2].min() if half == 0 else near[:, 2].max()
        z = flat[:, 2].reshape(rows, cols)
        for _ in range(3):
            pad = np.pad(z, 1, "edge")
            z = (4 * pad[1:-1, 1:-1] + pad[:-2, 1:-1] + pad[2:, 1:-1] + pad[1:-1, :-2] + pad[1:-1, 2:]) / 8
        points[..., 2] = z
        outer, inner = points + [0, 0, sign * 0.075], points + [0, 0, sign * 0.005]
        # Round the rim over a little.
        rim = np.ones((rows, cols)); rim[1:-1, 1:-1] = 0
        outer[..., 2] -= sign * 0.028 * rim
        grid = np.arange(rows * cols).reshape(rows, cols)
        a, b, c_, d_ = grid[:-1, :-1].ravel(), grid[:-1, 1:].ravel(), grid[1:, 1:].ravel(), grid[1:, :-1].ravel()
        g = np.concatenate([np.stack([a, b, c_], 1), np.stack([a, c_, d_], 1)])
        loop = np.concatenate([grid[0], grid[1:, -1], grid[-1, -2::-1], grid[-2:0:-1, 0]])
        nxt = np.roll(loop, -1)
        total = rows * cols
        skirt = np.concatenate([np.stack([loop, loop + total, nxt + total], 1), np.stack([loop, nxt + total, nxt], 1)])
        g = np.concatenate([g, skirt])
        if sign < 0: g = g[:, ::-1]
        fv += [outer.reshape(-1, 3), inner.reshape(-1, 3)]
        ff.append(g + at); at += total * 2
        px = (points[..., 0] / 0.42 + 1) / 2
        px = 1 - px if half == 0 else px
        u = np.stack([(px * 0.98 + 0.01 + half) / 2, 1 - (points[..., 1] - low) / (high - low)], -1).reshape(-1, 2)
        fuv += [u, u]
        edge[half] = (outer, inner)
    # Straps over the shoulders and round the sides.
    straps = []
    for k in (-1, 1):
        ends = []
        for half in (0, 1):
            o = edge[half][0]
            ends.append(o[-1, 1 if k < 0 else -2] * [0, 1, 1] + [k * 0.235, -0.02, 0])
        path = [ends[0], ends[0] * [1, 0, 0.72] + ends[1] * [0, 0, 0.28] + [0, high + 0.075, 0], ends[0] * [1, 0, 0.4] + ends[1] * [0, 0, 0.6] + [0, high + 0.085, 0], ends[1]]
        straps.append(ribbon(path, (1, 0, 0), 0.115, 0.03))
        for r in (3, 6):
            a, b = (edge[half][0][r, 0 if k < 0 else -1] for half in (0, 1))
            reach = np.abs(trunk[np.abs(trunk[:, 1] - a[1]) < 0.06][:, 0]).max() + 0.03
            straps.append(ribbon([a + [0, 0, 0.0], [k * reach, a[1], a[2] * 0.6 + b[2] * 0.4], [k * reach, b[1], a[2] * 0.4 + b[2] * 0.6], b], (0, 1, 0), 0.10, 0.025))
    p.fixed("Straps", "Chest", *L.merge(straps), (22, 23, 26), crease=40, Material="Fabric")
    if not hasattr(armor, "sheet"):
        a = 0.075 + 0.03 * noise((512, 1024), 3, 2, 2)[..., None] * np.ones(3)
        def tag(text, x, y, size, color):
            art = write(text, size)
            h, w = art.shape
            y0, x0 = int(y - h / 2), int(x - w / 2)
            a[y0:y0 + h, x0:x0 + w] = a[y0:y0 + h, x0:x0 + w] * (1 - art[..., None]) + np.array(color) * art[..., None]
        def panel(x, y, w, h):
            a[y:y + h, x:x + w] *= 1.35
            a[y:y + 4, x:x + w] *= 1.6; a[y + h - 4:y + h, x:x + w] *= 0.4; a[y:y + h, x:x + 3] *= 0.5; a[y:y + h, x + w - 3:x + w] *= 0.5
            a[y + 16:y + 19, x:x + w] *= 0.45
        for i in range(4): panel(96 + i * 82, 330, 74, 104)
        for y in (292, 452): a[y:y + 8, 60:452] *= 1.7
        a[150:222, 292:428] = 0.045; tag("POLICE", 360, 184, 30, (0.86, 0.87, 0.88))
        a[190:290, 572:964] = 0.045; tag("POLICE", 768, 236, 88, (0.86, 0.87, 0.88))
        for y in (320, 380, 440): a[y:y + 8, 580:956] *= 1.6
        armor.sheet = picture(a)
    p.fixed("Vest", "Chest", np.concatenate(fv), np.concatenate(ff), (24, 25, 28), np.concatenate(fuv), armor.sheet, crease=60, Material="Fabric")
    vest = np.concatenate(fv)
    def surface(x, y):
        d = np.hypot(vest[:, 0] - x, vest[:, 1] - y) + (vest[:, 2] > 0) * 9
        return vest[np.argsort(d)[:4]][:, 2].min()
    top = up - 0.10
    p.fixed("Badge", "Chest", *ball((-0.21, top - 0.03, surface(-0.21, top - 0.03) - 0.006), (0.105, 0.135, 0.03), 6, 8), (222, 184, 88), Material="Metal", Reflectance=0.2)
    p.fixed("Radio", "Chest", *L.merge([box((0.235, top + 0.08, surface(0.235, top + 0.08) - 0.02), (0.075, 0.13, 0.055)), box((0.26, top + 0.20, surface(0.235, top + 0.08) - 0.02), (0.014, 0.12, 0.014))]), (16, 16, 19), crease=30)
    # The belt's gear sits round the hips.
    hips = trunk[(np.abs(trunk[:, 1] - waist) < 0.06) & (np.abs(trunk[:, 0]) < 0.6)]
    gear = []
    for angle, w, h, d in ((0.55, 0.12, 0.13, 0.07), (0.95, 0.10, 0.15, 0.07), (-0.6, 0.12, 0.11, 0.07), (-1.0, 0.10, 0.13, 0.07), (2.5, 0.11, 0.12, 0.07), (-2.5, 0.11, 0.12, 0.07)):
        way = np.array([np.sin(angle), 0, -np.cos(angle)])
        r = (hips * [1, 0, 1] @ way).max()
        gear.append(box(way * (r + 0.03) + [0, waist + 0.0, 0], (w, h, d), H.about([0, 1, 0], -angle)))
    r = hips[:, 0].max()
    gear += [box((r + 0.05, waist - 0.14, 0.0), (0.075, 0.34, 0.15)), box((r + 0.06, waist + 0.07, 0.035), (0.05, 0.12, 0.075), H.about([1, 0, 0], 0.25))]
    p.fixed("Belt", "Body", *L.merge(gear), (18, 18, 21), crease=30)


@cast
def OfficerA():
    def beard(s):
        pass
    return police("OfficerA", (222, 176, 148), dict(muscle=0.68, weight=0.55, height=0.68, age={"young": 0.6, "old": 0.4}, race={"caucasian": 1}),
        {"chin/chin-prominent": 0.4, "head/head-square": 0.5, "nose/nose-hump": 0.3}, dict(base="middleage_lightskinned_male", hair=(74, 52, 36), mustache=1, stubble=0.18, brow=0.046, beard_color=(84, 58, 38), brow_color=(70, 48, 32), lips=(180, 112, 100)))


@cast
def OfficerB():
    def bun(p):
        v = L.merge([p.scalp.shell(lambda a, n, h: 0.03, 3, 0.1), ball(p.scalp.middle + [0, -0.12, p.scalp.v[p.scalp.hairy][:, 2].max() - p.scalp.middle[2] + 0.05], (0.24, 0.24, 0.17), 8, 12)])
        p.hair(v, (36, 25, 23))
    return police("OfficerB", (172, 118, 84), dict(gender="female", muscle=0.62, weight=0.52, height=0.62, race={"african": 0.45, "caucasian": 0.35, "asian": 0.2}),
        {"mouth/mouth-scale-horiz": 0.2}, dict(base="young_lightskinned_female", hair=(34, 24, 22), brow=0.030, lips=(158, 78, 78)), bun)


@cast
def OfficerC():
    return police("OfficerC", (206, 156, 122), dict(muscle=0.55, weight=0.86, height=0.55, age={"young": 0.5, "old": 0.5}, race={"caucasian": 0.7, "asian": 0.3}),
        {"head/head-fat": 0.6, "neck/neck-double": 0.7, "head/head-round": 0.4}, dict(base="middleage_lightskinned_male", hair=(46, 40, 40), stubble=0.3, mustache=0.3, brow=0.05, brow_color=(44, 36, 34), lips=(172, 104, 94)))


# ---------------------------------------------------------------- the neighbor and the driver
@cast
def Neighbor():
    p = Person("Neighbor", (222, 180, 156), dict(gender="female", muscle=0.4, weight=0.62, height=0.40, age={"old": 0.85, "young": 0.15}, race={"caucasian": 1}),
        {}, dict(base="old_lightskinned_female", hair=(190, 188, 192), brow=0.026, brow_color=(140, 132, 130), lips=(186, 116, 112), cover=0.6), "blue")
    def paint(s, place, facing, on, folds, which):
        a = weave((122, 106, 146), folds, 0.7, 0.10)
        stripe = np.abs((place[..., 0] / 0.115) % 1 - 0.5) < 0.07
        a[on & stripe] = a[on & stripe] * 0.5 + np.array((0.86, 0.82, 0.92)) * 0.5
        front = on & (facing[..., 2] < -0.3) & (which == "top")
        a[front & (np.abs(np.abs(place[..., 0]) - 0.045) < 0.006)] *= 0.6
        button = front & (np.hypot(place[..., 0], (place[..., 1] % 0.26) - 0.13) < 0.020)
        a[button] = 0.93
        return a
    p.suit("male_casualsuit02", "male_casualsuit02", paint, extra=0.008, loose=0.006)
    p.flesh(faces=("Rest", "Ah", "Oh", "Blink", "Shock"))
    p.shoes("shoes03", (0.86, 0.62, 0.68))
    neck = p.top[0][:, 1].max()
    p.collar(neck - 0.05, 0.07, 0.40, (146, 122, 178), 0.04)
    p.hair(L.fro(p.scalp, 170, lambda a, n, h: 0.10 + 0.08 * h, 0.042, 0.017, 2, 1.3), (196, 194, 200))
    # Glasses.
    eyes = [p.rest.pose(H.studs(H.bone(p.v, "eye." + s), 0)[None], np.eye(15)[[J["Head"]]])[0] for s in "RL"]
    parts = []
    for e in eyes:
        t = np.linspace(0, 2 * np.pi, 17)
        parts.append(L.tube(np.stack([e[0] + np.cos(t) * 0.078, e[1] - 0.008 + np.sin(t) * 0.062, np.full(17, e[2] - 0.085) + np.abs(np.cos(t)) * 0.004], 1), 0.0085, 4))
        s = np.sign(e[0])
        parts.append(L.tube([[e[0] + s * 0.078, e[1], e[2] - 0.08], [e[0] + s * 0.12, e[1] + 0.005, e[2] + 0.05], [e[0] + s * 0.125, e[1], e[2] + 0.22]], 0.007, 4))
    parts.append(L.tube([[eyes[0][0] - np.sign(eyes[0][0]) * 0.078, eyes[0][1], eyes[0][2] - 0.085], [0, eyes[0][1] + 0.012, eyes[0][2] - 0.10], [eyes[1][0] - np.sign(eyes[1][0]) * 0.078, eyes[1][1], eyes[1][2] - 0.085]], 0.008, 4))
    p.fixed("Glasses", "Head", *L.merge(parts), (140, 44, 58))
    hand = p.rest.at["HandR"]
    p.pieces.append(block("Neighbor", "Phone", "HandR", hand + (-0.075, -0.25, -0.02), (0.03, 0.46, 0.22), (18, 18, 22), "SmoothPlastic"))
    p.pieces.append(block("Neighbor", "PhoneScreen", "HandR", hand + (-0.092, -0.25, -0.02), (0.006, 0.42, 0.195), (150, 196, 240), "Neon"))
    return p


@cast
def Driver():
    p = Person("Driver", (138, 92, 66), dict(muscle=0.55, weight=0.6, height=0.6, age={"young": 0.75, "old": 0.25}, race={"african": 0.8, "caucasian": 0.2}),
        {"nose/nose-width3": 0.3}, dict(hair=(22, 17, 16), mustache=0.5, stubble=0.35, goatee=0.5, brow=0.044))
    def paint(s, place, facing, on, folds, which):
        if which == "pants": return slacks(folds, (46, 50, 62))
        return weave((40, 128, 104), folds, 0.55, 0.08)
    p.suit("male_casualsuit04", "male_casualsuit04", paint, extra=0.02, loose=0.012)
    p.flesh(arms=True, faces=("Rest", "Ah", "Blink"))
    p.shoes("shoes05", (0.92, 0.92, 0.92))
    neck = p.top[0][:, 1].max()
    p.collar(neck - 0.05, 0.065, 0.36, (36, 116, 94), 0.035)
    y, top = brow(p) + 0.05, p.scalp.points[:, 1].max() + 0.035
    rise = top - y
    v, f, half, m = lathe(p, [(y, 0.004), (y, 0.018)] + [(y + rise * np.sin(a), 0.018 - 0.36 * (1 - np.cos(a))) for a in np.radians((15, 30, 45, 58, 70, 80, 90))])
    p.fixed("Cap", "Head", v, f, (28, 32, 42), Material="Fabric")
    visor(p, y + 0.03, half, m, 0.26, 0.95, (30, 34, 44), "Brim", 0.05, Material="Fabric")
    return p


if __name__ == "__main__":
    out, names = sys.argv[1], sys.argv[2:] or list(CAST)
    pieces, joints = [], {}
    for name in names:
        p = CAST[name]()
        pieces += p.pieces
        joints[name] = {j: [round(float(x), 4) for x in p.rest.at[j]] for j in H.JOINTS}
        print(name, len(p.pieces), "pieces", sum(len(q.f) for q in p.pieces if "Face" not in q.more or q.more["Face"] == "Rest"), "triangles showing", flush=True)
        save(p.pieces, out + "/" + name.lower())
        json.dump(joints[name], open(out + "/" + name.lower() + ".joints.json", "w"))
