"""Writes parts of the model as raw numbers, for view.mjs."""
import json
import os
import numpy as np

def grid_index(nv, nu):
    i = np.arange((nv - 1) * nu).reshape(nv - 1, nu)[:, :-1]; a, b, c, d = i, i + 1, i + nu, i + nu + 1
    return np.stack([a, c, b, b, c, d], -1).reshape(-1)

def parts(folder, name, items):
    out = []
    for k, p in enumerate(items):
        q = {x: p[x] for x in ('texture', 'color', 'cut', 'shine') if x in p}
        for key, kind in (('pos', '<f4'), ('nor', '<f4'), ('uv', '<f4'), ('index', '<u4')):
            if key in p: q[key] = f'{name}{k}.{key}'; np.asarray(p[key]).astype(kind).tofile(os.path.join(folder, q[key]))
        out.append(q)
    json.dump(out, open(os.path.join(folder, name + '.json'), 'w'))
