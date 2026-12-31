#!/usr/bin/env python3
"""Draws the game's two textures: tileable noise and a sheet of leaves, needles, grass, flowers and twigs. Needs numpy and Pillow."""
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "assets"
rng = np.random.default_rng(7)
N = 512
def spectrum(beta, sx=1.0, sy=1.0, lo=0.0):
    f = np.fft.fft2(rng.standard_normal((N, N)))
    fx, fy = np.meshgrid(np.fft.fftfreq(N) * N * sx, np.fft.fftfreq(N) * N * sy)
    r = np.sqrt(fx * fx + fy * fy); r[0, 0] = 1
    a = r ** (-beta); a[r < lo] = 0; a[0, 0] = 0
    v = np.real(np.fft.ifft2(f * a))
    v = np.argsort(np.argsort(v.ravel())).reshape(N, N) / (N * N - 1)   # even histogram
    return v
def worley(cells):
    pts = (np.stack(np.meshgrid(range(cells), range(cells)), -1).reshape(-1, 2) + rng.random((cells * cells, 2))) * N / cells
    best = np.full((N, N), 1e9); second = np.full((N, N), 1e9)
    yy, xx = np.mgrid[0:N, 0:N]
    for px, py in pts:
        dx = np.abs(xx - px); dx = np.minimum(dx, N - dx)
        dy = np.abs(yy - py); dy = np.minimum(dy, N - dy)
        d = np.hypot(dx, dy)
        second = np.minimum(second, np.maximum(best, d)); best = np.minimum(best, d)
    return np.clip((second - best) / (N / cells) * 1.6, 0, 1)       # 0 on the cracks
r = spectrum(1.25)
g = worley(9)
b = spectrum(0.95, sx=9.0, sy=1.0)     # long streaks along x: the grain of wood
a = rng.random((N, N))
Image.fromarray((np.stack([r, g, b, a], -1) * 255).astype(np.uint8), "RGBA").save(OUT / "noise.png")

S, K = 256, 4
random.seed(3)
def tile(draw_on):
    im = Image.new("RGBA", (S * K, S * K), (0, 0, 0, 0)); draw_on(ImageDraw.Draw(im), im)
    im = im.resize((S, S), Image.LANCZOS)
    # bleed colour outwards so mipmaps get no dark rims
    arr = np.asarray(im).astype(float); rgb, al = arr[..., :3], arr[..., 3:]
    blur = np.asarray(im.filter(ImageFilter.GaussianBlur(9))).astype(float)
    fill = np.where(blur[..., 3:] > 1, blur[..., :3], 200)
    rgb = np.where(al > 40, rgb, fill)
    return Image.fromarray(np.concatenate([rgb, al], -1).clip(0, 255).astype(np.uint8), "RGBA")
def leaf(d, x, y, l, w, ang, shade):
    pts = []
    for t in np.linspace(0, 1, 9): pts.append((t, math.sin(math.pi * t ** 0.8) * w))
    for t in np.linspace(1, 0, 9): pts.append((t, -math.sin(math.pi * t ** 0.8) * w))
    c, s = math.cos(ang), math.sin(ang)
    d.polygon([(x + (px * l) * c - py * s, y + (px * l) * s + py * c) for px, py in pts], fill=(shade, shade, shade, 255))
def birch(d, im):
    m = S * K / 2
    for i in range(150):
        a0 = random.random() * math.tau; r0 = math.sqrt(random.random()) * m * 0.80
        leaf(d, m + math.cos(a0) * r0, m + math.sin(a0) * r0, random.uniform(62, 98), random.uniform(18, 27), a0 + random.gauss(0, 1.0), int(random.uniform(150, 255)))
def needles(d, im):
    m = S * K / 2
    for i in range(520):
        a0 = random.random() * math.tau; r0 = random.random() ** 0.7 * m * 0.62
        x, y = m + math.cos(a0) * r0, m + math.sin(a0) * r0; g0 = int(random.uniform(120, 255)); b0 = a0 + random.gauss(0, 0.7); l = random.uniform(110, 190)
        d.line([(x, y), (x + math.cos(b0) * l, y + math.sin(b0) * l)], fill=(g0, g0, g0, 255), width=9)
def grass(d, im):
    for i in range(46):
        x = random.uniform(0.2, 0.8) * S * K; h = random.uniform(0.35, 0.97) * S * K; lean = (x / (S * K) - 0.5) * 420 + random.gauss(0, 90); w = random.uniform(9, 17)
        left, right = [], []
        for t in np.linspace(0, 1, 8):
            px, py = x + lean * t * t, S * K - h * t; ww = w * (1 - t) + 1
            left.append((px - ww, py)); right.append((px + ww, py))
        g0 = int(random.uniform(150, 255)); d.polygon(left + right[::-1], fill=(g0, g0, g0, 255))
def fireweed(d, im):
    # grey = leaf and stem, tinted green by the shader; reddish = blossom
    for x0 in (0.3, 0.52, 0.74):
        x = x0 * S * K; h = random.uniform(0.8, 0.98) * S * K; lean = random.gauss(0, 60)
        P = lambda t: (x + lean * t * t, S * K - h * t)
        for t in np.linspace(0, 1, 40)[:-1]: d.line([P(t), P(t + 0.026)], fill=(150, 150, 150, 255), width=10)
        for t in np.linspace(0.12, 0.55, 13):
            for side in (0, math.pi): leaf(d, *P(t), 120 * (1.1 - t), 13, side + (0.5 if side else -0.5) + random.gauss(0, 0.2), int(random.uniform(130, 200)))
        for t in np.linspace(0.55, 1.0, 34):
            px, py = P(t); rad = 26 * (1.25 - t)
            for k in range(3):
                qx, qy = px + random.gauss(0, 34 * (1.3 - t)), py + random.gauss(0, 8)
                c = random.uniform(0.75, 1.0); d.ellipse([qx - rad, qy - rad, qx + rad, qy + rad], fill=(int(255 * c), int(60 * c), int(170 * c), 255))
def twigs(d, im):
    # hangs from the middle of the upper edge
    def grow(x, y, a, long, wide, depth):
        for step in range(7):
            nx, ny = x + math.cos(a) * long / 7, y + math.sin(a) * long / 7
            g0 = int(random.uniform(170, 255)); d.line([(x, y), (nx, ny)], fill=(g0, g0, g0, 255), width=max(int(wide), 4))
            x, y, wide = nx, ny, wide * 0.90
            a += (math.pi / 2 - a) * 0.10 + random.gauss(0, 0.10)      # everything bends down in the end
            if depth and step > 0:
                for side in (-1, 1):
                    if random.random() < 0.72: grow(x, y, a + side * random.uniform(0.35, 0.8), long * random.uniform(0.32, 0.5), wide * 0.72, depth - 1)
    for a in (0.45, 0.95, 1.4, 1.85, 2.3, 2.75): grow(S * K / 2, 8, a + random.gauss(0, 0.08), S * K * random.uniform(0.62, 0.86), 13, 2)
KINDS = (birch, needles, grass, fireweed, twigs)
sheet = Image.new("RGBA", (S * len(KINDS), S), (0, 0, 0, 0))
for i, f in enumerate(KINDS): sheet.paste(tile(f), (i * S, 0))
sheet.save(OUT / "leaves.png")
