#!/usr/bin/env python3
"""Makes every sound of the game from scratch with numpy, nothing is sampled.
Reverb is baked in. Usage: python3 tools/make_audio.py   (needs numpy, ffmpeg)
Loops become .ogg with a seamless crossfade, short sounds become .wav."""
import os, subprocess, tempfile, wave
import numpy as np

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio", "files")
rng = np.random.default_rng(7)
# D major pentatonic: D E F# A B, warm and without tension.
SCALE = [0, 2, 4, 7, 9]


def note(step, base=146.83):
    """Frequency of a step on the scale, step 0 is D3."""
    return base * 2 ** (step // 5 + SCALE[step % 5] / 12)


def t(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def noise(seconds):
    return rng.standard_normal(int(seconds * RATE))


def band(x, low, high, soft=0.35):
    """Smooth band filter in the frequency domain. Works on loops too."""
    f = np.fft.rfftfreq(x.shape[-1], 1 / RATE)
    f[0] = 1e-3
    up = 1 / (1 + (low / f) ** (2 / soft)) if low > 0 else 1.0
    down = 1 / (1 + (f / high) ** (2 / soft))
    return np.fft.irfft(np.fft.rfft(x) * up * down, x.shape[-1])


def env(n, attack, release):
    """Quick smooth rise, then an exponential fall."""
    a = max(int(attack * RATE), 1)
    e = np.exp(-np.arange(n) / RATE / release)
    e[:a] *= 0.5 - 0.5 * np.cos(np.pi * np.arange(a) / a)
    return e


def end(x, seconds=0.08):
    n = min(int(seconds * RATE), x.shape[-1])
    x = x.copy()
    x[..., -n:] *= 0.5 + 0.5 * np.cos(np.pi * np.arange(n) / n)
    return x


def room(seconds, dark):
    """An impulse response: noise that fades and gets darker, left and right."""
    n = int(seconds * RATE * 1.3)
    out = []
    for _ in range(2):
        x = rng.standard_normal(n) * np.exp(-np.arange(n) / RATE * 6.9 / seconds)
        dull = band(x, 120, dark * 0.45)
        mix = np.linspace(0, 1, n) ** 0.5
        x = band(x, 160, dark) * (1 - mix) + dull * mix
        x[: int(0.012 * RATE)] *= np.linspace(0, 1, int(0.012 * RATE))
        out.append(x / np.sqrt((x ** 2).sum()))
    return np.array(out)


HALL = room(2.4, 3800)
SMALL = room(0.7, 5000)


def wet(x, amount, space, tail):
    """Mono or stereo in, stereo out with reverb and a tail."""
    x = np.atleast_2d(x)
    if x.shape[0] == 1:
        x = np.repeat(x, 2, 0)
    n = x.shape[1] + int(tail * RATE)
    size = 1 << int(np.ceil(np.log2(n + space.shape[1])))
    w = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(space, size), size)[:, :n]
    return end(np.pad(x, ((0, 0), (0, n - x.shape[1]))) + w * amount, min(0.4, tail))


def level(x, peak_db):
    x = x - x.mean(-1, keepdims=True)
    return x / np.abs(x).max() * 10 ** (peak_db / 20)


def loudness(x, rms_db):
    """For steady loops: equal average power instead of equal peak."""
    x = x / np.sqrt((x ** 2).mean()) * 10 ** (rms_db / 20)
    return np.tanh(x * 0.9) / 0.9


def loop(x, fade):
    """Crossfades the end into the start with equal power."""
    n = int(fade * RATE)
    k = np.linspace(0, np.pi / 2, n)
    y = x[..., :-n].copy()
    y[..., :n] = x[..., :n] * np.sin(k) + x[..., -n:] * np.cos(k)
    return y


def write(name, x, ogg=False, quality=4, mono=False, rate=RATE):
    x = np.atleast_2d(x)
    if mono:
        x = x.mean(0, keepdims=True)
    pcm = (np.clip(x.T, -1, 1) * 32767 + rng.random(x.T.shape) - 0.5).astype("<i2")
    path = os.path.join(OUT, name + (".ogg" if ogg else ".wav"))
    raw = tempfile.mktemp(suffix=".wav")
    with wave.open(raw, "wb") as w:
        w.setnchannels(x.shape[0]); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(pcm.tobytes())
    kind = ["-c:a", "libvorbis", "-q:a", str(quality)] if ogg else ["-c:a", "pcm_s16le", "-ar", str(rate)]
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", raw, "-map_metadata", "-1",
                    "-fflags", "+bitexact", "-flags:a", "+bitexact"] + kind + [path], check=True)
    os.remove(raw)


