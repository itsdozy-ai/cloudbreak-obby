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
                # Shoulders and hips draw in a little under the body's own piece.
                low = keep & (mine < 0.5)
                under(out, low, n, (0.5 - mine) / 0.1)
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
                under(out, reachable & (s > 0), n, s / 0.04, 0.5)
                cap(out, reachable & (s > 0), p, axis, s, r)
        elif stem == "Body":
            legs = share[:, J["LegL"]] + share[:, J["LegR"]] + share[:, J["ShinL"]] + share[:, J["ShinR"]]
            up = rest.at["Chest"][1]
            arms = sum(share[:, J[k]] for k in ("ArmL", "ArmR", "ForeL", "ForeR", "HandL", "HandR"))
            keep = (legs < 0.86) & (arms < 0.2) & (v[:, 1] < up + 0.14)
            reachable = (arms < 0.3) & (legs < 0.995)
            under(out, v[:, 1] > up, n, (v[:, 1] - up) / 0.05, 1.6)
            under(out, legs > 0.5, n, (legs - 0.5) / 0.1)
        elif stem == "Chest":
            arms = sum(share[:, J[k]] for k in ("ArmL", "ArmR", "ForeL", "ForeR", "HandL", "HandR"))
            low = rest.at["Chest"][1]
            keep = (arms < 0.86) & (share[:, J["Head"]] < 0.8) & (v[:, 1] > low)
            reachable = arms < 0.995
            under(out, arms > 0.5, n, (arms - 0.5) / 0.1)
        else:
            keep = share[:, J["Head"]] > 0.02
        # Whole triangles only, a little past the joint, so no gaps can open.
        faces = f[keep[f].any(1) & reachable[f].all(1)]
        if len(faces):
            used, back = np.unique(faces, return_inverse=True)
            yield joint, out[used], back.reshape(-1, 3), used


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
