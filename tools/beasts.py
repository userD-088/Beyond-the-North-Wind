#!/usr/bin/env python3
"""Grows the animals from rounded bones and writes meshes, bones and gaits for the game, in the same form as people.py.

    python3 tools/beasts.py [horse elk wolf cow sheep pig dog goose hen crane ...]

Measures are metres; an animal looks along +z, its feet stand on y = 0. Everything is our own; no source files are needed."""
import gzip, json, struct, sys
from pathlib import Path

import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
import fast_simplification

sys.path.insert(0, str(Path(__file__).resolve().parent))
from people import BRAID, CLOTH, FUR, IRON, LEATHER, LOG, OUT, PLAIN, bar, plainest, rx, ry, rz, unit, turn, frame, step

BONES = ["body", "chest", "neck", "head", "tail"] + [p + q for q in ("FL", "FR", "BL", "BR") for p in ("upper", "lower", "foot")]
B = {n: i for i, n in enumerate(BONES)}
# colour of a part: 0 plain, 1 coat, 2 mane and tail, 3 hoof and nose, 4 belly and muzzle, 5 leather, 6 cloth, 7 horn
OWN, COAT, MANE, HOOF, PALE, STRAP, TRIM, HORN = range(8)
PIECES = ["body", "mane", "saddle", "horns", "collar", "lamb", "bard"]
COVER = 22          # what the shader lays on a covered horse: cloth in the colours of its rider, or plates of iron


def V(*a): return np.array(a, float)


class Beast:
    """Rounded cones between points, each on a bone; mirrored where they carry a side."""

    def __init__(self, h=0.012):
        self.parts, self.extra, self.h = [], [], h
        self.joint = {}

    def limb(self, bone, a, b, r0, r1, colour=COAT, k=0.05, flat=(1.0, 1.0)):
        """flat squeezes the cone sideways: at its start and at its end."""
        self.parts.append((bone, V(*a), V(*b), r0, r1, colour, k, flat))

    def both(self, bone, a, b, r0, r1, colour=COAT, k=0.05, flat=(1.0, 1.0)):
        """bone ends on F or B; x of the points is the left side."""
        for s, q in ((1, "L"), (-1, "R")):
            m = V(s, 1, 1)
            self.parts.append((bone + q if bone[-1] in "FB" and bone not in B else bone, V(*a) * m, V(*b) * m, r0, r1, colour, k, flat))

    def legs(self, which, points, radii, colour=COAT, hoof=0.05, k=0.03):
        """points: hip or shoulder, elbow or knee, wrist or hock, fetlock, ground. x is the left side."""
        p = [V(*q) for q in points]
        for s, q in ((1, "L"), (-1, "R")):
            m = V(s, 1, 1)
            for n, (bone, a, b) in enumerate((("upper", 0, 1), ("lower", 1, 2), ("foot", 2, 3))):
                self.parts.append((bone + which + q, p[a] * m, p[b] * m, radii[a], radii[b], colour, k, (1.0, 1.0)))
            self.parts.append(("foot" + which + q, p[3] * m, p[4] * m + V(0, hoof * 0.55, 0), radii[3] * 1.05, hoof, HOOF, 0.012, (1.0, 1.0)))
            for bone, at in (("upper", 0), ("lower", 1), ("foot", 2)):
                self.joint[bone + which + q] = p[at] * m
        self.__dict__["leg" + which] = p

    def field(self):
        h = self.h
        ends = np.array([q for p in self.parts for q in (p[1] - max(p[3], p[4]), p[1] + max(p[3], p[4]), p[2] - max(p[3], p[4]), p[2] + max(p[3], p[4]))])
        lo, hi = ends.min(0) - 0.06, ends.max(0) + 0.06
        lo[1] = min(lo[1], -0.03)
        n = np.ceil((hi - lo) / h).astype(int)
        x, y, z = (lo[k] + h * np.arange(n[k], dtype=np.float32).reshape([-1 if i == k else 1 for i in range(3)]) for k in range(3))
        d = np.full(n, 1.0, np.float32)
        near = np.full((len(BONES),) + tuple(n), 0.0, np.float32)
        paint = np.zeros((8,) + tuple(n), np.float32)
        for bone, a, b, r0, r1, colour, k, flat in self.parts:
            ba = b - a
            L = max(ba @ ba, 1e-9)
            t = np.clip(((x - a[0]) * ba[0] + (y - a[1]) * ba[1] + (z - a[2]) * ba[2]) / L, 0, 1)
            wide = flat[0] + (flat[1] - flat[0]) * t
            e = np.sqrt(((x - a[0] - t * ba[0]) / wide) ** 2 + (y - a[1] - t * ba[1]) ** 2 + (z - a[2] - t * ba[2]) ** 2) - (r0 + (r1 - r0) * t)
            q = np.clip(0.5 + 0.5 * (d - e) / k, 0, 1)
            d = d + (e - d) * q - k * q * (1 - q)
            w = np.exp(-np.maximum(e, 0) / 0.025)
            near[B[bone]] += w
            paint[colour] += w * w
        self.lo, self.n = lo, n
        return d, near, paint

    def grow(self, counts, seed=2):
        d, near, paint = self.field()
        rng = np.random.default_rng(seed)
        q = gaussian_filter(rng.standard_normal(self.n).astype(np.float32), (1.0, 2.2, 2.2))
        d = d + q / q.std() * getattr(self, "fur", 0.002)
        d = gaussian_filter(d, 0.6)
        solid = (d < 0).astype(np.float32)
        shade = [(gaussian_filter(solid, r / self.h), r) for r in (0.05, 0.14)]
        v, f, _, _ = marching_cubes(np.pad(d, 1, constant_values=0.05), 0.0)
        v -= 1
        at = lambda a, p: map_coordinates(a, p.T, order=1, mode="nearest")
        out = []
        for goal in counts:
            pv, pf = fast_simplification.simplify(v.astype(np.float32), f[:, ::-1].astype(np.int32), target_count=goal, agg=7)
            g = np.stack([at(d, pv + o) - at(d, pv - o) for o in np.eye(3)], 1)
            g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
            w = np.stack([at(near[i], pv) for i in range(len(BONES))], 1)
            c = np.stack([at(paint[i], pv) for i in range(8)], 1).argmax(1)
            p = self.lo + pv * self.h
            dark = np.ones(len(p))
            for a, r in shade:
                dark *= np.clip(1.40 - 1.55 * at(a, (p + g * r * 0.8 - self.lo) / self.h), 0.3, 1)
            out.append((p, pf.astype(int), g, w / w.sum(1, keepdims=True), c, dark))
        return out

    # ---- pose
    def rest(self):
        j = {b: self.joint.get(b, V(0, 0, 0)) for b in BONES}
        return j

    def pose(self, p):
        """p: body (shift, 3x3), chest, neck, head, tail (3x3 on top of the bone below), and for every leg where its fetlock goes and how the foot is bent."""
        j = self.rest()
        m, o = {}, {}
        shift, r = p.get("body", ((0, 0, 0), np.eye(3)))
        m["body"], o["body"] = r, j["body"] + np.array(shift, float)
        for b, below in (("chest", "body"), ("neck", "chest"), ("head", "neck"), ("tail", "body")):
            o[b] = o[below] + m[below] @ (j[b] - j[below])
            m[b] = m[below] @ p.get(b, np.eye(3))
        for leg in ("FL", "FR", "BL", "BR"):
            pts = [q * V(1 if leg[1] == "L" else -1, 1, 1) for q in self.__dict__["leg" + leg[0]]]
            below = "chest" if leg[0] == "F" else "body"
            root = o[below] + m[below] @ (pts[0] - j[below])
            goal, bend = p.get(leg, (pts[3], 0.0))
            goal = np.asarray(goal, float)
            foot = rx(bend)
            wrist = goal - foot @ (pts[3] - pts[2])
            l1, l2 = np.linalg.norm(pts[1] - pts[0]), np.linalg.norm(pts[2] - pts[1])
            way = wrist - root
            dist = np.clip(np.linalg.norm(way), abs(l1 - l2) * 1.05, (l1 + l2) * 0.999)
            d = unit(way)
            along = (l1 * l1 + dist * dist - l2 * l2) / (2 * dist)
            # the knee keeps to the side it bends to at rest
            line = unit(pts[2] - pts[0])
            pole = pts[1] - pts[0] - line * ((pts[1] - pts[0]) @ line)
            pole = np.array([0, 0, 1.0 if pole[2] > 0 else -1.0])
            side = unit(pole - d * (pole @ d))
            knee = root + d * along + side * np.sqrt(max(l1 * l1 - along * along, 0))
            wrist = root + d * dist
            hinge = V(1, 0, 0)
            for bone, a, b, ra, rb in (("upper", root, knee, pts[0], pts[1]), ("lower", knee, wrist, pts[1], pts[2])):
                m[bone + leg], o[bone + leg] = frame(b - a, hinge) @ frame(rb - ra, hinge).T, a
            m["foot" + leg], o["foot" + leg] = foot, wrist
        out = np.zeros((len(BONES), 3, 4))
        for i, b in enumerate(BONES):
            out[i, :, :3] = m[b]
            out[i, :, 3] = o[b] - m[b] @ j[b]
        return out

    # ---- gaits
    def gait(self, t, stride, stance, lift, order, bob, lean, nod, spread=1.0, tuck=70, sink=0.0, back=0.0):
        """order: when each foot sets down, FL FR BL BR."""
        w = lambda k=1, s=0.0: np.sin((t * k + s) * 2 * np.pi)
        p = {"body": ((0, bob[0] * w(bob[1], bob[2]) - sink, 0), rx(lean * w(1, 0.0) + back)), "chest": rx(-lean * 0.4 * w(1, 0.1)), "neck": rx(nod * w(bob[1], 0.15)), "head": rx(-nod * 0.8 * w(bob[1], 0.2)), "tail": rx(14 * abs(lean) / 6 * w(1, 0.3) + 6 + abs(lean) * 5) @ rz(4 * w(1, 0.6))}
        reach = stride * stance / 2
        for leg, at in zip(("FL", "FR", "BL", "BR"), order):
            pts = self.__dict__["leg" + leg[0]]
            u = (t - at) % 1.0
            if u < stance:
                k = u / stance
                z, y = reach * (1 - 2 * k), 0.0
                bend = 38 * max((k - 0.72) / 0.28, 0) ** 1.5
            else:
                k = (u - stance) / (1 - stance)
                z, y = reach * (2 * (0.4 * k + 0.6 * k * k * (3 - 2 * k)) - 1), lift * np.sin(np.pi * min(k * 1.12, 1)) ** 1.1
                bend = 38 * (1 - step(0, 0.3, k)) + tuck * np.sin(np.pi * k) ** 1.2 - 12 * step(0.7, 1.0, k)
            base = pts[3] * V(1 if leg[1] == "L" else -1, 1, 1) * V(spread, 1, 1)
            low = pts[3][1] * (1 - np.cos(np.radians(max(bend, 0)))) * (u < stance) * 0.4
            p[leg] = (base + V(0, y + low, z), bend)
        return p

    def still(self, t, head=0.0, swing=3.0, sway=0.004, flick=1.0):
        w = lambda k=1, s=0.0: np.sin((t * k + s) * 2 * np.pi)
        return {"body": ((sway * w(), sway * 0.6 * w(2) - 0.004, 0), np.eye(3)), "neck": rx(head + swing * w(1, 0.1)) @ ry(3 * w(1, 0.4)), "head": rx(-head * 0.25 + swing * w(2, 0.3) * 0.5) @ ry(4 * w(1, 0.5)), "tail": rz(8 * flick * w(2)) @ rx(5)}

    def clips(self, walk, run, graze=62.0):
        lie = lambda t: {"body": ((-self.high * 0.62, -(self.high * 0.80), 0), rz(-88))} | {leg: (self.__dict__["leg" + leg[0]][3] * V(1 if leg[1] == "L" else -1, 1, 1) @ rz(-88).T + V(-self.high * 0.35, -self.high * 0.12, 0), 10) for leg in ("FL", "FR", "BL", "BR")} | {"neck": rx(12), "tail": rx(0)}

        def fall(t):
            k = step(0.0, 0.10, t)
            a, b = self.pose({}), self.pose(lie(t))
            return ("mix", a, b, k)
        return {"stand": (40, lambda t: self.still(t)), "graze": (40, lambda t: self.still(t, graze, 2.0)), "walk": (28, walk), "run": (20, run), "fall": (30, fall)}