# ------------------------------------------------------------ instruments

def pluck(freq, seconds, bright=0.5):
    """A plucked string: partials that fade at different speeds, slightly
    stretched, with a soft finger noise. Sounds like a small santoor or lute."""
    x = t(seconds)
    y = np.zeros(len(x))
    where = 0.19
    for k in range(1, 26):
        f = freq * k * np.sqrt(1 + 0.00009 * k * k)
        if f > 9000:
            break
        size = abs(np.sin(np.pi * k * where)) / k ** (1.9 - 0.7 * bright)
        life = 2.1 / (1 + 0.42 * (k - 1)) * (220 / freq) ** 0.35
        for detune in (-0.35, 0.4):
            y += size * np.exp(-x / life) * np.sin(2 * np.pi * (f + detune * 0.5) * x + rng.random() * 0.6)
    y *= 1 - np.exp(-x / 0.0016)
    finger = band(noise(seconds), 700, 2600) * np.exp(-x / 0.012) * 0.10
    body = band(y, 90, 5200)
    return end(body / np.abs(body).max() + finger, 0.5)


def flute(freq, seconds, rise=0.16):
    """A breathy bamboo flute: few partials, a slow growing vibrato, air."""
    x = t(seconds)
    grow = np.clip((x - 0.45) / 0.9, 0, 1)
    glide = -0.018 * np.exp(-x / 0.07)
    wobble = np.cumsum(freq * (1 + glide + 0.0050 * grow * np.sin(2 * np.pi * 4.7 * x + 0.5))) / RATE
    shape = np.clip(x / rise, 0, 1) ** 1.4 * np.clip((seconds - x) / 0.75, 0, 1) ** 1.3
    shape *= 1 + 0.07 * grow * np.sin(2 * np.pi * 4.7 * x)
    y = np.zeros(len(x))
    for k, size in ((1, 1.0), (2, 0.24), (3, 0.13), (4, 0.03)):
        y += size * shape ** (1 + 0.3 * k) * np.sin(2 * np.pi * k * wobble)
    air = band(noise(seconds), freq * 0.9, freq * 2.4, 0.2)
    hiss = band(noise(seconds), 1800, 5200)
    return y + (air / air.std() * 0.055 + hiss / hiss.std() * 0.012) * shape * (1 + 1.6 * np.exp(-x / 0.10))


def drone(freqs, seconds, dark):
    """Slow overlapping string swells on open notes. Periodic, so it loops."""
    n = int(seconds * RATE)
    x = np.arange(n) / RATE
    out = np.zeros((2, n))
    for f, size in freqs:
        f = round(f * seconds) / seconds
        for k in range(1, 15):
            if f * k > dark * 2.2:
                break
            beat = rng.integers(1, 4) / seconds
            for side in range(2):
                swell = 0.62 + 0.38 * np.sin(2 * np.pi * (beat * x + rng.random()))
                out[side] += size / k ** 1.15 / (1 + (f * k / dark) ** 2) * swell * np.sin(2 * np.pi * (f * k * x + rng.random()))
    # Circular reverb keeps the loop seamless.
    space = HALL[:, :n]
    out += 0.9 * np.fft.irfft(np.fft.rfft(out) * np.fft.rfft(space, n), n)
    return out


def drum(freq, seconds, slide, skin):
    """A soft hand drum."""
    x = t(seconds)
    phase = np.cumsum(freq * (1 + slide * np.exp(-x / 0.035))) / RATE
    y = np.sin(2 * np.pi * phase) * np.exp(-x / (seconds * 0.24)) + 0.3 * np.sin(2 * np.pi * phase * 1.51) * np.exp(-x / (seconds * 0.10))
    y += skin * band(noise(seconds), 300, 1900) * np.exp(-x / 0.010) * 0.5
    y[:60] *= np.linspace(0, 1, 60)
    return end(y)


