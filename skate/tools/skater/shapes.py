"""Solid shapes as distances, and turning them into triangles."""
import numpy as np

A = lambda *v: np.array(v, float)
def smooth(x, a, b): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def smin(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)
def smax(a, b, k): return -smin(-a, -b, k)
def capsule(p, a, b, ra, rb=None, wide=None):
    """A round bar. wide: (direction, factor) makes it broader that way."""
    rb = ra if rb is None else rb; a, b = np.asarray(a, float), np.asarray(b, float); d = b - a; q = p - a
    h = np.clip((q @ d) / (d @ d), 0, 1); r = q - h[..., None] * d
    if wide is not None: w = np.asarray(wide[0], float); w = w / np.linalg.norm(w); s = r @ w; r = r + (s / wide[1] - s)[..., None] * w
    return np.linalg.norm(r, axis=-1) - (ra + (rb - ra) * h)
def ellipsoid(p, c, r): q = (p - c) / r; k = np.linalg.norm(q, axis=-1); return k * (k - 1) / np.maximum(np.linalg.norm(q / r, axis=-1), 1e-9)
def box(p, c, half, r): q = np.abs(p - c) - (np.asarray(half) - r); return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r

def noise(p, scale, seed=0):
    """Smooth random lumps, -1 to 1."""
    r = np.random.default_rng(seed); T = r.uniform(-1, 1, (32, 32, 32)); q = np.asarray(p) / scale + 100; i = np.floor(q).astype(int); f = q - i; f = f * f * (3 - 2 * f); out = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                out = out + T[(i[..., 0] + a) % 32, (i[..., 1] + b) % 32, (i[..., 2] + c) % 32] * np.where(a, f[..., 0], 1 - f[..., 0]) * np.where(b, f[..., 1], 1 - f[..., 1]) * np.where(c, f[..., 2], 1 - f[..., 2])
    return out

def gradient(f, p, e=.0015):
    g = np.stack([f(p + e * k) - f(p - e * k) for k in np.eye(3)], -1); return g / np.maximum(np.linalg.norm(g, axis=-1, keepdims=True), 1e-9)

def mesh(f, lo, hi, cell):
    """Surface nets: one corner in every cell the surface passes through, one quad for every grid edge it cuts."""
    lo, hi = np.asarray(lo, float), np.asarray(hi, float); n = np.ceil((hi - lo) / cell).astype(int) + 1
    ax = [lo[k] + np.arange(n[k]) * cell for k in range(3)]; G = np.stack(np.meshgrid(*ax, indexing='ij'), -1); V = f(G.reshape(-1, 3)).reshape(n); I = V < 0
    total = np.zeros(tuple(n - 1) + (3,)); count = np.zeros(tuple(n - 1)); C = [(a, b, c) for a in (0, 1) for b in (0, 1) for c in (0, 1)]
    cut = lambda o: tuple(slice(o[k], n[k] - 1 + o[k]) for k in range(3))
    for a in C:
        for k in range(3):
            if a[k]: continue
            b = tuple(a[j] + (j == k) for j in range(3)); va, vb = V[cut(a)], V[cut(b)]; x = (va < 0) != (vb < 0); t = np.where(x, va / np.where(x, va - vb, 1), 0)
            pt = np.broadcast_to(np.array(a, float), total.shape).copy(); pt[..., k] = t; total += pt * x[..., None]; count += x
    on = count > 0; idx = np.full(on.shape, -1); idx[on] = np.arange(on.sum()); cell_at = np.argwhere(on); P = lo + (cell_at + total[on] / count[on][:, None]) * cell; F = []
    for k in range(3):
        o = [(1, 2), (2, 0), (0, 1)][k]; sl = [slice(1, n[j] - 1) for j in range(3)]; sl[k] = slice(0, n[k] - 1); s2 = list(sl); s2[k] = slice(1, n[k]); a, b = I[tuple(sl)], I[tuple(s2)]
        e = np.argwhere(a != b) + [0 if j == k else 1 for j in range(3)]; flip = a[a != b]
        def at(da, db): q = e.copy(); q[:, o[0]] -= da; q[:, o[1]] -= db; return idx[q[:, 0], q[:, 1], q[:, 2]]
        q = np.stack([at(1, 1), at(0, 1), at(0, 0), at(1, 0)], 1); q = np.where(flip[:, None], q, q[:, ::-1]); F.append(np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]))
    F = np.concatenate(F); 
    for _ in range(2):                                       # settle the corners exactly on the surface
        g = gradient(f, P); P = P - g * np.clip(f(P), -cell * .5, cell * .5)[:, None]
    return P, gradient(f, P), F

def tube(path, r, sides=10, closed=False, up=(0, 1, 0)):
    """A pipe along points. r: a number or one for each point."""
    p = np.asarray(path, float); n = len(p); r = np.broadcast_to(r, n); t = np.roll(p, -1, 0) - np.roll(p, 1, 0) if closed else np.gradient(p, axis=0); t = t / np.linalg.norm(t, axis=1)[:, None]
    s = np.cross(t[0], up); s = s / max(np.linalg.norm(s), 1e-9); S = []
    for i in range(n): s = s - t[i] * (s @ t[i]); s = s / np.linalg.norm(s); S.append(s)
    S = np.array(S); U = np.cross(t, S); a = np.linspace(0, 2 * np.pi, sides + 1); N = S[:, None] * np.cos(a)[None, :, None] + U[:, None] * np.sin(a)[None, :, None]; P = p[:, None] + N * r[:, None, None]
    if closed: P = np.concatenate([P, P[:1]]); N = np.concatenate([N, N[:1]]); n += 1
    i = np.arange((n - 1) * (sides + 1)).reshape(n - 1, sides + 1)[:, :-1].ravel(); w = sides + 1
    return P.reshape(-1, 3), N.reshape(-1, 3), np.concatenate([np.stack([i, i + 1, i + w], 1), np.stack([i + 1, i + w + 1, i + w], 1)])

def fix_winding(P, N, F):
    n = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]); bad = (n * N[F].sum(1)).sum(1) < 0; F = F.copy(); F[bad] = F[bad][:, ::-1]; return F