KINDS = {}
def kind(f):
    KINDS[f.__name__] = f
    return f


def torso(b, line, k=0.10):
    """line: (bone, y, z, radius, flatness)"""
    for (b0, y0, z0, r0, f0), (b1, y1, z1, r1, f1) in zip(line, line[1:]):
        b.limb(b0, (0, y0, z0), (0, y1, z1), r0, r1, COAT, k, (f0, f1))


def strands(points, widths, lift, count, seed=1):
    """A mane or tail: a comb of narrow blades along a line. points: roots; lift: where the tips go from the roots."""
    rng = np.random.default_rng(seed)
    v, f = [], []
    pts = np.array(points, float)
    s = np.linspace(0, 1, len(pts))
    for i in range(count):
        t = (i + rng.random()) / count
        root = np.array([np.interp(t, s, pts[:, k]) for k in range(3)])
        way = np.array([np.interp(t, s, [q[k] for q in lift]) for k in range(3)]) * rng.uniform(0.8, 1.12)
        w = np.interp(t, s, widths) * rng.uniform(0.7, 1.2)
        side = 1 if i % 2 else -1
        out = V(side * 0.035, 0, 0)
        a = len(v)
        d = unit(np.gradient(pts, axis=0)[min(int(t * len(pts)), len(pts) - 1)])
        for k, (q, ww) in enumerate(((0, 1), (0.5, 0.95), (1, 0.15))):
            c = root + way * q + out * (0.4 + q * 1.2) + V(0, 0.02 * (1 - q), 0)
            v += [c - d * w * ww / 2, c + d * w * ww / 2]
        for k in (0, 2):
            f += [(a + k, a + k + 1, a + k + 2), (a + k + 1, a + k + 3, a + k + 2)]
            f += [(a + k, a + k + 2, a + k + 1), (a + k + 1, a + k + 2, a + k + 3)]
    return np.array(v), np.array(f)


