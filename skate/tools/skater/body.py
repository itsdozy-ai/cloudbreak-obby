"""His body and clothes: baggy black tee with his handle on it, loose jeans, skate shoes, bare forearms and hands.
Everything is a solid shape turned into triangles, then tied to the bones in js/core/rig.js."""
import json
import os
import subprocess

import numpy as np

from shapes import A, box, capsule, ellipsoid, fix_winding, gradient, mesh, noise, smax, smin, smooth

RIG = json.loads(subprocess.check_output(['node', '--input-type=module', '-e', "import * as R from './js/core/rig.js';console.log(JSON.stringify({B:R.B,REST:R.REST}))"], cwd=os.path.join(os.path.dirname(os.path.abspath(__file__)), '../..')))
B, J = RIG['B'], {n: np.array(RIG['REST'][i]) for n, i in RIG['B'].items()}
unit = lambda v: v / np.linalg.norm(v)
ARM = unit(J['handL'] - J['armL'])

# ---- shapes, left side; the right is the mirror image
def left(f): return lambda p: f(np.abs(p) * [1, 0, 0] + p * [0, 1, 1])

def shirt_solid(p, grow=0.):
    y = p[..., 1]; q = np.abs(p) * [1, 0, 0] + p * [0, 1, 1]
    rx = np.interp(y, [.80, .95, 1.10, 1.25, 1.36, 1.43, 1.48, 1.55], [.214, .206, .190, .188, .186, .176, .158, .10]) + grow; rz = np.interp(y, [.80, .95, 1.10, 1.28, 1.38, 1.48, 1.55], [.156, .152, .138, .134, .123, .102, .085]) + grow; cz = np.interp(y, [.8, 1.1, 1.3, 1.5], [.004, .002, -.004, -.024])
    r = np.hypot(p[..., 0] / rx, (p[..., 2] - cz) / rz); e = 2.35; r2 = (np.abs(p[..., 0] / rx) ** e + np.abs((p[..., 2] - cz) / rz) ** e) ** (1 / e); body = (.5 * r + .5 * r2 - 1) * np.minimum(rx, rz) * .9
    body = smax(body, y - 1.530 + np.clip(np.abs(p[..., 0]) - .070, 0, 1) * .50, .025)
    s0 = J['armL'] + [-.035, -.046, 0]; s1 = J['armL'] + ARM * .235; sl = capsule(q, s0, s1 + ARM * .1, -.0 + .064 + grow, .094 + grow, ((0, 0, 1), 1.12)); sl = smax(sl, (q - s1) @ ARM, .006)
    return smin(body, sl, .055)
def folds(p):
    y = p[..., 1]; q = np.abs(p) * [1, 0, 0] + p * [0, 1, 1]; side = np.sign(p[..., 0])
    n = noise(p * [1, .45, 1], .075, 11) * .0065 + noise(p * [1, .7, 1], .034, 12) * .0030; loose = .45 + .55 * smooth(y, 1.36, 1.10)
    arm = smooth((q - J['armL']) @ ARM, -.02, .08); pull = np.sin(((q - J['armL']) @ unit(A(.25, 1, 0))) * 95 + side * 1.3 + p[..., 2] * 12) * .0032 * np.exp(-(((q - J['armL'] - [-.03, -.10, 0]) / .10) ** 2).sum(-1))
    hem = np.sin(y * 62 + np.sin(p[..., 0] * 13 + p[..., 2] * 9) * 1.8) * .0030 * smooth(y, 1.12, .95) * smooth(y, .80, .86); return n * (loose * (1 - arm) + arm * .8) + pull + hem
def shirt(p):
    d = shirt_solid(p) + folds(p); y = p[..., 1]; q = np.abs(p) * [1, 0, 0] + p * [0, 1, 1]
    d = smax(d, .835 - y + .008 * np.sin(p[..., 0] * 11 + 1), .008); hollow = np.maximum(shirt_solid(p, -.026) + folds(p), y - .872); d = smax(d, -hollow, .005)
    s1 = J['armL'] + ARM * .235; h2 = np.maximum(capsule(q, s1 - ARM * .020, s1 + ARM * .1, .050, .056, ((0, 0, 1), 1.10)), (s1 - ARM * .016 - q) @ ARM); d = smax(d, -h2, .005)
    neck = capsule(p, A(0, 1.530, -.024), A(0, 1.60, -.028), .0785, .084); d = smax(d, -neck, .008); tilt = p[..., 1] - (1.512 - .30 * (p[..., 2] + .03)); ring = np.hypot(np.hypot(p[..., 0], (p[..., 2] + .027) * .97) - .0815, tilt * .75) - .0078; return smin(d, ring, .006)

