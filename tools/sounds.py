#!/usr/bin/env python3
"""Makes every sound of the game from nothing but numbers. Needs numpy and ffmpeg: python3 tools/sounds.py [name ...]"""
import subprocess
import sys
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "sound"
TAU = 2 * np.pi


# --- building blocks ---------------------------------------------------------

def clock(seconds):
    return np.arange(int(seconds * SR)) / SR


def white(seconds):
    return rng.standard_normal(int(seconds * SR))


def shaped(x, curve):
    """Filters in a circle, so a loop stays seamless. curve: frequency -> gain."""
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1.0)
    return np.fft.irfft(np.fft.rfft(x) * curve(f), len(x))


def bump(centre, octaves):
    return lambda f: np.exp(-0.5 * (np.log2(f / centre) / octaves) ** 2)


def band(low, high):
    return lambda f: 1 / np.sqrt((1 + (low / f) ** 4) * (1 + (f / high) ** 4))


def burst(seconds, fall, low, high, attack=0.0008):
    """A short puff of noise."""
    t = clock(seconds)
    return shaped(white(seconds), band(low, high)) * np.exp(-t / fall) * np.minimum(t / attack, 1)


def ring(seconds, *modes, attack=0.0004):
    """Something struck: (frequency, seconds to fade, loudness) for each tone it has."""
    t = clock(seconds)
    return sum(a * np.sin(TAU * f * t) * np.exp(-t / d) for f, d, a in modes) * np.minimum(t / attack, 1) * np.minimum((seconds - t) / 0.03, 1)


def glide(f):
    return np.sin(TAU * np.cumsum(f) / SR)


def bell_curve(n, sharp=0.25):
    """Fades in and out within its length."""
    x = np.linspace(0, 1, n)
    return np.minimum(1, np.minimum(x, 1 - x) / sharp) ** 1.5


def put(track, sound, at, gain=1.0, pan=0.0):
    """Adds a sound to a loop; what runs over the end comes back at the start."""
    where = (int(at * SR) + np.arange(len(sound))) % track.shape[-1]
    if track.ndim == 1:
        np.add.at(track, where, sound * gain)
    else:
        for side, share in ((0, np.cos((pan + 1) * np.pi / 4)), (1, np.sin((pan + 1) * np.pi / 4))):
            np.add.at(track[side], where, sound * gain * share)


def room(x, seconds, wet, bright=2500, circle=False, wide=True):
    """The valley answers. Turns mono into stereo if wide."""
    sides = x if x.ndim == 2 else ([x, x] if wide else [x])
    n = len(sides[0]) + (0 if circle else int(seconds * SR))
    out = []
    for side in sides:
        t = clock(seconds)
        echo = shaped(white(seconds), band(180, bright)) * np.exp(-t * 6.9 / seconds) * np.minimum(t / 0.012, 1)
        echo /= np.sqrt(np.sum(echo ** 2))
        size = n if circle else 2 * n
        tail = np.fft.irfft(np.fft.rfft(np.pad(side, (0, size - len(side)))) * np.fft.rfft(np.pad(echo, (0, size - len(echo)))), size)[:n]
        out.append(np.pad(side, (0, n - len(side))) + wet * tail)
    return np.array(out) if wide else out[0]


def pluck(f, seconds=1.6, bright=1.0):
    """A gut string: high partials die first."""
    return ring(seconds, *[(f * k * (1 + 0.0002 * k * k), 0.75 / (1 + 0.55 * k), bright ** k / k * (0.4 + abs(np.sin(k * 0.62)))) for k in range(1, 14) if f * k < 12000], attack=0.002)


def loops(cycles, seconds, rough=1.0):
    """A slow random wave that ends where it began."""
    t = clock(seconds) / seconds
    return sum(np.sin(TAU * (k * t + rng.random())) / k ** rough for k in cycles)


# --- loops -------------------------------------------------------------------

def wind():
    s = 22
    where = 1.55 + 0.75 * loops((1, 2, 3, 5), s) / 1.8
    loud = np.clip(0.55 + 0.42 * loops((1, 3, 4, 7, 11), s) / 1.7, 0.06, None) ** 1.4
    out = []
    for side in range(2):
        x = np.zeros(s * SR)
        for c in np.geomspace(130, 1500, 13):
            x += shaped(white(s), bump(c, 0.17)) * np.exp(-0.5 * ((np.log2(c / 130) - where) / 0.6) ** 2)
        out.append(x * loud + 0.35 * shaped(white(s), bump(110, 0.5)) * loud)
    return np.array(out)