@kind
def horse():
    """A sturdy horse of the forest and the steppe, 1.42 m at the withers."""
    b = Beast(0.013)
    torso(b, [("body", 1.12, -0.66, 0.245, 0.92), ("body", 1.13, -0.40, 0.255, 0.98), ("body", 1.09, 0.0, 0.275, 0.98), ("chest", 1.10, 0.34, 0.270, 0.88), ("chest", 1.12, 0.56, 0.225, 0.84)], 0.12)
    b.limb("chest", (0, 1.30, 0.32), (0, 1.33, 0.10), 0.075, 0.05, k=0.12)                       # withers
    b.both("body", (0.10, 1.10, -0.70), (0.13, 0.90, -0.68), 0.155, 0.125, k=0.08)                 # thighs
    b.both("chest", (0.11, 1.12, 0.48), (0.12, 0.92, 0.50), 0.135, 0.095, k=0.08)
    b.limb("neck", (0, 1.22, 0.56), (0, 1.56, 0.92), 0.195, 0.115, k=0.10, flat=(0.72, 0.62))
    b.limb("neck", (0, 1.56, 0.92), (0, 1.66, 1.00), 0.115, 0.100, k=0.05, flat=(0.62, 0.72))
    b.limb("head", (0, 1.63, 1.04), (0, 1.42, 1.30), 0.108, 0.070, k=0.05, flat=(0.80, 0.78))
    b.limb("head", (0, 1.55, 1.03), (0, 1.44, 1.16), 0.085, 0.055, k=0.04, flat=(0.72, 0.7))      # jaw
    b.limb("head", (0, 1.42, 1.30), (0, 1.335, 1.40), 0.070, 0.058, PALE, 0.03, (0.80, 0.92))
    b.both("head", (0.050, 1.72, 1.00), (0.062, 1.84, 1.02), 0.026, 0.006, k=0.012)
    b.legs("F", [(0.13, 0.98, 0.47), (0.135, 0.80, 0.40), (0.135, 0.44, 0.45), (0.135, 0.13, 0.44), (0.135, 0.0, 0.48)], (0.105, 0.075, 0.046, 0.034), hoof=0.058)
    b.legs("B", [(0.13, 1.02, -0.66), (0.135, 0.78, -0.55), (0.135, 0.50, -0.78), (0.135, 0.14, -0.72), (0.135, 0.0, -0.68)], (0.140, 0.095, 0.048, 0.036), hoof=0.058)
    b.joint |= {"body": V(0, 1.10, -0.3), "chest": V(0, 1.12, 0.25), "neck": V(0, 1.22, 0.55), "head": V(0, 1.62, 0.98), "tail": V(0, 1.24, -0.90)}
    b.limb("tail", (0, 1.25, -0.86), (0, 1.17, -0.95), 0.045, 0.035, MANE, 0.03)
    b.high = 1.1
    crest = [(0, 1.74, 1.03), (0, 1.69, 0.88), (0, 1.55, 0.72), (0, 1.42, 0.55), (0, 1.36, 0.40)]
    b.extra += [("mane", "neck", strands(crest, [0.10, 0.12, 0.13, 0.13, 0.10], [(0.05, -0.16, 0.12), (0.13, -0.25, 0.03), (0.14, -0.30, 0.0), (0.13, -0.26, -0.02), (0.10, -0.16, -0.02)], 34), FUR, MANE),
                ("mane", "tail", strands([(0, 1.22, -0.92), (0, 1.16, -0.97), (0, 1.08, -0.99)], [0.10, 0.12, 0.10], [(0.0, -0.78, -0.13), (0.0, -0.72, -0.08), (0.0, -0.62, -0.04)], 18, 4), FUR, MANE)]
    rug = grid_over(lambda x, z: 1.095 + 0.285 * np.sqrt(np.maximum(1 - (x / 0.315) ** 2, 0)), 0.300, (-0.30, 0.26), 12, 5)
    b.extra += [("saddle", "body", rug, CLOTH, TRIM), ("saddle", "body", saddle(), CLOTH, STRAP), ("saddle", "head", bridle(), CLOTH, STRAP)]
    b.extra += [("bard", bone, part, COVER, TRIM) for bone, part in covers()]
    b.strides = (1.7, 3.9)
    b.gaits = lambda: b.clips(lambda t: b.gait(t, b.strides[0], 0.62, 0.13, (0.25, 0.75, 0.0, 0.5), (0.012, 2, 0.1), 1.2, 4.0),
                              lambda t: b.gait(t, b.strides[1], 0.30, 0.34, (0.42, 0.56, 0.0, 0.12), (0.055, 1, 0.62), 6.0, 7.0, tuck=88, sink=0.03))
    return b


def covers():
    """What a horse wears into a great battle: a cover from breast to tail, one on the neck and a plate on its brow."""
    def sheet(rows, both):
        v, f, n = np.concatenate(rows), [], len(rows[0])
        for j in range(len(rows) - 1):
            for i in range(n):
                a, b, c, d = j * n + i, j * n + (i + 1) % n, (j + 1) * n + i, (j + 1) * n + (i + 1) % n
                f += [(a, b, c), (b, d, c)] + ([(a, c, b), (b, c, d)] if both else [])
        return v, np.array(f)
    a = np.arange(36) / 36 * 2 * np.pi                     # 0 is the breast
    z = -0.085 + 0.925 * np.cos(a)
    x = 0.335 * np.sign(np.sin(a)) * np.abs(np.sin(a)) ** 0.55
    ahead = step(0.35, 0.95, np.cos(a))
    spine = 1.395 + 0.03 * np.exp(-((z - 0.2) / 0.16) ** 2) - 0.10 * step(0.55, 0.95, np.abs(np.cos(a)))
    rows = [np.column_stack([x * q, spine - 0.27 * (1 - np.sqrt(1 - (q * 0.97) ** 2)), z]) for q in (0.0, 0.45, 0.80, 1.0)]
    low = 0.60 + 0.30 * ahead
    fold = 0.016 * np.sin(a * 13)
    hang = [rows[-1]]
    for k in (0.33, 0.66, 1.0):
        hang.append(np.column_stack([x * (1 + 0.13 * k) + fold * k * np.sin(a) * 1.6, rows[-1][:, 1] + (low - rows[-1][:, 1]) * k, z + (0.05 * np.cos(a) + fold * np.cos(a)) * k]))
    t = np.arange(12) / 12 * 2 * np.pi
    ring = lambda p, r, wide: np.column_stack([np.cos(t) * r * wide, p[1] + np.sin(t) * r * 0.80, p[2] - np.sin(t) * r * 0.62])
    neck = [ring((0, 1.13, 0.62), 0.300, 0.86), ring((0, 1.26, 0.65), 0.235, 0.84), ring((0, 1.40, 0.78), 0.190, 0.80), ring((0, 1.55, 0.92), 0.150, 0.80), ring((0, 1.64, 0.98), 0.130, 0.84)]
    brow = [np.array([(s * w, y + 0.012, z + 0.012) for s in (-1, -0.45, 0.45, 1)]) + [(0, -0.012, -0.03), (0, 0.016, 0.012), (0, 0.016, 0.012), (0, -0.012, -0.03)] for w, y, z in ((0.050, 1.765, 1.055), (0.078, 1.70, 1.125), (0.060, 1.56, 1.235), (0.050, 1.455, 1.335))]
    plate = np.concatenate(brow)
    quads = [(j * 4 + i, j * 4 + i + 1, j * 4 + i + 4, j * 4 + i + 5) for j in range(3) for i in range(3)]
    return [("body", sheet(rows, False)), ("body", sheet(hang, True)), ("neck", sheet(neck, False)), ("head", (plate, np.array([q for a, b, c, d in quads for q in ((a, c, b), (b, c, d), (a, b, c), (b, d, c))])))]


def grid_over(top, half, zs, nx, nz):
    """A cloth lying over a back."""
    xs = np.sin(np.linspace(-1, 1, nx) * np.pi / 2 * 0.98) * half
    v = np.array([(x, top(x, z) + (-0.16 if abs(i - (nx - 1) / 2) > nx / 2 - 1 else 0) * 0.6, z) for z in np.linspace(*zs, nz) for i, x in enumerate(xs)])
    f = []
    for j in range(nz - 1):
        for i in range(nx - 1):
            a = j * nx + i
            f += [(a, a + 1, a + nx), (a + 1, a + nx + 1, a + nx), (a, a + nx, a + 1), (a + 1, a + nx, a + nx + 1)]
    return v, np.array(f)


def join(*parts):
    v, f, at = [], [], 0
    for pv, pf in parts:
        v.append(pv)
        f.append(np.asarray(pf) + at)
        at += len(pv)
    return np.concatenate(v), np.concatenate(f)


def saddle():
    seat = grid_over(lambda x, z: 1.12 + 0.285 * np.sqrt(np.maximum(1 - (x / 0.30) ** 2, 0)) + 0.55 * (z + 0.03) ** 2 + (0.10 * max(z - 0.10, 0) + 0.12 * max(-z - 0.14, 0)) * 3, 0.17, (-0.25, 0.20), 9, 7)
    straps = [bar((s * 0.29, 1.20, 0.05), (s * 0.355, 0.70, 0.06), 0.010, 0.010, 4) for s in (-1, 1)]
    irons = [bar((s * 0.355, 0.70, 0.0), (s * 0.355, 0.62, 0.05), 0.012, 0.012, 4) for s in (-1, 1)] + [bar((s * 0.355, 0.62, 0.02), (s * 0.355, 0.62, 0.12), 0.016, 0.016, 4) for s in (-1, 1)]
    girth = [bar((s * 0.285, 1.05, 0.08), (0, 0.808, 0.08), 0.018, 0.018, 4) for s in (-1, 1)]
    return join(seat, *straps, *irons, *girth)


def bridle():
    r = [bar((s * 0.072, 1.72, 1.03), (s * 0.066, 1.42, 1.27), 0.008, 0.008, 4) for s in (-1, 1)]
    r += [bar((-0.066, 1.49, 1.30), (0.066, 1.49, 1.30), 0.009, 0.009, 4), bar((-0.078, 1.70, 1.10), (0.078, 1.70, 1.10), 0.009, 0.009, 4)]
    r += [bar((s * 0.062, 1.40, 1.30), (s * 0.10, 1.40, 0.72), 0.006, 0.006, 4) for s in (-1, 1)] + [bar((s * 0.10, 1.40, 0.72), (s * 0.03, 1.55, 0.34), 0.006, 0.006, 4) for s in (-1, 1)]
    return join(*r)


