#!/usr/bin/env python3
"""Spectrograms and numbers for sounds, to judge them by eye.
Usage: python3 tools/look_at_sound.py out.png file [file ...]   (needs numpy, Pillow, ffmpeg)"""
import subprocess, sys
import numpy as np
from PIL import Image, ImageDraw

RATE = 32000


def read(path):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, "<f4")


def picture(x, wide=520, high=150):
    size, hop = 1024, max(len(x) // wide, 1)
    x = np.pad(x, (size // 2, size))
    s = np.stack([np.abs(np.fft.rfft(x[i * hop:i * hop + size] * np.hanning(size))) for i in range(wide) if i * hop + size <= len(x)], 1)
    rows = np.geomspace(50, RATE / 2 * 0.98, high) / (RATE / size)
    s = 20 * np.log10(s[np.clip(rows.astype(int), 1, size // 2)][::-1] + 1e-6)
    v = np.clip((s - s.max() + 70) / 70, 0, 1)
    return Image.fromarray((np.stack([v ** 0.8, v ** 1.7, 0.35 * v + 0.25 * np.sin(v * 3.1)], 2) * 255).astype("uint8"))


if __name__ == "__main__":
    names = sys.argv[2:]
    sheet = Image.new("RGB", (3 * 530, ((len(names) + 2) // 3) * 170))
    for i, name in enumerate(names):
        x = read(name)
        at = (530 * (i % 3), 170 * (i // 3))
        sheet.paste(picture(x), (at[0], at[1] + 16))
        s = np.abs(np.fft.rfft(x)) ** 2
        f = np.fft.rfftfreq(len(x), 1 / RATE)
        flat = np.exp(np.log(s[(f > 200) & (f < 9000)] + 1e-12).mean()) / s[(f > 200) & (f < 9000)].mean()
        db = lambda v: 20 * np.log10(v + 1e-9)
        ImageDraw.Draw(sheet).text((at[0] + 4, at[1] + 2), "%s  %.2f s  peak %.0f  rms %.0f dB  middle %d Hz  crest %.1f  flat %.2f" % (
            name.split("/")[-1], len(x) / RATE, db(np.abs(x).max()), db(np.sqrt((x ** 2).mean())), (s * f).sum() / s.sum(), np.abs(x).max() / np.sqrt((x ** 2).mean()), flat), fill=(255, 255, 255))
    sheet.save(sys.argv[1])
