#!/usr/bin/env python3
"""Makes every sound of the game. Sliding sand is recorded (tools/recordings.py), cloth, rope and voices come from single
grains and breaths in tools/grains.py. Reverb is baked in. Usage: python3 tools/make_audio.py   (needs numpy, ffmpeg)
Loops become .ogg with a seamless crossfade, short sounds go to build/sounds and
are packed by tools/pack_sounds.gd, because an .ogg file is slow to start."""
import os, subprocess, tempfile, wave
import numpy as np
import grains as g
import recordings

RATE = 44100
STAGE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "build", "sounds")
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


# Everything else is short and gets packed.
LOOPS = ("wind", "storm", "sand_low", "sand_mid", "sand_fine", "sand_slow", "sand_carve", "rope", "stone", "water",
         "rain", "gallop", "crickets", "murmur", "crest", "drone_day", "drone_night")


def write(name, x, ogg=False, quality=4, mono=False, rate=RATE):
    x = np.atleast_2d(x)
    if mono:
        x = x.mean(0, keepdims=True)
    ogg = name in LOOPS
    pcm = (np.clip(x.T, -1, 1) * 32767 + rng.random(x.T.shape) - 0.5).astype("<i2")
    path = os.path.join(OUT, name + ".ogg") if ogg else os.path.join(STAGE, name + ".wav")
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
    # Every layer has its own length. In the game two players take turns with
    # each of them at random places, so nothing ever comes round again.
    for name, make, seconds, db, quality in (("sand_low", g.rumble, 13.0, -21, 1), ("sand_mid", g.scrape, 17.0, -22, 3), ("sand_fine", g.fine, 19.0, -24, 4),
                                             ("sand_slow", g.crunch, 16.0, -23, 3), ("sand_carve", g.carve, 11.0, -22, 3),
                                             ("rope", g.rope, 9.0, -23, 3), ("stone", g.stone, 11.0, -22, 3), ("water", g.water, 9.0, -23, 3)):
        write(name, loudness(recordings.mix(name, make(seconds)), db), ogg=True, quality=quality)
    write("crickets", loudness(g.crickets(21.0), -27), ogg=True, quality=2)
    write("murmur", loudness(g.murmur(23.0), -24), ogg=True, quality=1)
    crest = steady(12.0, (420, 760, 0.5), (780, 1150, 0.30), (150, 380, 0.5))
    write("crest", loudness(crest * slow(crest.shape[1], 13, 0.7), -24), ogg=True, quality=1)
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
            for i, much in ((0, side), (1, 1 - side)):
                hoof[i] += np.roll(np.pad(thud * much, (0, hoof.shape[1] - len(thud))), at)
    write("gallop", loudness(hoof, -21), ogg=True, quality=2)


def effects():
    save = lambda name, x, peak, amount=0.16, space=SMALL, tail=0.45, rate=32000, mono=True: write(
        name, level(wet(x, amount, space, tail), peak), mono=mono, rate=rate)
    for i in range(3):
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
        save("whoosh_%d" % i, sweep(0.62, 300 + 40 * i, 2700 + 300 * i, 0.42, 0.20), -4, 0.2)
    x = t(0.75)
    slide = np.sin(2 * np.pi * np.cumsum(820 * np.exp(-x / 0.45)) / RATE) * env(len(x), 0.002, 0.18)
    save("snap", slide * 0.7 + 0.8 * band(noise(0.75), 1800, 7000) * env(len(x), 0.001, 0.02) + 0.5 * pluck(note(3), 0.75, 0.6), -5, 0.25)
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