@kind
def elk():
    """A bull elk: long legs, high shoulders, a heavy nose, broad palms."""
    b = Beast(0.015)
    torso(b, [("body", 1.42, -0.72, 0.225, 0.86), ("body", 1.44, -0.40, 0.265, 0.92), ("body", 1.42, 0.0, 0.305, 0.90), ("chest", 1.47, 0.38, 0.315, 0.82), ("chest", 1.44, 0.62, 0.240, 0.80)], 0.13)
    b.limb("chest", (0, 1.80, 0.40), (0, 1.66, 0.08), 0.120, 0.07, k=0.16)                        # the hump
    b.both("body", (0.10, 1.40, -0.74), (0.13, 1.16, -0.72), 0.150, 0.120, k=0.08)
    b.both("chest", (0.12, 1.46, 0.52), (0.13, 1.20, 0.54), 0.150, 0.105, k=0.08)
    b.limb("neck", (0, 1.58, 0.64), (0, 1.80, 1.00), 0.205, 0.145, MANE, 0.12, (0.80, 0.72))
    b.limb("head", (0, 1.86, 1.06), (0, 1.62, 1.42), 0.128, 0.098, k=0.06, flat=(0.80, 0.80))
    b.limb("head", (0, 1.62, 1.42), (0, 1.49, 1.58), 0.104, 0.098, PALE, 0.05, (0.80, 0.86))        # the hanging lip
    b.limb("neck", (0, 1.66, 1.08), (0, 1.40, 1.08), 0.070, 0.022, MANE, 0.05, (0.6, 0.6))          # the bell
    b.both("head", (0.085, 1.94, 1.00), (0.205, 2.02, 0.92), 0.045, 0.012, k=0.02)
    b.legs("F", [(0.14, 1.30, 0.52), (0.15, 1.10, 0.45), (0.15, 0.62, 0.52), (0.15, 0.16, 0.50), (0.15, 0.0, 0.55)], (0.110, 0.080, 0.050, 0.036), PALE, hoof=0.055)
    b.legs("B", [(0.14, 1.34, -0.70), (0.15, 1.06, -0.58), (0.15, 0.70, -0.86), (0.15, 0.17, -0.78), (0.15, 0.0, -0.73)], (0.140, 0.095, 0.050, 0.038), PALE, hoof=0.055)
    b.limb("tail", (0, 1.54, -0.93), (0, 1.44, -0.99), 0.035, 0.02, k=0.03)
    b.joint |= {"body": V(0, 1.42, -0.3), "chest": V(0, 1.45, 0.3), "neck": V(0, 1.60, 0.66), "head": V(0, 1.84, 1.02), "tail": V(0, 1.54, -0.93)}
    b.high = 1.45
    for s in (1, -1):
        m = lambda x, y, z: (s * x, y, z)
        palm = []
        root, mid, end = m(0.09, 1.97, 1.06), m(0.36, 2.02, 1.04), m(0.78, 2.32, 0.86)
        palm += [bar(root, mid, 0.034, 0.038, 7), bar(mid, m(0.58, 2.16, 0.95), 0.045, 0.125, 7, 0.36), bar(m(0.58, 2.16, 0.95), end, 0.125, 0.085, 7, 0.32)]
        for i in range(7):
            k = i / 6
            a = V(*m(0.42 + 0.38 * k, 2.10 + 0.24 * k, 1.02 - 0.17 * k))
            d = V(s * (0.05 + 0.24 * k), 0.24 + 0.04 * np.sin(k * 6), 0.15 - 0.17 * k)
            palm.append(bar(a - d * 0.1, a + d * (0.9 + 0.2 * np.sin(k * 9)), 0.030, 0.006, 5))
        palm += [bar(mid, V(*mid) + V(s * 0.05, 0.10, 0.26), 0.030, 0.006, 5), bar(mid, V(*mid) + V(s * 0.17, 0.05, 0.22), 0.028, 0.006, 5)]
        b.extra.append(("horns", "head", join(*palm), LOG, HORN))
    collar = join(*[bar(V(0.27 * np.cos(a), 1.50 + 0.36 * np.sin(a), 0.70 + 0.06 * np.sin(a)), V(0.27 * np.cos(a + 0.42), 1.50 + 0.36 * np.sin(a + 0.42), 0.70 + 0.06 * np.sin(a + 0.42)), 0.045, 0.045, 6) for a in np.arange(15) * 2 * np.pi / 15])
    traces = join(*[bar((s * 0.30, 1.34, 0.70), (s * 0.34, 1.10, -1.35), 0.014, 0.014, 4) for s in (-1, 1)], bar((-0.31, 1.52, -0.06), (0.31, 1.52, -0.06), 0.02, 0.02, 4))
    b.extra += [("collar", "chest", collar, CLOTH, TRIM), ("collar", "body", traces, CLOTH, STRAP)]
    b.strides = (2.1, 3.6)
    b.gaits = lambda: b.clips(lambda t: b.gait(t, b.strides[0], 0.62, 0.20, (0.25, 0.75, 0.0, 0.5), (0.014, 2, 0.1), 1.0, 3.5),
                              lambda t: b.gait(t, b.strides[1], 0.36, 0.36, (0.5, 0.0, 0.0, 0.5), (0.05, 2, 0.3), 2.0, 4.0, tuck=78), 74)
    return b


@kind
def camel():
    """A camel of the steppe with two humps, as the caravans from the Volga bring them."""
    b = Beast(0.016)
    torso(b, [("body", 1.48, -0.60, 0.225, 0.92), ("body", 1.45, -0.30, 0.285, 0.98), ("body", 1.40, 0.05, 0.315, 0.96), ("chest", 1.42, 0.36, 0.300, 0.88), ("chest", 1.42, 0.58, 0.225, 0.84)], 0.13)
    for bone, z in (("body", -0.36), ("chest", 0.26)):
        b.limb(bone, (0, 1.66, z), (0, 1.90, z - 0.01), 0.195, 0.095, k=0.12, flat=(0.80, 0.62))
        b.limb(bone, (0, 1.92, z - 0.01), (0, 2.02, z - 0.02), 0.088, 0.055, MANE, 0.06, (0.62, 0.6))
    b.both("body", (0.11, 1.42, -0.62), (0.13, 1.18, -0.58), 0.150, 0.120, k=0.08)
    b.both("chest", (0.12, 1.40, 0.50), (0.13, 1.16, 0.50), 0.145, 0.105, k=0.08)
    b.limb("neck", (0, 1.44, 0.66), (0, 1.34, 0.98), 0.175, 0.125, k=0.10, flat=(0.80, 0.74))
    b.limb("neck", (0, 1.34, 0.98), (0, 1.58, 1.28), 0.125, 0.098, k=0.08, flat=(0.74, 0.76))
    b.limb("neck", (0, 1.58, 1.28), (0, 1.96, 1.40), 0.098, 0.084, k=0.06, flat=(0.76, 0.84))
    b.limb("neck", (0, 1.22, 0.92), (0, 1.44, 1.28), 0.060, 0.040, MANE, 0.06, (0.6, 0.6))           # the beard below the neck
    b.limb("head", (0, 2.00, 1.42), (0, 1.90, 1.66), 0.098, 0.064, k=0.05, flat=(0.80, 0.84))
    b.limb("head", (0, 1.90, 1.66), (0, 1.84, 1.76), 0.066, 0.056, PALE, 0.03, (0.84, 0.90))
    b.limb("head", (0, 2.07, 1.38), (0, 2.09, 1.46), 0.060, 0.040, MANE, 0.05, (0.8, 0.8))
    b.both("head", (0.070, 2.06, 1.38), (0.100, 2.12, 1.35), 0.026, 0.010, k=0.014)
    b.legs("F", [(0.14, 1.26, 0.50), (0.15, 1.02, 0.44), (0.15, 0.56, 0.50), (0.15, 0.15, 0.49), (0.15, 0.0, 0.54)], (0.105, 0.078, 0.056, 0.038), hoof=0.072)
    b.legs("B", [(0.14, 1.36, -0.60), (0.15, 1.02, -0.48), (0.15, 0.62, -0.74), (0.15, 0.16, -0.68), (0.15, 0.0, -0.63)], (0.135, 0.090, 0.054, 0.040), hoof=0.070)
    b.limb("tail", (0, 1.50, -0.82), (0, 1.02, -0.90), 0.030, 0.020, k=0.03)
    b.limb("tail", (0, 1.02, -0.90), (0, 0.90, -0.91), 0.030, 0.020, MANE, 0.03)
    b.joint |= {"body": V(0, 1.44, -0.3), "chest": V(0, 1.42, 0.28), "neck": V(0, 1.42, 0.68), "head": V(0, 1.98, 1.40), "tail": V(0, 1.50, -0.80)}
    b.high, b.fur = 1.5, 0.006
    rug = grid_over(lambda x, z: 1.45 + 0.285 * np.sqrt(np.maximum(1 - (x / 0.36) ** 2, 0)), 0.345, (-0.22, 0.14), 12, 4)
    bales = [bar((s * 0.45, 1.14, -0.40), (s * 0.45, 1.14, 0.34), 0.165, 0.165, 10, 1.15) for s in (-1, 1)]
    ropes = [bar((s * 0.35, 1.52, z), (s * 0.66, 1.10, z), 0.012, 0.012, 4) for s in (-1, 1) for z in (-0.22, 0.14)] + [bar((-0.36, 1.53, z), (0.36, 1.53, z), 0.016, 0.016, 4) for z in (-0.06, 0.02)] + [bar((s * 0.075, 1.97, 1.60), (s * 0.03, 1.60, 1.02), 0.007, 0.007, 4) for s in (-1, 1)]
    b.extra += [("collar", "body", rug, CLOTH, TRIM), ("collar", "body", join(*bales), CLOTH, PALE), ("collar", "body", join(*ropes), CLOTH, STRAP)]
    b.strides = (2.1, 3.9)
    b.gaits = lambda: b.clips(lambda t: b.gait(t, b.strides[0], 0.64, 0.17, (0.08, 0.58, 0.0, 0.5), (0.020, 2, 0.1), 1.0, 5.0),
                              lambda t: b.gait(t, b.strides[1], 0.34, 0.34, (0.10, 0.60, 0.0, 0.5), (0.06, 2, 0.3), 3.0, 6.0, tuck=70), 70)
    return b


