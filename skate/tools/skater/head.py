"""The head's shape: the player's own face, measured in his videos, on a skull and neck.

The surface is a grid. Each column is an angle round the head, each row a ray that starts
inside it, so every point can be found by walking along its ray until it leaves the head.
"""
import pickle
import numpy as np
from scipy.interpolate import RBFInterpolator

UNIT, CHIN_Y, BROW_Z = .168, 1.566, .098       # metres per measured unit, and where the face sits on the skeleton


def face(path):
    """The 478 measured points, upright, evened out left to right, on the skeleton. Also how to get back."""
    X = pickle.load(open(path, 'rb'))['X']
    # The mirror plane: pair every point with the one across, starting from a rough guess, and refine.
    fix = np.eye(3); mid = np.zeros(3); pair = None
    pts = X.copy()
    yaw = np.arctan2(X[234, 2] - X[454, 2], X[454, 0] - X[234, 0])
    def turn_y(a): c, s = np.cos(a), np.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
    def turn_z(a): c, s = np.cos(a), np.sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
    A = turn_y(-yaw)
    if abs((X @ A.T)[234, 2] - (X @ A.T)[454, 2]) > abs((X @ A)[234, 2] - (X @ A)[454, 2]): A = A.T
    for _ in range(12):
        P = X @ A.T; c = (P[234] + P[454])[0] / 2 if pair is None else ((P + P[pair])[:, 0] / 2).mean()
        M = (P - [c, 0, 0]) * [-1, 1, 1] + [c, 0, 0]
        d = ((M[:, None] - P[None]) ** 2).sum(-1); pair = d.argmin(1)
        good = pair[pair] == np.arange(len(P))
        Q = P[pair] * [1, 1, 1]
        a, b = P[good], P[pair[good]]                   # the vector between partners should lie along x
        v = (a - b) * np.sign(a - b)[:, :1]; v = v[abs(v[:, 0]) > .1]
        A = turn_y(np.arctan2(v[:, 2].sum(), v[:, 0].sum())) @ turn_z(-np.arctan2(v[:, 1].sum(), v[:, 0].sum())) @ A
    P = X @ A.T; c = ((P + P[pair])[:, 0] / 2)[good].mean(); P = P - [c, 0, 0]
    # Upright: forehead over chin leans back a little.
    t = np.arctan2(P[10, 2] - P[152, 2], P[10, 1] - P[152, 1]) + np.radians(5)
    c1, s1 = np.cos(t), np.sin(t); T = np.array([[1, 0, 0], [0, c1, s1], [0, -s1, c1]]); P = P @ T.T
    even = P.copy(); m = P[pair] * [-1, 1, 1]; even[good] = P[good] * .4 + m[good] * .6   # keeps some of his own unevenness
    out = even * UNIT; shift = np.array([0, CHIN_Y - out[152, 1], BROW_Z - out[9, 2]]); 
    return out + shift, P * UNIT + shift, dict(A=T @ A, c=c, shift=shift, pair=pair, good=good)


AX = -.002                                                  # z of the line the angles go round
def polar(p): return np.arctan2(p[..., 0], p[..., 2] - AX), np.hypot(p[..., 0], p[..., 2] - AX)

SCALE = .095                                                # turns an angle into metres along the face
OVAL = [10,338,297,332,284,251,389,356,454,323,361,288,397,365,379,378,400,377,152,148,176,149,150,136,172,58,132,93,234,127,162,21,54,103,67,109]
LID_R = [33,246,161,160,159,158,157,173,133,155,154,153,145,144,163,7]
LID_L = [263,466,388,387,386,385,384,398,362,382,381,380,374,373,390,249]


def ellipsoid(p, c, r):
    q = (p - c) / r; k = np.linalg.norm(q, axis=-1); g = np.linalg.norm(q / r, axis=-1)
    return k * (k - 1) / np.maximum(g, 1e-9)

def smin(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)

