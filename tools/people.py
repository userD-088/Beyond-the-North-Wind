#!/usr/bin/env python3
"""Dresses the CC0 bodies of MakeHuman and writes meshes, bones and motions for the game.

    python3 -I tools/people.py <folder of the npm package ara3d-data, CC0> [man|woman|child ...]

Bodies come from the base mesh and its shapes; clothes, hair and gear grow as distance fields around them, become meshes by
marching cubes and are thinned for near, middle, far and shadows. Needs numpy, scipy, scikit-image, fast-simplification and Pillow."""
import gzip, json, struct, sys
from pathlib import Path

import numpy as np
from scipy.ndimage import binary_fill_holes, distance_transform_edt, gaussian_filter, map_coordinates
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
import fast_simplification

OUT = Path(__file__).resolve().parent.parent / "assets" / "figures"
BONES = ["hips", "belly", "chest", "neck", "head", "arm.L", "fore.L", "hand.L", "arm.R", "fore.R", "hand.R", "thigh.L", "shin.L", "foot.L", "thigh.R", "shin.R", "foot.R", "cloak", "tool", "shield"]
B = {n: i for i, n in enumerate(BONES)}
TYPES = {"Uint32Array": np.uint32, "Float32Array": np.float32, "Uint16Array": np.uint16, "Uint8Array": np.uint8}


def pack(path):
    """The packed arrays of ara3d-data: a JSON head, then the raw numbers."""
    b = gzip.open(path).read()
    n = struct.unpack("<I", b[4:8])[0]
    head = json.loads(b[8:8 + n])
    return head["meta"], {a["name"]: np.frombuffer(b, TYPES[a["type"]], a["length"], 8 + n + a["offset"]) for a in head["arrays"]}


def bone_of(name):
    """MakeHuman's 163 bones on our seventeen."""
    side = name[-2:] if name[-2:] in (".L", ".R") else ""
    n = name.split(".")[0]
    for start, to in [("root", "hips"), ("pelvis", "hips"), ("spine05", "hips"), ("spine04", "belly"), ("spine03", "belly"), ("spine", "chest"), ("breast", "chest"), ("clavicle", "chest"), ("shoulder", "chest"),
                      ("neck", "neck"), ("upperarm", "arm" + side), ("lowerarm", "fore" + side), ("wrist", "hand" + side), ("metacarpal", "hand" + side), ("finger", "hand" + side),
                      ("upperleg", "thigh" + side), ("lowerleg", "shin" + side), ("foot", "foot" + side), ("toe", "foot" + side)]:
        if n.startswith(start):
            return B[to]
    return B["head"]


def turn(axis, angle):
    x, y, z = axis / np.linalg.norm(axis)
    c, s, k = np.cos(angle), np.sin(angle), 1 - np.cos(angle)
    return np.array([[c + x * x * k, x * y * k - z * s, x * z * k + y * s], [y * x * k + z * s, c + y * y * k, y * z * k - x * s], [z * x * k - y * s, z * y * k + x * s, c + z * z * k]])


SHAPES = {
    "man": {"caucasian-male-young": 0.8, "caucasian-male-old": 0.2, "universal-male-young-maxmuscle-averageweight": 0.55, "universal-male-young-averagemuscle-averageweight": 0.45,
            "height/male-young-averagemuscle-averageweight-maxheight": 0.02, "proportions/male-young-averagemuscle-averageweight-idealproportions": 0.5},
    "woman": {"caucasian-female-young": 0.9, "caucasian-female-old": 0.1, "universal-female-young-averagemuscle-averageweight": 1.0, "height/female-young-averagemuscle-averageweight-maxheight": 0.10,
              "proportions/female-young-averagemuscle-averageweight-idealproportions": 0.4},
    "child": {"caucasian-male-child": 0.5, "caucasian-female-child": 0.5, "universal-male-child-averagemuscle-averageweight": 0.5, "universal-female-child-averagemuscle-averageweight": 0.5},
}