def dogkind(h, coat_len, tail_up, ears, snout, scale, name):
    b = Beast(h)
    s = scale
    p = lambda *a: tuple(q * s for q in a)
    torso(b, [("body", 0.60 * s, -0.34 * s, 0.118 * s, 0.90), ("body", 0.60 * s, -0.12 * s, 0.128 * s, 0.92), ("chest", 0.58 * s, 0.14 * s, 0.158 * s, 0.88), ("chest", 0.60 * s, 0.30 * s, 0.142 * s, 0.88)], 0.06 * s)
    b.limb("chest", p(0, 0.50, 0.30), p(0, 0.46, 0.16), 0.070 * s, 0.050 * s, PALE, 0.07 * s)            # the ruff on the breast
    b.limb("chest", p(0, 0.68, 0.22), p(0, 0.70, 0.05), 0.075 * s, 0.05 * s, MANE, 0.06 * s)
    b.both("body", p(0.055, 0.58, -0.36), p(0.075, 0.44, -0.34), 0.078 * s, 0.055 * s, k=0.04 * s)
    b.limb("neck", p(0, 0.64, 0.30), p(0, 0.77, 0.46), 0.150 * s, 0.108 * s, MANE, 0.06 * s, (0.90, 0.90))
    b.limb("head", p(0, 0.79, 0.50), p(0, 0.77, 0.60), 0.088 * s, 0.062 * s, k=0.04 * s)
    b.limb("head", p(0, 0.765, 0.60), p(0, 0.735, (0.60 + snout)), 0.050 * s, 0.030 * s, PALE, 0.03 * s)
    b.limb("head", p(0, 0.745, 0.60 + snout), p(0, 0.748, 0.615 + snout), 0.018 * s, 0.014 * s, HOOF, 0.006 * s)
    for a, c in ears:
        b.both("head", p(*a), p(*c), 0.032 * s, 0.008 * s, k=0.012 * s, flat=(1.0, 1.0))
    b.legs("F", [p(0.075, 0.52, 0.25), p(0.078, 0.40, 0.20), p(0.078, 0.20, 0.24), p(0.078, 0.055, 0.235), p(0.078, 0.0, 0.265)], [q * s for q in (0.062, 0.040, 0.026, 0.022)], hoof=0.030 * s, k=0.02 * s)
    b.legs("B", [p(0.070, 0.54, -0.34), p(0.080, 0.38, -0.27), p(0.080, 0.24, -0.42), p(0.080, 0.055, -0.37), p(0.080, 0.0, -0.34)], [q * s for q in (0.075, 0.048, 0.026, 0.022)], hoof=0.030 * s, k=0.02 * s)
    if tail_up:
        b.limb("tail", p(0, 0.66, -0.43), p(0, 0.82, -0.50), 0.035 * s, 0.045 * s, MANE, 0.02 * s)
        b.limb("tail", p(0, 0.82, -0.50), p(0.04, 0.84, -0.36), 0.045 * s, 0.022 * s, PALE, 0.02 * s)
    else:
        b.limb("tail", p(0, 0.64, -0.43), p(0, 0.50, -0.58), 0.044 * s, 0.066 * s, MANE, 0.02 * s)
        b.limb("tail", p(0, 0.50, -0.58), p(0, 0.33, -0.64), 0.066 * s, 0.022 * s, MANE, 0.02 * s)
    b.joint |= {"body": V(*p(0, 0.60, -0.1)), "chest": V(*p(0, 0.60, 0.12)), "neck": V(*p(0, 0.64, 0.30)), "head": V(*p(0, 0.78, 0.48)), "tail": V(*p(0, 0.65, -0.42))}
    b.high, b.fur = 0.58 * s, 0.0045 * s
    b.strides = (0.95 * s, 2.0 * s)
    b.gaits = lambda: b.clips(lambda t: b.gait(t, b.strides[0], 0.60, 0.09 * s, (0.25, 0.75, 0.0, 0.5), (0.008 * s, 2, 0.1), 1.2, 3.0, tuck=60),
                              lambda t: b.gait(t, b.strides[1], 0.26, 0.15 * s, (0.50, 0.60, 0.0, 0.10), (0.05 * s, 1, 0.6), 9.0, 6.0, tuck=70, sink=0.02 * s), 38)
    return b


@kind
def wolf():
    return dogkind(0.007, 0.008, False, [((0.045, 0.86, 0.485), (0.060, 0.955, 0.480))], 0.155, 1.12, "wolf")


@kind
def dog():
    """The spitz of the north."""
    return dogkind(0.006, 0.008, True, [((0.045, 0.86, 0.485), (0.056, 0.940, 0.490))], 0.115, 0.82, "dog")


