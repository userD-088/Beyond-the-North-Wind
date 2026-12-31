#!/usr/bin/env python3
"""Carves the frames, boards, buttons and embroidered linen of the surface into assets/ui, at twice the size they are shown.
usage: surface.py <folder with the photographs that photos.py fetched>     Needs numpy, Pillow and opencv-python-headless."""
import sys
from pathlib import Path
import cv2
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "assets" / "ui"
STORE = Path(sys.argv[1]).resolve()
OUT.mkdir(exist_ok=True)
rng = np.random.default_rng(7)

NIGHT, HONEY, DARK = (0.082, 0.088, 0.135), (0.62, 0.40, 0.19), (0.27, 0.165, 0.095)
RED, BLUE, GOLD, LINEN = (0.56, 0.13, 0.09), (0.10, 0.40, 0.40), (0.86, 0.62, 0.26), (0.905, 0.850, 0.735)


def photo(name, part, size):
    f = next(p for p in [STORE / "ph" / name / (part + ".jpg"), STORE / "acgz" / name / f"{name}_1K-JPG_{part}.jpg"] if p.exists())
    a = cv2.imread(str(f), cv2.IMREAD_UNCHANGED).astype(np.float32) / 255
    a = cv2.resize(a, (size, size), interpolation=cv2.INTER_AREA)
    return a if a.ndim == 2 else a[..., ::-1]


