"""Turns a shaped, dressed body into stiff pieces that turn at the joints.

The game moves people by placing pieces, one set per joint. Where two pieces meet
at an elbow or a knee, both run past the joint and round off like the end of a
capsule, so a bent limb stays closed.
"""
import numpy as np

import human as H

J = {name: i for i, name in enumerate(H.JOINTS)}
PARENT = {"Chest": "Body", "Head": "Chest", "ArmL": "Chest", "ArmR": "Chest", "ForeL": "ArmL", "ForeR": "ArmR", "HandL": "ForeL", "HandR": "ForeR",
          "LegL": "Body", "LegR": "Body", "ShinL": "LegL", "ShinR": "LegR", "FootL": "ShinL", "FootR": "ShinR"}
STARTS = {"Body": "spine05", "Chest": "spine03", "Head": "neck02", "Arm": "upperarm01", "Fore": "lowerarm01", "Hand": "wrist", "Leg": "upperleg01", "Shin": "lowerleg01", "Foot": "foot"}


class Rest:
    """The standing pose everything is measured from: arms down, legs straight."""
    def __init__(self, v, floor):
        self.floor = floor
        at = {}
        for joint in H.JOINTS:
            side = joint[-1] if joint[-1] in "LR" and joint not in ("Body",) else ""
            stem = joint[:-1] if side else joint
            at[joint] = H.studs(H.bone(v, STARTS[stem] + ("." + side if side else "")), floor)
        at["Body"] = (at["LegL"] + at["LegR"]) / 2 * [0, 1, 1]
        self.first = at
        turn = {j: np.eye(3) for j in H.JOINTS}
        place = dict(at)
        for side, s in (("L", -1), ("R", 1)):
            hand, fore, arm = "Hand" + side, "Fore" + side, "Arm" + side
            turn[arm] = H.between(at[fore] - at[arm], np.array([s * 0.19, -1, 0.02]))
            turn[fore] = H.between(at[hand] - at[fore], np.array([s * 0.11, -1, -0.10]))
            turn[hand] = turn[fore]
            place[fore] = place[arm] + turn[arm] @ (at[fore] - at[arm])
            place[hand] = place[fore] + turn[fore] @ (at[hand] - at[fore])
            foot, shin, leg = "Foot" + side, "Shin" + side, "Leg" + side
            turn[leg] = H.between(at[shin] - at[leg], np.array([s * 0.035, -1, -0.01]))
            turn[shin] = H.between(at[foot] - at[shin], np.array([s * 0.02, -1, 0.03]))
            place[shin] = place[leg] + turn[leg] @ (at[shin] - at[leg])
            place[foot] = place[shin] + turn[shin] @ (at[foot] - at[shin])
            turn[foot] = H.about([0, 1, 0], s * 0.10)
        self.turn, self.at = turn, place

    def pose(self, points, share):
        """Moves corners (in studs) with the joints they belong to."""
        out = np.zeros_like(points)
        for joint, i in J.items():
            w = share[:, i]
            on = w > 1e-4
            out[on] += w[on, None] * ((points[on] - self.first[joint]) @ self.turn[joint].T + self.at[joint])
        return out

    def settle(self, lowest):
        """Puts the lowest point of the shoes on the ground."""
        for j in self.at:
            self.at[j] = self.at[j] - [0, lowest, 0]


def heads(rest, joint):
    """The joint's place and the direction its limb runs in."""
    ends = {"Arm": "Fore", "Fore": "Hand", "Leg": "Shin", "Shin": "Foot"}
    stem, side = joint[:-1], joint[-1]
    if stem in ends:
        d = rest.at[ends[stem] + side] - rest.at[joint]
        return rest.at[joint], d / np.linalg.norm(d)
    return rest.at[joint], np.array([0, -1.0, 0])


def rotation(x, y, z):
    """The same as CFrame.Angles in the game."""
    cx, sx, cy, sy, cz, sz = np.cos(x), np.sin(x), np.cos(y), np.sin(y), np.cos(z), np.sin(z)
    return np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])


def quaternion(m):
    w = np.sqrt(max(0, 1 + m[0, 0] + m[1, 1] + m[2, 2])) / 2
    return np.array([w, (m[2, 1] - m[1, 2]) / (4 * w), (m[0, 2] - m[2, 0]) / (4 * w), (m[1, 0] - m[0, 1]) / (4 * w)])


def times(a, b):
    aw, ax, ay, az = np.moveaxis(a, -1, 0)
    bw, bx, by, bz = np.moveaxis(b, -1, 0)
    return np.stack([aw * bw - ax * bx - ay * by - az * bz, aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx, aw * bz + ax * by - ay * bx + az * bw], -1)


SEAT = 1.5  # studs from the floor to what people sit on, as in the game


