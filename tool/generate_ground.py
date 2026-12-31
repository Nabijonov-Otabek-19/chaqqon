"""Yer teksturalarini noldan yaratadi: qum, qor va maysa.

    python3 tool/generate_ground.py

Natija: assets/textures/ ichida har biriga rang va relyef xaritasi (_normal).
Rasm chetlari tutashadi, shuning uchun yo'l bo'ylab chok ko'rinmaydi.
"""

import math
import random
import struct
import zlib
from pathlib import Path

SIZE = 512
OUT = Path(__file__).resolve().parent.parent / "assets" / "textures"
rng = random.Random(11)


def noise(cells):
    """Takrorlanuvchi silliq shovqin, qiymati -1 dan 1 gacha."""
    grid = [[rng.uniform(-1, 1) for _ in range(cells)] for _ in range(cells)]
    weights = []
    for i in range(SIZE):
        t = i * cells / SIZE
        a = int(t)
        f = t - a
        weights.append((a % cells, (a + 1) % cells, f * f * (3 - 2 * f)))
    rows = []
    for ya, yb, fy in weights:
        top, bottom = grid[ya], grid[yb]
        mixed = [p + (q - p) * fy for p, q in zip(top, bottom)]
        rows.append([mixed[a] + (mixed[b] - mixed[a]) * f for a, b, f in weights])
    return rows


def write_png(path, pixels):
    raw = b"".join(
        b"\0" + bytes(pixels[y * SIZE * 3 : (y + 1) * SIZE * 3]) for y in range(SIZE)
    )

    def chunk(tag, data):
        body = tag + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))

    path.write_bytes(
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(raw, 9))
        + chunk(b"IEND", b"")
    )


def sand():
    broad, warp, warp2 = noise(4), noise(5), noise(11)
    lumps, fine, patches = noise(24), noise(70), noise(7)
    grain = [[rng.gauss(0, 1) for _ in range(SIZE)] for _ in range(SIZE)]

    height = [[0.0] * SIZE for _ in range(SIZE)]
    ripple = [[0.0] * SIZE for _ in range(SIZE)]
    tau = 2 * math.pi
    for y in range(SIZE):
        for x in range(SIZE):
            # Shamol to'lqinlari: yo'lga ko'ndalang, notekis va uzuq-uzuq.
            phase = tau * (13 * y + 3 * x) / SIZE
            phase += warp[y][x] * 3.4 + warp2[y][x] * 1.3
            wave = math.sin(phase)
            wave = wave * 0.75 + 0.25 * math.sin(2 * phase + 0.9)
            strength = min(1.0, max(0.12, 0.55 + patches[y][x] * 0.95))
            ripple[y][x] = wave * strength
            height[y][x] = (
                wave * strength * 1.5
                + broad[y][x] * 2.2
                + lumps[y][x] * 0.9
                + fine[y][x] * 0.42
                + grain[y][x] * 0.16
            )

    # Mayda toshchalar: balandlik va rangga qo'shiladi.
    tint = [[None] * SIZE for _ in range(SIZE)]
    stones = [(186, 156, 118), (206, 180, 142), (166, 136, 102), (226, 206, 174)]
    for _ in range(150):
        cx, cy = rng.randrange(SIZE), rng.randrange(SIZE)
        rx, ry = rng.uniform(1.3, 3.4), rng.uniform(1.3, 3.0)
        color = rng.choice(stones)
        for dy in range(-4, 5):
            for dx in range(-4, 5):
                d = (dx / rx) ** 2 + (dy / ry) ** 2
                if d >= 1:
                    continue
                px, py = (cx + dx) % SIZE, (cy + dy) % SIZE
                height[py][px] += 1.5 * math.sqrt(1 - d)
                tint[py][px] = color

    def shade(x, y):
        light = (
            1
            + ripple[y][x] * 0.045
            + broad[y][x] * 0.035
            + lumps[y][x] * 0.03
            + grain[y][x] * 0.032
        )
        r, g, b = tint[y][x] or (232, 203, 156)
        # Soyadagi qum biroz iliqroq tusga kiradi.
        return r * light, g * light, b * light / (1 - ripple[y][x] * 0.02)

    save("sand", height, shade, 2.6)