@kind
def cow():
    b = Beast(0.013)
    torso(b, [("body", 1.02, -0.66, 0.235, 0.94), ("body", 1.00, -0.35, 0.275, 1.00), ("body", 0.95, 0.0, 0.310, 1.02), ("chest", 0.98, 0.36, 0.285, 0.90), ("chest", 0.99, 0.58, 0.220, 0.86)], 0.12)
    b.limb("body", (0, 1.21, -0.80), (0, 1.24, 0.30), 0.045, 0.055, k=0.12)                       # the spine
    b.both("body", (0.10, 1.00, -0.72), (0.13, 0.80, -0.70), 0.150, 0.115, k=0.08)
    b.both("chest", (0.12, 0.98, 0.48), (0.13, 0.80, 0.50), 0.140, 0.095, k=0.08)
    b.limb("neck", (0, 1.08, 0.60), (0, 1.17, 0.92), 0.180, 0.125, k=0.10, flat=(0.70, 0.78))
    b.limb("neck", (0, 0.92, 0.62), (0, 1.02, 0.90), 0.080, 0.045, k=0.08, flat=(0.5, 0.5))       # dewlap
    b.limb("head", (0, 1.19, 0.98), (0, 1.00, 1.26), 0.122, 0.082, k=0.05, flat=(0.92, 0.86))
    b.limb("head", (0, 1.00, 1.26), (0, 0.955, 1.33), 0.084, 0.072, PALE, 0.03, (0.88, 0.96))
    b.both("head", (0.105, 1.20, 0.95), (0.235, 1.165, 0.92), 0.040, 0.018, k=0.02)
    b.limb("body", (0, 0.72, -0.42), (0, 0.66, -0.46), 0.110, 0.080, PALE, 0.05)                    # udder
    b.legs("F", [(0.14, 0.86, 0.48), (0.15, 0.68, 0.42), (0.15, 0.37, 0.47), (0.15, 0.11, 0.46), (0.15, 0.0, 0.49)], (0.105, 0.075, 0.050, 0.038), hoof=0.055)
    b.legs("B", [(0.14, 0.92, -0.70), (0.15, 0.68, -0.60), (0.15, 0.44, -0.80), (0.15, 0.12, -0.74), (0.15, 0.0, -0.71)], (0.135, 0.090, 0.050, 0.040), hoof=0.055)
    b.limb("tail", (0, 1.18, -0.88), (0, 0.62, -0.95), 0.024, 0.016, k=0.02)
    b.limb("tail", (0, 0.62, -0.95), (0, 0.44, -0.95), 0.030, 0.022, MANE, 0.02)
    b.joint |= {"body": V(0, 1.0, -0.3), "chest": V(0, 1.0, 0.25), "neck": V(0, 1.06, 0.58), "head": V(0, 1.18, 0.94), "tail": V(0, 1.18, -0.88)}
    b.high = 1.0
    for s in (1, -1):
        pts = [V(s * 0.085, 1.295, 0.97), V(s * 0.20, 1.33, 0.99), V(s * 0.275, 1.40, 1.05), V(s * 0.27, 1.49, 1.09)]
        b.extra.append(("horns", "head", join(*[bar(p, q, r, r * 0.66, 7) for p, q, r in zip(pts, pts[1:], (0.030, 0.022, 0.014))]), LOG, HORN))
    b.strides = (1.35, 2.4)
    b.gaits = lambda: b.clips(lambda t: b.gait(t, b.strides[0], 0.66, 0.10, (0.25, 0.75, 0.0, 0.5), (0.008, 2, 0.1), 0.7, 3.0, tuck=45),
                              lambda t: b.gait(t, b.strides[1], 0.40, 0.20, (0.5, 0.0, 0.0, 0.5), (0.03, 2, 0.3), 2.0, 4.0), 66)
    return b


@kind
def sheep():
    b = Beast(0.008)
    torso(b, [("body", 0.56, -0.28, 0.185, 0.92), ("body", 0.565, -0.05, 0.205, 0.94), ("chest", 0.56, 0.20, 0.190, 0.90)], 0.06)
    for i in range(46):                                                                              # curls
        a, z = i * 2.39996, -0.42 + 0.76 * (i + 0.5) / 46
        r = 0.185 * np.sqrt(max(1 - ((z + 0.04) / 0.50) ** 2, 0.1))
        c = (np.cos(a) * r * 0.92, 0.565 + np.sin(a) * r, z)
        b.limb("chest" if z > 0.08 else "body", c, c, 0.050, 0.050, k=0.035)
    b.limb("neck", (0, 0.62, 0.30), (0, 0.76, 0.42), 0.115, 0.085, k=0.05)
    b.limb("head", (0, 0.80, 0.46), (0, 0.70, 0.60), 0.066, 0.040, PALE, 0.03, (0.85, 0.85))
    b.limb("head", (0, 0.85, 0.42), (0, 0.85, 0.42), 0.062, 0.062, k=0.03)
    b.both("head", (0.055, 0.82, 0.43), (0.135, 0.79, 0.42), 0.022, 0.010, PALE, 0.012)
    b.legs("F", [(0.085, 0.46, 0.21), (0.088, 0.36, 0.18), (0.088, 0.20, 0.205), (0.088, 0.06, 0.20), (0.088, 0.0, 0.22)], (0.060, 0.036, 0.022, 0.018), PALE, hoof=0.026, k=0.02)
    b.legs("B", [(0.085, 0.48, -0.30), (0.088, 0.36, -0.25), (0.088, 0.23, -0.34), (0.088, 0.06, -0.31), (0.088, 0.0, -0.295)], (0.070, 0.044, 0.022, 0.018), PALE, hoof=0.026, k=0.02)
    b.limb("tail", (0, 0.62, -0.46), (0, 0.46, -0.50), 0.036, 0.026, k=0.02)
    b.joint |= {"body": V(0, 0.56, -0.1), "chest": V(0, 0.56, 0.12), "neck": V(0, 0.62, 0.30), "head": V(0, 0.78, 0.44), "tail": V(0, 0.62, -0.46)}
    b.high = 0.56
    for s in (1, -1):
        c = [V(s * (0.045 + 0.055 * np.sin(q * 0.5) + 0.018 * q), 0.90 - 0.075 * (1 - np.cos(q)), 0.42 - 0.075 * np.sin(q)) for q in np.linspace(0, 4.4, 9)]
        b.extra.append(("horns", "head", join(*[bar(p, q, 0.024 * (1 - i / 9.5), 0.024 * (1 - (i + 1) / 9.5), 6) for i, (p, q) in enumerate(zip(c, c[1:]))]), LOG, HORN))
    b.strides = (0.75, 1.3)
    b.gaits = lambda: b.clips(lambda t: b.gait(t, b.strides[0], 0.62, 0.06, (0.25, 0.75, 0.0, 0.5), (0.006, 2, 0.1), 0.8, 3.0, tuck=45), lambda t: b.gait(t, b.strides[1], 0.34, 0.12, (0.45, 0.55, 0.0, 0.1), (0.04, 1, 0.6), 7.0, 5.0), 72)
    return b


@kind
def pig():
    """Half a wild boar: long snout, bristles on the back."""
    b = Beast(0.009)
    torso(b, [("body", 0.52, -0.36, 0.165, 0.90), ("body", 0.50, -0.05, 0.195, 0.92), ("chest", 0.52, 0.24, 0.185, 0.84), ("chest", 0.52, 0.38, 0.150, 0.84)], 0.07)
    b.limb("body", (0, 0.68, -0.25), (0, 0.72, 0.30), 0.030, 0.045, MANE, 0.05)
    b.limb("neck", (0, 0.54, 0.40), (0, 0.52, 0.54), 0.145, 0.110, k=0.06)
    b.limb("head", (0, 0.53, 0.56), (0, 0.40, 0.80), 0.105, 0.046, k=0.04)
    b.limb("head", (0, 0.40, 0.80), (0, 0.385, 0.83), 0.044, 0.042, PALE, 0.012)
    b.both("head", (0.065, 0.63, 0.55), (0.110, 0.70, 0.62), 0.036, 0.010, k=0.015)
    b.both("body", (0.07, 0.50, -0.38), (0.09, 0.36, -0.37), 0.110, 0.075, k=0.05)
    b.legs("F", [(0.09, 0.42, 0.29), (0.095, 0.30, 0.26), (0.095, 0.16, 0.285), (0.095, 0.05, 0.28), (0.095, 0.0, 0.295)], (0.075, 0.045, 0.028, 0.022), hoof=0.028, k=0.02)
    b.legs("B", [(0.09, 0.44, -0.37), (0.095, 0.30, -0.32), (0.095, 0.19, -0.42), (0.095, 0.05, -0.38), (0.095, 0.0, -0.365)], (0.095, 0.055, 0.028, 0.022), hoof=0.028, k=0.02)
    b.limb("tail", (0, 0.58, -0.52), (0.02, 0.44, -0.55), 0.014, 0.010, k=0.012)
    b.joint |= {"body": V(0, 0.52, -0.1), "chest": V(0, 0.52, 0.18), "neck": V(0, 0.54, 0.38), "head": V(0, 0.53, 0.54), "tail": V(0, 0.58, -0.52)}
    b.high = 0.5
    b.strides = (0.70, 1.2)
    b.gaits = lambda: b.clips(lambda t: b.gait(t, b.strides[0], 0.62, 0.06, (0.25, 0.75, 0.0, 0.5), (0.006, 2, 0.1), 0.8, 2.5, tuck=45), lambda t: b.gait(t, b.strides[1], 0.36, 0.10, (0.45, 0.55, 0.0, 0.1), (0.03, 1, 0.6), 6.0, 4.0), 34)
    return b