def legs(p, grow=0.):
    q = np.abs(p) * [1, 0, 0] + p * [0, 1, 1]; hip, knee, foot = A(.088, .90, -.004), A(.108, .505, .008), A(.112, .085, -.012); y = p[..., 1]
    a = capsule(q, hip, knee, (.094 + grow), .086 + grow); b = capsule(q, knee, foot, .086 + grow, .090 + grow); leg = smin(a, b, .03); mid = q[..., 0] - .006
    top = ellipsoid(p, A(0, .955, -.006), A(.172 + grow, .150 + grow, .122 + grow)); return smin(smax(leg, .003 - q[..., 0], .010), top, .045)
def jeans(p):
    y = p[..., 1]; q = np.abs(p) * [1, 0, 0] + p * [0, 1, 1]; s = np.sign(p[..., 0])
    stack = np.sin(y * 105 + np.sin(np.arctan2(q[..., 0] - .11, p[..., 2]) * 1.0 + s) * 1.7) * .0052 * smooth(y, .33, .12) + np.sin(y * 78 + p[..., 2] * 25 + s * .9) * .0034 * np.exp(-((y - .50) / .085) ** 2) * (.5 + smooth(-p[..., 2], -.03, .05)); lap = np.sin(y * 70 - q[..., 0] * 42 + s * .5) * .0034 * np.exp(-((y - .87) / .06) ** 2)
    d = legs(p) + stack + lap + noise(p * [1, .5, 1], .06, 21) * .0062 + noise(p * [1, .5, 1], .028, 22) * .0024; d = smax(d, .052 + .012 * smooth(p[..., 2], .02, .10) - y, .010); d = smax(d, y - 1.03, .01)
    return smax(d, -np.maximum(legs(p, -.026) + stack, y - .088), .005)

def forearm(p):
    e, w, s = J['foreL'], J['handL'], J['armL'] + ARM * .17 + [0, -.006, 0]; d = unit(w - e); up = capsule(p, s, e, .048, .040); lo = capsule(p, e, w, .0395, .0275, ((0, 0, 1), 1.12)); belly = ellipsoid(p, e + d * .070 + [.003, 0, .002], A(.0405, .080, .0405)); return smin(smin(up, lo, .02), belly, .03)
H = unit(J['fingersL'] - J['handL']); FWD = unit(A(0, 0, 1) - H * H[2]); PALM = unit(np.cross(H, FWD)); PALM = PALM * -np.sign(PALM[0])      # the way the palm faces: towards the leg
def hand(p, k=1.):
    w = J['handL']; d = smin(capsule(p, w - H * .02, w + H * .03, .0255, .026, (FWD, 1.18)), capsule(p, w + H * .035 + FWD * .002, w + H * .075, .0185, .0165, (FWD, 2.25)), .018); d = smin(d, capsule(p, w + H * .012 + FWD * .016 + PALM * .006, w + H * .050 + FWD * .034 + PALM * .010, .0165, .0125), .014)
    for i, (off, l, r) in enumerate(((.0300, .070, .0092), (.0100, .079, .0095), (-.0100, .073, .0090), (-.0285, .056, .0080))):
        a = w + H * (.086 - .004 * abs(i - 1)) + FWD * off; b = a + (H + FWD * off * 1.2) * l * .45 + PALM * l * .05; c = b + (H + FWD * off * .5) * l * .52 + PALM * l * .19; f = np.minimum(capsule(p, a, b, r, r * .95), capsule(p, b, c, r * .95, r * .82)); d = smin(d, f, .0065 if i < 9 else 0)
    a = w + H * .030 + FWD * .033 + PALM * .008; b = a + unit(H * .8 + FWD * .62 + PALM * .15) * .036; c = b + unit(H * .95 + FWD * .25 + PALM * .18) * .030; return smin(d, np.minimum(capsule(p, a, b, .0118, .0105), capsule(p, b, c, .0105, .0090)), .009)
def arm(p): return smin(forearm(p), hand(p), .012)

