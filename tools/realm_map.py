"""Draws the map of the realm in ink and washes on parchment:  python3 tools/realm_map.py
Reads where towns, places and neighbours lie from data/ and keeps their surroundings clear. Writes assets/realm.webp."""
import json, math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H, SS = 2048, 1280, 2
INK = (74, 44, 28)
rng = np.random.default_rng(11)


def noise(scale, seed, octaves=4):
    r = np.random.default_rng(seed)
    out, amp = np.zeros((H, W)), 1.0
    for o in range(octaves):
        s = max(scale / 2 ** o, 2)
        small = r.random((int(H / s) + 3, int(W / s) + 3))
        big = ndimage.zoom(small, s, order=3)[:H, :W]
        out += (big - 0.5) * amp
        amp *= 0.5
    return out


def spots():
    list_ = []
    for name in ("plots", "places", "peoples"):
        for key, d in json.load(open(f"{ROOT}/data/{name}.json")).items():
            if "map" in d:
                list_.append((d["map"][0] * W, d["map"][1] * H, {"plots": 26, "places": 44, "peoples": 52}[name] + (22 if key == "home" else 0)))
    return list_


def curve(points, n=60):
    """A smooth line through all points (Catmull-Rom), trembling like a hand."""
    p = np.array(points, float) * (W, H)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, n, endpoint=False):
            a, b, c, d = p[i - 1:i + 3]
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out = np.array(out)
    k = np.arange(len(out))
    wob = np.stack([sum(np.sin(k / f + s) * a for f, a, s in ((5.0, 1.6, 1), (13.0, 4.5, 2), (31.0, 7.0, 3))) * (1 + 0 * k),
                    sum(np.sin(k / f + s) * a for f, a, s in ((6.0, 1.6, 4), (11.0, 4.5, 5), (27.0, 7.0, 6)))], 1)
    ease = np.minimum(1, np.minimum(k, k[::-1]) / 40.0)[:, None]
    return out + wob * ease


SEAS = [
    [(-.05, .27), (.04, .29), (.10, .285), (.145, .24), (.175, .17), (.17, .08), (.19, -.05), (.245, -.05), (.25, .05), (.262, .13), (.31, .175), (.40, .185), (.405, .20), (.31, .215), (.27, .235),
     (.255, .29), (.215, .318), (.16, .345), (.12, .40), (.05, .41), (-.05, .40)],
    [(.385, 1.05), (.385, .985), (.41, .955), (.445, .945), (.50, .935), (.53, .955), (.565, .96), (.60, .935), (.64, .95), (.70, .985), (.74, 1.05)],
    [(.86, 1.05), (.875, .955), (.92, .915), (.97, .93), (1.05, .90), (1.05, 1.05)],
    [(.355, .30), (.375, .275), (.40, .285), (.402, .315), (.38, .335), (.358, .325)],
    [(.445, .215), (.462, .20), (.482, .208), (.478, .232), (.455, .238)],
    [(.56, -.05), (.565, .03), (.60, .055), (.64, .035), (.655, -.05)],
]
RIVERS = [      # width at the mouth, then the way from the spring to the mouth
    (13, [(.375, .43), (.43, .44), (.50, .485), (.56, .505), (.572, .55), (.53, .615), (.468, .675), (.485, .76), (.515, .835), (.485, .905), (.478, .95)]),
    (7, [(.745, .30), (.70, .355), (.655, .375), (.60, .418), (.572, .465), (.56, .505)]),
    (12, [(.515, .245), (.575, .225), (.66, .235), (.735, .23), (.80, .30), (.865, .385), (.915, .455), (.905, .56), (.845, .66), (.82, .76), (.87, .85), (.90, .93)]),
    (6, [(.985, .22), (.96, .32), (.915, .455)]),
    (9, [(.235, .72), (.265, .64), (.25, .54), (.262, .46), (.225, .39), (.205, .33)]),
    (6, [(.44, .36), (.41, .34), (.39, .32)]),
    (5, [(.37, .29), (.36, .24), (.345, .20)]),
    (6, [(.625, .16), (.612, .10), (.60, .04)]),
    (7, [(.27, .76), (.335, .80), (.37, .87), (.405, .96)]),
    (5, [(.68, .62), (.63, .665), (.56, .71), (.50, .765)]),
    (6, [(.02, .72), (.085, .60), (.10, .50), (.10, .40)]),
]


