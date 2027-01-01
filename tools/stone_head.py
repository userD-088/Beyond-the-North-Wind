"""The stone head on its hill, as assets/stone_head.obj: a face asleep in the rock, its beard plaited down into the ground, a sun on its brow.
    python3 tools/stone_head.py
"""
import numpy as np
from lumps import *

P = block_of((-6.4, -0.3, -5.4), (6.4, 8.2, 5.4), 0.05)
X, Y, Z = P[..., 0], P[..., 1], P[..., 2]


def chain(points, radii, k=0.12):
    """A lock of hair, a branch, a root: from point to point."""
    def make():
        out = limb(points[0], points[1], radii[0], radii[1])
        for i in range(1, len(points) - 1):
            out = melt(out, limb(points[i], points[i + 1], radii[i], radii[i + 1]), k)
        return out
    return within(np.min(points, 0) - 0.9, np.max(points, 0) + 0.9, make)


def plait(points, r, turns, phase=0.0):
    """Three strands laid over each other, seen from the front."""
    points = np.array(points, np.float32)
    at = np.linspace(0, len(points) - 1.001, turns * 6)
    line = points[at.astype(int)] + (at % 1)[:, None] * (points[at.astype(int) + 1] - points[at.astype(int)])
    thin = 1.0 - 0.45 * np.arange(len(at)) / len(at)

    def make():
        out = 1.0
        for s in range(3):
            a = np.arange(len(at)) / 6 * np.pi * 2 / 1.5 + s * np.pi * 2 / 3 + phase
            strand = line + np.stack([np.sin(a) * r * 0.62 * thin, 0 * a, np.sin(2 * a) * r * 0.30 * thin], -1)
            for i in range(0, len(at) - 2, 2):
                out = melt(out, limb(strand[i], strand[i + 2], r * 0.52 * thin[i], r * 0.52 * thin[i + 2]), 0.03)
        return out
    return within(points.min(0) - 0.9, points.max(0) + 0.9, make)


def carve(body, line, deep, soft=0.04):
    """Draws a line into whatever surface is there: line is how far each point is from its middle, less half its width."""
    return body + deep * np.clip(0.5 - line / soft, 0, 1)


# the rock it sleeps in, broken where the frost got into it, the highest on the side where the water comes out
rng = np.random.default_rng(11)
rock = lump((-0.2, 2.6, -2.5), (4.3, 4.6, 2.4))
for at, half in (((4.35, 2.7, -2.1), (1.35, 3.2, 1.7)), ((5.3, 0.9, -0.7), (0.75, 1.6, 1.5)), ((-3.6, 1.6, -2.1), (1.5, 2.6, 1.7)), ((-5.0, 0.5, -0.9), (0.9, 1.4, 1.3)), ((0.7, 5.6, -3.1), (1.9, 1.3, 1.1))):
    rock = melt(rock, block(at, half, 0.35), 0.45)
slow = gaussian_filter(rng.standard_normal(P.shape[:3]).astype(np.float32), 16)
slow /= slow.std()
rock += 0.17 * slow
for i in range(26):      # sheer faces
    out = rng.normal(size=3) * (1.0, 0.75, 0.6) + (0, 0.25, 0.35)
    out /= np.linalg.norm(out)
    far = np.sum(np.abs(out) * (5.1, 3.4, 2.5)) * rng.uniform(0.80, 0.98)
    rock = cut(rock, far - ((X + 0.2) * out[0] + (Y - 2.5) * out[1] + (Z + 2.3) * out[2]), 0.10)
layers = np.abs(((Y + 0.30 * X + 0.12 * Z + 0.32 * slow) * 0.62) % 1.0 - 0.5) / 0.62 - 0.05
rock = carve(rock, np.where(gaussian_filter(slow, 6) > -0.15, layers, 1.0), 0.14, 0.16)
# the bed the water has worn
rock = melt(rock, block((4.35, 5.05, -0.95), (0.85, 0.35, 1.0), 0.25), 0.3)
rock = cut(rock, limb((4.2, 6.6, -3.0), (4.35, 5.75, 0.2), 0.42, 0.42), 0.18)
rock = cut(rock, limb((4.35, 4.6, 0.35), (4.35, 0.0, 0.55), 0.55, 0.85), 0.35)

# the skull, the jaw, the cheeks
head = lump((0, 4.15, -0.55), (2.05, 2.55, 2.15))
head = melt(head, lump((0, 2.55, 0.15), (1.62, 1.75, 1.60)), 0.35)
head = melt(head, both(lambda s: lump((s * 1.05, 2.95, 0.98), (0.62, 0.52, 0.52))), 0.30)
head = melt(head, lump((0, 1.55, 1.05), (0.85, 0.62, 0.65)), 0.30)
# brows, sockets, lids that are shut
head = melt(head, both(lambda s: chain([(s * 0.16, 3.92, 1.68), (s * 0.80, 4.12, 1.52), (s * 1.50, 3.86, 0.98)], [0.24, 0.27, 0.20])), 0.16)
head = cut(head, both(lambda s: lump((s * 0.84, 3.44, 1.62), (0.60, 0.36, 0.42))), 0.16)
head = melt(head, both(lambda s: lump((s * 0.82, 3.53, 1.18), (0.53, 0.42, 0.40))), 0.10)
for s in (-1.0, 1.0):
    lash = np.abs(np.hypot((X - s * 0.82) / 1.25, Y - 4.06) - 0.70) - 0.035
    head = carve(head, np.where((Y < 3.66) & (np.abs(X - s * 0.82) < 0.56) & (Z > 0.6), lash, 1.0), 0.15, 0.05)
    for j in range(3):       # wrinkles at the corner of the eye
        ray = np.abs((Y - 3.42 + j * 0.13) - (np.abs(X) - 1.36) * (0.5 - j * 0.42)) - 0.018
        head = carve(head, np.where((np.abs(X) > 1.36) & (np.abs(X) < 1.75) & (X * s > 0) & (Z > 0.3), ray, 1.0), 0.06, 0.05)