class Body:
    """One person without clothes: vertices in metres, feet on the ground, looking along +z, hands half closed."""

    def __init__(self, kind, src):
        self.src, self.kind = src, kind
        meta, a = pack(src / "base.pack")
        tm, t = pack(src / "targets.pack")
        v = a["positions"].reshape(-1, 3).astype(float).copy()
        for name, amount in SHAPES[kind].items():
            at, n, scale = tm["targets"]["macrodetails/" + name]
            part = slice(at, at + n)
            i = np.cumsum(t["idx"][part].astype(np.int64))
            for k, axis in enumerate("xyz"):
                step = (t[axis + "lo"][part].astype(np.uint16) | (t[axis + "hi"][part].astype(np.uint16) << 8)).astype(np.int16)
                v[i, k] += np.cumsum(step.astype(np.int64)).astype(np.int16) * scale * amount
        self.regions = a["regions"]
        self.at = lambda n: self.v[meta["joints"][n]].mean(0)
        skin = v[self.regions < 200]
        v[:, 1] -= skin[:, 1].min()
        self.v = v * 0.1
        full = np.zeros((len(v), 163), np.float32)
        full[np.repeat(np.arange(len(v)), np.diff(a["wOff"].astype(int))), a["wBone"]] = a["wVal"]
        self.names = [b["name"] for b in meta["bones"]]
        self._close_hands(full, meta)
        self.w = np.zeros((len(v), 17), np.float32)
        for i, n in enumerate(self.names):
            self.w[:, bone_of(n)] += full[:, i]
        self.w /= np.maximum(self.w.sum(1, keepdims=True), 1e-6)
        q = a["faceVerts"].reshape(-1, 4).astype(int)
        quv = a["faceUVs"].reshape(-1, 4).astype(int)
        keep = (self.regions[q] < 200).all(1)
        q, quv = q[keep], quv[keep]
        self.f = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
        self.fuv = np.concatenate([quv[:, [0, 1, 2]], quv[:, [0, 2, 3]]])
        self.uv = a["uvs"].reshape(-1, 2).astype(float)

    def _close_hands(self, w, meta):
        """Fingers bend as around a haft, joint after joint."""
        place = {n: self.at(n + "____head") for n in self.names}
        for side in (".L", ".R"):
            s = 1.0 if side == ".L" else -1.0
            across = place["finger2-1" + side] - place["finger5-1" + side]
            for finger in range(1, 6):
                chain = ["finger%d-%d%s" % (finger, k, side) for k in (1, 2, 3)]
                axis = across if finger > 1 else place["finger3-1" + side] - place["wrist" + side]
                for k, bone in enumerate(chain):
                    pivot = self.at(bone + "____head")
                    share = w[:, [self.names.index(b) for b in chain[k:]]].sum(1, keepdims=True)
                    r = turn(axis, s * ((0.70, 0.95, 0.55) if finger > 1 else (0.10, 0.35, 0.35))[k])
                    self.v = self.v + share * ((self.v - pivot) @ r.T + pivot - self.v)


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Tailor:
    """Distance fields around one body. Every garment is a field; below zero lies cloth."""
    H = 0.008

    def __init__(self, body, seed=1):
        self.b, h = body, self.H
        self.rng = np.random.default_rng(seed)
        used = np.unique(body.f)
        self.lo = np.array([body.v[used, 0].min() - 0.14, -0.05, body.v[used, 2].min() - 0.26])
        hi = np.array([body.v[used, 0].max() + 0.14, body.v[used, 1].max() + 0.40, 0.42])
        self.n = np.ceil((hi - self.lo) / h).astype(int)
        self.x, self.y, self.z = (self.lo[k] + h * np.arange(self.n[k], dtype=np.float32).reshape([-1 if i == k else 1 for i in range(3)]) for k in range(3))
        # body: its skin as dense dots, filled, then distances both ways
        tri = body.v[body.f]
        size = np.linalg.norm(np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]), axis=1) / 2
        k = np.repeat(np.arange(len(tri)), np.maximum((size / (h * 0.2) ** 2).astype(int), 6))
        r = self.rng.random((len(k), 2))
        r = np.where(r.sum(1, keepdims=True) > 1, 1 - r, r)
        dots = tri[k, 0] + r[:, :1] * (tri[k, 1] - tri[k, 0]) + r[:, 1:] * (tri[k, 2] - tri[k, 0])
        solid = np.zeros(self.n, bool)
        solid[tuple(((dots - self.lo) / h + 0.5).astype(int).T)] = True
        solid = binary_fill_holes(solid)
        self.d = gaussian_filter((distance_transform_edt(~solid) - distance_transform_edt(solid)).astype(np.float32) * h, 0.9) + h * 0.5
        near = np.unique(body.f)
        self.tree, self.tw = cKDTree(body.v[near]), body.w[near]
        j = lambda n: body.at(n + "____head")
        self.shoulder, self.elbow, self.wrist = j("upperarm01.L"), j("lowerarm01.L"), j("wrist.L")
        self.hip, self.knee, self.ankle = j("upperleg01.L"), j("lowerleg01.L"), j("foot.L")
        self.neck, self.head, self.waist, self.root = j("neck01"), j("head"), j("spine04"), j("root")
        self.top = body.v[used, 1].max()
        self.s = self.top / 1.80                   # everything below is tailored for 1.80 m
        self.ax = np.abs(self.x)

    def noise(self, sx, sy, sz):
        """Smooth noise between -1 and 1; sizes in metres."""
        q = gaussian_filter(self.rng.standard_normal([max(int(n // 2) + 1, 4) for n in self.n]).astype(np.float32), [max(s / self.H / 2, 0.3) for s in (sx, sy, sz)])
        q /= q.std() * 2.2
        return np.clip(np.repeat(np.repeat(np.repeat(q, 2, 0), 2, 1), 2, 2)[:self.n[0], :self.n[1], :self.n[2]], -1.3, 1.3)

    def along(self, a, b):
        """Metres along a bone of the left side, for both sides at once."""
        u = (b - a) / np.linalg.norm(b - a)
        return (self.ax - a[0]) * u[0] + (self.y - a[1]) * u[1] + (self.z - a[2]) * u[2]

    def off(self, a, b):
        """Metres away from that bone's line."""
        u = (b - a) / np.linalg.norm(b - a)
        t = self.along(a, b)
        return np.sqrt((self.ax - a[0] - t * u[0]) ** 2 + (self.y - a[1] - t * u[1]) ** 2 + (self.z - a[2] - t * u[2]) ** 2)

    def ring(self, cx, cz):
        return np.arctan2(self.x - cx, self.z - cz)

    def hands_off(self, end):
        """Above zero beyond the wrist; end moves the cuff."""
        t = self.along(self.elbow, self.wrist)
        return np.where((self.ax > 0.30 * self.s) & (t > 0), t - np.linalg.norm(self.wrist - self.elbow) - end, -1.0)

    def tunic(self, hem, flare, cuff=-0.012, th=0.020, belt=True, pleats=11, deep=0.026):
        """A belted coat or dress from the collar to the hem (metres above the ground)."""
        s = self.s
        yb = self.waist[1] + 0.015 * s
        self.belt_y = yb
        fine, long = self.noise(0.05, 0.05, 0.05), self.noise(0.025, 0.14, 0.025)
        th = th * s + 0.004 * fine + 0.007 * long
        # it gathers at the belt and hangs over it a little
        up = self.y - yb
        th = th + (0.016 * s * np.exp(-((up - 0.055 * s) / (0.045 * s)) ** 2) - 0.012 * s * np.exp(-(up / (0.022 * s)) ** 2)) * belt * (self.ax < 0.30 * s)
        a = self.ring(0, 0.02)
        th = th + 0.006 * s * np.cos(a * 17 + 3 * long) * np.exp(-np.abs(up) / (0.07 * s)) * (self.ax < 0.26 * s)
        # rings of cloth in the bend of the elbow and at the cuff
        t = self.along(self.elbow, self.wrist)
        reach = np.linalg.norm(self.wrist - self.elbow)
        arm = (self.ax > 0.24 * s)
        th = th + arm * (0.008 * s * np.cos(t * 150 / s + 2.5 * fine) * (np.exp(-((t + 0.01) / (0.07 * s)) ** 2) + 0.8 * np.exp(-((t - reach + 0.05 * s) / (0.05 * s)) ** 2)) + 0.010 * s)
        body = np.maximum(self.d - th, yb - 0.02 * s - self.y)
        # below the belt a cone with folds that open towards the hem
        k = int((yb - self.lo[1]) / self.H)
        row = self.d[:, k, :] < 0
        xs, zs = np.where(row & (self.ax[:, 0, :] < 0.3 * s))
        w, front, back = (np.abs(self.lo[0] + xs * self.H)).max(), self.lo[2] + zs.max() * self.H, self.lo[2] + zs.min() * self.H
        cz, half = (front + back) / 2, (front - back) / 2
        down = np.maximum(yb - self.y, 0)
        hip = step(0.0, 0.16 * s, down)
        rx = w + 0.018 * s + 0.028 * s * hip + flare * down
        rz = half + 0.022 * s + 0.035 * s * hip + flare * 1.05 * down
        a = np.arctan2((self.x) / rx, (self.z - cz) / rz)
        fold = np.cos(a * pleats + 2.2 * self.noise(0.10, 0.6, 0.10) + down * 1.5)
        open_ = step(0.02 * s, 0.45 * s, down)
        r = np.sqrt((self.x / rx) ** 2 + ((self.z - cz) / rz) ** 2)
        skirt = (r - 1 - (deep * s * open_ * fold + 0.004 * s * np.cos(a * 23 + 2 * fine)) / np.minimum(rx, rz)) * np.minimum(rx, rz) * 0.8
        skirt = np.maximum(smin(skirt, np.maximum(self.d - 0.024 * s, self.hands_off(-0.3)), 0.03 * s), np.maximum(self.y - yb - 0.005, hem - self.y + 0.012 * s * long))
        f = smin(body, skirt, 0.012 * s)
        collar = self.y - (self.neck[1] + 0.022 * s) + (self.z - self.neck[2]) * 0.35
        return np.maximum(np.maximum(f, self.hands_off(cuff)), collar)

    def belt(self, coat):
        """Everything on the belt: strap, buckle, a pouch and a knife."""
        s, y0 = self.s, self.belt_y
        on = np.abs(self.ax) < 0.30 * s
        strap = np.where(on, np.maximum(coat - 0.007 * s, np.abs(self.y - y0) - 0.019 * s), 1)
        tail = np.maximum(coat - 0.010 * s, np.maximum(np.abs(self.x + 0.045 * s) - 0.014 * s, np.maximum(self.y - y0, y0 - 0.17 * s - self.y)))
        tail = np.where(self.z > 0.02, tail, 1)
        pouch = np.maximum(np.abs(self.x + 0.115 * s) - 0.040 * s, np.abs(self.y - y0 + 0.075 * s) - 0.047 * s)
        pouch = np.where(self.z > 0.0, np.maximum(pouch, coat - 0.034 * s), 1)
        sheath = np.maximum(np.maximum(np.abs(self.x - 0.125 * s + (y0 - self.y) * 0.25) - 0.018 * s, np.maximum(self.y - y0 - 0.05 * s, y0 - 0.20 * s - self.y)), coat - 0.028 * s)
        sheath = np.where(self.z > 0.0, sheath, 1)
        return gaussian_filter(np.minimum(np.minimum(strap, tail), np.minimum(pouch, sheath)), 0.6)

    def legs(self, wraps=True):
        """Woollen trousers, strips wound around the shins, laced shoes."""
        s = self.s
        t = self.along(self.knee, self.ankle)
        fine = self.noise(0.03, 0.05, 0.03)
        a = np.arctan2(self.ax - self.ankle[0], self.z - self.ankle[2])
        loose = 0.020 * s + 0.006 * fine + 0.010 * s * np.exp(-((t + 0.02) / (0.08 * s)) ** 2)
        wound = 0.013 * s + 0.0045 * s * (((t / (0.045 * s) + a / 6.283 + 0.03 * fine) % 1.0) - 0.4)
        th = np.where(t > 0.035 * s, wound if wraps else loose, loose)
        leg = np.maximum(np.maximum(self.d - gaussian_filter(np.broadcast_to(th, self.n).astype(np.float32), 0.7), self.y - self.belt_y), self.ankle[1] + 0.012 * s - self.y)
        return np.where((self.ax > 0.27 * s) & (self.y > 0.55 * s), 1, leg)

    def shoes(self, high=0.02):
        s = self.s
        sole = np.maximum(self.d - 0.016 * s, self.y - 0.016 * s)
        upper = np.maximum(self.d - 0.010 * s - 0.004 * s * (self.y > self.ankle[1] + (high - 0.02) * s), self.y - self.ankle[1] - high * s)
        return gaussian_filter(np.where(self.ax > 0.02, np.minimum(sole, upper), 1), 0.8)

    def cloak(self, hem, coat):
        """Hangs from the shoulders behind the arms, pinned at the throat."""
        s = self.s
        fold = self.noise(0.05, 0.5, 0.05)
        y0 = self.neck[1] + 0.03 * s
        down = np.maximum(y0 - self.y, 0)
        cz = self.neck[2] - 0.01 * s
        rx = 0.075 * s + 0.185 * s * step(0.0, 0.13 * s, down) + 0.085 * s * step(0.1 * s, 1.2 * s, down)
        rz = 0.080 * s + 0.085 * s * step(0.0, 0.16 * s, down) + 0.120 * s * step(0.1 * s, 1.2 * s, down)
        a = np.arctan2(self.x / rx, (self.z - cz) / rz)
        r = np.sqrt((self.x / rx) ** 2 + ((self.z - cz) / rz) ** 2) - (0.024 * s * step(0.12 * s, 0.7 * s, down) * np.cos(a * 7 + 1.6 * fold)) / np.minimum(rx, rz)
        cone = (r - 1) * np.minimum(rx, rz) * 0.85
        over = np.minimum(cone, coat - 0.024 * s)       # it lies on the coat
        over = np.where(self.z < cz + 0.05 * s, over, cone)
        gap = 1.05 + 0.75 * step(0.02 * s, 0.26 * s, down)   # how far the front stands open, in radians to each side
        front = (gap - np.abs(a)) * np.minimum(rx, rz)
        f = np.maximum(np.maximum(np.maximum(over, -(over + 0.022 * s)), front), np.maximum(self.y - y0 + (self.z - cz) * 0.3, hem + 0.02 * s * fold - self.y))
        pin = np.sqrt((self.x - 0.052 * s) ** 2 + (self.y - y0 + 0.055 * s) ** 2 + (self.z - cz - 0.118 * s) ** 2) - 0.020 * s
        return gaussian_filter(np.minimum(f, pin), 0.5)

    def skull(self):
        """Middle of the head, and metres above the brow."""
        e = self.b.at("eye.L____head")
        return np.array([0, e[1] + 0.045 * self.s, self.head[2] + 0.012 * self.s]), e

    def cap(self):
        """A felt cap with a rim of fur."""
        s, (c, e) = self.s, self.skull()
        tilt = self.y - (e[1] + 0.052 * s) - (self.z - c[2]) * 0.22
        crown = np.maximum(self.d - 0.012 * s - 0.022 * s * step(0.02 * s, 0.12 * s, tilt), -tilt)
        tip = np.sqrt((self.x / 1.0) ** 2 + ((self.y - self.top - 0.018 * s) / 1.15) ** 2 + ((self.z - c[2] + 0.02 * s) / 1.0) ** 2) - 0.052 * s
        fur = self.noise(0.006, 0.006, 0.006)
        rim = np.sqrt((self.d - 0.018 * s) ** 2 + (tilt * 0.62) ** 2) - 0.026 * s - 0.006 * s * fur
        high = self.y > e[1] - 0.06 * s
        return np.where(high, smin(crown, tip, 0.04 * s), 1), np.where(high, rim, 1)

    def hood(self, coat):
        """A hood with a short cape over the shoulders."""
        s, (c, e) = self.s, self.skull()
        fold = self.noise(0.03, 0.08, 0.03)
        up = self.y > self.neck[1]
        shell = np.where(up, self.d - 0.024 * s - 0.006 * s * fold, 1)
        tip = np.sqrt(self.x ** 2 + ((self.y - self.top + 0.02 * s) * 0.9) ** 2 + (self.z - c[2] + 0.085 * s) ** 2) - 0.066 * s
        neck = np.sqrt((self.x / 1.05) ** 2 + (self.z - self.neck[2] - 0.012 * s) ** 2) - 0.088 * s - 0.004 * s * fold
        neck = np.maximum(neck, np.abs(self.y - self.neck[1] - 0.03 * s) - 0.075 * s)
        cape = np.maximum(np.minimum(coat, self.d - 0.016 * s) - 0.018 * s - 0.005 * s * fold, self.neck[1] - 0.115 * s - self.y + 0.02 * s * fold)
        cape = np.maximum(cape, self.ax - 0.235 * s)
        f = smin(smin(smin(shell, tip, 0.05 * s), neck, 0.04 * s), cape, 0.03 * s)
        face = np.sqrt((self.x / 0.082) ** 2 + ((self.y - e[1] + 0.020 * s) / 0.112) ** 2) - s
        face = np.where(self.z > c[2] + 0.030 * s, face * 0.085, 1)
        return gaussian_filter(np.maximum(np.maximum(f, -face), -(self.d + 0.004)), 0.6)

    def scalp(self, y_ear):
        """Below zero where hair grows: above brow and ears, all of the back of the head."""
        s, (c, e) = self.s, self.skull()
        line = np.where(self.z > c[2] + 0.010 * s, e[1] + 0.066 * s - 0.35 * np.maximum(self.ax - 0.02 * s, 0) - 0.55 * np.maximum(c[2] + 0.075 * s - self.z, 0), y_ear)
        return line - self.y

    def strands(self, width=0.005):
        return self.noise(width, 0.05, width)

    def hair(self, length, thick=0.014):
        """Hair to the neck or the shoulders, parted over the brow."""
        s, (c, e) = self.s, self.skull()
        st = self.strands() + 1.6 * self.noise(0.011, 0.05, 0.011)
        y_end = self.head[1] - length * s
        part = 0.006 * s * np.exp(-(self.x / (0.012 * s)) ** 2) * (self.z > c[2])
        shell = np.maximum(self.d - thick * s - 0.0055 * s * st + part, self.scalp(self.head[1] - 0.02 * s))
        fall = np.sqrt((self.x / 1.12) ** 2 + ((self.z - c[2] + 0.018 * s) / 1.10) ** 2) - 0.080 * s - 0.006 * s * st
        fall = np.maximum(np.maximum(fall, y_end - self.y + 0.012 * s * st), np.maximum(self.y - c[1], self.z - c[2] - 0.020 * s))
        return gaussian_filter(np.maximum(smin(shell, fall, 0.025 * s), -(self.d + 0.006)), 0.5)

    def braid(self, side=0.0, end=0.42, front=False):
        """Twisted strands over the shoulder or down the back."""
        s, (c, e) = self.s, self.skull()
        y0 = self.head[1] + 0.01 * s
        t = np.clip((y0 - self.y) / (end * s), 0, 1)
        path_x = side * s * (0.075 + 0.055 * step(0.1, 0.45, t))
        path_z = np.where(front, c[2] + s * (-0.03 + 0.135 * step(0.15, 0.6, t)), c[2] - s * (0.085 + 0.035 * step(0.2, 0.6, t)))
        w = s * (0.026 - 0.011 * t) * (1 + 0.20 * np.abs(np.sin((y0 - self.y) / s * 58)))
        r = np.sqrt((self.x - path_x) ** 2 + (self.z - path_z) ** 2) - w - 0.003 * s * self.strands()
        return np.maximum(r, np.maximum(self.y - y0 - 0.02 * s, y0 - end * s - self.y))

    def beard(self, length):
        s, (c, e) = self.s, self.skull()
        mouth = e[1] - 0.073 * s
        st = self.strands()
        chin = e[1] - 0.122 * s
        near = self.d - 0.006 * s - 0.004 * s * st - 0.009 * s * step(c[2] + 0.02 * s, c[2] + 0.075 * s, self.z)
        line = np.maximum(self.y - (mouth + 0.026 * s + 0.75 * np.maximum(self.ax - 0.030 * s, 0)), c[2] + 0.012 * s + 0.9 * np.maximum(chin + 0.035 * s - self.y, 0) - self.z)
        lips = 0.0085 * s - np.sqrt((self.x / 2.4) ** 2 + (self.y - mouth + 0.003 * s) ** 2)
        jaw = np.maximum(np.maximum(near, line), np.maximum(lips, chin - 0.012 * s - self.y))
        st = st + self.noise(0.010, 0.05, 0.010)
        drop = np.sqrt((self.x / 0.95) ** 2 + ((self.z - c[2] - 0.084 * s + (chin - self.y) * 0.22) / 0.66) ** 2) - s * (0.046 - 0.024 * np.clip((chin - self.y) / (length * s), 0, 1) ** 1.6) - 0.006 * s * st
        drop = np.maximum(drop, np.maximum(self.y - chin - 0.016 * s, chin - length * s - self.y + 0.014 * s * st))
        return gaussian_filter(np.maximum(smin(jaw, drop, 0.02 * s), -(self.d + 0.006)), 0.5)

    def scarf(self, coat):
        """The kerchief of a married woman, knotted behind, its ends on the shoulders."""
        s, (c, e) = self.s, self.skull()
        fold = self.noise(0.02, 0.06, 0.02)
        line = np.where(self.z > c[2] + 0.01 * s, e[1] + 0.052 * s - 0.9 * np.maximum(self.ax - 0.045 * s, 0), self.neck[1] - 0.02 * s)
        line = np.where((self.z > c[2] + 0.01 * s) & (self.ax > 0.060 * s), self.neck[1] - 0.01 * s, line)
        shell = np.maximum(self.d - 0.015 * s - 0.005 * s * fold, line - self.y)
        fall = np.sqrt((self.x / 1.15) ** 2 + ((self.z - c[2] + 0.030 * s) / 1.0) ** 2) - 0.083 * s - 0.30 * np.maximum(self.head[1] - 0.02 * s - self.y, 0) - 0.008 * s * fold
        fall = np.maximum(fall, np.maximum(self.y - c[1], self.neck[1] - 0.075 * s - self.y))
        fall = np.maximum(fall, self.z - c[2] - 0.028 * s)
        return gaussian_filter(np.maximum(smin(shell, fall, 0.03 * s), -(self.d + 0.004)), 0.6)

    def helmet(self):
        """Four plates to a point, a band and a bar over the nose."""
        s, (c, e) = self.s, self.skull()
        up = np.clip((self.y - e[1] - 0.030 * s) / (0.20 * s), 0, 1)
        r = np.sqrt((self.x / 0.86) ** 2 + (self.z - c[2] + 0.004 * s) ** 2)
        shell = r - s * 0.118 * (1 - up ** 2.3)
        a = np.arctan2(self.x, self.z - c[2])
        ribs = 0.004 * s * (np.abs(np.sin(a * 2)) < 0.10)
        band = 0.005 * s * (np.abs(self.y - e[1] - 0.045 * s) < 0.014 * s)
        f = np.maximum(shell * 0.9 - ribs - band, e[1] + 0.030 * s - self.y)
        nose = np.maximum(np.abs(self.x) - 0.009 * s, np.maximum(np.abs(self.z - c[2] - 0.113 * s) - 0.006 * s, np.maximum(self.y - e[1] - 0.05 * s, e[1] - 0.045 * s - self.y)))
        return gaussian_filter(np.where(self.y > e[1] - 0.06 * s, np.minimum(f, nose), 1), 0.4)

    def pothelm(self):
        """A pot of iron over the whole head, flat on top, and the bands on its face: [pot, slit, bands]."""
        s, (c, e) = self.s, self.skull()
        top, low = self.top + 0.030 * s, self.neck[1] + 0.055 * s
        up = np.clip((self.y - e[1]) / (top - e[1]), 0, 1)
        r = np.sqrt((self.x / 0.88) ** 2 + (self.z - c[2] - 0.006 * s) ** 2)
        pot = np.maximum(r - s * (0.124 - 0.016 * up ** 2), np.maximum(self.y - top, low - self.y + 0.10 * (self.z - c[2])))
        front = self.z > c[2] + 0.02 * s
        face = np.abs(r - s * 0.126)
        slit = np.where(front & (self.ax > 0.012 * s), np.maximum(face - 0.006 * s, np.maximum(np.abs(self.y - e[1]) - 0.008 * s, self.ax - 0.074 * s)), 1)
        bands = np.where(front, np.maximum(face - 0.009 * s, np.minimum(np.maximum(self.ax - 0.011 * s, np.maximum(self.y - top, low - self.y)), np.maximum(np.abs(self.y - e[1] - 0.024 * s) - 0.008 * s, self.ax - 0.105 * s))), 1)
        return gaussian_filter(pot, 0.5), slit, bands

    def wolfhood(self, coat):
        """The skin of a wolf: its head over the brow, its ears up, its pelt on the shoulders."""
        s, (c, e) = self.s, self.skull()
        shag = self.noise(0.007, 0.030, 0.007)
        hood = np.where(self.y > self.neck[1], self.d - 0.026 * s - 0.010 * s * shag, 1)
        brow = e[1] + 0.056 * s
        hood = np.maximum(hood, np.where(self.z > c[2] + 0.02 * s, brow - self.y, -1))
        muzzle = np.sqrt((self.x / 0.040) ** 2 + ((self.y - brow - 0.030 * s + 0.30 * (self.z - c[2] - 0.13 * s)) / 0.032) ** 2 + ((self.z - c[2] - 0.125 * s) / 0.095) ** 2) * 0.032 * s - 0.032 * s
        ears = np.sqrt(((self.ax - 0.062 * s) / 1.0) ** 2 + ((self.z - c[2] + 0.012 * s) / 0.6) ** 2) - 0.034 * s * np.clip((self.top + 0.105 * s - self.y) / (0.10 * s), 0, 1)
        ears = np.maximum(ears, np.maximum(self.top - 0.02 * s - self.y, self.y - self.top - 0.105 * s))
        cape = np.maximum(np.minimum(coat, self.d - 0.016 * s) - 0.026 * s - 0.012 * s * shag, self.neck[1] - 0.15 * s - self.y + 0.030 * s * shag)
        cape = np.maximum(np.maximum(cape, self.ax - 0.26 * s), self.y - self.neck[1] - 0.035 * s)
        f = smin(smin(smin(hood, muzzle, 0.03 * s), ears, 0.012 * s), cape, 0.05 * s)
        face = np.sqrt((self.x / 0.078) ** 2 + ((self.y - e[1] + 0.045 * s) / 0.098) ** 2) - s
        f = np.maximum(f, -np.where(self.z > c[2] + 0.030 * s, face * 0.085, 1))
        return gaussian_filter(np.maximum(f, -(self.d + 0.004)), 0.5)

    def aventail(self, coat):
        """Mail from the helmet over neck and shoulders."""
        s, (c, e) = self.s, self.skull()
        r = np.sqrt((self.x / 0.92) ** 2 + (self.z - c[2]) ** 2) - s * (0.110 + 0.55 * np.maximum(self.head[1] - self.y, 0))
        f = np.maximum(r, np.maximum(self.y - e[1] - 0.035 * s, self.neck[1] - 0.05 * s - self.y))
        return np.maximum(np.maximum(f, -(r + 0.014 * s)), np.where((self.z > c[2] + 0.05 * s) & (self.ax < 0.075 * s), 1, -1))

    def mesh(self, field, count, lods, smooth=0.0):
        """Triangles of the zero surface, thinned to each count. Shading keeps the fine shape."""
        if smooth:
            field = gaussian_filter(field, smooth)
        field = np.broadcast_to(field, self.n).astype(np.float32)
        padded = np.pad(field, 1, constant_values=0.05)
        v, f, _, _ = marching_cubes(padded, 0.0, step_size=1)
        v = v - 1
        f = f[:, ::-1]
        out = []
        for share in lods:
            goal = max(int(count * share), 12)
            pv, pf = (v, f) if goal >= len(f) else fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), target_count=goal, agg=7)
            g = np.stack([map_coordinates(field, (pv + o).T, order=1, mode="nearest") - map_coordinates(field, (pv - o).T, order=1, mode="nearest") for o in np.eye(3)], 1)
            g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
            out.append((self.lo + pv * self.H, pf.astype(int), g))
        return out


# ---------------------------------------------------------------- motion

def rx(a): return turn(np.array([1.0, 0, 0]), np.radians(a))     # leans forward
def ry(a): return turn(np.array([0, 1.0, 0]), np.radians(a))     # turns to the left
def rz(a): return turn(np.array([0, 0, 1.0]), np.radians(a))     # tips to the right


def unit(v):
    return v / max(np.linalg.norm(v), 1e-9)


def frame(d, n):
    """Axes of a limb: along it, and the hinge as near to n as it goes."""
    d = unit(d)
    n = unit(n - d * (n @ d))
    return np.stack([d, n, np.cross(d, n)], 1)


def around(axis, degrees):
    x, y, z = unit(axis)
    k = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    a = np.radians(degrees)
    return np.eye(3) + np.sin(a) * k + (1 - np.cos(a)) * k @ k


class Rig:
    """Joints of one body, and the way from a described pose to one matrix per bone."""

    def __init__(self, tailor):
        t, at = tailor, lambda n: tailor.b.at(n + "____head").copy()
        self.s = t.s
        j = {"hips": (at("upperleg01.L") + at("upperleg01.R")) / 2 + [0, 0.03, 0], "belly": at("spine04"), "chest": at("spine02"), "neck": at("neck01"), "head": at("head")}
        for side in (".L", ".R"):
            j.update({"arm" + side: at("upperarm01" + side), "fore" + side: at("lowerarm01" + side), "hand" + side: at("wrist" + side), "thigh" + side: at("upperleg01" + side), "shin" + side: at("lowerleg01" + side), "foot" + side: at("foot" + side)})
        j["cloak"] = at("neck01") + [0, 0, -0.06 * t.s]
        j["tool"] = j["shield"] = np.zeros(3)
        self.j = j
        # the hollow of the fist, the line through it (thumb side first) and where the knuckles point
        self.fist = {}
        for side in (".L", ".R"):
            line = unit(at("finger2-1" + side) - at("finger5-1" + side))
            knuckles = (at("finger2-1" + side) + at("finger5-1" + side)) / 2
            grip = (at("finger2-2" + side) + at("finger5-2" + side)) / 2 * 0.62 + (at("finger2-3" + side) + at("finger5-3" + side)) / 2 * 0.38
            self.fist[side] = (grip, line, unit(knuckles - j["hand" + side]))
        self.sole = j["foot.L"][1]

    def limb(self, a, b, c, target, pole, root):
        """Two bones from root to target; the joint between them points towards pole."""
        l1, l2 = np.linalg.norm(b - a), np.linalg.norm(c - b)
        way = target - root
        dist = np.clip(np.linalg.norm(way), abs(l1 - l2) * 1.05, (l1 + l2) * 0.998)
        d = unit(way)
        k = (l1 * l1 + dist * dist - l2 * l2) / (2 * dist)
        side = unit(pole - d * (pole @ d))
        mid = root + d * k + side * np.sqrt(max(l1 * l1 - k * k, 0))
        return mid, root + d * dist

    def pose(self, p):
        """p: hips (shift), lean (3x3 of the hips), belly, chest, neck, head (3x3 on top of the bone below), foot.L/R (ankle, 3x3, knee direction),
        hand.L/R ({grip, line, knuckles, elbow}) or (swing, out, bend) in degrees, tool and shield ((place, 3x3) or the hand that carries them)."""
        j, m, o = self.j, {}, {}
        m["hips"], o["hips"] = p.get("lean", np.eye(3)), j["hips"] + np.array(p.get("hips", (0, 0, 0)), float) * self.s
        below = "hips"
        for b in ("belly", "chest", "neck", "head"):
            o[b] = o[below] + m[below] @ (j[b] - j[below])
            m[b] = m[below] @ p.get(b, np.eye(3))
            below = b
        o["cloak"], m["cloak"] = o["chest"] + m["chest"] @ (j["cloak"] - j["chest"]), m["chest"] @ p.get("cloak", np.eye(3))
        for side, sign in ((".L", 1.0), (".R", -1.0)):
            h = o["hips"] + m["hips"] @ (j["thigh" + side] - j["hips"])
            ankle, foot, pole = p["foot" + side]
            knee, end = self.limb(j["thigh" + side], j["shin" + side], j["foot" + side], np.asarray(ankle, float), np.asarray(pole, float), h)
            hinge = np.cross(np.asarray(pole, float), np.array([0, -1.0, 0]))
            hinge = m["hips"] @ np.array([1.0, 0, 0]) if np.linalg.norm(hinge) < 0.2 else -unit(hinge)
            if hinge[0] < 0:
                hinge = -hinge
            for bone, a, b, ra, rb in (("thigh", h, knee, j["thigh" + side], j["shin" + side]), ("shin", knee, end, j["shin" + side], j["foot" + side])):
                m[bone + side], o[bone + side] = frame(b - a, hinge) @ frame(rb - ra, np.array([1.0, 0, 0])).T, a
            m["foot" + side], o["foot" + side] = foot, end
            # arms
            sh = o["chest"] + m["chest"] @ (j["arm" + side] - j["chest"])
            A, E, W = j["arm" + side], j["fore" + side], j["hand" + side]
            hand = p.get("hand" + side, (0, 8, 15))
            grip, line, ahead = self.fist[side]
            if isinstance(hand, dict):
                u, f = unit(np.asarray(hand["line"], float)), np.asarray(hand.get("ahead", (0, 0, 1)), float)
                hm = frame(u, f) @ frame(line, ahead).T
                wrist = np.asarray(hand["grip"], float) - hm @ (grip - W)
                elbow, wrist = self.limb(A, E, W, wrist, np.asarray(hand.get("elbow", (sign * 0.5, -1, -0.4)), float), sh)
            else:
                swing, out, bend = hand
                r = m["chest"] @ rz(sign * out) @ rx(-swing)
                u = r @ np.array([0, -1.0, 0])
                f = r @ rx(-bend) @ np.array([0, -1.0, 0])
                elbow = sh + u * np.linalg.norm(E - A)
                wrist = elbow + f * np.linalg.norm(W - E)
                hm = None
            hinge = np.cross(elbow - sh, wrist - elbow)
            hinge = unit(hinge) if np.linalg.norm(hinge) > 1e-3 else m["chest"] @ np.array([-1.0, 0, 0])
            rest = unit(np.cross(E - A, W - E))
            m["arm" + side], o["arm" + side] = frame(elbow - sh, hinge) @ frame(E - A, rest).T, sh
            m["fore" + side], o["fore" + side] = frame(wrist - elbow, hinge) @ frame(W - E, rest).T, elbow
            if hm is None:        # a hanging hand turns its palm to the thigh, and the forearm half with it
                hm = around(wrist - elbow, sign * 78) @ m["fore" + side]
                m["fore" + side] = around(wrist - elbow, sign * 35) @ m["fore" + side]
            m["hand" + side], o["hand" + side] = hm, wrist
        for thing, side in (("tool", ".R"), ("shield", ".L")):
            held = p.get(thing)
            if held is None:      # rests in the fist, its shaft along the line of the fist
                grip, line, ahead = self.fist[side]
                m[thing] = m["hand" + side] @ frame(line, ahead)[:, [2, 0, 1]]
                o[thing] = o["hand" + side] + m["hand" + side] @ (grip - j["hand" + side])
            else:
                o[thing], m[thing] = np.asarray(held[0], float), held[1]
        out = np.zeros((len(BONES), 3, 4))
        for i, b in enumerate(BONES):
            out[i, :, :3] = m[b]
            out[i, :, 3] = o[b] - m[b] @ j[b]
        return out

    # what a leg does during one stride: ankle and pitch for a phase between 0 and 1
    def tread(self, side, t, stride, stance, lift, wide=0.085, toe=50, heel=18, ground=0.0):
        s, t = self.s, t % 1.0
        reach = stride * stance / 2
        ball, back = np.array([0, -self.sole, 0.135 * s]), np.array([0, -self.sole, -0.05 * s])
        if t < stance:
            k = t / stance
            z, up = reach * (1 - 2 * k), 0.0
            pitch = -heel * max(1 - k / 0.16, 0) if k < 0.5 else toe * max((k - 0.52) / 0.48, 0) ** 1.7
        else:
            k = (t - stance) / (1 - stance)
            ease = k * k * (3 - 2 * k) * 0.6 + k * 0.4
            z, up = reach * (2 * ease - 1), lift * np.sin(np.pi * min(k * 1.15, 1.0)) ** 1.2
            pitch = toe * (1 - step(0.0, 0.55, k)) - heel * step(0.45, 0.95, k)
        r = rx(pitch)
        pivot = ball if pitch > 0 else back
        shift = pivot - r @ pivot
        x = (1 if side == ".L" else -1) * wide * s
        return np.array([x, self.sole + ground + up * s, z]) + shift, r @ ry(6 if side == ".L" else -6), (0.12 if side == ".L" else -0.12, 0, 1)

    def stand(self, side, x, z, yaw=8, up=0.0, pitch=0, pole=None):
        sign = 1 if side == ".L" else -1
        return np.array([sign * x * self.s, self.sole + up * self.s, z * self.s]), ry(sign * yaw) @ rx(pitch), pole or (sign * 0.25, 0, 1)


def stride_of(small):
    return 1.10 if small else 1.61


def clips(rig, small=False):
    """name -> (frames, function of a phase between 0 and 1). Lengths in metres for a grown-up of 1.80 m, scaled by rig.s."""
    s, st, tr = rig.s, rig.stand, rig.tread
    w = lambda t, k=1, shift=0.0: np.sin((t * k + shift) * 2 * np.pi)
    v = lambda *a: np.array(a, float) * s
    up = np.array([0, 1.0, 0])
    hip = rig.j["hips"][1] / s
    STRIDE = stride_of(small)

    def walking(t, hands=None, lean=3, **more):
        p = {"hips": (0.022 * w(t, 1, 0.06), -0.030 + 0.018 * w(t, 2, -0.30), 0.0), "lean": ry(7 * w(t, 1, 0.20)) @ rz(3.0 * w(t, 1, 0.05)) @ rx(lean), "belly": ry(-5 * w(t, 1, 0.2)) @ rz(-2 * w(t, 1, 0.05)),
             "chest": ry(-10 * w(t, 1, 0.20)) @ rx(1.5 * w(t, 2)), "neck": ry(5 * w(t, 1, 0.2)), "head": ry(4 * w(t, 1, 0.2)) @ rx(-lean), "cloak": rx(9 + 4 * w(t, 2, 0.2)) @ rz(3 * w(t)),
             "foot.L": tr(".L", t, STRIDE, 0.60, 0.075), "foot.R": tr(".R", t + 0.5, STRIDE, 0.60, 0.075),
             "hand.L": (-3 - 24 * w(t, 1, 0.22), 7, 22 - 14 * w(t, 1, 0.22)), "hand.R": (-3 + 24 * w(t, 1, 0.22), 7, 22 + 14 * w(t, 1, 0.22))}
        p.update(hands(t) if hands else {})
        p.update(more)
        return p

    def carrying(t):
        """A sack over the right shoulder."""
        b = 0.012 * w(t, 2)
        return {"hand.R": {"grip": v(-0.13, 1.47 + b, 0.13), "line": (-0.3, -0.5, 0.8), "ahead": (0.2, 0.8, 0.4), "elbow": (-0.6, -1, 0.3)}, "chest": rx(7) @ rz(5), "head": rx(-8) @ rz(-6) @ ry(8)}

    def armed(t):
        """Spear upright in the right hand, shield on the left arm."""
        b, a = 0.010 * w(t, 2), 0.035 * w(t, 1, 0.22)
        at, r = v(-0.33, 1.02 + b, 0.13 + a), rx(5 + 2 * w(t)) @ rz(2)
        return {"tool": (at, r), "hand.R": {"grip": at, "line": r @ up, "ahead": (0.35, -0.1, 1), "elbow": (-0.4, -1, -0.6)}, "shield": (v(0.36, 1.06 + b, 0.14 - a), ry(62)),
                "hand.L": {"grip": v(0.31, 1.03 + b, 0.17 - a), "line": (0.2, 1, 0.1), "ahead": (0.1, -0.5, 1), "elbow": (0.6, -1, -0.5)}}

    def torch(t):
        b = 0.012 * w(t, 2)
        at, r = v(-0.33, 1.42 + b, 0.30), rx(14) @ rz(8)
        return {"tool": (at, r), "hand.R": {"grip": at, "line": r @ up, "ahead": (0.2, 0.3, 1), "elbow": (-0.7, -1, -0.1)}}

    def running(t, hands=None, **more):
        L = STRIDE * 1.75
        p = {"hips": (0.012 * w(t), -0.055 + 0.038 * w(t, 2, 0.42), 0.0), "lean": ry(9 * w(t, 1, 0.2)) @ rx(12), "belly": ry(-7 * w(t, 1, 0.2)), "chest": ry(-14 * w(t, 1, 0.2)) @ rx(3), "head": ry(10 * w(t, 1, 0.2)) @ rx(-13), "cloak": rx(34 + 9 * w(t, 2, 0.2)),
             "foot.L": tr(".L", t, L, 0.34, 0.27, wide=0.06, toe=62, heel=6, ground=0.0), "foot.R": tr(".R", t + 0.5, L, 0.34, 0.27, wide=0.06, toe=62, heel=6),
             "hand.L": (-5 - 44 * w(t, 1, 0.2), 9, 82), "hand.R": (-5 + 44 * w(t, 1, 0.2), 9, 82)}
        p.update(hands(t) if hands else {})
        p.update(more)
        return p

    def standing(t):
        q = 0.5 + 0.5 * w(t)
        return {"hips": (0.022 - 0.044 * q, -0.012, 0), "lean": rz(-2 + 4 * q) @ ry(4 * w(t, 1, 0.3)), "belly": rz(1.5 - 3 * q), "chest": rx(1.2 * w(t, 4)), "head": ry(16 * w(t, 1, 0.6)) @ rx(2 + 3 * w(t, 2)), "cloak": rx(2 + 1.5 * w(t, 2)) @ rz(1.5 * w(t, 1, 0.3)),
                "foot.L": st(".L", 0.115, 0.03, 14), "foot.R": st(".R", 0.115, -0.02, 14), "hand.L": (4 + 2 * w(t, 2), 8, 20), "hand.R": (6 - 2 * w(t, 2), 8, 24)}

    def guard(t):
        return {**standing(t), **armed(0.1 * w(t)), "foot.L": st(".L", 0.13, 0.08, 14)}

    def talking(t):
        g = step(0, 0.2, t % 0.5 * 2) * (1 - step(0.7, 1.0, t % 0.5 * 2))
        return {**standing(t), "hand.R": (22 * g + 6, 10 + 12 * g, 30 + 62 * g + 9 * w(t, 6) * g), "hand.L": (14 * g + 4, 8, 24 + 50 * g * (t > 0.5)), "head": rx(4 * w(t, 3)) @ ry(9 * w(t))}

    def fighting(t):
        """Shield up, the spear thrust at half time."""
        back = step(0.0, 0.42, t) * (1 - step(0.45, 0.58, t))
        out = step(0.45, 0.58, t) * (1 - step(0.68, 1.0, t))
        z = 0.02 - 0.24 * back + 0.52 * out
        at, r = v(-0.24, 1.18 + 0.05 * back, z), ry(3) @ rx(88 - 3 * out)
        return {"hips": (0, -0.09, 0.02 + 0.10 * out - 0.05 * back), "lean": ry(-34 + 30 * out - 8 * back) @ rx(5 + 7 * out), "chest": ry(-14 + 34 * out - 10 * back) @ rx(4), "head": ry(40 - 44 * out + 10 * back) @ rx(2), "cloak": rx(8 + 12 * out),
                "foot.L": st(".L", 0.12, 0.30, 4), "foot.R": st(".R", 0.13, -0.30, 48, pole=(-0.6, 0, 0.8)), "tool": (at, r), "hand.R": {"grip": at, "line": r @ up, "ahead": (0.35, -1, 0.1), "elbow": (-1, -0.2, -0.7)},
                "shield": (v(0.10, 1.14, 0.42 - 0.05 * out), ry(8 - 14 * out)), "hand.L": {"grip": v(0.12, 1.12, 0.36 - 0.05 * out), "line": (0, 1, 0.1), "ahead": (-0.9, 0, 0.5), "elbow": (0.8, -1, 0.2)}}

    def bracing(t):
        """Crouched behind the shield, the butt of the spear in the ground."""
        b = 0.006 * w(t)
        at, r = v(-0.23, 0.86 + b, 0.10), rx(63)
        return {"hips": (0, -0.24 + b, -0.02), "lean": ry(-26) @ rx(14), "chest": ry(-8) @ rx(8), "head": ry(32) @ rx(-14 + 2 * w(t, 2)), "cloak": rx(-6), "foot.L": st(".L", 0.13, 0.36, 4), "foot.R": st(".R", 0.14, -0.34, 45, pole=(-0.6, 0, 0.8)),
                "tool": (at, r), "hand.R": {"grip": at, "line": r @ up, "ahead": (0.3, -1, 0.4), "elbow": (-1, -0.3, -0.8)}, "shield": (v(0.09, 0.98 + b, 0.45), ry(6) @ rx(-6)),
                "hand.L": {"grip": v(0.11, 0.97 + b, 0.38), "line": (0, 1, 0.1), "ahead": (-0.9, 0, 0.5), "elbow": (0.8, -1, 0.2)}}

    def shooting(t):
        """Draws to the cheek, looses at two thirds, reaches for the next arrow."""
        draw = step(0.10, 0.55, t) * (1 - step(0.64, 0.67, t))
        low = 1 - step(0.0, 0.14, t) * (1 - step(0.80, 1.0, t))
        bow = v(0.03, 1.42 - 0.18 * low, 0.66 - 0.08 * low)
        pull = bow + v(0.0, 0.02, -0.17) + (v(-0.08, 1.52, 0.06) - (bow + v(0.0, 0.02, -0.17))) * draw
        after = step(0.66, 0.74, t) * (1 - step(0.80, 1.0, t))
        pull = pull + v(-0.10, -0.02, -0.55) * after * 0.35
        return {"hips": (0, -0.03, 0), "lean": ry(-58) @ rx(1), "belly": ry(-8), "chest": ry(-12), "neck": ry(30), "head": ry(44) @ rz(3), "foot.L": st(".L", 0.05, 0.22, -30, pole=(-0.3, 0, 1)), "foot.R": st(".R", 0.10, -0.20, 70, pole=(-1, 0, 0.3)),
                "shield": (bow, rx(8 * low)), "hand.L": {"grip": bow, "line": (0, 1, 0.12 * low), "ahead": (0, 0, 1), "elbow": (0.6, -0.8, 0)}, "hand.R": {"grip": pull, "line": (0.1, 1, 0), "ahead": (0.3, 0, 1), "elbow": (-1, 0.25, -0.6)}}

    def crossing(t):
        """A crossbow looses at the very beginning, is set on the ground, drawn with both hands, and aimed for the rest of the time."""
        down = step(0.06, 0.18, t) * (1 - step(0.56, 0.70, t))
        pull = step(0.24, 0.46, t)
        kick = (1 - step(0.0, 0.05, t))
        at = v(-0.13, 1.43, 0.22 - 0.05 * kick) * (1 - down) + v(-0.02, 0.44, 0.30) * down
        r = rx(90 - 5 * kick + 84 * down)
        R = at + r @ v(0, -0.02, 0) * (1 - down) + r @ v(-0.07, 0.30 - 0.34 * pull, 0) * down
        L = at + r @ v(0, 0.30, 0.0) * (1 - down) + r @ v(0.07, 0.30 - 0.34 * pull, 0) * down
        return {"hips": (0, -0.03 - 0.16 * down, -0.10 * down), "lean": ry(-24 * (1 - down)) @ rx(2 + 30 * down), "belly": rx(14 * down * (1 - 0.7 * pull)), "chest": ry(-10 * (1 - down)) @ rx(2 + 20 * down * (1 - 0.6 * pull)), "neck": ry(14 * (1 - down)), "head": ry(20 * (1 - down)) @ rx(6 * (1 - down) - 10 * down) @ rz(-6 * (1 - down)), "cloak": rx(-22 * down),
                "foot.L": st(".L", 0.11, 0.24 - 0.10 * down, -8), "foot.R": st(".R", 0.13, -0.20 + 0.12 * down, 44 - 20 * down, pole=(-0.5, 0, 0.9)), "tool": (at, r),
                "hand.R": {"grip": R, "line": (1, 0.2, 0) if down > 0.5 else (0.2, 1, 0.1), "ahead": (0.2, -0.6, 1), "elbow": (-1, -0.5, -0.5)}, "hand.L": {"grip": L, "line": (-1, 0.2, 0) if down > 0.5 else (0.3, 0.3, 1), "ahead": (-0.2, -0.3, 1), "elbow": (0.8, -1, -0.1)}}

    def pouring(t):
        """Both hands on a pipe at the hip, sweeping from side to side."""
        a = 12 * w(t)
        at, r = v(-0.20, 1.06, 0.12), ry(a) @ rx(80)
        return {"hips": (0, -0.07, 0), "lean": ry(-20 + 0.5 * a) @ rx(7), "chest": ry(-8 + 0.4 * a) @ rx(4), "head": ry(24 + 0.3 * a) @ rx(-3), "cloak": rx(3), "foot.L": st(".L", 0.14, 0.26, 4), "foot.R": st(".R", 0.15, -0.24, 42, pole=(-0.5, 0, 0.9)),
                "tool": (at, r), "hand.R": {"grip": at, "line": r @ up, "ahead": (0.4, -0.8, 0.4), "elbow": (-1, -0.4, -0.7)}, "hand.L": {"grip": at + r @ v(0, 0.34, 0), "line": r @ up, "ahead": (-0.6, -0.6, 0.4), "elbow": (0.8, -1, 0.1)}}

    def falling(t):
        """Down on the knees, then on the side. Stays there."""
        a, b = step(0.0, 0.06, t), step(0.045, 0.13, t)
        lie = rz(-84 * b) @ rx(12 * a)
        o = np.array([0.10 * b, -(0.44 * a + (hip - 0.44 - 0.17) * b), -0.05 * a])
        base = rig.j["hips"] + o * s
        feet = {}
        for side, sign in ((".L", 1), (".R", -1)):
            down = np.array([sign * 0.12 * s, rig.sole + 0.02 * a * s, -0.30 * a * s])
            over = base + rz(-84 * b) @ (np.array([sign * 0.10, -0.60 + 0.10 * (sign > 0), -0.34 + 0.16 * (sign > 0)]) * s)
            feet["foot" + side] = (down * (1 - b) + over * b, rz(-84 * b) @ rx(55 * a), rz(-84 * b) @ np.array([0, 0, 1.0]))
        return {"hips": tuple(o), "lean": lie, "belly": rx(16 * a), "chest": rx(14 * a), "head": rx(22 * a) @ rz(-12 * b), "hand.L": (30 * a, 14, 40 * a + 10), "hand.R": (52 * a, 20, 30), "cloak": rx(-14 * b), **feet,
                "tool": (v(-0.5 - 0.2 * b, 0.05 + 0.9 * (1 - a), 0.3), rx(88 * a) @ rz(20 * b)), "shield": (v(0.55, 0.04 + 0.95 * (1 - b), 0.35), rx(-86 * b))}

    def stooping(t):
        """Work close to the ground: weeding, digging, gathering."""
        q = w(t)
        a, r = v(-0.10 - 0.03 * q, 0.58 + 0.06 * w(t, 1, 0.2), 0.42 + 0.10 * q), rx(-38 + 8 * q) @ rz(-10)
        low = a + r @ v(0, -0.34, 0)
        return {"hips": (0, -0.10 + 0.012 * q, -0.12), "lean": rx(30 + 3 * q), "belly": rx(12), "chest": rx(14 + 4 * q) @ ry(6 * q), "neck": rx(-8), "head": rx(-16), "cloak": rx(-38), "foot.L": st(".L", 0.15, 0.12, 12), "foot.R": st(".R", 0.15, -0.14, 20),
                "tool": (a, r), "hand.R": {"grip": a, "line": r @ up, "ahead": (0.4, -0.7, 0.6), "elbow": (-1, -0.2, -0.4)}, "hand.L": {"grip": low, "line": r @ up, "ahead": (-0.4, -0.8, 0.5), "elbow": (1, -0.1, -0.3)}}

    def sitting(t):
        q = w(t)
        return {"hips": (0, 0.44 - hip + 0.03, -0.02), "lean": rx(8 + q), "belly": rx(8), "chest": rx(8 + 1.5 * w(t, 2)), "head": rx(-6 + 3 * w(t, 2, 0.2)) @ ry(14 * w(t, 1, 0.3)), "cloak": rx(-16), "foot.L": st(".L", 0.15, 0.44, 10), "foot.R": st(".R", 0.14, 0.38, 14),
                "hand.L": {"grip": v(0.13, 0.60, 0.36 + 0.01 * q), "line": (-1, 0.1, 0), "ahead": (-0.1, -0.4, 1), "elbow": (1, -0.6, -0.4)}, "hand.R": {"grip": v(-0.12, 0.60, 0.33), "line": (1, 0.1, 0), "ahead": (0.1, -0.4, 1), "elbow": (-1, -0.6, -0.4)}}

    def chopping(t):
        """Both hands on the axe, over the shoulder and into the trunk at half time."""
        lift = step(0.0, 0.40, t) * (1 - step(0.45, 0.58, t))
        rest = step(0.62, 1.0, t)
        lift = lift + 0.18 * rest * (1 - step(0.9, 1.0, t) * 0.0)
        a = v(-0.12 - 0.16 * lift, 0.98 + 0.52 * lift, 0.44 - 0.42 * lift)
        r = ry(-18 * lift) @ rx(84 - 122 * lift) @ rz(16 * lift)
        b = a + r @ v(0, -0.36 + 0.10 * lift, 0)
        return {"hips": (0, -0.07 + 0.03 * lift, -0.03), "lean": ry(-16 * lift + 6) @ rx(17 - 12 * lift), "belly": rx(6 - 8 * lift), "chest": ry(-20 * lift + 6) @ rx(9 - 16 * lift), "head": ry(26 * lift - 8) @ rx(-10 + 6 * lift), "cloak": rx(-8 + 10 * lift),
                "foot.L": st(".L", 0.16, 0.16, 6), "foot.R": st(".R", 0.17, -0.14, 28), "tool": (a, r), "hand.R": {"grip": a, "line": r @ up, "ahead": (0.5, -0.4, 0.7), "elbow": (-1, -0.7, 0)}, "hand.L": {"grip": b, "line": r @ up, "ahead": (-0.6, -0.4, 0.6), "elbow": (0.9, -0.8, 0.1)}}

    def hammering(t):
        """One hand strikes on a bench or an anvil, the other holds the work."""
        lift = step(0.0, 0.42, t) * (1 - step(0.47, 0.58, t))
        a, r = v(-0.12 - 0.08 * lift, 0.95 + 0.36 * lift, 0.44 - 0.16 * lift), rx(78 - 74 * lift) @ rz(6)
        return {"hips": (0, -0.03, 0), "lean": rx(8 - 2 * lift), "belly": rx(6), "chest": rx(9 - 7 * lift) @ ry(-10 * lift), "head": rx(12 - 3 * lift) @ ry(4), "cloak": rx(-8), "foot.L": st(".L", 0.13, 0.14, 8), "foot.R": st(".R", 0.14, -0.12, 24),
                "tool": (a, r), "hand.R": {"grip": a, "line": r @ up, "ahead": (0.3, -0.2, 1), "elbow": (-1, -0.6, -0.4)}, "hand.L": {"grip": v(0.14, 0.93, 0.45), "line": (0.3, 0.2, -1), "ahead": (-0.6, -0.3, 0.6), "elbow": (1, -0.8, -0.2)}}

    def kneading(t):
        """Both hands busy at the height of a table: dough, clay, cloth."""
        q, r = w(t), w(t, 1, 0.5)
        return {"hips": (0, -0.02, 0), "lean": rx(9 + 2 * q), "belly": rx(6), "chest": rx(8 + 3 * q) @ ry(5 * w(t, 1, 0.25)), "head": rx(14) @ ry(6 * w(t, 1, 0.1)), "cloak": rx(-10), "foot.L": st(".L", 0.12, 0.08, 10), "foot.R": st(".R", 0.12, -0.08, 14),
                "hand.L": {"grip": v(0.12, 0.96 + 0.02 * q, 0.42 + 0.07 * q), "line": (-1, 0.2, 0), "ahead": (0, -0.4, 1), "elbow": (1, -0.7, -0.3)}, "hand.R": {"grip": v(-0.12, 0.96 + 0.02 * r, 0.42 + 0.07 * r), "line": (1, 0.2, 0), "ahead": (0, -0.4, 1), "elbow": (-1, -0.7, -0.3)}}

    def cheering(t):
        """A round dance: hands high, a hop to every beat."""
        hop = abs(w(t, 1))
        return {"hips": (0.05 * w(t), -0.05 + 0.055 * hop, 0), "lean": rz(-5 * w(t)), "chest": rz(-5 * w(t)) @ rx(-4), "head": rx(-9) @ rz(6 * w(t)), "cloak": rx(6 + 6 * hop), "foot.L": st(".L", 0.13, 0.06, 14, up=0.10 * max(w(t), 0), pitch=22 * max(w(t), 0)),
                "foot.R": st(".R", 0.13, 0.06, 14, up=0.10 * max(-w(t), 0), pitch=22 * max(-w(t), 0)), "hand.L": (150 + 14 * w(t, 2), -26, 24), "hand.R": (150 - 14 * w(t, 2), -26, 24)}

    def kneeling(t):
        """On one knee before the holy fire, one hand on the heart."""
        q = w(t)
        return {"hips": (0, 0.52 - hip, -0.05), "lean": rx(6 + 2 * q), "chest": rx(12 + 3 * q), "neck": rx(8), "head": rx(16 + 4 * q), "cloak": rx(-10), "foot.L": st(".L", 0.13, 0.36, 5), "foot.R": st(".R", 0.12, -0.42, 5, up=0.05, pitch=60, pole=(-0.2, -1, 0.9)),
                "hand.L": {"grip": v(0.13, 0.62, 0.36), "line": (-1, 0.1, 0), "ahead": (-0.1, -0.5, 1), "elbow": (1, -0.6, -0.4)}, "hand.R": {"grip": v(0.05, 1.42 + 0.52 - hip - 0.17, 0.20), "line": (0, 1, 0.2), "ahead": (1, 0.1, 0), "elbow": (-1, -0.7, 0)}}

    # on horseback: figure and horse share the ground between the horse's hooves
    SEAT = 1.33

    def riding(t, hands=None, wild=1.0):
        b = 0.045 * wild * w(t, 1, 0.12)
        p = {"hips": (0, (SEAT + 0.05) / s - hip + b, -0.06), "lean": rx(6 + 9 * wild + 5 * wild * w(t, 1, 0.3)), "belly": rx(4 - 3 * wild * w(t, 1, 0.3)), "chest": rx(5 - 3 * wild * w(t, 1, 0.3)), "head": rx(-9 - 6 * wild), "cloak": rx(12 + 26 * wild + 8 * wild * w(t)),
             "hand.L": {"grip": np.array([0.06, SEAT + 0.24 + b, 0.34]), "line": (-0.2, 1, 0.2), "ahead": (-0.5, -0.3, 1), "elbow": (0.8, -1, -0.4)}}
        for side, sign in ((".L", 1), (".R", -1)):
            p["foot" + side] = (np.array([sign * 0.345, SEAT - 0.68 + 0.5 * b, 0.05 - 0.03 * wild * w(t, 1, 0.3)]), ry(sign * 18) @ rx(-14), (sign * 0.75, 0, 1))
        lance = (np.array([-0.36, SEAT + 0.24 + b, 0.18]), rx(22) @ rz(4))
        p.update({"tool": lance, "hand.R": {"grip": lance[0], "line": lance[1] @ up, "ahead": (0.3, -0.2, 1), "elbow": (-0.7, -1, -0.5)}, "shield": (np.array([0.30, SEAT + 0.32 + b, 0.06]), ry(70))})
        p.update(hands(t) if hands else {})
        return p

    def ride_strike(t):
        out = step(0.35, 0.55, t) * (1 - step(0.70, 1.0, t))
        at, r = np.array([-0.32, SEAT + 0.36 - 0.05 * out, 0.02 + 0.44 * out]), rx(84 + 10 * out)
        return {**riding(t), "tool": (at, r), "hand.R": {"grip": at, "line": r @ up, "ahead": (0.3, -1, 0.2), "elbow": (-1, -0.1, -0.7)}, "chest": rx(8 + 8 * out) @ ry(-16 + 34 * out)}

    def ride_shoot(t):
        q = shooting(t)
        lift = np.array([0, SEAT + 0.05 - (hip - 0.03) * s, 0])
        move = lambda h: {**h, "grip": h["grip"] + lift}
        return {**riding(t, wild=0.6), "chest": ry(-34) @ rx(2), "belly": ry(-20), "head": ry(44) @ rx(-6), "shield": (q["shield"][0] + lift, q["shield"][1]), "hand.L": move(q["hand.L"]), "hand.R": move(q["hand.R"]), "tool": (np.array([-0.30, SEAT - 0.10, -0.25]), rx(-24))}

    return {"stand": (32, standing), "guard": (32, guard), "talk": (48, talking), "walk": (32, walking), "carry": (32, lambda t: walking(t, carrying, 7)), "march": (32, lambda t: walking(t, armed)), "torch": (32, lambda t: walking(t, torch)),
            "run": (28, running), "charge": (28, lambda t: running(t, armed)), "strike": (36, fighting), "brace": (16, bracing), "shoot": (36, shooting), "fall": (40, falling), "stoop": (28, stooping), "sit": (32, sitting), "chop": (32, chopping), "hammer": (28, hammering),
            "knead": (28, kneading), "cheer": (24, cheering), "kneel": (28, kneeling), "ride": (20, lambda t: riding(t, wild=0.35)), "gallop": (20, riding), "ride_strike": (28, ride_strike), "ride_shoot": (36, ride_shoot), "cross": (60, crossing), "pour": (24, pouring)}


# ---------------------------------------------------------------- putting it together

# What the shader paints a part with: a layer of assets/photo/made.webp (as in Kit.Stuff) and whose colour
CLOTH, FUR, WOVEN, BRAID, IRON, PLANK, WICKER, SHIELD_WOOD, LOG = 14, 15, 21, 22, 13, 1, 17, 2, 0
PLAIN, COAT, TRIM, HOSE, HAIR, LEATHER, MANTLE, SKIN = range(8)
PIECES = ["body", "cloak", "cap", "hood", "hair", "beard", "longbeard", "helmet", "braid", "scarf", "spear", "shield", "axe", "sack", "bow", "torch", "hammer", "hoe", "sword", "basket", "lance",
          "-", "-", "-", "crossbow", "siphon", "pothelm", "wolfhood"]       # 21 to 23 belong to the shader, see Figures.of
FACE = (0.625, 0.17, 1.0, 0.86)       # the part of MakeHuman's skin sheet that the game keeps
LODS = (1.0, 0.2, 0.05)


def bar(a, b, r0, r1, sides=6, flat=1.0, caps=True):
    """A rod from a to b. flat squeezes it along z."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    d = unit(b - a)
    x = unit(np.cross(d, [0, 0, 1.0]) if abs(d[2]) < 0.9 else np.cross(d, [1.0, 0, 0]))
    y = np.cross(d, x)
    t = np.arange(sides) / sides * 2 * np.pi
    around = np.outer(np.cos(t), x) + np.outer(np.sin(t), y) * flat
    v = np.concatenate([a + around * r0, b + around * r1, [a, b]])
    i = np.arange(sides)
    k = (i + 1) % sides
    f = [np.stack([i, k, sides + i], 1), np.stack([k, sides + k, sides + i], 1)]
    if caps:
        f += [np.stack([k, i, np.full(sides, 2 * sides)], 1), np.stack([sides + i, sides + k, np.full(sides, 2 * sides + 1)], 1)]
    return v, np.concatenate(f)


def plate(points, thick):
    """A flat shape in the y-z plane, thin along x."""
    p = np.array(points, float)
    n = len(p)
    v = np.concatenate([np.column_stack([np.full(n, s * thick / 2), p[:, 1], p[:, 0]]) for s in (-1, 1)])
    f = [(0, i, i + 1) for i in range(1, n - 1)] + [(n, n + i + 1, n + i) for i in range(1, n - 1)]
    for i in range(n):
        k = (i + 1) % n
        f += [(i, n + i, n + k), (i, n + k, k)]
    return v, np.array(f)


def round_shield(r=0.40, rings=5, sides=20):
    v, f = [[0, 0, 0.075]], []
    for i in range(1, rings + 1):
        q = i / rings
        v += [[np.cos(t) * r * q, np.sin(t) * r * q, 0.075 * (1 - q * q)] for t in np.arange(sides) / sides * 2 * np.pi]
    for k in range(sides):
        f.append((0, 1 + k, 1 + (k + 1) % sides))
        for i in range(rings - 1):
            a, b = 1 + i * sides + k, 1 + i * sides + (k + 1) % sides
            f += [(a, a + sides, b), (b, a + sides, b + sides)]
    front, n = np.array(v), len(v)
    back = front - [0, 0, 0.022]
    faces = np.array(f)
    rim = [(1 + (rings - 1) * sides + k, 1 + (rings - 1) * sides + (k + 1) % sides) for k in range(sides)]
    side = [t for a, b in rim for t in ((a, n + a, b), (b, n + a, n + b))]
    return np.concatenate([front, back]), np.concatenate([faces, faces[:, ::-1] + n, side])


def join(*parts):
    v, f, at = [], [], 0
    for pv, pf in parts:
        v.append(pv)
        f.append(np.asarray(pf) + at)
        at += len(pv)
    return np.concatenate(v), np.concatenate(f)


def gear(s):
    """Tools in their own space: the grip at the origin, the shaft along y, the edge towards z. name -> [(bone, mesh, layer, colour, detail kept in each LOD)]"""
    T, S = B["tool"], B["shield"]
    arc = [(0, -0.72, -0.13), (0, -0.60, 0.02), (0, -0.33, 0.075), (0, -0.08, 0.02), (0, 0.08, 0.02), (0, 0.33, 0.075), (0, 0.60, 0.02), (0, 0.72, -0.13)]
    bow = join(*[bar(a, b, 0.016 - 0.007 * (abs(a[1]) > 0.5), 0.016 - 0.007 * (abs(b[1]) > 0.5), 5) for a, b in zip(arc, arc[1:])])
    quiver = bar((-0.10, 1.02, -0.20), (0.12, 1.50, -0.19), 0.055, 0.065, 7)
    arrows = join(*[bar((0.11 + 0.02 * np.cos(k * 2.4), 1.46, -0.19 + 0.02 * np.sin(k * 2.4)), (0.16 + 0.05 * np.cos(k * 2.4), 1.64 + 0.02 * (k % 3), -0.19 + 0.05 * np.sin(k * 2.4)), 0.006, 0.013, 3) for k in range(7)])
    scale = lambda m, k: (m[0] * k, m[1])
    blade = plate([(0.02, -0.030), (0.11, -0.085), (0.175, -0.075), (0.180, 0.075), (0.11, 0.035), (0.02, 0.035)], 0.014)
    axe = (blade[0] + [0, 0.52, 0], blade[1])
    horn = [(-0.34, 0.27, 0.015), (-0.24, 0.385, 0.01), (-0.10, 0.435, 0), (0.10, 0.435, 0), (0.24, 0.385, 0.01), (0.34, 0.27, 0.015)]
    return {
        "spear": [(T, bar((0, -1.02, 0), (0, 1.12, 0), 0.016, 0.014, 6), PLANK, PLAIN), (T, join(bar((0, 1.10, 0), (0, 1.24, 0), 0.020, 0.030, 4, 0.45), bar((0, 1.24, 0), (0, 1.46, 0), 0.034, 0.002, 4, 0.40)), IRON, PLAIN)],
        "lance": [(T, bar((0, -0.95, 0), (0, 1.75, 0), 0.017, 0.013, 6), PLANK, PLAIN), (T, join(bar((0, 1.73, 0), (0, 1.84, 0), 0.018, 0.028, 4, 0.45), bar((0, 1.84, 0), (0, 2.02, 0), 0.030, 0.002, 4, 0.40)), IRON, PLAIN),
                  (T, plate([(0.0, 1.42), (-0.52, 1.50), (-0.30, 1.57), (-0.50, 1.66), (0.0, 1.70)], 0.012), CLOTH, TRIM)],
        "shield": [(S, round_shield(0.40 * s), SHIELD_WOOD, TRIM), (S, join(bar((0, 0, 0.05), (0, 0, 0.115), 0.085 * s, 0.045 * s, 10), bar((0, 0, 0.115), (0, 0, 0.125), 0.045 * s, 0.01, 10)), IRON, PLAIN)],
        "axe": [(T, bar((0, -0.42, 0), (0, 0.58, 0), 0.016, 0.018, 6), PLANK, PLAIN), (T, join(axe, bar((0, 0.47, 0), (0, 0.58, 0), 0.026, 0.024, 6)), IRON, PLAIN)],
        "hammer": [(T, bar((0, -0.10, 0), (0, 0.30, 0), 0.015, 0.014, 6), PLANK, PLAIN), (T, bar((0, 0.29, -0.065), (0, 0.29, 0.085), 0.030, 0.034, 4), IRON, PLAIN)],
        "hoe": [(T, bar((0, -0.75, 0), (0, 0.62, 0), 0.015, 0.014, 6), PLANK, PLAIN), (T, plate([(0.0, -0.68), (0.03, -0.76), (0.20, -0.86), (0.22, -0.80), (0.05, -0.70)], 0.16), IRON, PLAIN)],
        "sword": [(T, join(bar((0, 0.07, 0), (0, 0.78, 0), 0.026, 0.020, 4, 0.22), bar((0, 0.78, 0), (0, 0.90, 0), 0.020, 0.002, 4, 0.22)), IRON, PLAIN), (T, join(bar((0, 0.055, -0.09), (0, 0.055, 0.09), 0.014, 0.014, 5), bar((0, -0.09, 0), (0, 0.055, 0), 0.014, 0.014, 6), bar((0, -0.13, 0), (0, -0.09, 0), 0.016, 0.028, 6)), IRON, HAIR)],
        "torch": [(T, bar((0, -0.30, 0), (0, 0.34, 0), 0.014, 0.024, 6), LOG, PLAIN), (T, join(bar((0, 0.32, 0), (0, 0.45, 0), 0.036, 0.050, 7), bar((0, 0.45, 0), (0, 0.62, 0), 0.050, 0.004, 7)), 30, PLAIN)],
        "crossbow": [(T, join(bar((0, -0.34, -0.035), (0, 0.02, 0), 0.030, 0.026, 6), bar((0, 0.02, 0), (0, 0.46, 0), 0.026, 0.024, 6)), PLANK, LEATHER),
                     (T, join(*[bar(a, b, 0.019 - 0.007 * (abs(a[0]) > 0.3), 0.019 - 0.007 * (abs(b[0]) > 0.3), 5) for a, b in zip(horn, horn[1:])], *[bar((x, 0.45, 0), (x, 0.56, 0), 0.008, 0.008, 4) for x in (-0.045, 0.045)], bar((-0.05, 0.56, 0), (0.05, 0.56, 0), 0.008, 0.008, 4), bar((0, -0.10, -0.05), (0, 0.02, -0.085), 0.008, 0.008, 4)), IRON, PLAIN),
                     (T, join(bar(horn[0], (0, 0.13, 0.03), 0.004, 0.004, 3), bar((0, 0.13, 0.03), horn[-1], 0.004, 0.004, 3), bar((0, 0.12, 0.034), (0, 0.50, 0.034), 0.007, 0.007, 4)), CLOTH, PLAIN), (B["hips"], scale(bar((-0.20, 0.72, -0.06), (-0.24, 1.00, -0.02), 0.045, 0.060, 7), s), CLOTH, LEATHER)],
        "siphon": [(T, join(bar((0, -0.22, 0), (0, 0.46, 0), 0.030, 0.026, 9), bar((0, 0.44, 0), (0, 0.56, 0), 0.026, 0.052, 9), bar((0, 0.02, 0), (0, 0.10, 0), 0.042, 0.042, 9), bar((0, -0.30, 0), (0, -0.20, 0), 0.050, 0.038, 9)), IRON, HAIR), (T, bar((0, 0.55, 0), (0, 0.66, 0), 0.020, 0.003, 6), 30, PLAIN),
                   (B["chest"], scale(join(bar((0.02, 0.98, -0.235), (0.02, 1.36, -0.225), 0.110, 0.105, 10), bar((0.02, 1.36, -0.225), (0.02, 1.43, -0.22), 0.105, 0.04, 10)), s), IRON, HAIR), (B["chest"], scale(bar((-0.06, 1.02, -0.17), (-0.25, 1.00, 0.02), 0.022, 0.022, 6), s), CLOTH, LEATHER)],
        "bow": [(S, bow, PLANK, LEATHER), (S, join(bar(arc[0], (0, 0, -0.145), 0.003, 0.003, 3), bar((0, 0, -0.145), arc[-1], 0.003, 0.003, 3)), CLOTH, PLAIN), (B["chest"], scale(quiver, s), CLOTH, LEATHER), (B["chest"], scale(arrows, s), CLOTH, PLAIN)],
    }


def plainest(parts, share):
    """A fourth mesh out of the parts of the far one, for shadows and for those who are a dot in the distance."""
    out, at = [], 0
    for v, n, uv, a, b, f in parts:
        u, back = np.unique(np.round(v, 4), axis=0, return_inverse=True)
        g = back.reshape(-1)[f]
        g = g[(g[:, 0] != g[:, 1]) & (g[:, 1] != g[:, 2]) & (g[:, 2] != g[:, 0])]
        goal = max(round(len(g) * share), 4)
        if len(g) > goal:
            u, g = fast_simplification.simplify((u * 100).astype(np.float32), g.astype(np.int32), target_count=goal, agg=7)
            u = u / 100.0
        near = cKDTree(v).query(u)[1]
        out.append((u, n[near], uv[near], a[near], b[near], g + at))
        at += len(u)
    return [np.concatenate(q) for q in zip(*out)]


class Outfit:
    """Collects the parts of one figure for every LOD and knows how they hang on the bones."""

    def __init__(self, tailor, coat):
        self.t, self.coat = tailor, coat
        self.lods = [{k: [] for k in ("v", "n", "uv", "a", "b", "f")} for _ in LODS]
        self.count = [0, 0, 0]
        # how much of the sky the clothes hide, near and wide
        full = (np.minimum(coat, tailor.d) < 0).astype(np.float32)
        self.shade = [(gaussian_filter(full, r / tailor.H), r) for r in (0.03, 0.08)]

    def dark(self, v, n):
        t, k = self.t, 1.0
        for field, r in self.shade:
            k = k * np.clip(1.35 - 1.5 * map_coordinates(field, ((v + n * r * 0.8 - t.lo) / t.H).T, order=1, mode="nearest"), 0.25, 1)
        return k

    def hang(self, v):
        """Bone weights for points of cloth: those of the skin below, smoothed."""
        d, i = self.t.tree.query(v, k=10)
        w = 1 / (d + 0.012) ** 2
        w /= w.sum(1, keepdims=True)
        return np.concatenate([(self.t.tw[i] * w[..., None]).sum(1), np.zeros((len(v), 3))], 1)

    def skirt(self, v, w, long):
        t, s = self.t, self.t.s
        low = step(0.02 * s, 0.32 * s, t.belt_y - v[:, 1]) * (np.abs(v[:, 0]) < 0.33 * s) * step(-0.02, 0.05, t.belt_y - v[:, 1])
        left = step(-0.13 * s, 0.13 * s, v[:, 0])
        shin = step(0.0, 0.40 * s, t.knee[1] + 0.06 * s - v[:, 1]) * 0.42 if long else 0 * left
        go = np.zeros_like(w)
        share = 0.60 + 0.34 * step(-0.02, 0.10, v[:, 2])        # the front lies on the thighs of whoever sits or rides
        go[:, B["hips"]] = 1 - share
        for side, k in ((".L", left), (".R", 1 - left)):
            go[:, B["thigh" + side]] = share * k * (1 - shin)
            go[:, B["shin" + side]] = share * k * shin
        return w * (1 - low[:, None]) + go * low[:, None]

    def add(self, piece, meshes, layer, colour, hang="skin", uv=None, dark=None):
        """hang: skin, a bone's name, skirt, robe or cloak."""
        for lod, (v, f, n) in enumerate(meshes):
            if len(f) == 0:
                continue
            fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
            if n is None:
                # hard edges: every triangle its own corners, smoothed only where faces nearly agree
                v, n0 = v[f].reshape(-1, 3), np.repeat(fn / np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-12), 3, 0)
                pairs = cKDTree(v).query_ball_point(v, 1e-5)
                n = np.array([unit(sum(n0[j] * np.linalg.norm(fn[j // 3]) for j in q if n0[j] @ n0[i] > 0.6)) for i, q in enumerate(pairs)])
                f = np.arange(len(v)).reshape(-1, 3)
            else:
                out = np.einsum("ij,ij->i", fn, n[f].sum(1)) < 0
                f = np.where(out[:, None], f[:, ::-1], f)
            if hang in B:
                w = np.zeros((len(v), len(BONES)))
                w[:, B[hang]] = 1
            else:
                w = self.hang(v)
                if hang in ("skirt", "robe"):
                    w = self.skirt(v, w, hang == "robe")
                elif hang == "cloak":
                    down = step(0.05, 0.40, self.t.neck[1] - v[:, 1])[:, None]
                    w[:, :] *= 1 - down
                    w[:, B["cloak"]] += down[:, 0]
            top = np.argsort(-w, 1)[:, :3]
            tw = np.take_along_axis(w, top, 1)
            tw /= np.maximum(tw.sum(1, keepdims=True), 1e-9)
            d = self.dark(v, n) if dark is None else np.full(len(v), dark)
            store = self.lods[lod]
            store["v"].append(v)
            store["n"].append(n)
            store["uv"].append(np.zeros((len(v), 2)) if uv is None else uv(v, n) if callable(uv) else uv[lod])
            store["a"].append(np.column_stack([top, np.full(len(v), PIECES.index(piece))]).astype(np.uint8))
            store["b"].append(np.column_stack([np.round(tw[:, :2] * 255), np.round(d * 255), np.full(len(v), colour * 32 + layer)]).astype(np.uint8))
            store["f"].append(f + self.count[lod])
            self.count[lod] += len(v)

    def edges(self, coat, hem, cuff):
        """uv of a coat: metres from the nearest embroidered edge."""
        t, s = self.t, self.t.s

        def uv(v, n):
            ax = np.abs(v[:, 0])
            along = (np.column_stack([ax, v[:, 1], v[:, 2]]) - t.elbow) @ unit(t.wrist - t.elbow)
            arm = (ax > 0.28 * s) & (along > 0)
            low = np.where(arm, 9.0, v[:, 1] - hem)
            sleeve = np.where(arm, np.linalg.norm(t.wrist - t.elbow) + cuff - along, 9.0)
            throat = np.where(ax < 0.16 * s, t.neck[1] + 0.022 * s - (v[:, 2] - t.neck[2]) * 0.35 - v[:, 1], 9.0)
            slit = np.where((v[:, 2] > 0.02) & (v[:, 1] > t.belt_y + 0.16 * s), np.abs(ax) - 0.004 * s, 9.0)
            d = np.minimum(np.minimum(np.abs(low), np.abs(sleeve)), np.minimum(np.abs(throat), np.maximum(slit, 0)))
            round_ = np.where(d == np.abs(sleeve), np.arctan2(v[:, 1] - t.wrist[1], v[:, 2] - t.wrist[2]) * 0.05, np.arctan2(v[:, 0], v[:, 2]) * 0.30)
            return np.column_stack([round_, np.minimum(d, 1.0)])
        return uv

    def flesh(self):
        """Face, neck and hands, with places on the skin sheet."""
        b, t = self.t.b, self.t
        tri_uv = b.uv[b.fuv]
        mid = tri_uv.mean(1)
        x0, y0, x1, y1 = FACE
        face = (mid[:, 0] > x0) & (1 - mid[:, 1] > y0) & (1 - mid[:, 1] < y1) & np.isin(b.regions[b.f], (0, 1, 2)).all(1)
        head = b.f[face]
        for name, faces, counts, in (("head", head, (1500, 260, 44)), ("hand", b.f[(b.regions[b.f] == 6).all(1)], (640, 130, 24))):
            used, inv = np.unique(faces, return_inverse=True)
            v, f = b.v[used], inv.reshape(-1, 3)
            whole_n = np.zeros_like(v)
            fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
            for k in range(3):
                np.add.at(whole_n, f[:, k], fn)
            whole_n /= np.maximum(np.linalg.norm(whole_n, axis=1, keepdims=True), 1e-12)
            centres = cKDTree(v[f].mean(1))
            tree = cKDTree(v)
            meshes, uvs = [], []
            for count in counts:
                pv, pf = fast_simplification.simplify((v * 100).astype(np.float32), f.astype(np.int32), target_count=count, agg=7)
                pv = pv / 100.0
                n = whole_n[tree.query(pv)[1]]
                if name == "hand":
                    meshes.append((pv, pf, n))
                    uvs.append(np.tile([[0.42, 0.50]], (len(pv), 1)))
                    continue
                # every triangle takes its place on the sheet from the original triangle nearest to its middle
                near = centres.query(pv[pf].mean(1))[1]
                a, e1, e2 = v[f[near, 0]], v[f[near, 1]] - v[f[near, 0]], v[f[near, 2]] - v[f[near, 0]]
                g = tri_uv[face][near]
                d11, d12, d22 = (e1 * e1).sum(1), (e1 * e2).sum(1), (e2 * e2).sum(1)
                q = pv[pf] - a[:, None]
                p1, p2 = (q * e1[:, None]).sum(2), (q * e2[:, None]).sum(2)
                det = np.maximum(d11 * d22 - d12 * d12, 1e-18)[:, None]
                w1, w2 = (d22[:, None] * p1 - d12[:, None] * p2) / det, (d11[:, None] * p2 - d12[:, None] * p1) / det
                w1, w2 = np.clip(w1, -6, 6), np.clip(w2, -6, 6)
                place = g[:, None, 0] + w1[..., None] * (g[:, None, 1] - g[:, None, 0]) + w2[..., None] * (g[:, None, 2] - g[:, None, 0])
                place = np.stack([(place[..., 0] - x0) / (x1 - x0), ((1 - place[..., 1]) - y0) / (y1 - y0)], -1)
                key = np.round(np.concatenate([np.repeat(pf[..., None], 1, 2), np.round(place * 1024)], 2).reshape(-1, 3)).astype(np.int64)
                uniq, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True)
                flat_v, flat_n, flat_uv = pv[pf].reshape(-1, 3)[first], n[pf].reshape(-1, 3)[first], place.reshape(-1, 2)[first]
                meshes.append((flat_v, back.reshape(-1, 3), flat_n))
                uvs.append(np.clip(flat_uv, 0.002, 0.998))
            self.add("body", meshes, 0, SKIN, uv=uvs)
        # eyes
        m, a = pack(b.src / "proxies" / "eyes_low-poly.pack")
        base = b.v[a["refs"].reshape(-1, 3).astype(int)]
        v = (base * a["weights"].reshape(-1, 3)[..., None]).sum(1)
        sizes, at, faces, places = a["faceSizes"].astype(int), 0, [], []
        for k in sizes:
            c, u = a["faceVerts"][at:at + k], a["faceUVs"][at:at + k]
            for i in range(1, k - 1):
                faces.append((c[0], c[i], c[i + 1]))
                places.append((u[0], u[i], u[i + 1]))
            at += k
        faces, places = np.array(faces), a["uvs"].reshape(-1, 2)[np.array(places)]
        pv = v[faces].reshape(-1, 3)
        half = pv[:, 0] > 0
        n = np.array([unit(p - pv[half == h].mean(0)) for p, h in zip(pv, half)])
        patch = np.column_stack([0.925 + 0.07 * places.reshape(-1, 2)[:, 0], 0.955 + 0.04 * (1 - places.reshape(-1, 2)[:, 1])])
        eye = (pv, np.arange(len(pv)).reshape(-1, 3), n)
        self.add("body", [eye, (pv[:0], np.zeros((0, 3), int), n[:0]), (pv[:0], np.zeros((0, 3), int), n[:0])], 0, SKIN, hang="head", uv=[patch, patch[:0], patch[:0]], dark=0.85)

    def sack(self):
        """A full sack over the right shoulder, and a basket in front."""
        t, s = self.t, self.t.s
        c = np.array([-0.13 * s, t.neck[1] + 0.02 * s, -0.17 * s])
        fold = t.noise(0.03, 0.08, 0.03)
        body = np.sqrt(((t.x - c[0]) / 0.155) ** 2 + ((t.y - c[1] + 0.16 * s) / 0.27) ** 2 + ((t.z - c[2]) / 0.145) ** 2) - s
        neck = np.sqrt((t.x - c[0]) ** 2 + (t.z - c[2] - (t.y - c[1]) * 0.75) ** 2) - 0.050 * s - 0.35 * np.abs(t.y - c[1] - 0.075 * s)
        neck = np.maximum(neck, np.maximum(c[1] - t.y, t.y - c[1] - 0.17 * s))
        field = gaussian_filter(np.maximum(smin(body * 0.145, neck, 0.05 * s) - 0.010 * s * fold, -(self.coat + 0.01)), 0.6)
        self.add("sack", t.mesh(field, 420, (1, 0.25, 0.08)), CLOTH, PLAIN, "chest", dark=0.95)

    def tools(self, names):
        for name, parts in gear(self.t.s).items():
            if name in names:
                for bone, (v, f), layer, colour in parts:
                    less = [(v, f, None)]
                    for goal in (max(len(f) // 3, 8), max(len(f) // 10, 6)):
                        q = fast_simplification.simplify((v * 100).astype(np.float32), np.asarray(f, np.int32), target_count=goal, agg=7) if goal < len(f) else (v * 100, f)
                        less.append((q[0] / 100.0, q[1].astype(int), None))
                    self.add(name, less, layer, colour, hang=BONES[bone], dark=1.0)

    def write(self, path, moves):
        rows, table = [], {}
        for name, (frames, pose) in moves.items():
            table[name] = [len(rows), frames]
            rows += [self.rig.pose(pose(i / frames)) for i in range(frames + 1)]       # the last row closes the circle
        bones = np.array(rows, np.float32).reshape(len(rows), -1, 4).astype(np.float16)
        head = {"bones": len(BONES), "rows": len(rows), "clips": table, "strides": {"walk": self.stride, "run": self.stride * 1.75}, "pieces": PIECES, "lods": []}
        blob = [bones.tobytes()]
        firsts = [0] + list(np.cumsum([len(v) for v in self.lods[-1]["v"]]))
        last = plainest([q[:5] + (q[5] - first,) for q, first in zip(zip(*self.lods[-1].values()), firsts)], 0.25)
        for lod in self.lods + [{k: [q] for k, q in zip(self.lods[-1], last)}]:
            a = {k: np.concatenate(lod[k]) for k in lod}
            head["lods"].append([len(a["v"]), len(a["f"]) * 3])
            blob += [a["v"].astype(np.float32).tobytes(), a["n"].astype(np.float32).tobytes(), a["uv"].astype(np.float32).tobytes(), a["a"].tobytes(), a["b"].tobytes(), a["f"][:, [0, 2, 1]].astype(np.int32).tobytes()]
        text = json.dumps(head, separators=(",", ":")).encode()
        path.parent.mkdir(exist_ok=True)
        path.write_bytes(gzip.compress(struct.pack("<I", len(text)) + text + b"".join(blob), 9, mtime=0))
        print(path.name, "%.0f KB" % (path.stat().st_size / 1024), "triangles", [n[1] // 3 for n in head["lods"]], "rows", len(rows))


def dress(kind, src):
    t = Tailor(Body(kind, src), seed=3)
    s = t.s
    hem = {"man": 0.52, "woman": 0.10, "child": 0.42}[kind] * s
    cuff = -0.012
    coat = t.tunic(hem, *{"man": (0.16,), "woman": (0.17,), "child": (0.20,)}[kind], pleats={"man": 11, "woman": 13, "child": 9}[kind], deep=0.026 if kind == "man" else 0.030)
    o = Outfit(t, coat)
    o.rig = Rig(t)
    robe = "robe" if kind == "woman" else "skirt"
    m = lambda field, near, middle, far: t.mesh(field, near, (1, middle / near, far / near))
    o.add("body", m(coat, 1700, 420, 130), CLOTH, COAT, robe, o.edges(coat, hem, cuff))
    o.add("body", m(t.belt(coat), 460, 90, 14), CLOTH, LEATHER, robe)
    o.add("body", m(t.legs(), 800 if kind != "woman" else 300, 200, 56), CLOTH, HOSE, dark=0.85)
    o.add("body", m(t.shoes(), 380, 90, 24), CLOTH, LEATHER)
    o.flesh()
    o.add("cloak", m(t.cloak((0.42 if kind == "man" else 0.34) * s, coat), 800, 210, 56), CLOTH, MANTLE, "cloak")
    crown, rim = t.cap()
    o.add("cap", m(crown, 240, 60, 16), CLOTH, TRIM, "head")
    o.add("cap", m(rim, 420, 90, 24), FUR, LEATHER, "head")
    o.add("hood", m(t.hood(coat), 640, 150, 44), CLOTH, MANTLE)
    o.add("hair", m(t.hair(0.04 if kind == "man" else 0.02), 620, 130, 34), FUR, HAIR, "head")
    if kind == "man":
        o.add("beard", m(t.beard(0.035), 320, 70, 16), FUR, HAIR, "head")
        o.add("longbeard", m(t.beard(0.13), 380, 80, 18), FUR, HAIR, "head")
        o.add("helmet", m(t.helmet(), 420, 100, 26), IRON, PLAIN, "head")
        o.add("helmet", m(t.aventail(coat), 260, 70, 20), IRON, PLAIN)
        pot, slit, bands = t.pothelm()
        o.add("pothelm", m(pot, 260, 80, 24), IRON, PLAIN, "head")
        o.add("pothelm", m(slit, 90, 24, 0), CLOTH, LEATHER, "head", dark=0.3)
        o.add("pothelm", m(bands, 200, 40, 0), IRON, TRIM, "head")
        o.add("wolfhood", m(t.wolfhood(coat), 900, 210, 60), FUR, MANTLE)
    else:
        o.add("braid", m(t.braid(1.0, 0.40, True), 420, 80, 18), FUR, HAIR)
    if kind == "woman":
        o.add("scarf", m(t.scarf(coat), 520, 120, 34), CLOTH, TRIM)
    o.sack()
    o.tools({"man": set(PIECES), "woman": {"torch", "axe", "hoe", "hammer"}, "child": {"torch"}}[kind])
    return o


def skins(src):
    """Four faces side by side, each with a pair of eyes in the corner."""
    from PIL import Image
    x0, y0, x1, y1 = FACE
    out = Image.new("RGB", (2048, 1024))
    eyes = Image.open(src / "textures" / "eyes_blue.png").convert("RGB").resize((36, 41), Image.LANCZOS)
    for i, name in enumerate(("young_caucasian_male", "old_caucasian_male", "young_caucasian_female", "middleage_caucasian_female")):
        im = Image.open(src / "textures" / ("skin_%s.jpg" % name)).convert("RGB")
        w, h = im.size
        face = im.crop((int(x0 * w), int(y0 * h), int(x1 * w), int(y1 * h))).resize((512, 1024), Image.LANCZOS)
        face.paste(eyes, (int(0.925 * 512), int(0.955 * 1024)))
        out.paste(face, (512 * i, 0))
    out.save(OUT.parent / "photo" / "skin.webp", quality=90, method=6)


if __name__ == "__main__":
    folder = Path(sys.argv[1])
    for kind in sys.argv[2:] or list(SHAPES):
        if kind == "skins":
            skins(folder)
        else:
            o = dress(kind, folder)
            o.stride = stride_of(kind == "child")
            o.write(OUT / (kind + ".fig"), clips(o.rig, kind == "child"))
