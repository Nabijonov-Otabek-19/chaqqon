#!/usr/bin/env python3
"""Reklama videosining ovozi: o'yin kuyining kino varianti va effektlar.

Hammasi noldan sintez qilinadi. Effektlar vaqti suratga olishda yozilgan
hodisalardan (promo_*.json) olinadi.

Ishga tushirish: soundtrack.py <json papkasi> <chiqish.wav>
"""
import glob
import json
import math
import os
import random
import struct
import sys
import wave

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import generate_audio as g

g.RATE = RATE = 44100
BEAT = 60 / 116
BAR = BEAT * 4
BARS = 16
TOTAL = int((BARS * BAR + 0.02) * RATE)
rng = random.Random(7)

# Har kanal alohida, reverb faqat "zal" ga yuborilgan ulushga qo'yiladi.
left, right, hall = [0.0] * TOTAL, [0.0] * TOTAL, [0.0] * TOTAL


def put(at, samples, gain=1.0, pan=0.0, room=0.15):
    """[at] soniyaga qo'yadi. [pan]: -1 chap, 1 o'ng."""
    start = int(at * RATE)
    a, b = gain * math.cos((pan + 1) * math.pi / 4) * 1.2, gain * math.sin((pan + 1) * math.pi / 4) * 1.2
    for i, s in enumerate(samples):
        j = start + i
        if 0 <= j < TOTAL:
            left[j] += s * a
            right[j] += s * b
            hall[j] += s * gain * room


HZ = lambda semis: 293.66 * 2 ** (semis / 12)
SCALE = [0, 1, 4, 5, 7, 8, 10, 12, 13, 16]
note = lambda step: HZ(SCALE[step])
_plucks = {}


def pluck(freq, duration, damping=0.996):
    key = (round(freq, 2), duration, damping)
    if key not in _plucks:
        samples = g.soften(g.pluck(freq, duration, rng, damping), 0.55)
        top = max(abs(s) for s in samples)
        _plucks[key] = [s / top for s in samples]
    return _plucks[key]


def bass(freq, duration=0.42):
    return g.tone(duration, lambda t: freq, lambda t: min(1, t * 200) * math.exp(-t * 6), ((1, 1.0), (2, 0.45), (3, 0.18)))


KICK = g.tone(0.32, lambda t: 48 + 90 * math.exp(-t * 30), lambda t: math.exp(-t * 11))
TOK = g.noise(0.07, lambda t: math.exp(-t * 60), lambda t: 0.5, rng)
CLAP = g.noise(0.16, lambda t: math.exp(-t * 26), lambda t: 0.35, rng)
BOOM = g.mix(
    g.tone(1.5, lambda t: 34 + 62 * math.exp(-t * 9), lambda t: math.exp(-t * 2.6), ((1, 1.0), (2, 0.25))),
    g.noise(0.7, lambda t: 0.9 * math.exp(-t * 8), lambda t: 0.12, rng),
)


def strings(freq, duration, attack=0.5):
    """Uzun, sekin ochiladigan tovush: bir-biriga yaqin uch ovoz."""
    out = [0.0] * int(duration * RATE)
    for detune in (0.996, 1.0, 1.0045):
        voice = g.tone(
            duration, lambda t: freq * detune * (1 + 0.003 * math.sin(2 * math.pi * 5 * t)),
            lambda t: min(1, t / attack, (duration - t) / 0.25),
            ((1, 1.0), (2, 0.5), (3, 0.33), (4, 0.2), (5, 0.12)),
        )
        for i, s in enumerate(voice):
            out[i] += s / 5
    return out


def riser(duration):
    return g.noise(duration, lambda t: (t / duration) ** 2.4, lambda t: 0.02 + 0.4 * (t / duration) ** 2, rng)


def theme(first, count, full=True):
    """O'yin kuyi: dutor, bas va doira."""
    rhythm = [0, 0.75, 1.5, 2, 2.5, 3, 3.5]
    phrases = {"a": [0, 2, 3, 4, 3, 2, 1], "b": [4, 5, 4, 3, 2, 3, 2], "c": [4, 6, 7, 6, 5, 4, 3], "d": [3, 2, 1, 2, 1, 0, 0]}
    roots = {"a": 0, "b": 5, "c": 10, "d": 0}
    for i in range(count):
        key = "abacbcad"[i % 8]
        at = (first + i) * BAR
        for n, (when, step) in enumerate(zip(rhythm, phrases[key])):
            put(at + when * BEAT, pluck(note(step), 0.5), 0.34 if n else 0.42, -0.25, 0.25)
            put(at + when * BEAT, pluck(note(step) * 2, 0.4, 0.992), 0.17, 0.35, 0.3)
        root = 73.42 * 2 ** (roots[key] / 12)
        for when in (0, 0.5, 1.5, 2, 2.5, 3, 3.5):
            put(at + when * BEAT, bass(root), 0.3, 0, 0.02)
        for when in (0, 1, 2, 3):
            put(at + when * BEAT, KICK, 0.62, 0, 0.05)
        for when in (1, 3):
            put(at + when * BEAT, CLAP, 0.34, 0.1, 0.35)
        for when in (0.5, 0.75, 1.5, 1.75, 2.5, 2.75, 3.25, 3.5, 3.75):
            put(at + when * BEAT, TOK, 0.2, 0.45 if when % 1 == 0.5 else -0.4, 0.15)
        if full:
            for semis in (0, 7, 12):
                put(at, strings(root * 2 * 2 ** (semis / 12), BAR, 0.05), 0.075, (semis - 6) / 14, 0.4)


