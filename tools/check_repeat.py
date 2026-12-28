#!/usr/bin/env python3
"""Does a recording repeat itself? Compares the loudness of 14 colours of sound,
100 times a second, with itself at every distance from 0.7 to 45 seconds.
1.0 means it comes round exactly, noise stays near 0. Usage:
python3 tools/check_repeat.py recording.wav [highest allowed, default 0.25]"""
import subprocess, sys
import numpy as np

RATE, HOP, SIZE = 32000, 320, 1024
loud = -99.0


def strongest(path):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, "<f4")
    global loud
    loud = 20 * np.log10(np.sqrt((x ** 2).mean()) + 1e-9)
    frames = np.lib.stride_tricks.sliding_window_view(x, SIZE)[::HOP]
    s = np.abs(np.fft.rfft(frames * np.hanning(SIZE), axis=1)) ** 2
    edges = np.geomspace(60, 12000, 15) / (RATE / SIZE)
    e = np.log(np.stack([s[:, int(a):max(int(b), int(a) + 1)].sum(1) for a, b in zip(edges, edges[1:])], 1) + 1e-9)
    # Slow changes of loudness are wanted, only the small events count.
    smooth = np.stack([np.convolve(e[:, k], np.ones(101) / 101, "same") for k in range(e.shape[1])], 1)
    e = e - smooth
    e /= e.std(0) + 1e-9
    n = len(e)
    f = np.fft.rfft(e, 2 * n, axis=0)
    r = np.fft.irfft(f * np.conj(f), axis=0)[:n].mean(1) / np.arange(n, 0, -1)
    lags = np.arange(70, min(4500, n - 1000))
    best = lags[np.argmax(r[lags])]
    return r[best], best / 100, n / 100


if __name__ == "__main__":
    limit = float(sys.argv[2]) if len(sys.argv) > 2 else 0.25
    value, at, long = strongest(sys.argv[1])
    ok = value < limit and long > 55 and loud > -40
    print("%s repeat | strongest likeness %.2f at %.1f s in %.0f s of sound at %.0f dB (allowed %.2f, louder than -40 dB)" % ("PASS" if ok else "FAIL", value, at, long, loud, limit))
    sys.exit(0 if ok else 1)