def river():
    s = 15
    out = []
    for side in range(2):
        x = shaped(white(s), lambda f: (f / 420) / (1 + (f / 420) ** 2.2) / (1 + (f / 3600) ** 2))
        out.append(x / np.std(x) * (1 + 0.16 * loops(range(20, 70, 7), s, 0.0)))
    out = np.array(out) * 0.30
    for i in range(1500):         # bubbles
        f = np.exp(rng.uniform(np.log(320), np.log(1900)))
        d = rng.uniform(9, 22) / f
        t = clock(d * 4)
        put(out, glide(f * (1 + rng.uniform(0.1, 0.5) * t / d / 4)) * np.exp(-t / d) * np.minimum(t / 0.002, 1), rng.random() * s, 1.6 * rng.random() ** 3, rng.uniform(-0.8, 0.8))
    return out


def fire():
    s = 10
    x = shaped(white(s), bump(120, 0.7))
    x = x / np.std(x) * (0.10 + 0.05 * loops(range(3, 40, 5), s, 0.3))
    for i in range(190):
        big = rng.random() ** 6
        f = rng.uniform(700, 3800)
        click = burst(0.05, 0.0015 + 0.006 * big, 500, 9000) * 0.5 + ring(0.05, (f, 0.002 + 0.007 * big, 0.6))
        put(x, click, rng.random() * s, 0.10 + 1.1 * big)
    return x


def birds():
    s = 40
    x = np.zeros((2, s * SR))

    def note(at, f0, f1, d, gain, pan):
        n = int(d * SR)
        put(x, glide(np.geomspace(f0, f1, n)) * bell_curve(n, 0.3), at, gain, pan)

    def warbler(at, gain, pan):       # a falling string of whistles
        for i in range(15):
            f = 5000 - 2100 * (i / 14) ** 0.8
            note(at + i * 0.145, f * 1.13, f * 0.92, 0.095, gain * (0.35 + 0.65 * np.sin(np.pi * (i + 1) / 17)), pan)

    def tit(at, gain, pan):
        for i in range(5):
            note(at + i * 0.36, 4750, 4650, 0.09, gain, pan)
            note(at + i * 0.36 + 0.13, 3650, 3560, 0.15, gain * 0.9, pan)

    def finch(at, gain, pan):         # hurries downhill and ends in a flourish
        now = at
        for i in range(11):
            f = 5300 - 210 * i
            note(now, f * 1.18, f * 0.86, 0.075, gain * (0.4 + 0.05 * i), pan)
            now += 0.17 - 0.008 * i
        note(now, 2700, 4300, 0.11, gain, pan)
        note(now + 0.13, 4600, 2500, 0.16, gain, pan)

    def blackbird(at, gain, pan):     # slow and mellow
        for f0, f1, d in ((1850, 2150, 0.22), (2350, 1950, 0.20), (1700, 1720, 0.30), (2100, 2500, 0.16), (2300, 1800, 0.26)):
            note(at, f0, f1, d, gain, pan)
            at += d + rng.uniform(0.03, 0.10)

    def cuckoo(at, gain, pan):
        for i in range(4):
            note(at + i * 1.35, 655, 640, 0.20, gain, pan)
            note(at + i * 1.35 + 0.36, 520, 508, 0.34, gain * 0.95, pan)

    warbler(1.0, 0.45, -0.6), blackbird(5.2, 0.40, 0.5), tit(9.0, 0.28, 0.1), cuckoo(12.5, 0.34, -0.3), finch(15.0, 0.33, 0.8), warbler(20.4, 0.30, 0.5)
    blackbird(23.6, 0.42, -0.7), tit(27.5, 0.20, -0.4), finch(30.2, 0.24, -0.1), blackbird(33.0, 0.22, 0.2), warbler(36.0, 0.38, 0.7)
    return room(x, 1.7, 0.55, 4500, circle=True)


def crickets():
    s = 9
    x = np.zeros((2, s * SR))
    for who in range(5):
        f, pan, pace, gain = rng.uniform(4300, 6800), rng.uniform(-1, 1), rng.uniform(17, 27), rng.uniform(0.3, 1.0)
        at = rng.random() * 2
        while at < s - 0.6:
            long = rng.uniform(0.6, 1.5)
            for k in range(int(long * pace)):
                n = int(0.022 * SR)
                put(x, glide(np.full(n, f * rng.uniform(0.99, 1.01))) * bell_curve(n, 0.4), at + k / pace, gain * min(1, (k + 2) / 9), pan)
            at += long + rng.uniform(0.5, 2.0)
    return x