def score():
    # Kirish: keng gumburlash ustida siyrak dutor.
    for semis, pan in ((0, -0.4), (7, 0.4), (12, 0)):
        put(0, strings(73.42 * 2 ** (semis / 12), BAR * 4 + 0.3, 2.6), 0.05, pan, 0.4)
    put(0, g.noise(BAR * 2, lambda t: 0.5 + 0.3 * math.sin(t * 1.3), lambda t: 0.03, rng), 0.25, 0, 0.1)
    for when, step in ((1, 4), (2, 5), (3, 4), (4.5, 3), (5, 2), (6, 1), (7, 0)):
        put(when * BEAT, pluck(note(step), 1.4, 0.998), 0.34, -0.15, 0.7)
    # Olma: oyoq uchida yurgandek.
    for i, step in enumerate((0, 2, 0, 3, 0, 2, 1, 0, 0, 2, 0, 3, 4, 3, 2, 1)):
        put(2 * BAR + i * BEAT / 2, pluck(note(step), 0.22, 0.985), 0.3 if i % 2 == 0 else 0.2, 0.3 if i % 2 else -0.3, 0.3)
        if i % 4 == 0:
            put(2 * BAR + i * BEAT / 2, bass(73.42, 0.3), 0.26, 0, 0.1)
    # Mirshab: zarbalar kuchayadi, keyin bir lahza jimlik.
    for when in (0, 2):
        put(4 * BAR + when * BEAT, BOOM, 0.6 + when * 0.1, 0, 0.4)
    put(4 * BAR, strings(69.3, BEAT * 3.4, 0.05), 0.24, 0, 0.5)
    for i in range(12):
        put(4 * BAR + (0.5 + i * 0.25) * BEAT, TOK, 0.12 + i * 0.03, 0.3 if i % 2 else -0.3, 0.2)
    put(4 * BAR + BEAT * 0.5, riser(BEAT * 3), 0.32, 0, 0.2)

    # Quvish.
    put(5 * BAR, BOOM, 0.95, 0, 0.5)
    theme(5, 8)
    for at in (10, 11, 12):
        put(at * BAR, BOOM, 0.55, 0, 0.4)
    put(9.5 * BAR, riser(BAR / 2), 0.2, 0, 0.2)
    put(12.25 * BAR, riser(BAR * 0.75), 0.24, 0, 0.2)

    # Qoqilish: kuy to'xtaydi, yurak urishi qoladi.
    fall = 13 * BAR
    put(fall, KICK, 0.6)
    for when in (1.5, 1.75, 2.25, 2.5, 3.0, 3.25):
        put(fall + when * BEAT, KICK, 0.75, 0, 0.3)
    for semis in (0, 1, 6):
        put(fall + BEAT, strings(146.83 * 2 ** (semis / 12), BEAT * 2.5, 0.8), 0.12, (semis - 3) / 5, 0.5)
    put(fall + BEAT, riser(BEAT * 2.5), 0.3, 0, 0.3)

    # Nom: katta zarba va kuyning yakuni.
    end = 14 * BAR
    put(end, BOOM, 1.0, 0, 0.6)
    for semis, pan in ((0, 0), (7, -0.5), (12, 0.5), (16, 0.2), (19, -0.2)):
        put(end, strings(73.42 * 2 ** (semis / 12), BAR * 1.9, 0.04), 0.12, pan, 0.5)
    for when, step in ((0, 0), (0.75, 2), (1.5, 3), (2, 4), (2.5, 6), (3, 7), (4, 7), (4.75, 6), (5.5, 4), (6, 7)):
        long = when in (3, 6)
        put(end + when * BEAT, pluck(note(step), 1.6 if long else 0.6, 0.998 if long else 0.996), 0.4, -0.2, 0.5)
        put(end + when * BEAT, pluck(note(step) * 2, 0.8, 0.995), 0.18, 0.35, 0.5)
    for when in (0, 1, 2, 3, 4, 6):
        put(end + when * BEAT, KICK, 0.5, 0, 0.1)
    for when in (1, 3):
        put(end + when * BEAT, CLAP, 0.28, 0, 0.4)


