"""The stone bird on the meadow at the edge of the steppe, as assets/stone_bird.obj: wings spread, slits between its feathers and holes along their
front, so that the wind can play on it. It looks along +z and stands on a round foot on which it can be turned.
    python3 tools/stone_bird.py
"""
import numpy as np
from lumps import *

P = block_of((-6.3, -0.2, -5.0), (6.3, 6.6, 4.0), 0.05)
X, Y, Z = P[..., 0], P[..., 1], P[..., 2]


def chain(points, radii, k=0.12):
    def make():
        out = limb(points[0], points[1], radii[0], radii[1])
        for i in range(1, len(points) - 1):
            out = melt(out, limb(points[i], points[i + 1], radii[i], radii[i + 1]), k)
        return out
    return within(np.min(points, 0) - 1.0, np.max(points, 0) + 1.0, make)


def blade(a, b, up, wide, thick, shaft=True):
    """A feather: flat, rounded at its end, with a shaft down its middle. wide and thick: at its root, in its middle, at its end."""
    a, b, up = np.array(a, np.float32), np.array(b, np.float32), np.array(up, np.float32)
    along = (b - a) / np.linalg.norm(b - a)
    side = np.cross(up, along)
    side /= np.linalg.norm(side)
    up = np.cross(along, side)

    def make():
        q = lump_points() - a
        t = (q @ along) / np.linalg.norm(b - a)
        f = np.clip(t, 0, 1)
        w = np.interp(f, [0, 0.55, 0.85, 1], [wide[0], wide[1], wide[1] * 0.86, wide[2]])
        h = np.interp(f, [0, 0.5, 1], thick)
        u = np.abs(q @ side)
        v = np.abs(q @ up + 0.10 * (u / np.maximum(w, 0.05)) ** 2 * w)        # bent down a little at its edges
        beyond = np.abs(t - f) * np.linalg.norm(b - a)
        e = np.stack([u - w + 0.03, v - h + 0.03, beyond], -1)
        d = np.linalg.norm(np.maximum(e, 0), axis=-1) + np.minimum(np.maximum(u - w, v - h) + 0.03, 0) - 0.03
        return d - (0.045 * np.clip(1 - u / 0.07, 0, 1) if shaft else 0.0)
    return within(np.minimum(a, b) - 1.0, np.maximum(a, b) + 1.0, make)


def lump_points():
    import lumps
    return lumps.P


def carve(body, line, deep, soft=0.04):
    return body + deep * np.clip(0.5 - line / soft, 0, 1)


# what it grew out of: a rough foot, round below so that it can be turned
foot = np.maximum(np.hypot(X, Z) - 1.78 + 0.03 * np.cos(np.arctan2(X, Z) * 7.0), np.abs(Y - 0.2) - 0.55)
foot = melt(foot, limb((0, 0.4, -0.1), (0, 2.2, -0.05), 1.18, 0.72), 0.5)
for s, z, r in ((-0.62, 0.62, 0.36), (0.66, 0.50, 0.40), (0.10, -0.95, 0.46), (-0.85, -0.45, 0.38)):
    foot = melt(foot, lump((s, 0.95, z), (r, 0.85, r)), 0.22)
# the body, breast forward, and the neck in a swing
body = lump((0, 2.85, 0.05), (0.98, 0.98, 1.72), -0.30)
body = melt(body, lump((0, 2.95, 0.95), (0.80, 0.86, 0.80)), 0.35)
body = melt(body, chain([(0, 3.10, 1.05), (0, 3.75, 1.60), (0, 4.45, 1.62), (0, 5.00, 1.80), (0, 5.28, 2.12)], [0.62, 0.42, 0.30, 0.27, 0.27]), 0.25)
body = melt(body, lump((0, 5.36, 2.24), (0.36, 0.37, 0.56), -0.15), 0.12)
# a beak that is open: it sings
body = melt(body, chain([(0, 5.47, 2.58), (0, 5.66, 3.15), (0, 5.74, 3.78)], [0.20, 0.125, 0.040]), 0.06)
body = melt(body, chain([(0, 5.24, 2.55), (0, 5.17, 3.05), (0, 5.10, 3.52)], [0.16, 0.095, 0.035]), 0.05)
body = cut(body, limb((0, 5.35, 2.60), (0, 5.42, 3.5), 0.05, 0.13), 0.04)
for s in (-1.0, 1.0):
    body = melt(body, lump((s * 0.285, 5.49, 2.36), (0.11, 0.14, 0.17)), 0.05)
    ring = np.abs(np.hypot(Y - 5.49, Z - 2.36) - 0.09) - 0.018
    body = carve(body, np.where(X * s > 0.15, ring, 1.0), 0.06, 0.03)
crest = None
for i in range(3):       # a crest of three feathers, laid back
    a = -1.0 + i
    one = blade((a * 0.10, 5.60, 2.15), (a * 0.30, 5.86 - 0.16 * abs(a), 1.02 + 0.18 * abs(a)), (a * 0.5, 1, 0.3), (0.06, 0.105, 0.03), (0.08, 0.06, 0.04))
    crest = one if crest is None else np.minimum(crest, one)
body = melt(body, crest, 0.05)

