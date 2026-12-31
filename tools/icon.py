#!/usr/bin/env python3
"""Draws the program icon from the elk's outline. Needs numpy and Pillow."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ASSETS = Path(__file__).resolve().parent.parent / "assets"
N = 1024
y, x = np.mgrid[0:N, 0:N] / N

# evening sky with a low sun
stops = np.array([[0.0, 38, 34, 78], [0.35, 96, 58, 110], [0.60, 214, 110, 92], [0.78, 250, 184, 110]])
sky = np.stack([np.interp(y, stops[:, 0], stops[:, k]) for k in (1, 2, 3)], -1)
far = np.hypot(x - 0.5, y - 0.50)
sky += np.exp(-np.maximum(far - 0.27, 0) * 9)[..., None] * np.array([70, 48, 20])
disc = np.clip((0.272 - far) * N / 3, 0, 1)[..., None]
sky = sky * (1 - disc) + np.array([255, 222, 150]) * disc
im = Image.fromarray(sky.clip(0, 255).astype(np.uint8)).convert("RGBA")

# a dark forest, then snow
d = ImageDraw.Draw(im)
rng = np.random.default_rng(4)
for i in range(46):
    cx, h, base = i * N / 45, rng.uniform(70, 150), 742
    d.polygon([(cx - h * 0.24, base), (cx, base - h), (cx + h * 0.24, base)], fill=(58, 42, 84, 255))
edge = [(px, 735 + 26 * np.sin(px / 170.0 + 0.6)) for px in range(0, N + 1, 8)]
d.polygon(edge + [(N, N), (0, N)], fill=(196, 206, 236, 255))
d.polygon([(px, py + 120 + 18 * np.sin(px / 90.0)) for px, py in edge] + [(N, N), (0, N)], fill=(156, 170, 218, 255))

# the elk
elk = Image.open(ASSETS / "elk.png").convert("RGBA").resize((760, 760), Image.LANCZOS)
shape = elk.getchannel("A") if elk.getchannel("A").getextrema()[0] < 250 else elk.convert("L")
shape = shape.filter(ImageFilter.GaussianBlur(1.5)).point(lambda v: min(255, max(0, (v - 96) * 4)))
im.paste(Image.new("RGBA", shape.size, (34, 22, 38, 255)), ((N - 760) // 2, 76), shape)

# soft corners and a thin rim of honey wood
mask = Image.new("L", (N, N), 0)
ImageDraw.Draw(mask).rounded_rectangle([0, 0, N - 1, N - 1], 200, fill=255)
ImageDraw.Draw(im).rounded_rectangle([12, 12, N - 13, N - 13], 190, outline=(222, 164, 92, 255), width=26)
im.putalpha(mask)
im.resize((256, 256), Image.LANCZOS).save(ASSETS / "icon.png")
im.resize((256, 256), Image.LANCZOS).save(ASSETS / "icon.ico", sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])