def game_sound(name):
    """O'yinning o'z ovozi, ikki barobar chastotaga o'tkazilgan."""
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio", name + ".wav")
    with wave.open(path) as f:
        n = f.getnframes()
        data = [s / 32768 for s in struct.unpack("<%dh" % n, f.readframes(n))]
        assert f.getframerate() * 2 == RATE
    out = []
    for a, b in zip(data, data[1:] + [0.0]):
        out += [a, (a + b) / 2]
    return out


def repitch(samples, by):
    return [samples[int(i * by)] for i in range(int(len(samples) / by))]


def effects(folder):
    sounds = {
        "coin": ("coin", 0.3), "jump": ("jump", 0.32), "slide": ("slide", 0.6), "laneChange": ("swish", 0.8),
        "land": ("land", 0.6), "stumble": ("bump", 0.95),
    }
    loaded = {event: game_sound(name) for event, (name, _) in sounds.items()}
    streak, last = 0, -9.0
    found = []
    for path in sorted(glob.glob(os.path.join(folder, "promo_*.json"))):
        found += json.load(open(path))["events"]
    for event in found:
        at, name = event["t"], event["e"]
        if name not in loaded:
            continue
        samples = loaded[name]
        if name == "coin":
            streak = min(streak + 1, 10) if at - last < 0.5 else 0
            last = at
            samples = repitch(samples, 1 + streak * 0.035)
        put(at, samples, sounds[name][1], 0, 0.2)

    whistle = game_sound("whistle")
    put(4 * BAR + 2 * BEAT, whistle, 0.42, 0, 0.35)
    put(5 * BAR + 2 * BEAT, whistle, 0.2, 0.4, 0.3)
    put(13 * BAR + 1 * BEAT, whistle, 0.3, 0.4, 0.4)

    # Olmani tishlash (snack_act.dart dagi vaqtlar, sahna 0.5 s dan boshlanadi).
    for bite in (2.25, 3.05, 3.85):
        at = 2 * BAR + bite - 0.5
        for i in range(5):
            put(at + i * 0.018 + rng.uniform(0, 0.008), g.noise(0.05, lambda t: math.exp(-t * 85), lambda t: 0.6, rng), 0.5 - i * 0.07, 0, 0.1)

    # Ot tuyoqlari: arava yaqinlashganda kuchayadi, keyin o'tib ketadi.
    hoof = g.mix(
        g.tone(0.07, lambda t: 620 - 2400 * t, lambda t: math.exp(-t * 70), ((1, 1.0), (1.8, 0.5))),
        g.noise(0.04, lambda t: math.exp(-t * 120), lambda t: 0.5, rng),
    )
    at, i = 0.0, 0
    while at < BAR:
        k = at / BAR
        put(8 * BAR + at, hoof, 0.1 + 0.42 * math.exp(-((k - 0.72) / 0.25) ** 2), -0.6 * k, 0.2)
        at += (0.085, 0.085, 0.16)[i % 3]
        i += 1
    # Kesimlardagi "vish".
    for bar_at in (5, 6, 7, 8, 9, 10, 10.5, 11, 11.25, 11.5, 12):
        put(bar_at * BAR - 0.16, g.noise(0.3, lambda t: math.sin(math.pi * t / 0.3) ** 2, lambda t: 0.1 + 0.6 * t, rng), 0.55, 0, 0.2)


def reverb():
    """To'rtta taroqli filtr: keng, toshli hovli."""
    for delay_l, delay_r, keep in ((1557, 1617, 0.78), (1277, 1356, 0.8), (1422, 1491, 0.79), (1188, 1116, 0.81)):
        for channel, size in ((left, delay_l * 2), (right, delay_r * 2)):
            line, low, j = [0.0] * size, 0.0, 0
            for i in range(TOTAL):
                wet = line[j]
                low += (wet - low) * 0.45
                line[j] = hall[i] + low * keep
                channel[i] += wet * 0.3
                j = j + 1 if j + 1 < size else 0


def main(folder, out):
    score()
    effects(folder)
    reverb()
    # Zarba oldidan to'liq jimlik: aks-sado ham o'chadi.
    for bars in (5, 14):
        end = int(bars * BAR * RATE)
        start = end - int(BEAT * 0.5 * RATE)
        for i in range(start, end - int(0.17 * RATE) if bars == 5 else end):
            fade = max(0.0, 1 - (i - start) / (0.03 * RATE))
            left[i] *= fade
            right[i] *= fade
    fade_from = TOTAL - int(0.7 * RATE)
    top = max(max(map(abs, left)), max(map(abs, right)))
    drive = 1.9 / top * 1.25
    data = bytearray()
    for i in range(TOTAL):
        fade = 1 if i < fade_from else (TOTAL - i) / (TOTAL - fade_from)
        for s in (left[i], right[i]):
            data += struct.pack("<h", int(math.tanh(s * drive) * 0.89 * fade * 32767))
    with wave.open(out, "wb") as f:
        f.setnchannels(2)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(bytes(data))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