def hooves():
    """Half a dozen horses galloping over snow."""
    s = 3.2
    x = np.zeros(int(s * SR))
    for horse in range(6):
        start = rng.random() * s
        for stride in range(7):
            for beat, gain in ((0.0, 0.8), (0.11, 0.7), (0.20, 1.0)):
                at = start + stride * s / 7 + beat + rng.normal(0, 0.008)
                hoof = ring(0.16, (rng.uniform(68, 92), 0.035, 1.0), (rng.uniform(150, 210), 0.018, 0.5), attack=0.003) + 0.35 * burst(0.16, 0.022, 350, 2600, 0.004)
                put(x, hoof, at, gain * rng.uniform(0.5, 1.0))
    return x


# --- work --------------------------------------------------------------------

def chop():
    x = ring(0.45, (118, 0.05, 0.9), (415, 0.05, 0.7), (790, 0.035, 0.55), (1370, 0.022, 0.4), (2240, 0.012, 0.25)) + 0.8 * burst(0.45, 0.009, 900, 7000)
    return room(x, 0.8, 0.22, 2200, wide=False)


def hammer():
    x = ring(0.35, (240, 0.03, 0.5), (640, 0.032, 0.8), (1180, 0.022, 0.6), (1930, 0.014, 0.35)) + 0.5 * burst(0.35, 0.005, 1200, 8000)
    return room(x, 0.7, 0.18, 2500, wide=False)


def anvil():
    hit = ring(1.5, (1240, 0.30, 0.35), (2130, 0.42, 0.8), (3390, 0.30, 0.6), (4710, 0.20, 0.45), (6230, 0.12, 0.3), (7900, 0.07, 0.2)) + 0.5 * burst(1.5, 0.003, 2000, 12000)
    x = hit.copy()
    put(x, hit * 0.22, 0.14)
    put(x, hit * 0.10, 0.23)
    x[int(1.45 * SR):] *= np.linspace(1, 0, len(x) - int(1.45 * SR))
    return room(x, 0.9, 0.12, 4000, wide=False)


def creak():
    """Fibres tear one after another, faster and faster."""
    s = 1.75
    x = np.zeros(int(s * SR))
    at = 0.05
    while at < s - 0.1:
        k = at / s
        put(x, ring(0.09, (rng.uniform(420, 560), 0.018, 0.8), (rng.uniform(900, 1300), 0.012, 0.6), (rng.uniform(1900, 2600), 0.006, 0.4)) + 0.3 * burst(0.09, 0.006, 800, 6000), at, (0.15 + 0.85 * k) * rng.uniform(0.3, 1.0))
        at += rng.exponential(0.085 * (1 - k) + 0.014)
    x += shaped(white(s), band(300, 2600)) * np.linspace(0, 1, len(x)) ** 3 * 0.22
    return x


def crash():
    s = 1.7
    x = np.zeros(int(s * SR))
    put(x, ring(0.9, (52, 0.20, 1.4), (84, 0.14, 0.9), (150, 0.07, 0.6), (310, 0.05, 0.35), attack=0.004), 0.0)
    x += shaped(white(s), band(250, 4200)) * np.exp(-clock(s) / 0.17) * 0.45
    for i in range(38):
        put(x[:int(1.2 * SR)], burst(0.06, 0.006, 900, 8000) + ring(0.06, (rng.uniform(600, 2400), 0.007, 0.6)), rng.exponential(0.22) % 1.1, 0.55 * rng.random() ** 2)
    return room(x, 1.1, 0.25, 1800, wide=False)


# --- signs for the player ----------------------------------------------------

def click():
    return ring(0.09, (1650, 0.010, 0.7), (2750, 0.006, 0.5), (820, 0.012, 0.4)) + 0.25 * burst(0.09, 0.002, 2000, 9000)


def no():
    x = np.zeros(int(0.42 * SR))
    for at, gain in ((0.0, 1.0), (0.13, 0.8)):
        put(x, ring(0.25, (165, 0.045, 1.0), (262, 0.03, 0.6), (540, 0.012, 0.25), attack=0.002), at, gain)
    return x


def build():
    x = np.zeros(int(0.7 * SR))
    for at, gain, f in ((0.0, 1.0, 1.0), (0.12, 0.55, 1.16), (0.21, 0.25, 0.93)):
        put(x, ring(0.4, (208 * f, 0.07, 1.0), (395 * f, 0.055, 0.7), (702 * f, 0.035, 0.5), (1120 * f, 0.02, 0.3), attack=0.001) + 0.35 * burst(0.4, 0.008, 600, 5000), at, gain)
    return room(x, 0.7, 0.2)