def bell(freq, seconds, partials, hit=0.03):
    x = t(seconds)
    y = np.zeros(len(x))
    for ratio, size, life in partials:
        y += size * np.exp(-x / (life * seconds)) * (np.sin(2 * np.pi * freq * ratio * x) + 0.6 * np.sin(2 * np.pi * freq * ratio * 1.0016 * x))
    y += hit * band(noise(seconds), 2500, 7000) * np.exp(-x / 0.006)
    y[:40] *= np.linspace(0, 1, 40)
    return end(y)


GLASS = ((1, 1.0, 0.26), (2.76, 0.32, 0.13), (5.40, 0.10, 0.06), (0.5, 0.12, 0.2))
BRASS = ((1, 0.8, 0.26), (1.19, 0.35, 0.2), (2.0, 0.7, 0.16), (2.74, 0.4, 0.1), (3.76, 0.22, 0.06), (0.5, 0.5, 0.3))


def sweep(seconds, low, high, peak, width=0.35):
    """Moving air: band noise whose colour rises and falls."""
    x = t(seconds)
    n = noise(seconds)
    dull, clear = band(n, low * 0.6, low * 1.6), band(n, high * 0.55, high * 1.4)
    k = np.exp(-((x / seconds - peak) / width) ** 2)
    y = dull / dull.std() * (1 - k * 0.7) + clear / clear.std() * k * 0.8
    shape = np.exp(-((x / seconds - peak) / (width * 0.8)) ** 2)
    return end(y * shape * np.clip(x / 0.01, 0, 1), 0.05)


def steady(seconds, *bands, fade=1.5):
    """Stereo noise made of several bands, looped."""
    out = np.zeros((2, int((seconds + fade) * RATE)))
    for low, high, size in bands:
        for side in range(2):
            x = band(noise(seconds + fade), low, high)
            out[side] += x / x.std() * size
    return loop(out, fade)


def slow(n, speed, depth):
    """A slow random swell that fits a loop of n samples."""
    x = np.arange(n) / n
    y = sum(np.sin(2 * np.pi * (k * x + rng.random())) / k ** 0.5 for k in range(1, speed + 1))
    return 1 + depth * y / np.abs(y).max()


# ------------------------------------------------------------------ files

def music():
    for i in range(13):
        write("pluck_%d" % i, level(wet(pluck(note(i), 3.0, 0.50), 0.34, HALL, 1.4), -3), ogg=True, quality=3)
    for i in range(5):
        write("low_%d" % i, level(wet(pluck(note(i - 5), 3.6, 0.32), 0.26, HALL, 1.2), -3), ogg=True, quality=2, mono=True)
    for i in range(8):
        write("flute_%d" % i, level(wet(flute(note(i + 5), 2.7), 0.5, HALL, 1.8), -4), ogg=True, quality=3)
    # Two short phrases with slides, played as one breath.
    for n, steps in enumerate(([9, 10, 9, 7], [7, 8, 10, 12])):
        parts = np.zeros(int(4.6 * RATE))
        for k, s in enumerate(steps):
            length = 1.9 if k == len(steps) - 1 else 0.95
            piece = flute(note(s), length, 0.10 if k else 0.16)
            at = int(k * 0.62 * RATE)
            parts[at: at + len(piece)] += piece
        write("phrase_%d" % n, level(wet(parts, 0.5, HALL, 1.8), -4), ogg=True, quality=3)
    d = 73.42
    write("drone_day", loudness(drone(((d, 0.8), (d * 1.5, 0.5), (d * 2, 0.7), (d * 3, 0.22)), 16.0, 620), -20), ogg=True, quality=3)
    write("drone_night", loudness(drone(((d * 0.75, 0.6), (d, 0.8), (d * 1.5, 0.35), (d * 2.25, 0.18)), 19.0, 380), -20), ogg=True, quality=3)
    for i in range(3):
        write("drum_low_%d" % i, level(wet(drum(82 + 2 * i, 0.9, 0.5, 0.4), 0.18, SMALL, 0.4), -4), mono=True, rate=32000)
        write("drum_high_%d" % i, level(wet(drum(236 + 9 * i, 0.35, 0.12, 0.9), 0.22, SMALL, 0.4), -6), mono=True, rate=32000)