@kind
def mammoth():
    """Three metres at the shoulder, a dome on the head, a back that slopes away, and hair down to the knees."""
    b = Beast(0.030)
    b.fur = 0.008
    torso(b, [("body", 1.70, -1.20, 0.47, 0.90), ("body", 1.78, -0.70, 0.64, 0.94), ("body", 1.84, -0.05, 0.75, 0.94), ("chest", 1.96, 0.55, 0.77, 0.90), ("chest", 1.98, 0.95, 0.60, 0.88)], 0.28)
    b.limb("chest", (0, 2.50, 0.62), (0, 2.28, -0.05), 0.40, 0.30, MANE, 0.34)                         # the hump
    b.limb("neck", (0, 2.28, 1.05), (0, 2.46, 1.42), 0.52, 0.46, k=0.20, flat=(0.86, 0.86))
    b.limb("head", (0, 2.52, 1.66), (0, 2.28, 1.92), 0.45, 0.40, k=0.16, flat=(0.92, 0.84))
    b.limb("head", (0, 2.92, 1.58), (0, 2.72, 1.66), 0.27, 0.34, MANE, 0.16, (0.95, 0.95))              # the dome
    b.limb("head", (0, 2.22, 1.98), (0, 1.72, 2.20), 0.33, 0.215, k=0.10, flat=(0.92, 0.95))
    b.limb("head", (0, 1.72, 2.20), (0, 1.12, 2.30), 0.215, 0.155, k=0.06)
    b.limb("head", (0, 1.12, 2.30), (0, 0.62, 2.26), 0.155, 0.115, k=0.05)
    b.limb("head", (0, 0.62, 2.26), (0, 0.40, 2.40), 0.115, 0.090, PALE, 0.04)
    b.limb("head", (0, 0.40, 2.40), (0, 0.44, 2.56), 0.090, 0.070, PALE, 0.03)
    b.limb("head", (0, 1.98, 1.72), (0, 1.66, 1.98), 0.22, 0.12, k=0.10, flat=(0.9, 0.7))              # the lower jaw
    b.both("head", (0.40, 2.52, 1.50), (0.50, 2.20, 1.42), 0.15, 0.07, MANE, 0.04, (0.45, 0.45))        # small ears against the cold
    b.both("head", (0.20, 2.02, 2.02), (0.25, 1.80, 2.18), 0.16, 0.13, k=0.06)                          # where the tusks come out
    b.both("head", (0.315, 2.44, 1.93), (0.320, 2.44, 1.94), 0.034, 0.034, HOOF, 0.008)
    b.both("body", (0.28, 1.70, -1.05), (0.34, 1.30, -1.05), 0.42, 0.33, k=0.16)
    b.both("chest", (0.32, 1.86, 0.80), (0.36, 1.40, 0.82), 0.40, 0.30, k=0.16)
    b.legs("F", [(0.37, 1.55, 0.82), (0.38, 1.12, 0.76), (0.38, 0.58, 0.80), (0.38, 0.20, 0.79), (0.38, 0.0, 0.84)], (0.28, 0.235, 0.190, 0.195), hoof=0.205, k=0.06)
    b.legs("B", [(0.35, 1.45, -1.02), (0.36, 1.05, -0.92), (0.36, 0.56, -1.06), (0.36, 0.20, -1.02), (0.36, 0.0, -0.97)], (0.30, 0.235, 0.180, 0.185), hoof=0.195, k=0.06)
    b.limb("tail", (0, 1.98, -1.62), (0, 1.50, -1.72), 0.07, 0.05, k=0.05)
    b.joint |= {"body": V(0, 1.75, -0.4), "chest": V(0, 1.95, 0.35), "neck": V(0, 2.28, 1.05), "head": V(0, 2.48, 1.48), "tail": V(0, 1.98, -1.60)}
    b.high = 1.8
    for s in (1, -1):
        c = [V(s * x, y, z) for x, y, z in ((0.25, 1.84, 2.14), (0.34, 1.50, 2.38), (0.50, 1.18, 2.72), (0.62, 1.04, 3.12), (0.62, 1.16, 3.50), (0.48, 1.46, 3.74), (0.28, 1.76, 3.80))]
        r = (0.105, 0.100, 0.092, 0.080, 0.064, 0.044, 0.014)
        b.extra.append(("horns", "head", join(*[bar(p, q, r[i], r[i + 1], 9) for i, (p, q) in enumerate(zip(c, c[1:]))]), LOG, HORN))
        side = [(s * 0.50, 1.86, -1.32), (s * 0.62, 1.74, -0.80), (s * 0.70, 1.72, -0.10), (s * 0.70, 1.76, 0.50), (s * 0.58, 1.84, 1.00)]
        down = [(s * 0.03, -0.85, 0.0), (s * 0.04, -1.02, -0.05), (s * 0.02, -1.10, -0.06), (s * 0.03, -1.12, -0.05), (s * 0.03, -0.98, 0.0)]
        b.extra.append(("mane", "body", strands(side, [0.17, 0.19, 0.20, 0.20, 0.17], down, 44, 3 + s), FUR, MANE))
        b.extra.append(("mane", "body", strands([(x * 0.80, y - 0.30, z) for x, y, z in side], [0.18] * 5, [(x, y * 0.72, z) for x, y, z in down], 26, 9 + s), FUR, MANE))
        b.extra.append(("mane", "head", strands([(s * 0.30, 3.02, 1.52), (s * 0.40, 2.70, 1.62), (s * 0.36, 2.30, 1.86)], [0.15, 0.15, 0.12], [(s * 0.16, -0.44, 0.06), (s * 0.10, -0.60, 0.05), (s * 0.04, -0.62, 0.06)], 16, 20 + s), FUR, MANE))
    b.extra += [("mane", "head", strands([(0, 3.20, 1.42), (0, 3.22, 1.60), (0, 3.02, 1.86)], [0.16, 0.18, 0.15], [(0.10, -0.30, -0.16), (0.22, -0.34, 0.06), (0.16, -0.48, 0.16)], 14, 31), FUR, MANE),
                ("mane", "tail", strands([(0, 1.66, -1.70), (0, 1.50, -1.72)], [0.10, 0.12], [(0, -0.60, -0.06), (0, -0.66, -0.04)], 10, 32), FUR, MANE)]
    rug = grid_over(lambda x, z: 1.90 + 0.80 * np.sqrt(np.maximum(1 - (x / 0.84) ** 2, 0)) + 0.16 * (z + 0.3), 0.80, (-0.75, 0.35), 15, 6)
    straps = join(*[bar((s * 0.70, 2.02, z), (s * 0.20, 1.10, z), 0.035, 0.035, 4) for s in (-1, 1) for z in (-0.55, 0.15)], *[bar((s * 0.74, 1.86, 0.55), (s * 0.66, 1.25, -2.30), 0.030, 0.030, 4) for s in (-1, 1)])
    b.extra += [("collar", "body", rug, CLOTH, TRIM), ("collar", "body", straps, CLOTH, STRAP)]
    b.strides = (2.7, 4.2)
    b.gaits = lambda: b.clips(lambda t: b.gait(t, b.strides[0], 0.68, 0.16, (0.25, 0.75, 0.0, 0.5), (0.022, 2, 0.1), 0.7, 2.0, tuck=34),
                              lambda t: b.gait(t, b.strides[1], 0.52, 0.24, (0.25, 0.75, 0.0, 0.5), (0.045, 2, 0.1), 1.2, 3.0, tuck=44), 22)
    return b


