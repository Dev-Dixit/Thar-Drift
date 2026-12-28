"""Sand, cloth, rope and voices built from single events, for make_audio.py.

Nothing here starts from hiss. Sand is thousands of separate grains per second,
each with its own size, force, moment and place, that knock on a wooden board.
That is why it crackles and breathes like sand and has no fixed tone."""
import numpy as np

RATE = 44100
rng = np.random.default_rng(41)


def band(x, low, high, soft=0.35):
    f = np.fft.rfftfreq(x.shape[-1], 1 / RATE)
    f[0] = 1e-3
    up = 1 / (1 + (low / f) ** (2 / soft)) if low > 0 else 1.0
    return np.fft.irfft(np.fft.rfft(x) * up / (1 + (f / high) ** (2 / soft)), x.shape[-1])


def wander(n, hertz, depth):
    """A random curve around 1 without a beginning or an end, never below 0."""
    f = np.fft.rfftfreq(n, 1 / RATE)
    s = np.fft.rfft(rng.standard_normal(n)) / (1 + (f / hertz) ** 2)
    s[0] = 0
    y = np.fft.irfft(s, n)
    return np.exp(depth * y / y.std() - depth * depth / 2)


def grains(n, per_second, low, high, shape=None, cycles=(0.8, 2.6), rough=0.9, around=True):
    """n samples in stereo of single grains. shape says how many fall when."""
    chance = np.ones(n) if shape is None else shape
    count = max(int(per_second * n / RATE * chance.mean()), 1)
    edge = np.cumsum(chance)
    at = np.searchsorted(edge, rng.random(count) * edge[-1])
    # Small grains are many and soft, big ones few and loud.
    pitch = np.exp(rng.uniform(np.log(low), np.log(high), count))
    force = np.exp(rough * np.clip(rng.standard_normal(count), -3, 1.9)) * (low / pitch) ** 0.35
    ring = rng.uniform(cycles[0], cycles[1], count) / pitch
    phase, side = rng.uniform(0, 6.28, count), rng.uniform(0.15, 0.85, count)
    out = np.zeros((2, n))
    order = np.argsort(ring)
    for part in np.array_split(order, max(count // 2500, 1)):
        m = int(min(ring[part].max() * 5.5, 0.06) * RATE) + 2
        x = np.arange(m) / RATE
        w = np.sin(2 * np.pi * pitch[part, None] * x + phase[part, None]) * np.exp(-x / ring[part, None])
        w *= force[part, None] * np.minimum(x * pitch[part, None] * 3, 1)
        where = at[part, None] + np.arange(m)
        if around:
            where %= n
        else:
            w = np.where(where < n, w, 0)
            where = np.minimum(where, n - 1)
        for k, g in ((0, 1 - side[part, None]), (1, side[part, None])):
            out[k] += np.bincount(where.ravel(), (w * np.sqrt(g)).ravel(), n)
    return out


def board(x, amount, modes=((92, 0.030), (171, 0.026), (268, 0.020), (431, 0.014), (702, 0.009), (1130, 0.006))):
    """The same sound as heard through a wooden sled that it knocks on."""
    m = int(0.16 * RATE)
    t = np.arange(m) / RATE
    ir = sum(np.sin(2 * np.pi * f * t) * np.exp(-t / d) / (k + 1) ** 0.5 for k, (f, d) in enumerate(modes))
    n = x.shape[-1]
    wood = np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(ir, n), n)
    return x + wood / max(wood.std(), 1e-9) * x.std() * amount


# Sand below the board swallows its tones, only a dull colour is left.
DULL = ((95, 0.007), (210, 0.0045), (480, 0.0022), (980, 0.0011))


def one(x):
    return x / max(np.sqrt((x ** 2).mean()), 1e-9)


# ------------------------------------------------- the layers of sliding

def rumble(seconds):
    n = int(seconds * RATE)
    bumps = wander(n, 7, 0.75)
    x = grains(n, 170, 45, 190, bumps, (0.7, 1.6), 0.8)
    return one(board(x, 0.6, DULL) * wander(n, 1.1, 0.18))


def scrape(seconds):
    n = int(seconds * RATE)
    x = grains(n, 5200, 330, 2300, wander(n, 16, 0.42), (0.6, 1.5), 0.75)
    return one(board(x, 0.28, DULL) * wander(n, 2.3, 0.14))


def fine(seconds):
    n = int(seconds * RATE)
    x = one(grains(n, 5200, 2300, 9500, wander(n, 30, 0.40), (0.8, 2.4), 0.95))
    return one(x + 0.55 * one(grains(n, 420, 1700, 6000, wander(n, 12, 0.8), (1.2, 3.5), 0.9)))


def crunch(seconds):
    """Slow sliding: sand gives way in small steps."""
    n = int(seconds * RATE)
    steps = np.zeros(n)
    at = 0
    while at < n:
        long = int(rng.uniform(0.03, 0.13) * RATE)
        steps[at:at + long] += (rng.uniform(0.3, 1.0) * np.sin(np.linspace(0, np.pi, long)) ** 1.5)[: max(n - at, 0)]
        at += int(rng.uniform(0.05, 0.22) * RATE)
    x = one(grains(n, 2600, 700, 5200, steps + 0.05, (0.8, 2.2), 0.9)) + 0.5 * one(grains(n, 260, 160, 520, steps, (0.7, 1.4), 0.7))
    return one(board(x, 0.35, DULL))


def carve(seconds):
    """The edge digs in: packed sand torn away, a moving hollow in the middle."""
    n = int(seconds * RATE)
    tear = wander(n, 42, 0.62)
    x = one(grains(n, 4200, 900, 3600, tear, (1.0, 2.4), 0.7)) + 0.6 * one(grains(n, 3000, 3500, 10000, tear, (0.8, 2.0), 0.9))
    return one(board(x, 0.35, ((760, 0.0011), (1900, 0.0006))))


def stone(seconds):
    """The board on masonry: harder, sparser knocks over joints."""
    n = int(seconds * RATE)
    joints = 1 + 5 * (wander(n, 24, 1.2) > 2.4)
    x = one(grains(n, 1500, 240, 1500, joints * wander(n, 18, 0.5), (1.4, 4.0), 0.9)) + 0.45 * one(grains(n, 2400, 1700, 5200, wander(n, 25, 0.6), (1.0, 3.0), 0.9))
    return one(board(x, 0.9))


def rope(seconds):
    """Fibres catching on the board, thousands of tiny plucks, a tight cable below."""
    n = int(seconds * RATE)
    x = one(grains(n, 1300, 500, 2600, wander(n, 33, 0.7), (2.0, 6.0), 0.7))
    cable = one(board(grains(n, 90, 120, 260, wander(n, 9, 0.6), (1.0, 3.0), 0.6), 1.6, ((146, 0.09), (297, 0.06), (449, 0.04), (602, 0.03))))
    return one(x + 0.8 * cable)


def water(seconds):
    n = int(seconds * RATE)
    x = one(grains(n, 1800, 420, 3200, wander(n, 11, 0.6), (2.0, 7.0), 0.8))
    return one(x + 0.6 * one(grains(n, 5200, 1800, 7000, wander(n, 20, 0.5), (0.7, 1.8), 0.8)))


# ---------------------------------------------------------- short sounds

def tail_off(x, seconds=0.04):
    n = min(int(seconds * RATE), x.shape[-1])
    x = x.copy()
    x[..., -n:] *= np.linspace(1, 0, n) ** 2
    return x


def puff(seconds, dense, low, high, rise, fall, cycles=(0.7, 2.0)):
    """A cloud of grains thrown up and coming down again."""
    n = int(seconds * RATE)
    x = np.arange(n) / RATE
    shape = np.minimum(x / rise, 1) * np.exp(-np.maximum(x - rise, 0) / fall)
    return tail_off(grains(n, dense / max(shape.mean(), 0.02), low, high, shape + 1e-6, cycles, 0.9, False))


def thump(seconds, freq, drop, life, skin=0.35):
    """Weight on packed sand: no drum, the ground gives way below it."""
    n = int(seconds * RATE)
    x = np.arange(n) / RATE
    y = np.sin(2 * np.pi * np.cumsum(freq * (1 + drop * np.exp(-x / 0.022))) / RATE) * np.exp(-x / life)
    y *= np.minimum(x / 0.003, 1)
    dirt = band(rng.standard_normal(n), 60, 420) * np.exp(-x / (life * 0.7))
    y = y / np.abs(y).max() + skin * dirt / np.abs(dirt).max()
    return tail_off(np.stack([y, y]))


def mix(seconds, *parts):
    """Parts are (start in seconds, size, sound)."""
    out = np.zeros((2, int(seconds * RATE)))
    for at, size, x in parts:
        x = np.atleast_2d(x)
        x = np.repeat(x, 2, 0) if x.shape[0] == 1 else x
        a = int(at * RATE)
        m = min(x.shape[1], out.shape[1] - a)
        if m > 0:
            out[:, a:a + m] += x[:, :m] / np.abs(x).max() * size
    return tail_off(out)


def cloth(seconds, flaps, low=300, high=4200):
    """Folds that open one after another, each a tiny crackle of fibres."""
    n = int(seconds * RATE)
    shape = np.full(n, 0.02)
    x = np.arange(n) / RATE
    for k in range(flaps):
        at = seconds * 0.8 * (k + rng.uniform(0.1, 0.5)) / flaps
        shape += np.exp(-((x - at) / rng.uniform(0.012, 0.035)) ** 2) * rng.uniform(0.5, 1.0)
    shape *= np.sin(np.pi * np.clip(x / seconds, 0, 1)) ** 0.5
    return tail_off(one(grains(n, 6500, low, high, shape, (0.5, 1.3), 0.7, False)) + 0.7 * one(grains(n, 700, 90, 340, shape, (0.5, 1.0), 0.5, False)))


def knock(freq, seconds, modes, hard=0.5):
    """Wood, clay or bone: a few badly tuned modes and the touch itself."""
    n = int(seconds * RATE)
    x = np.arange(n) / RATE
    y = sum(g * np.sin(2 * np.pi * freq * r * rng.uniform(0.985, 1.015) * x + rng.uniform(0, 1)) * np.exp(-x / d) for r, g, d in modes)
    tick = band(rng.standard_normal(n), 900, 5200) * np.exp(-x / 0.0022)
    return tail_off(y * np.minimum(x / 0.0006, 1) + hard * tick / np.abs(tick).max())


WOOD = ((1, 1.0, 0.045), (1.72, 0.7, 0.030), (2.61, 0.5, 0.020), (3.9, 0.3, 0.011), (5.3, 0.2, 0.007))
CLAY = ((1, 1.0, 0.070), (1.48, 0.8, 0.055), (2.27, 0.6, 0.040), (3.35, 0.45, 0.028), (4.7, 0.3, 0.018))


# -------------------------------------------------- voices without words

SOUNDS = {"a": (780, 1280, 2650, 3700), "u": (340, 820, 2400, 3500), "o": (500, 900, 2500, 3600), "e": (520, 1850, 2600, 3700), "m": (260, 1050, 2200, 3300), "i": (310, 2250, 2950, 3800), "@": (560, 1450, 2550, 3600)}


def voice(seconds, pitch, vowels, loud, breath=0.10, size=1.0, creak=0.0):
    """pitch, vowels and loud are lists of (moment 0 to 1, value). The throat
    never repeats itself exactly: every turn of it differs a little."""
    n = int(seconds * RATE)
    k = np.linspace(0, 1, n)
    x = np.arange(n) / RATE
    curve = np.exp(np.interp(k, [p[0] for p in pitch], np.log([p[1] for p in pitch])))
    loose = np.fft.irfft(np.fft.rfft(rng.standard_normal(n)) / (1 + (np.fft.rfftfreq(n, 1 / RATE) / 14) ** 2), n)
    curve *= 1 + 0.014 * loose / loose.std() + 0.012 * np.sin(2 * np.pi * 5.3 * x) * np.clip((x - 0.25) / 0.2, 0, 1)
    turn = 2 * np.pi * np.cumsum(curve) / RATE
    force = np.interp(k, [p[0] for p in loud], [p[1] for p in loud])
    shake = np.fft.irfft(np.fft.rfft(rng.standard_normal(n)) / (1 + (np.fft.rfftfreq(n, 1 / RATE) / 45) ** 2), n)
    force = force * (1 + 0.10 * shake / shake.std())
    if creak > 0:
        force *= 1 - creak * (np.sin(turn * 0.5) > 0.2)
    form = [np.interp(k, [p[0] for p in vowels], [SOUNDS[p[1]][q] / size for p in vowels]) for q in range(4)]
    out = np.zeros(n)
    for h in range(1, 60):
        f = curve * h
        if f.min() > 7500:
            break
        gain = sum(g / (1 + ((f - form[q]) / w) ** 2) for q, (g, w) in enumerate(((1.0, 75), (0.75, 95), (0.36, 140), (0.2, 200))))
        # A louder voice is also a brighter one.
        out += (gain + 0.012) * force ** (1 + 0.035 * h) / h ** 0.55 * np.sin(h * turn + 0.35 * h * h) * (f < 8000)
    air = np.zeros(n)
    hiss = rng.standard_normal(n)
    parts = 12
    for p in range(parts):
        # Breath takes the colour of the mouth, in short overlapping pieces.
        w = np.clip(1 - np.abs(k * (parts - 1) - p), 0, 1)
        i = min(int(p / (parts - 1) * (n - 1)), n - 1)
        air += w * sum(one(band(hiss, form[q][i] * 0.86, form[q][i] * 1.16, 0.15)) * g for q, g in enumerate((0.5, 1.0, 0.8, 0.6)))
    out = out / np.abs(out).max() + breath * air / np.abs(air).max() * force ** 0.6 * (0.6 + 0.4 * np.sin(turn))
    return tail_off(out * np.minimum(x / 0.006, 1), 0.03)


def bleat(pitch, seconds):
    """A goat: a voice whose loudness trembles fast."""
    y = voice(seconds, ((0, pitch * 0.92), (0.2, pitch), (1, pitch * 0.86)), ((0, "m"), (0.12, "e"), (1, "@")), ((0, 0.1), (0.1, 1), (0.8, 0.8), (1, 0)), 0.16, 0.95)
    x = np.arange(len(y)) / RATE
    return y * (0.55 + 0.45 * np.sin(2 * np.pi * (13.5 + 1.2 * np.sin(5 * x)) * x)) 


def bark(pitch):
    return voice(0.17, ((0, pitch * 1.25), (0.3, pitch * 1.5), (1, pitch * 0.7)), ((0, "u"), (0.3, "a"), (1, "o")), ((0, 0.3), (0.2, 1), (0.6, 0.6), (1, 0)), 0.35, 1.05, 0.35)


def crickets(seconds):
    """Five of them, each with its own pitch, rhythm and place."""
    n = int(seconds * RATE)
    x = np.arange(n) / RATE
    out = np.zeros((2, n))
    for k in range(5):
        f, rate = rng.uniform(3900, 4900), rng.uniform(1.5, 2.6)
        gate = np.zeros(n)
        at = rng.uniform(0, 1)
        while at < seconds:
            if rng.random() > 0.12:
                for pulse in range(int(rng.integers(3, 5))):
                    a = int((at + pulse * 0.034) * RATE)
                    m = int(0.021 * RATE)
                    gate[np.arange(a, a + m) % n] += np.sin(np.linspace(0, np.pi, m)) ** 2
            at += rng.uniform(0.92, 1.1) / rate
        tone = np.sin(2 * np.pi * f * x + 0.5 * np.sin(2 * np.pi * 71 * x)) * gate * rng.uniform(0.35, 1.0)
        side = rng.uniform(0.1, 0.9)
        out[0] += tone * (1 - side)
        out[1] += tone * side
    return one(out)


def murmur(seconds):
    """A street far below: many people who talk at once, no word to understand."""
    n = int(seconds * RATE)
    out = np.zeros((2, n))
    letters = ["a", "o", "e", "@", "i", "u"]
    for person in range(16):
        base, size, side = rng.uniform(95, 240), rng.uniform(0.9, 1.1), rng.uniform(0.1, 0.9)
        at = rng.uniform(0, 2)
        while at < seconds:
            long = rng.uniform(0.5, 1.5)
            beats = max(int(long / 0.19), 2)
            m = np.linspace(0, 1, beats)
            line = voice(long, [(q, base * rng.uniform(0.86, 1.2)) for q in m], [(q, letters[rng.integers(0, 6)]) for q in m],
                         [(q, rng.uniform(0.05, 0.3) if i % 2 else 1.0) for i, q in enumerate(np.linspace(0, 1, beats * 2))], 0.12, size)
            where = (int(at * RATE) + np.arange(len(line))) % n
            loud = rng.uniform(0.25, 1.0)
            out[0, where] += line * loud * (1 - side)
            out[1, where] += line * loud * side
            at += long + rng.uniform(0.2, 1.8)
    return one(band(out, 160, 1500, 0.5))