def loops():
    wind = steady(11.0, (90, 420, 1.0), (380, 900, 0.32))
    write("wind", loudness(wind * slow(wind.shape[1], 5, 0.35), -21), ogg=True, quality=2)
    howl = steady(9.0, (240, 700, 0.8), (900, 2600, 0.42), (60, 200, 0.6))
    write("storm", loudness(howl * slow(howl.shape[1], 9, 0.45), -19), ogg=True, quality=2)
    hiss = steady(6.0, (1500, 5200, 0.8), (400, 1300, 0.55))
    write("sand", loudness(hiss * slow(hiss.shape[1], 14, 0.16), -23), ogg=True, quality=3)
    n = int(5.0 * RATE)
    x = np.arange(n) / RATE
    hum = np.zeros((2, n))
    for f, size in ((147, 1.0), (294, 0.55), (441, 0.35), (588, 0.16), (882, 0.08)):
        for side in range(2):
            hum[side] += size * np.sin(2 * np.pi * (round(f * 5) / 5 * x + rng.random())) * slow(n, 7, 0.3)
    hum += steady(5.0, (900, 2600, 0.22), fade=1.0)[:, :n]
    write("rope", loudness(hum, -23), ogg=True, quality=3)
    grit = steady(6.0, (70, 260, 1.0), (500, 1500, 0.35))
    grit += steady(6.0, (900, 2400, 0.7)) * np.abs(band(noise(6.0), 6, 30)) * 3.0
    write("stone", loudness(grit, -22), ogg=True, quality=3)
    wash = steady(6.0, (500, 1800, 0.9), (2200, 6000, 0.4))
    write("water", loudness(wash * slow(wash.shape[1], 24, 0.4), -22), ogg=True, quality=3)
    fall = steady(8.0, (1200, 6500, 0.5), (250, 900, 0.35))
    for _ in range(420):
        at, size = rng.integers(0, fall.shape[1] - 700), rng.random() ** 3
        drop = np.sin(2 * np.pi * rng.uniform(900, 3200) * np.arange(600) / RATE) * np.exp(-np.arange(600) / 110)
        fall[rng.integers(0, 2), at:at + 600] += drop * size * 2.0
    write("rain", loudness(fall, -23), ogg=True, quality=2)
    # A camel's soft gallop: four feet on sand, twice a second.
    hoof = np.zeros((2, int(2.0 * RATE)))
    for k in range(4):
        for offset, size in ((0.0, 1.0), (0.09, 0.7), (0.25, 0.9), (0.33, 0.6)):
            thud = drum(70 + rng.uniform(-6, 6), 0.22, 0.6, 1.6) * size
            at = int((k * 0.5 + offset + rng.uniform(-0.008, 0.008)) * RATE) % hoof.shape[1]
            side = 0.5 + 0.2 * np.sin(offset * 20)
            for i, g in ((0, side), (1, 1 - side)):
                hoof[i] += np.roll(np.pad(thud * g, (0, hoof.shape[1] - len(thud))), at)
    write("gallop", loudness(hoof, -21), ogg=True, quality=2)