def bird(h, s, body, neck, leg, bill, wing, name):
    """Two legs only: the front pair carries nothing and is hidden inside the body."""
    b = Beast(h)
    y, tilt = leg + body * 0.75, body * 0.5
    b.limb("body", (0, y - tilt * 0.3, -body * 1.1), (0, y + tilt * 0.35, body * 0.75), body * 0.52, body * 0.60, k=0.04 * s)
    b.limb("body", (0, y, -body * 1.1), (0, y + body * 0.10, -body * 2.1), body * 0.40, body * 0.13, MANE, 0.03 * s, (1.0, 1.2))
    b.both("body", (body * 0.42, y + body * 0.12, body * 0.45), (body * 0.30, y + body * 0.05, -body * 1.6), body * 0.30, body * 0.08, wing, 0.02 * s, (0.5, 0.4))
    n0, n1 = V(0, y + tilt * 0.5, body * 0.95), V(0, y + tilt * 0.5 + neck, body * 0.95 + neck * 0.35)
    b.limb("neck", n0, (n0 + n1) / 2 + V(0, 0, neck * 0.10), body * 0.30, body * 0.17, k=0.03 * s)
    b.limb("neck", (n0 + n1) / 2 + V(0, 0, neck * 0.10), n1, body * 0.17, body * 0.17, k=0.02 * s)
    b.limb("head", n1, n1 + V(0, 0, body * 0.12), body * 0.22, body * 0.18, k=0.015 * s)
    b.limb("head", n1 + V(0, -body * 0.04, body * 0.22), n1 + V(0, -body * 0.14, body * 0.22 + bill), body * 0.10, body * 0.035, HORN, 0.006 * s)
    if name == "hen":
        for q in range(4):
            c = n1 + V(0, body * 0.26, body * (0.18 - 0.13 * q))
            b.limb("head", c, c, body * 0.085, body * 0.085, TRIM, 0.004)
    b.legs("B", [(body * 0.32, y - body * 0.25, -body * 0.1), (body * 0.34, leg * 0.70, body * 0.10), (body * 0.34, leg * 0.42, -body * 0.12), (body * 0.34, 0.018 * s, 0.0), (body * 0.34, 0.0, body * 0.22)], tuple(max(body * q, h * 1.25) for q in (0.22, 0.09, 0.05, 0.05)), HORN, hoof=body * 0.07, k=0.01 * s)
    b.legF = [V(body * 0.1, y, 0), V(body * 0.1, y - 0.01, 0.005), V(body * 0.1, y - 0.02, 0), V(body * 0.1, y - 0.03, 0), V(body * 0.1, y - 0.04, 0)]
    for q in ("L", "R"):
        for bone in ("upper", "lower", "foot"):
            b.joint[bone + "F" + q] = V(0, y, 0)
    b.joint |= {"body": V(0, y, 0), "chest": V(0, y, body * 0.6), "neck": n0, "head": n1, "tail": V(0, y, -body)}
    b.high = y
    go = lambda t, L, d, u: {**b.gait(t, L, d, u, (0, 0.5, 0.0, 0.5), (0.004 * s, 2, 0.1), 0.0, 8.0, tuck=50), "FL": (b.legF[3], 0), "FR": (b.legF[3] * V(-1, 1, 1), 0)}
    b.strides = (leg * 2.0, leg * 3.0)
    b.gaits = lambda: {"stand": (40, lambda t: b.still(t, 0, 5, 0.001)), "graze": (40, lambda t: {**b.still(t, 0, 0, 0), "body": ((0, -body * 0.1, 0), rx(16)), "neck": rx((92 if neck < 0.25 else 118) + 12 * max(np.sin(t * 25), 0)), "head": rx(-22)}), "walk": (24, lambda t: go(t, leg * 2.0, 0.62, leg * 0.3)), "run": (16, lambda t: go(t, leg * 3.0, 0.45, leg * 0.4)), "fall": (4, lambda t: b.still(t))}
    return b


@kind
def goose():
    return bird(0.006, 1.0, 0.150, 0.27, 0.17, 0.055, MANE, "goose")


@kind
def hen():
    return bird(0.005, 0.8, 0.105, 0.115, 0.115, 0.030, MANE, "hen")


@kind
def crane():
    """The grey crane with its black plumes; it stands in the reeds from spring to autumn."""
    b = bird(0.007, 1.3, 0.165, 0.46, 0.62, 0.105, MANE, "crane")
    b.limb("tail", (0, 0.76, -0.20), (0, 0.58, -0.40), 0.080, 0.030, MANE, 0.03)
    return b


def write(name, b):
    lods = {"horse": (3200, 760, 200), "elk": (3400, 800, 220), "cow": (3000, 700, 190), "wolf": (2600, 620, 220), "dog": (2000, 460, 180), "sheep": (2400, 460, 180), "pig": (2000, 460, 170), "mammoth": (5200, 1300, 320), "camel": (3200, 760, 220)}.get(name, (1100, 260, 70))
    rows, table = [], {}
    for clip, (frames, pose) in b.gaits().items():
        table[clip] = [len(rows), frames]
        for i in range(frames + 1):
            p = pose(i / frames)
            rows.append(p[1] * (1 - p[3]) + p[2] * p[3] if isinstance(p, tuple) else b.pose(p))
    bones = np.array(rows, np.float32).reshape(len(rows), -1, 4).astype(np.float16)
    head = {"bones": len(BONES), "rows": len(rows), "clips": table, "strides": {"walk": b.strides[0], "run": b.strides[1]}, "pieces": PIECES, "lods": []}
    blob = [bones.tobytes()]
    for lod, (v, f, n, w, c, dark) in enumerate(b.grow(lods)):
        out = np.einsum("ij,ij->i", np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), n[f].sum(1)) < 0
        f = np.where(out[:, None], f[:, ::-1], f)
        V_, N_, A_, B_, F_ = [v], [n], [], [], [f]
        top = np.argsort(-w, 1)[:, :3]
        tw = np.take_along_axis(w, top, 1)
        tw /= tw.sum(1, keepdims=True)
        A_.append(np.column_stack([top, np.zeros(len(v))]))
        B_.append(np.column_stack([np.round(tw[:, :2] * 255), np.round(dark * 255), c * 32 + np.where(c == HOOF, LOG, FUR)]))
        at = len(v)
        for piece, bone, (ev, ef), layer, colour in b.extra:
            if lod == 2 and piece in ("saddle", "collar") and colour == STRAP:
                continue
            if lod and piece == "mane":
                ef = ef.reshape(-1, 8, 3)[::lod + 1].reshape(-1, 3)
            elif lod and len(ef) > 40:
                q = fast_simplification.simplify((ev * 100).astype(np.float32), ef.astype(np.int32), target_count=max(len(ef) // (3 if lod == 1 else 9), 8), agg=7)
                ev, ef = q[0] / 100.0, q[1].astype(int)
            t = ev[ef].reshape(-1, 3)
            fn = np.cross(ev[ef[:, 1]] - ev[ef[:, 0]], ev[ef[:, 2]] - ev[ef[:, 0]])
            en = np.repeat(fn / np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-12), 3, 0)
            if piece == "mane":
                en = np.array([unit(q * V(1, 0, 0) * 3 + V(0, 0.6, 0) + unit(q) * 0.2) for q in t])
            elif piece == "bard":        # cloth is round, not a stone
                same = cKDTree(t).query_ball_point(t, 1e-4)
                en = np.array([unit(sum(en[j] for j in q if en[j] @ en[i] > 0.2)) for i, q in enumerate(same)])
            V_.append(t)
            N_.append(en)
            A_.append(np.tile([[B[bone], 0, 0, PIECES.index(piece)]], (len(t), 1)))
            B_.append(np.tile([[255, 0, 235, colour * 32 + layer]], (len(t), 1)))
            F_.append(np.arange(len(t)).reshape(-1, 3) + at)
            at += len(t)
        U_ = [np.zeros((len(q), 2)) for q in V_]
        firsts = [0] + list(np.cumsum([len(q) for q in V_]))
        whole = [[np.concatenate(q) for q in (V_, N_, U_, A_, B_, F_)]]
        if lod == 2:
            whole.append(plainest([q[:5] + (q[5] - first,) for q, first in zip(zip(V_, N_, U_, A_, B_, F_), firsts)], 0.4))
        for v, n, uv, a, c, f in whole:
            head["lods"].append([len(v), len(f) * 3])
            blob += [v.astype(np.float32).tobytes(), n.astype(np.float32).tobytes(), uv.astype(np.float32).tobytes(), a.astype(np.uint8).tobytes(), c.astype(np.uint8).tobytes(), f[:, [0, 2, 1]].astype(np.int32).tobytes()]
    text = json.dumps(head, separators=(",", ":")).encode()
    path = OUT / (name + ".fig")
    path.write_bytes(gzip.compress(struct.pack("<I", len(text)) + text + b"".join(blob), 9, mtime=0))
    print(path.name, "%.0f KB" % (path.stat().st_size / 1024), "triangles", [q[1] // 3 for q in head["lods"]], "rows", len(rows))


if __name__ == "__main__":
    for name in sys.argv[1:] or list(KINDS):
        write(name, KINDS[name]())