def shoe_parts(p):
    q = p - [.118, 0, -.020]; x, y, z = q[..., 0], q[..., 1], q[..., 2]; bend = .010 * smooth(z, .03, .16); x = x - bend + .004
    hw = np.interp(z, [-.085, -.06, 0, .06, .12, .165, .195], [.024, .035, .0365, .042, .0475, .042, .020]); e = np.maximum(np.abs(z - .055) - .140, 0); out = np.maximum(np.abs(x) - hw, np.abs(z - .055) - .140); rnd = np.where(z > .14, np.hypot(np.maximum(np.abs(x) , 0), (z - .140) * .85) - .0475, np.where(z < -.045, np.hypot(x, (z + .045)) - .0385, np.abs(x) - hw))
    sole = smax(rnd, np.abs(y - .0145) - .0145, .006); h = np.interp(z, [-.085, -.03, .02, .06, .10, .15, .195], [.088, .088, .092, .080, .062, .050, .036]); up = smax(rnd + .003 + np.clip(y - .02, 0, 1) * np.interp(z, [-.08, 0, .06, .12, .19], [.10, .12, .34, .50, .55]), y - h, .022); up = smax(up, .012 - y, .003)
    cuff = np.hypot(np.hypot(x * 1.12, z + .022) - .044, y - .094) - .0105; tongue = capsule(q, A(.004, .070, .066), A(.002, .118, .026), .013, .011, ((1, 0, 0), 2.0)); up = smin(smin(up, cuff, .012), tongue, .008); laces = 9.
    for i in range(5): zz = .092 - i * .0165; yy = np.interp(zz, [.02, .04, .06, .10], [.104, .098, .086, .0665]); laces = np.minimum(laces, capsule(q, A(-.021 + .004, yy - .004, zz), A(.021 + .004, yy - .004, zz), .0032))
    return sole, up, laces
def shoe(p): a, b, c = shoe_parts(p); return np.minimum(np.minimum(a, b), c)

# ---- which bones move each corner
def fold(p, a, b, c, wide):
    """0 on the a-b side of joint b, 1 on the c side, turning over `wide` metres."""
    return smooth((p - J[b]) @ unit(unit(J[b] - J[a]) + unit(J[c] - J[b])), -wide, wide)
def weights(kind, p):
    W = np.zeros((len(p), len(B))); s = np.sign(p[:, 0]); q = np.abs(p) * [1, 0, 0] + p * [0, 1, 1]; y = p[:, 1]; L = np.zeros((len(p), len(B)))
    def spread(w):                                            # left-hand names to whichever side the corner is on
        out = np.zeros((len(p), len(B)))
        for n, v in w.items():
            if n[-1] == 'L': out[:, B[n]] += np.where(s >= 0, v, 0); out[:, B[n[:-1] + 'R']] += np.where(s < 0, v, 0)
            else: out[:, B[n]] += v
        return out
    if kind == 'shirt':
        out = smooth((q - J['armL']) @ unit(A(1, -.25, 0)), -.075, .055) * smooth(y, 1.17, 1.30); cl = smooth(q[:, 0], .03, .13) * smooth(y, 1.33, 1.45) * .75; f = fold(q, 'armL', 'foreL', 'handL', .05); t = 1 - out
        sp, ch = smooth(y, .98, 1.12), smooth(y, 1.13, 1.30); th = smooth(y, .98, .83) * .45; side = smooth(p[:, 0], -.09, .09)
        W = spread({'armL': out * (1 - f), 'foreL': out * f, 'clavL': t * cl, 'chest': t * (1 - cl) * ch, 'spine': t * (1 - cl) * (1 - ch) * sp, 'hips': t * (1 - cl) * (1 - ch) * (1 - sp) * (1 - th)}); low = t * (1 - cl) * (1 - ch) * (1 - sp) * th; W[:, B['thighL']] += low * side; W[:, B['thighR']] += low * (1 - side)
    elif kind == 'jeans':
        th = smooth(y, 1.00, .845); th = th * np.where(q[:, 0] < .05, .55 + .45 * smooth(y, .84, .74), 1); k = smooth(y, .575, .435); side = smooth(p[:, 0], -.03, .03); a = smooth(y, .10, .03) * .3
        for n, v in (('L', side), ('R', 1 - side)): W[:, B['thigh' + n]] = th * v * (1 - k); W[:, B['shin' + n]] = th * v * k * (1 - a); W[:, B['foot' + n]] = th * v * k * a
        W[:, B['hips']] = 1 - th
    elif kind == 'arm':
        f, h = fold(q, 'armL', 'foreL', 'handL', .035), fold(q, 'foreL', 'handL', 'fingersL', .022); k = smooth((q - J['handL']) @ H, .074, .094); th = smooth((q - J['handL'] - H * .030 - FWD * .030) @ unit(H * .55 + FWD * .83), -.010, .012) * smooth((q - J['handL']) @ FWD, .018 , .034) * smooth((q - J['handL']) @ H, .105, .080 ); th = np.maximum(th, smooth((q - J['handL'] - H * .055) @ FWD, .046, .056) * smooth((q - J['handL']) @ H, .115, .100))
        W = spread({'armL': 1 - f, 'foreL': f * (1 - h), 'handL': f * h * (1 - k) * (1 - th), 'fingersL': f * h * k * (1 - th), 'thumbL': f * h * th})
    elif kind == 'shoe': t = smooth(p[:, 2], .085, .135); W = spread({'footL': 1 - t, 'toeL': t})
    elif kind == 'head':
        n = smooth(y + .45 * p[:, 2], 1.515, 1.594); c = smooth(y, 1.47, 1.52); W = spread({'head': n, 'neck': (1 - n) * c, 'chest': (1 - n) * (1 - c)})
    return W / W.sum(1, keepdims=True)