def effects():
    save = lambda name, x, peak, amount=0.16, space=SMALL, tail=0.45, rate=32000, mono=True: write(
        name, level(wet(x, amount, space, tail), peak), mono=mono, rate=rate)
    for i in range(3):
        x = t(0.34)
        hop = np.sin(2 * np.pi * np.cumsum(190 + 260 * (x / 0.34) + 14 * i) / RATE) * env(len(x), 0.012, 0.075)
        save("jump_%d" % i, hop * 0.5 + sweep(0.34, 500, 1700 + 200 * i, 0.25) * 0.22, -7)
        save("flip_%d" % i, sweep(0.46, 420 + 60 * i, 2100 + 260 * i, 0.45, 0.28), -9)
        soft = t(0.40)
        thump = np.sin(2 * np.pi * np.cumsum(64 + 60 * np.exp(-soft / 0.03) + 5 * i) / RATE) * env(len(soft), 0.004, 0.07)
        sand = band(noise(0.40), 700, 3600) * env(len(soft), 0.006, 0.075)
        save("land_%d" % i, thump + sand * 0.42, -5)
        save("clean_%d" % i, thump * 0.8 + sand * 0.35 + 0.16 * pluck(note(5 + i), 0.40, 0.3), -5)
        save("perfect_%d" % i, bell(note(15 + [0, 2, 3][i]), 1.7, GLASS), -8, 0.30, HALL, 0.9, 44100, False)
        # Clay breaking: a hollow knock and small shards.
        shards = np.zeros(int(0.7 * RATE))
        for k in range(15):
            at = int((0.004 + 0.32 * rng.random() ** 1.8) * RATE)
            f, m = rng.uniform(900, 3300), int(0.09 * RATE)
            shards[at:at + m] += np.sin(2 * np.pi * f * np.arange(m) / RATE) * np.exp(-np.arange(m) / rng.uniform(250, 900)) * rng.uniform(0.15, 0.6)
        knock = np.pad(drum(250 + 30 * i, 0.22, 0.3, 2.0), (0, len(shards) - int(0.22 * RATE)))
        save("pot_%d" % i, knock + band(shards, 500, 4200) * 0.8, -6)
        save("rock_%d" % i, np.pad(drum(92 + 8 * i, 0.5, 0.8, 2.2), (0, len(shards) - int(0.5 * RATE))) + band(shards, 200, 1300) * 0.9, -5)
        # A tumble in soft sand, never harsh.
        x = t(0.95)
        fall = sum(np.roll(np.pad(drum(58 + 7 * k, 0.4, 0.5, 0.5) * g, (0, len(x) - int(0.4 * RATE))), int(at * RATE))
                   for k, (at, g) in enumerate(((0.0, 1.0), (0.21 + 0.02 * i, 0.55), (0.40, 0.3))))
        save("crash_%d" % i, fall + band(noise(0.95), 260, 1700) * env(len(x), 0.012, 0.24) * 0.55, -5, 0.2)
        cloth = band(noise(0.42), 250, 1500) * env(int(0.42 * RATE), 0.004, 0.045)
        x = t(0.42)
        spring = np.sin(2 * np.pi * np.cumsum(150 + 190 * (1 - np.exp(-x / 0.09)) + 10 * i) / RATE) * env(len(x), 0.004, 0.11)
        save("awning_%d" % i, spring + cloth * 0.6, -6)
        save("rope_on_%d" % i, pluck(note(3 + i), 0.9, 0.7) * 0.8, -8, 0.25)
        save("splash_%d" % i, band(noise(0.6), 450, 3000 + 300 * i) * env(int(0.6 * RATE), 0.02, 0.13), -8)
        x = t(0.07)
        save("tap_%d" % i, np.sin(2 * np.pi * (520 + 40 * i) * x) * env(len(x), 0.002, 0.014), -12, 0.12, SMALL, 0.2)
    for i in range(10):
        # Marigolds: each one in a row is a step higher on the scale.
        tone = bell(note(10 + i), 0.75, ((1, 1.0, 0.20), (2.0, 0.30, 0.12), (3.01, 0.12, 0.07)), 0.02)
        save("flower_%d" % i, tone, -9, 0.22, HALL, 0.5)
    temple = np.zeros(int(2.0 * RATE))
    for k in range(4):
        strike = bell(494 if k % 2 == 0 else 466, 1.1, BRASS, 0.06)
        at = int(k * 0.19 * RATE)
        temple[at:at + len(strike)] += strike * (0.9 - 0.12 * k)
    save("guard_bell", temple, -8, 0.25, HALL, 0.8, 44100, False)
    save("glide_on", sweep(0.9, 260, 1000, 0.32, 0.30), -8, 0.3, HALL, 0.6)
    save("glide_off", sweep(0.5, 260, 700, 0.3, 0.30), -13, 0.2)
    save("ravine", sweep(1.1, 160, 620, 0.42, 0.28), -10, 0.4, HALL, 0.8)
    chord = lambda steps, gap, seconds: sum(
        np.pad(bell(note(s), seconds, GLASS), (int(k * gap * RATE), int((len(steps) - k) * gap * RATE))) for k, s in enumerate(steps))
    save("ready", chord([10, 12, 15], 0.09, 1.2), -11, 0.35, HALL, 0.9, 44100, False)
    save("goal", chord([10, 12, 13, 15], 0.12, 1.5), -9, 0.35, HALL, 1.0, 44100, False)
    save("bank", chord([12, 15], 0.07, 0.8), -13, 0.3, HALL, 0.6)
    save("safe", chord([13, 12, 10], 0.13, 1.2), -11, 0.35, HALL, 0.8)
    x = t(1.6)
    boom = band(noise(1.6), 35, 150) * env(len(x), 0.12, 0.5) * slow(len(x), 9, 0.5)
    save("thunder", boom, -9, 0.4, HALL, 1.6)