# the nose, broad, a little broken
head = melt(head, chain([(0, 3.95, 1.62), (0.03, 3.35, 1.98), (0, 2.88, 2.20)], [0.22, 0.27, 0.33]), 0.14)
head = melt(head, both(lambda s: lump((s * 0.32, 2.78, 1.92), (0.24, 0.21, 0.27))), 0.08)
head = cut(head, both(lambda s: lump((s * 0.20, 2.60, 2.12), (0.12, 0.08, 0.13))), 0.05)
head = carve(head, np.where(Z > 0.8, both(lambda s: limb((s * 0.52, 2.86, 1.75), (s * 0.98, 2.28, 1.55), 0.03, 0.03)), 1.0), 0.07, 0.08)
# lips and the beard: a moustache that parts, three plaits in the middle, loose locks beside them that run out as roots
head = melt(head, limb((-0.40, 2.12, 1.72), (0.40, 2.12, 1.72), 0.13, 0.13), 0.07)
head = cut(head, block((0, 2.245, 1.95), (0.48, 0.022, 0.30), 0.02), 0.04)
hair = both(lambda s: chain([(s * 0.10, 2.45, 1.98), (s * 0.58, 2.36, 1.86), (s * 1.02, 1.95, 1.66), (s * 1.22, 1.35, 1.72), (s * 1.12, 0.95, 1.95)], [0.13, 0.20, 0.20, 0.14, 0.05]))
locks = [
    ([(1.50, 2.70, 0.70), (1.62, 1.75, 0.95), (1.72, 0.85, 1.35), (2.15, 0.22, 2.05), (2.75, -0.05, 2.75)], [0.34, 0.38, 0.32, 0.22, 0.08]),
    ([(1.18, 2.00, 1.20), (1.22, 1.20, 1.65), (1.35, 0.45, 2.15), (1.65, 0.08, 2.95), (1.85, -0.08, 3.70)], [0.34, 0.36, 0.28, 0.18, 0.07]),
    ([(1.92, 4.30, -0.15), (2.12, 3.20, 0.10), (2.15, 2.00, 0.30), (2.35, 0.90, 0.65), (3.00, 0.12, 1.35)], [0.34, 0.40, 0.40, 0.34, 0.16]),
    ([(1.70, 5.20, -0.35), (2.32, 4.20, -0.50), (2.55, 2.70, -0.25), (2.75, 1.10, 0.05), (3.60, 0.10, 0.60)], [0.26, 0.38, 0.40, 0.36, 0.16]),
]
for i, (line, radii) in enumerate(locks):
    hair = melt(hair, both(lambda s: chain([(s * (x + 0.07 * np.sin(i * 2.1 + s)), y, z) for x, y, z in line], radii)), 0.05)
for x, z, r, phase, long in ((0.0, 0.05, 0.50, 0.0, 1.0), (-0.86, -0.16, 0.36, 1.3, 0.70), (0.86, -0.16, 0.36, 2.6, 0.78)):
    hair = melt(hair, plait([(x * 0.72, 1.92, 1.62 + z), (x, 1.15, 1.90 + z), (x * 1.08, 0.50, 2.26 + z), (x * 1.2, 0.16, 2.75 + z), (x * 1.5, 0.05, 2.95 + z + long * 1.1), (x * 1.7, -0.08, 3.2 + z + long * 1.7)], r, 6, phase), 0.05)
strands = np.abs(((np.arctan2(X, Z + 0.4) * 7.5 + 0.35 * np.sin(Y * 1.7 + X)) % 1.0) - 0.5) - 0.06
hair = carve(hair, strands, 0.045, 0.12)
head = melt(head, hair, 0.07)
# the sun on its brow, straight rays
sx, sy = X, (Y - 5.18) * 0.93 - (Z - 1.35) * 0.36
far, turn = np.hypot(sx, sy), np.arctan2(sx, sy)
ray = np.abs(((turn / (2 * np.pi) * 14) % 1.0) - 0.5) * 2 * np.pi * far / 14 - 0.045
sun = np.minimum(np.abs(far - 0.40) - 0.035, np.where((far > 0.52) & (far < np.where(np.floor(turn / (2 * np.pi) * 14) % 2 == 0, 0.92, 0.76)), ray, 1.0))
for s in (-1.0, 1.0):
    sun = np.minimum(sun, np.hypot(sx - s * 0.13, (sy - 0.08) * 1.6) - 0.045)
sun = np.minimum(sun, np.where(sy < -0.08, np.abs(np.hypot(sx, sy + 0.02) - 0.18) - 0.022, 1.0))
head = carve(head, np.where(Z > 0.2, sun, 1.0), 0.085, 0.045)

body = melt(rock, head, 0.10)
for line in ([(-1.55, 5.75, 0.7), (-1.05, 5.0, 1.35), (-1.25, 4.5, 1.35), (-0.95, 4.2, 1.7)], [(1.9, 2.9, 0.9), (1.45, 2.5, 1.35), (1.55, 2.1, 1.3)], [(-3.9, 4.2, -0.4), (-3.3, 2.8, -0.1), (-3.7, 1.2, 0.0)]):      # frost has split it
    body = carve(body, chain(line, [0.03] * len(line), 0.02), 0.13, 0.06)
save(weather(body, 7, (11.0, 0.075), (4.0, 0.035), (1.6, 0.014)), "stone_head", 24000, 5, (2.5, 7.0))