def order():
    x = np.zeros(int(0.5 * SR))
    for at, gain in ((0.0, 0.7), (0.115, 1.0)):
        put(x, ring(0.3, (132, 0.06, 1.0), (325, 0.035, 0.55), (560, 0.022, 0.4), (930, 0.012, 0.3), attack=0.0015) + 0.3 * burst(0.3, 0.006, 500, 4000), at, gain)
    return room(x, 0.6, 0.18)


def blow(f, seconds, gain, scoop=0.94):
    """One breath into a long horn of birch bark: the harder it blows, the brighter it gets."""
    t = clock(seconds)
    force = np.minimum(t / 0.10, 1) ** 1.3 * np.minimum((seconds - t) / 0.22, 1) ** 0.8 * (1 - 0.12 * t / seconds)
    pitch = f * (1 - (1 - scoop) * np.exp(-t / 0.06)) * (1 + 0.004 * np.sin(TAU * 5.1 * t) * np.minimum(t / 0.6, 1)) * (1 - 0.02 * np.clip((t - seconds + 0.25) / 0.25, 0, 1))
    x = 0
    for k in range(1, 19):
        x = x + glide(pitch * k) * force ** (1 + 0.32 * k) * (1.0 if k < 4 else (3.6 / k) ** 1.7) * (0.75 + 0.5 * rng.random())
    return (x + 0.25 * shaped(white(seconds), bump(f * 5, 0.9)) * force) * gain


def horn():
    x = np.zeros(int(3.3 * SR))
    put(x, blow(147, 0.62, 0.8), 0.0)
    put(x, blow(220, 2.35, 1.0), 0.66)
    return room(x, 2.6, 0.55, 1600)


def gusli():
    """Good news: a hand runs over the strings."""
    x = np.zeros(int(2.8 * SR))
    for i, f in enumerate((146.8, 220.0, 293.7, 329.6, 440.0, 587.3)):
        put(x, pluck(f, 2.2, 0.93), i * 0.075, 0.55 + 0.08 * i)
    return room(x, 1.8, 0.30, 4000)


def toll(f, gain=1.0):
    """One stroke on a cast bell: below the note one hears hums an octave, and above it a minor third."""
    return gain * ring(5.0, (f * 0.5, 2.6, 0.34), (f * 0.503, 2.3, 0.15), (f, 1.5, 0.8), (f * 1.19, 1.1, 0.7), (f * 1.196, 1.0, 0.3), (f * 1.5, 0.7, 0.35), (f * 2.0, 0.9, 0.9), (f * 2.52, 0.45, 0.4),
        (f * 2.68, 0.4, 0.3), (f * 3.01, 0.35, 0.4), (f * 4.1, 0.2, 0.3), (f * 5.4, 0.1, 0.25), attack=0.0012)


def bells():
    """Joy: three of them swing, each at its own pace."""
    x = np.zeros(int(10.3 * SR))
    for f, first, pace, gain in ((174.6, 0.0, 1.30, 1.0), (220.0, 0.55, 1.09, 0.75), (261.6, 0.95, 0.93, 0.6)):
        for i in range(5):
            put(x, toll(f, gain * (0.85 + 0.15 * (i % 2))), first + i * pace)
    return room(x, 2.6, 0.40, 2600)


def tocsin():
    """Need: one of them, struck in haste."""
    x = np.zeros(int(7.7 * SR))
    for i in range(8):
        put(x, toll(233.1, 1.0 - 0.25 * (i % 2)), i * 0.36 + 0.02 * (i % 3))
    return room(x, 2.2, 0.40, 2400)


def drum():
    """Bad news: a frame drum, twice, and a deep string."""
    x = np.zeros(int(2.6 * SR))
    for at, gain in ((0.0, 1.0), (0.42, 0.75)):
        t = clock(1.1)
        put(x, glide(58 + 46 * np.exp(-t / 0.035)) * np.exp(-t / 0.26) + 0.35 * burst(1.1, 0.02, 80, 900, 0.002), at, gain)
    put(x, pluck(73.4, 2.1, 0.85), 0.42, 0.55)
    put(x, pluck(77.8, 2.1, 0.80), 0.50, 0.22)
    return room(x, 2.0, 0.35, 1200)


# --- ice and night -----------------------------------------------------------

def singing(seconds, high, low):
    """Cracks run through lake ice and arrive high tones first."""
    t = clock(seconds)
    f = low + (high - low) / (1 + t * 26) ** 2
    return glide(f) * np.exp(-t / (seconds * 0.24)) * np.minimum(t / 0.001, 1)


def ice():
    x = np.zeros(int(4.2 * SR))
    for at, high, low, gain in ((0.0, 5200, 170, 1.0), (0.55, 3600, 240, 0.45), (0.9, 6000, 140, 0.7), (1.9, 4200, 190, 0.55), (2.1, 2900, 120, 0.4)):
        put(x, singing(1.5, high, low), at, gain)
        put(x, burst(0.05, 0.004, 1500, 9000), at, gain * 0.5)
    return room(x, 3.2, 0.75, 2600)