# the wings: a thick front edge, feathers behind it in two rows with gaps the wind can go through
wings = None
for s in (-1.0, 1.0):
    shoulder, elbow, wrist, tip = (s * 0.55, 3.35, 0.72), (s * 1.75, 4.00, 1.06), (s * 3.05, 4.28, 0.86), (s * 4.30, 4.42, 0.10)
    edge = chain([shoulder, elbow, wrist, tip], [0.46, 0.35, 0.26, 0.10], 0.2)
    up = (-s * 0.16, 1.0, -0.10)
    rows = None
    for i in range(6):       # the near ones point back
        t = i / 5.0
        root = np.array(shoulder) * (1 - t) + np.array(wrist) * t + np.array([0, 0.34 * np.sin(t * np.pi) * 0.7, 0.34 * np.sin(t * np.pi)])
        end = root + np.array([s * (0.18 + 0.75 * t), -0.42 - 0.10 * t, -2.35 - 0.20 * np.sin(t * 3)])
        one = blade(root, end, up, (0.20, 0.27, 0.12), (0.16, 0.085, 0.05))
        rows = one if rows is None else np.minimum(rows, one)
    for i in range(7):       # the far ones open like the fingers of a hand
        t = i / 6.0
        a = np.radians(72 - 76 * t)
        root = np.array(wrist) * (1 - t) + np.array(tip) * t + np.array([0, -0.02, 0])
        long = 2.30 - 0.5 * abs(t - 0.45)
        if s > 0 and i == 4:
            long *= 0.62       # one was broken off long ago
        end = root + long * np.array([s * np.cos(a), 0.06 + 0.16 * t, -np.sin(a)])
        rows = np.minimum(rows, blade(root, end, up, (0.11, 0.185, 0.07), (0.13, 0.075, 0.045)))
    short = None
    for i in range(9):       # short ones over both
        t = i / 8.0
        p = [np.array(shoulder), np.array(elbow), np.array(wrist), np.array(tip)]
        j = min(int(t * 3), 2)
        root = p[j] * (1 - (t * 3 - j)) + p[j + 1] * (t * 3 - j) + np.array([0, 0.10, -0.02])
        end = root + np.array([s * (0.10 + 0.55 * t), -0.10 + 0.05 * t, -1.02 + 0.42 * t])
        one = blade(root, end, up, (0.17, 0.215 - 0.05 * t, 0.10), (0.16, 0.10, 0.05), False)
        short = one if short is None else np.minimum(short, one)
    wing = melt(edge, melt(rows, short, 0.03), 0.10)
    for i in range(9):       # the pipes along its front, each a little narrower than the one before
        t = 0.10 + i * 0.095
        p = [np.array(shoulder), np.array(elbow), np.array(wrist), np.array(tip)]
        j = min(int(t * 3), 2)
        at = p[j] * (1 - (t * 3 - j)) + p[j + 1] * (t * 3 - j)
        r = 0.125 - 0.008 * i
        hole = within(at - 1.6, at + 1.6, lambda: limb(at + np.array([0, -0.02, 0.8]), at + np.array([s * 0.06, -0.10, -0.55]), r, r))
        wing = cut(wing, hole, 0.03)
    wings = wing if wings is None else np.minimum(wings, wing)
body = melt(body, wings, 0.22)

tail = None
for i in range(7):       # the tail opens like a fan
    a = np.radians(-42 + i * 14)
    one = blade((np.sin(a) * 0.35, 2.72, -1.25), (np.sin(a) * 2.35, 2.78 + 0.10 * np.cos(a * 2), -1.15 - np.cos(a) * 2.35), (0, 1, 0.12), (0.14, 0.25, 0.14), (0.14, 0.085, 0.05))
    tail = one if tail is None else np.minimum(tail, one)
body = melt(body, tail, 0.14)
body = melt(body, foot, 0.28)

# small feathers on breast and neck, row under row
down = (Y * 0.9 - Z * 0.45)
row = np.floor(down / 0.30)
turn = np.arctan2(X, Z + 0.6 - 0.15 * (Y - 2.5))
across = ((turn * 4.4 + 0.5 * (row % 2)) % 1.0) - 0.5
scale = np.abs((down / 0.30 - row) - (0.18 + 2.6 * across ** 2)) * 0.30 - 0.022
front = (Z > 0.15) & (np.abs(X) < 1.0) & (Y > 1.75) & (Y < 4.75)
body = carve(body, np.where(front, scale, 1.0), 0.055, 0.05)
# a band of old signs round the foot: waves, and the rising sun between straight rays
band = np.abs(Y - 0.42 - 0.07 * np.sin(np.arctan2(X, Z) * 16)) - 0.020
body = carve(body, np.where((Y < 0.66) & (np.hypot(X, Z) > 1.3), band, 1.0), 0.06, 0.04)
for line in ([(0.25, 2.3, -1.2), (0.62, 1.5, -0.8), (0.45, 0.9, -1.1)], [(-0.9, 1.9, 0.5), (-0.95, 1.2, 0.75), (-1.2, 0.7, 0.7)]):      # frost has split it
    body = carve(body, chain(line, [0.03] * len(line), 0.02), 0.10, 0.05)
save(weather(body, 5, (9.0, 0.045), (3.5, 0.022), (1.5, 0.010)), "stone_bird", 26000, 5, (2.5, 7.0))