def touch():
    """Everything she touches, lands on, breaks or says."""
    save = lambda name, x, peak, amount=0.10, space=SMALL, tail=0.30, rate=32000, mono=True: write(
        name, level(wet(x, amount, space, tail), peak), mono=mono, rate=rate)
    for i in range(3):
        save("perfect_%d" % i, bell(note(15 + [0, 2, 3][i]), 1.7, GLASS), -8, 0.30, HALL, 0.9, 32000, False)
        # Pushing off: the board pats the sand, grains fly, cloth follows.
        save("jump_%d" % i, g.mix(0.42, (0.0, 0.8, g.thump(0.16, 118 + 9 * i, 0.5, 0.030)), (0.0, 0.55, g.puff(0.30, 700, 900, 6000, 0.004, 0.05)), (0.05, 0.5, g.cloth(0.34, 3))), -6)
        save("flip_%d" % i, g.mix(0.56, (0.0, 1.0, g.cloth(0.52, 4 + i, 260, 3000)), (0.0, 0.45, sweep(0.5, 300 + 40 * i, 1300 + 130 * i, 0.45, 0.24))), -8)
        save("land_%d" % i, g.mix(0.75, (0.0, 1.0, g.thump(0.30, 66 + 6 * i, 0.9, 0.055)), (0.0, 0.75, g.puff(0.45, 1700, 500, 4200, 0.006, 0.07)), (0.07, 0.35, g.puff(0.62, 420, 1800, 8000, 0.10, 0.16))), -4)
        save("clean_%d" % i, g.mix(0.80, (0.0, 0.8, g.thump(0.28, 74 + 5 * i, 0.6, 0.045)), (0.0, 0.6, g.puff(0.55, 1500, 900, 6500, 0.012, 0.12)), (0.0, 0.30, pluck(note(5 + i), 0.5, 0.3))), -5)
        save("thud_%d" % i, g.mix(0.95, (0.0, 1.0, g.thump(0.45, 47 + 4 * i, 1.4, 0.10, 0.6)), (0.0, 0.7, g.puff(0.6, 2600, 260, 3000, 0.008, 0.12)), (0.12, 0.35, g.puff(0.8, 700, 1500, 7000, 0.14, 0.2))), -2, 0.16)
        # A tumble: three bodies' weight, cloth, and sand raining down after it.
        save("crash_%d" % i, g.mix(1.5, (0.0, 1.0, g.thump(0.4, 55 + 5 * i, 1.0, 0.09, 0.6)), (0.0, 0.7, g.puff(0.9, 3200, 300, 4200, 0.02, 0.22)), (0.20 + 0.03 * i, 0.6, g.thump(0.3, 74, 0.6, 0.06)),
                                        (0.24, 0.45, g.cloth(0.4, 3)), (0.43 + 0.02 * i, 0.35, g.thump(0.25, 88, 0.5, 0.05)), (0.35, 0.35, g.puff(1.1, 900, 1700, 8000, 0.2, 0.28))), -4)
        shards = [(0.01 + 0.42 * rng.random() ** 1.6, rng.uniform(0.12, 0.55), g.knock(rng.uniform(900, 2900), 0.14, g.CLAY, 0.5)) for _ in range(17)]
        save("pot_%d" % i, g.mix(0.85, (0.0, 1.0, g.knock(300 + 35 * i, 0.3, g.CLAY, 1.0)), (0.0, 0.3, g.puff(0.3, 500, 1500, 7000, 0.004, 0.05)), *shards), -5)
        gravel = [(0.01 + 0.40 * rng.random() ** 1.5, rng.uniform(0.15, 0.6), g.knock(rng.uniform(260, 1100), 0.10, g.WOOD, 0.9)) for _ in range(16)]
        save("rock_%d" % i, g.mix(0.8, (0.0, 1.0, g.thump(0.3, 105 + 8 * i, 0.5, 0.05, 0.8)), (0.0, 0.5, g.puff(0.5, 1500, 400, 3500, 0.004, 0.09)), *gravel), -4)
        save("awning_%d" % i, g.mix(0.55, (0.0, 0.8, g.cloth(0.30, 1, 150, 2000)), (0.0, 1.0, g.thump(0.34, 132 + 11 * i, -0.35, 0.07, 0.3)), (0.12, 0.5, g.cloth(0.4, 4))), -5)
        save("rope_on_%d" % i, g.mix(0.95, (0.0, 0.6, pluck(note(3 + i), 0.9, 0.7)), (0.0, 0.9, g.knock(210 + 20 * i, 0.2, g.WOOD, 0.8)), (0.0, 0.4, g.cloth(0.25, 2, 700, 4000))), -7, 0.15)
        save("splash_%d" % i, g.mix(0.75, (0.0, 0.5, g.thump(0.2, 130, 0.6, 0.04)), (0.0, 1.0, g.puff(0.7, 1500, 500, 4200, 0.02, 0.15, (2.0, 7.0)))), -7)
        save("hay_%d" % i, g.mix(0.75, (0.0, 1.0, g.cloth(0.7, 7, 1300, 7500)), (0.0, 0.8, g.thump(0.3, 98 + 8 * i, 0.4, 0.05))), -5)
        planks = [(0.0 if k == 0 else rng.uniform(0.03, 0.34), 1.0 if k == 0 else rng.uniform(0.25, 0.7), g.knock(rng.uniform(170, 430), 0.25, g.WOOD, 0.7)) for k in range(6)]
        save("wood_%d" % i, g.mix(0.7, *planks), -5)
        splits = [(0.36 * rng.random() ** 1.3, rng.uniform(0.25, 1.0), g.knock(rng.uniform(420, 1500), 0.06, g.WOOD, 1.2)) for _ in range(14)]
        save("crack_%d" % i, g.mix(0.5, *splits), -6)
        save("pat_%d" % i, g.mix(0.30, (0.0, 1.0, g.thump(0.14, 150 + 15 * i, 0.4, 0.022)), (0.0, 0.7, g.puff(0.24, 500, 900, 5200, 0.004, 0.035))), -9)
        save("knock_%d" % i, g.knock(330 + 45 * i, 0.3, g.CLAY, 0.8), -8)
        save("tick_%d" % i, g.mix(0.14, (0.0, 1.0, g.knock(1500 + 420 * i, 0.09, g.WOOD, 0.8)), (0.0, 0.4, g.puff(0.12, 200, 2500, 8000, 0.003, 0.02))), -12, 0.05, SMALL, 0.1)
        save("spray_%d" % i, g.puff(0.95, 900 + 200 * i, 1500, 8500, 0.10 + 0.05 * i, 0.17), -11, 0.05)
        save("lick_%d" % i, g.mix(0.4, (0.0, 1.0, g.puff(0.36, 700, 380, 1900, 0.10, 0.09, (2.0, 6.0)))) , -9)
        save("goat_%d" % i, g.bleat([205, 260, 390][i], [0.75, 0.6, 0.5][i]), -9, 0.35, HALL, 0.5, 24000)
        save("dog_%d" % i, g.mix(0.75, (0.0, 1.0, g.bark(290 + 20 * i)), (0.27 + 0.05 * i, 0.8, g.bark(275 + 15 * i))), -9, 0.3, HALL, 0.4, 24000)
        save("wings_%d" % i, g.mix(0.9, *[(0.085 * k * (1 + 0.04 * k), 1.0 - 0.09 * k, g.cloth(0.07, 1, 250, 3200)) for k in range(9)]), -10, 0.15)
    falling = [(0.75 * rng.random(), rng.uniform(0.2, 0.7), g.knock(rng.uniform(130, 700), 0.2, g.WOOD, 0.8)) for _ in range(26)]
    save("rubble", g.mix(1.5, (0.0, 1.0, g.thump(0.6, 58, 0.8, 0.14, 0.9)), (0.0, 0.6, g.puff(1.2, 3000, 250, 3800, 0.03, 0.3)), *falling), -4, 0.18, HALL, 0.6)
    save("plop", g.mix(0.35, (0.0, 1.0, g.thump(0.2, 320, -0.45, 0.035, 0.1)), (0.02, 0.5, g.puff(0.3, 500, 1200, 6500, 0.01, 0.05))), -7)
    save("bonk", g.mix(0.4, (0.0, 1.0, g.knock(415, 0.35, ((1, 1.0, 0.06), (1.51, 0.5, 0.04), (2.4, 0.3, 0.02)), 0.4))), -6)
    save("twang", g.mix(1.0, (0.0, 1.0, pluck(note(2), 0.9, 0.9)), (0.05, 0.6, g.cloth(0.3, 2, 500, 3500))), -7)
    x = t(0.9)
    save("squeak", np.sin(2 * np.pi * np.cumsum(760 + 260 * np.sin(2 * np.pi * 1.1 * x) + 30 * np.sin(2 * np.pi * 27 * x)) / RATE) * np.sin(np.pi * x / 0.9) ** 2 * (0.6 + 0.4 * np.sin(2 * np.pi * 27 * x)) + 0.05 * noise(0.9) * np.sin(np.pi * x / 0.9), -15)
    x = t(1.5)
    away = np.sin(2 * np.pi * np.cumsum(1150 * np.exp(-x / 1.25)) / RATE) * np.sin(np.pi * np.clip(x / 1.1, 0, 1)) ** 0.5 * (1 - x / 1.5)
    save("drop", g.mix(2.0, (0.0, 0.5, away), (1.55, 1.0, g.thump(0.3, 70, 0.4, 0.05)), (1.56, 0.6, g.puff(0.4, 700, 700, 3500, 0.02, 0.08))), -10, 0.5, HALL, 0.8)
    save("camel_grunt", g.voice(0.8, ((0, 92), (0.3, 118), (1, 78)), ((0, "m"), (0.3, "o"), (0.7, "@"), (1, "m")), ((0, 0.2), (0.2, 1), (0.8, 0.8), (1, 0)), 0.25, 0.72, 0.5), -7, 0.2)
    temple = bell(392, 3.0, ((0.5, 0.7, 0.22), (1, 1.0, 0.19), (1.19, 0.5, 0.15), (1.99, 0.5, 0.10), (2.76, 0.25, 0.06)), 0.0)
    save("temple", band(temple, 100, 1500), -14, 1.4, HALL, 1.2, 22050, False)
    voices()


