#!/usr/bin/env python3
"""Fetches free photographs (CC0, polyhaven.com and ambientcg.com) and lays them out as the game's material sheets.
usage: photos.py <folder for downloads> [made|ground|plants]     Needs numpy, Pillow, opencv-python-headless, curl and unzip."""
import json, math, random, subprocess, sys
from pathlib import Path
import cv2
import numpy as np
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "assets" / "photo"
STORE = Path(sys.argv[1] if len(sys.argv) > 1 else "photos").resolve()
N = 1024
random.seed(5); rng = np.random.default_rng(5)

# ---- fetching
def fetch(url, to):
    if not to.exists() or not to.stat().st_size:
        to.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(["curl", "-sfL", "-m", "180", "-A", "Mozilla/5.0", "-o", str(to), url], check=True)
    return to
def haven(name, part):
    for f in (STORE / "ph" / name).glob(part + ".*"): return f
    files = json.loads(fetch("https://api.polyhaven.com/files/" + name, STORE / "ph" / name / "files.json").read_text())
    kinds = files[part]["1k"]
    url = kinds["png" if "alpha" in part and "png" in kinds else "jpg" if "jpg" in kinds else "png"]["url"]
    return fetch(url, STORE / "ph" / name / (part + "." + url.rsplit(".", 1)[1]))
def ambient(name, part):
    d = STORE / "acgz" / name
    if not d.exists():
        z = fetch(f"https://ambientcg.com/get?file={name}_1K-JPG.zip", STORE / "acgz" / (name + ".zip"))
        d.mkdir(); subprocess.run(["unzip", "-q", "-o", str(z), "-d", str(d)], check=True); z.unlink()
    return d / f"{name}_1K-JPG_{part}.jpg"

# ---- reading: colours are linear light, heights and roughness 0..1, normals (right, up)
PARTS = {"c": ("Diffuse", "Color"), "h": ("Displacement", "Displacement"), "r": ("Rough", "Roughness"), "n": ("nor_gl", "NormalGL"), "a": ("AO", "AmbientOcclusion")}
def look(name, part, size=N):
    f = ambient(name, PARTS[part][1]) if name[0].isupper() else haven(name, PARTS[part][0])
    if not f.exists(): return None
    a = cv2.imread(str(f), cv2.IMREAD_UNCHANGED).astype(np.float32)
    a = a / (65535 if a.max() > 255 else 255)
    a = cv2.resize(a, (size, size), interpolation=cv2.INTER_AREA)
    if part in "hra": return a if a.ndim == 2 else a[..., 0]
    a = a[..., :3][..., ::-1]
    return a ** 2.2 if part == "c" else a[..., :2] * 2 - 1
def soft(a, sigma):
    """Blur that wraps round the edges, so tiles stay tiles."""
    p = int(sigma * 3); b = np.pad(a, [(p, p), (p, p)] + [(0, 0)] * (a.ndim - 2), "wrap")
    b = cv2.GaussianBlur(b, (0, 0), sigma); return b[p:-p, p:-p]
def even(c, amount=0.7):
    """Takes out large light and dark patches that would show as a pattern."""
    l = c.mean(-1, keepdims=True); s = soft(l[..., 0], N / 9)[..., None]
    return c * (l.mean() / np.maximum(s, 1e-3)) ** amount
def slope(h, strength):
    """Normals of a height field."""
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength; dy = (np.roll(h, 1, 0) - np.roll(h, -1, 0)) * strength
    l = np.sqrt(dx * dx + dy * dy + 1); return np.stack([-dx / l, -dy / l], -1)
def turned(m):
    """A quarter turn, so an upright grain runs along the picture."""
    n = np.rot90(m["n"]); return {k: np.rot90(v).copy() for k, v in m.items() if k != "n"} | {"n": np.stack([-n[..., 1], n[..., 0]], -1)}
def photo(name, turn=False, flat=0.7):
    m = {k: look(name, k) for k in PARTS}
    m["h"] = np.full((N, N), 0.5, np.float32) if m["h"] is None else m["h"]
    m["a"] = np.ones((N, N), np.float32) if m["a"] is None else m["a"]
    m["c"] = even(m["c"], flat)
    return turned(m) if turn else m
def bare(m, spread=1.0, shade=0.6):
    """Colour without a hue of its own: the mesh gives it one. Hollows are darkened."""
    c = m["c"] / m["c"].reshape(-1, 3).mean(0); c = np.maximum(c, 1e-4) ** spread
    m["c"] = c / c.mean() * 0.33 * (1 - shade + shade * m["a"])[..., None]; m["m"] = np.ones((N, N), np.float32)
    return m

# ---- things made by hands
def wood_bits():
    a = bare(photo("rough_wood"), 0.8, 0.3); b = bare(photo("wood_trunk_wall"), 0.7, 0.3); return [a, a, b]
def roof(bits, rows, per_row, pointed):
    """Shingles, seen square on, eave at the bottom. Drawn three rows too tall and cut, so the rows repeat."""
    step = N // rows; long = int(step * 1.5); T = N + 4 * step
    c = np.zeros((T, N, 3), np.float32); h = np.zeros((T, N), np.float32); n0 = np.zeros((T, N, 2), np.float32); seeds = rng.integers(0, 1 << 30, rows)
    for row in range(-3, rows + 2):                   # from the eave up, every row lies on the one below
        dice = np.random.default_rng(seeds[row % rows]); foot = T - 2 * step - row * step
        if pointed: cuts = [(i + 0.5 * (row % 2)) * N / per_row for i in range(per_row + 1)]
        else: w = dice.uniform(0.6, 1.4, per_row); cuts = np.concatenate([[0], np.cumsum(w / w.sum() * N)]) + dice.uniform(0, 40)
        for i in range(per_row):
            x0, x1 = int(cuts[i]) + 2, int(cuts[i + 1]) - 2; w = x1 - x0
            m = bits[dice.integers(len(bits))]; sx, sy = dice.integers(0, N - w), dice.integers(0, N - long)
            low = 0 if pointed else dice.uniform(-0.07, 0.07) * step; light = dice.uniform(0.62, 1.22); warm = dice.uniform(0.94, 1.06); lift = dice.uniform(0, 0.12)
            ys = np.arange(long); xs = np.arange(w); u = np.abs((xs + 0.5) / w * 2 - 1)
            tip = u ** 1.4 * step * 0.42 if pointed else np.interp(xs, np.linspace(0, w, 5), dice.uniform(0, 5, 5))
            Y = np.round(foot + low).astype(int) - long + ys; ok = (Y >= 0) & (Y < T); Y = Y[ok]; X = (x0 + xs) % N
            keep = (ys[:, None] < long - tip[None, :])[ok]; up = (1 - (long - ys)[:, None] / long)[ok]        # 1 at the foot
            edge = np.minimum(1, (np.minimum(xs, w - 1 - xs) + 1) / 5.0)[None, :]; H = (0.35 + 0.5 * up + lift) * (0.8 + 0.2 * edge)
            g = np.ix_(Y, X); cut = (slice(sy, sy + long), slice(sx, sx + w))
            fresh = m["c"][cut][ok] * light * np.array([warm, 1, 1 / warm]) * (0.75 + 0.25 * up)[..., None] * (0.6 + 0.4 * edge)[..., None]
            c[g] = np.where(keep[..., None], fresh, c[g]); h[g] = np.where(keep, H, h[g]); n0[g] = np.where(keep[..., None], m["n"][cut][ok], n0[g])
    shade = np.maximum(np.maximum(np.roll(h, 7, 0), np.roll(h, 14, 0) - 0.05), np.roll(h, 3, 0)) - h     # what a row throws on the one below
    c *= (1 - 0.75 * np.clip(shade * 3.2, 0, 1))[..., None]; mid = slice(step, step + rows * step)
    c, h, n0 = (cv2.resize(v[mid], (N, N), interpolation=cv2.INTER_AREA) for v in (c, h, n0))
    return {"c": c, "r": np.full((N, N), 0.8, np.float32), "n": np.clip(slope(soft(h, 1.2), 9) + n0 * 0.5, -0.95, 0.95), "m": np.ones((N, N), np.float32)}
def relief(mask, wide):
    """Rounded relief from a flat drawing."""
    d = cv2.distanceTransform((np.pad(mask, 64, "wrap") > 0.5).astype(np.uint8), cv2.DIST_L2, 5)[64:-64, 64:-64]
    return np.sin(np.clip(d / wide, 0, 1) * math.pi / 2)
def carving(mask, wide, deep):
    """Raised honey-coloured wood on a painted ground."""
    g = bare(photo("stained_pine"), 0.7, 0.2); p = painted(); h = relief(mask, wide); on = np.clip(h * 4, 0, 1)
    rim = soft((mask > 0.5).astype(np.float32), 5) * (1 - on)
    honey = g["c"] * 3 * np.array([0.66, 0.40, 0.17]) * 0.33 * 1.1 * (0.72 + 0.28 * h)[..., None]
    return {"c": np.where(on[..., None] > 0.5, honey, p["c"] * (1 - 0.65 * rim)[..., None]), "r": 0.7 - 0.12 * on + 0.1 * (p["r"] - 0.5), "n": np.clip(slope(soft(h, 1.0), deep) + g["n"] * 0.3, -0.95, 0.95), "m": np.where(on > 0.5, 0, p["m"])}
def painted():
    """Old paint. The mask says where paint is left, there the mesh gives the colour."""
    m = photo("wood_peeling_paint_weathered", flat=0.3); c = m["c"]
    wood = np.clip((c[..., 0] - c[..., 2]) * 14 - 0.25, 0, 1); wood = np.clip(wood * 2.2 - 1.05, 0, 1) * 0.85
    l = c.mean(-1); l = l / l[wood < 0.2].mean()
    paint = (0.33 * np.clip(l, 0.55, 1.5) ** 0.45)[..., None] * np.ones(3)
    old = c / c[wood > 0.6].mean(0) * np.array([0.23, 0.15, 0.09]) * 0.33
    return {"c": paint * (1 - wood)[..., None] + old * wood[..., None], "r": 0.55 + 0.3 * wood, "n": m["n"] * 0.8, "m": 1 - wood, "h": 1 - wood}
