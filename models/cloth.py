"""Folds and thinning, done by Blender (the bpy package)."""
import bpy
import numpy as np


def _clean():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    return bpy.context.scene


def _mesh(name, v, faces, scene):
    m = bpy.data.meshes.new(name)
    m.from_pydata([tuple(p) for p in v], [], [tuple(int(i) for i in q) for q in faces])
    m.update()
    o = bpy.data.objects.new(name, m)
    scene.collection.objects.link(o)
    return o


def up(v):   # studs, y up, to metres, z up
    return np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1) / 3


def down(v):
    return np.stack([v[:, 0], v[:, 2], -v[:, 1]], 1) * 3


def drape(v, quads, body_v, body_f, pins, uv, share, extra=0.045, loose=0.012, frames=30, stiff=0.35):
    """Lets a garment hang on a body. `pins` (0..1 a corner) hold it in place, and
    `extra` is how much more cloth there is than it needs, which is what folds.
    `uv` is a picture corner for each corner of each quad. Quads come back split in
    four: returns corners, quads, their picture corners and joint shares."""
    scene = _clean()
    cloth = _mesh("cloth", up(v), quads, scene)
    body = _mesh("body", up(body_v), body_f, scene)
    # Split every quad, remembering what the new corners are made of.
    old = cloth.data.attributes.new("pin", "FLOAT", "POINT")
    old.data.foreach_set("value", pins.astype(np.float32))
    for k in range(share.shape[1]):
        a = cloth.data.attributes.new("s%d" % k, "FLOAT", "POINT")
        a.data.foreach_set("value", share[:, k].astype(np.float32))
    layer = cloth.data.uv_layers.new(name="uv")
    layer.data.foreach_set("uv", uv.reshape(-1).astype(np.float32))
    bpy.context.view_layer.objects.active = cloth
    cloth.select_set(True)
    sub = cloth.modifiers.new("sub", "SUBSURF")
    sub.levels = 1
    bpy.ops.object.modifier_apply(modifier="sub")
    n = len(cloth.data.vertices)
    held = np.zeros(n, np.float32)
    cloth.data.attributes["pin"].data.foreach_get("value", held)
    at, no = np.zeros(n * 3, np.float32), np.zeros(n * 3, np.float32)
    cloth.data.vertices.foreach_get("co", at)
    cloth.data.vertices.foreach_get("normal", no)
    at = at.reshape(-1, 3) + no.reshape(-1, 3) * loose * (1 - held[:, None] * 0.7)
    cloth.data.vertices.foreach_set("co", at.reshape(-1))
    shares = np.zeros((n, share.shape[1]), np.float32)
    one = np.zeros(n, np.float32)
    for k in range(share.shape[1]):
        cloth.data.attributes["s%d" % k].data.foreach_get("value", one)
        shares[:, k] = one
    flat = np.zeros(len(cloth.data.loops) * 2, np.float32)
    cloth.data.uv_layers[0].data.foreach_get("uv", flat)
    group = cloth.vertex_groups.new(name="pin")
    for i, h in enumerate(held):
        if h > 0.02:
            group.add([i], float(h), "REPLACE")
    body.modifiers.new("hit", "COLLISION")
    body.collision.thickness_outer = 0.006
    body.collision.cloth_friction = 12
    c = cloth.modifiers.new("cloth", "CLOTH")
    s = c.settings
    s.quality, s.mass = 7, 0.25
    s.tension_stiffness = s.compression_stiffness = 18
    s.shear_stiffness, s.bending_stiffness = 6, stiff
    s.tension_damping = s.compression_damping = s.shear_damping = 12
    s.air_damping = 3
    s.vertex_group_mass, s.pin_stiffness = "pin", 1
    s.shrink_min = -extra
    c.collision_settings.distance_min = 0.006
    c.collision_settings.use_self_collision = False
    c.point_cache.frame_end = frames
    for frame in range(1, frames + 1):
        scene.frame_set(frame)
    done = cloth.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
    out = np.zeros(n * 3, np.float32)
    done.vertices.foreach_get("co", out)
    faces = np.array([list(p.vertices) for p in done.polygons])
    return down(out.reshape(-1, 3).astype(float)), faces, flat.reshape(-1, 4, 2).astype(float), shares / np.maximum(shares.sum(1, keepdims=True), 1e-9)


def thin(v, f, uv, goal):
    """Fewer triangles, keeping the picture where it was. v and uv are a corner each."""
    if len(f) <= goal:
        return v, f, uv
    scene = _clean()
    # Join corners that differ only on the picture, so seams do not open.
    _, first, same = np.unique(np.round(v, 5), axis=0, return_index=True, return_inverse=True)
    same = same.reshape(-1)
    g = same[f]
    good = (g[:, 0] != g[:, 1]) & (g[:, 1] != g[:, 2]) & (g[:, 0] != g[:, 2])
    f, g = f[good], g[good]
    o = _mesh("m", v[first], g, scene)
    layer = o.data.uv_layers.new(name="uv")
    layer.data.foreach_set("uv", uv[f].reshape(-1).astype(np.float32))
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    d = o.modifiers.new("d", "DECIMATE")
    d.ratio, d.use_collapse_triangulate = goal / len(f), True
    bpy.ops.object.modifier_apply(modifier="d")
    m = o.data
    count = len(m.polygons)
    faces = np.array([list(p.vertices) for p in m.polygons if len(p.vertices) == 3])
    co = np.zeros(len(m.vertices) * 3, np.float32)
    m.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3).astype(float)
    flat = np.zeros(len(m.loops) * 2, np.float32)
    m.uv_layers[0].data.foreach_get("uv", flat)
    flat = flat.reshape(-1, 2).astype(float)
    assert len(faces) == count
    keys = np.concatenate([faces.reshape(-1, 1).astype(float), np.round(flat, 5)], 1)
    unique, back = np.unique(keys, axis=0, return_inverse=True)
    return co[unique[:, 0].astype(int)], back.reshape(-1, 3), unique[:, 1:]