def capsule(p, a, b, ra, rb, squash=(1, 1, 1)):
    a, b, s = np.array(a, float), np.array(b, float), np.array(squash, float)
    p = (p - a) / s; d = (b - a) / s; h = np.clip((p @ d) / (d @ d), 0, 1)
    return (np.linalg.norm(p - h[..., None] * d, axis=-1) - (ra + (rb - ra) * h)) * min(s)

def skull(p):
    x = p * [1, 1, 1]
    d = ellipsoid(x, np.array([0, 1.708, -.008]), np.array([.0775, .092, .099]))
    d = smin(d, ellipsoid(x, np.array([0, 1.715, -.035]), np.array([.076, .080, .076])), .03)     # back of the skull
    d = smin(d, ellipsoid(x, np.array([0, 1.638, .004]), np.array([.0735, .060, .064])), .03)       # between the jaws
    d = smin(d, ellipsoid(x, np.array([0, 1.603, .046]), np.array([.047, .035, .054])), .02)      # under the chin
    n = capsule(x, [0, 1.40, -.042], [0, 1.64, -.018], .0745, .0615, (1.0, 1, .97))                  # neck
    slope = capsule(x * [1, 1, 1], [0, 1.545, -.040], [.0, 1.40, -.034], .030, .110, (1.25, 1, .50)); n = smin(n, slope, .05)    # it widens into the shoulders
    return smin(d, n, .03)


class Face:
    def __init__(self, lm):
        self.lm = lm
        th, r = polar(lm[:468])
        at = np.c_[th * SCALE, lm[:468, 1]]
        extra_at, extra_r = [], []
        for lid in (LID_R, LID_L):                          # the eyeball bulges between the lids
            e = lm[lid]; c = e.mean(0); t, q = polar(c)
            for f in (0., .45):
                for pt in (e if f else e[:1]):
                    m = c + (pt - c) * f; tt, qq = polar(m); extra_at.append([tt * SCALE, m[1]]); extra_r.append(qq + .0022 * (1 - f * f))
        self.f = RBFInterpolator(np.r_[at, extra_at], np.r_[r, extra_r], kernel='thin_plate_spline', smoothing=2e-7, neighbors=60)
        self.oval = at[OVAL]
    def radius(self, th, y): 
        s = np.stack([th * SCALE, y], -1); return self.f(s.reshape(-1, 2)).reshape(np.shape(th))
    def inside(self, th, y):
        """Signed distance to the edge of the measured face, inside positive."""
        p = np.stack([th * SCALE, y], -1); a = self.oval; b = np.roll(a, -1, 0)
        d = np.full(p.shape[:-1], 9.); hit = np.zeros(p.shape[:-1], bool)
        for s, e in zip(a, b):
            v = e - s; h = np.clip(((p - s) @ v) / (v @ v), 0, 1); d = np.minimum(d, np.linalg.norm(p - s - h[..., None] * v, axis=-1))
            with np.errstate(divide='ignore', invalid='ignore'):
                hit ^= ((s[1] > p[..., 1]) != (e[1] > p[..., 1])) & (p[..., 0] < (e[0] - s[0]) * (p[..., 1] - s[1]) / (e[1] - s[1]) + s[0])
        return np.where(hit, d, -d)


def rows(n):
    """Where each row's ray starts (y on the axis) and how steeply it climbs, top of the head to the collar."""
    key = [(0, 1.690, 90), (.10, 1.690, 62), (.22, 1.690, 26), (.30, 1.700, 8), (.36, 1.690, 2), (.62, 1.605, 0), (.735, 1.575, 0), (.775, 1.583, -14), (.83, 1.590, -36), (.88, 1.565, -22), (.92, 1.535, -4), (1, 1.44, 0)]
    v = np.linspace(0, 1, n); k = np.array(key, float)
    from scipy.interpolate import PchipInterpolator
    return v, PchipInterpolator(k[:, 0], k[:, 1])(v), np.radians(PchipInterpolator(k[:, 0], k[:, 2])(v))

