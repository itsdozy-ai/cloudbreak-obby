"""Shared by everything in this folder: pieces of models, and packs of them.

A piece is one mesh with at most one picture on it, in Roblox axes and studs
(y up, -z forward, 3 studs to the metre). A pack is a .glb file of many pieces,
uploaded once, with a .json beside it that says where every piece belongs.
"""
import io
import json
import struct
from dataclasses import dataclass, field

import numpy as np


LIMIT = 20000 # triangles in one mesh: Roblox takes no more


@dataclass
class Piece:
    group: str            # the model it belongs to
    name: str
    v: np.ndarray         # corners, n x 3
    f: np.ndarray         # triangles, m x 3
    uv: np.ndarray = None # n x 2, y down
    n: np.ndarray = None  # normals
    image: object = None  # a PIL picture; pieces that share one share the upload
    more: dict = field(default_factory=dict) # Color, Material, Joint ... for the game


def normals(v, f, crease=None):
    """Smooth normals. With `crease` (degrees), corners sharper than it stay sharp;
    then the mesh is split, and new v, f and a map to the old corners come back."""
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
    face = np.cross(b - a, c - a)
    if crease is None:
        # Corners in the same place share a normal, even across picture seams.
        _, same = np.unique(np.round(v, 5), axis=0, return_inverse=True)
        same = same.reshape(-1)
        total = np.zeros((same.max() + 1, 3))
        for k in range(3):
            np.add.at(total, same[f[:, k]], face)
        n = total[same]
        return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    unit = face / np.maximum(np.linalg.norm(face, axis=1, keepdims=True), 1e-12)
    _, same = np.unique(np.round(v, 5), axis=0, return_inverse=True)
    same = same.reshape(-1)
    around = [[] for _ in range(same.max() + 1)]
    for i, tri in enumerate(f):
        for k in tri:
            around[same[k]].append(i)
    limit = np.cos(np.radians(crease))
    out_n = np.zeros((len(f), 3, 3))
    for i, tri in enumerate(f):
        for j, k in enumerate(tri):
            near = np.array(around[same[k]])
            near = near[unit[near] @ unit[i] > limit]
            out_n[i, j] = face[near].sum(0) if len(near) else face[i]
    out_n /= np.maximum(np.linalg.norm(out_n, axis=2, keepdims=True), 1e-12)
    keys = np.concatenate([f.reshape(-1, 1).astype(float), np.round(out_n.reshape(-1, 3), 3)], axis=1)
    _, first, back = np.unique(keys, axis=0, return_index=True, return_inverse=True)
    old = f.reshape(-1)[first]
    return v[old], back.reshape(-1, 3), out_n.reshape(-1, 3)[first], old


def join(pieces, name=None):
    """Many pieces with the same picture, as one."""
    first = pieces[0]
    at, v, f, uv, n = 0, [], [], [], []
    for p in pieces:
        v.append(p.v); f.append(p.f + at); at += len(p.v)
        uv.append(p.uv if p.uv is not None else np.zeros((len(p.v), 2)))
        n.append(p.n if p.n is not None else normals(p.v, p.f))
    return Piece(first.group, name or first.name, np.concatenate(v), np.concatenate(f), np.concatenate(uv), np.concatenate(n), first.image, dict(first.more))


def split(p, point, normal):
    """Cuts a piece along a plane. Gives the part on the normal's side, then the rest."""
    away = (p.v - point) @ normal
    v, uv, n = list(p.v), list(p.uv), list(p.n)
    sides, seen = ([], []), {}

    def cross(a, b):
        key = (min(a, b), max(a, b))
        if key not in seen:
            t = away[a] / (away[a] - away[b])
            seen[key] = len(v)
            for one in (v, uv, n):
                one.append(one[a] + (one[b] - one[a]) * t)
        return seen[key]

    for tri in p.f:
        for side, way in enumerate((1, -1)):
            inside = [away[k] * way >= 0 for k in tri]
            if way < 0 and all(away[k] == 0 for k in tri):
                continue
            ring = []
            for j in range(3):
                a, b = tri[j], tri[(j + 1) % 3]
                if inside[j]:
                    ring.append(a)
                if inside[j] != inside[(j + 1) % 3]:
                    ring.append(cross(a, b))
            for j in range(1, len(ring) - 1):
                sides[side].append((ring[0], ring[j], ring[j + 1]))
    v, uv, n = np.array(v), np.array(uv), np.array(n)
    return tuple(tidy(Piece(p.group, p.name, v, np.array(s, int).reshape(-1, 3), uv, n, p.image, dict(p.more))) if s else Piece(p.group, p.name, v[:0], np.zeros((0, 3), int), uv[:0], n[:0], p.image, dict(p.more)) for s in sides)


