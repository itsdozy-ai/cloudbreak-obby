"""Draws on the pictures that wrap round models."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter


def spread(piece, size):
    """For every pixel of the picture: where on the model it is, which way that
    faces, and whether it is on the model at all."""
    place, facing, on = np.zeros((size, size, 3)), np.zeros((size, size, 3)), np.zeros((size, size), bool)
    uv = piece.uv * size - 0.5
    for tri in piece.f:
        a, b, c = uv[tri]
        x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int)
        x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int)
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, size - 1), min(y1, size - 1)
        if x1 < x0 or y1 < y0:
            continue
        area = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(area) < 1e-9:
            continue
        ys, xs = np.mgrid[y0:y1 + 1, x0:x1 + 1]
        w1 = ((xs - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (ys - a[1])) / area
        w2 = ((b[0] - a[0]) * (ys - a[1]) - (xs - a[0]) * (b[1] - a[1])) / area
        w0 = 1 - w1 - w2
        inside = (w0 > -0.02) & (w1 > -0.02) & (w2 > -0.02)
        w = np.stack([w0, w1, w2], -1)[inside]
        place[ys[inside], xs[inside]] = w @ piece.v[tri]
        if piece.n is not None:
            facing[ys[inside], xs[inside]] = w @ piece.n[tri]
        on[ys[inside], xs[inside]] = True
    return place, facing, on


def bleed(rgb, on, steps=8):
    """Runs colors out past the edges of the model, so seams do not show."""
    rgb, on = rgb.copy(), on.copy()
    for _ in range(steps):
        total, count = np.zeros_like(rgb), np.zeros(on.shape)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            total += np.roll(rgb * on[..., None], (dy, dx), (0, 1))
            count += np.roll(on, (dy, dx), (0, 1))
        new = (~on) & (count > 0)
        rgb[new] = total[new] / count[new][:, None]
        on |= new
    return rgb


def shape(size, points, scale=1.0, soft=0):
    """A soft-edged mask from corner points."""
    m = Image.new("L", (size, size))
    ImageDraw.Draw(m).polygon([(x * scale, y * scale) for x, y in points], fill=255)
    if soft:
        m = m.filter(ImageFilter.GaussianBlur(soft))
    return np.asarray(m) / 255.0


def noise(shape_, cell, seed=0, octaves=3):
    """Smooth cloudy noise from 0 to 1."""
    rng = np.random.default_rng(seed)
    out, total, size = np.zeros(shape_), 0, 1.0
    for o in range(octaves):
        step = max(1, int(cell / 2 ** o))
        small = rng.random((shape_[0] // step + 3, shape_[1] // step + 3))
        big = Image.fromarray((small * 255).astype(np.uint8)).resize(((shape_[1] // step + 3) * step, (shape_[0] // step + 3) * step), Image.BICUBIC)
        out += np.asarray(big)[:shape_[0], :shape_[1]] / 255.0 * size
        total += size
        size *= 0.5
    return out / total


def picture(rgb):
    return Image.fromarray((np.clip(rgb, 0, 1) * 255 + 0.5).astype(np.uint8))
