"""Human bodies, shaped from MakeHuman's base mesh and targets.

MakeHuman's assets are CC0 (see its LICENSE.md, section C). Two folders are needed:
  DATA    makehuman/data from github.com/makehumancommunity/makehuman
  EXTRAS  usr/share/makehuman/data from the makehuman-data Debian or Ubuntu package,
          for clothes, hair, skins and eyes
"""
import gzip
import json
import os
from functools import lru_cache

import numpy as np

DATA, EXTRAS = os.environ.get("MH_DATA", ""), os.environ.get("MH_EXTRAS", "")
STUDS = 0.3 # one MakeHuman unit is 10 cm

JOINTS = ["Body", "Chest", "Head", "ArmL", "ArmR", "ForeL", "ForeR", "HandL", "HandR", "LegL", "LegR", "ShinL", "ShinR", "FootL", "FootR"]
# Which joint each of the skeleton's bones moves with.
def joint_of(bone):
    side = bone[-1] if bone.endswith((".L", ".R")) else ""
    stem = bone[:-2] if side else bone
    if stem in ("root", "pelvis", "spine05", "spine04"): return "Body"
    if stem in ("spine03", "spine02", "spine01", "breast", "clavicle", "shoulder01"): return "Chest"
    if stem.startswith("upperarm"): return "Arm" + side
    if stem.startswith("lowerarm"): return "Fore" + side
    if stem.startswith(("wrist", "metacarpal", "finger")): return "Hand" + side
    if stem.startswith("upperleg"): return "Leg" + side
    if stem.startswith("lowerleg"): return "Shin" + side
    if stem.startswith(("foot", "toe")): return "Foot" + side
    return "Head"


@lru_cache(None)
def base():
    v, vt, faces, uvs, groups, group = [], [], [], [], [], ""
    for line in open(DATA + "/3dobjs/base.obj"):
        w = line.split()
        if not w: continue
        if w[0] == "v": v.append([float(x) for x in w[1:4]])
        elif w[0] == "vt": vt.append([float(x) for x in w[1:3]])
        elif w[0] == "g": group = w[1]
        elif w[0] == "f":
            c = [x.split("/") for x in w[1:]]
            faces.append([int(x[0]) - 1 for x in c]); uvs.append([int(x[1]) - 1 for x in c]); groups.append(group)
    return np.array(v), np.array(vt), np.array(faces), np.array(uvs), np.array(groups)


@lru_cache(None)
def body_corners():
    """Which corners belong to the body itself, not to the helpers round it."""
    v, _, quads, _, group = base()
    out = np.zeros(len(v), bool)
    out[quads[group == "body"]] = True
    return out


@lru_cache(None)
def target(name):
    path = DATA + "/targets/" + name + ".target"
    index, move = [], []
    for line in open(path):
        w = line.split()
        if len(w) == 4 and w[0][0] != "#":
            index.append(int(w[0])); move.append([float(x) for x in w[1:]])
    return np.array(index, int), np.array(move, float).reshape(-1, 3)


def thirds(x):
    """0..1 into shares of min, average and max."""
    return {"min": max(0, 1 - 2 * x), "average": 1 - abs(2 * x - 1), "max": max(0, 2 * x - 1)}


def shape(gender="male", age=None, race=None, muscle=0.5, weight=0.5, height=0.5, ideal=0.3, details=None):
    """Corner positions for a body. age: shares of young and old. race: shares."""
    v = base()[0].copy()
    def add(name, by):
        if abs(by) > 1e-3:
            i, m = target(name)
            v[i] += m * by
    for old, a in (age or {"young": 1}).items():
        for r, share in (race or {"african": 1}).items():
            add(f"macrodetails/{r}-{gender}-{old}", a * share)
        for mk, m in thirds(muscle).items():
            for wk, w in thirds(weight).items():
                s = a * m * w
                name = f"{gender}-{old}-{mk}muscle-{wk}weight"
                add("macrodetails/universal-" + name, s)
                add("macrodetails/height/" + name + ("-maxheight" if height > 0.5 else "-minheight"), s * abs(height * 2 - 1))
                add("macrodetails/proportions/" + name + "-idealproportions", s * ideal)
    for name, by in (details or {}).items():
        # "nose/nose-width1" with a number from -1 to 1 picks decr or incr. "@" is both sides.
        for side in (("l-", "r-") if "@" in name else ("",)):
            full = name.replace("@", side)
            if not os.path.exists(DATA + "/targets/" + full + ".target"):
                full += "-incr" if by > 0 else "-decr"
                add(full, abs(by))
            else:
                add(full, by)
    return v