VOWELS = {"a": (760, 1250, 2600), "i": (320, 2250, 2900), "o": (480, 880, 2500), "e": (520, 1850, 2600)}


def voice(pitch, parts, seconds, breath):
    """One person shouting: a buzzing source shaped by moving vowel colours.
    parts are (start, end, vowel from, vowel to), consonants are short noise."""
    n = int(seconds * RATE)
    x = np.arange(n) / RATE
    out = np.zeros(n)
    for start, stop, v0, v1 in parts:
        a, b = int(start * RATE), min(int(stop * RATE), n)
        m = b - a
        k = np.arange(m) / m
        f0 = pitch * (1 + 0.10 * np.sin(np.pi * k) - 0.05 * k + 0.012 * np.sin(2 * np.pi * 5.5 * x[:m]))
        phase = 2 * np.pi * np.cumsum(f0) / RATE
        piece = np.zeros(m)
        for h in range(1, 34):
            f = pitch * h
            if f > 5200:
                break
            gain = 0
            for q, wide in enumerate((110, 150, 240)):
                c = VOWELS[v0][q] + (VOWELS[v1][q] - VOWELS[v0][q]) * np.clip(k * 1.6 - 0.3, 0, 1)
                gain = gain + (1.0, 0.7, 0.3)[q] / (1 + ((f - c) / wide) ** 2)
            piece += gain * np.sin(h * phase + h * h * 0.7)
        shape = np.clip(k * m / RATE / 0.03, 0, 1) * np.clip((1 - k) * m / RATE / 0.06, 0, 1)
        out[a:b] += piece * shape
        puff = int(0.05 * RATE)
        s0 = max(a - puff, 0)
        burst = band(rng.standard_normal(puff), 1400, 6000) * np.exp(-np.arange(puff) / RATE / 0.016)
        out[s0:s0 + puff] += burst * breath
    return out


def crowd(parts, seconds, people, low=130, high=330):
    """Many voices, never quite together."""
    out = np.zeros((2, int((seconds + 0.25) * RATE)))
    for _ in range(people):
        one = voice(rng.uniform(low, high), parts, seconds, 1.6)
        one = one / np.abs(one).max() * rng.uniform(0.4, 1.0)
        at, side = int(rng.uniform(0, 0.10) * RATE), rng.uniform(0.2, 0.8)
        out[0, at:at + len(one)] += one * side
        out[1, at:at + len(one)] += one * (1 - side)
    return out


