"""Turns motion capture of people running, leaping and falling over into turns for the game's joints.

    python motion.py <cmu-mocap/data> <folder with kyree.glb and .json> <Motions.luau>

Uses the Carnegie Mellon motion capture database (mocap.cs.cmu.edu), as BVH. Strides are
recordings with the arms and knees opened up into a sprint; the tumble joins two
recordings and ends in a scramble made from the run. The figure's own shape is used to
keep shoes, hands and backs on the ground and never under it.
"""
import json
import struct
import sys

import numpy as np
from scipy.spatial.transform import Rotation, Slerp

JOINTS = ["Body", "Chest", "Head", "ArmL", "ArmR", "ForeL", "ForeR", "HandL", "HandR", "LegL", "LegR", "ShinL", "ShinR", "FootL", "FootR"]
SOURCE = {"Body": "Hips", "Chest": "Spine1", "Head": "Head", "ArmL": "LeftArm", "ArmR": "RightArm", "ForeL": "LeftForeArm", "ForeR": "RightForeArm", "HandL": "LeftHand", "HandR": "RightHand",
          "LegL": "LeftUpLeg", "LegR": "RightUpLeg", "ShinL": "LeftLeg", "ShinR": "RightLeg", "FootL": "LeftFoot", "FootR": "RightFoot"}
PARENT = {"Chest": "Body", "Head": "Chest", "ArmL": "Chest", "ArmR": "Chest", "ForeL": "ArmL", "ForeR": "ArmR", "HandL": "ForeL", "HandR": "ForeR",
          "LegL": None, "LegR": None, "ShinL": "LegL", "ShinR": "LegR", "FootL": "ShinL", "FootR": "ShinR", "Body": None}
STEPS = 24
I = {j: k for k, j in enumerate(JOINTS)}
SWAP = [I[j[:-1] + {"L": "R", "R": "L"}[j[-1]]] if j[-1] in "LR" else I[j] for j in JOINTS]
FLIP = np.diag([-1.0, 1, 1])


def turn(axis, angle):
    angle = np.asarray(angle, float)
    c, s = np.cos(angle), np.sin(angle)
    o, l = np.zeros_like(c), np.ones_like(c)
    rows = {"X": [[l, o, o], [o, c, -s], [o, s, c]], "Y": [[c, o, s], [o, l, o], [-s, o, c]], "Z": [[c, -s, o], [s, c, o], [o, o, l]]}[axis]
    return np.moveaxis(np.array(rows), (0, 1), (-2, -1))


def read(path):
    """World turns of every bone and the hips' path, for each frame."""
    lines = open(path).read().split("\n")
    names, parents, channels, stack, at = [], [], [], [], 0
    while not lines[at].startswith("MOTION"):
        words = lines[at].split()
        if words and words[0] in ("ROOT", "JOINT"):
            names.append(words[1]); parents.append(stack[-1] if stack else None); stack.append(len(names) - 1)
        elif words and words[0] == "End":
            stack.append(None)
        elif words and words[0] == "}":
            stack.pop()
        elif words and words[0] == "CHANNELS":
            channels.append(words[2:])
        at += 1
    step = float(lines[at + 2].split()[-1])
    data = np.array([[float(x) for x in l.split()] for l in lines[at + 3:] if l.strip()])
    world, column = [], 0
    path = data[:, :3]
    for i, own in enumerate(channels):
        local = np.tile(np.eye(3), (len(data), 1, 1))
        for c in own:
            if c.endswith("rotation"):
                local = local @ turn(c[0], np.radians(data[:, column]))
            column += 1
        world.append(local if parents[i] is None else world[parents[i]] @ local)
    return {n: w for n, w in zip(names, world)}, path, step


