"""The stone lion that guards the way up to the old sanctuary, as assets/lion.obj.
    python3 tools/lion.py
"""
import numpy as np
from lumps import *

P = block_of((-0.85, -0.06, -1.55), (0.85, 2.02, 1.55), 0.022)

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
save(weather(body, 4, (9.0, 0.020), (3.0, 0.010)), "lion", 5200)
