"""What he wears on his head and neck: over-ear headphones, nose stud, gold hoops, chain and cross."""
import numpy as np

from shapes import A, box, capsule, ellipsoid, fix_winding, mesh, smin, smooth, tube

EAR = A(.0800, 1.655, -.006)
def cup(p):
    """One ear cup, on his left. Built round the x axis."""
    q = (p - (EAR + [.012, 0, 0])) @ np.array([[np.cos(.10), 0, np.sin(.10)], [0, 1, 0], [-np.sin(.10), 0, np.cos(.10)]]); r = np.hypot(q[..., 1] / 1.18, q[..., 2]); x = q[..., 0]
    ring = np.hypot(np.maximum(np.abs(r - .0265) - .006, 0), np.maximum(np.abs(x - .0005) - .004, 0)) - .0075                             # cushion
    shell = np.hypot(np.maximum(r - .0265, 0), np.maximum(np.abs(x - .0165) - .004, 0)) - .0075; face = np.hypot(np.maximum(r - .015, 0), np.maximum(np.abs(x - .026) - .002, 0)) - .003
    return ring, shell, face

def make(top):
    """top(z) gives the height of the hair under the band."""
    out = []
    def add(P, N, F, col, name, bone='head'): out.append(dict(pos=P, nor=N, index=fix_winding(P, N, F), color=np.broadcast_to(col, (len(P), 3)).copy(), name=name, bone=bone))
    for s in (1, -1):
        f = lambda p: np.minimum.reduce(cup(p)); P, N, F = mesh(f, EAR + [-.018, -.052, -.048], EAR + [.050, .052, .048], .0038); a, b, c = cup(P); k = np.argmin([a, b, c], 0)
        col = np.array([[.055, .055, .06], [.88, .87, .84], [.40, .83, .66]])[k]; add(P * [s, 1, 1], N * [s, 1, 1], F, col, 'phones')
        yoke = np.array([EAR + [.030, .000, .036], EAR + [.031, .030, .029], EAR + [.030, .052, .010], EAR + [.029, .056, 0], EAR + [.030, .052, -.010], EAR + [.031, .030, -.029], EAR + [.030, .000, -.036]])
        t = np.linspace(0, 6, 31); from scipy.interpolate import CubicSpline; add(*[v * [s, 1, 1] if i < 2 else v for i, v in enumerate(tube(CubicSpline(np.arange(7), yoke)(t), .0028, 8))], (.72, .73, .74), 'metal')
        ROT = np.array([[np.cos(.10), 0, np.sin(.10)], [0, 1, 0], [-np.sin(.10), 0, np.cos(.10)]]); q = np.linspace(0, 2 * np.pi, 41)[:-1]; at = EAR + [.012, 0, 0]
        for r_, x_, th, col, name in ((.0185, .0287, .0009, (.75, .76, .78), 'metal'), (.0120, .0293, .0006, (.16, .30, .25), 'phones')):      # a metal ring round the plate and a groove in it
            ring = (np.stack([0 * q + x_, np.cos(q) * r_ * 1.18, np.sin(q) * r_], -1)) @ ROT.T + at; P, N, F = tube(ring, th, 6, True, (1, 0, 0)); add(P * [s, 1, 1], N * [s, 1, 1], F, col, name)
        for z_ in (-.007, 0, .007): c_ = np.array([.0165, -.0400 + abs(z_) * .12, z_]) @ ROT.T + at; P, N, F = mesh(lambda p: ellipsoid(p, c_, A(.0030, .0016, .0024)), c_ - .006, c_ + .006, .0012); add(P * [s, 1, 1], N * [s, 1, 1], F, (.45, .46, .48), 'phones')      # buttons
    # The band: a flat strap over the hair, padded underneath.
    a = np.linspace(-1, 1, 49) * np.radians(100); w, base = .1105, 1.722; crown = top + .010
    path = np.stack([np.sin(a) * w, np.where(np.cos(a) > 0, base + np.cos(a) * (crown - base), base + np.cos(a) * .05), np.full(49, -.006)], -1); T = np.gradient(path, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; O = np.stack([-T[:, 1], T[:, 0], 0 * a], -1); O *= np.sign(O[:, 1:2] * 1.0 + O[:, :1] * np.sign(path[:, :1]) + 1e-9)
    prof = []; 
    for q in np.linspace(0, 2 * np.pi, 25): prof.append((np.sign(np.cos(q)) * abs(np.cos(q)) ** .6, np.sign(np.sin(q)) * abs(np.sin(q)) ** .8))
    prof = np.array(prof); wide = .0165 - .006 * smooth(np.abs(np.degrees(a)), 45, 85); P = path[:, None] + prof[None, :, :1] * wide[:, None, None] * A(0, 0, 1) + O[:, None] * prof[None, :, 1:] * .0052
    N = np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1)); N /= np.linalg.norm(N, axis=-1, keepdims=True); mid = P.mean(1, keepdims=True); N *= np.sign((N * (P - mid)).sum(-1, keepdims=True)); i = np.arange(48 * 25).reshape(48, 25)[:, :-1].ravel(); F = np.concatenate([np.stack([i, i + 1, i + 25], 1), np.stack([i + 1, i + 26, i + 25], 1)])
    col = np.where((prof[None, :, 1:] < -.2), np.array([.055, .055, .06]), np.array([.88, .87, .84])); add(P.reshape(-1, 3), N.reshape(-1, 3), F, np.broadcast_to(col, P.shape).reshape(-1, 3), 'phones')
    # Lobes and hoops, just showing under the cups.
    for s in (1, -1):
        c = EAR + [-.001, -.046, .010]; f = lambda p: ellipsoid(p, c + [0, .004, 0], A(.006, .013, .010)); P, N, F = mesh(f, c - .024, c + .024, .004); add(P * [s, 1, 1], N * [s, 1, 1], F, (.62, .41, .31), 'lobe')
        for off in (0, .0035):
            t = np.linspace(0, 2 * np.pi, 21)[:-1]; ring = np.stack([0 * t + .0045 + off, np.cos(t) * .0066 - .0165, np.sin(t) * .0062], -1) + c + [0, .004, 0]; P, N, F = tube(ring, .00125, 7, True, (1, 0, 0)); add(P * [s, 1, 1], N * [s, 1, 1], F, (.93, .70, .30), 'gold')
    return out