def adventure():
    """Everything the upgrade brought: kite fights, carts, lassos and thuds."""
    save = lambda name, x, peak, amount=0.16, space=SMALL, tail=0.45, rate=32000, mono=True: write(
        name, level(wet(x, amount, space, tail), peak), mono=mono, rate=rate)
    # "Kai po che!" from the rooftops.
    shout = ((0.05, 0.40, "a", "i"), (0.50, 0.68, "o", "o"), (0.80, 1.35, "e", "e"))
    for i in range(3):
        save("kaipoche_%d" % i, crowd(shout, 1.45, 11 + 2 * i), -4, 0.30, HALL, 0.9, 24000, False)
        x = t(0.55)
        # A taut string that parts: a bright twang sliding up, then air.
        twang = np.sin(2 * np.pi * np.cumsum(620 + 60 * i + 1500 * np.exp(-x / 0.05)) / RATE) * env(len(x), 0.001, 0.07)
        save("cut_%d" % i, twang + 0.6 * band(noise(0.55), 2500, 8000) * env(len(x), 0.001, 0.03) + 0.4 * pluck(note(12 + i), 0.55, 0.9), -5, 0.25)
        thump = np.sin(2 * np.pi * np.cumsum(44 + 85 * np.exp(-x / 0.035) + 3 * i) / RATE) * env(len(x), 0.003, 0.13)
        save("thud_%d" % i, thump * 1.3 + band(noise(0.55), 180, 1500) * env(len(x), 0.004, 0.10) * 0.8, -2, 0.22)
        rustle = band(noise(0.55), 1200, 5200) * env(len(x), 0.01, 0.09) * (1 + 0.6 * np.sin(2 * np.pi * 31 * x))
        boing = np.sin(2 * np.pi * np.cumsum(120 + 170 * (1 - np.exp(-x / 0.10)) + 9 * i) / RATE) * env(len(x), 0.004, 0.10)
        save("hay_%d" % i, rustle * 0.9 + boing * 0.7, -6)
        planks = np.zeros(int(0.6 * RATE))
        for k in range(5):
            at = int((0.0 if k == 0 else rng.uniform(0.02, 0.3)) * RATE)
            hit = drum(rng.uniform(170, 420), 0.2, 0.15, 2.6) * (1.0 if k == 0 else rng.uniform(0.2, 0.6))
            planks[at:at + len(hit)] += hit[: len(planks) - at]
        save("wood_%d" % i, planks, -5, 0.2)
        crack = np.zeros(int(0.5 * RATE))
        for k in range(9):
            at = int(rng.random() ** 1.4 * 0.36 * RATE)
            tick = band(rng.standard_normal(1400), 350, 2600) * np.exp(-np.arange(1400) / rng.uniform(120, 420))
            crack[at:at + 1400] += tick * rng.uniform(0.3, 1.0)
        save("crack_%d" % i, crack, -7, 0.2)
        save("whoosh_%d" % i, sweep(0.62, 300 + 40 * i, 2700 + 300 * i, 0.42, 0.20), -4, 0.2)
    x = t(0.75)
    slide = np.sin(2 * np.pi * np.cumsum(820 * np.exp(-x / 0.45)) / RATE) * env(len(x), 0.002, 0.18)
    save("snap", slide * 0.7 + 0.8 * band(noise(0.75), 1800, 7000) * env(len(x), 0.001, 0.02) + 0.5 * pluck(note(3), 0.75, 0.6), -5, 0.25)
    ruins = np.pad(drum(62, 0.8, 0.7, 2.0), (0, int(0.4 * RATE)))
    for k in range(12):
        at = int(rng.random() * 0.8 * RATE)
        hit = drum(rng.uniform(70, 190), 0.25, 0.5, 2.2) * rng.uniform(0.2, 0.6)
        ruins[at:at + len(hit)] += hit
    save("rubble", ruins, -4, 0.25, HALL, 0.8)
    # The lasso: three turns through the air, then a whip of rope.
    spin = np.zeros(int(1.0 * RATE))
    for k in range(4):
        turn = sweep(0.26, 380 + 60 * k, 1500 + 160 * k, 0.5, 0.22)
        at = int(k * 0.23 * RATE)
        spin[at:at + len(turn)] += turn[: len(spin) - at] * (0.6 + 0.13 * k)
    save("lasso_spin", spin, -8, 0.15)
    save("lasso_throw", sweep(0.5, 420, 3000, 0.35, 0.22), -6, 0.2)
    x = t(0.4)
    save("lasso_hit", np.sin(2 * np.pi * np.cumsum(260 - 150 * x / 0.4) / RATE) * env(len(x), 0.003, 0.08) + band(noise(0.4), 500, 2400) * env(len(x), 0.003, 0.05), -4)
    laugh = tuple((0.05 + 0.19 * k, 0.17 + 0.19 * k, "a", "a") for k in range(6))
    save("laugh", crowd(laugh, 1.35, 2, 105, 135), -7, 0.3, HALL, 0.8)
    # A shell horn opens a duel, a rising call announces each strike.
    x = t(1.9)
    glide = 1 - 0.12 * np.exp(-x / 0.12)
    horn = sum(size * np.sin(2 * np.pi * np.cumsum(146.83 * h * glide) / RATE + h) for h, size in ((1, 1.0), (2, 0.8), (3, 0.55), (4, 0.32), (5, 0.2), (6, 0.1)))
    horn *= np.clip(x / 0.12, 0, 1) * np.clip((1.9 - x) / 0.6, 0, 1) * (1 + 0.08 * np.sin(2 * np.pi * 5 * x))
    save("horn", horn, -6, 0.4, HALL, 1.2, 24000)
    x = t(0.45)
    save("strike", np.sin(2 * np.pi * np.cumsum(420 + 700 * x / 0.45) / RATE) * env(len(x), 0.02, 0.16) * 0.7 + sweep(0.45, 700, 2600, 0.4, 0.25) * 0.4, -9, 0.2)
    win = np.zeros(int(2.6 * RATE))
    for k, st in enumerate((10, 12, 13, 15, 17, 20)):
        ring = bell(note(st), 1.6, GLASS)
        at = int(k * 0.13 * RATE)
        win[at:at + len(ring)] += ring
    for at in (0.0, 0.13, 0.26, 0.39, 0.65):
        hit = drum(110, 0.5, 0.4, 1.2)
        a = int(at * RATE)
        win[a:a + len(hit)] += hit * 1.2
    save("victory", win, -6, 0.35, HALL, 1.0, 32000)