def main():
    yy, xx = np.mgrid[0:H, 0:W]
    # --- land and water
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)
    for sea in SEAS:
        d.polygon([(x * W, y * H) for x, y in sea], fill=255)
    wx, wy = noise(90, 1) * 62, noise(90, 2) * 62
    soft = ndimage.gaussian_filter(np.asarray(img, float), 9)
    sea = ndimage.map_coordinates(soft, [np.clip(yy + wy, 0, H - 1), np.clip(xx + wx, 0, W - 1)], order=1) > 127
    from_coast = ndimage.distance_transform_edt(sea)
    to_coast = ndimage.distance_transform_edt(~sea)

    # --- parchment
    base = np.array([222, 197, 150], float)
    fibre = ndimage.gaussian_filter(rng.random((H, W)), (0.7, 5)) + ndimage.gaussian_filter(rng.random((H, W)), (5, 0.7))
    fibre = (fibre - fibre.mean()) / fibre.std()
    stain = noise(330, 5, 5)
    shade = 1 + 0.018 * fibre + 0.17 * stain
    edge = np.minimum(np.minimum(xx, W - xx) / (W * .5), np.minimum(yy, H - yy) / (H * .5))
    shade *= 0.80 + 0.20 * np.clip(edge * 5 + noise(120, 6) * 0.9, 0, 1)
    paper = base[None, None] * shade[..., None]

    # --- washes: how the land lies
    def wash(cx, cy, rx, ry, seed):
        r = np.hypot((xx / W - cx) / rx, (yy / H - cy) / ry) + noise(110, seed) * 0.75
        return np.clip(1.25 - r, 0, 1) ** 0.8 * ~sea

    def paint(mask, colour, strength):
        nonlocal paper
        grain = 0.86 + 0.28 * np.clip(noise(26, 9, 3) + 0.5, 0, 1)
        m = np.clip(mask * strength * grain, 0, 1)[..., None]
        paper = paper * (1 - m) + paper * (np.array(colour) / 200.0) * m

    forest = np.maximum.reduce([wash(.52, .27, .27, .17, 20), wash(.68, .18, .30, .16, 21), wash(.42, .52, .13, .16, 22), wash(.33, .22, .14, .15, 23), wash(.06, .13, .12, .13, 24), wash(.13, .56, .13, .14, 25), wash(.80, .28, .16, .16, 26), wash(.62, .46, .14, .10, 27)])
    steppe = np.maximum.reduce([wash(.62, .77, .26, .16, 30), wash(.85, .72, .18, .20, 31), wash(.42, .82, .13, .10, 32)])
    bog = np.maximum(wash(.375, .415, .072, .075, 33), wash(.33, .47, .05, .05, 34))
    high = np.maximum.reduce([wash(.18, .72, .13, .12, 35), wash(.645, .61, .06, .07, 36), wash(.97, .18, .07, .18, 37), wash(.05, .10, .07, .14, 38), wash(.72, .335, .06, .055, 39), wash(.80, .92, .06, .06, 40)])
    tundra = wash(.62, .06, .34, .11, 41)
    paint(forest, (138, 158, 104), 0.62)
    paint(steppe, (214, 176, 92), 0.55)
    paint(bog, (120, 146, 128), 0.70)
    paint(high, (166, 132, 104), 0.62)
    paint(tundra, (190, 200, 206), 0.55)
    # the sea is darkest along the shore
    deep = np.where(sea, 0.40 + 0.55 * np.exp(-from_coast / 26.0) + 0.10 * noise(70, 12), 0)
    m = np.clip(deep, 0, 1)[..., None]
    paper = paper * (1 - m) + paper * (np.array([104, 150, 158]) / 200.0) * m
    warm = np.where(~sea, np.exp(-to_coast / 16.0) * 0.30, 0)[..., None]
    paper = paper * (1 - warm) + paper * (np.array([176, 140, 90]) / 200.0) * warm

    out = Image.fromarray(np.clip(paper, 0, 255).astype(np.uint8)).resize((W * SS, H * SS), Image.BICUBIC)
    draw = ImageDraw.Draw(out, "RGBA")

    def line(points, width, colour=INK, alpha=235):
        q = [(float(x) * SS, float(y) * SS) for x, y in points]
        draw.line(q, fill=colour + (alpha,), width=max(1, round(width * SS)), joint="curve")

    # --- rivers
    taken = np.zeros((H, W), bool)
    shore = np.argwhere(sea & (from_coast < 3))[:, ::-1].astype(float)
    known = [shore]
    for width, way in RIVERS:
        p = curve(way)
        goal = np.vstack(known)       # it ends in the sea or in another river
        near = goal[np.argmin(np.hypot(*(goal - p[-1]).T))]
        k = np.linspace(0, 1, 50)[:, None] ** 2
        p[-50:] += (near - p[-1]) * k
        known.append(p)
        n = len(p)
        for i in range(n - 1):
            w = 2.0 + (width - 2.0) * (i / n) ** 0.7
            a, b = p[i], p[i + 1]
            x, y = int(np.clip(a[0], 0, W - 1)), int(np.clip(a[1], 0, H - 1))
            taken[max(y - 9, 0):y + 10, max(x - 9, 0):x + 10] = True
            if not sea[y, x]:
                line([a, b], w + 2.6, INK, 255)
        for i in range(n - 1):
            w = 2.0 + (width - 2.0) * (i / n) ** 0.7
            x, y = int(np.clip(p[i][0], 0, W - 1)), int(np.clip(p[i][1], 0, H - 1))
            if from_coast[y, x] < 9:
                line([p[i], p[i + 1]], w, (112, 150, 152), 255)
        for i in range(8, n - 14, 23):       # the current
            line(p[i:i + 9] + (0.8, 0.6), 0.8, (60, 92, 100), 150)

    # --- the shore: one strong line and three that fade out to sea
    rim = np.asarray(out).astype(float)
    big = lambda a: ndimage.zoom(a, SS, order=1)
    away = big(from_coast - to_coast)
    for at, wide, dark in ((0.0, 1.5, 0.95), (8.0, 0.75, 0.55), (17.0, 0.65, 0.40), (28.0, 0.55, 0.28)):
        m = (np.clip(wide + 0.6 - np.abs(away - at), 0, 1) * dark)[..., None]
        rim = rim * (1 - m) + np.array(INK) * m
    out = Image.fromarray(np.clip(rim, 0, 255).astype(np.uint8))
    draw = ImageDraw.Draw(out, "RGBA")

    # --- signs for woods, hills and grass, the far ones first
    for x, y, r in spots():
        taken |= np.hypot(xx - x, (yy - y - r * 0.35) * 1.15) < r
    taken |= to_coast < 9
    under = np.asarray(out.resize((W, H), Image.BOX))

    def fill(points, x, y, tone, alpha=235):
        c = under[int(np.clip(y, 0, H - 1)), int(np.clip(x, 0, W - 1))] * np.array(tone)
        draw.polygon([(float(a) * SS, float(b) * SS) for a, b in points], fill=tuple(int(v) for v in np.clip(c, 0, 255)) + (alpha,))

    j = lambda s=1.0: float(rng.normal(0, s))

    def spruce(x, y, s):
        fill([(x, y - s), (x + s * .36, y - s * .08), (x - s * .36, y - s * .08)], x, y, (0.80, 0.93, 0.74))
        fill([(x, y - s), (x + s * .36, y - s * .08), (x + s * .02, y - s * .08)], x, y, (0.60, 0.74, 0.58))
        line([(x, y - s), (x, y + s * .06)], 1.0)
        for i in range(5):
            t = (i + 1) / 5
            w, h = s * .36 * t, y - s + s * .90 * t
            line([(x, h - s * .13), (x - w * .6 + j(.4), h - s * .04), (x - w + j(.6), h + j(.6))], 0.95)
            line([(x, h - s * .13), (x + w * .6 + j(.4), h - s * .04), (x + w + j(.6), h + j(.6))], 1.35)

    def pine(x, y, s):
        line([(x, y), (x + j(.6), y - s * .55), (x + j(.8), y - s * .8)], 1.4)
        for k, (dx, dy, r) in enumerate(((0, .86, .27), (-.17, .68, .19), (.18, .70, .20))):
            p = [(x + s * dx + math.cos(a) * s * r * (1.1 + j(.05)), y - s * dy + math.sin(a) * s * r * .52) for a in np.linspace(0, math.tau, 11)]
            fill(p, x, y, (0.68, 0.84, 0.64))
            line(p, 1.0)

    def oak(x, y, s):
        line([(x - s * .06, y), (x - s * .04, y - s * .4)], 1.5)
        line([(x + s * .07, y), (x + s * .04, y - s * .4)], 1.5)
        p = []
        for i in range(8):
            a0 = i / 8 * math.tau
            for t in np.linspace(0, 1, 5):
                a = a0 + t * math.tau / 8
                r = s * (.33 + .075 * math.sin(t * math.pi))
                p.append((x + math.cos(a) * r * 1.18, y - s * .66 + math.sin(a) * r))
        p.append(p[0])
        fill(p, x, y, (0.86, 0.94, 0.70))
        line(p, 1.15)
        for i in range(4):
            line([(x + s * (.10 + .07 * i), y - s * (.80 - .10 * i)), (x + s * (.20 + .05 * i), y - s * (.60 - .08 * i))], 0.8, INK, 170)

    def birch(x, y, s):
        line([(x, y), (x, y - s * .62)], 2.6, (236, 226, 204), 255)
        line([(x - 1.6, y), (x - 1.2, y - s * .62)], 0.8)
        line([(x + 1.6, y), (x + 1.2, y - s * .62)], 0.8)
        p = [(x + math.cos(a) * s * .26 * (1 + .12 * math.sin(a * 5)), y - s * .72 + math.sin(a) * s * .36) for a in np.linspace(0, math.tau, 18)]
        fill(p, x, y, (0.96, 1.02, 0.70))
        line(p, 1.0)

    def hill(x, y, s):
        p = [(x - s + 2 * s * t, y - math.sin(t * math.pi) ** 1.3 * s * .62 + j(.5)) for t in np.linspace(0, 1, 15)]
        fill(p, x, y, (0.98, 0.95, 0.90))
        line(p, 1.6)
        for i in range(7):
            t = .54 + i * .06
            top = (x - s + 2 * s * t, y - math.sin(t * math.pi) ** 1.3 * s * .62)
            line([top, (top[0] + s * .09, top[1] + s * (.16 + .05 * i) * (1.25 - t) * 2.0)], 0.85, INK, 190)

    def mountain(x, y, s):
        peak = (x + j(3), y - s * 1.05)
        left = [(x - s * .8, y), (x - s * .5, y - s * .38 + j(2)), (x - s * .22, y - s * .72 + j(2)), peak]
        right = [peak, (x + s * .18, y - s * .74 + j(2)), (x + s * .42, y - s * .40 + j(2)), (x + s * .85, y)]
        fill(left + right[1:], x, y, (1.03, 1.02, 1.02))
        fill([peak, (x + s * .05, y - s * .5), (x - s * .02, y)] + right[::-1][:3], x, y, (0.74, 0.70, 0.70))
        line(left, 1.5)
        line(right, 2.1)
        line([peak, (x + s * .02, y - s * .66), (x - s * .05, y - s * .40), (x + s * .02, y - s * .15)], 1.1)
        for i in range(6):
            t = .15 + i * .13
            q = (peak[0] + (x + s * .85 - peak[0]) * t, peak[1] + (y - peak[1]) * t)
            line([q, (q[0] - s * .16, q[1] + s * .20)], 0.8, INK, 190)

    def grass(x, y, s):
        for i in range(5):
            line([(x + (i - 2) * s * .10, y), (x + (i - 2) * s * .20 + j(1), y - s * (.42 - abs(i - 2) * .09))], 0.95, (120, 84, 36), 220)

    def reed(x, y, s):
        for i in range(4):
            top = (x + (i - 1.5) * s * .17 + j(.8), y - s * (.50 + .10 * (i % 2)))
            line([(x + (i - 1.5) * s * .13, y), top], 0.9)
            line([top, (top[0], top[1] + s * .14)], 2.4)
        for k in range(3):
            line([(x - s * (.5 - k * .12), y + s * .08 * (k + 1)), (x + s * (.45 - k * .10), y + s * .08 * (k + 1))], 0.9, (60, 92, 100), 210)

    points = []
    cell = {}
    for _ in range(26000):
        x, y = rng.random() * (W - 30) + 15, rng.random() * (H - 40) + 34
        ix, iy = int(x), int(y)
        if sea[iy, ix] or taken[iy, ix] or taken[max(iy - 14, 0), ix]:
            continue
        hi, fo, st, bo, tu = high[iy, ix], forest[iy, ix], steppe[iy, ix], bog[iy, ix], tundra[iy, ix]
        if bo > .35:
            kind, gap, s = reed, 26, 24
        elif hi > .30 and hi > fo * .8:
            far = x < W * .10 and y < H * .25 or x > W * .9
            kind, gap, s = (mountain, 46, 40) if far else (hill, 40, 27)
        elif fo > .30 and rng.random() < fo * 1.25:
            south = y / H + noise_mix[iy, ix] * .25
            kind = spruce if south < .33 else (pine if south < .40 else (birch if rng.random() < .3 else oak))
            gap, s = 17, 27 + 5 * rng.random()
            if x / W < .30 and y / H > .4:
                kind = oak if rng.random() < .6 else spruce
        elif st > .30 or tu > .35:
            kind, gap, s = grass, 34, 24
        elif rng.random() < .10:
            kind, gap, s = (oak if y > H * .45 else spruce), 60, 27
        else:
            continue
        key = (int(x // 20), int(y // 20))
        if any((x - a) ** 2 + ((y - b) * 1.25) ** 2 < max(gap, g) ** 2 for k in range(-3, 4) for l in range(-3, 4) for a, b, g in cell.get((key[0] + k, key[1] + l), [])):
            continue
        cell.setdefault(key, []).append((x, y, gap))
        points.append((y, x, kind, s))
    for y, x, kind, s in sorted(points, key=lambda e: e[0]):
        kind(x, y, s)

    # --- what sails and flies there
    def ship(x, y, s, look=1):
        hull = [(x - look * s, y - s * .30), (x - look * s * .8, y - s * .02), (x - look * s * .4, y + s * .14), (x + look * s * .4, y + s * .14), (x + look * s * .8, y - s * .04), (x + look * s * 1.05, y - s * .46)]
        fill(hull, x, y, (1.25, 1.02, 0.80), 255)
        line(hull, 1.7)
        line([hull[-1], (hull[-1][0] + look * s * .17, hull[-1][1] - s * .02), (hull[-1][0] + look * s * .15, hull[-1][1] + s * .07)], 1.5)
        line([hull[1], (x, y + s * .03), hull[-2]], 1.0)
        line([(x, y), (x, y - s * 1.35)], 1.5)
        sail = [(x - s * .55, y - s * 1.22), (x + s * .55, y - s * 1.22), (x + s * .62 + look * s * .12, y - s * .75), (x + s * .52, y - s * .28), (x - s * .52, y - s * .28), (x - s * .48 + look * s * .12, y - s * .75), (x - s * .55, y - s * 1.22)]
        fill(sail, x, y, (1.5, 1.36, 1.25), 255)
        for i in range(3):
            a, b = -.40 + i * .37, -.40 + i * .37 + .17
            fill([(x + s * a, y - s * 1.22), (x + s * b, y - s * 1.22), (x + s * b + look * s * .12, y - s * .75), (x + s * b, y - s * .28), (x + s * a, y - s * .28), (x + s * a + look * s * .12, y - s * .75)], x, y, (1.05, 0.42, 0.36), 235)
        line(sail, 1.2)
        for i in range(3):
            q = x - s * 1.3 + i * s * .95
            line([(q, y + s * .30), (q + s * .16, y + s * .22), (q + s * .34, y + s * .30), (q + s * .5, y + s * .23)], 1.0, (50, 84, 92), 230)

    ship(.215 * W, .20 * H, 30)
    ship(.075 * W, .355 * H, 26, -1)
    ship(.60 * W, .985 * H, 27, -1)
    for i in range(9):      # cranes on their way south
        x, y = .125 * W + (i - 4) * 17, .845 * H + abs(i - 4) * 9.5
        line([(x - 9, y - 4 + j(.8)), (x - 3, y - 2), (x, y + 1), (x + 3, y - 2), (x + 9, y - 4 + j(.8))], 1.5)
        line([(x, y + 1), (x + 1, y + 7)], 1.0)

    # --- the sun shows where noon is: straight rays, a calm face
    cx, cy, r = .945 * W, .745 * H, 27.0
    for i in range(24):
        a = i / 24 * math.tau
        far = (88 if i % 6 == 0 else (62 if i % 3 == 0 else 50)) if i % 24 != 6 else 104
        w = .085 if i % 6 == 0 else .06
        tip = (cx + math.cos(a) * far, cy + math.sin(a) * far)
        foot = [(cx + math.cos(a + e) * (r + 5), cy + math.sin(a + e) * (r + 5)) for e in (-w, w)]
        fill([foot[0], tip, foot[1]], cx, cy, (0.92, 0.52, 0.40) if i % 2 == 0 else (1.05, 0.86, 0.52), 240)
        line([foot[0], tip, foot[1]], 1.1)
    ring = lambda q, n=48: [(cx + math.cos(a) * q, cy + math.sin(a) * q) for a in np.linspace(0, math.tau, n)]
    fill(ring(r + 4), cx, cy, (1.08, 0.88, 0.52), 255)
    line(ring(r + 4), 2.0)
    line(ring(r), 1.0)
    for s in (-1, 1):
        line([(cx + s * 13, cy - 6), (cx + s * 9, cy - 9), (cx + s * 5, cy - 6)], 1.3)
        line([(cx + s * 12, cy - 3), (cx + s * 9, cy - 1.5), (cx + s * 6, cy - 3)], 1.2)
    line([(cx, cy - 6), (cx - 2.5, cy + 4), (cx + 1.5, cy + 5)], 1.2)
    line([(cx - 7, cy + 11), (cx, cy + 14), (cx + 7, cy + 11)], 1.4)

    small = np.asarray(out.resize((W, H), Image.LANCZOS)).astype(float)
    small *= (1 + 0.020 * fibre)[..., None]       # the ink sinks into the skin
    Image.fromarray(np.clip(small, 0, 255).astype(np.uint8)).save(f"{ROOT}/assets/realm.webp", quality=86, method=6)
    print("assets/realm.webp", os.path.getsize(f"{ROOT}/assets/realm.webp") // 1024, "kB", len(points), "signs")


noise_mix = noise(140, 77)
if __name__ == "__main__":
    main()