def thaw():
    """The river breaks up: groaning, cracking, and then water again."""
    s = 13.0
    t = clock(s)
    x = shaped(white(s), bump(62, 0.6)) * np.interp(t, (0, 1.5, 4, 8, 13), (0, 1.0, 0.7, 0.35, 0)) * 1.6
    for i in range(120):
        at = 0.2 + 9.5 * rng.beta(1.2, 2.2)
        f = np.exp(rng.uniform(np.log(140), np.log(1300)))
        big = rng.random() ** 2.2
        put(x, burst(0.5, 0.004 + 0.02 * big, 300, 6500) + ring(0.5, (f, 0.02 + 0.05 * big, 1.0), (f * 1.83, 0.02, 0.5)), at, 0.12 + 1.1 * big)
    for at, high, low, gain in ((0.1, 4200, 110, 0.9), (1.3, 3000, 90, 0.8), (2.6, 5200, 130, 0.5), (4.4, 2600, 80, 0.5)):
        put(x, singing(2.0, high, low), at, gain)
    water = river()
    water = np.concatenate([water, water], axis=1)[:, :len(t)] * np.interp(t, (0, 3, 9, 11, 13), (0, 0.15, 0.8, 0.8, 0))
    out = room(x, 2.4, 0.4, 2200)
    out[:, :len(t)] += water / np.std(water) * 0.16
    return out


def owl():
    x = np.zeros(int(3.6 * SR))
    for at, d, f in ((0.0, 0.34, 368), (1.15, 0.16, 352), (1.38, 0.16, 356), (1.62, 0.75, 372)):
        n = int(d * SR)
        w = np.linspace(0, 1, n)
        put(x, (glide(f * (1 - 0.09 * w ** 2)) + 0.12 * glide(2 * f * (1 - 0.09 * w ** 2))) * bell_curve(n, 0.3) * (1 + 0.25 * np.sin(TAU * 13 * w * d) * (d > 0.5)), at)
    return room(x, 2.6, 0.9, 1500)


def wolves():
    x = np.zeros((2, int(8.0 * SR)))
    for at, d, f, pan, gain in ((0.0, 3.6, 392, -0.4, 1.0), (1.5, 3.4, 470, 0.5, 0.7), (3.1, 3.8, 338, 0.1, 0.8)):
        t = clock(d)
        way = np.interp(t / d, (0, 0.16, 0.30, 0.62, 0.80, 1.0), (0.66, 0.86, 1.0, 1.02, 0.94, 0.62))
        way = np.convolve(np.pad(way, 2000, mode="edge"), np.hanning(4001) / np.hanning(4001).sum(), "same")[2000:-2000]
        pitch = f * way * (1 + 0.007 * np.sin(TAU * 5.6 * t + at) * np.minimum(t, 1))
        voice = sum(glide(pitch * k) * g for k, g in ((1, 1.0), (2, 0.34), (3, 0.16), (4, 0.05)))
        put(x, voice * np.interp(t / d, (0, 0.14, 0.7, 1.0), (0, 0.8, 1.0, 0)) ** 1.4, at, gain, pan)
    return room(x, 3.4, 0.9, 1500)


def hum():
    """A stone that has a voice: one long tone that beats against itself."""
    s = 2.9
    t = clock(s)
    tone = sum(a * (np.sin(TAU * f * t) + 0.8 * np.sin(TAU * (f + d) * t + 1.0)) * np.exp(-t / fall) for f, d, fall, a in
        ((196, 0.9, 1.25, 1.0), (392, 1.3, 0.95, 0.46), (588, 1.1, 0.55, 0.20), (98, 0.4, 1.1, 0.55), (1084, 2.0, 0.30, 0.05)))
    breath = shaped(white(s), bump(196 * 4, 0.35)) * np.exp(-t / 0.5) * 0.5
    return room((tone + breath) * np.minimum(t / 0.07, 1) * np.minimum((s - t) / 0.2, 1), 2.8, 0.55, 1800)


