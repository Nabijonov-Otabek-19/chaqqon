#!/usr/bin/env python3
"""O'yin ovozlarini noldan sintez qiladi (hech qanday tayyor yozuvsiz).

Ishga tushirish: python3 tool/generate_audio.py
"""
import math
import os
import random
import struct
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")


def save(name, samples, peak=0.85):
    top = max(1e-6, max(abs(s) for s in samples))
    data = b"".join(struct.pack("<h", int(s / top * peak * 32767)) for s in samples)
    with wave.open(os.path.join(OUT, name), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data)


def tone(duration, freq, env, harmonics=((1, 1.0),)):
    out, phase = [], 0.0
    n = int(duration * RATE)
    for i in range(n):
        t = i / RATE
        phase += freq(t) / RATE
        out.append(env(t) * sum(a * math.sin(2 * math.pi * h * phase) for h, a in harmonics))
    return out


def noise(duration, env, smooth, rng):
    out, low = [], 0.0
    for i in range(int(duration * RATE)):
        t = i / RATE
        low += (rng.uniform(-1, 1) - low) * smooth(t)
        out.append(low * env(t))
    return out


def soften(samples, smooth):
    """Keskin yuqori tovushlarni oladi."""
    out, low = [], 0.0
    for s in samples:
        low += (s - low) * smooth
        out.append(low)
    return out


def mix(*tracks):
    out = [0.0] * max(len(t) for t in tracks)
    for track in tracks:
        for i, s in enumerate(track):
            out[i] += s
    return out


def pluck(freq, duration, rng, damping=0.994):
    """Karplus-Strong: dutorga o'xshash tor."""
    size = max(2, int(RATE / freq))
    buf = [rng.uniform(-1, 1) for _ in range(size)]
    buf = [(buf[i] + buf[i - 1]) / 2 for i in range(size)]
    out = []
    for i in range(int(duration * RATE)):
        j = i % size
        out.append(buf[j])
        buf[j] = damping * 0.5 * (buf[j] + buf[(j + 1) % size])
    fade = int(0.02 * RATE)
    for i in range(fade):
        out[-1 - i] *= i / fade
    return out


def effects():
    rng = random.Random(1)
    bell = ((1, 1.0), (2.76, 0.35), (5.4, 0.12))
    save("coin.wav", mix(
        tone(0.07, lambda t: 1180, lambda t: 0.6 * math.exp(-t * 18), bell),
        [0.0] * int(0.055 * RATE) + tone(0.24, lambda t: 1770, lambda t: math.exp(-t * 15), bell),
    ), 0.6)
    save("jump.wav", tone(0.24, lambda t: 260 + 1500 * t, lambda t: math.sin(math.pi * min(1, t / 0.24)) ** 0.7,
                          ((1, 1.0), (2, 0.25))), 0.55)
    save("slide.wav", noise(0.42, lambda t: min(1, t * 30) * math.exp(-t * 6), lambda t: 0.45 - 0.7 * t, rng), 0.5)
    # Eng ko'p eshitiladigan ovoz: yengil shamol, o'rtada sal ochilib, yana so'nadi.
    puff = lambda t: math.sin(math.pi * t / 0.16) ** 2
    save("swish.wav", soften(noise(0.16, puff, lambda t: 0.16 + 0.12 * puff(t), rng), 0.3), 0.4)
    save("land.wav", tone(0.14, lambda t: 130 - 380 * t, lambda t: math.exp(-t * 26)), 0.55)
    save("bump.wav", mix(
        tone(0.24, lambda t: 190 - 420 * t, lambda t: math.exp(-t * 15), ((1, 1.0), (2.3, 0.5))),
        noise(0.12, lambda t: math.exp(-t * 32), lambda t: 0.5, rng),
    ), 0.75)
    save("crash.wav", mix(
        tone(0.7, lambda t: max(48, 170 - 260 * t), lambda t: math.exp(-t * 6), ((1, 1.0), (1.7, 0.5))),
        noise(0.55, lambda t: 1.3 * math.exp(-t * 9), lambda t: 0.4, rng),
        [0.0] * int(0.09 * RATE) + tone(0.4, lambda t: 640 - 300 * t, lambda t: 0.3 * math.exp(-t * 9), bell),
    ), 0.9)

    # Mirshab hushtagi: titroqli ikki chiyillash.
    trill = lambda t: 2250 + 130 * math.sin(2 * math.pi * 27 * t)
    blast = lambda d: tone(d, trill, lambda t: min(1, t * 60, (d - t) * 40), ((1, 1.0), (2, 0.18)))
    save("whistle.wav", mix(blast(0.16), [0.0] * int(0.22 * RATE) + blast(0.42)), 0.5)


def music():
    """16 taktli o'z kuyimiz: dutor, bas va doira."""
    rng = random.Random(2024)
    beat = 60 / 116
    bars = 16
    total = int(bars * 4 * beat * RATE)
    out = [0.0] * total

    def put(at, samples, gain):
        start = int(at * beat * RATE)
        for i, s in enumerate(samples):
            out[(start + i) % total] += s * gain  # oxiri boshiga ulanadi

    # Re dan boshlangan, ikkinchi pog'onasi pasaygan sakkiz tovush.
    scale = [0, 1, 4, 5, 7, 8, 10, 12, 13, 16]
    hz = lambda step: 293.66 * 2 ** (scale[step] / 12)
    rhythm = [0, 0.75, 1.5, 2, 2.5, 3, 3.5]
    phrases = {
        "a": [0, 2, 3, 4, 3, 2, 1],
        "b": [4, 5, 4, 3, 2, 3, 2],
        "c": [4, 6, 7, 6, 5, 4, 3],
        "d": [3, 2, 1, 2, 1, 0, 0],
    }
    bass = {"a": 0, "b": 5, "c": 10, "d": 0}
    for bar, key in enumerate("abadabcdcbcdabad"):
        for i, (at, step) in enumerate(zip(rhythm, phrases[key])):
            put(bar * 4 + at, pluck(hz(step), 0.55, rng), 0.5 if i else 0.62)
            if bar >= 8 and i % 2 == 0:
                put(bar * 4 + at, pluck(hz(step) * 2, 0.35, rng, 0.988), 0.2)
        root = 73.42 * 2 ** (bass[key] / 12)
        for at in (0, 1.5, 2.5, 3):
            put(bar * 4 + at, tone(0.4, lambda t: root, lambda t: math.exp(-t * 7), ((1, 1.0), (2, 0.4), (3, 0.15))), 0.42)
        for at in (0, 1.5, 2):
            put(bar * 4 + at, tone(0.2, lambda t: 105 - 220 * t, lambda t: math.exp(-t * 19)), 0.6)
        for at in (0.5, 1, 1.75, 2.5, 3, 3.25, 3.5):
            put(bar * 4 + at, noise(0.06, lambda t: math.exp(-t * 62), lambda t: 0.8, rng), 0.2)
    save("music.wav", out, 0.7)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    effects()
    music()
