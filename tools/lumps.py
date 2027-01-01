"""Shapes of stone out of round lumps that melt into each other, for lion.py and stone_head.py. Needs numpy, scikit-image, fast-simplification."""
import numpy as np
from pathlib import Path
from skimage.measure import marching_cubes
from scipy.ndimage import gaussian_filter
import fast_simplification

P = None      # the points of the block that is carved
LOW = None
STEP = 0.0


def block_of(low, high, step):
    """Begins with a new block; everything below measures how far its points are from a surface."""
    global P, LOW, STEP
    LOW, STEP = np.array(low), step
    P = np.stack(np.meshgrid(*[np.arange(a, b, step) for a, b in zip(low, high)], indexing="ij"), -1).astype(np.float32)
    return P


def within(low, high, make, beyond=1.0):
    """Works on a part of the block only; everything else is far away from it."""
    global P
    whole = P
    part = tuple(slice(max(int((a - l) / STEP), 0), max(int((b - l) / STEP) + 2, 1)) for a, b, l in zip(low, high, LOW))
    out = np.full(whole.shape[:3], beyond, np.float32)
    P = whole[part]
    out[part] = make()
    P = whole
    return out


def lump(at, size, turn=0.0):
    """An ellipsoid, turned about the x axis."""
    q = P - np.array(at, np.float32)
    c, s = np.cos(turn), np.sin(turn)
    q = np.stack([q[..., 0], c * q[..., 1] + s * q[..., 2], -s * q[..., 1] + c * q[..., 2]], -1)
    k = np.linalg.norm(q / np.array(size, np.float32), axis=-1)
    return (k - 1.0) * min(size)


def limb(a, b, r1, r2):
    a, b = np.array(a, np.float32), np.array(b, np.float32)
    t = np.clip(((P - a) @ (b - a)) / np.dot(b - a, b - a), 0, 1)
    return np.linalg.norm(P - a - t[..., None] * (b - a), axis=-1) - (r1 + (r2 - r1) * t)


def block(at, half, r):
    q = np.abs(P - np.array(at, np.float32)) - np.array(half, np.float32) + r
    return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r


def melt(a, b, k=0.08):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def cut(a, b, k=0.03):
    return -melt(-a, b, k)


def both(f):
    return np.minimum(f(-1.0), f(1.0))


def weather(body, seed, *waves):
    """A thousand winters: (how wide, how deep) each of them bites."""
    rng = np.random.default_rng(seed)
    for spread, by in waves:
        wave = gaussian_filter(rng.standard_normal(P.shape[:3]).astype(np.float32), spread)
        body += wave / wave.std() * by * 0.6
    return np.maximum(body, -P[..., 1])      # it stands on the ground


def save(body, name, want, bold=3, hollows=()):
    """hollows: over how many steps to look for dents, which are drawn darker."""
    points, faces, _, _ = marching_cubes(np.pad(body, 1, constant_values=1.0), 0.0, spacing=(STEP,) * 3)
    points = points + LOW - STEP
    points, faces = fast_simplification.simplify(points.astype(np.float32), faces.astype(np.int32), target_reduction=1.0 - want / len(faces), agg=bold)
    normal = np.zeros_like(points)
    corner = points[faces]
    flat = np.cross(corner[:, 1] - corner[:, 0], corner[:, 2] - corner[:, 0])
    for i in range(3):
        np.add.at(normal, faces[:, i], flat)
    normal /= np.linalg.norm(normal, axis=1, keepdims=True) + 1e-9
    grid = np.clip(((points + normal * STEP * 2.3 - LOW) / STEP).round().astype(int), 0, np.array(P.shape[:3]) - 1)
    if np.mean(body[tuple(grid.T)] > 0) < 0.5:       # normals look inwards
        normal, faces = -normal, faces[:, ::-1]
    shade = np.ones(len(points))
    inside = (body < 0).astype(np.float32)
    for wide in hollows:
        shade *= np.clip(1.18 - 1.9 * (gaussian_filter(inside, wide)[tuple(grid.T)] - 0.30), 0.35, 1.15)
    out = Path(__file__).resolve().parent.parent / "assets" / (name + ".obj")
    with open(out, "w") as f:
        f.write("# made by tools/%s.py\n" % name)
        f.writelines("v %.3f %.3f %.3f%s\n" % (*p, " %.2f %.2f %.2f" % (s, s, s) if hollows else "") for p, s in zip(points, np.clip(shade, 0.18, 1.0)))
        f.writelines("vn %.2f %.2f %.2f\n" % tuple(n) for n in normal)
        f.writelines("f %d//%d %d//%d %d//%d\n" % (a, a, b, b, c, c) for a, b, c in faces + 1)
    print(name, len(points), "points", len(faces), "faces", out.stat().st_size // 1024, "kB")
