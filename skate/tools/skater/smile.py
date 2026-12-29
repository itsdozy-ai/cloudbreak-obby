"""His smile: the skin round the mouth, moved. The corners go out, up and back, the lips stretch thinner, the cheeks rise."""
import numpy as np
from scipy.interpolate import RBFInterpolator
import head
from shapes import smooth

# measured point -> how far it moves in a full smile: outwards, up, forwards (millimetres)
MOVES = {291: (7.6, 6.8, -5.4), 287: (7.4, 6.2, -4.6), 270: (4.6, 1.9, -1.8), 321: (5.0, 3.9, -2.4), 267: (1.5, -.8, -1.0), 314: (1.7, 1.7, -1.2), 0: (0, -1.3, -1.1), 13: (0, .1, -.7), 14: (0, .3, -.7), 17: (0, 1.7, -1.3),
         425: (2.6, 4.6, 2.6), 280: (1.6, 3.4, 2.9), 346: (.4, 1.7, 1.2), 327: (1.3, .9, -.2), 278: (.6, .5, 0), 200: (0, 0, 0), 199: (0, 0, 0), 175: (0, 0, 0), 152: (0, 0, 0), 2: (0, .2, 0), 1: (0, 0, 0), 374: (0, .5, .2),
         361: (0, 0, 0), 288: (.2, .2, 0), 397: (.3, .2, 0), 454: (0, 0, 0), 365: (0, 0, 0), 379: (0, 0, 0), 378: (0, 0, 0), 400: (0, 0, 0), 377: (0, 0, 0), 386: (0, 0, 0), 263: (0, 0, 0), 362: (0, 0, 0), 6: (0, 0, 0), 9: (0, 0, 0), 332: (0, 0, 0), 389: (0, 0, 0), 356: (0, 0, 0)}
OTHER = {291: 61, 287: 57, 270: 40, 321: 91, 267: 37, 314: 84, 425: 205, 280: 50, 346: 117, 327: 98, 278: 48, 374: 145, 361: 132, 288: 58, 397: 172, 454: 234, 365: 136, 379: 150, 378: 149, 400: 176, 377: 148, 386: 159, 263: 33, 362: 133, 332: 103, 389: 162, 356: 127}

def field(lm):
    at, by = [], []
    for i, m in MOVES.items():
        m = np.array(m) / 1000
        for j, s in ((i, 1),) + (((OTHER[i], -1),) if i in OTHER else ()):
            t, _ = head.polar(lm[j]); at.append([t * head.SCALE, lm[j, 1]]); by.append(m * [s, 1, 1])
    f = RBFInterpolator(np.array(at), np.array(by), kernel='thin_plate_spline', smoothing=1e-9)
    def move(P):
        t, _ = head.polar(P); q = np.stack([t * head.SCALE, P[..., 1]], -1); d = f(q.reshape(-1, 2)).reshape(P.shape)
        edge = smooth(np.abs(t), 1.12, .80) * smooth(P[..., 1], 1.573, 1.588) * smooth(P[..., 1], 1.688, 1.668) * smooth(P[..., 2], .02, .045); return d * edge[..., None]
    return move

def parts(g, lm, uv, index, shade):
    """The head without the moving part, and that part at 0, 1/3, 2/3 and 1 of the smile."""
    P, N = g['P'], np.nan_to_num(g['N']); D = field(lm)(P); moved = (np.linalg.norm(D, axis=-1) > 2e-5).reshape(-1); tri = index.reshape(-1, 3); inside = moved[tri].any(1); base = head.normals(P); out = [('skin', P, N, shade, tri[~inside])]
    corner = np.minimum.reduce([np.linalg.norm(P - (lm[i] + np.array([s * .004, .0, 0])), axis=-1) for i, s in ((291, 1), (61, -1))])
    for k in range(4):
        a = k / 3; Q = P + D * a; n = N + (head.normals(Q) - base); n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)
        out.append((f'smile{k}', Q, n, shade * (1 - .30 * a * np.exp(-(corner / .0055) ** 2)).reshape(-1), tri[inside]))
    return out
