"""Writes the game's own lofi tracks: every note below was written for this game, and every
instrument is made here out of sine waves and noise. No samples, no other music.

    python3 tools/music.py <folder> [track number]
"""
import subprocess
import sys
import wave

import numpy as np
from scipy.signal import butter, lfilter, sosfilt

SR = 44100
rng = np.random.default_rng(8)

# Times are sixteenths: (start, midi note, length). Four bars to a phrase.
TRACKS = [
    dict(name="slow-push", bpm=78, swing=0.17, lead="vibes", seed=3,
         A=[[46, 57, 60, 62, 65], [45, 55, 60, 64, 67], [43, 57, 58, 62, 65], [48, 58, 62, 64, 69]],
         B=[[50, 57, 60, 64, 65], [43, 57, 59, 64, 65], [43, 57, 58, 62, 65], [48, 58, 61, 64, 67]],
         a1=[[(4, 69, 2), (6, 72, 2), (8, 74, 6)], [(0, 72, 3), (4, 67, 2), (6, 69, 8)], [(4, 65, 2), (6, 67, 2), (8, 70, 4), (12, 69, 4)], [(0, 67, 3), (3, 64, 3), (8, 62, 2), (10, 64, 6)]],
         a2=[[(4, 69, 2), (6, 72, 2), (8, 77, 4), (12, 76, 2), (14, 74, 2)], [(0, 76, 6), (8, 72, 2), (10, 69, 6)], [(4, 70, 2), (6, 69, 2), (8, 67, 2), (10, 65, 2), (12, 62, 4)], [(2, 64, 2), (4, 67, 2), (6, 69, 10)]],
         b=[[(0, 77, 6), (8, 76, 2), (10, 74, 6)], [(4, 71, 2), (6, 74, 2), (8, 76, 8)], [(0, 74, 4), (4, 70, 4), (8, 69, 2), (10, 65, 6)], [(4, 67, 2), (6, 70, 2), (8, 69, 4), (12, 67, 4)]]),
    dict(name="golden-hour", bpm=72, swing=0.20, lead="string", seed=11,
         A=[[43, 57, 59, 62, 66], [42, 57, 61, 64, 69], [40, 55, 59, 62, 66], [45, 55, 59, 61, 66]],
         B=[[47, 57, 61, 62, 66], [40, 56, 59, 62, 66], [43, 57, 59, 62, 66], [43, 58, 62, 64, 67]],
         a1=[[(2, 71, 2), (4, 74, 2), (6, 78, 6), (14, 76, 2)], [(0, 76, 4), (6, 73, 2), (8, 69, 8)], [(2, 67, 2), (4, 71, 2), (6, 74, 4), (10, 71, 2), (12, 66, 4)], [(0, 67, 4), (6, 71, 2), (8, 73, 8)]],
         a2=[[(2, 74, 2), (4, 78, 2), (6, 81, 6), (12, 78, 4)], [(2, 76, 2), (4, 73, 2), (6, 76, 10)], [(0, 74, 3), (3, 71, 3), (6, 67, 6), (12, 69, 4)], [(0, 71, 4), (4, 73, 2), (6, 76, 10)]],
         b=[[(4, 74, 2), (6, 73, 2), (8, 78, 8)], [(0, 76, 4), (4, 68, 4), (8, 71, 8)], [(2, 69, 2), (4, 71, 2), (6, 74, 6), (12, 78, 4)], [(0, 76, 6), (6, 74, 2), (8, 70, 8)]]),
    dict(name="night-wheels", bpm=84, swing=0.15, lead="flute", seed=21,
         A=[[44, 55, 58, 60, 63], [43, 58, 62, 65, 67], [48, 58, 62, 63, 67], [46, 56, 60, 62, 67]],
         B=[[41, 56, 60, 63, 67], [50, 56, 60, 65, 68], [43, 59, 63, 65, 68], [48, 58, 62, 63, 67]],
         a1=[[(0, 67, 3), (3, 70, 3), (6, 72, 6), (14, 75, 2)], [(0, 74, 4), (6, 70, 2), (8, 65, 8)], [(4, 67, 2), (6, 70, 2), (8, 75, 3), (11, 74, 5)], [(0, 72, 4), (4, 70, 2), (6, 67, 10)]],
         a2=[[(2, 75, 2), (4, 79, 4), (8, 77, 2), (10, 75, 6)], [(0, 74, 3), (3, 77, 3), (6, 70, 10)], [(2, 72, 2), (4, 74, 2), (6, 75, 4), (12, 67, 4)], [(0, 68, 4), (4, 67, 2), (6, 65, 2), (8, 67, 8)]],
         b=[[(0, 68, 4), (4, 72, 4), (8, 79, 4), (12, 77, 4)], [(2, 77, 2), (4, 74, 2), (6, 72, 2), (8, 68, 8)], [(0, 71, 4), (4, 74, 4), (8, 75, 8)], [(2, 74, 2), (4, 72, 2), (6, 67, 10)]]),
]
# What each stretch of four bars has in it: chords, melody, drums (0 none, 1 half, 2 full), bass.
FORM = [("A", None, 0, 0), ("A", None, 2, 1), ("A", "a1", 2, 1), ("A", "a2", 2, 1), ("B", "b", 2, 1), ("B", None, 1, 1), ("A", "a1", 2, 1), ("A", None, 0, 1), ("B", "b", 2, 1), ("A", "a2", 2, 1), ("A", "a1", 1, 1), ("A", None, 0, 0)]


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def low(x, f, order=2):
    return sosfilt(butter(order, f, fs=SR, output="sos"), x)


