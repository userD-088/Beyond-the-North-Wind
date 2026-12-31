#!/usr/bin/env python3
"""Draws the tileable noise the shaders use. Needs numpy and Pillow."""
from pathlib import Path

import numpy as np
from PIL import Image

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