def snow():
    """Yumshoq do'ngliklar, mayda kristallar va yaltiroq uchqunlar."""
    broad, soft, lumps, fine = noise(5), noise(13), noise(34), noise(90)
    grain = [[rng.gauss(0, 1) for _ in range(SIZE)] for _ in range(SIZE)]
    height = [
        [
            broad[y][x] * 3.2
            + soft[y][x] * 2.2
            + lumps[y][x] * 0.9
            + fine[y][x] * 0.3
            + grain[y][x] * 0.1
            for x in range(SIZE)
        ]
        for y in range(SIZE)
    ]
    sparkle = {(rng.randrange(SIZE), rng.randrange(SIZE)) for _ in range(900)}

    def shade(x, y):
        if (x, y) in sparkle:
            return 255, 255, 255
        light = 1 + soft[y][x] * 0.022 + lumps[y][x] * 0.018 + grain[y][x] * 0.01
        return 233 * light, 239 * light, 247 * light

    save("snow", height, shade, 3.0)


def grass():
    """Bir-birining ustiga tushgan maysa barglari."""
    broad, patches = noise(5), noise(12)
    height = [[broad[y][x] * 1.2 for x in range(SIZE)] for y in range(SIZE)]
    tint = [[(70, 104, 38)] * SIZE for _ in range(SIZE)]
    greens = [(104, 150, 52), (126, 172, 62), (88, 134, 46), (148, 186, 78), (112, 158, 66)]
    for i in range(17000):
        x, y = rng.uniform(0, SIZE), rng.uniform(0, SIZE)
        angle = rng.gauss(-math.pi / 2, 0.75)
        bend = rng.uniform(-0.09, 0.09)
        length = rng.randrange(9, 22)
        base = rng.choice(greens)
        top = 1.2 + 2.2 * i / 17000
        for step in range(length):
            t = step / length
            for side in (0, 1):
                px = int(x + side) % SIZE
                py = int(y) % SIZE
                level = top * (0.35 + 0.65 * t) - side * 0.5
                if level + broad[py][px] * 1.2 < height[py][px] - 0.4:
                    continue
                height[py][px] = level + broad[py][px] * 1.2
                light = 0.66 + 0.42 * t - side * 0.08
                tint[py][px] = tuple(c * light for c in base)
            x += math.cos(angle)
            y += math.sin(angle)
            angle += bend

    def shade(x, y):
        light = 1 + patches[y][x] * 0.1
        r, g, b = tint[y][x]
        return r * light * (1 + broad[y][x] * 0.06), g * light, b * light

    save("grass", height, shade, 3.4)


def save(name, height, shade, flatness):
    """Rang va undan hisoblangan relyef xaritasini yozadi."""
    color = bytearray(SIZE * SIZE * 3)
    normal = bytearray(SIZE * SIZE * 3)
    for y in range(SIZE):
        up, down = height[y - 1], height[(y + 1) % SIZE]
        row = height[y]
        for x in range(SIZE):
            i = (y * SIZE + x) * 3
            for c, v in enumerate(shade(x, y)):
                color[i + c] = max(0, min(255, round(v)))
            nx = row[x - 1] - row[(x + 1) % SIZE]
            ny = up[x] - down[x]
            length = math.sqrt(nx * nx + ny * ny + flatness * flatness)
            for c, v in enumerate((nx, ny, flatness)):
                normal[i + c] = round((v / length * 0.5 + 0.5) * 255)

    OUT.mkdir(parents=True, exist_ok=True)
    write_png(OUT / f"{name}.png", color)
    write_png(OUT / f"{name}_normal.png", normal)


if __name__ == "__main__":
    sand()
    snow()
    grass()
