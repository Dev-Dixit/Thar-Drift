"""Real sand for the sliding layers, for make_audio.py.

Five CC0 recordings (docs/AUDIO_SOURCES.md) are cut into random pieces that
overlap softly. No piece keeps its place, so there is no loop to notice. Each
layer keeps the colour it had, and the single grains stay below for body."""
import os, subprocess
import numpy as np

RATE = 44100
HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio", "sources")
rng = np.random.default_rng(131)
# Which recordings a layer is made of, how long its pieces are in seconds, and
# how much of the recording and of the grains is heard.
LAYERS = {
    "sand_mid": (("scrape_565796", "pour_627070"), (0.45, 1.1), 0.85, 0.45, 0.35),
    "sand_fine": (("friction_576088", "shovel_467301", "pour_627070"), (0.6, 1.6), 0.85, 0.40, 0.35),
    "sand_slow": (("movement_683792",), (0.5, 1.4), 0.90, 0.40, 1.0),
    "sand_carve": (("scrape_565796",), (0.30, 0.8), 0.85, 0.45, 0.6),
}


def one(x):
    return x / max(np.sqrt((x ** 2).mean()), 1e-9)


def load(name):
    """The parts of a recording in which sand moves, without the silence."""
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", os.path.join(HERE, name + ".ogg"), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    x = np.frombuffer(raw, "<f4").astype(float)
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    x = np.fft.irfft(np.fft.rfft(x) / (1 + (130 / np.maximum(f, 1e-3)) ** 6), len(x))
    step = RATE // 20
    loud = np.sqrt((x[: len(x) // step * step].reshape(-1, step) ** 2).mean(1)) + 1e-9
    loud = np.convolve(np.pad(loud, 2, "edge"), np.ones(5) / 5, "valid")
    on = np.concatenate(([False], loud > np.percentile(loud, 92) * 0.16, [False]))
    turns = np.flatnonzero(on[1:] != on[:-1]).reshape(-1, 2)
    return [x[(a + 1) * step:(b - 1) * step] for a, b in turns if (b - a - 2) * step > 0.35 * RATE]


def stream(sources, n, length):
    """n samples of random pieces with equal power, closed to a circle."""
    out = np.zeros(n)
    at = int(rng.integers(0, n))
    stop = at + n
    while at < stop:
        parts = sources[rng.integers(0, len(sources))]
        sizes = np.array([len(p) for p in parts], float)
        piece = parts[rng.choice(len(parts), p=sizes / sizes.sum())]
        m = min(int(rng.uniform(*length) * RATE), len(piece))
        start = rng.integers(0, len(piece) - m + 1)
        cut = piece[start:start + m]
        # Quiet pieces come up, but not all the way: sand does breathe.
        cut = one(cut) * rng.uniform(0.75, 1.2)
        out[(at + np.arange(m)) % n] += cut * np.sin(np.pi * (np.arange(m) + 0.5) / m)
        at += m // 2
    return one(out)


def colour(x):
    """Power in bands a quarter of an octave wide."""
    f = np.fft.rfftfreq(x.shape[-1], 1 / RATE)
    p = (np.abs(np.fft.rfft(x)) ** 2).reshape(-1, len(f)).mean(0)
    edges = np.geomspace(60, 20000, 35)
    middle = np.sqrt(edges[1:] * edges[:-1])
    power = np.array([p[(f >= a) & (f < b)].mean() for a, b in zip(edges, edges[1:])])
    return f, middle, 10 * np.log10(power + 1e-12)


def rhythm(grains):
    """How loud the grains are at every moment, 25 steps a second at most."""
    n = grains.shape[1]
    f = np.fft.rfftfreq(n, 1 / RATE)
    power = np.fft.irfft(np.fft.rfft((grains ** 2).mean(0)) * np.exp(-((f / 25) ** 2)), n)
    y = np.sqrt(np.maximum(power, power.mean() * 0.004))
    return y / y.mean()


def mix(name, grains):
    """The layer: recorded sand in the colour of the grains, grains below it."""
    if name not in LAYERS:
        return grains
    files, length, real, body, follow = LAYERS[name]
    n = grains.shape[1]
    sources = [load(file) for file in files]
    both, left, right = (stream(sources, n, length) for _ in range(3))
    x = np.array([one(0.75 * both + 0.66 * left), one(0.75 * both + 0.66 * right)])
    f, middle, have = colour(x)
    want = colour(one(grains))[2]
    gain = np.clip(0.85 * (want - have), -26, 14)
    x = np.fft.irfft(np.fft.rfft(x) * 10 ** (np.interp(np.log(np.maximum(f, 1)), np.log(middle), gain) / 20), n)
    x = x * rhythm(grains) ** follow
    return one(real * one(x) + body * one(grains))