# Pitch and size of the throat of each rider.
PEOPLE = {"mira": (305, 1.0), "kabir": (165, 0.86), "tara": (262, 0.96), "dadi": (196, 0.95)}


def voices():
    """Every rider has a voice, but no words: the same feelings, four throats."""
    save = lambda name, x, peak: write(name, level(wet(x, 0.10, SMALL, 0.2), peak), mono=True, rate=24000)
    for who, (p, size) in PEOPLE.items():
        for i in range(2):
            k = 1 + 0.06 * i
            save("%s_hup_%d" % (who, i), g.voice(0.20, ((0, p * 0.95 * k), (0.4, p * 1.35 * k), (1, p * 1.15 * k)), ((0, "@"), (0.4, "a" if i else "o"), (1, "u")), ((0, 0.2), (0.25, 1), (0.7, 0.7), (1, 0)), 0.22, size), -9)
            save("%s_whoa_%d" % (who, i), g.voice(0.85 + 0.15 * i, ((0, p * 1.0), (0.35, p * (1.75 + 0.2 * i)), (0.6, p * 1.5), (1, p * 0.95)), ((0, "u"), (0.3, "o"), (0.75, "a"), (1, "@")), ((0, 0.1), (0.2, 0.9), (0.7, 1), (1, 0)), 0.14, size), -8)
            save("%s_oof_%d" % (who, i), g.voice(0.30, ((0, p * 1.3 * k), (0.3, p * 1.05), (1, p * 0.62)), ((0, "@"), (0.4, "u"), (1, "u")), ((0, 0.7), (0.1, 1), (0.5, 0.5), (1, 0)), 0.55, size), -8)
        ha = []
        for k in range(5):
            f = p * (1.62 - 0.10 * k + 0.05 * rng.standard_normal())
            ha.append((0.03 + 0.165 * k + 0.012 * k * k * 0.5, 1.0 - 0.13 * k, g.voice(0.14, ((0, f * 1.06), (1, f * 0.88)), ((0, "@"), (0.3, "a"), (1, "@")), ((0, 0.15), (0.3, 1), (1, 0)), 0.45, size)))
        save("%s_laugh" % who, g.mix(1.05, *ha), -9)
        save("%s_spit" % who, g.mix(0.36, (0.0, 0.8, g.puff(0.10, 900, 1600, 7000, 0.004, 0.018)), (0.14, 1.0, g.puff(0.13, 1100, 1300, 6500, 0.004, 0.024)), (0.13, 0.3, g.voice(0.12, ((0, p), (1, p * 0.8)), ((0, "u"), (1, "@")), ((0, 1), (1, 0)), 0.4, size))), -12)
        save("%s_sneeze" % who, g.mix(1.0, (0.0, 0.45, g.voice(0.42, ((0, p * 1.1), (1, p * 1.7)), ((0, "@"), (1, "a")), ((0, 0.1), (0.8, 0.8), (1, 0)), 0.7, size)), (0.52, 1.0, g.puff(0.3, 2600, 1500, 7500, 0.008, 0.06)), (0.52, 0.8, g.voice(0.26, ((0, p * 1.8), (1, p)), ((0, "i"), (0.4, "u"), (1, "u")), ((0, 1), (1, 0)), 0.5, size))), -8)
    for i in range(3):
        guard = g.voice(0.8, ((0, 118), (0.3, 165 + 12 * i), (0.55, 130), (0.7, 175), (1, 110)), ((0, "e"), (0.45, "@"), (0.55, "o"), (1, "e")), ((0, 0.3), (0.2, 1), (0.48, 0.15), (0.6, 1), (1, 0)), 0.15, 0.84, 0.15)
        save("guard_%d" % i, guard, -9)
    ha = [(0.05 + 0.20 * k, 1.0 - 0.1 * k, g.voice(0.17, ((0, 150 - 6 * k), (1, 118)), ((0, "@"), (0.3, "a"), (1, "@")), ((0, 0.1), (0.3, 1), (1, 0)), 0.3, 0.84)) for k in range(6)]
    save("laugh", g.mix(1.4, *ha), -7)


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


for folder in (OUT, STAGE):
    os.makedirs(folder, exist_ok=True)
    for f in os.listdir(folder):
        if f.endswith((".ogg", ".wav", ".res")):
            os.remove(os.path.join(folder, f))
music()
loops()
effects()
adventure()
touch()
big_moments()
subprocess.run(["godot", "--headless", "--path", os.path.join(OUT, "..", ".."), "--script", "res://tools/pack_sounds.gd"], check=True)
# A leftover import file would make Godot believe that the old sound still exists.
for f in os.listdir(OUT):
    if f.endswith(".import") and not os.path.exists(os.path.join(OUT, f[:-7])):
        os.remove(os.path.join(OUT, f))
total = sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT) if f.endswith((".ogg", ".res")))
print("%d files, %.1f MB" % (len([f for f in os.listdir(OUT) if f.endswith((".ogg", ".res"))]), total / 1048576))