def shade(f, p, n, far=.10):
    """How open to the sky and the surroundings a spot is: 1 open, 0 shut in."""
    out = np.zeros(len(p)); total = 0
    for i, r in enumerate((.012, .03, .06, far)): w = .6 ** i; out += w * np.clip(f(p + n * r) / r, 0, 1); total += w
    return .35 + .65 * out / total

def make():
    out = {}; whole = lambda p: np.minimum.reduce([shirt_solid(p), legs(p), left(arm)(p)])
    P, N, F = mesh(shirt, [-.44, .815, -.18], [.44, 1.57, .18], .0155); out['shirt'] = dict(pos=P, nor=N, index=F)
    P, N, F = mesh(jeans, [-.24, .035, -.17], [.24, 1.045, .17], .0155); out['jeans'] = dict(pos=P, nor=N, index=F)
    P, N, F = mesh(arm, [.24, .83, -.10], [.70, 1.41, .12], .0070); keep = (P - J['armL']) @ ARM > .185; F = F[keep[F].all(1)]; use, F = np.unique(F, return_inverse=True); P, N, F = P[use], N[use], F.reshape(-1, 3)
    out['arm'] = dict(pos=np.r_[P, P * [-1, 1, 1]], nor=np.r_[N, N * [-1, 1, 1]], index=np.r_[F, F[:, ::-1] + len(P)])
    P, N, F = mesh(shoe, [.045, -.006, -.125], [.195, .145, .195], .0080); a, b, c = shoe_parts(P); q = P - [.118, 0, -.02]; col = np.where((a < b)[:, None] & (P[:, 1] < .032)[:, None], [.90, .88, .82], [.085, .085, .092]); col = np.where((P[:, 1] < .006)[:, None], [.60, .40, .22], col); col = np.where((c < np.minimum(a, b))[:, None], [.93, .92, .88], col)
    stripe = (np.abs(q[:, 2] + .012 - (q[:, 1] - .03) * .8) < .0085) & (q[:, 1] > .030) & (q[:, 1] < .078) & (np.abs(q[:, 0]) > .012); col = np.where(stripe[:, None], [.45, .85, .68], col)
    out['shoe'] = dict(pos=np.r_[P, P * [-1, 1, 1]], nor=np.r_[N, N * [-1, 1, 1]], index=np.r_[F, F[:, ::-1] + len(P)], color=np.r_[col, col])
    for k, m in out.items(): m['index'] = fix_winding(m['pos'], m['nor'], m['index']); m['w'] = weights(k, m['pos']); own = dict(shirt=shirt, jeans=jeans, arm=left(arm), shoe=left(shoe))[k]; m['shade'] = np.minimum(shade(own, m['pos'], m['nor']), shade(whole, m['pos'] + m['nor'] * .012, m['nor']) if k in ('arm',) else 1)
    y = out['jeans']['pos'][:, 1]; out['jeans']['shade'] *= .55 + .45 * smooth(y, .90, .74)
    return out

if __name__ == '__main__':
    import sys, save, time
    t = time.time(); m = make(); print({k: (len(v['pos']), len(v['index'])) for k, v in m.items()}, round(time.time() - t, 1))
    save.parts(sys.argv[1], 'b', [dict(pos=m['shirt']['pos'], nor=m['shirt']['nor'], index=m['shirt']['index'], color=[.13, .13, .14], shine=.3), dict(pos=m['jeans']['pos'], nor=m['jeans']['nor'], index=m['jeans']['index'], color=[.42, .52, .66], shine=.3), dict(pos=m['arm']['pos'], nor=m['arm']['nor'], index=m['arm']['index'], color=[.70, .49, .40]), dict(pos=m['shoe']['pos'], nor=m['shoe']['nor'], index=m['shoe']['index'], color=[.8, .8, .8])])
