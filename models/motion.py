"""Turns motion capture of people running and walking into turns for the game's joints.

    python motion.py <cmu-mocap/data> <Motions.luau>

Uses the Carnegie Mellon motion capture database (mocap.cs.cmu.edu), as BVH.
"""
import sys

import numpy as np

JOINTS = ["Body", "Chest", "Head", "ArmL", "ArmR", "ForeL", "ForeR", "HandL", "HandR", "LegL", "LegR", "ShinL", "ShinR", "FootL", "FootR"]
SOURCE = {"Body": "Hips", "Chest": "Spine1", "Head": "Head", "ArmL": "LeftArm", "ArmR": "RightArm", "ForeL": "LeftForeArm", "ForeR": "RightForeArm", "HandL": "LeftHand", "HandR": "RightHand",
          "LegL": "LeftUpLeg", "LegR": "RightUpLeg", "ShinL": "LeftLeg", "ShinR": "RightLeg", "FootL": "LeftFoot", "FootR": "RightFoot"}
PARENT = {"Chest": "Body", "Head": "Chest", "ArmL": "Chest", "ArmR": "Chest", "ForeL": "ArmL", "ForeR": "ArmR", "HandL": "ForeL", "HandR": "ForeR",
          "LegL": None, "LegR": None, "ShinL": "LegL", "ShinR": "LegR", "FootL": "ShinL", "FootR": "ShinR", "Body": None}
STEPS = 24


def turn(axis, angle):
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


def clip(path, legs_up):
    """One stride as local turns: (joint, step, 3) turn vectors, the hips' bounce and the stride's length."""
    world, hips, step = read(path)
    # Frame 0 is the T-pose the bones are measured from; the recording starts after it.
    still = {j: world[SOURCE[j]][0] for j in JOINTS}
    down = {"L": turn("Z", np.array(-np.pi / 2)), "R": turn("Z", np.array(np.pi / 2))}
    now = {}
    for j in JOINTS:
        w = world[SOURCE[j]][1:] @ still[j].T
        if j[:-1] in ("Arm", "Fore", "Hand"):
            w = w @ down[j[-1]].T
        now[j] = w
    ground = hips[1:]
    # The way they are going, made straight ahead.
    going = ground[-1] - ground[0]
    face = turn("Y", np.array(-np.arctan2(going[0], going[2])))
    flip = np.diag([-1.0, 1, -1])  # their +z ahead, ours -z
    for j in JOINTS:
        now[j] = flip @ face @ now[j] @ face.T @ flip
    # A stride runs from one furthest swing of the left leg to the next.
    swing = -now["LegL"][:, 2, 1]
    swing = np.convolve(np.pad(swing, 4, "edge"), np.ones(9) / 9, "valid")
    tops = [i for i in range(6, len(swing) - 6) if swing[i] == swing[i - 6:i + 7].max() and swing[i] > np.percentile(swing, 80)]
    pairs = [(a, b) for a, b in zip(tops, tops[1:]) if 0.4 < (b - a) * step < 1.6]
    def seam(p):
        return sum(np.linalg.norm(now[j][p[0]] - now[j][p[1]]) for j in JOINTS)
    if not pairs:
        return None
    a, b = min(pairs, key=seam)
    long = np.linalg.norm((ground[b] - ground[a])[[0, 2]]) / legs_up * 2.75
    local = {j: now[j] if PARENT[j] is None else np.swapaxes(now[PARENT[j]], 1, 2) @ now[j] for j in JOINTS}
    from scipy.spatial.transform import Rotation, Slerp
    out = np.zeros((len(JOINTS), STEPS, 3))
    times = np.linspace(a, b, STEPS + 1)[:-1]
    for k, j in enumerate(JOINTS):
        r = Rotation.from_matrix(local[j])
        first = Slerp(np.arange(len(local[j])), r)
        v = first(times)
        # What does not quite meet at the seam is shared out along the stride.
        gap = (r[a] * r[b].inv()).as_rotvec()
        fixed = Rotation.from_rotvec(gap[None] * np.linspace(0, 1, STEPS + 1)[:-1, None]) * v
        out[k] = fixed.as_rotvec()
    high = np.interp(times, np.arange(len(ground)), ground[:, 1])
    high = high - (ground[b, 1] - ground[a, 1]) * np.linspace(0, 1, STEPS + 1)[:-1]
    return out, high / legs_up - 1, long, (b - a) * step


if __name__ == "__main__":
    text = ["-- Written by models/motion.py from the CMU motion capture database (mocap.cs.cmu.edu).",
            "-- Each stride: 24 steps of three-number turns, thousandths of a radian, joint by joint.",
            "return {", "\tSteps = %d," % STEPS, '\tJoints = { "%s" },' % '", "'.join(JOINTS)]
    for name, takes in (("Run", ["009/09_%02d.bvh" % i for i in range(1, 12)]), ("Jog", ["035/35_%02d.bvh" % i for i in range(17, 27)]), ("Walk", ["035/35_%02d.bvh" % i for i in range(1, 11)])):
        best = None
        for take in takes:
            full = sys.argv[1] + "/" + take
            legs = float(open(full).read().split("Frame Time")[1].split("\n")[1].split()[1])  # hip height in the T-pose
            made = clip(full, legs)
            # The take that is most the same left and right makes the best loop.
            if made:
                left, right = made[0][9, :, 0], np.roll(made[0][10, :, 0], STEPS // 2)
                odd = np.abs(left - right).mean() + np.abs(made[0][3, :, 0] - np.roll(made[0][4, :, 0], STEPS // 2)).mean() * 0.5
                if best is None or odd < best[0]:
                    best = (odd, take, *made)
        odd, take, turns, bounce, long, took = best
        print(name, take, "stride %.1f studs in %.2f s, uneven %.2f, hips %.2f to %.2f, thigh %.0f to %.0f deg, knee %.0f to %.0f, elbow %.0f to %.0f" % (long, took, odd, bounce.min(), bounce.max(), *np.degrees([turns[9, :, 0].min(), turns[9, :, 0].max(), turns[11, :, 0].min(), turns[11, :, 0].max(), turns[5, :, 0].min(), turns[5, :, 0].max()])))
        text.append("\t%s = {" % name)
        text.append("\t\tBounce = { %s }," % ", ".join("%.3f" % x for x in bounce))
        text.append("\t\tTurns = {")
        for k in range(len(JOINTS)):
            text.append("\t\t\t{ %s }," % ", ".join("%d" % round(x * 1000) for x in turns[k].reshape(-1)))
        text.append("\t\t},\n\t},")
    text.append("}")
    open(sys.argv[2], "w").write("\n".join(text) + "\n")