def sitting(v, n, share, rest):
    """Bends corners at the hips and knees into the game's way of sitting (`seated`
    in Figure.luau), as one skin, so knees and laps have no seams. The hips stay
    where they are and the legs swing up."""
    at = rest.at
    hip = at["Body"][1]
    upper = np.linalg.norm(at["LegL"] - at["ShinL"])
    leg = np.pi / 2 - np.arcsin(np.clip((SEAT + hip * 0.09 - at["ShinL"][1]) / upper, -0.5, 0.75))
    turns = {"LegL": (leg, 0, -0.16), "LegR": (leg - 0.05, 0, 0.12), "ShinL": (-leg + 0.04, 0, 0.1), "ShinR": (-leg - 0.1, 0, -0.06), "FootL": (-0.04, 0, 0.06), "FootR": (0.15, 0, -0.06)}
    turn, place = {}, {}
    for joint in ("LegL", "LegR", "ShinL", "ShinR", "FootL", "FootR"):
        above = {"Shin": "Leg", "Foot": "Shin"}.get(joint[:-1])
        r = rotation(*turns[joint])
        if above:
            above += joint[-1]
            turn[joint] = turn[above] @ r
            place[joint] = place[above] + turn[above] @ (at[joint] - at[above])
        else:
            turn[joint], place[joint] = r, at[joint]
    # Blended as whole turns (dual quaternions), so bent knees keep their thickness.
    real, dual = np.zeros((len(v), 4)), np.zeros((len(v), 4))
    for joint, i in J.items():
        q = quaternion(turn[joint]) if joint in turn else np.array([1.0, 0, 0, 0])
        t = place[joint] - turn[joint] @ at[joint] if joint in turn else np.zeros(3)
        real += share[:, i, None] * q
        dual += share[:, i, None] * times(np.array([0, *t]) / 2, q)
    size = np.linalg.norm(real, axis=1, keepdims=True)
    real, dual = real / size, dual / size
    back = real * [1, -1, -1, -1]

    def spin(x):
        return times(times(real, np.concatenate([np.zeros((len(x), 1)), x], 1)), back)[:, 1:]

    return spin(v) + 2 * times(dual, back)[:, 1:], spin(n)