def tidy(p):
    """Drops corners nothing uses and triangles with no area."""
    a, b, c = p.v[p.f[:, 0]], p.v[p.f[:, 1]], p.v[p.f[:, 2]]
    f = p.f[np.linalg.norm(np.cross(b - a, c - a), axis=1) > 1e-10]
    used, back = np.unique(f, return_inverse=True)
    return Piece(p.group, p.name, p.v[used], back.reshape(-1, 3), None if p.uv is None else p.uv[used], None if p.n is None else p.n[used], p.image, p.more)


def save(pieces, path, apart=None):
    """Writes path.glb and path.json. Groups stand apart from each other in the
    file, so the game can work out how the upload was turned and scaled."""
    groups = list(dict.fromkeys(p.group for p in pieces))
    if apart is None:
        apart = max(np.ptp(p.v, axis=0).max() for p in pieces) + 2
    side = int(np.ceil(np.sqrt(len(groups))))
    blob, views, access, meshes, nodes, mats, images, textures = bytearray(), [], [], [], [], [], [], []
    seen, info = {}, []

    def view(data, target=None):
        while len(blob) % 4:
            blob.append(0)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data), **({"target": target} if target else {})})
        blob.extend(data)
        return len(views) - 1

    def put(array, kind, code, target, bounds=False):
        entry = {"bufferView": view(array.tobytes(), target), "componentType": code, "count": len(array), "type": kind}
        if bounds:
            entry["min"], entry["max"] = array.min(0).tolist(), array.max(0).tolist()
        access.append(entry)
        return len(access) - 1

    for p in pieces:
        p = tidy(p)
        assert len(p.f) < LIMIT, (p.group, p.name, len(p.f))
        g = groups.index(p.group)
        shift = np.array([(g % side) * apart, 0, (g // side) * apart * 1.3 + (g % side) * 1.7])
        v = (p.v + shift).astype(np.float32)
        n = (p.n if p.n is not None else normals(p.v, p.f)).astype(np.float32)
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        parts = {"POSITION": put(v, "VEC3", 5126, 34962, True), "NORMAL": put(n, "VEC3", 5126, 34962)}
        if p.uv is not None:
            parts["TEXCOORD_0"] = put(p.uv.astype(np.float32), "VEC2", 5126, 34962)
        index = put(p.f.astype(np.uint32).reshape(-1), "SCALAR", 5125, 34963)
        key = id(p.image) if p.image is not None else None
        if key not in seen:
            mat = {"name": "M%d" % len(mats), "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 0.8}}
            if p.image is not None:
                data = io.BytesIO()
                p.image.convert("RGB").save(data, "JPEG", quality=90)
                images.append({"bufferView": view(data.getvalue()), "mimeType": "image/jpeg", "name": "T%d" % len(images)})
                textures.append({"source": len(images) - 1})
                mat["pbrMetallicRoughness"]["baseColorTexture"] = {"index": len(textures) - 1}
            mats.append(mat)
            seen[key] = len(mats) - 1
        label = p.group + "_" + p.name
        meshes.append({"name": label, "primitives": [{"attributes": parts, "indices": index, "material": seen[key]}]})
        nodes.append({"name": label, "mesh": len(meshes) - 1})
        lo, hi = p.v.min(0), p.v.max(0)
        info.append({"Id": label, "Group": p.group, "Name": p.name, "Middle": [round(float(x), 4) for x in (lo + hi) / 2],
                     "Size": [round(float(x), 4) for x in np.maximum(hi - lo, 0.001)], "Shift": [round(float(x), 4) for x in shift], "Triangles": len(p.f), "Picture": p.image is not None, **p.more})
    doc = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes, "materials": mats,
           "accessors": access, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    if images:
        doc.update(images=images, textures=textures)
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    while len(blob) % 4:
        blob.append(0)
    with open(path + ".glb", "wb") as out:
        out.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)))
        out.write(struct.pack("<I4s", len(text), b"JSON") + text)
        out.write(struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))
    with open(path + ".json", "w") as out:
        json.dump(info, out, indent=0)
    print("%s: %d pieces, %d triangles, %d pictures, %.1f MB" % (path, len(info), sum(i["Triangles"] for i in info), len(images), (28 + len(text) + len(blob)) / 1e6))
    return info
