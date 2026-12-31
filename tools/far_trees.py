#!/usr/bin/env python3
"""Lays the pictures of far_trees.gd out as assets/photo/trees.webp and trees_shape.webp.   usage: far_trees.py <folder>"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage

W, H, FINE, COLS, LAYERS = 192, 256, 2, 4, 16
OUT = Path(__file__).resolve().parent.parent / "assets" / "photo"
IN = Path(sys.argv[1])

def small(a):
    h, w = a.shape[:2]; return a.reshape(h // FINE, FINE, w // FINE, FINE, -1).mean((1, 3))
def strip(layer, high):
    """Eight frames: colour with outline, and normal, leaves, light. Thin parts are averaged by coverage and colours run on past the outline."""
    pics = [np.asarray(Image.open(IN / f"t_{layer}_{high}_{m}.png").convert("RGBA")).astype(np.float32) / 255 for m in range(3)]
    a = small(pics[0][..., 3:]); cover = np.maximum(a, 1e-4)
    colour = small(pics[0][..., :3] ** 2.2 * pics[0][..., 3:]) / cover
    form = small(np.concatenate([pics[1][..., :3], pics[2][..., :1]], -1) * pics[0][..., 3:]) / cover
    _, idx = ndimage.distance_transform_edt(a[..., 0] < 0.15, return_indices=True)
    colour, form = colour[tuple(idx)], form[tuple(idx)]
    # a hair-thin twig still has to survive the alpha test
    a = np.clip(a ** 0.8 * 1.15, 0, 1)
    return np.concatenate([colour ** (1 / 2.2), a], -1), form
def sheet(layer): return [strip(layer, h) for h in range(3)]

if __name__ == "__main__":
    rows = LAYERS // COLS
    big = [np.zeros((rows * H * 3, COLS * W * 8, 4), np.float32) for _ in range(2)]
    with ProcessPoolExecutor(4) as pool:
        for n, parts in enumerate(pool.map(sheet, range(LAYERS))):
            for h, part in enumerate(parts):
                y, x = (n // COLS * 3 + h) * H, n % COLS * W * 8
                for b, p in zip(big, part): b[y:y + H, x:x + W * 8] = p
    for b, name in zip(big, ("trees", "trees_shape")):
        Image.fromarray((np.clip(b, 0, 1) * 255 + 0.5).astype(np.uint8)).save(OUT / (name + ".webp"), quality=86, method=4, exact=True, alpha_quality=90)
        print(name, (OUT / (name + ".webp")).stat().st_size // 1024, "KB")