def reed(freq, seconds):
    """A small double reed pipe for the festival: nasal, bright, bent into tune."""
    x = t(seconds)
    bend = 1 - 0.05 * np.exp(-x / 0.05) + 0.007 * np.sin(2 * np.pi * 5.6 * x) * np.clip(x / 0.35, 0, 1)
    phase = 2 * np.pi * np.cumsum(freq * bend) / RATE
    y = np.zeros(len(x))
    for k in range(1, 18):
        f = freq * k
        if f > 7500:
            break
        gain = 0.25 + 1.0 / (1 + ((f - 1250) / 380) ** 2) + 0.55 / (1 + ((f - 2900) / 600) ** 2)
        y += gain / k ** 0.75 * np.sin(k * phase + k)
    return y * np.clip(x / 0.025, 0, 1) * np.clip((seconds - x) / 0.18, 0, 1) * (0.7 + 0.3 * np.exp(-x / 0.2))


def big_moments():
    """Round 2: camel bells that play a tune, a gong, a cheering crowd, the
    calls of three kinds of rivals and the reed pipe of the festival."""
    save = lambda name, x, peak, amount=0.16, space=SMALL, tail=0.45, rate=24000, mono=True: write(
        name, level(wet(x, amount, space, tail), peak), mono=mono, rate=rate)
    clang = ((1, 1.0, 0.30), (2.4, 0.45, 0.16), (3.9, 0.25, 0.10), (0.5, 0.25, 0.3))
    for i, step in enumerate((10, 12, 13, 15, 14, 13, 12, 15)):
        save("camel_%d" % i, bell(note(step), 0.75, clang, 0.10), -5, 0.18, SMALL, 0.15, 22050)
    save("gong", bell(98, 1.9, ((1, 1.0, 0.4), (1.52, 0.6, 0.32), (2.31, 0.5, 0.24), (3.17, 0.35, 0.16), (4.6, 0.2, 0.1)), 0.05), -5, 0.3, HALL, 0.4)
    cheer = crowd(((0.03, 0.95, "a", "e"),), 1.1, 15, 150, 360)
    claps = np.zeros(cheer.shape[1])
    for _ in range(46):
        at = int(rng.uniform(0.02, 1.0) * RATE)
        clap = band(rng.standard_normal(1200), 900, 3800) * np.exp(-np.arange(1200) / rng.uniform(150, 330))
        claps[at:at + 1200] += clap[: len(claps) - at] * rng.uniform(0.3, 1.0)
    save("cheer", cheer / np.abs(cheer).max() + claps / np.abs(claps).max() * 0.5, -6, 0.3, HALL, 0.5)
    calls = ((((0.05, 0.62, "o", "e"),), 175), (((0.05, 0.26, "a", "a"), (0.36, 0.66, "i", "i")), 265), (((0.05, 0.18, "e", "e"), (0.25, 0.38, "e", "e"), (0.45, 0.75, "o", "o")), 118))
    for i, (parts, pitch) in enumerate(calls):
        save("call_%d" % i, voice(pitch, parts, 0.8, 1.2), -6, 0.25, HALL, 0.3)
    for i in range(8):
        write("reed_%d" % i, level(wet(reed(note(i + 5), 0.62), 0.22, SMALL, 0.25), -5), ogg=True, quality=2, mono=True)


os.makedirs(OUT, exist_ok=True)
for f in os.listdir(OUT):
    if f.endswith((".ogg", ".wav")):
        os.remove(os.path.join(OUT, f))
music()
loops()
effects()
adventure()
big_moments()
total = sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT) if f.endswith((".ogg", ".wav")))
print("%d files, %.1f MB" % (len([f for f in os.listdir(OUT) if f.endswith((".ogg", ".wav"))]), total / 1048576))