def grain(w, h, amount=1.0):
    """Light and dark of a planed board, 1 on the average. Tiles every 512 pixels."""
    g = photo("dark_wood", "Diffuse", 512).mean(-1)
    g = g / cv2.blur(np.pad(g, 60, "wrap"), (121, 121))[60:-60, 60:-60]
    g = np.tile(g, (h // 512 + 1, w // 512 + 1))[:h, :w]
    return np.clip(1 + (g - 1) * amount, 0.25, 2.2)[..., None]


def blur(a, s):
    return cv2.GaussianBlur(a, (0, 0), s, borderType=cv2.BORDER_REPLICATE)


def lit(color, h, relief=1.0, shine=0.12):
    """The colour of something carved, with light from the upper left. h is its height in pixels."""
    h = h.astype(np.float32) * relief
    dx, dy = np.gradient(h, axis=1), np.gradient(h, axis=0)
    n = np.stack([-dx, -dy, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    l = np.array([-0.45, -0.62, 0.64]); l /= np.linalg.norm(l)
    light = np.clip((n * l).sum(-1), 0, 1) / l[2]
    dim = np.clip(1 - (blur(h, 5) - h) * 0.10, 0.35, 1.15)
    half = l + np.array([0, 0, 1]); half /= np.linalg.norm(half)
    gloss = np.clip((n * half).sum(-1), 0, 1) ** 40
    return np.clip(color * (0.36 + 0.68 * light)[..., None] * dim[..., None] + (gloss * shine)[..., None], 0, 1)


def grid(w, h):
    y, x = np.mgrid[0:h, 0:w].astype(np.float32); return x + 0.5, y + 0.5


def rounded(w, h, inset, r):
    """How far inside a rounded rectangle each pixel lies, negative outside."""
    x, y = grid(w, h)
    qx, qy = np.abs(x - w / 2) - (w / 2 - inset - r), np.abs(y - h / 2) - (h / 2 - inset - r)
    return -(np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r)


def step(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def over(under, color, a):
    a = a[..., None] if a.ndim == 2 else a; return under * (1 - a) + np.asarray(color) * a


def save(name, rgb, alpha=None):
    a = np.ones(rgb.shape[:2]) if alpha is None else alpha
    Image.fromarray((np.dstack([np.clip(rgb, 0, 1), np.clip(a, 0, 1)]) * 255 + 0.5).astype(np.uint8), "RGBA").save(OUT / (name + ".webp"), quality=90, method=6, exact=True)
    print(name, rgb.shape[1], "x", rgb.shape[0])


def shaded(rgb, inside, out, dark=0.55, soft=9.0):
    """Puts a soft shadow under everything that is inside. Returns colour and alpha."""
    a = np.clip(inside + 0.5, 0, 1)
    s = blur(np.roll(a, 5, 0).astype(np.float32), soft) * dark
    alpha = a + (1 - a) * s
    return rgb * (a / np.maximum(alpha, 1e-3))[..., None], alpha


def teeth(along, across, period):
    """Chip carving: a zigzag ridge between two rows of cut-out triangles. across runs from 0 to 1. Returns height 0..1."""
    z = np.abs((along / period) % 1 - 0.5) * 2
    return 1 - step(0.10, 0.34, np.abs(across - (0.16 + 0.68 * z)))


def rosette(x, y, r):
    """A sun with eight straight rays, height 0..1."""
    d, a = np.hypot(x, y) / r, np.arctan2(y, x)
    ray = 1 - np.abs(((a / (2 * np.pi) * 8) % 1) - 0.5) * 2
    return np.where(d < 0.34, 1 - (d / 0.34) ** 2 * 0.35, step(0.10, 0.22, ray * (1.15 - d) - 0.12) * step(0.36, 0.44, d) * step(0.98, 0.90, d))


def board():
    """Night-blue boards in a carved frame, 26 wide. The corners are 72, then comes a tile of 512."""
    pad, f, edge = 24, 26, 72; w = 2 * edge + 512
    x, y = grid(w, w)
    into = rounded(w, w, pad, 10)
    ground = np.asarray(NIGHT) * np.roll(grain(w, w, 1.15), (0, 0), (0, 1)) ** 1.1
    ground = over(ground, (0, 0, 0), 0.55 * step(20, 0, into - f))
    side = np.minimum(np.minimum(x, w - x), np.minimum(y, w - y))
    along = np.where(np.minimum(y, w - y) < np.minimum(x, w - x), x, y) - edge
    t = np.clip((into - 3) / (f - 9), 0, 1)
    cut = teeth(along, t, 32)
    h = 5.0 * step(0, 4, into) * step(f, f - 3.5, into) + 3.2 * cut * step(3, 5, into) * step(f - 5, f - 8, into)
    wood = np.asarray(HONEY) * 0.72 * grain(w, w, 0.8)
    paint = over(np.asarray(RED) * 0.72 * grain(w, w, 0.5), wood, cut)
    frame = np.where((t > 0.02)[..., None] & (t < 0.98)[..., None], paint, wood)
    for cx in (pad + 15, w - pad - 15):          # a small sun in every corner
        for cy in (pad + 15, w - pad - 15):
            u, v = x - cx, y - cy; d = np.hypot(u, v); on = d < 17
            s = rosette(u, v, 14.5)
            h = np.where(on, 4.5 + 4.0 * step(17, 15, d) * np.where(d < 14.5, s, 1.0), h)
            frame = np.where(on[..., None], np.where((d < 14)[..., None], over(np.asarray(BLUE) * 0.62 * np.ones_like(frame), np.asarray(GOLD), step(0.35, 0.65, s)), wood * 1.15), frame)
            into = np.where(on, np.maximum(into, np.minimum(17 - d, 20)), into)
    solid = lit(frame, h, 0.85)
    near = into < f
    for cx in (pad + 15, w - pad - 15):
        for cy in (pad + 15, w - pad - 15):
            near |= np.hypot(x - cx, y - cy) < 17
    img = np.where(near[..., None], solid, ground)
    save("board", *shaded(img, into, pad))


def beam():
    """What hangs over the whole picture: boards with a carved verge below, cut into tongues."""
    w, body, verge = 512, 100, 56
    h = body + verge; x, y = grid(w, h)
    ground = np.asarray(NIGHT) * grain(w, h, 1.15) ** 1.1
    ground = over(ground, (0, 0, 0), 0.5 * step(body - 18, body, y))
    u = (x / 32) % 1 - 0.5
    tongue = body + 28 + 13 * (1 - (np.abs(u) * 2) ** 2.2) + 5 * step(0.16, 0.0, np.abs(u))      # how far down it reaches
    into = tongue - y
    hole = np.hypot(u * 32, (y - body - 27) * 1.0) - 3.6
    into = np.minimum(into, np.where(y > body + 15, hole, 99))
    t = np.clip((y - body - 2) / 15, 0, 1)
    cut = teeth(x, t, 32)
    hgt = 5 * step(body - 1, body + 3, y) * step(0, 4, into) + 3 * cut * step(0.03, 0.12, t) * step(0.97, 0.88, t)
    wood = np.asarray(HONEY) * 0.74 * grain(w, h, 0.8)
    band = np.where(((t > 0.03) & (t < 0.97))[..., None], over(np.asarray(RED) * 0.74 * grain(w, h, 0.5), wood, cut), wood)
    tip = step(body + 20, body + 22, y) * step(body + 24, body + 22, y)
    band = over(band, np.asarray(BLUE) * 0.9, tip * 0.9)
    img = np.where((y < body)[..., None], ground, lit(band, hgt, 0.85))
    a = np.clip(into + 0.5, 0, 1); a[: body + 2] = 1
    s = blur(np.roll(np.pad(a, ((0, 0), (40, 40)), "wrap"), 7, 0).astype(np.float32), 5)[:, 40:-40] * 0.55
    alpha = a + (1 - a) * s
    save("beam", img * (a / np.maximum(alpha, 1e-3))[..., None], alpha)


def plank(name, color, amount=0.9, rim=None, alpha=1.0, flat=False):
    """A button: a small planed board with a bevelled edge."""
    w, h = 144, 104; pad = 6
    into = rounded(w, h, pad, 11)
    g = np.roll(grain(w, h, amount), 40, 0)
    c = np.asarray(color) * g
    hgt = (2.0 if flat else 4.5) * step(0, 7, into) - 1.2 * step(7.5, 9, into) * step(11.5, 10, into)
    img = lit(c, hgt, 0.75, 0.05)
    img = over(img, (0.03, 0.02, 0.02), 0.75 * step(2.2, 0.6, into))
    if rim:
        img = over(img, rim, 0.95 * step(1.2, 2.2, into) * step(5.4, 4.2, into))
    rgb, a = shaded(img, into, pad, 0.45, 3.0)
    save(name, rgb, a * alpha)


def slot(name, color, rim, alpha=1.0, glow=0.0):
    """A niche for a picture, cut into the board."""
    w = 112; into = rounded(w, w, 3, 10); x, y = grid(w, w)
    c = np.asarray(color) * grain(w, w, 0.7)
    c = over(c, (0, 0, 0), 0.62 * step(16, 0, np.minimum(y - 3, (x - 3) * 1.4)) * step(0, 2, into))
    c = over(c, (1, 0.9, 0.7), 0.10 * step(10, 0, np.minimum(w - 3 - y, w - 3 - x)))
    c = c + np.asarray(GOLD) * (glow * step(60, 0, np.hypot(x - w / 2, y - w / 2)))[..., None]
    c = over(c, rim, step(0, 0.8, into) * step(4.4, 3.4, into))
    save(name, c, np.clip(into + 0.5, 0, 1) * alpha)


# --- linen -------------------------------------------------------------------

def linen(w, h, color):
    n = photo("rough_linen", "Diffuse", 512).mean(-1); n = n / blur(n, 30)
    n = np.clip(1 + (n - 1) * 1.5, 0.8, 1.2)
    f = np.fft.fftfreq(512)[:, None] ** 2 + np.fft.fftfreq(512)[None] ** 2; f[0, 0] = 1       # soft stains that tile as well
    s = np.fft.ifft2(np.fft.fft2(rng.normal(size=(512, 512))) / f ** 0.75).real; s = (s - s.mean()) / s.std()
    n = n * (1 + 0.014 * s)
    return np.asarray(color) * np.tile(n, (h // 512 + 1, w // 512 + 1))[:h, :w, None]


CRANE = """
..........###
..........#.#
..........#..
.........##..
..####..##...
.########....
#########....
..######.....
....###......
....#.#......
....#..#.....
....#..#.....
...##.##....."""
DEER = """
.#.#..#.#....
.#.#..#.#....
..####.##....
....#.#......
....###......
..#####.....#
..###########
......#######
......#######
......##...##
......#.....#
......#.....#
.....##....##"""
TREE = """
....#....
...###...
..#.#.#..
....#....
..#####..
.#..#..#.
....#....
.#######.
#...#...#
....#....
....#....
...###...
..#####.."""
FIELD = """
......#......
.....###.....
....##.##....
...##...##...
..##..o..##..
.##..ooo..##.
##..ooooo..##
.##..ooo..##.
..##..o..##..
...##...##...
....##.##....
.....###.....
......#......"""
SUN = """
......#......
.#....#....#.
..#..###..#..
...#######...
...##...##...
..##..o..##..
####.ooo.####
..##..o..##..
...##...##...
...#######...
..#..###..#..
.#....#....#.
......#......"""
WAVE = """
#.......
##.....#
.##...##
..##.##.
...###..
....#..."""


def art(text):
    return np.array([[".#o".index(c) for c in row] for row in text.strip("\n").split("\n")])


def stitched(img, marks, x0, y0, s=4, main=RED, second=BLUE):
    """Cross stitches of s pixels each on the cloth."""
    u, v = np.meshgrid(np.arange(s) + 0.5, np.arange(s) + 0.5)
    k = s * 3; big = np.zeros((k, k), np.float32)              # one stitch, drawn large and made small
    cv2.line(big, (1, k - 2), (k - 2, 1), 0.72, 5, cv2.LINE_AA); cv2.line(big, (1, 1), (k - 2, k - 2), 1.0, 5, cv2.LINE_AA)
    one = cv2.resize(big, (s, s), interpolation=cv2.INTER_AREA)
    for r, c in zip(*np.nonzero(marks)):
        y, x = y0 + r * s, x0 + c * s
        col = np.asarray(main if marks[r, c] == 1 else second) * rng.uniform(0.88, 1.16)
        p = img[y:y + s, x:x + s]
        a = np.clip(one * 1.25, 0, 1)[..., None]
        p[:] = p * (1 - a) + col * (0.72 + 0.42 * one[..., None]) * a
        img[y + s - 1, x:x + s] *= 0.90
    return img


def sheet():
    """The cloth of the large pages, embroidered all round. 10 of shadow, 36 of border, then a tile of 256."""
    pad, b = 20, 76; w = 2 * (pad + b) + 512
    into = rounded(w, w, pad, 5)
    img = np.roll(linen(w, w, LINEN), (pad + b, pad + b), (0, 1)).copy()
    tree, field, sun = art(TREE), art(FIELD), art(SUN)
    bands = []
    for beast in (art(DEER), art(CRANE)):                             # deer above, cranes below, always two at a tree
        bands.append(np.zeros((13, 64), int))
        for a, at in [(field, 0), (beast[:, ::-1], 17), (tree, 34), (beast, 47)]:
            bands[-1][:, at:at + a.shape[1]] = np.maximum(bands[-1][:, at:at + a.shape[1]], a)
    side = np.zeros((16, 13), int); side[1:14] = field
    lo, far = pad + 14, w - pad - 14 - 52
    for i in range(2):
        for y, band in zip((lo, far), bands):
            stitched(img, band, pad + b + i * 256, y)
    for i in range(8):
        for x in (lo, far):
            stitched(img, side, x, pad + b + i * 64)
    for x in (lo, far):
        for y in (lo, far):
            stitched(img, sun, x, y)
    line = np.tile([1, 1, 0, 0], 128)[None]
    for y in (pad + 8, w - pad - 10):                                 # the hem is held by a running stitch
        for i in range(0, 512, 16):
            img[y:y + 2, pad + b + i:pad + b + i + 9] = np.asarray(RED) * 0.9
            img[pad + b + i:pad + b + i + 9, y:y + 2] = np.asarray(RED) * 0.9
    inner = into - (b - 6)
    img = over(img, RED, 0.85 * step(-1.6, -0.6, inner) * step(1.6, 0.6, inner))
    img = over(img, (0.25, 0.16, 0.08), 0.20 * step(46, 0, into) + 0.35 * step(5, 0, into))
    save("sheet", *shaded(img, into, pad, 0.6, 8.0))


def patch(name, color, seam, wide=1.0, band=0):
    """A piece of cloth sewn on: cards and the word of the elders. The middle is a tile of 512."""
    pad = 8; left = band * 4 + 12 if band else 0; w, h = 552 + left, 552
    into = rounded(w, h, pad, 9)
    img = linen(w, h, color).copy()
    x, y = grid(w, h)
    along = np.where(np.minimum(y, h - y) < np.minimum(x, w - x), x, y)
    img = over(img, seam, 0.85 * step(6.0, 7.0, into) * step(8.0 + wide, 7.0 + wide, into) * (((along - 20) % 16) < 10))
    if band:
        img = stitched(img, np.tile(art(WAVE).T, (17, 1))[:134], pad + 10, 8)
    img = over(img, (0.30, 0.20, 0.10), 0.22 * step(14, 0, into) + 0.30 * step(2.5, 0, into))
    save(name, *shaded(img, into, pad, 0.42, 3.5))


def news(name, ribbon):
    w, h = 160, 104; pad = 6
    into = rounded(w, h, pad, 9); x, y = grid(w, h)
    img = lit(np.asarray(NIGHT) * 1.25 * np.roll(grain(w, h, 1.1), 90, 0), 3.0 * step(0, 6, into), 0.7, 0.03)
    cloth = np.asarray(ribbon) * (0.86 + 0.14 * np.sin(y * np.pi / 2))[..., None]
    img = np.where((x < pad + 14)[..., None], cloth, img)
    img = over(img, GOLD, 0.8 * step(pad + 13, pad + 14, x) * step(pad + 17, pad + 16, x))
    img = over(img, (0.02, 0.02, 0.03), 0.6 * step(2.2, 0.6, into))
    save(name, *shaded(img, into, pad, 0.45, 3.0))


def medal(name, ring, field, shine=1.0):
    """A painted sign on two cords for each of the large pages."""
    w, h = 112, 124; x, y = grid(w, h); cx, cy, r = w / 2, h - 58, 50
    d = np.hypot(x - cx, y - cy)
    g = grain(w, h, 0.8)
    c = np.where((d < r * 0.80)[..., None], np.asarray(field) * g, np.asarray(ring) * g)
    c = np.where(((d > r * 0.76) & (d < r * 0.83))[..., None], np.asarray(GOLD) * 0.95 * g, c)
    hgt = 5 * step(r, r - 5, d) - 3.0 * step(r * 0.84, r * 0.76, d)
    img = lit(c * shine, hgt, 0.85, 0.08)
    inside = r - d
    for s in (-1, 1):                           # the cords
        q = np.abs(x - (cx + s * (17 + (20 - y) * 0.12))) - 2.4
        cord = (y < 26) & (d > r - 2)
        img = np.where((cord & (q < 0.5))[..., None], np.asarray(HONEY) * (0.7 + 0.3 * np.sin((y + x * 1.4) * 1.3))[..., None], img)
        inside = np.where(cord, np.maximum(inside, -q), inside)
    save(name, *shaded(img, inside, 6, 0.5, 4.0))


def ring():
    """A slice of a tree with bark and all: the year goes round on it."""
    w = 208; pic = photo("TreeEnd002", "Color", 1024); a = photo("TreeEnd002", "Opacity", 1024)
    a = a if a.ndim == 2 else a[..., 0]
    ys, xs = np.nonzero(a > 0.5); cy, cx = (ys.min() + ys.max()) / 2, (xs.min() + xs.max()) / 2
    # the bark is pulled into a true circle
    x, y = grid(w, w); u, v = x - w / 2, y - w / 2; ang = np.arctan2(v, u); d = np.hypot(u, v) / 96.0
    reach = np.zeros(720)
    for i in range(720):
        t = np.arange(0, 720) * 1.0; px = np.clip(cx + np.cos(i * np.pi / 360) * t, 0, 1023).astype(int); py = np.clip(cy + np.sin(i * np.pi / 360) * t, 0, 1023).astype(int)
        reach[i] = np.nonzero(a[py, px] > 0.5)[0].max()
    reach = cv2.GaussianBlur(np.tile(reach, 3)[None].astype(np.float32), (0, 0), 6)[0, 720:1440]
    far = np.interp((ang % (2 * np.pi)) * 360 / np.pi, np.arange(721), np.append(reach, reach[0]))
    m = cv2.remap(pic.astype(np.float32), (cx + np.cos(ang) * d * far * 0.985).astype(np.float32), (cy + np.sin(ang) * d * far * 0.985).astype(np.float32), cv2.INTER_AREA)
    m = np.clip(m * np.array([1.02, 0.88, 0.72]), 0, 1)
    img = m * (0.82 + 0.30 * step(1.3, -0.6, (u + v) / 96))[..., None]
    img = over(img, (0.10, 0.06, 0.03), 0.55 * step(0.93, 1.0, d))
    save("ring", *shaded(img, (1.0 - d) * 96, 6, 0.55, 5.0))


board(); beam(); sheet(); ring()
plank("button", DARK, 0.65); plank("button_hover", np.asarray(DARK) * 1.4, 0.65, rim=GOLD); plank("button_down", np.asarray(RED) * 0.78, 0.5, rim=GOLD); plank("button_off", np.asarray(DARK) * 0.62, 0.5, alpha=0.55, flat=True)
slot("slot", np.asarray(NIGHT) * 0.72, np.asarray(HONEY) * 0.42); slot("slot_hover", np.asarray(NIGHT) * 1.25, np.asarray(GOLD) * 0.95, glow=0.10)
slot("slot_down", np.asarray(RED) * 0.72, GOLD, glow=0.08); slot("slot_off", np.asarray(NIGHT) * 0.55, np.asarray(HONEY) * 0.22, 0.75)
patch("patch", (0.955, 0.920, 0.835), np.asarray(HONEY) * 0.75); patch("patch_bright", (0.985, 0.945, 0.845), RED, 2.0); patch("note", (0.930, 0.885, 0.780), np.asarray(HONEY) * 0.75, band=7)
news("news_good", BLUE); news("news_bad", RED)
medal("medal", np.asarray(RED) * 0.72, np.asarray(NIGHT) * 1.3); medal("medal_hover", np.asarray(RED) * 0.95, np.asarray(BLUE) * 0.75); medal("medal_down", np.asarray(GOLD) * 0.9, np.asarray(RED) * 0.8)