def star():
    """It hisses down over the roofs, and then the ground answers."""
    x = np.zeros((2, int(4.2 * SR)))
    t = clock(1.55)
    for i, c in enumerate(np.geomspace(500, 7000, 14)):
        x[:, :len(t)] += shaped(white(1.55), bump(c, 0.20)) * np.exp(-0.5 * ((np.log2(c / 7000) + 0.2 + 3.0 * (t / 1.55) ** 1.5) / 0.55) ** 2) * (t / 1.55) ** 2.2 * np.minimum((1.55 - t) / 0.05, 1) * 4.5 * np.array([[np.cos(i)], [np.sin(i)]]) ** 2
    n = clock(1.7)
    thud = glide(44 + 70 * np.exp(-n / 0.05)) * np.exp(-n / 0.34) * 2.6 + burst(1.7, 0.16, 60, 700, 0.002) * 1.3 + burst(1.7, 0.5, 900, 5000, 0.02) * 0.12
    put(x, thud, 1.5)
    return room(x, 3.0, 0.5, 1100)


def swans():
    """A wedge of them goes by high up and talks all the way."""
    x = np.zeros((2, int(6.2 * SR)))
    for _ in range(17):
        at, voice, side = 0.3 + 4.6 * rng.random(), rng.choice((520, 590, 655, 740)) * rng.uniform(0.98, 1.02), rng.uniform(-0.7, 0.7)
        for k in range(rng.integers(1, 4)):
            d = rng.uniform(0.15, 0.30)
            w = np.linspace(0, 1, int(d * SR))
            f = voice * (1.0 + 0.10 * np.sin(np.pi * np.minimum(w * 1.5, 1.0)) - 0.05 * w)
            call = sum(g * glide(f * h) for h, g in ((1, 0.55), (2, 1.0), (3, 0.62), (4, 0.24), (5, 0.10))) * bell_curve(len(w), 0.22)
            put(x, call, at + k * (d + 0.06), rng.uniform(0.35, 0.8) * np.sin(np.pi * (at + 0.4) / 6.0) ** 0.7, side)
    t = clock(6.2)
    x += shaped(white(6.2), bump(1900, 0.4)) * (0.5 + 0.5 * np.sin(TAU * 3.1 * t)) ** 3 * np.sin(np.pi * t / 6.2) ** 2 * 0.10
    return room(x, 2.4, 0.9, 2600)


def falls():
    """Water that drops from a man's height and more: a deep hum under it, a hiss above."""
    s = 12
    out = []
    for side in range(2):
        x = shaped(white(s), bump(260, 0.9)) * 1.0
        x = x / np.std(x) + 0.55 * (lambda y: y / np.std(y))(shaped(white(s), bump(1500, 1.1))) * (1 + 0.22 * loops(range(15, 60, 6), s, 0.0))
        out.append(x)
    return np.array(out)


def stonesong():
    """Wind over a hollow stone: one deep note that is always there, and others above it that come and go."""
    s = 20
    t = clock(s)
    x = np.zeros((2, len(t)))
    for f, gain in ((73.4, 0.55), (110.1, 0.34), (146.8, 1.0), (220.2, 0.55), (293.6, 0.50), (440.4, 0.26), (587.2, 0.17), (880.8, 0.08), (1174.4, 0.04)):
        for side in (0, 1):
            comes = np.clip(0.55 + 0.5 * loops((1, 2, 3, 5), s) / 1.7, 0.05, None) if f > 150 else 0.85 + 0.15 * loops((1, 2, 3), s) / 1.5
            x[side] += gain * comes * np.sin(TAU * round(f * s) / s * t + 0.35 * loops((7, 11, 13), s) + side)
    for side in (0, 1):       # the breath that makes it sound
        breath = sum(shaped(white(s), bump(f, 0.06)) for f in (146.8, 293.6, 587.2)) + 0.5 * shaped(white(s), bump(900, 0.9))
        x[side] += breath / np.std(breath) * 0.16 * (1 + 0.4 * loops((1, 3, 4), s) / 1.5)
    return room(x, 3.0, 0.5, 1800, circle=True)


def roar():
    """Three throats at once, wet and low."""
    s = 2.3
    t = clock(s)
    x = np.zeros(len(t))
    for f, at, gain in ((58, 0.0, 1.0), (77, 0.12, 0.8), (49, 0.25, 0.9)):
        way = np.interp(t, (0, 0.25 + at, 0.9, 1.7, s), (0.80, 1.18, 1.05, 0.86, 0.62))
        flutter = 1 + 0.05 * loops(range(20, 90, 7), s, 0.0)
        voice = sum(glide(f * way * flutter * k) * np.exp(-0.5 * (np.log2(f * k / 170) / 1.0) ** 2) for k in range(1, 26))
        voice = np.tanh(1.7 * voice / np.std(voice))
        x += gain * voice * np.interp(t, (0, 0.10 + at, 0.45 + at, 1.3, s), (0, 0.7, 1.0, 0.55, 0)) * (0.75 + 0.25 * np.sin(TAU * 23 * t + f))
    breath = shaped(white(s), bump(380, 0.8))
    x += 0.55 * breath / np.std(breath) * np.interp(t, (0, 0.2, 0.7, 1.5, s), (0, 0.6, 0.8, 0.5, 0))
    return room(x, 2.0, 0.30, 900, wide=False)