class Take:
    """A recording as world turns away from standing still, heading straight ahead (-z)."""

    def __init__(self, path, facing=None):
        world, hips, self.step = read(path)
        # Frame 0 is the T-pose the bones are measured from; the recording starts after it.
        self.legs = hips[0, 1]
        down = {"L": turn("Z", -np.pi / 2), "R": turn("Z", np.pi / 2)}
        ground = hips[1:]
        if facing is None:
            ahead = ground[-1] - ground[0]
        else:
            ahead = world["Hips"][facing + 1] @ world["Hips"][0].T @ np.array([0, 0, 1.0])
        face = np.diag([-1.0, 1, -1]) @ turn("Y", -np.arctan2(ahead[0], ahead[2]))  # their +z ahead, ours -z
        self.turns = np.zeros((len(ground), len(JOINTS), 3, 3))
        for k, j in enumerate(JOINTS):
            w = world[SOURCE[j]][1:] @ world[SOURCE[j]][0].T
            if j[:-1] in ("Arm", "Fore", "Hand"):
                w = w @ down[j[-1]].T
            self.turns[:, k] = face @ w @ np.diag([-1.0, 1, -1])
        self.hips = ground @ face.T / self.legs

    def at(self, frames):
        """World turns and hip height at any frames, whole or not."""
        frames = np.clip(np.atleast_1d(frames).astype(float), 0, len(self.turns) - 1)
        out = np.stack([Slerp(np.arange(len(self.turns)), Rotation.from_matrix(self.turns[:, k]))(frames).as_matrix() for k in range(len(JOINTS))], 1)
        return out, np.interp(frames, np.arange(len(self.hips)), self.hips[:, 1])


def blend(a, b, share):
    """Between two sets of world turns; share is one number for each frame."""
    out = np.empty_like(a)
    share = np.broadcast_to(np.atleast_1d(share), (len(a),))
    for k in range(a.shape[1]):
        gap = Rotation.from_matrix(np.swapaxes(a[:, k], 1, 2) @ b[:, k]).as_rotvec()
        out[:, k] = a[:, k] @ Rotation.from_rotvec(gap * share[:, None]).as_matrix()
    return out


def mirror(turns):
    return FLIP @ turns[:, SWAP] @ FLIP


def pitch(turns):
    """How far forward a hanging limb points."""
    d = turns @ np.array([0, -1.0, 0])
    return np.arctan2(-d[..., 2], -d[..., 1])


def lean(turns, joints, by):
    for j in joints:
        turns[:, I[j]] = turn("X", np.broadcast_to(by, (len(turns),))) @ turns[:, I[j]]


def local(turns):
    out = turns.copy()
    for k, j in enumerate(JOINTS):
        if PARENT[j]:
            out[:, k] = np.swapaxes(turns[:, I[PARENT[j]]], 1, 2) @ turns[:, k]
    return out


def world(turns):
    out = turns.copy()
    for k, j in enumerate(JOINTS):
        if PARENT[j]:
            out[:, k] = out[:, I[PARENT[j]]] @ turns[:, k]
    return out


class Shape:
    """The figure's own surface, joint by joint, to see what touches the ground."""

    def __init__(self, folder, who="kyree"):
        joints = json.load(open("%s/%s.joints.json" % (folder, who)))
        self.pivot = {k: np.array(v) for k, v in joints.items()}
        self.hip = self.pivot["Body"][1]
        data = open("%s/%s.glb" % (folder, who), "rb").read()
        size = struct.unpack("<I", data[12:16])[0]
        head, rest = json.loads(data[20:20 + size]), data[20 + size + 8:]
        points = {}
        for node in head["nodes"]:
            if "mesh" in node:
                found = []
                for piece in head["meshes"][node["mesh"]]["primitives"]:
                    a = head["accessors"][piece["attributes"]["POSITION"]]
                    v = head["bufferViews"][a["bufferView"]]
                    start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
                    found.append(np.ndarray((a["count"], 3), np.float32, rest, start, (v.get("byteStride") or 12, 4)).astype(float))
                points[node["name"]] = np.vstack(found)
        self.points = {j: [] for j in JOINTS}
        for p in json.load(open("%s/%s.json" % (folder, who))):
            if p.get("Joint") in self.points and not p.get("Block") and not p.get("Fist") and p.get("Face", "Rest") == "Rest":
                v = points[p["Id"]]
                v = v - (v.min(0) + v.max(0)) / 2 + np.array(p["Middle"]) - self.pivot[p["Joint"]]
                self.points[p["Joint"]].append(v)
        self.points = {j: np.vstack(v) for j, v in self.points.items() if v}

    def lowest(self, turns, only=None):
        """The lowest point of a figure in each pose, with the hips at standing height, in hip heights."""
        out = []
        for w in turns:
            at, low = {}, 9.0
            for k, j in enumerate(JOINTS):
                up = PARENT[j]
                at[j] = self.pivot[j] if up is None else at[up] + w[I[up]] @ (self.pivot[j] - self.pivot[up])
                if j in self.points and (only is None or j in only):
                    low = min(low, (self.points[j] @ w[k][1]).min() + at[j][1])
            out.append(low)
        return np.array(out) / self.hip