def stud(at, out_dir):
    f = lambda p: np.linalg.norm(p - at, axis=-1) - .0013; P, N, F = mesh(f, at - .003, at + .003, .0008); return dict(pos=P, nor=N, index=F, color=np.tile([.95, .96, 1.], (len(P), 1)), name='metal', bone='head')

def chain(under, behind):
    """A twisted silver chain with a small cross, lying on the shirt. under(x, y) gives how far forward the chest is."""
    t = np.linspace(-1, 1, 150); ang = t * np.pi * .98; x = np.sin(ang) * .092 * (1 + .14 * np.cos(ang)); y = 1.533 - .098 * smooth(np.cos(ang), -.7, 1) - .040 * np.clip(np.cos(ang), 0, 1) ** 3; back = -np.cos(ang)
    turn = smooth(back, -.12, .12); z = (under(x, y) + .0035) * (1 - turn) + (behind(x, y) - .0035) * turn
    p = np.stack([x, y, z], -1); P, N, F = tube(p, .0017 + .0005 * np.sin(np.arange(150) * 2.4), 6); out = [dict(pos=P, nor=N, index=fix_winding(P, N, F), color=np.tile([.80, .81, .83], (len(P), 1)), name='metal', bone='chest')]
    m = p[75]; c = A(0, m[1] - .022, 0); c[2] = under(np.array([0.]), np.array([c[1]]))[0] + .004
    f = lambda q: np.minimum.reduce([box(q, c, (.0024, .016, .0014), .001), box(q, c + [0, .005, 0], (.0095, .0024, .0014), .001), capsule(q, c + [0, .016, 0], A(*m) + [0, -.001, 0], .0012)]); P, N, F = mesh(f, c - [.014, .02, .008], c + [.014, .026, .008], .0014)
    out.append(dict(pos=P, nor=N, index=F, color=np.tile([.86, .87, .89], (len(P), 1)), name='metal', bone='chest')); return out