# --- fighting: wood, leather and iron, no cries ------------------------------

def hit():
    return ring(0.3, (96, 0.05, 1.2), (205, 0.03, 0.6), (620, 0.012, 0.3), attack=0.002) + 0.5 * burst(0.3, 0.018, 250, 2600, 0.002)


def clash():
    x = ring(0.7, (310, 0.04, 0.8), (720, 0.03, 0.6), (1830, 0.11, 0.35), (2960, 0.15, 0.35), (4420, 0.10, 0.22), (6100, 0.05, 0.12)) + 0.5 * burst(0.7, 0.005, 900, 9000)
    return room(x, 0.6, 0.12, 3000, wide=False)


def blaze():
    """Liquid fire leaves the pipe: a breath that turns into a roar."""
    return room(burst(1.5, 0.40, 60, 900, 0.07) + 0.35 * burst(1.5, 0.16, 900, 5000, 0.02), 0.9, 0.25, 1800, wide=False)


def arrow():
    s = 0.55
    t = clock(s)
    string = ring(s, (128, 0.05, 0.9), (256, 0.03, 0.5), (390, 0.02, 0.3), attack=0.001)
    air = sum(shaped(white(s), bump(c, 0.22)) * np.exp(-0.5 * ((np.log2(c / 900) - 2.0 + 4.2 * t) / 0.45) ** 2) for c in np.geomspace(700, 5200, 10))
    return string + 0.9 * air * np.interp(t, (0, 0.03, 0.3, s), (0, 1, 0.5, 0))


# --- two pieces of music -----------------------------------------------------

D2, A2, D3, F3, G3, A3, C4, D4, E4, F4, FIS4, G4, A4, D5, E5 = 73.4, 110.0, 146.8, 174.6, 196.0, 220.0, 261.6, 293.7, 329.6, 349.2, 370.0, 392.0, 440.0, 587.3, 659.3


def voices(f, seconds, many=5, swell=0.35):
    """Some people hum the same tone, none of them quite in tune, each with a little shake of their own."""
    t = clock(seconds)
    x = np.zeros((2, len(t)))
    for v in range(many):
        drift = f * (1 + 0.0035 * rng.normal() + 0.0030 * np.sin(TAU * rng.uniform(4.4, 5.6) * t + 6 * rng.random()) * np.minimum(t / 1.5, 1) + 0.0020 * np.sin(TAU * rng.uniform(0.1, 0.3) * t + 6 * rng.random()))
        phase = TAU * np.cumsum(drift) / SR
        one = sum(np.sin(phase * k + 6 * rng.random()) / k ** 1.1 for k in range(1, 15) if f * k < 5000)
        side = (v + 0.5) / many * np.pi / 2
        x += one * np.array([[np.cos(side)], [np.sin(side)]])
    mouth = lambda q: bump(400, 0.55)(q) + 0.50 * bump(880, 0.35)(q) + 0.10 * bump(2600, 0.3)(q)
    return np.stack([shaped(s, mouth) for s in x]) * bell_curve(len(t), swell) / many


def beat(gain=1.0):
    """One stroke on a large frame drum."""
    t = clock(1.6)
    return (glide(52 + 40 * np.exp(-t / 0.04)) * np.exp(-t / 0.34) + 0.25 * burst(1.6, 0.03, 70, 700, 0.002)) * gain


def mixed(x, sound, at, gain=1.0):
    """Like put, for something that is already to be heard from both sides."""
    for side in (0, 1):
        put(x[side], sound[side], at, gain)