def stride(path):
    """One stride of a recording, looped: world turns at each step and how far the shoes leave the ground."""
    take = Take(path)
    # The two moments a stride apart that look the most alike.
    found, n = None, len(take.turns)
    for a in range(4, n - 10, 2):
        for b in range(a + int(0.5 / take.step), min(n - 4, a + int(1.3 / take.step)), 2):
            odd = np.linalg.norm(take.turns[a] - take.turns[b])
            if found is None or odd < found[0]:
                found = (odd, a, b)
    if not found:
        return None
    a, b = found[1:]
    share = np.linspace(0, 1, STEPS + 1)[:-1]
    turns, high = take.at(a + (b - a) * share)
    # What does not quite meet at the seam is shared out along the stride.
    for k in range(len(JOINTS)):
        gap = Rotation.from_matrix(take.turns[a, k] @ take.turns[b, k].T).as_rotvec()
        turns[:, k] = Rotation.from_rotvec(gap[None] * share[:, None]).as_matrix() @ turns[:, k]
    high = high - (take.hips[b, 1] - take.hips[a, 1]) * share
    # People are a little lopsided; most of it is evened out so the loop does not limp.
    turns = blend(turns, np.roll(mirror(turns), STEPS // 2, 0), 0.42)
    high = (high + np.roll(high, STEPS // 2)) / 2
    # It starts with the left leg furthest forward.
    first = -int(np.argmax(pitch(turns[:, I["LegL"]])))
    turns, high = np.roll(turns, first, 0), np.roll(high, first)
    long, took = np.linalg.norm((take.hips[b] - take.hips[a])[[0, 2]]), (b - a) * take.step
    return turns, high, long, took


def even(turns, joint, target, share):
    """Moves the middle of a joint's nod to `target` and keeps `share` of its movement."""
    k = I[joint]
    v = Rotation.from_matrix(turns[:, k]).as_rotvec()
    middle = v.mean(0)
    turns[:, k] = Rotation.from_rotvec((v - middle) * share + np.array([target, 0, 0]) + middle * [0, 0.3, 0.3]).as_matrix()


def shape(turns, body, chest, head, legs, knee, arms, elbow):
    """Opens a recorded stride up: `legs`, `knee` and `arms` are how far each swings, in radians."""
    turns = turns.copy()
    joint = local(turns)
    even(turns, "Body", body, 0.9)
    even(turns, "Chest", chest, 0.9)
    even(turns, "Head", head, 0.35)
    fresh = local(turns)
    for side in "LR":
        p = pitch(turns[:, I["Leg" + side]])
        top, low = legs
        new = low + (p - p.min()) / (p.max() - p.min()) * (top - low)
        fresh[:, I["Leg" + side]] = turn("X", new - p) @ turns[:, I["Leg" + side]]
        bend = Rotation.from_matrix(joint[:, I["Shin" + side]]).as_rotvec()
        size = np.linalg.norm(bend, axis=1)
        new = knee[0] + (size - size.min()) / (size.max() - size.min()) * (knee[1] - knee[0])
        fresh[:, I["Shin" + side]] = Rotation.from_rotvec(bend * (new / size)[:, None]).as_matrix()
        a = joint[:, I["Arm" + side]]
        p = pitch(a)
        new = arms[0] + (p - p.min()) / (p.max() - p.min()) * (arms[1] - arms[0])
        fresh[:, I["Arm" + side]] = turn("X", new - p) @ a
        bend = Rotation.from_matrix(joint[:, I["Fore" + side]]).as_rotvec()
        size = np.linalg.norm(bend, axis=1)
        fresh[:, I["Fore" + side]] = Rotation.from_rotvec(bend / size[:, None] * (np.radians(elbow) + (size - size.mean()) * 1.1)[:, None]).as_matrix()
        fresh[:, I["Hand" + side]] = Rotation.from_rotvec(Rotation.from_matrix(joint[:, I["Hand" + side]]).as_rotvec() * 0.4).as_matrix()
        fresh[:, I["Foot" + side]] = joint[:, I["Foot" + side]]
    return world(fresh)


def ease(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def limits(joint):
    """Keeps joint turns of knees and elbows to what they can do."""
    for name, least, most in (("Shin", -2.4, 0.0), ("Fore", 0.0, 2.45)):
        for side in "LR":
            v = Rotation.from_matrix(joint[:, I[name + side]]).as_rotvec()
            v[:, 0] = np.clip(v[:, 0], least, most)
            joint[:, I[name + side]] = Rotation.from_rotvec(v).as_matrix()
    return joint


def smooth(values, wide, loop=False):
    k = np.exp(-0.5 * (np.arange(-3 * wide, 3 * wide + 1) / wide) ** 2)
    return np.convolve(np.pad(values, 3 * wide, "wrap" if loop else "edge"), k / k.sum(), "valid")


def running(shape_, made, **how):
    """A shaped stride with its bounce: shoes meet the ground, and leave it for as long as in the recording."""
    raw, high, long, took = made
    turns = shape(raw, **how)
    was, now = -shape_.lowest(raw), -shape_.lowest(turns)
    gap = high - was
    gap = smooth(gap - np.percentile(gap, 8), 1, True)
    bounce = now + np.maximum(gap, 0) * 1.15
    bounce = smooth(bounce, 1, True)
    return turns, bounce + np.maximum(0, now - bounce).max() * 0.6


def along(times, keys):
    return np.interp(times, *np.array(keys, float).T)


def leap(shape_, path, first, last, keys=16):
    take = Take(path)
    share = np.linspace(0, 1, keys)
    turns, _ = take.at(first + (last - first) * share)
    even(turns, "Head", -0.04, 0.4)
    # The recording throws both arms forward. Here the arm across from the leading leg
    # goes forward and the other one back, as over a hurdle.
    chest = turns[:, I["Chest"]]
    reach = np.sin(np.clip(share * 1.15, 0, 1) * np.pi)
    for name, swing, out, bend in (("R", 0.35 + 0.75 * reach, 0.16 + 0.2 * reach, 1.35 - 0.35 * reach), ("L", -0.25 - 0.5 * reach, -0.2 - 0.4 * reach, 1.35 - 0.3 * reach)):
        arm = chest @ turn("Z", out) @ turn("X", swing)
        fore = arm @ turn("X", bend)
        for j, want in (("Arm", arm), ("Fore", fore), ("Hand", fore)):
            k = [I[j + name]]
            turns[:, k] = blend(turns[:, k], want[:, None], 0.85)
    floor = -shape_.lowest(turns)
    air = ease(share, 0.06, 0.24) * (1 - ease(share, 0.8, 0.96))
    root = np.zeros((keys, 3))
    root[:, 1] = floor * (1 - air) + np.maximum(floor, 0.02) * air
    return turns, root, share


def tumble(shape_, fall, up, run, pace, ends):
    """Both feet fly up, flat on the back, a slide, a look round, and a scramble that ends in a run.

    `fall` and `up` are recordings; `run` is the finished stride, `pace` how many strides a
    second the scramble turns over, and `ends` where in the stride it lets go."""
    times = np.concatenate([np.arange(0, 1.5, 0.06), np.arange(1.5, 2.1001, 0.6 / 16)])
    last = times[-1]
    down, high = fall.at(along(times, FALL))
    even_head(down, 0.6)
    # Down on the seat of the trousers first, chin tucked in: nobody hits their head.
    for j, most in (("Body", 1.2), ("Chest", 1.08), ("Head", 0.5)):
        up_ = down[:, I[j]] @ np.array([0, 1.0, 0])
        over = np.arctan2(up_[:, 2], up_[:, 1]) - most
        over = np.where(over < -np.pi / 2, over + 2 * np.pi, over)
        down[:, I[j]] = turn("X", -np.logaddexp(0, over * 12) / 12) @ down[:, I[j]]
    # Both legs wave about in the air on the way along the grass.
    wave = 0.3 * ease(times, 0.42, 0.52) * (1 - ease(times, 0.8, 0.95))
    for side, beat in (("L", 0.0), ("R", 2.4)):
        lean(down, ["Leg" + side], wave * np.sin(times * 19 + beat))
        lean(down, ["Shin" + side, "Foot" + side], 1.5 * wave * np.sin(times * 19 + beat - 0.9))
    rise, _ = up.at(along(times, RISE))
    even_head(rise, 0.55)
    sat = sitting(times)
    # The scramble is the run, folded over with hands grabbing at the grass.
    phase = (ends + pace * (times - last)) % 1 * STEPS
    loop = np.concatenate([run, run[:1]])
    go = np.stack([Slerp(np.arange(STEPS + 1), Rotation.from_matrix(loop[:, k]))(phase).as_matrix() for k in range(len(JOINTS))], 1)
    fold = 1 - ease(times, 1.62, last)
    lean(go, ["Body"], -0.9 * fold)
    lean(go, ["Chest"], -1.08 * fold)
    lean(go, ["Head"], -0.45 * fold)
    for name, beat in (("L", 0.0), ("R", 0.5)):
        reach = 0.3 + 0.55 * np.cos((phase / STEPS + 0.5 + beat) * 2 * np.pi)
        p = pitch(go[:, I["Arm" + name]])
        bent = turn("X", reach - p) @ go[:, I["Arm" + name]]
        fore = turn("X", reach + 0.3) @ np.eye(3)
        for j, want in (("Arm", bent), ("Fore", fore), ("Hand", turn("X", reach + 0.1))):
            k = [I[j + name]]
            go[:, k] = blend(go[:, k], np.broadcast_to(want, (len(times), 3, 3))[:, None].copy(), fold)
    # Low enough for the hands to get there.
    for side in "LR":
        k = [I["Leg" + side]]
        go[:, k] = (turn("X", 0.42 * fold) @ go[:, I["Leg" + side]])[:, None]
        for j in ("Shin", "Foot"):
            go[:, I[j + side]] = turn("X", -0.36 * fold) @ go[:, I[j + side]]
    # Joined joint by joint, so knees and elbows only ever fold the way they can.
    turns = blend(local(down), local(sat), ease(times, 0.7, 0.92))
    turns = blend(turns, local(rise), ease(times, 1.26, 1.42))
    turns = world(limits(blend(turns, local(go), ease(times, 1.46, 1.6))))
    floor = -shape_.lowest(turns)
    root = np.zeros((len(times), 3))
    standing = fall.hips[290:320, 1].mean()
    land = ease(times, 0.34, 0.46)
    flying = (high - standing) * (1 - land) + floor * land
    bounce = 0.16 * np.maximum(0, np.sin(np.clip((times - 0.44) / 0.2, 0, 1) * np.pi)) + 0.05 * np.maximum(0, np.sin(np.clip((times - 0.64) / 0.14, 0, 1) * np.pi))
    root[:, 1] = np.maximum(floor, flying) + bounce
    root[:, 0] = -0.4 * ease(times, 0.05, 0.5) * (1 - ease(times, 1.45, 2.0))
    return turns, root, times


def sitting(times):
    """Sat up on the grass, propped on both hands behind, with a look one way and then the other."""
    look = np.interp(times, [0.86, 1.0, 1.08, 1.2, 1.28, 1.36], [0, 0.95, 0.95, -0.95, -0.95, 0])
    n = np.zeros_like(times)
    by = {"Body": turn("X", n + 0.5), "Chest": turn("Y", look * 0.22) @ turn("X", n + 0.4), "Head": turn("Y", look) @ turn("X", n + 0.05)}
    for side, s in (("L", -1), ("R", 1)):
        by["Arm" + side] = turn("Y", n - s * 0.35) @ turn("X", n - 0.6)
        by["Fore" + side] = turn("Y", n - s * 0.35) @ turn("X", n - 0.38)
        by["Hand" + side] = turn("Y", n - s * 0.35) @ turn("X", n - 1.2)
        up, down = (1.98, 0.42) if side == "L" else (1.5, 1.22)
        by["Leg" + side] = turn("Y", n - s * 0.24) @ turn("X", n + up)
        by["Shin" + side] = turn("Y", n - s * 0.24) @ turn("X", n + down)
        by["Foot" + side] = turn("Y", n - s * 0.4) @ turn("X", n + (0.0 if side == "L" else 1.5))
    return np.stack([by[j] for j in JOINTS], 1)


def even_head(turns, share):
    k = I["Head"]
    turns[:, k] = blend(turns[:, [I["Chest"]]], turns[:, [k]], share)[:, 0]


# Which moment of each recording plays when, in seconds after the feet go.
FALL = ((0, 354), (0.44, 432), (0.8, 470), (1.0, 474), (2.1, 474))
RISE = ((0, 340), (1.24, 340), (1.5, 400), (1.64, 432), (2.1, 440))
SPRINT = dict(body=-0.2, chest=-0.3, head=-0.05, legs=(1.32, -0.5), knee=(0.2, 2.15), arms=(0.78, -0.92), elbow=94)


def vectors(turns):
    return Rotation.from_matrix(turns.reshape(-1, 3, 3)).as_rotvec().reshape(len(turns), len(JOINTS), 3)


def best(data, takes):
    """The take that is most the same left and right makes the best loop."""
    found = None
    for name in takes:
        made = stride(data + "/" + name)
        if made:
            p = pitch(made[0])
            odd = np.abs(p[:, I["LegL"]] - np.roll(p[:, I["LegR"]], STEPS // 2)).mean()
            if found is None or odd < found[0]:
                found = (odd, name, made)
    return found[1:]


def make(data, folder):
    figure = Shape(folder)
    out = {}
    name, made = best(data, ["127/127_08.bvh"])
    out["Run"] = (name, *running(figure, made, **SPRINT))
    name, made = best(data, ["035/35_%02d.bvh" % i for i in range(17, 27)])
    out["Jog"] = (name, *running(figure, made, body=-0.1, chest=-0.16, head=-0.02, legs=(0.86, -0.42), knee=(0.24, 1.9), arms=(0.5, -0.8), elbow=88))
    name, made = best(data, ["035/35_%02d.bvh" % i for i in range(1, 11)])
    out["Walk"] = (name, *running(figure, made, body=0.0, chest=-0.03, head=0.0, legs=(0.52, -0.3), knee=(0.08, 1.2), arms=(0.3, -0.36), elbow=26))
    out["Leap"] = ("049/49_05.bvh", *leap(figure, data + "/049/49_05.bvh", 44, 120))
    out["Tumble"] = ("090/90_17.bvh, 139/139_18.bvh", *tumble(figure, Take(data + "/090/90_17.bvh", 300), Take(data + "/139/139_18.bvh", 540), out["Run"][1], 3.1, 0.30))
    return figure, out


if __name__ == "__main__":
    figure, clips = make(sys.argv[1], sys.argv[2])
    text = ["-- Written by models/motion.py from the CMU motion capture database (mocap.cs.cmu.edu).",
            "-- Turns are three numbers each, thousandths of a radian, joint by joint. Heights and",
            "-- offsets are shares of the height of the hips. A stride is 24 steps; the others are",
            "-- played once, with a time or a share of the way for each key.",
            "return {", "\tSteps = %d," % STEPS, '\tJoints = { "%s" },' % '", "'.join(JOINTS)]
    for name, (source, turns, root, *times) in clips.items():
        text.append("\t%s = { -- %s" % (name, source))
        if times:
            text.append("\t\tTimes = { %s }," % ", ".join("%.3f" % x for x in times[0]))
            text.append("\t\tRoot = { %s }," % ", ".join("%.3f" % x for x in root.reshape(-1)))
        else:
            text.append("\t\tBounce = { %s }," % ", ".join("%.3f" % x for x in root))
        text.append("\t\tTurns = {")
        for k in range(len(JOINTS)):
            text.append("\t\t\t{ %s }," % ", ".join("%d" % round(x * 1000) for x in vectors(local(turns))[:, k].reshape(-1)))
        text.append("\t\t},\n\t},")
    text.append("}")
    open(sys.argv[3], "w").write("\n".join(text) + "\n")