def express(v, race="african", **units):
    """Adds expression units, like mouth_open=0.5."""
    v = v.copy()
    for name, by in units.items():
        i, m = target(f"expression/units/{race}/" + name.replace("_", "-"))
        v[i] += m * by
    return v


@lru_cache(None)
def weights():
    """Each corner's share of every joint, and of the finger bones on their own."""
    raw = json.load(open(DATA + "/rigs/default_weights.mhw"))["weights"]
    count = len(base()[0])
    out = np.zeros((count, len(JOINTS)))
    fine = {}
    for bone, list_ in raw.items():
        list_ = np.array(list_)
        i = list_[:, 0].astype(int)
        out[i, JOINTS.index(joint_of(bone))] += list_[:, 1]
        if bone.startswith("finger"):
            fine[bone] = (i, list_[:, 1])
    out /= np.maximum(out.sum(1, keepdims=True), 1e-9)
    return out, fine


@lru_cache(None)
def skeleton():
    return json.load(open(DATA + "/rigs/default.mhskel"))


def bone(v, name, end="head"):
    rig = skeleton()
    return v[rig["joints"][rig["bones"][name][end]]].mean(0)


class Wear:
    """Clothes, hair, eyes and so on that follow the body, from an .mhclo file."""
    def __init__(self, path):
        folder = os.path.dirname(path)
        self.fit, self.scale, self.gone = [], [None] * 3, []
        mode = ""
        obj = None
        for line in open(path):
            w = line.split()
            if not w or w[0][0] == "#": continue
            if w[0] in ("x_scale", "y_scale", "z_scale"): self.scale["xyz".index(w[0][0])] = (int(w[1]), int(w[2]), float(w[3]))
            elif w[0] == "obj_file": obj = w[1]
            elif w[0] == "verts": mode = "verts"
            elif w[0] == "delete_verts": mode = "gone"
            elif mode == "verts" and w[0].isdigit():
                self.fit.append([float(x) for x in w] if len(w) >= 9 else [int(w[0])] * 3 + [1, 0, 0, 0, 0, 0])
            elif mode == "gone" and (w[0][0].isdigit()):
                k = 0
                while k < len(w):
                    if k + 2 < len(w) and w[k + 1] == "-":
                        self.gone += range(int(w[k]), int(w[k + 2]) + 1); k += 3
                    else:
                        self.gone.append(int(w[k])); k += 1
        z = np.load(os.path.join(folder, obj.replace(".obj", ".npz")), allow_pickle=True)
        self.quads, self.uvs, self.uv = z["fvert"].astype(int), z["fuvs"].astype(int), z["texco"]
        self.fit = np.array(self.fit)

    def on(self, v):
        f = self.fit
        i, w, off = f[:, :3].astype(int), f[:, 3:6], f[:, 6:9]
        by = np.array([abs(v[s[0]][k] - v[s[1]][k]) / s[2] if s else 1 for k, s in enumerate(self.scale)])
        return (v[i] * w[..., None]).sum(1) + off * by

    def weights(self):
        w, _ = weights()
        f = self.fit
        out = (w[f[:, :3].astype(int)] * np.clip(f[:, 3:6], 0, 1)[..., None]).sum(1)
        return out / np.maximum(out.sum(1, keepdims=True), 1e-9)


def corners(quads, uvs, uv, keep=None):
    """Quads with their own picture corners, as triangles over (corner, picture corner) pairs."""
    if keep is not None:
        quads, uvs = quads[keep], uvs[keep]
    pairs = np.stack([quads.reshape(-1), uvs.reshape(-1)], 1)
    unique, back = np.unique(pairs, axis=0, return_inverse=True)
    back = back.reshape(-1, 4)
    f = np.concatenate([back[:, [0, 1, 2]], back[:, [0, 2, 3]]])
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
    return unique[:, 0], np.stack([uv[unique[:, 1], 0], 1 - uv[unique[:, 1], 1]], 1), f


def studs(v, floor):
    """MakeHuman's axes to Roblox's: facing -z, feet on the floor."""
    return np.stack([-v[..., 0], v[..., 1] - floor, -v[..., 2]], -1) * STUDS


def about(axis, angle):
    axis = np.asarray(axis, float); axis = axis / np.linalg.norm(axis)
    k = np.array([[0, -axis[2], axis[1]], [axis[2], 0, -axis[0]], [-axis[1], axis[0], 0]])
    return np.eye(3) + np.sin(angle) * k + (1 - np.cos(angle)) * k @ k


def between(a, b):
    """The smallest turn that takes direction a to b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    axis = np.cross(a, b)
    size = np.linalg.norm(axis)
    if size < 1e-8:
        return np.eye(3)
    return about(axis, np.arctan2(size, a @ b))
