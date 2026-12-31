"""The stone lion that guards the way up to the old sanctuary, as assets/lion.obj.
It is put together from round lumps that melt into each other, then weathered. Needs numpy, scikit-image, fast-simplification.
    python3 tools/lion.py
"""
import numpy as np
from pathlib import Path
from skimage.measure import marching_cubes
from scipy.ndimage import gaussian_filter
import fast_simplification

STEP = 0.022
LOW = np.array([-0.85, -0.06, -1.55])
HIGH = np.array([0.85, 2.02, 1.55])
P = np.stack(np.meshgrid(*[np.arange(a, b, STEP) for a, b in zip(LOW, HIGH)], indexing="ij"), -1).astype(np.float32)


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


body = limb((0, 0.60, -0.90), (0, 0.72, 0.35), 0.40, 0.44)
body = melt(body, lump((0, 0.80, 0.46), (0.41, 0.52, 0.40)), 0.12)
body = melt(body, both(lambda s: lump((s * 0.35, 0.50, -0.82), (0.23, 0.44, 0.48), 0.25)), 0.05)
body = melt(body, both(lambda s: lump((s * 0.33, 0.62, 0.40), (0.20, 0.42, 0.30), -0.2)), 0.06)
body = melt(body, both(lambda s: limb((s * 0.47, 0.12, -0.72), (s * 0.50, 0.11, -0.10), 0.13, 0.11)), 0.05)
body = melt(body, both(lambda s: lump((s * 0.50, 0.11, -0.02), (0.13, 0.11, 0.17))), 0.04)
body = melt(body, both(lambda s: limb((s * 0.29, 0.22, 0.42), (s * 0.29, 0.13, 1.16), 0.17, 0.125)), 0.06)
body = melt(body, both(lambda s: lump((s * 0.29, 0.13, 1.24), (0.165, 0.135, 0.20))), 0.04)
for x in (-0.055, 0.055):      # toes
    body = cut(body, both(lambda s: limb((s * 0.29 + x, 0.20, 1.32), (s * 0.29 + x, 0.02, 1.47), 0.016, 0.02)), 0.02)
    body = cut(body, both(lambda s: limb((s * 0.50 + x * 0.8, 0.17, 0.06), (s * 0.50 + x * 0.8, 0.02, 0.17), 0.014, 0.018)), 0.02)
for i in range(4):             # ribs
    z = -0.34 + i * 0.15
    body = cut(body, both(lambda s: limb((s * 0.45, 0.88, z), (s * 0.47, 0.46, z + 0.10), 0.012, 0.010)), 0.05)
# the mane: three collars of locks, each lying over the next
q = P - np.array((0, 1.24, 0.60), np.float32)
round_ = np.arctan2(q[..., 0], q[..., 1])
for i, (z, y, r, n) in enumerate([(0.30, 1.02, 0.60, 17), (0.46, 1.12, 0.62, 15), (0.62, 1.24, 0.58, 14), (0.76, 1.34, 0.49, 13)]):
    lock = 0.06 * np.exp(-(np.cos(round_ * n * 0.5 + i * 0.8) / 0.33) ** 2)      # full locks, narrow furrows
    body = melt(body, lump((0, y, z), (r * 0.90, r * 1.02, 0.27), -0.30) + lock, 0.02)
head = lump((0, 1.42, 0.86), (0.265, 0.27, 0.29))
head = melt(head, both(lambda s: lump((s * 0.13, 1.33, 1.02), (0.13, 0.12, 0.14))), 0.05)
head = melt(head, block((0, 1.33, 1.13), (0.125, 0.085, 0.11), 0.06), 0.05)
head = melt(head, limb((0, 1.60, 0.98), (0, 1.41, 1.20), 0.065, 0.055), 0.05)      # bridge of the nose
head = melt(head, block((0, 1.40, 1.245), (0.062, 0.030, 0.025), 0.02), 0.02)
head = melt(head, lump((0, 1.20, 1.07), (0.10, 0.065, 0.11)), 0.03)
head = cut(head, block((0, 1.265, 1.20), (0.135, 0.012, 0.11), 0.01), 0.015)      # mouth
head = cut(head, limb((0, 1.37, 1.27), (0, 1.27, 1.26), 0.010, 0.010), 0.015)
head = cut(head, both(lambda s: lump((s * 0.125, 1.475, 1.105), (0.062, 0.045, 0.06))), 0.02)
head = melt(head, both(lambda s: lump((s * 0.120, 1.470, 1.065), (0.040, 0.034, 0.040))), 0.01)
head = melt(head, both(lambda s: limb((s * 0.045, 1.535, 1.115), (s * 0.20, 1.535, 1.03), 0.030, 0.026)), 0.025)   # brows
body = melt(body, head, 0.035)
body = melt(body, both(lambda s: lump((s * 0.205, 1.64, 0.97), (0.072, 0.080, 0.050))), 0.03)
body = cut(body, both(lambda s: lump((s * 0.210, 1.645, 1.015), (0.036, 0.044, 0.035))), 0.02)
tail = [(0.05, 0.42, -1.28), (0.34, 0.16, -1.38), (0.62, 0.12, -1.10), (0.66, 0.16, -0.72), (0.61, 0.32, -0.46)]
for a, b in zip(tail, tail[1:]):
    body = melt(body, limb(a, b, 0.055, 0.055), 0.03)
body = melt(body, lump((0.60, 0.42, -0.36), (0.07, 0.10, 0.13), 0.6), 0.03)
# a thousand winters
rng = np.random.default_rng(4)
for spread, by in ((9.0, 0.020), (3.0, 0.010)):
    wave = gaussian_filter(rng.standard_normal(P.shape[:3]).astype(np.float32), spread)
    body += wave / wave.std() * by * 0.6
body = np.maximum(body, -(P[..., 1] - 0.0))
points, faces, _, _ = marching_cubes(np.pad(body, 1, constant_values=1.0), 0.0, spacing=(STEP,) * 3)
points = points + LOW - STEP
want = 5200
points, faces = fast_simplification.simplify(points.astype(np.float32), faces.astype(np.int32), target_reduction=1.0 - want / len(faces), agg=3)
normal = np.zeros_like(points)
corner = points[faces]
flat = np.cross(corner[:, 1] - corner[:, 0], corner[:, 2] - corner[:, 0])
for i in range(3):
    np.add.at(normal, faces[:, i], flat)
normal /= np.linalg.norm(normal, axis=1, keepdims=True) + 1e-9
grid = np.clip(((points + normal * 0.05 - LOW) / STEP).round().astype(int), 0, np.array(P.shape[:3]) - 1)
if np.mean(body[tuple(grid.T)] > 0) < 0.5:       # normals look inwards
    normal, faces = -normal, faces[:, ::-1]
out = Path(__file__).resolve().parent.parent / "assets/lion.obj"
with open(out, "w") as f:
    f.write("# made by tools/lion.py\n")
    f.writelines("v %.3f %.3f %.3f\n" % tuple(p) for p in points)
    f.writelines("vn %.2f %.2f %.2f\n" % tuple(n) for n in normal)
    f.writelines("f %d//%d %d//%d %d//%d\n" % (a, a, b, b, c, c) for a, b, c in faces + 1)
print(len(points), "points", len(faces), "faces", out.stat().st_size // 1024, "kB")