def columns(n):
    """Angles round the head: closer together over the face. u=0 and 1 meet at the back."""
    u = np.linspace(0, 1, n); s = u * 2 - 1
    return u, np.pi * (.62 * s + .38 * s ** 3)


def build(lm, nu=97, nv=120):
    F = Face(lm); u, th = columns(nu); v, oy, el = rows(nv)
    TH = np.broadcast_to(th, (nv, nu)); EL = np.where(el[:, None] < 0, el[:, None] * (.5 + .5 * np.cos(th)) ** .8, el[:, None])  # only the front dips under the chin
    # Behind, the rows simply go down; only in front do they turn under the chin.
    down = np.minimum(np.interp(v, [0, .24, .62, .735, 1], [1.690, 1.690, 1.605, 1.572, 1.44]), 1.69); f = (.5 + .5 * np.cos(th)) ** .8
    OY = np.where(v[:, None] > .62, oy[:, None] * f + down[:, None] * (1 - f), oy[:, None])
    # Face radius on a fine table, so that the walk along the rays is quick.
    ty = np.linspace(1.53, 1.80, 271); FR = F.radius(np.broadcast_to(th, (271, nu)), np.broadcast_to(ty[:, None], (271, nu))); FW = F.inside(np.broadcast_to(th, (271, nu)), np.broadcast_to(ty[:, None], (271, nu)))
    def look(T, y):
        k = np.clip((y - ty[0]) / (ty[1] - ty[0]), 0, 269.999); i = k.astype(int); f = k - i; j = np.arange(nu)
        return T[i, j] * (1 - f) + T[i + 1, j] * f
    def outside(t):
        rho, y = t * np.cos(EL), OY + t * np.sin(EL)
        p = np.stack([np.sin(TH) * rho, y, AX + np.cos(TH) * rho], -1); d = skull(p)
        w = np.clip((look(FW, y) + .002) / (.007 + .023 * np.clip(np.abs(TH) / 1.1, 0, 1) ** 1.5), 0, 1); w = w * w * (3 - 2 * w); w = np.where((y > 1.532) & (y < 1.799), w, 0)
        return d * (1 - w) + (rho - look(FR, y)) * np.cos(EL) * w, p
    # Walk out from inside; the last crossing found by halving.
    ts = np.linspace(.02, .20, 181); prev = outside(np.full((nv, nu), ts[0]))[0]; lo = np.full((nv, nu), ts[0]); hi = np.full((nv, nu), ts[-1]); done = np.zeros((nv, nu), bool)
    for a, b in zip(ts[:-1], ts[1:]):
        d = outside(np.full((nv, nu), b))[0]; hit = ~done & (d > 0); lo[hit] = a; hi[hit] = b; done |= hit
    for _ in range(22):
        m = (lo + hi) / 2; d = outside(m)[0]; lo = np.where(d > 0, lo, m); hi = np.where(d > 0, m, hi)
    P = outside((lo + hi) / 2)[1]
    return dict(P=P, u=u, v=v, th=th, F=F)


def normals(P, wrap=True):
    du = np.empty_like(P); 
    if wrap: Q = P[:, :-1]; q = np.roll(Q, -1, 1) - np.roll(Q, 1, 1); du = np.concatenate([q, q[:, :1]], 1)
    else: du = np.gradient(P, axis=1)
    n = np.cross(np.gradient(P, axis=0), du); return n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)

if __name__ == '__main__':
    import sys
    import save
    lm, raw, _ = face(sys.argv[1]); g = build(lm); P = g['P']; print(P.min((0, 1)), P.max((0, 1)))
    for i in (10, 9, 1, 152, 234, 454, 33, 263, 0, 17): print(i, lm[i].round(4))
    c = P[:, P.shape[1] // 2]; print(np.c_[c[::6, 1], c[::6, 2]].round(3).tolist())
    save.parts(sys.argv[2], 'h', [dict(pos=P, nor=normals(P), index=save.grid_index(*P.shape[:2]), color=[.62, .45, .36])])