def draw(paint, k=4):
    im = Image.new("L", (N * k // 2, N * k // 2), 0); paint(ImageDraw.Draw(im), N * k // 2); return np.asarray(im.resize((N, N), Image.LANCZOS), np.float32) / 255
def crane(d, x, y, s, f, way=1):
    """A crane in profile with a raised wing."""
    P = lambda pts: [(x + a * s * way, y - b * s) for a, b in pts]
    d.polygon(P([(-0.62, 0.36), (-0.40, 0.52), (-0.10, 0.56), (0.12, 0.50), (0.22, 0.62), (0.24, 0.80), (0.20, 0.90), (0.27, 0.97), (0.36, 0.95), (0.62, 0.90), (0.38, 0.88), (0.34, 0.80), (0.33, 0.60), (0.26, 0.42), (0.10, 0.32), (-0.20, 0.30), (-0.42, 0.28)]), fill=f)
    for a in (-0.06, 0.05): d.line(P([(a, 0.34), (a - 0.03, 0.16), (a + 0.04, 0.0), (a + 0.12, 0.0)]), fill=f, width=max(int(s * 0.045), 1), joint="curve")
    for i in range(4): d.line(P([(-0.05 - i * 0.05, 0.50), (-0.22 - i * 0.12, 0.82 - i * 0.05)]), fill=f, width=max(int(s * 0.06), 1))
def deer(d, x, y, s, f, way=1):
    """A stag with wide antlers."""
    P = lambda pts: [(x + a * s * way, y - b * s) for a, b in pts]
    d.polygon(P([(-0.46, 0.52), (-0.40, 0.60), (-0.05, 0.60), (0.18, 0.66), (0.26, 0.86), (0.36, 0.92), (0.54, 0.80), (0.52, 0.75), (0.40, 0.76), (0.34, 0.56), (0.28, 0.40), (0.30, 0.02), (0.24, 0.02), (0.19, 0.34), (0.14, 0.36), (0.10, 0.02), (0.04, 0.02), (0.04, 0.37), (-0.20, 0.36), (-0.24, 0.02), (-0.30, 0.02), (-0.30, 0.34), (-0.38, 0.30), (-0.42, 0.02), (-0.48, 0.02), (-0.46, 0.34)]), fill=f)
    w = max(int(s * 0.045), 1)
    for a in (-1, 1):
        d.line(P([(0.32, 0.90), (0.30 + a * 0.10, 1.08), (0.30 + a * 0.26, 1.18), (0.30 + a * 0.30, 1.36)]), fill=f, width=w, joint="curve")
        for t in ((0.12, 1.10), (0.20, 1.15), (0.27, 1.20)): d.line(P([(0.30 + a * t[0], t[1]), (0.30 + a * (t[0] - 0.04), t[1] + 0.17)]), fill=f, width=w)
def mammoth(d, x, y, s, f, way=1):
    P = lambda pts: [(x + a * s * way, y - b * s) for a, b in pts]
    d.polygon(P([(-0.60, 0.46), (-0.52, 0.62), (-0.30, 0.72), (-0.05, 0.84), (0.10, 0.76), (0.22, 0.92), (0.38, 0.90), (0.48, 0.72), (0.54, 0.46), (0.60, 0.22), (0.70, 0.10), (0.80, 0.16), (0.74, 0.02), (0.60, 0.04), (0.48, 0.24), (0.40, 0.40), (0.30, 0.36), (0.30, 0.0), (0.12, 0.0), (0.12, 0.26), (-0.22, 0.24), (-0.24, 0.0), (-0.44, 0.0), (-0.46, 0.24), (-0.56, 0.18)]), fill=f)
    d.line(P([(0.42, 0.44), (0.56, 0.34), (0.74, 0.34), (0.88, 0.46), (0.90, 0.58)]), fill=f, width=max(int(s * 0.07), 1), joint="curve")
def sun(d, x, y, s, f, face=True):
    """The sun with straight rays and a calm face."""
    for i in range(16):
        a = math.tau * i / 16; r0, r1 = s * 0.60, s * (0.98 if i % 2 == 0 else 0.84); w = 0.10 if i % 2 == 0 else 0.07
        d.polygon([(x + math.cos(a - w) * r0, y + math.sin(a - w) * r0), (x + math.cos(a + w) * r0, y + math.sin(a + w) * r0), (x + math.cos(a) * r1, y + math.sin(a) * r1)], fill=f)
    d.ellipse([x - s * 0.55, y - s * 0.55, x + s * 0.55, y + s * 0.55], fill=f)
    if face:
        for a in (-1, 1): d.ellipse([x + a * s * 0.21 - s * 0.09, y - s * 0.16 - s * 0.05, x + a * s * 0.21 + s * 0.09, y - s * 0.16 + s * 0.05], fill=0); d.arc([x + a * s * 0.21 - s * 0.16, y - s * 0.36, x + a * s * 0.21 + s * 0.16, y - s * 0.12], 200, 340, fill=0, width=int(s * 0.035))
        d.line([(x, y - s * 0.12), (x - s * 0.05, y + s * 0.10), (x + s * 0.05, y + s * 0.10)], fill=0, width=int(s * 0.03)); d.arc([x - s * 0.20, y + s * 0.02, x + s * 0.20, y + s * 0.30], 25, 155, fill=0, width=int(s * 0.045))
def friezes(d, S):
    """Four strips: waves, sown fields, deer and cranes, rising suns. Every strip runs on without a seam."""
    q = S // 4; w = int(S * 0.012)
    for k in range(4): d.rectangle([0, k * q + 4, S, k * q + 4 + w], fill=255); d.rectangle([0, (k + 1) * q - 4 - w, S, (k + 1) * q - 4], fill=255)
    for i in range(5):                                  # waves that curl over
        x = i * S / 4; pts = []
        for t in np.linspace(0, 1, 40):
            a = t * math.tau * 1.15; r = q * 0.30 * (1 - t * 0.72); pts.append((x + S / 8 - math.cos(a) * r, q * 0.52 - math.sin(a) * r))
        d.line(pts, fill=255, width=int(w * 1.7), joint="curve"); d.line([(x - S / 8 + q * 0.30, q * 0.55), (x - S / 16 + q * 0.12, q * 0.80), (x + S / 8 - q * 0.30, q * 0.52)], fill=255, width=int(w * 1.7), joint="curve"); d.ellipse([x - w * 1.6, q * 0.26 - w * 1.6, x + w * 1.6, q * 0.26 + w * 1.6], fill=255)
    for i in range(9):                                  # sown fields: a diamond with four seeds
        x = i * S / 8; y = q * 1.5; r = q * 0.33
        d.polygon([(x, y - r), (x + r * 1.1, y), (x, y + r), (x - r * 1.1, y)], fill=255); d.polygon([(x, y - r * 0.72), (x + r * 0.79, y), (x, y + r * 0.72), (x - r * 0.79, y)], fill=0)
        for a, b in ((0.3, 0), (-0.3, 0), (0, 0.27), (0, -0.27)): d.ellipse([x + a * r - w * 0.9, y + b * r - w * 0.9, x + a * r + w * 0.9, y + b * r + w * 0.9], fill=255)
        for y0, o in ((q * 1.12, 1), (q * 1.88, -1)): d.polygon([(x + S / 16 - r * 0.4, y0), (x + S / 16 + r * 0.4, y0), (x + S / 16, y0 + o * r * 0.5)], fill=255)
    for i in range(3):                                  # deer and crane with a young fir between them
        x = i * S / 2; deer(d, x + S * 0.09, q * 2.86, q * 0.52, 255); crane(d, x + S * 0.36, q * 2.86, q * 0.66, 255, -1)
        for c in (x, x + S * 0.225): 
            d.line([(c, q * 2.88), (c, q * 2.24)], fill=255, width=w)
            for k in range(4): y = q * (2.72 - k * 0.12); l = q * (0.13 - k * 0.022); d.line([(c - l, y + l * 0.7), (c, y), (c + l, y + l * 0.7)], fill=255, width=int(w * 0.8))
    for i in range(5):                                  # suns coming up over a line
        x = i * S / 4; y = q * 3.84; d.pieslice([x - q * 0.24, y - q * 0.24, x + q * 0.24, y + q * 0.24], 180, 360, fill=255)
        for k in range(7): a = math.pi * (k + 1) / 8; d.line([(x + math.cos(a) * q * 0.31, y - math.sin(a) * q * 0.31), (x + math.cos(a) * q * 0.58, y - math.sin(a) * q * 0.58)], fill=255, width=int(w * 1.1))
        d.polygon([(x + S / 8 - q * 0.14, q * 3.10), (x + S / 8 + q * 0.14, q * 3.10), (x + S / 8, q * 3.42)], fill=255)
def medals(d, S):
    """Four round pictures: sun face, cranes at the tree of life, stag, mammoth."""
    q = S // 2; w = int(S * 0.012)
    for k in range(4):
        x, y = q * (k % 2) + q / 2, q * (k // 2) + q / 2
        d.ellipse([x - q * 0.48, y - q * 0.48, x + q * 0.48, y + q * 0.48], fill=255); d.ellipse([x - q * 0.45, y - q * 0.45, x + q * 0.45, y + q * 0.45], fill=0)
    sun(d, q / 2, q / 2, q * 0.43, 255)
    x, y = q * 1.5, q * 0.5; d.line([(x, y + q * 0.36), (x, y - q * 0.30)], fill=255, width=int(w * 1.3))
    for k in range(4): l = q * (0.20 - k * 0.035); yy = y + q * (0.02 - k * 0.09); d.line([(x - l, yy - l * 0.5), (x, yy), (x + l, yy - l * 0.5)], fill=255, width=w); [d.ellipse([x + o * l - w, yy - l * 0.5 - w, x + o * l + w, yy - l * 0.5 + w], fill=255) for o in (-1, 1)]
    crane(d, x - q * 0.22, y + q * 0.30, q * 0.34, 255); crane(d, x + q * 0.22, y + q * 0.30, q * 0.34, 255, -1)
    deer(d, q * 0.46, q * 1.80, q * 0.46, 255); mammoth(d, q * 1.45, q * 1.70, q * 0.44, 255)
def round_end(name):
    """End of a log: the disc fills the tile, so any corner of it may be used."""
    c = look(name, "c"); o = cv2.imread(str(ambient(name, "Opacity")), 0); o = cv2.resize(o, (N, N)) > 128
    ys, xs = np.nonzero(o); x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
    t = np.linspace(-1, 1, N); X, Y = np.meshgrid(t, t); cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    mx = (cx + X * (x1 - x0) / 2 * 0.90).astype(np.float32); my = (cy + Y * (y1 - y0) / 2 * 0.90).astype(np.float32)
    c = cv2.remap(c, mx, my, cv2.INTER_LINEAR); c = np.maximum(c, 0.02); l = c.mean(-1)
    d = np.sqrt(X * X + Y * Y); ring = 0.5 + 0.5 * np.sin(d * 95 + 3 * np.interp(np.arctan2(Y, X), np.linspace(-math.pi, math.pi, 9), rng.uniform(-1, 1, 8).tolist() + [0]))
    crack = np.zeros((N, N), np.float32); a = np.arctan2(Y, X)
    for k in range(9): w = rng.uniform(-math.pi, math.pi); da = np.abs((a - w + math.pi) % math.tau - math.pi); crack = np.maximum(crack, (da * d < 0.007 * (1 + d)) * (d > rng.uniform(0.1, 0.5)))
    c = 0.33 * c / c.reshape(-1, 3).mean(0) * (0.80 + 0.25 * ring)[..., None] * (1 - 0.7 * crack)[..., None] * np.interp(d, [0, 0.86, 0.97, 1.42], [1, 1, 0.55, 0.42])[..., None]
    return {"c": c, "r": np.full((N, N), 0.85, np.float32), "n": slope(soft(ring * 0.15 - crack, 1), 3), "m": np.ones((N, N), np.float32)}
def birch_bark():
    """White bark with dark slits. U runs up the trunk, like the grain of a log."""
    m = photo("Bark007", True); g = bare(m, 0.35, 0.2); im = Image.new("L", (N, N), 0); d = ImageDraw.Draw(im)
    for i in range(330):
        x, y = random.uniform(0, N), random.uniform(0, N); l = random.expovariate(1 / 34) + 8; w = random.uniform(2, 6)
        for oy in (-N, 0, N): d.ellipse([x - w / 2, y + oy - l, x + w / 2, y + oy + l], fill=random.randint(120, 255))
    for i in range(7):                                  # black scars where branches were
        x, y, s = random.uniform(80, N - 80), random.uniform(0, N), random.uniform(22, 52)
        for oy in (-N, 0, N): d.polygon([(x - s * 0.5, y + oy), (x, y + oy - s * 1.6), (x + s * 0.8, y + oy), (x, y + oy + s * 1.6)], fill=235)
    k = soft(np.asarray(im, np.float32) / 255, 1.2) * np.clip(0.35 + soft(rng.random((N, N)).astype(np.float32), 9) * 9 - 4.0, 0.25, 1)
    white = g["c"] * 3 * np.array([0.74, 0.72, 0.68]) * 0.33 * 1.25; c = white * (1 - 0.88 * k)[..., None]
    return {"c": c, "r": 0.62 + 0.3 * k, "n": np.clip(g["n"] * 0.35 + slope(-k, 3), -0.9, 0.9), "m": np.zeros((N, N), np.float32)}
def forged():
    """Hammered iron with a little rust."""
    g = photo("lichen_rock"); h = soft(rng.random((N, N)).astype(np.float32), 14); h = (h - h.min()) / np.ptp(h); r = np.clip(g["c"][..., 0] / g["c"].mean() - 0.8, 0, 1) * 0.5
    c = np.array([0.33, 0.33, 0.33]) * (0.75 + 0.5 * h)[..., None]; c = c * (1 - r)[..., None] + np.array([0.16, 0.07, 0.03]) * r[..., None]
    return {"c": c, "r": 0.42 + 0.4 * r, "n": np.clip(slope(h, 26), -0.8, 0.8), "m": 1 - r}

def stacked():
    """A log wall as one picture: eight logs with moss in the gaps."""
    logs = bare(photo("rough_wood", True), 0.85, 0.5); q = N // 8; t = np.linspace(-1, 1, q, endpoint=False) + 1 / q; bow = np.sqrt(np.maximum(1 - t * t * 0.96, 0.02)); out = {k: np.zeros_like(logs[k]) for k in "crnm"}
    for i in range(8):
        y = (i * 397) % (N - q); x = int(rng.integers(N)); s = slice(i * q, (i + 1) * q); part = {k: np.roll(logs[k][y:y + q], x, 1) for k in "crnm"}; dark = np.clip(bow * 1.35 - 0.12, 0.10, 1.0)
        out["c"][s] = part["c"] * dark[:, None, None] * rng.uniform(0.82, 1.15); n = part["n"] * 0.6; n[..., 1] += (-t * 0.92)[:, None]; out["n"][s] = np.clip(n, -0.96, 0.96); out["r"][s] = part["r"]; out["m"][s] = 1
    return out
def woven():
    """Linen with red stitching: the mask leaves the red alone, the mesh colours the linen."""
    q = 64; g = np.zeros((q, q), np.uint8)
    for y in range(q):
        for x in range(q):
            a, b = abs((x % 32) - 15.5), abs((y % 32) - 15.5)
            if 7 < a + b < 10 or a + b < 3.2 or 13.2 < a + b < 15.4 and (x + y) % 2: g[y, x] = 1
            if y % 32 in (0, 1) and x % 4 < 2: g[y, x] = 1
    on = cv2.resize(g, (N, N), interpolation=cv2.INTER_NEAREST).astype(np.float32); m = bare(photo("rough_linen"), 1.4); k = N // q; u = np.abs((np.arange(N) % k) / k - 0.5) * 2; stitch = (1 - 0.35 * u ** 3)[None, :] * (1 - 0.35 * u ** 3)[:, None]
    red = np.array([0.42, 0.035, 0.03]) * 0.33 * (m["c"] * 3) * stitch[..., None]; m["c"] = np.where(on[..., None] > 0.5, red, m["c"]); m["m"] = 1 - on; return m
def braided():
    """An interlaced band in four strands, for pillars and gateposts."""
    h = np.zeros((N, N), np.float32); t = np.arange(N) / N; Y, X = np.meshgrid(t, t, indexing="ij")
    for k in range(4):
        c = 0.5 + 0.33 * np.sin(math.tau * (Y * 2 + k / 4)); over = 0.55 + 0.45 * np.cos(math.tau * (Y * 4 + k / 2)); d = np.abs(X - c) / 0.075; w = np.sqrt(np.maximum(1 - d * d, 0)); h = np.maximum(h, w * (0.45 + 0.55 * over))
    edge = np.maximum(np.clip(1 - np.abs(X - 0.05) / 0.03, 0, 1), np.clip(1 - np.abs(X - 0.95) / 0.03, 0, 1)); h = np.maximum(h, edge); on = np.clip(h * 5, 0, 1); g = bare(photo("stained_pine"), 0.7, 0.2); p = painted()
    honey = g["c"] * 3 * np.array([0.60, 0.37, 0.17]) * 0.33 * (0.55 + 0.5 * h)[..., None]
    return {"c": np.where(on[..., None] > 0.5, honey, p["c"] * 0.55), "r": np.full((N, N), 0.68, np.float32), "n": np.clip(slope(soft(h, 2), 14) + g["n"] * 0.3, -0.95, 0.95), "m": np.where(on > 0.5, 0, p["m"])}
def scratched():
    """Old pictures pecked into rock: elk, boat, ski runner, sun, footprints, wave. All drawn for this game."""
    def paint(d, S):
        w = int(S * 0.010); elk = [(-0.5, 0.42), (-0.3, 0.60), (0.0, 0.56), (0.28, 0.72), (0.52, 0.66), (0.56, 0.52), (0.36, 0.50), (0.26, 0.34), (0.26, 0.0), (0.18, 0.0), (0.16, 0.32), (-0.24, 0.30), (-0.30, 0.0), (-0.38, 0.0), (-0.38, 0.30)]
        for x, y, z in ((0.20, 0.30, 0.17), (0.72, 0.62, 0.20), (0.46, 0.93, 0.13)):
            d.polygon([((x + a * z) * S, (y - b * z) * S) for a, b in elk], fill=255)
            for a in range(4): d.line([((x + 0.30 * z) * S, (y - 0.70 * z) * S), ((x + (0.02 + 0.18 * a) * z) * S, (y - (1.10 + 0.05 * (a % 2)) * z) * S)], fill=255, width=w)
        for x, y, z in ((0.68, 0.18, 0.20), (0.24, 0.62, 0.17)):
            d.line([((x - z) * S, (y - 0.25 * z) * S), ((x - 0.8 * z) * S, y * S), ((x + 0.8 * z) * S, y * S), ((x + z) * S, (y - 0.35 * z) * S)], fill=255, width=int(w * 1.8), joint="curve")
            for i in range(7): u = x + (i - 3) * z * 0.24; d.line([(u * S, y * S), (u * S, (y - 0.32 * z) * S)], fill=255, width=w); d.ellipse([u * S - w, (y - 0.40 * z) * S - w, u * S + w, (y - 0.40 * z) * S + w], fill=255)
        sun(d, 0.80 * S, 0.86 * S, 0.085 * S, 255, False); x, y = 0.13, 0.86
        d.line([(x * S, y * S), ((x + 0.02) * S, (y - 0.06) * S)], fill=255, width=int(w * 1.4)); d.ellipse([(x + 0.012) * S, (y - 0.09) * S, (x + 0.036) * S, (y - 0.064) * S], fill=255); d.line([((x - 0.06) * S, (y + 0.03) * S), (x * S, y * S), ((x + 0.05) * S, (y + 0.03) * S)], fill=255, width=w); d.line([((x - 0.09) * S, (y + 0.035) * S), ((x + 0.09) * S, (y + 0.035) * S)], fill=255, width=w); d.line([((x + 0.02) * S, (y - 0.04) * S), ((x + 0.08) * S, (y - 0.05) * S)], fill=255, width=w)
        for i in range(7): u, v = 0.42 + i * 0.035, 0.40 + 0.05 * math.sin(i * 0.9) + i * 0.006; d.ellipse([(u - 0.007) * S, (v - 0.013) * S, (u + 0.007) * S, (v + 0.013) * S], fill=255)
    m = bare(photo("rock_face_03"), 0.8, 0.7); k = draw(paint); k = soft(k, 1.5) * (0.7 + 0.5 * soft(rng.random((N, N)).astype(np.float32), 2)); m["c"] = m["c"] * (1 + 0.75 * k)[..., None]; m["n"] = np.clip(m["n"] + slope(-k, 5), -0.95, 0.95); m["m"] = 1 - np.clip(k, 0, 1); return m      # the mask finds the pictures again, so that they can glow

def frescoes(d, S):
    """Painted walls: four people under arches, a vine with birds, a band of knots, tiles of stars, a lampstand, a rosette and gold scales. All drawn for this game."""
    q = S // 4; GOLD, PALE, RED, OCHRE, SEA, NIGHT, DARK, SKIN = (222, 168, 62), (238, 226, 198), (156, 42, 30), (196, 134, 62), (44, 124, 122), (34, 52, 108), (44, 28, 22), (214, 164, 122)
    shade = lambda c, f: tuple(int(min(max(v * f, 0), 255)) for v in c)
    def person(x, foot, h, robe, cloak, hair, beard, holds):
        P = lambda pts: [(x + a * h, foot - b * h) for a, b in pts]; line = lambda pts, c, w: d.line(P(pts), fill=c, width=max(int(w * h), 1), joint="curve")
        y = foot - 0.875 * h; d.ellipse([x - 0.115 * h, y - 0.115 * h, x + 0.115 * h, y + 0.115 * h], fill=GOLD, outline=DARK, width=int(h * 0.006)); d.ellipse([x - 0.100 * h, y - 0.100 * h, x + 0.100 * h, y + 0.100 * h], outline=shade(GOLD, 0.7), width=int(h * 0.004))
        if holds == "wings":
            for s in (-1, 1): d.polygon(P([(s * 0.06, 0.74), (s * 0.20, 0.86), (s * 0.27, 0.66), (s * 0.28, 0.40), (s * 0.22, 0.18), (s * 0.15, 0.40), (s * 0.09, 0.55)]), fill=OCHRE, outline=DARK); [line([(s * (0.13 + 0.025 * i), 0.78 - 0.03 * i), (s * (0.16 + 0.018 * i), 0.34 - 0.02 * i)], shade(OCHRE, 0.66), 0.007) for i in range(5)]
        d.polygon(P([(-0.10, 0.76), (0.10, 0.76), (0.125, 0.52), (0.15, 0.03), (0.05, 0.045), (0, 0.03), (-0.05, 0.045), (-0.15, 0.03), (-0.125, 0.52)]), fill=robe, outline=DARK)
        for i in range(-3, 4): line([(i * 0.022, 0.66), (i * 0.040, 0.05)], shade(robe, 0.72 if i % 2 else 1.22), 0.008)
        d.rectangle(P([(-0.149, 0.085)]) + P([(0.149, 0.040)]), fill=GOLD); [d.ellipse([x + i * 0.033 * h - 0.008 * h, foot - 0.070 * h, x + i * 0.033 * h + 0.008 * h, foot - 0.054 * h], fill=RED) for i in range(-4, 5)]
        d.polygon(P([(-0.11, 0.77), (0.10, 0.77), (0.14, 0.60), (0.06, 0.40), (-0.03, 0.30), (-0.17, 0.16), (-0.19, 0.40), (-0.15, 0.64)]), fill=cloak, outline=DARK)
        for i in range(5): line([(0.09 - i * 0.03, 0.74), (0.05 - i * 0.045, 0.50 - i * 0.03), (-0.06 - i * 0.022, 0.30 + i * 0.01)], shade(cloak, 0.70 if i % 2 else 1.25), 0.008)
        for s in (-1, 1): d.ellipse(P([(s * 0.06 - 0.04, 0.045)]) + P([(s * 0.06 + 0.04, 0.0)]), fill=DARK)
        arm = {"open": ((-0.21, 0.70), (0.21, 0.70)), "book": ((-0.02, 0.52), (0.05, 0.53)), "roll": ((0.02, 0.56), (0.13, 0.60)), "wings": ((-0.03, 0.55), (0.17, 0.60))}[holds]
        for s, to in zip((-1, 1), arm): line([(s * 0.095, 0.71), (s * 0.155, 0.57), to], shade(robe, 0.9), 0.052); line([(s * 0.155, 0.57), to], shade(robe, 1.15), 0.014); d.ellipse(P([(to[0] - 0.020, to[1] + 0.024)]) + P([(to[0] + 0.020, to[1] - 0.024)]), fill=SKIN, outline=DARK)
        if holds == "book": d.rectangle(P([(-0.055, 0.66)]) + P([(0.055, 0.52)]), fill=RED, outline=GOLD, width=int(h * 0.008)); d.polygon(P([(0, 0.63), (0.025, 0.59), (0, 0.55), (-0.025, 0.59)]), fill=GOLD)
        if holds == "roll": d.polygon(P([(0.02, 0.60), (0.16, 0.66), (0.17, 0.30), (0.05, 0.26)]), fill=PALE, outline=DARK); [line([(0.045, 0.56 - i * 0.035), (0.15, 0.61 - i * 0.038)], DARK, 0.004) for i in range(8)]
        if holds == "wings": line([(0.17, 0.02), (0.17, 0.98)], GOLD, 0.014); d.ellipse(P([(0.14, 1.03)]) + P([(0.20, 0.96)]), fill=GOLD, outline=DARK)
        d.rectangle(P([(-0.028, 0.80)]) + P([(0.028, 0.74)]), fill=shade(SKIN, 0.85)); d.ellipse(P([(-0.064, 0.955)]) + P([(0.064, 0.795)]), fill=hair); d.ellipse(P([(-0.047, 0.935)]) + P([(0.047, 0.795)]), fill=SKIN, outline=DARK)
        if beard: d.polygon(P([(-0.046, 0.862), (-0.020, 0.842), (0.020, 0.842), (0.046, 0.862), (0.036, 0.80), (0, 0.755), (-0.036, 0.80)]), fill=hair)
        elif holds == "open": d.arc(P([(-0.078, 0.975)]) + P([(0.078, 0.80)]), 165, 375, fill=cloak, width=int(h * 0.036)); [d.polygon(P([(s * 0.076, 0.90), (s * 0.044, 0.90), (s * 0.040, 0.80), (s * 0.012, 0.745), (s * 0.10, 0.74), (s * 0.085, 0.82)]), fill=cloak) for s in (-1, 1)]
        else: d.arc(P([(-0.056, 0.95)]) + P([(0.056, 0.83)]), 180, 360, fill=hair, width=int(h * 0.022))
        for s in (-1, 1): d.ellipse(P([(s * 0.018 - 0.011, 0.884)]) + P([(s * 0.018 + 0.011, 0.870)]), fill=DARK); line([(s * 0.006, 0.892), (s * 0.030, 0.894)], DARK, 0.005)
        line([(0, 0.882), (-0.005, 0.854), (0.006, 0.852)], shade(SKIN, 0.6), 0.005); line([(-0.011, 0.838), (0.011, 0.838)], RED, 0.006)
    for k, who in enumerate([(OCHRE, NIGHT, (116, 108, 100), True, "book"), (NIGHT, RED, (70, 40, 26), False, "open"), (SEA, OCHRE, (74, 46, 30), True, "roll"), (PALE, SEA, (120, 72, 36), False, "wings")]):
        x = k * q; d.rectangle([x, 0, x + q, 2 * q], fill=RED); d.rectangle([x + q * 0.07, q * 0.48, x + q * 0.93, q * 2], fill=NIGHT); d.ellipse([x + q * 0.07, q * 0.05, x + q * 0.93, q * 0.91], fill=NIGHT)
        d.rectangle([x + q * 0.07, q * 1.84, x + q * 0.93, 2 * q], fill=(66, 92, 52)); d.arc([x + q * 0.07, q * 0.05, x + q * 0.93, q * 0.91], 180, 360, fill=GOLD, width=int(q * 0.025)); [d.line([(x + q * o, q * 0.48), (x + q * o, 2 * q)], fill=GOLD, width=int(q * 0.025)) for o in (0.07, 0.93)]
        for i in range(26): a = math.pi * (i + 0.5) / 13; r = q * (0.36 if i < 13 else 0.24); d.ellipse([x + q / 2 + math.cos(a) * r - 5, q * 0.48 - abs(math.sin(a)) * r - 5, x + q / 2 + math.cos(a) * r + 5, q * 0.48 - abs(math.sin(a)) * r + 5], fill=PALE)
        person(x + q / 2, q * 1.93, q * 1.58, *who)
    y = 2 * q; h = q / 2; d.rectangle([0, y, S, y + h], fill=(120, 34, 26)); pts = [(x, y + h / 2 + math.sin(x / S * math.tau * 8) * h * 0.26) for x in range(0, S + 1, 8)]; d.line(pts, fill=(120, 150, 78), width=int(h * 0.045))
    for i in range(16):                                 # in every bend of the vine a leaf, grapes or a bird
        x = (i + 0.5) * S / 16; o = 1 if i % 2 else -1; z = y + h / 2 + o * h * 0.10
        if i % 4 == 1: crane(d, x, z + h * 0.24, h * 0.52, PALE, o)
        elif i % 4 == 3: [d.ellipse([x + a * h * 0.055 - h * 0.035, z + b * h * 0.055 - h * 0.035, x + a * h * 0.055 + h * 0.035, z + b * h * 0.055 + h * 0.035], fill=(96, 70, 150)) for a, b in ((-1, -1), (0, -1), (1, -1), (-0.5, 0), (0.5, 0), (0, 1))]
        else:
            for a, r in ((-math.pi / 2, 0.20), (-math.pi / 2 - 1.15, 0.16), (-math.pi / 2 + 1.15, 0.16)):      # a leaf of three lobes
                c, s = math.cos(a), math.sin(a); d.polygon([(x + (c * u - s * v) * h, z - o * (s * u + c * v) * h * -1) for u, v in ((-0.03, 0), (r * 0.35, 0.055), (r * 0.75, 0.05), (r * 1.15, 0), (r * 0.75, -0.05), (r * 0.35, -0.055))], fill=(132, 160, 84)); d.line([(x, z), (x + c * r * h, z + o * s * r * h)], fill=(86, 112, 56), width=3)
    for o in (0.03, 0.97): d.line([(0, y + h * o), (S, y + h * o)], fill=GOLD, width=int(h * 0.05))
    y += h; d.rectangle([0, y, S, y + h], fill=NIGHT)
    for k, c in enumerate((GOLD, PALE)):
        for over in range(2): d.line([(x, y + h / 2 + math.sin(x / S * math.tau * 8 + k * math.pi) * h * 0.27) for x in range(0, S + 1, 8)], fill=(DARK, c)[over], width=int(h * (0.15, 0.09)[over]))
    for i in range(16): x = (i + 0.25 + 0.25) * S / 16; d.ellipse([x - h * 0.07, y + h * 0.43, x + h * 0.07, y + h * 0.57], fill=RED, outline=GOLD, width=3)
    for o in (0.05, 0.95): d.line([(0, y + h * o), (S, y + h * o)], fill=GOLD, width=int(h * 0.05))
    y = 3 * q; u = q // 4                               # eight-pointed stars and the crosses between them
    d.rectangle([0, y, q, S], fill=(40, 138, 140))
    for i in range(5):
        for j in range(5):
            for c, r in ((PALE, 0.50), (NIGHT, 0.43), (GOLD, 0.16)): X, Y = i * u, y + j * u; [d.polygon([(min(max(X + math.cos(a + m * math.pi / 2) * r * u * 1.0, 0), q), max(Y + math.sin(a + m * math.pi / 2) * r * u * 1.0, y)) for m in range(4)], fill=c) for a in (0, math.pi / 4)]
            X, Y = (i + 0.5) * u, y + (j + 0.5) * u
            if i < 4 and j < 4: d.ellipse([X - u * 0.10, Y - u * 0.10, X + u * 0.10, Y + u * 0.10], fill=PALE); d.ellipse([X - u * 0.05, Y - u * 0.05, X + u * 0.05, Y + u * 0.05], fill=RED)
    x = q; d.rectangle([x, y, x + q, S], fill=NIGHT); d.rectangle([x + 8, y + 8, x + q - 8, S - 8], outline=GOLD, width=10); m = x + q / 2        # a lampstand with seven arms between branches
    for r in (0.12, 0.23, 0.34): d.arc([m - q * r, y + q * (0.38 - r), m + q * r, y + q * (0.38 + r)], 0, 180, fill=GOLD, width=int(q * 0.028))
    d.line([(m, y + q * 0.34), (m, y + q * 0.86)], fill=GOLD, width=int(q * 0.034)); d.polygon([(m, y + q * 0.80), (m - q * 0.15, y + q * 0.92), (m + q * 0.15, y + q * 0.92)], fill=GOLD)
    for i in range(-3, 4): X = m + i * q * 0.1135; d.rectangle([X - q * 0.03, y + q * 0.33, X + q * 0.03, y + q * 0.37], fill=GOLD); d.polygon([(X - q * 0.018, y + q * 0.325), (X + q * 0.018, y + q * 0.325), (X, y + q * 0.22)], fill=(250, 210, 120))
    for s in (-1, 1): [d.ellipse([m + s * q * 0.36 - q * 0.05, y + q * 0.64 - q * 0.05 + i * q * 0.13, m + s * q * 0.36 + q * 0.05, y + q * 0.64 + q * 0.05 + i * q * 0.13], fill=RED, outline=GOLD, width=5) for i in range(2)]
    x = 2 * q; m = x + q / 2; n = y + q / 2; d.rectangle([x, y, x + q, S], fill=RED); d.ellipse([x + q * 0.04, y + q * 0.04, x + q * 0.96, S - q * 0.04], fill=NIGHT, outline=GOLD, width=14)
    for i in range(16): a = math.tau * i / 16; d.polygon([(m + math.cos(a - 0.07) * q * 0.12, n + math.sin(a - 0.07) * q * 0.12), (m + math.cos(a - 0.10) * q * 0.33, n + math.sin(a - 0.10) * q * 0.33), (m + math.cos(a) * q * 0.43, n + math.sin(a) * q * 0.43), (m + math.cos(a + 0.10) * q * 0.33, n + math.sin(a + 0.10) * q * 0.33), (m + math.cos(a + 0.07) * q * 0.12, n + math.sin(a + 0.07) * q * 0.12)], fill=(GOLD, PALE)[i % 2])
    d.ellipse([m - q * 0.13, n - q * 0.13, m + q * 0.13, n + q * 0.13], fill=SEA, outline=GOLD, width=10)
    x = 3 * q; d.rectangle([x, y, S, S], fill=shade(GOLD, 0.55))
    for j in range(-1, 9):
        for i in range(9): X, Y = x + (i + 0.5 * (j % 2)) * q / 8, y + j * q / 8; d.pieslice([max(X - q / 16, x), max(Y - q / 16, y), min(X + q / 16, S), Y + q / 7], 0, 180, fill=shade(GOLD, 0.8 + 0.1 * ((i * 7 + j * 3) % 4)), outline=shade(GOLD, 0.42), width=4)
def fresco():
    im = Image.new("RGB", (2 * N, 2 * N), (60, 70, 110)); frescoes(ImageDraw.Draw(im), 2 * N); c = (np.asarray(im.resize((N, N), Image.LANCZOS), np.float32) / 255) ** 2.2
    m = bare(photo("clay_plaster"), 0.9, 0.5); old = m["c"] * 3; gone = np.clip((soft(rng.random((N, N)).astype(np.float32), 11) - 0.5) * 60 - 1.1, 0, 0.55)[..., None]
    m["c"] = (c * (0.45 + 0.55 * old) * (1 - gone) + old * np.array((0.66, 0.60, 0.48)) * gone) * 0.33; m["n"] = m["n"] * 0.5; m["r"] = np.full((N, N), 0.72, np.float32); m["m"] = np.zeros((N, N), np.float32); return m

def made():
    """Building materials. The order is the order of Kit.Stuff."""
    bits = wood_bits(); boards = bare(photo("weathered_brown_planks"), 0.9)
    fresh = bare(photo("stained_pine", flat=0.9), 0.9); fur = bare(photo("curly_teddy_natural"), 2.2, 0.8); cloth = bare(photo("rough_linen"), 1.4)
    log = bare(photo("rough_wood", True), 0.85, 0.7)
    return [("log", log), ("plank", fresh), ("boards", boards), ("shingle", roof(bits, 6, 11, False)), ("scale", roof(bits, 8, 10, True)),
        ("end", round_end("TreeEnd001")), ("paint", painted()), ("frieze", carving(draw(friezes), 9, 5)), ("medal", carving(draw(medals), 12, 6)), ("wall", bare(photo("rock_wall_10"), 0.8, 0.8)),
        ("rock", bare(photo("mossy_rock"), 0.9, 0.7)), ("clay", bare(photo("clay_plaster"), 1.3, 0.6)), ("thatch", bare(photo("ThatchedRoof001A"), 1.2, 0.8)), ("iron", forged()), ("cloth", cloth),
        ("fur", fur), ("bark", bare(photo("pine_bark", True), 0.9, 0.8)), ("wicker", bare(photo("Wicker010A"), 1.0, 0.9)), ("birch", birch_bark()), ("moss", bare(photo("Moss002"), 0.9, 0.7)),
        ("logs", stacked()), ("woven", woven()), ("braid", braided()), ("scratched", scratched()),
        ("brick", bare(photo("medieval_red_brick"), 1.1, 0.8)), ("ashlar", bare(photo("medieval_blocks_03"), 0.75, 0.8)), ("tile", bare(photo("clay_roof_tiles_02"), 0.85, 0.8)), ("fresco", fresco()),
        ("hewn", bare(photo("white_sandstone_blocks_02"), 1.0, 0.8)), ("slabs", bare(photo("marble_01"), 0.8, 0.6))]
def toned(name, target, flat=0.75, shade=0.5):
    m = photo(name, flat=flat); t = np.array(target) ** 2.2; m["c"] = m["c"] / m["c"].reshape(-1, 3).mean(0) * t * (1 - shade + shade * m["a"])[..., None]
    x = m["h"]; lo, hi = np.percentile(x, [2, 98]); m["m"] = np.clip((x - lo) / max(hi - lo, 1e-3), 0, 1)
    return m
def snow():
    m = toned("snow_02", (0.92, 0.94, 0.97), 1.0, 0.0); m["c"] = np.array((0.92, 0.94, 0.97)) ** 2.2 * (0.90 + 0.10 * m["m"])[..., None]; return m
def ground():
    """Soils. Alpha is the height, taller things show through first where two soils meet. The order is the order in ground.gdshader."""
    return [("meadow", toned("Grass004", (0.345, 0.37, 0.205))), ("lush", toned("Grass007", (0.315, 0.37, 0.19))), ("dry", toned("Ground037", (0.51, 0.47, 0.32))), ("floor", toned("forest_leaves_02", (0.305, 0.27, 0.19))),
        ("leaves", toned("forest_leaves_04", (0.45, 0.345, 0.215))), ("path", toned("dirt", (0.45, 0.375, 0.29))), ("mud", toned("brown_mud_03", (0.27, 0.225, 0.175))), ("soil", toned("farm_soil", (0.29, 0.21, 0.145))),
        ("pebbles", toned("ganges_river_pebbles", (0.47, 0.455, 0.43))), ("sand", toned("coast_sand_01", (0.58, 0.51, 0.40))), ("rock", toned("mossy_rock", (0.42, 0.42, 0.37))), ("cliff", toned("rock_face_03", (0.44, 0.41, 0.38))),
        ("snow", snow()), ("burnt", toned("burned_ground_01", (0.16, 0.145, 0.135))), ("bog", toned("Ground068", (0.35, 0.325, 0.205))), ("worn", toned("forrest_ground_01", (0.42, 0.40, 0.27)))]

def sheet(name, layers, cols):
    rows = len(layers) // cols; C = np.zeros((rows * N, cols * N, 4), np.uint8); D = np.zeros((rows * N, cols * N, 3), np.uint8)
    for i, (what, m) in enumerate(layers):
        s = (slice(i // cols * N, (i // cols + 1) * N), slice(i % cols * N, (i % cols + 1) * N)); C[s][..., :3] = np.clip(m["c"], 0, 1) ** (1 / 2.2) * 255 + 0.5
        C[s][..., 3] = 51 + np.clip(m["m"], 0, 1) * 204; D[s][..., :2] = np.clip(m["n"] * 0.5 + 0.5, 0, 1) * 255; D[s][..., 2] = np.clip(m["r"], 0, 1) * 255
    Image.fromarray(C, "RGBA").save(OUT / f"{name}.webp", quality=82, alpha_quality=70, method=4, exact=True)
    Image.fromarray(D, "RGB").save(OUT / f"{name}_shape.jpg", quality=86, subsampling=0)
    print(name, [w for w, _ in layers])

# ---- plants: cards put together from single photographed twigs, leaves and blades. Colours are premultiplied linear light.
class Bit:
    """One cut-out twig, leaf or blade, standing on its root."""
    def __init__(s, a, root=None):
        ys, xs = np.nonzero(a[..., 3] > 0.4); s.root = root or (float(xs[ys > ys.max() - max(np.ptp(ys) * 0.03, 2)].mean()), float(ys.max())); s.long = s.root[1] - float(ys.min()); s.mips = [a]
        while min(s.mips[-1].shape[:2]) > 12 and len(s.mips) < 5: m = s.mips[-1]; s.mips.append(cv2.resize(m, (m.shape[1] // 2, m.shape[0] // 2), interpolation=cv2.INTER_AREA))
_sheets = {}
def cut(name, x, y, turn=0, tone=(1, 1, 1)):
    """The cut-out nearest to a point (0..1) of a photographed sheet."""
    if name not in _sheets:
        big = name[0].isupper(); c = [("twig_diff", "twig_alpha"), ("Diffuse", "Alpha")][0 if "tree" in name else 1]
        col = cv2.imread(str(ambient(name, "Color") if big else haven(name, c[0])))[..., ::-1]; al = cv2.imread(str(ambient(name, "Opacity") if big else haven(name, c[1])), 0)
        al = cv2.resize(al, (col.shape[1], col.shape[0])); n, l, st, ce = cv2.connectedComponentsWithStats((al > 110).astype(np.uint8)); _sheets[name] = ((col / 255.0).astype(np.float32) ** 2.2, al.astype(np.float32) / 255, l, st, ce)
    col, al, l, st, ce = _sheets[name]; H, W = al.shape
    d = np.hypot(ce[:, 0] / W - x, ce[:, 1] / H - y) + (st[:, 4] < 900) * 9; d[0] = 99; k = int(d.argmin()); x0, y0, w, h = st[k][:4]; p = 3
    x1, y1, x0, y0 = min(x0 + w + p, W), min(y0 + h + p, H), max(x0 - p, 0), max(y0 - p, 0); a = al[y0:y1, x0:x1] * (cv2.dilate((l[y0:y1, x0:x1] == k).astype(np.uint8), np.ones((5, 5))) > 0)
    out = np.dstack([col[y0:y1, x0:x1] * np.array(tone, np.float32) * a[..., None], a]).astype(np.float32)
    if turn:
        r = math.hypot(*out.shape[:2]); q = int(r) + 4; M = cv2.getRotationMatrix2D((out.shape[1] / 2, out.shape[0] / 2), turn, 1); M[0, 2] += q / 2 - out.shape[1] / 2; M[1, 2] += q / 2 - out.shape[0] / 2; out = cv2.warpAffine(out, M, (q, q), flags=cv2.INTER_LINEAR)
    return Bit(out)
class Card:
    K = 2
    def __init__(s, w, h): s.w, s.h = w, h; s.a = np.zeros((h * s.K, w * s.K, 4), np.float32); s.late = []
    def put(s, bit, x, y, ang, long, light=1.0, wide=1.0, flip=False, shade=0.45, tone=None):
        k = long * s.K / bit.long; mip = 0
        while k * 2 ** mip < 0.5 and mip + 1 < len(bit.mips): mip += 1
        a = bit.mips[mip]; q = k * 2 ** mip; rx, ry = bit.root[0] / 2 ** mip, bit.root[1] / 2 ** mip; f = -wide if flip else wide; co, si = math.cos(ang), math.sin(ang); X, Y = x * s.K, y * s.K
        M = np.array([[q * co * f, -q * si, 0], [q * si * f, q * co, 0]]); M[:, 2] = np.array([X, Y]) - M[:, :2] @ np.array([rx, ry]); h, w = a.shape[:2]
        c = (M @ np.array([[0, w, 0, w], [0, 0, h, h], [1, 1, 1, 1]])); x0, y0 = np.floor(c.min(1)).astype(int) - 9; x1, y1 = np.ceil(c.max(1)).astype(int) + 9
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, s.w * s.K), min(y1, s.h * s.K)
        if x1 <= x0 or y1 <= y0: return
        M[0, 2] -= x0; M[1, 2] -= y0; p = cv2.warpAffine(a, M, (int(x1 - x0), int(y1 - y0)), flags=cv2.INTER_LINEAR); d = s.a[y0:y1, x0:x1]
        if shade: b = cv2.GaussianBlur(np.roll(p[..., 3], (4, 2), (0, 1)), (0, 0), 4); d[..., :3] *= (1 - shade * b)[..., None]
        p[..., :3] *= light if tone is None else light * np.array(tone, np.float32); d[:] = p + d * (1 - p[..., 3:4])
    def done(s):
        a = cv2.resize(s.a, (s.w, s.h), interpolation=cv2.INTER_AREA); c = a.copy(); f = c.copy()
        for sg in (2, 5, 14, 40): b = cv2.GaussianBlur(c, (0, 0), sg); f = np.where(f[..., 3:] < 0.08, np.where(b[..., 3:] > 0.002, b / np.maximum(b[..., 3:], 1e-4) * 0.081, f), f)     # colour under the rim
        rgb = f[..., :3] / np.maximum(f[..., 3:], 1e-4); return np.dstack([np.clip(rgb, 0, 1) ** (1 / 2.2), np.clip((a[..., 3] - 0.12) * 1.35, 0, 1)])
U = random.uniform
def stem(colour, w=14, h=220):
    x = np.linspace(-1, 1, w); a = np.zeros((h, w + 4, 4), np.float32); l = 0.35 + 0.65 * np.sqrt(np.maximum(1 - (x + 0.25) ** 2 / 1.6, 0)); g = 0.8 + 0.4 * cv2.resize(rng.random((h // 6, 4)).astype(np.float32), (w, h))
    a[:, 2:-2, :3] = np.array(colour) ** 2.2 * (l * g)[..., None]; a[:, 2:-2, 3] = 1; return Bit(a, (w / 2 + 2, h - 1))
def twig(c, bit, pts, thick, light=1.0):
    for i in range(len(pts) - 1):
        (x, y), (u, v) = pts[i], pts[i + 1]; l = math.hypot(u - x, v - y) + 1; t = thick * (1 - 0.65 * i / len(pts)); c.put(bit, x, y, math.atan2(u - x, y - v), l, light, t * bit.long / (14 * l), shade=0)
def path(x, y, ang, long, n, bend, wild=0.08):
    p = [(x, y)]; a = [ang]
    for i in range(n): x += math.sin(ang) * long / n; y -= math.cos(ang) * long / n; p.append((x, y)); a.append(ang); ang += bend / n + random.gauss(0, wild)
    return p, a
def spray(c, wood, leaves, x, y, ang, long, depth, size, bend=0.0, thick=5.0, spread=0.75, per=6, leafy=True, tone=None, slim=(0.5, 1.0)):
    """A twig with side twigs and leaves; the leaves are kept back and drawn last."""
    pts, dirs = path(x, y, ang, long, per, bend); twig(c, wood, pts, thick, U(0.8, 1.1)); side = random.choice((-1, 1))
    for i in range(1, per + 1):
        (px, py), a = pts[i], dirs[i]; side = -side
        if depth > 0 and i < per: spray(c, wood, leaves, px, py, a + side * U(spread * 0.7, spread * 1.2), long * U(0.42, 0.62) * (1 - 0.4 * i / per), depth - 1, size, bend * 0.8, thick * 0.55, spread, max(per - 1, 3), leafy, tone, slim)
        if leafy and (depth < 2 or i > per // 2):
            for o in ((side, -side) if i < per else (side, -side, 0)):
                if random.random() < 0.85: c.late.append((random.choice(leaves), px, py, a + o * U(0.45, 1.25), size * U(0.72, 1.15), U(0.62, 1.12), U(*slim), random.random() < 0.5, tone))
def leaves_on(c, shade=0.5):
    random.shuffle(c.late); n = len(c.late)
    for i, (b, x, y, a, l, li, w, f, t) in enumerate(c.late): c.put(b, x, y, a, l, li * (0.62 + 0.45 * i / max(n, 1)), w, f, shade, t)
    c.late = []; return c
def needles(c, firs, wood, x, y, ang, long, wide, bend=0.0, tone=(1, 1, 1)):
    """A whole bough of spruce: side twigs shorten towards the tip."""
    n = 22; pts, dirs = path(x, y, ang, long, n, bend, 0.03); todo = []; twig(c, wood, pts, 9)
    for i in range(1, n + 1):
        t = i / n; reach = wide * min(1, 0.45 + t * 3.0) * (1 - t) ** 0.85 * (1.0 if i % 2 else 0.62) + long * 0.035
        for o in (-1, 1):
            a = dirs[i] + o * U(0.62, 0.98) * (1 - 0.4 * t); q, qa = path(*pts[i], a, reach * U(0.8, 1.08), max(int(reach / 34), 1), -o * 0.35, 0.06); twig(c, wood, q, 3.5)
            for j in range(len(q)):
                for oo in (-1, 1, 0): todo.append((random.choice(firs), *q[j], qa[j] + oo * U(0.35, 0.8), U(52, 80) * (1 - 0.3 * t), U(0.55, 1.05), U(0.8, 1.1), random.random() < 0.5, tone))
        todo.append((random.choice(firs), *pts[i], dirs[i] + U(-0.4, 0.4), U(55, 85) * (1 - 0.25 * t), U(0.7, 1.15), 1, random.random() < 0.5, tone))
    c.late = todo; return leaves_on(c, 0.5)
def bloom(petals, colour, heart, slim=0.42, size=96, notch=False):
    im = Image.new("RGBA", (size * 4, size * 4), (0, 0, 0, 0)); d = ImageDraw.Draw(im); m = size * 2
    for k in range(petals):
        a = math.tau * k / petals + U(-0.06, 0.06); q = U(0.80, 1.05); r = m * 0.92; pts = [(m + math.cos(a + math.sin(math.pi * t) * slim * o) * r * t, m + math.sin(a + math.sin(math.pi * t) * slim * o) * r * t) for o in (1, -1) for t in (np.linspace(0, 1, 9) if o == 1 else np.linspace(1, 0, 9))]
        d.polygon(pts, fill=tuple(int(v * 255 * q) for v in colour) + (255,)); d.line([(m, m), (m + math.cos(a) * r * 0.8, m + math.sin(a) * r * 0.8)], fill=tuple(int(v * 215 * q) for v in colour) + (255,), width=4)
    if heart: r = m * 0.24; d.ellipse([m - r, m - r, m + r, m + r], fill=tuple(int(v * 255) for v in heart) + (255,))
    a = np.asarray(im.resize((size, size), Image.LANCZOS), np.float32) / 255; a = np.dstack([a[..., :3] ** 2.2 * a[..., 3:], a[..., 3]]); return Bit(a, (size / 2, size - 3))
def ball(colour, size=40):
    t = np.linspace(-1, 1, size); X, Y = np.meshgrid(t, t); r = X * X + Y * Y; l = np.clip(0.35 + 0.75 * np.sqrt(np.maximum(1 - r, 0)) * (0.7 - 0.45 * Y - 0.25 * X), 0, 2) + 0.9 * np.exp(-((X + 0.35) ** 2 + (Y + 0.45) ** 2) * 22)
    a = np.zeros((size, size, 4), np.float32); on = np.clip((1 - r) * 8, 0, 1); a[..., :3] = np.array(colour) ** 2.2 * (l * on)[..., None]; a[..., 3] = on; return Bit(a, (size / 2, size - 1))
def tuft(w, h, blades, n, lean, low=0.45, tone=None, ears=(), n_ears=0, spread=0.16, fat=1.0):
    c = Card(w, h); items = []
    for i in range(n): x = random.gauss(0, 1) * spread * w; items.append((random.choice(blades), w / 2 + x, h - 2, random.gauss(0, 1) * lean + x / w * 1.1, h * U(low, 0.93), U(0.55, 1.12), fat * U(0.7, 1.4), random.random() < 0.5, tone))
    items.sort(key=lambda i: -i[4] + U(-60, 60))
    for i in range(n_ears): x = random.gauss(0, 1) * spread * w; items.insert(random.randrange(len(items)), (random.choice(ears), w / 2 + x, h - 2, random.gauss(0, 1) * lean * 0.7 + x / w, h * U(0.75, 0.97), U(0.8, 1.15), U(0.9, 1.3), random.random() < 0.5, None))
    for i, (b, x, y, a, l, li, wi, f, t) in enumerate(items): c.put(b, x, y, a, l, li * (0.6 + 0.5 * i / len(items)), wi, f, 0.35, t)
    return c
def plants():
    bark = stem((0.30, 0.23, 0.17)); dark = stem((0.23, 0.16, 0.13)); green = stem((0.34, 0.40, 0.18)); red = stem((0.42, 0.22, 0.16)); pale = stem((0.40, 0.36, 0.29)); out = {}
    firs = [cut("fir_tree_01", 0.31, 0.18, 0, (1.0, 1.05, 0.95)), cut("fir_tree_01", 0.81, 0.22), cut("fir_tree_01", 0.47, 0.59), cut("fir_tree_01", 0.79, 0.66), cut("fir_tree_01", 0.56, 0.16), cut("fir_tree_01", 0.56, 0.33)]
    for k, (w, b) in enumerate(((215, 0.16), (185, -0.2), (230, 0.0))): out[f"spruce{k}"] = needles(Card(512, 896), firs, bark, 256, 893, 0.02, 800, w, b, (0.92, 1.0, 0.92))
    c = Card(384, 512); needles(c, firs, bark, 192, 509, 0, 425, 120); out["sprucetop"] = c
    c = Card(384, 512); needles(c, firs, bark, 192, 509, 0, 425, 95, 0, (0.85, 1.05, 1.25)); out["juniper"] = c
    pines = [cut("pine_tree_01", 0.12, 0.19, 0, (0.85, 1.05, 0.95)), cut("pine_tree_01", 0.80, 0.43, 65, (0.85, 1.05, 0.95))]
    for k in range(2):
        c = Card(512, 512)
        for a in (-0.75, 0.0, 0.7): twig(c, bark, path(256, 510, a, 300, 5, -a * 0.4)[0], 9)
        for ring, (n, r) in enumerate(((15, 175), (13, 105), (9, 40))):
            for i in range(n): a = -1.9 + 3.8 * (i + U(0, 1)) / n; x, y = 256 + math.sin(a) * r * 0.9, 330 - math.cos(a) * r * 0.75; c.put(random.choice(pines), x - math.sin(a) * 40, y + math.cos(a) * 40, a * 0.95 + U(-0.25, 0.25), U(135, 185), U(0.55, 0.8) + ring * 0.2, U(0.9, 1.2), random.random() < 0.5, 0.5)
        out[f"pine{k}"] = c
    birch = [cut("shrub_01", *p, 0, (0.95, 0.92, 0.75)) for p in ((0.57, 0.21), (0.81, 0.24), (0.82, 0.57), (0.34, 0.60))]
    for k in range(3): c = Card(512, 640); [spray(c, dark, birch, 256 + o * 26, 638, o * 0.36 + U(-0.08, 0.08), U(430, 500) * (1 - 0.18 * abs(o)), 1, 45, U(-0.3, 0.3), 5, 0.55, 8) for o in (-1, 1, 0)]; out[f"birch{k}"] = leaves_on(c)
    oaks = [cut("LeafSet016", *p, 0, (0.62, 0.70, 0.55)) for p in ((0.16, 0.22), (0.47, 0.21), (0.79, 0.22), (0.18, 0.72), (0.8, 0.74), (0.51, 0.74))]
    for k in range(2): c = Card(512, 512); [spray(c, bark, oaks, 256 + o * 20, 510, o * 0.6 + U(-0.1, 0.1), U(290, 340), 1, 70, U(-0.3, 0.3), 7, 0.75, 5) for o in (-1, 1, 0)]; out[f"oak{k}"] = leaves_on(c)
    hazel = [cut("LeafSet024", x, y, 0, (0.80, 0.82, 0.72)) for x in (0.17, 0.5, 0.83) for y in (0.17, 0.51)]
    for k in range(2): c = Card(512, 512); [spray(c, bark, hazel, 256 + o * 20, 510, o * 0.55 + U(-0.1, 0.1), U(290, 340), 1, 58, U(-0.3, 0.3), 6, 0.75, 6) for o in (-1, 1, 0)]; out[f"hazel{k}"] = leaves_on(c)
    slim = [cut("shrub_02", *p, 0, (0.85, 1.0, 0.72)) for p in ((0.57, 0.61), (0.89, 0.63), (0.74, 0.64))]
    c = Card(512, 512); [spray(c, pale, slim, 256 + o * 24, 510, o * 0.5 + U(-0.1, 0.1), U(330, 380), 1, 56, o * 0.3, 5, 0.5, 8, slim=(0.8, 1.3)) for o in (-1, 1, 0)]; out["willow"] = leaves_on(c)
    feather = Card(150, 260); twig(feather, green, [(75, 258), (75, 40)], 4)
    for i in range(7):
        for o in (-1, 1): feather.put(random.choice(slim), 75, 215 - i * 27, o * 1.05, 74 - abs(i - 2) * 6, U(0.8, 1.05), 1.45, o < 0, 0.2, (0.95, 1.0, 0.85))
    feather.put(slim[0], 75, 62, 0, 60, 1, 1.5, False, 0.2); feather = Bit(cv2.resize(feather.a, (150, 260), interpolation=cv2.INTER_AREA)); berry = ball((0.80, 0.13, 0.06))
    for k in range(2):
        c = Card(512, 512); [spray(c, bark, [feather], 256 + o * 20, 510, o * 0.55 + U(-0.1, 0.1), U(225, 265), 1, 118, U(-0.3, 0.3), 6, 0.8, 4, slim=(0.8, 1.1)) for o in (-1, 1, 0)]; leaves_on(c)
        for bx, by in ((150, 190), (330, 150), (260, 290), (400, 270))[k::1 + (k == 1)]:
            for i in range(46): a, r = U(0, math.tau), math.sqrt(random.random()) * 40; c.put(berry, bx + math.cos(a) * r, by + math.sin(a) * r * 0.62 + 8, 0, U(13, 17), U(0.75, 1.1), 1, False, 0.5)
        out[f"rowan{k}"] = c
    for k in range(3): c = Card(512, 640); w = (dark, bark, dark)[k]; [spray(c, w, [], 256 + o * 22, 638, o * 0.38 + U(-0.08, 0.08), U(420, 490) * (1 - 0.15 * abs(o)), 2, 0, U(-0.35, 0.35), 6.5, 0.55, 8, False) for o in (-1, 1, 0)]; out[f"bare{k}"] = c
    for k, p in enumerate(((0.17, 0.56), (0.39, 0.46))): c = Card(192, 640); c.put(cut("fern_02", *p), 96, 637, 0, 625, 0.85, 1.1); out[f"fern{k}"] = c
    greens = [cut("Foliage001", x, 0.56, 0, (0.75, 0.90, 0.62)) for x in (0.16, 0.06, 0.36, 0.56, 0.47, 0.76)] + [cut("grass_medium_02", 0.17, 0.57, 0, (0.8, 0.95, 0.65)), cut("grass_medium_02", 0.68, 0.59, 0, (0.8, 0.95, 0.65))]
    dry = [cut("grass_medium_02", *p) for p in ((0.5, 0.39), (0.17, 0.57), (0.68, 0.59), (0.38, 0.53))]; ears = [cut("Foliage002", x, 0.42, 0, (0.8, 0.72, 0.55)) for x in (0.86, 0.42, 0.64, 0.14)]
    for k in range(3): out[f"grass{k}"] = tuft(512, 384, greens, 85, 0.30 + 0.06 * k, 0.40, None, ears, (0, 5, 9)[k], 0.17, 1.5)
    out["drygrass"] = tuft(512, 384, dry + greens[:2], 80, 0.36, 0.4, (1.25, 1.02, 0.62), ears, 12, 0.17, 1.3); out["sedge"] = tuft(512, 512, greens, 110, 0.26, 0.55, (0.72, 0.85, 0.75), ears, 6, 0.14, 1.2)
    brown = Card(40, 260); twig(brown, green, [(20, 258), (20, 100)], 5); brown.put(stem((0.36, 0.22, 0.12), 14, 90), 20, 118, 0, 78, 1.0, 0.62, False, 0); brown.put(green, 20, 38, 0, 30, 1, 0.3, False, 0); brown = Bit(cv2.resize(brown.a, (40, 260), interpolation=cv2.INTER_AREA))
    out["reed0"] = tuft(512, 768, greens, 60, 0.13, 0.55, (0.85, 0.92, 0.66), [brown], 9, 0.17, 1.6); out["reed1"] = tuft(512, 768, greens, 55, 0.15, 0.6, (0.95, 0.95, 0.62), ears, 16, 0.18, 1.5)
    out["rye"] = tuft(512, 512, ears, 60, 0.10, 0.80, (1.55, 1.30, 0.72), ears, 25, 0.2, 1.5); out["ryegreen"] = tuft(512, 512, greens, 85, 0.13, 0.7, (0.85, 1.0, 0.72), (), 0, 0.2, 1.3)
    pink = [bloom(4, (0.80, 0.18, 0.55), (0.93, 0.80, 0.88), 0.62), bloom(4, (0.70, 0.13, 0.48), (0.9, 0.75, 0.85), 0.55)]; bud = ball((0.62, 0.14, 0.36))
    for k in range(2):                                  # fireweed
        c = Card(256, 640)
        for sx, sh in ((128, 600), (80, 480), (182, 520))[: 3 - k]:
            pts, _ = path(sx, 638, (sx - 128) / 600, sh, 14, U(-0.12, 0.12), 0.02); twig(c, red, pts, 6)
            for i in range(1, 9): [c.put(random.choice(slim), *pts[i], o * U(0.8, 1.2), U(62, 92) * (1 - i * 0.05), U(0.7, 1.05), 1.0, o < 0, 0.4, (0.9, 1.05, 0.8)) for o in (-1, 1)]
            for i in range(74):
                t = 0.60 + 0.38 * (i / 74); j = min(int(t * 14), 13); f = t * 14 - j; x = pts[j][0] * (1 - f) + pts[j + 1][0] * f; y = pts[j][1] * (1 - f) + pts[j + 1][1] * f; r = 40 * (1 - t) ** 0.55 + 3; o = U(-1, 1)
                if t < 0.90: c.put(random.choice(pink), x + o * r, y + U(-5, 5) + 13, U(-0.6, 0.6), U(24, 33) * (1.35 - 0.6 * t), U(0.75, 1.15), U(0.6, 1), False, 0.45)
                else: c.put(bud, x + o * r * 0.6, y + 5, 0, U(7, 11), 1, 0.7, False, 0.3)
        out[f"fireweed{k}"] = c
    def flowers(heads, size, n, leaf, tall=0.9):
        c = tuft(256, 384, greens, 26, 0.35, 0.25, None, (), 0, 0.2, 1.3); tops = []
        for i in range(n): x = 128 + random.gauss(0, 34); pts, _ = path(x, 382, (x - 128) / 330, 384 * U(0.5, tall), 6, U(-0.15, 0.15), 0.04); twig(c, green, pts, 3); tops.append(pts[-1]); [c.put(random.choice(leaf), *pts[j], random.choice((-1, 1)) * U(0.5, 1.1), U(26, 48), U(0.7, 1), 0.8, False, 0.3) for j in (1, 2, 3)]
        for x, y in tops: c.put(random.choice(heads), x, y + size / 2, U(-0.5, 0.5), size * U(0.8, 1.15), U(0.85, 1.1), U(0.65, 1.0), False, 0.35)
        return c
    out["daisy"] = flowers([bloom(17, (0.95, 0.95, 0.92), (0.92, 0.70, 0.12), 0.16) for _ in range(3)], 44, 11, slim); out["butter"] = flowers([cut("celandine_01", 0.34, 0.8), cut("celandine_01", 0.51, 0.87), cut("dandelion_01", 0.68, 0.13)], 40, 13, hazel); out["bluet"] = flowers([bloom(11, (0.25, 0.32, 0.80), (0.30, 0.16, 0.50), 0.22), bloom(5, (0.45, 0.40, 0.85), None, 0.5)], 38, 12, slim)
    c = Card(384, 256); bell = ball((0.66, 0.34, 0.60)); [(twig(c, dark, (q := path(192 + U(-60, 60), 254, U(-0.9, 0.9), U(120, 215), 8, 0)[0]), 3), [c.put(random.choice(firs), *q[j], U(-0.5, 0.5), 26, U(0.6, 1), 1, False, 0.3, (1.1, 1.0, 0.7)) for j in range(1, 8)], [c.put(bell, q[j][0] + U(-6, 6), q[j][1] + U(-6, 10), 0, U(7, 11), U(0.7, 1.2), 1, False, 0.3) for j in (4, 5, 6, 7, 8) for _ in range(5)]) for _ in range(34)]; out["heather"] = c
    small = [cut("shrub_04", *p, 0, (0.8, 1.05, 0.7)) for p in ((0.48, 0.5), (0.43, 0.79), (0.65, 0.47))]; c = Card(384, 320); [spray(c, red, small, 192 + o * 18, 318, o * 0.32, U(210, 270), 1, 34, 0, 4, 0.8, 6, slim=(0.8, 1.2)) for o in (-3, -2, -1, 0, 1, 2, 3)]; leaves_on(c); blue = ball((0.18, 0.20, 0.42)); [c.put(blue, 192 + random.gauss(0, 70), 150 + random.gauss(0, 48), 0, U(11, 15), 1, 1, False, 0.4) for _ in range(24)]; out["berry"] = c
    big = [cut("weed_plant_02", 0.51, 0.14, 70), cut("weed_plant_02", 0.46, 0.37, 78), cut("weed_plant_02", 0.67, 0.89, -100)]; c = Card(384, 320); [c.put(random.choice(big), 192, 318, a + U(-0.1, 0.1), U(215, 290), U(0.7, 1.05), U(0.8, 1.1), random.random() < 0.5, 0.5) for a in (-1.35, 1.35, -1.0, 1.0, -0.65, 0.65, -0.3, 0.3, 0.02)]; out["dock"] = c
    return out
def card_sheet(cards, size=4096, tall=3072, gap=10):
    todo = sorted(cards.items(), key=lambda i: (-i[1].h, -i[1].w)); im = np.zeros((tall, size, 4), np.float32); im[..., :3] = 0.3; x = y = gap; row = 0; where = {}
    for name, c in todo:
        if x + c.w + gap > size: x = gap; y += row + gap; row = 0
        assert y + c.h + gap <= tall, name; im[y:y + c.h, x:x + c.w] = c.done(); where[name] = [x / size, y / tall, c.w / size, c.h / tall]; x += c.w + gap; row = max(row, c.h)
    Image.fromarray((np.clip(im, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(OUT / "plants.webp", quality=88, alpha_quality=90, method=4, exact=True); (OUT / "plants.json").write_text(json.dumps(where, indent=1)); print("plants", len(where), "used to", y + row, "of", tall)

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True); want = sys.argv[2:] or ["made", "ground", "plants"]
    if "made" in want: sheet("made", made(), 6)      # new rows also need slices/vertical in both .import files
    if "ground" in want: sheet("ground", ground(), 4)
    if "plants" in want: card_sheet(plants())