def high(x, f, order=2):
    return sosfilt(butter(order, f, btype="high", fs=SR, output="sos"), x)


def band(x, a, b, order=2):
    return sosfilt(butter(order, [a, b], btype="band", fs=SR, output="sos"), x)


def ends(n, a=0.004, r=0.03):
    """Soft beginning and end, so that nothing clicks."""
    e = np.ones(n)
    k = min(n, int(a * SR))
    e[:k] = np.linspace(0, 1, k)
    k = min(n, int(r * SR))
    e[-k:] *= np.linspace(1, 0, k)
    return e


def keys(m, dur, v):
    """An electric piano: a sine bent by another one, and a small bell at the start."""
    n = int((dur + 0.5) * SR)
    t = np.arange(n) / SR
    f = hz(m) * (1 + rng.normal(0, 0.0006))
    bend = (0.9 * v + 0.25) * np.exp(-t * 3.2) + 0.12
    x = np.sin(2 * np.pi * f * t + bend * np.sin(2 * np.pi * f * t)) + 0.10 * v * np.sin(2 * np.pi * f * 7.02 * t) * np.exp(-t * 22) + 0.18 * np.sin(2 * np.pi * f * 2 * t) * np.exp(-t * 4)
    env = np.exp(-t * (0.75 + m / 90)) * ends(n, 0.005, 0.08)
    env *= np.where(t > dur, np.exp(-(t - dur) * 9), 1)
    return x * env * v


def vibes(m, dur, v):
    n = int((dur + 1.1) * SR)
    t = np.arange(n) / SR
    f = hz(m)
    x = np.sin(2 * np.pi * f * t) * np.exp(-t * 2.4) + 0.32 * np.sin(2 * np.pi * f * 3.98 * t) * np.exp(-t * 9) + 0.08 * np.sin(2 * np.pi * f * 9.9 * t) * np.exp(-t * 28)
    return x * (1 + 0.16 * np.sin(2 * np.pi * 4.6 * t)) * ends(n, 0.003, 0.2) * v


def string(m, dur, v):
    """A plucked string: noise going round in a loop that gets duller each time."""
    n = int((dur + 0.7) * SR)
    f = hz(m)
    p = SR / f - 0.5
    k = int(p)
    frac = p - k
    burst = np.zeros(n)
    burst[:k] = low(rng.uniform(-1, 1, k + 200), 2600)[200:]
    keep = 0.9965 if m > 70 else 0.998
    a = np.zeros(k + 3)
    a[0] = 1
    a[k] -= keep * 0.5 * (1 - frac)
    a[k + 1] -= keep * 0.5
    a[k + 2] -= keep * 0.5 * frac
    x = lfilter([1], a, burst)
    t = np.arange(n) / SR
    return low(x, 3400) * np.where(t > dur, np.exp(-(t - dur) * 7), 1) * ends(n, 0.001, 0.1) * v * 4.6


def flute(m, dur, v):
    n = int((dur + 0.25) * SR)
    t = np.arange(n) / SR
    f = hz(m)
    wob = 1 + 0.0035 * np.sin(2 * np.pi * 5.1 * t) * np.clip((t - 0.18) * 4, 0, 1)
    ph = 2 * np.pi * np.cumsum(f * wob) / SR
    x = np.sin(ph) + 0.22 * np.sin(2 * ph) + 0.10 * np.sin(3 * ph) + 0.05 * band(rng.normal(0, 1, n), f * 0.9, min(f * 3, 9000)) * 3
    env = np.minimum(1, t / 0.055) * np.where(t > dur * 0.92, np.exp(-(t - dur * 0.92) * 13), 1)
    return x * env * ends(n, 0.01, 0.05) * v * 0.62