def split(v, f, share, rest, n):
    """Yields (joint, corners, triangles, which old corners) for each stiff piece."""
    count = len(v)
    chain = {"Fore": "Arm", "Hand": "Fore", "Shin": "Leg", "Foot": "Shin"}
    limb = {}
    # How far along each limb a corner is, and whether it is part of that limb at all.
    for joint in H.JOINTS:
        keep = np.zeros(count, bool)
        reachable = np.ones(count, bool)
        out = v.copy()
        stem, side = (joint[:-1], joint[-1]) if joint[-1] in "LR" and joint != "Head" else (joint, "")
        w = share[:, J[joint]]
        if stem in ("Arm", "Fore", "Hand", "Leg", "Shin", "Foot"):
            family = {"Arm": ["Arm", "Fore", "Hand"], "Leg": ["Leg", "Shin", "Foot"]}["Arm" if stem in ("Arm", "Fore", "Hand") else "Leg"]
            mine = sum(share[:, J[k + side]] for k in family)
            top = stem in ("Arm", "Leg")
            keep = mine > (0.12 if top else 0.5)
            reachable = mine > 0.02
            # The near end.
            p, d = heads(rest, joint)
            if not top:
                up, ud = heads(rest, chain[stem] + side)
                axis = (d + ud) / np.linalg.norm(d + ud)
                s = (v - p) @ axis
                ring = keep & (np.abs(s) < 0.12)
                r = reach(v[ring], p, axis) if ring.any() else 0.2
                r = r * (0.9 if stem in ("Fore", "Shin") else 0.6)
                keep &= s > -r * 0.9
                reachable &= s > -0.5
                under(out, reachable & (s < 0), n, -s / 0.04)
                cap(out, reachable & (s < 0), p, axis, s, r)
            else:
                # Shoulders and hips end in a ball round the joint, tucked just inside
                # the body's own piece, so nothing sticks out when they swing.
                axis = d
                s = (v - p) @ axis
                far = np.linalg.norm((v - p) - s[:, None] * axis, axis=1)
                ring = (mine > 0.6) & (np.abs(s - 0.12) < 0.10)
                r = (np.percentile(far[ring], 60) if ring.sum() > 5 else 0.2)
                keep = (mine > 0.35) & (s > -r * 0.92)
                reachable = (mine > 0.02) & (s > -0.6)
                rise = np.clip((0.10 - s) / 0.16, 0, 1)
                rise = rise * rise * (3 - 2 * rise)
                ball = np.sqrt(np.clip(r * r - np.clip(s, -r, 0) ** 2, 0, None)) * 0.96
                want = far * (1 - rise) + np.minimum(far, ball) * rise
                # What belongs mostly to the trunk is drawn in to the arm's own width.
                loose = np.clip((0.62 - mine) / 0.24, 0, 1)
                want = want * (1 - loose) + np.minimum(want, r * 0.94) * loose
                move = reachable & ((rise > 0) | (loose > 0))
                off = (v - p) - s[:, None] * axis
                out[move] = (p + np.clip(s, -r, None)[:, None] * axis + off * (want / np.maximum(far, 1e-6))[:, None])[move]
            # The far end.
            after = {"Arm": "Fore", "Fore": "Hand", "Leg": "Shin", "Shin": "Foot"}.get(stem)
            if after:
                p, d = heads(rest, after + side)
                _, ud = heads(rest, joint)
                axis = (d + ud) / np.linalg.norm(d + ud)
                s = (v - p) @ axis
                ring = (mine > 0.5) & (np.abs(s) < 0.12)
                r = reach(v[ring], p, axis) if ring.any() else 0.2
                r = r * (0.9 if stem in ("Arm", "Leg") else 0.6)
                keep &= s < r * 0.9
                reachable &= s < 0.5
                under(out, reachable & (s > 0), n, s / 0.05, 2.0)
                cap(out, reachable & (s > 0), p, axis, s, r)
        elif stem == "Body":
            legs = sum(share[:, J[k]] for k in ("LegL", "LegR", "ShinL", "ShinR", "FootL", "FootR"))
            up = rest.at["Chest"][1]
            arms = sum(share[:, J[k]] for k in ("ArmL", "ArmR", "ForeL", "ForeR", "HandL", "HandR"))
            keep = (legs < 0.93) & (arms < 0.2) & (v[:, 1] < up + 0.14)
            reachable = (arms < 0.3) & (legs < 0.995)
            under(out, v[:, 1] > up, n, (v[:, 1] - up) / 0.05, 1.6)
            under(out, legs > 0.5, n, (legs - 0.5) / 0.1)
            for side in "LR":
                keep &= stump(out, v, p_d=heads(rest, "Leg" + side), mine=sum(share[:, J[k + side]] for k in ("Leg", "Shin", "Foot")), reachable=reachable)
        elif stem == "Chest":
            arms = sum(share[:, J[k]] for k in ("ArmL", "ArmR", "ForeL", "ForeR", "HandL", "HandR"))
            low = rest.at["Chest"][1]
            keep = (arms < 0.93) & (share[:, J["Head"]] < 0.8) & (v[:, 1] > low)
            reachable = arms < 0.995
            under(out, arms > 0.5, n, (arms - 0.5) / 0.1)
            # The stump left at each shoulder is a ball too, a little inside the sleeve.
            for side in "LR":
                keep &= stump(out, v, p_d=heads(rest, "Arm" + side), mine=sum(share[:, J[k + side]] for k in ("Arm", "Fore", "Hand")), reachable=reachable)
        else:
            keep = share[:, J["Head"]] > 0.02
        # Whole triangles only, a little past the joint, so no gaps can open.
        faces = f[keep[f].any(1) & reachable[f].all(1)]
        if len(faces):
            used, back = np.unique(faces, return_inverse=True)
            yield joint, out[used], back.reshape(-1, 3), used


def stump(out, v, p_d, mine, reachable):
    """Ends the trunk in a ball where a limb starts. Says which corners to keep."""
    p, d = p_d
    s = (v - p) @ d
    off = (v - p) - s[:, None] * d
    far = np.linalg.norm(off, axis=1)
    ring = (mine > 0.6) & (np.abs(s - 0.12) < 0.10)
    r = np.percentile(far[ring], 60) if ring.sum() > 5 else 0.2
    end = (mine > 0.5) & (s > 0) & reachable
    ball = np.sqrt(np.clip(r * r - np.clip(s, 0, r) ** 2, 0, None)) * 0.9
    out[end] = (p + np.clip(s, 0, r)[:, None] * d + off * (np.minimum(far, ball) / np.maximum(far, 1e-6))[:, None])[end]
    return ~((mine > 0.5) & (s > r * 0.8))


def reach(ring, p, axis):
    off = ring - p
    off = off - (off @ axis)[:, None] * axis
    return max(0.05, float(np.median(np.linalg.norm(off, axis=1))))


def cap(out, which, p, axis, s, r):
    """Rounds the end of a limb off like the end of a capsule."""
    if which.any():
        along = s[which][:, None] * axis
        off = out[which] - p - along
        along = np.clip(s[which], -r, r)[:, None] * axis
        out[which] = p + along + off * np.sqrt(np.clip(1 - (s[which] / r) ** 2, 0.0, 1))[:, None]


def under(out, which, n, share, deep=1.0):
    """Tucks the part of a piece that lies beneath its neighbor just out of sight."""
    out[which] -= n[which] * (0.012 * deep * np.clip(share[which], 0, 1))[:, None]