def ancient():
    """Somebody was here before us: deep voices, a few strings, a drum like a heart, and far away a horn."""
    x = np.zeros((2, int(25.5 * SR)))
    for f, at, s, gain in ((D2, 0.0, 17.0, 1.0), (A2, 0.6, 15.5, 0.7), (D3, 5.5, 12.0, 0.55), (F3, 10.5, 6.5, 0.40), (G3, 14.0, 4.6, 0.42), (D2, 14.5, 10.0, 1.1), (A2, 14.8, 9.6, 0.8), (A3, 15.0, 8.6, 0.55), (D3, 15.0, 9.6, 0.7), (D4, 16.6, 7.2, 0.45), (F4, 18.2, 5.4, 0.28)):
        mixed(x, voices(f, s, 6, 0.40), at, gain * 1.5)
    for at, notes, step in ((1.4, (D3, A3, D4, F4, E4), 0.52), (5.0, (C4, A3, G3, A3), 0.60), (8.2, (D3, A3, C4, D4, F4, E4), 0.46), (11.6, (C4, D4, A3, G3, F3), 0.50),
            (14.7, (D3, A3, D4, E4, F4, A4, F4, E4, D4, A3), 0.27), (17.5, (G3, D4, G4, A4, G4, F4, E4, D4), 0.29), (20.2, (D3, A3, D4, F4, A4, D5), 0.34)):
        for i, f in enumerate(notes):
            put(x, pluck(f, 3.0, 0.92), at + i * step + rng.uniform(-0.012, 0.012), 0.30 + 0.05 * (i == 0), 0.35 * np.sin(i * 1.9))
    for at, gain in ((7.4, 0.7), (7.8, 0.45), (9.3, 0.7), (9.7, 0.45), (11.2, 0.75), (11.6, 0.5), (13.0, 0.85), (13.4, 0.55), (14.6, 1.2), (16.0, 0.8), (17.4, 1.0), (18.8, 0.8), (20.2, 1.2)):
        put(x, beat(gain), at, 0.95)
    for at, f, s in ((9.6, A3, 1.0), (10.5, D4, 2.6), (15.9, D4, 0.9), (16.7, F4, 0.9), (17.5, G4, 1.2), (18.6, A4, 1.5), (20.2, D4, 3.2)):
        put(x, blow(f / 2, s, 0.045, 0.97), at, 1.0, 0.4)
    return room(x, 3.6, 0.75, 2400) * np.interp(np.arange(int(25.5 * SR) + int(3.6 * SR)) / SR, (0, 0.3, 24.0, 28.6), (0, 1, 1, 0))


def signs():
    """It shows what it knows: the same strings, but now they climb into the light."""
    x = np.zeros((2, int(15.0 * SR)))
    put(x, beat(1.1), 0.05, 0.9)
    for f, at, s, gain in ((D2, 0.0, 14.0, 0.9), (A2, 0.3, 13.0, 0.7), (D3, 1.5, 11.5, 0.6), (A3, 3.0, 10.5, 0.5), (D4, 4.6, 9.0, 0.45), (FIS4, 6.2, 7.5, 0.36), (A4, 7.6, 6.0, 0.20)):
        mixed(x, voices(f, s, 6, 0.42), at, gain * 1.4)
    for i, f in enumerate((D3, A3, D4, E4, FIS4, A4, D5, E5) * 2):
        put(x, pluck(f, 3.2, 0.94), 0.5 + i * 0.36 + (1.1 if i > 7 else 0.0), 0.34, 0.5 * np.sin(i * 1.3))
    for i, (at, f) in enumerate(((1.7, D5), (3.4, A4), (4.9, E5), (6.9, D5), (8.3, 740.0), (9.8, 880.0))):        # drops of light
        put(x, ring(4.0, (f * 2, 1.5, 0.30), (f * 2 * 2.76, 0.7, 0.10), (f * 2 * 5.4, 0.3, 0.05), (f * 2 + 1.3, 1.4, 0.25), attack=0.004), at, 0.55, 0.6 * (-1) ** i)
    return room(x, 3.6, 0.75, 4200) * np.interp(np.arange(int(15.0 * SR) + int(3.6 * SR)) / SR, (0, 0.05, 12.5, 18.0), (0, 1, 1, 0))


# --- writing them out --------------------------------------------------------

ALL = {f.__name__: f for f in (wind, river, fire, birds, crickets, hooves, chop, hammer, anvil, creak, crash, click, no, build, order, horn, gusli, drum, ice, thaw, owl, wolves, hit, clash, arrow, falls, roar, hum, star, swans, ancient, signs, stonesong, bells, tocsin, blaze)}


def save(name, x):
    x = np.atleast_2d(x)
    if name not in ("wind", "river", "fire", "birds", "crickets", "hooves", "falls", "stonesong"):      # single sounds end in silence
        fade = min(int(0.03 * SR), x.shape[1])
        x[:, -fade:] *= np.linspace(1, 0, fade)
    x = x / np.abs(x).max() * 0.89
    pcm = (x.T * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", str(len(x)), "-i", "-", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
        "-c:a", "libvorbis", "-q:a", "4", str(OUT / f"{name}.ogg")], input=pcm, check=True)


OUT.mkdir(parents=True, exist_ok=True)
for number, (name, make) in enumerate(ALL.items()):
    if len(sys.argv) < 2 or name in sys.argv[1:]:
        rng = np.random.default_rng(number + 7)      # each sound has its own luck, so remaking one leaves the others alone
        save(name, make())