def bass(m, dur, v):
    n = int((dur + 0.08) * SR)
    t = np.arange(n) / SR
    f = hz(m)
    x = np.sin(2 * np.pi * f * t) + 0.28 * np.sin(4 * np.pi * f * t) * np.exp(-t * 5) + 0.10 * np.sin(6 * np.pi * f * t) * np.exp(-t * 9)
    return np.tanh(1.3 * x * np.exp(-t * 1.5)) * ends(n, 0.007, 0.06) * v


def kick(v):
    t = np.arange(int(0.32 * SR)) / SR
    return (np.sin(2 * np.pi * (46 * t + 62 * 0.028 * (1 - np.exp(-t / 0.028)))) * np.exp(-t * 11) + 0.10 * low(rng.normal(0, 1, len(t)), 2500) * np.exp(-t * 180)) * ends(len(t), 0.001, 0.05) * v


def snare(v):
    t = np.arange(int(0.26 * SR)) / SR
    return (0.62 * band(rng.normal(0, 1, len(t)), 700, 5200) * np.exp(-t * 19) + 0.5 * np.sin(2 * np.pi * 186 * t) * np.exp(-t * 26)) * ends(len(t), 0.001, 0.04) * v


def rim(v):
    t = np.arange(int(0.09 * SR)) / SR
    return (np.sin(2 * np.pi * 820 * t) + 0.6 * np.sin(2 * np.pi * 1330 * t)) * np.exp(-t * 75) * ends(len(t), 0.0008, 0.02) * v


def hat(v, long=False):
    t = np.arange(int((0.22 if long else 0.07) * SR)) / SR
    return band(rng.normal(0, 1, len(t)), 5200, 11000) * np.exp(-t * (17 if long else 62)) * ends(len(t), 0.001, 0.02) * v


def room(x, seed):
    """A small, dark room: a cloud of noise that dies away."""
    r = np.random.default_rng(seed)
    n = int(1.5 * SR)
    t = np.arange(n) / SR
    tail = low(r.normal(0, 1, n), 2800) * np.exp(-t * 4.2) * np.clip(t / 0.012, 0, 1)
    size = len(x) + n
    f = 1 << int(np.ceil(np.log2(size)))
    return np.fft.irfft(np.fft.rfft(x, f) * np.fft.rfft(tail / np.sqrt((tail ** 2).sum()), f), f)[:len(x)]


