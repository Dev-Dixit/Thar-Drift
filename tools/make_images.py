#!/usr/bin/env python3
"""Draws the icon, the boot splash and the web page picture. Same shapes and
colours as ui/loading_screen.gd, so the start looks like one screen.
Usage: python3 tools/make_images.py   (needs numpy, writes PNG by itself)"""
import math, os, struct, zlib
import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "ui", "images")
TOP, HORIZON, FAR, NEAR = "#5B6C9E", "#F6C7A6", "#D9A79A", "#7A4F66"
RED, CREAM, GOLD = "#D8433F", "#FCEBCB", "#F4A02C"


def rgb(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])


class Canvas:
    """Float image drawn at 3x and averaged down for smooth edges."""
    def __init__(self, w, h, alpha=False):
        self.w, self.h, self.k = w, h, 3
        W, H = w * 3, h * 3
        self.y, self.x = np.mgrid[0:H, 0:W].astype(np.float32) / 3 + 0.17
        self.c = np.zeros((H, W, 3), np.float32)
        self.a = np.zeros((H, W), np.float32) if alpha else np.ones((H, W), np.float32)

    def put(self, mask, color, strength=1.0):
        m = (mask * strength).astype(np.float32)
        self.c = self.c * (1 - m[..., None]) + np.asarray(color, np.float32) * m[..., None]
        self.a = np.maximum(self.a, m)

    def poly(self, pts, color):
        inside = np.ones(self.x.shape, bool)
        n = len(pts)
        area = sum(pts[i][0] * pts[(i + 1) % n][1] - pts[(i + 1) % n][0] * pts[i][1] for i in range(n))
        for i in range(n):
            (x0, y0), (x1, y1) = pts[i], pts[(i + 1) % n]
            side = (x1 - x0) * (self.y - y0) - (y1 - y0) * (self.x - x0)
            inside &= (side >= 0) if area > 0 else (side <= 0)
        self.put(inside, rgb(color))

    def save(self, path):
        k = self.k
        a = self.a.reshape(self.h, k, self.w, k).mean((1, 3))
        c = (self.c * self.a[..., None]).reshape(self.h, k, self.w, k, 3).mean((1, 3)) / np.maximum(a, 1e-4)[..., None]
        noise = np.random.default_rng(1).random((self.h, self.w, 1)) - 0.5
        out = np.concatenate([np.clip(c * 255 + noise * 0.9, 0, 255), a[..., None] * 255], 2)
        write_png(path, np.round(out).astype(np.uint8))


def write_png(path, px):
    h, w, n = px.shape
    if (px[..., 3] == 255).all():
        px, n = px[..., :3], 3
    raw = b"".join(b"\0" + px[y].tobytes() for y in range(h))
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6 if n == 4 else 2, 0, 0, 0)))
        f.write(chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def kite(cv, x, y, k, turn, tail=True):
    def p(a, b):
        c, s = math.cos(turn), math.sin(turn)
        return (x + (a * c - b * s) * k, y + (a * s + b * c) * k)
    top, right, low, left, mid = p(0, -1.07), p(1, 0), p(0, 1), p(-1, 0), p(0, 0)
    cv.poly([p(0, .82), p(.28, 1.28), p(-.28, 1.28)], GOLD)
    cv.poly([top, right, low, left], RED)
    cv.poly([top, right, mid], CREAM)
    cv.poly([mid, low, left], CREAM)


def dawn(cv, kite_y=0.66, string=True):
    w, h = cv.w, cv.h
    t = np.clip(cv.y / h / 0.72, 0, 1)[..., None]
    cv.c[:] = rgb(TOP) * (1 - t) + rgb(HORIZON) * t
    for tone, y, swell, turn in ((FAR, .76, .035, .4), (NEAR, .90, .06, 2.2)):
        cv.put(cv.y >= (y - swell * np.sin(cv.x / w * 3.1 + turn)) * h, rgb(tone))
    kx, ky = w * .5, h * kite_y
    if string:
        hx, hy = w * .44, h * .90
        for i in range(400):
            s = i / 399
            px = hx + (kx - hx) * s + h * .025 * math.sin(s * math.pi)
            py = hy + (ky - hy) * s + h * .036 * math.sin(s * math.pi)
            r = h * .0014 + .35
            x0, x1 = int((px - r - 1) * 3), int((px + r + 2) * 3)
            y0, y1 = int((py - r - 1) * 3), int((py + r + 2) * 3)
            m = (cv.x[y0:y1, x0:x1] - px) ** 2 + (cv.y[y0:y1, x0:x1] - py) ** 2 < r * r
            cv.c[y0:y1, x0:x1][m] = rgb("#F3DCCB")
    kite(cv, kx, ky, h * .055, .12)


def icon_art(cv, scale=1.0, back=True):
    n = cv.w
    if back:
        t = np.clip(cv.y / n / 0.78, 0, 1)[..., None]
        cv.c[:] = rgb(TOP) * (1 - t) + rgb(HORIZON) * t
        cv.put((cv.x - n * .70) ** 2 + (cv.y - n * .62) ** 2 < (n * .13) ** 2, rgb("#FFE9C9"))
        cv.put(cv.y >= (.74 - .05 * np.sin(cv.x / n * 4 + .4)) * n, rgb(FAR))
        cv.put(cv.y >= (.80 + .10 * np.sin(cv.x / n * 3.4 + 2.9)) * n, rgb(NEAR))
    if scale:
        c = n * .5
        for i in range(60):
            s = i / 59
            px = c - n * scale * (.02 + .30 * s) + n * scale * .05 * math.sin(s * 9)
            py = c + n * scale * (.20 + .17 * s)
            cv.put((cv.x - px) ** 2 + (cv.y - py) ** 2 < (n * scale * (.018 - .008 * s)) ** 2, rgb(RED if (i // 12) % 2 else GOLD))
        kite(cv, c, c - n * scale * .06, n * scale * .27, .25)


def main():
    os.makedirs(OUT, exist_ok=True)
    cv = Canvas(1600, 720); dawn(cv); cv.save(os.path.join(OUT, "splash.png"))
    cv = Canvas(512, 512); icon_art(cv); cv.save(os.path.join(OUT, "icon.png"))
    cv = Canvas(192, 192); icon_art(cv); cv.save(os.path.join(OUT, "icon_192.png"))
    cv = Canvas(432, 432); icon_art(cv, 0); cv.save(os.path.join(OUT, "icon_back.png"))
    cv = Canvas(432, 432, True); icon_art(cv, .72, False); cv.save(os.path.join(OUT, "icon_front.png"))
    cv = Canvas(180, 180); icon_art(cv); cv.save(os.path.join(OUT, "icon_180.png"))


main()