def play(T):
    global rng
    rng = np.random.default_rng(T["seed"])
    step = 60 / T["bpm"] / 4
    bars = len(FORM) * 4
    total = int((bars * 16 * step + 3.5) * SR)
    S = {k: np.zeros(total) for k in ("keys", "lead", "bass", "kick", "snare", "hat")}
    LEAD = {"vibes": vibes, "string": string, "flute": flute}[T["lead"]]

    def when(bar, s):
        return (bar * 16 + s + (T["swing"] * 2 if int(s) % 2 else 0)) * step

    def put(name, at, x):
        i = max(0, int(at * SR))
        x = x[: total - i]
        S[name][i:i + len(x)] += x

    for part, (chords, tune, drums, low_) in enumerate(FORM):
        last = part == len(FORM) - 1
        for k in range(4):
            bar, chord = part * 4 + k, T[chords][k]
            nxt = T[chords][(k + 1) % 4][0]
            # Keys: a rolled chord, and a lighter one later in the bar.
            hits = [(0, 7.2, 0.62), (10 if k % 2 else 7, 5 if k % 2 else 8, 0.40)] if not (last and k == 3) else [(0, 16, 0.6)]
            for s, l, v in hits:
                for j, m in enumerate(chord[1:]):
                    put("keys", when(bar, s) + j * 0.013 + abs(rng.normal(0, 0.006)), keys(m, l * step, v * rng.uniform(0.85, 1.05)))
            if tune:
                for s, m, l in T[tune][k]:
                    put("lead", when(bar, s) + rng.normal(0.012, 0.006), LEAD(m, l * step * 0.95, rng.uniform(0.72, 0.95)))
            if low_:
                r = chord[0] - 12 if chord[0] > 47 else chord[0]
                walk = nxt - 12 if nxt > 47 else nxt
                for s, m, l, v in [(0, r, 5.4, 0.95), (7, r, 2.4, 0.62), (10, r + (12 if k % 2 else 7), 3, 0.66), (14, walk + (1 if walk <= r else -1), 1.8, 0.5)]:
                    put("bass", when(bar, s) + rng.normal(0.004, 0.003), bass(m, l * step, v))
            if drums:
                full = drums == 2
                fill = k == 3 and part % 2 == 1
                for s, v in [(0, 1), (7, 0.62), (10, 0.85)] if k % 2 == 0 else [(0, 1), (6, 0.5), (10, 0.8), (11, 0.45)]:
                    if full or s == 0:
                        put("kick", when(bar, s), kick(v * rng.uniform(0.94, 1.02)))
                for s, v in [(4, 0.9), (12, 0.95)] + ([(15, 0.35)] if fill else []) + ([(9, 0.16)] if k % 2 else []):
                    put("snare", when(bar, s) + 0.014, snare(v) if full else rim(v * 0.5))
                for s in range(0, 16, 2):
                    put("hat", when(bar, s) + rng.normal(0.004, 0.004), hat((0.55 if s % 4 else 0.36) * rng.uniform(0.75, 1.1), full and s == 14 and k == 1))
                if full:
                    for s in (3, 13):
                        if rng.random() < 0.45:
                            put("hat", when(bar, s), hat(0.20))
    t = np.arange(total) / SR
    # Everything steps back a little when the kick comes.
    push = np.minimum(1, lfilter([1], [1, -np.exp(-1 / (0.11 * SR))], np.abs(S["kick"])) * 0.02)
    duck = 1 - 0.34 * low(push, 18, 1)
    K = low(np.tanh(S["keys"] * 0.62), 3300) * duck
    L = low(S["lead"], 5600) * (1 - 0.10 * low(push, 18, 1))
    B = low(np.tanh(1.5 * S["bass"]), 900) * 0.62 * duck
    D = np.tanh(1.5 * (0.95 * S["kick"] + 0.42 * S["snare"])) * 0.72 + 0.34 * S["hat"]
    D = low(D, 8200)
    trem = 0.13 * np.sin(2 * np.pi * 0.9 * t)
    wetK, wetL = room(K, 1), room(L, 2)
    wetK2, wetL2 = room(K, 3), room(L, 4)
    left = K * (0.66 + trem) + 0.36 * L + 0.42 * B + 0.60 * D + 0.030 * wetK + 0.045 * wetL
    right = K * (0.66 - trem) + 0.28 * L + 0.42 * B + 0.60 * D + 0.030 * wetK2 + 0.045 * wetL2
    # Dust on the record and the breath of the tape.
    out = []
    for i, x in enumerate((left, right)):
        r = np.random.default_rng(T["seed"] * 10 + i)
        dust = np.zeros(total)
        at = r.integers(0, total, int(total / SR * 7))
        dust[at] = r.normal(0, 1, len(at)) * r.random(len(at)) ** 3
        x = x + 0.13 * band(np.clip(dust, -0.8, 0.8), 900, 5200) + 0.0016 * low(r.normal(0, 1, total), 5200)
        # The motor of the player is never quite steady.
        wow = t + 0.00055 * np.sin(2 * np.pi * 0.55 * t) + 0.00005 * np.sin(2 * np.pi * 6.3 * t)
        out.append(high(low(np.interp(wow, t, x), 7800), 32))
    y = np.stack(out)
    y /= np.sqrt((y ** 2).mean())
    y = np.tanh(y * 0.155 * 1.15) / 1.15
    fade = np.clip(t / 1.2, 0, 1) * np.clip((t[-1] - t) / 5.0, 0, 1)
    return y * fade, dict(keys=K, lead=L, bass=B, drums=D)


if __name__ == "__main__":
    folder = sys.argv[1]
    for i, T in enumerate(TRACKS):
        if len(sys.argv) > 2 and int(sys.argv[2]) != i + 1:
            continue
        y, parts = play(T)
        file = "%s/music%d" % (folder, i + 1)
        with wave.open(file + ".wav", "wb") as w:
            w.setnchannels(2), w.setsampwidth(2), w.setframerate(SR)
            w.writeframes((np.clip(y, -1, 1).T * 32000).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", file + ".wav", "-c:a", "libvorbis", "-q:a", "5", file + ".ogg"], check=True)
        print(T["name"], "%.0f s" % (y.shape[1] / SR), "peak %.2f" % np.abs(y).max(), "level %.3f" % np.sqrt((y ** 2).mean()), {k: round(float(np.sqrt((v ** 2).mean())), 3) for k, v in parts.items()})
