"""The Lantern pixel Scenes of the Fortuitous Encounters and the Treasure Pavilion (GDD 14af).

Drawn with the toolkit in tools/lantern_places.py. Text sits over the middle of these Scenes, so
what tells the place apart is kept at the top and either side of the middle, and still shows in a
tall crop.
"""
import math
import random

from PIL import Image, ImageDraw

from lantern_places import (BAYER, H, INK, MID, W, bands, dark, disc, ground, haze, lantern, light_pool, lit, mix,
                            pillar, pine, profile, rgb, ridge, rock, roof, scatter, specks)


def flagstones(d, hz, line, high, cols=(18, 86), start=4.0, grow=1.38, slip=0):
    """Paving in perspective toward (MID, hz)."""
    near, far = cols[1], cols[0]
    for k in range(-15, 16):
        d.line([(MID + k * far, hz), (MID + k * near, H)], fill=rgb(line))
    y, gap = hz + 2.0, start
    while y < H:
        d.line([(0, y), (W, y)], fill=rgb(line))
        d.line([(0, y + 1), (W, y + 1)], fill=rgb(high))
        y += gap
        gap *= grow


def blocks(d, box, color, seed, size=(34, 17)):
    """A wall of dressed stone, each block a little different."""
    rng = random.Random(seed)
    x0, y0, x1, y1 = box
    for row, y in enumerate(range(y0, y1, size[1])):
        for x in range(x0 - (row % 2) * size[0] // 2, x1, size[0]):
            a, b, c, e = max(x0, x), y, min(x1, x + size[0]), min(y1, y + size[1])
            if c - a < 3 or e - b < 3:
                continue
            tone = mix(rgb(color), INK, rng.uniform(0, 0.16))
            d.rectangle((a, b, c, e), fill=tone)
            d.line([(a + 1, b + 1), (c - 1, b + 1)], fill=lit(tone, "fff0d0", 0.1))
            d.line([(a, e), (c, e)], fill=dark(tone, 0.4))
            d.line([(c, b), (c, e)], fill=dark(tone, 0.4))


def flame(d, x, y, size, colors):
    """A small fire standing on y: three tongues, hot at the heart."""
    for k, c in enumerate(colors):
        s = size * (1 - k * 0.3)
        d.polygon([(x - s * 0.55, y), (x - s * 0.62, y - s * 0.55), (x - s * 0.3, y - s * 0.95), (x - s * 0.12, y - s * 0.7), (x + s * 0.1, y - s * 1.5),
                   (x + s * 0.34, y - s * 0.8), (x + s * 0.6, y - s * 0.9), (x + s * 0.55, y)], fill=rgb(c))


def jar(d, x, y, r, color, glow):
    c = rgb(color)
    d.ellipse((x - r, y - r * 1.9, x + r, y), fill=c)
    d.ellipse((x - r * 0.75, y - r * 1.7, x - r * 0.1, y - r * 0.6), fill=lit(c, glow, 0.3))
    d.rectangle((x - r * 0.5, y - r * 2.3, x + r * 0.5, y - r * 1.75), fill=dark(c, 0.2))
    d.rectangle((x - r * 0.65, y - r * 2.4, x + r * 0.65, y - r * 2.15), fill=lit(c, glow, 0.2))


def scroll(d, x, y, w, paper, cap):
    """A rolled scroll lying flat, end caps showing."""
    d.rectangle((x, y - 4, x + w, y), fill=rgb(paper))
    d.line([(x, y), (x + w, y)], fill=dark(paper, 0.35))
    d.rectangle((x - 2, y - 4, x, y), fill=rgb(cap))
    d.rectangle((x + w, y - 4, x + w + 2, y), fill=rgb(cap))


def candle(img, x, y, h, wax="efe2c4", glow="ffcf7a"):
    light_pool(img, x, y - h - 3, 34, 28, glow, 0.4, 0.24)
    d = ImageDraw.Draw(img)
    d.rectangle((x - 2, y - h, x + 2, y), fill=rgb(wax))
    d.rectangle((x + 1, y - h, x + 2, y), fill=dark(wax, 0.25))
    d.polygon([(x - 2, y - h - 1), (x, y - h - 8), (x + 2, y - h - 1)], fill=rgb("ffb347"))
    d.line([(x, y - h - 4), (x, y - h - 1)], fill=rgb("fff6cf"))


# MARK: Hermit's Gift

def hermits_gift():
    """Inside a cave mouth at dusk: a fire, the hermit, and two heaps of junk."""
    img, hz = Image.new("RGB", (W, H)), 214
    bands(img, ("4f4a86", "87679c", "d18f92", "f4c592"), 0, hz)
    disc(img, 404, 132, 22, "fff0c8", 0.5)
    ridge(img, profile(51, 0.55, 128, 188), hz, "8a6a94", "ffd9ac")
    ridge(img, profile(54, 0.52, 162, 206), hz, "5f4d7c", "e0a894")
    haze(img, "e8ac94", 168, 216, 0.8, 0.5)
    d = ImageDraw.Draw(img)
    rng = random.Random(3)
    for x in range(120, 560, 21):
        pine(d, rng, x, hz + 3, rng.uniform(18, 34), "4a4668", "f0b89a", "3a3250")
    # The cave: everything outside a ragged arch, in three depths of rock.
    for (rx, ry), color, seed in (((268, 208), "6a5262", 1), ((282, 219), "524052", 2), ((298, 232), "3b2f43", 3)):
        noise = profile(60 + seed, 0.6, -9, 9)
        px = img.load()
        c = rgb(color)
        for x in range(W):
            u = min(1, abs(x - MID + 8) / rx)
            top = hz + 26 - ry * math.sqrt(1 - u * u) + noise[x]
            for y in range(0, int(min(top, hz + 40)) if u < 1 else hz + 40):
                facet = math.sin(x / 17 + seed * 2 + y / 41) + math.sin(y / 13 + x / 37)
                px[x, y] = dark(c, 0.22) if facet > 0.75 else lit(c, "ff9a54", 0.18) if top - y < 5 else c
    ground(img, hz, ("8c6a5c", "765650", "5b4448", "3d3140"), None, seed=8)
    light_pool(img, MID, 282, 270, 92, "ffb765", 0.6, 0.24)
    for r, x, y, u in scatter(hz + 8, 200, 5):
        w = 1 + 4 * u * r.random()
        d.ellipse((x - w, y - w * 0.4, x + w, y + w * 0.4), fill=dark("6a5050", 0.25) if r.random() < 0.6 else rgb("b48a6a"))
    # Stalactites hung with charms.
    for x, w, h in ((40, 24, 104), (92, 16, 70), (140, 12, 46), (206, 9, 34), (452, 9, 36), (508, 14, 58), (560, 18, 78), (612, 26, 116)):
        d.polygon([(x - w, 0), (x + w, 0), (x + w * 0.2, h), (x - w * 0.1, h + 5)], fill=rgb("33293c"))
        d.polygon([(x - w, 0), (x - w * 0.2, 0), (x - w * 0.1, h + 5)], fill=rgb("5a4455"))
    for x, l in ((178, 58), (236, 44), (430, 46), (486, 62)):
        d.line([(x, 20), (x, l + 28)], fill=rgb("2a2233"))
        d.rectangle((x - 4, l + 28, x + 4, l + 46), fill=rgb("e8c878"))
        d.line([(x - 2, l + 33), (x + 2, l + 33)], fill=rgb("b8443c"))
        d.line([(x, l + 31), (x, l + 43)], fill=rgb("b8443c"))
    # The fire and its pot.
    light_pool(img, MID, 262, 110, 74, "ffcf7a", 0.6, 0.26)
    for a in (-16, -8, 8, 16):
        d.line([(MID - a, 284), (MID + a, 276)], fill=rgb("4b2f2c"), width=5)
    flame(d, MID, 280, 22, ("e8542c", "ff9c3a", "ffe58a"))
    for s in (-1, 1):
        d.line([(MID + s * 30, 286), (MID, 226)], fill=rgb("3a2a30"), width=3)
    d.line([(MID, 226), (MID, 240)], fill=rgb("2a2230"))
    d.ellipse((MID - 13, 238, MID + 13, 258), fill=rgb("2f2a38"))
    d.rectangle((MID - 15, 238, MID + 15, 242), fill=rgb("4d4456"))
    # The hermit, on a mat, holding something out.
    x, y = 196, 298
    d.ellipse((x - 42, y - 9, x + 42, y + 8), fill=rgb("8a6a44"))
    d.ellipse((x - 38, y - 8, x + 38, y + 4), fill=rgb("a9854f"))
    d.polygon([(x - 32, y), (x - 23, y - 34), (x - 8, y - 50), (x + 11, y - 50), (x + 23, y - 32), (x + 33, y)], fill=rgb("5d6b62"))
    d.polygon([(x + 2, y), (x + 5, y - 48), (x + 11, y - 50), (x + 23, y - 32), (x + 33, y)], fill=rgb("8d9378"))
    d.polygon([(x - 30, y - 1), (x + 31, y - 1), (x + 20, y - 13), (x - 20, y - 13)], fill=rgb("4a564f"))
    d.polygon([(x + 12, y - 38), (x + 40, y - 30), (x + 40, y - 24), (x + 10, y - 25)], fill=rgb("79826b"))
    d.rectangle((x + 40, y - 31, x + 46, y - 25), fill=rgb("e5b48c"))
    d.ellipse((x + 43, y - 43, x + 54, y - 32), fill=rgb("7ef0c0"))
    light_pool(img, x + 48, y - 37, 24, 20, "9affd0", 0.5, 0.25)
    d.ellipse((x - 10, y - 71, x + 13, y - 47), fill=rgb("e5b48c"))
    d.polygon([(x - 7, y - 57), (x + 14, y - 57), (x + 9, y - 34), (x + 4, y - 26), (x - 2, y - 38)], fill=rgb("e9e4dc"))
    d.rectangle((x + 5, y - 63, x + 7, y - 61), fill=rgb("2a2230"))
    d.polygon([(x - 27, y - 62), (x + 1, y - 84), (x + 30, y - 62), (x + 14, y - 66), (x - 10, y - 66)], fill=rgb("c79a4e"))
    d.polygon([(x + 1, y - 84), (x + 30, y - 62), (x + 14, y - 66)], fill=rgb("e6bd6c"))
    # Heaps of junk on both sides.
    for cx, side in ((92, 1), (512, -1)):
        for k in range(26):
            dx = rng.uniform(-50, 50)
            top = 322 - (1 - abs(dx) / 56) * rng.uniform(10, 52)
            c = rgb(rng.choice(("7a5638", "9a7042", "6b6478", "8a8494", "a8522f", "4f6a66")))
            w = rng.uniform(6, 14)
            d.rectangle((cx + dx - w, top, cx + dx + w, 326), fill=dark(c, 0.15))
            d.rectangle((cx + dx - w, top, cx + dx + w, top + 3), fill=lit(c, "ffb765", 0.4))
        for k in range(4):
            jar(d, cx + rng.uniform(-46, 46), 330 + rng.uniform(-2, 8), rng.uniform(7, 12), rng.choice(("5f7f86", "a8623c", "806a9a")), "ffcf8a")
        for k in range(4):  # blades and staves stuck in the pile
            bx = cx + rng.uniform(-36, 36)
            tx = bx + rng.uniform(-18, 18)
            d.line([(bx, 304), (tx, 236 + k * 6)], fill=rgb("cfd3de") if k % 2 else rgb("8a5c34"), width=3)
            d.line([(bx - 6, 286), (bx + 6, 284)], fill=rgb("d9a44c"), width=2) if k % 2 else None
    for x, y, r in ((30, 366, 24), (606, 370, 28), (560, 352, 12), (150, 372, 10)):
        rock(d, x, y, r, "5a4858", "ffb068")
    specks(img, ("ffcf7a", "ff9a3c"), 40, (MID - 130, 130, MID + 130, 262), 5, glow=True)
    return img


# MARK: Spirit Spring

def spirit_spring():
    """Warm terraced pools under a small waterfall, steaming with qi."""
    img, hz = Image.new("RGB", (W, H)), 200
    bands(img, ("173a56", "23607a", "4a9698", "a6dcc0"), 0, hz)
    disc(img, 470, 52, 20, "f4ffe6", 0.45)
    specks(img, ("cdf5ea", "9adfd8"), 60, (0, 0, W, 90), 3)
    ridge(img, profile(71, 0.55, 74, 150), hz, "2f6f84", "bff0dc")
    haze(img, "bff0dc", 110, 170, 1.1, 0.5)
    d = ImageDraw.Draw(img)
    rng = random.Random(8)
    # The rock face the water wells out of, stepped like a stair.
    steps = ((84, 128, "3f6470"), (112, 176, "375866"), (146, 232, "2f4c5c"), (182, 306, "284153"))
    for top, half, color in steps:
        c = rgb(color)
        edge = profile(top, 0.6, -6, 6)
        for x in range(MID - half, min(W, MID + half)):
            y = top + edge[x] + 26 * (abs(x - MID) / half) ** 4
            d.line([(x, y), (x, hz + 40)], fill=dark(c, 0.25) if math.sin(x / 13 + top) > 0.55 else c)
            d.line([(x, y), (x, y + 3)], fill=rgb("5fa06a") if math.sin(x / 7 + top) > -0.3 else rgb("7fc07a"))
    # Falls between the steps.
    for x, w, y0, y1 in ((MID, 15, 78, 128), (MID - 7, 22, 122, 170), (MID + 6, 30, 164, 214)):
        for k in range(-w, w + 1):
            v = math.sin(k * 1.9) + math.sin(k * 0.7)
            d.line([(x + k, y0), (x + k * 1.08, y1)], fill=rgb("e9fff6") if v > 0.7 else rgb("8fe6dc") if v > -0.5 else rgb("55bcc4"))
        d.ellipse((x - w * 1.12, y1 - 3, x + w * 1.12, y1 + 3), fill=rgb("d6fff0"))
    # The pools, each brimming into the next.
    ground(img, hz, ("4f7f6c", "406b60", "315453", "223c45"), None, seed=4)
    def pool(cx, cy, rx, ry):
        d.ellipse((cx - rx - 11, cy - ry - 3, cx + rx + 11, cy + ry + 11), fill=rgb("2a4350"))
        d.ellipse((cx - rx - 9, cy - ry - 6, cx + rx + 9, cy + ry + 5), fill=rgb("6d8f90"))
        d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=rgb("1f8f9c"))
        px = img.load()
        for y in range(int(cy - ry) + 1, min(H, int(cy + ry))):
            for x in range(max(0, int(cx - rx)), min(W, int(cx + rx))):
                v = math.hypot((x - cx) / rx, (y - cy) / ry)
                if v < 1:
                    t = (BAYER[y % 4][x % 4] + 0.5) / 16
                    k = (1 - v) * 2.4 + t * 0.7
                    px[x, y] = rgb("d4fff0") if k > 2.25 else rgb("8cf0de") if k > 1.55 else rgb("4fcccb") if k > 0.75 else rgb("2aa3ad")
        for i in range(5):
            y = cy - ry * 0.7 + i * ry * 0.33
            w = rx * rng.uniform(0.1, 0.3)
            x = cx + rng.uniform(-0.45, 0.45) * rx
            d.line([(x - w, y), (x + w, y)], fill=rgb("f2fff8"))
    pool(MID, 232, 104, 17)
    pool(MID - 24, 298, 196, 33)
    pool(MID + 20, 384, 300, 36)
    for n in range(46):  # wet stones around the rims
        a = rng.uniform(0, 2 * math.pi)
        cx, cy, rx, ry = rng.choice(((MID, 232, 116, 24), (MID - 24, 298, 210, 42), (MID + 20, 384, 314, 44)))
        rock(d, cx + rx * math.cos(a), cy + ry * math.sin(a) + 4, rng.uniform(4, 10) * (0.6 + cy / 400), "6a8790", "d6fff0")
    for x0, side in ((0, 1), (W, -1)):  # ferns in the near corners
        for k in range(14):
            x, y = x0 + side * rng.uniform(-6, 92), 400 - rng.uniform(0, 34)
            l, a = rng.uniform(40, 86), rng.uniform(0.7, 1.5)
            for i in range(1, 15):
                v = i / 15
                fx, fy = x + side * math.cos(a) * l * v, y - math.sin(a) * l * v + 26 * v * v
                s = 9 * (1 - v) + 2
                c = rgb("2f7a58") if k % 2 else rgb("4a9a68")
                d.line([(fx, fy), (fx - side * 2, fy - s)], fill=c, width=2)
                d.line([(fx, fy), (fx + side * 3, fy + s)], fill=dark(c, 0.2), width=2)
    for x, h in ((36, 190), (604, 206)):
        pine(d, rng, x, 268, h, "1f5a58", "bff0dc", "2f3f48")
    for y0, seed, s in ((150, 0.4, 0.55), (206, 1.9, 0.6), (264, 3.1, 0.45)):
        haze(img, "e6fff4", y0, y0 + 46, seed, s)
    specks(img, ("d9ff9a", "9affe0", "fff6c0"), 90, (60, 60, W - 60, 380), 12, glow=True)
    return img


# MARK: Ancient Tomb

def ancient_tomb():
    """A burial hall: a sealed door with light behind it, stone guardians, and ghostly fires."""
    img, hz = Image.new("RGB", (W, H)), 208
    d = ImageDraw.Draw(img)
    blocks(d, (0, 0, W, hz), "4a4a62", 4)
    for y in range(0, 60):  # the ceiling is lost in the dark
        for x in range(W):
            if (BAYER[y % 4][x % 4] + 0.5) / 16 > y / 60:
                d.point((x, y), fill=rgb("161426"))
    # The sealed door, carved with a coiled beast, glowing round its edges.
    light_pool(img, MID, 140, 150, 110, "5fe0b4", 0.5, 0.22)
    d.polygon([(MID - 76, hz), (MID - 70, 66), (MID - 52, 48), (MID + 52, 48), (MID + 70, 66), (MID + 76, hz)], fill=rgb("37364e"))
    d.rectangle((MID - 54, 68, MID + 54, hz), fill=rgb("8affd2"))
    d.rectangle((MID - 51, 71, MID + 51, hz), fill=rgb("5e5c76"))
    d.line([(MID, 71), (MID, hz)], fill=rgb("8affd2"), width=2)
    for s in (-1, 1):
        d.rectangle((MID + s * 27 - 19, 80, MID + s * 27 + 19, hz - 8), fill=rgb("504e68"))
        for y in range(88, hz - 10, 11):
            d.rectangle((MID + s * 27 - 14, y, MID + s * 27 + 14, y + 4), fill=rgb("6d6a86"))
    pts = [(MID + 34 * math.cos(t) * (1 - t / 17), 138 + 34 * math.sin(t) * (1 - t / 17)) for t in [i * 0.3 for i in range(48)]]
    d.line(pts, fill=rgb("2c2b40"), width=8)
    d.line(pts, fill=rgb("c9a45a"), width=4)
    d.ellipse((MID - 8, 130, MID + 8, 146), fill=rgb("a8322f"))
    d.ellipse((MID - 4, 133, MID + 2, 139), fill=rgb("ff8a6a"))
    for y in (92, 176):  # paper seals across the crack
        d.rectangle((MID - 9, y, MID + 9, y + 24), fill=rgb("e6cf8e"))
        d.line([(MID, y + 3), (MID, y + 21)], fill=rgb("b03a34"), width=2)
        d.line([(MID - 5, y + 8), (MID + 5, y + 8)], fill=rgb("b03a34"))
        d.line([(MID - 5, y + 15), (MID + 5, y + 14)], fill=rgb("b03a34"))
    # Floor, worn and green-lit.
    ground(img, hz, ("5a5a72", "4b4a62", "39384f", "26253a"), None, seed=2)
    flagstones(d, hz, "302f46", "66657e")
    light_pool(img, MID, 236, 190, 60, "5fe0b4", 0.45, 0.2)
    # Wall niches with old names, then columns.
    for s in (-1, 1):
        for k, x in enumerate((MID + s * 122, MID + s * 196)):
            d.rectangle((x - 20, 92, x + 20, 186), fill=rgb("2b2a3e"))
            d.polygon([(x - 20, 92), (x, 76), (x + 20, 92)], fill=rgb("2b2a3e"))
            jar(d, x, 184, 11, "7d6a86" if k else "6a7f7c", "8affd2")
        x = MID + s * 158
        pillar(d, x, 34, 222, 20, "5d5a74", "a8ffe0", "8a7f94")
        x = MID + s * 262
        pillar(d, x, 0, 282, 36, "565370", "a8ffe0", "8a7f94")
    # Stone warriors keep watch on both sides, with fires at their feet.
    for s in (-1, 1):
        x, y, c = MID + s * 210, 296, rgb("6f6c88")
        d.rectangle((x - 29, y - 10, x + 29, y + 10), fill=rgb("45435c"))
        d.rectangle((x - 32, y - 14, x + 32, y - 9), fill=rgb("7a7894"))
        d.polygon([(x - 23, y - 14), (x - 27, y - 66), (x - 17, y - 88), (x + 17, y - 88), (x + 27, y - 66), (x + 23, y - 14)], fill=c)
        d.polygon([(x + 5, y - 14), (x + 6, y - 88), (x + 17, y - 88), (x + 27, y - 66), (x + 23, y - 14)], fill=dark(c, 0.28))
        for k in range(5):
            d.line([(x - 23, y - 26 - k * 11), (x + 23, y - 26 - k * 11)], fill=dark(c, 0.35))
        d.ellipse((x - 13, y - 113, x + 13, y - 86), fill=c)
        d.polygon([(x - 17, y - 102), (x - 11, y - 118), (x, y - 128), (x + 11, y - 118), (x + 17, y - 102)], fill=dark(c, 0.18))
        for e in (-5, 5):
            d.rectangle((x + e - 1, y - 101, x + e + 1, y - 99), fill=rgb("8affd2"))
        d.line([(x - s * 33, y - 8), (x - s * 33, y - 140)], fill=rgb("3d3a50"), width=4)
        d.polygon([(x - s * 33 - 7, y - 138), (x - s * 33, y - 166), (x - s * 33 + 7, y - 138)], fill=rgb("9a98b0"))
    for s in (-1, 1):
        for x, y, z in ((MID + s * 96, 232, 0.8), (MID + s * 282, 344, 1.6)):
            light_pool(img, x, y - 30 * z, 70 * z, 52 * z, "6affc8", 0.5, 0.26)
            d.polygon([(x - 5 * z, y), (x - 3 * z, y - 18 * z), (x + 3 * z, y - 18 * z), (x + 5 * z, y)], fill=rgb("3b394e"))
            d.polygon([(x - 13 * z, y - 25 * z), (x + 13 * z, y - 25 * z), (x + 7 * z, y - 16 * z), (x - 7 * z, y - 16 * z)], fill=rgb("5c5974"))
            flame(d, x, y - 24 * z, 11 * z, ("1f9a86", "5fe8bc", "e4fff0"))
    # Treasure spilling from chests in the corners.
    rng = random.Random(6)
    for cx, side in ((78, 1), (580, -1)):
        d.rectangle((cx - 30, 340, cx + 30, 368), fill=rgb("5b3430"))
        for x in (-30, -4, 24):
            d.rectangle((cx + x, 340, cx + x + 6, 368), fill=rgb("b98a3c"))
        for _ in range(80):
            x, y = cx + rng.gauss(0, 24), 372 + rng.uniform(-6, 18)
            d.rectangle((x, y, x + 2, y + 1), fill=rgb(rng.choice(("ffd75e", "e0a53a", "fff0a8", "b9772c"))))
        for _ in range(40):
            x = cx + rng.uniform(-27, 27)
            d.rectangle((x, 340 - (1 - abs(x - cx) / 32) * rng.uniform(0, 14), x + 3, 341), fill=rgb(rng.choice(("ffd75e", "e0a53a", "fff0a8"))))
    haze(img, "7fd8c0", 316, 372, 1.7, 0.35)
    specks(img, ("8affd2", "d8fff0"), 44, (60, 60, W - 60, 340), 9, glow=True)
    return img


# MARK: Sect Library

def shelf(d, rng, x0, x1, top, foot, wood, glow, ruin=0.35):
    """A bookcase of scrolls, some of it collapsed."""
    c = rgb(wood)
    d.rectangle((x0, top, x1, foot), fill=dark(c, 0.6))
    rows = max(4, int((foot - top) / 26))
    step = (foot - top) / rows
    unit = max(3, step * 0.24)
    for r in range(rows):
        y = top + step * (r + 1)
        tilt = rng.choice((0, 0, 0, 3)) if rng.random() < ruin else 0
        x = x0 + 4
        while x < x1 - unit * 2:
            if rng.random() > ruin * 0.8:
                paper = rng.choice(("e4d3a2", "cdb37c", "b9b08a", "8f9a72", "a5604a", "6f8590"))
                if rng.random() < 0.45:  # a stack of scroll ends
                    for lift in range(rng.randint(1, 3)):
                        d.ellipse((x, y - unit * (lift * 0.9 + 1.2) - 1, x + unit * 1.2, y - unit * lift * 0.9 - 1), fill=rgb(paper), outline=dark(paper, 0.45))
                    x += unit * 1.35
                else:  # a standing book
                    h = step * rng.uniform(0.5, 0.78)
                    d.rectangle((x, y - h, x + unit * 0.75, y), fill=rgb(paper))
                    d.line([(x + unit * 0.75, y - h), (x + unit * 0.75, y)], fill=dark(paper, 0.4))
                    x += unit * 0.95
            else:
                x += unit * rng.uniform(1, 2.6)
        d.line([(x0, y), (x1, y + tilt)], fill=c, width=max(2, int(step * 0.12)))
        d.line([(x0, y - 1), (x1, y + tilt - 1)], fill=lit(c, glow, 0.35))
    for x in (x0, x1):
        d.rectangle((x - 3, top - 5, x + 3, foot), fill=c)
        d.line([(x - 3, top - 5), (x - 3, foot)], fill=lit(c, glow, 0.35))
    d.rectangle((x0 - 6, top - 9, x1 + 6, top - 3), fill=lit(c, glow, 0.1))


def sect_library():
    """A ruined hall of shelves, with moonlight falling through the broken roof."""
    img, hz = Image.new("RGB", (W, H)), 210
    bands(img, ("2a2a44", "343552", "3d3d58"), 0, hz)
    d = ImageDraw.Draw(img)
    rng = random.Random(12)
    # The far wall, with a round window onto the night.
    blocks(d, (0, 60, W, hz), "44445e", 3, (40, 20))
    d.ellipse((MID - 58, 62, MID + 58, 178), fill=rgb("5a3f3c"))
    d.ellipse((MID - 51, 69, MID + 51, 171), fill=rgb("3c5c8e"))
    d.ellipse((MID - 6, 84, MID + 26, 116), fill=rgb("f4f2dc"))
    for k in range(-2, 3):
        d.line([(MID + k * 19, 70 + abs(k) * 6), (MID + k * 19, 170 - abs(k) * 6)], fill=rgb("5a3f3c"), width=3)
    for y in (102, 138):
        d.line([(MID - 48, y), (MID + 48, y)], fill=rgb("5a3f3c"), width=3)
    for k in (-1, 1):  # torn hangings beside it
        x = MID + k * 84
        d.polygon([(x - 13, 62), (x + 13, 62), (x + 12, 150), (x + 4, 138), (x - 3, 160), (x - 12, 144)], fill=rgb("7a3a44"))
        d.ellipse((x - 6, 86, x + 6, 98), outline=rgb("d9b05c"), width=2)
    # Rafters, and the hole the moon comes through.
    d.rectangle((0, 0, W, 16), fill=rgb("1b1a2c"))
    for x in range(-20, W, 74):
        d.polygon([(x, 0), (x + 14, 0), (x + 30, 62), (x + 20, 62)], fill=rgb("3f2f38"))
    d.rectangle((0, 48, W, 58), fill=rgb("4e3a40"))
    d.line([(0, 48), (W, 48)], fill=rgb("7a5c56"))
    d.polygon([(152, 0), (262, 0), (250, 26), (232, 22), (216, 46), (196, 30), (176, 40), (166, 18)], fill=rgb("7f9ccb"))
    specks(img, ("ffffff",), 10, (170, 2, 246, 22), 4)
    ground(img, hz, ("6b5550", "594649", "45373f", "2f2733"), None, seed=6)
    for k in range(-14, 15):  # floorboards, a few missing
        d.line([(MID + k * 20, hz), (MID + k * 96, H)], fill=rgb("3a2e38"), width=2)
    for x, y, w in ((210, 250, 34), (486, 300, 52), (120, 352, 60)):
        d.polygon([(x, y), (x + w, y - 3), (x + w * 1.1, y + 9), (x + 6, y + 10)], fill=rgb("1e1a28"))
    # Shelves march in from both sides, growing nearer.
    for s in (-1, 1):
        for x0, x1, top, foot in ((104, 152, 92, 216), (168, 230, 70, 236), (248, 336, 30, 276)):
            a, b = sorted((MID + s * x0, MID + s * x1))
            shelf(d, rng, a, b, top, foot, "7a5344", "bcd0f0")
    # Moonbeams.
    px = img.load()
    for y in range(20, 330):
        a, b = 180 + (y - 20) * 0.34, 246 + (y - 20) * 0.62
        for x in range(int(a), min(W, int(b))):
            if (BAYER[y % 4][x % 4] + 0.5) / 16 < 0.5 - (y - 20) / 800:
                px[x, y] = mix(px[x, y], rgb("b9d2f6"), 0.24)
    light_pool(img, 338, 312, 118, 30, "b9d2f6", 0.5, 0.2)
    # Fallen books and scrolls, one of them still glowing.
    for _ in range(60):
        x, y = rng.uniform(10, W - 30), rng.uniform(hz + 26, H - 8)
        if 256 < x < 430 and y < 340:
            continue
        s = 0.7 + (y - hz) / 190
        if rng.random() < 0.55:
            scroll(d, x, y, 15 * s, rng.choice(("e4d3a2", "cdb37c", "a9b08a")), rng.choice(("8a3f3a", "4a5f78")))
        else:
            c = rgb(rng.choice(("7a4a44", "4f6a70", "7f7a50")))
            d.polygon([(x, y), (x + 13 * s, y - 3 * s), (x + 18 * s, y + 2 * s), (x + 5 * s, y + 5 * s)], fill=c)
            d.line([(x + 5 * s, y + 5 * s), (x + 18 * s, y + 2 * s)], fill=rgb("e4d8b8"))
    # The reading stand.
    light_pool(img, MID, 246, 96, 60, "ffd98a", 0.6, 0.26)
    d.polygon([(MID - 7, 288), (MID - 4, 256), (MID + 4, 256), (MID + 7, 288)], fill=rgb("6b4438"))
    d.polygon([(MID - 32, 254), (MID + 32, 254), (MID + 26, 240), (MID - 26, 240)], fill=rgb("8a5a44"))
    d.polygon([(MID - 25, 251), (MID + 25, 251), (MID + 20, 239), (MID - 20, 239)], fill=rgb("fff2c8"))
    for k in range(-3, 4):
        d.line([(MID + k * 6, 242), (MID + k * 7, 249)], fill=rgb("b0563c"))
    for x, y, h in ((MID - 52, 286, 13), (MID + 48, 288, 9), (150, 300, 14), (520, 326, 16), (536, 330, 9), (86, 380, 16)):
        candle(img, x, y, h)
    for x0 in (30, 96, 566, 624):  # vines through the roof
        x = x0
        for y in range(0, rng.randint(90, 190), 3):
            x += math.sin(y / 11 + x0) * 0.9
            d.line([(x, y), (x, y + 3)], fill=rgb("2f5a4a"), width=2)
            if y % 9 == 0:
                d.ellipse((x - 5, y, x + 1, y + 4), fill=rgb("4a8a62"))
                d.ellipse((x, y + 4, x + 6, y + 8), fill=rgb("3a7454"))
    specks(img, ("dfe9ff", "ffeec0"), 70, (150, 40, 480, 330), 7)
    return img


# MARK: Gambling Den

def gambling_den():
    """A smoky back room: the table, the dice, and the odds posted on the wall."""
    img, hz = Image.new("RGB", (W, H)), 206
    bands(img, ("3a1a2c", "562438", "6d2e3e"), 0, hz)
    d = ImageDraw.Draw(img)
    rng = random.Random(4)
    # Lattice screens on the back wall.
    for x0 in range(-6, W, 92):
        d.rectangle((x0, 62, x0 + 86, hz), fill=rgb("8a3f3c"))
        d.rectangle((x0 + 5, 68, x0 + 81, hz - 22), fill=rgb("e2a860"))
        for k in range(0, 77, 11):
            d.line([(x0 + 5 + k, 68), (x0 + 5 + k, hz - 22)], fill=rgb("6d2c34"), width=2)
        for k in range(68, hz - 22, 11):
            d.line([(x0 + 5, k), (x0 + 81, k)], fill=rgb("6d2c34"), width=2)
    d.rectangle((0, 44, W, 62), fill=rgb("4a1f2c"))
    d.line([(0, 62), (W, 62)], fill=rgb("d9a44c"), width=2)
    # The odds: a board of tallies, not real characters.
    d.rectangle((MID - 62, 54, MID + 62, 150), fill=rgb("d9a44c"))
    d.rectangle((MID - 57, 59, MID + 57, 145), fill=rgb("241826"))
    for r in range(4):
        y = 70 + r * 19
        for k in range(r + 1):
            dx = MID - 44 + k * 15
            d.rectangle((dx - 5, y - 5, dx + 5, y + 5), fill=rgb("f6ead2"))
            d.rectangle((dx - 1, y - 1, dx + 1, y + 1), fill=rgb("c23a34"))
        for k in range(5 - r):
            d.line([(MID + 28 + k * 5, y - 5), (MID + 26 + k * 5, y + 5)], fill=rgb("f3cf7a"), width=2)
    # Shadowed onlookers along the wall.
    for x in (MID - 236, MID - 196, MID - 150, MID - 104, MID + 98, MID + 142, MID + 186, MID + 232):
        h = rng.uniform(58, 74)
        c = rgb(rng.choice(("33203a", "2a2238", "3d2436")))
        d.ellipse((x - 20, hz - h + 14, x + 20, hz + 30), fill=c)
        d.ellipse((x - 9, hz - h - 6, x + 9, hz - h + 16), fill=lit(c, "e2a860", 0.16))
        if rng.random() < 0.5:
            d.polygon([(x - 20, hz - h + 1), (x, hz - h - 15), (x + 20, hz - h + 1)], fill=lit(c, "e2a860", 0.32))
        else:
            d.ellipse((x - 5, hz - h - 13, x + 5, hz - h - 3), fill=dark(c, 0.2))
        d.line([(x - 15, hz - h + 20), (x - 19, hz)], fill=lit(c, "ffb35c", 0.35))
    ground(img, hz, ("6b3436", "582b33", "43222e", "2c1826"), None, seed=3)
    for k in range(-14, 15):
        d.line([(MID + k * 20, hz), (MID + k * 96, H)], fill=rgb("3c1e2a"))
    # The round table under a pool of light.
    light_pool(img, MID, 274, 270, 94, "ffb35c", 0.6, 0.24)
    d.polygon([(MID - 150, 300), (MID - 120, 372), (MID + 120, 372), (MID + 150, 300)], fill=rgb("3e1c26"))
    d.ellipse((MID - 182, 238, MID + 182, 346), fill=rgb("5a2a28"))
    d.ellipse((MID - 182, 230, MID + 182, 336), fill=rgb("a85a34"))
    d.ellipse((MID - 168, 236, MID + 168, 328), fill=rgb("2f6a52"))
    d.ellipse((MID - 150, 242, MID + 110, 306), fill=rgb("3c7f60"))
    d.ellipse((MID - 60, 262, MID + 60, 300), outline=rgb("e8c46a"), width=2)
    for x, y, a, b in ((MID - 22, 278, 3, 1), (MID + 14, 284, 5, 2)):  # dice
        d.polygon([(x - 11, y - 8), (x, y - 13), (x + 11, y - 8), (x, y - 3)], fill=rgb("fffaf0"))
        d.polygon([(x - 11, y - 8), (x, y - 3), (x, y + 10), (x - 11, y + 5)], fill=rgb("ecdcc6"))
        d.polygon([(x + 11, y - 8), (x, y - 3), (x, y + 10), (x + 11, y + 5)], fill=rgb("c9b49e"))
        d.rectangle((x - 1, y - 9, x + 1, y - 7), fill=rgb("c23a34"))
        for k in range(a):
            d.rectangle((x - 9 + (k % 2) * 5, y - 3 + k * 2, x - 8 + (k % 2) * 5, y - 2 + k * 2), fill=rgb("2a1a28"))
        for k in range(b):
            d.rectangle((x + 3 + k * 4, y + k * 2, x + 4 + k * 4, y + 1 + k * 2), fill=rgb("2a1a28"))
    for x, y in ((MID - 98, 292), (MID - 72, 306), (MID + 84, 300)):  # cups
        d.polygon([(x - 13, y), (x - 9, y - 22), (x + 9, y - 22), (x + 13, y)], fill=rgb("7a3a2c"))
        d.polygon([(x - 13, y), (x - 9, y - 22), (x - 4, y - 22), (x - 6, y)], fill=rgb("c9743f"))
        d.ellipse((x - 13, y - 4, x + 13, y + 4), fill=rgb("5a2a24"))
    for x, y, n in ((MID + 112, 276, 6), (MID + 130, 284, 4), (MID - 130, 270, 5), (MID + 40, 312, 3)):  # stones staked
        for k in range(n):
            d.polygon([(x - 8, y - k * 5), (x, y - 5 - k * 5), (x + 8, y - k * 5), (x, y + 4 - k * 5)], fill=rgb("6fc4f0") if k < n - 1 else rgb("c8f2ff"))
    for x in (54, 604):  # stools and jars at the edges
        jar(d, x, 356, 22, "6a3f58", "ffb35c")
        jar(d, x + (30 if x < MID else -30), 370, 15, "4f5f6a", "ffb35c")
    for x, y, r in ((MID, 22, 0), (90, 78, 16), (204, 54, 13), (472, 54, 13), (588, 78, 16)):
        if r:
            d.line([(x, 0), (x, y - r)], fill=rgb("2a1420"), width=2)
            lantern(img, x, y, r, "d8432f", "ffb35c")
    for y0, seed in ((86, 0.5), (150, 2.2), (196, 4.0)):
        haze(img, "c98a7a", y0, y0 + 40, seed, 0.34)
    return img


# MARK: Treasure Pavilion

def treasure_pavilion():
    """A golden hall above the clouds, with its treasures out on show."""
    img, hz = Image.new("RGB", (W, H)), 212
    bands(img, ("3f3a86", "6f5bb0", "c08ac0", "ffd0a8"), 0, hz)
    disc(img, MID, 128, 46, "fff3cf", 0.5, 2.6)
    ridge(img, profile(81, 0.55, 142, 200), hz, "8a6fb4", "ffe2c0")
    d = ImageDraw.Draw(img)
    rng = random.Random(2)
    for row, (y, c) in enumerate(((176, "f7d2c6"), (190, "ecbcd0"), (202, "d8a4cc"))):
        for x in range(-20, W + 30, 27):
            r = rng.uniform(16, 28)
            d.ellipse((x - r * 1.4, y - r * 0.45, x + r * 1.4, y + r), fill=rgb(c))
            d.ellipse((x - r * 1.1, y - r * 0.1, x + r * 1.4, y + r), fill=dark(c, 0.1))
    # Railing at the terrace edge.
    d.rectangle((0, hz - 22, W, hz - 17), fill=rgb("c9483f"))
    d.line([(0, hz - 22), (W, hz - 22)], fill=rgb("ff9a6a"))
    for x in range(4, W, 20):
        d.rectangle((x, hz - 17, x + 3, hz), fill=rgb("a8383a"))
    for x in range(-6, W, 80):
        d.rectangle((x, hz - 32, x + 8, hz), fill=rgb("c9483f"))
        d.rectangle((x - 1, hz - 35, x + 9, hz - 31), fill=rgb("ffd36a"))
    # A polished jade floor with a carpet to the viewer.
    ground(img, hz, ("7fc0a4", "5da08c", "447f78", "2f5c62"), None, seed=1)
    px = img.load()
    for y in range(hz, H):
        for x in range(W):
            sy = hz - 1 - int((y - hz) * 1.05)
            if sy > 0 and (BAYER[y % 4][x % 4] + 0.5) / 16 < 0.6 - (y - hz) / 270:
                px[x, y] = mix(px[x, y], px[x, sy], 0.3)
    flagstones(d, hz, "3f7a72", "8fd0b4", (24, 112), 5, 1.44)
    d.polygon([(MID - 26, hz), (MID + 26, hz), (MID + 104, H), (MID - 104, H)], fill=rgb("a8343c"))
    for s in (-1, 1):
        d.line([(MID + s * 22, hz), (MID + s * 90, H)], fill=rgb("ffcf6a"), width=3)
    for k in range(6):
        y = hz + 14 + k * k * 6.2
        w = 7 + k * 5
        d.polygon([(MID - w, y), (MID, y - w * 0.34), (MID + w, y), (MID, y + w * 0.34)], fill=rgb("c9504a"), outline=rgb("ffcf6a"))
    # The eaves overhead: gold beams, brackets and hanging lanterns.
    d.rectangle((0, 0, W, 30), fill=rgb("4a2340"))
    for x in range(-10, W, 22):
        d.rectangle((x, 0, x + 13, 28), fill=rgb("6b3048"))
        d.line([(x, 0), (x, 28)], fill=rgb("a85a54"))
    d.rectangle((0, 30, W, 46), fill=rgb("d9a03f"))
    d.line([(0, 30), (W, 30)], fill=rgb("fff0a8"), width=2)
    d.rectangle((0, 43, W, 46), fill=rgb("a86c2c"))
    for x in range(6, W, 32):
        d.polygon([(x, 38), (x + 7, 33), (x + 14, 38), (x + 7, 43)], fill=rgb("3f9a86"))
    for x in range(-14, W, 40):
        d.polygon([(x, 46), (x + 30, 46), (x + 22, 55), (x + 8, 55)], fill=rgb("3f7f86"))
        d.line([(x + 2, 47), (x + 28, 47)], fill=rgb("8fe0d0"))
    for s in (-1, 1):
        for x, w, foot in ((MID + s * 150, 21, 236), (MID + s * 262, 38, 308)):
            pillar(d, x, 46, foot, w, "c23f3c", "ffd98a", "f0be58")
            y0 = 82 if w > 30 else 78
            pts = [(x + math.sin(k / 3.1) * w * 0.4, y0 + k * (foot - y0 - w) / 36) for k in range(37)]
            d.line(pts, fill=rgb("ffd36a"), width=max(2, w // 9))  # a gilt dragon winding up the column
    # Treasures on pedestals under their own light.
    def stand(x, y, z):
        light_pool(img, x, y - 48 * z, 46 * z, 46 * z, "fff0b0", 0.6, 0.28)
        d.rectangle((x - 17 * z, y - 25 * z, x + 17 * z, y), fill=rgb("8a3346"))
        d.rectangle((x + 5 * z, y - 25 * z, x + 17 * z, y), fill=rgb("6a2638"))
        d.rectangle((x - 21 * z, y - 30 * z, x + 21 * z, y - 24 * z), fill=rgb("f0be58"))
        d.rectangle((x - 20 * z, y - 4 * z, x + 20 * z, y), fill=rgb("d09a40"))
        return x, y - 30 * z
    x, y = stand(MID - 98, 252, 0.95)  # a sword
    d.line([(x, y - 2), (x, y - 42)], fill=rgb("e9f4ff"), width=5)
    d.line([(x + 2, y - 2), (x + 2, y - 40)], fill=rgb("9fb8d8"), width=2)
    d.rectangle((x - 9, y - 44, x + 9, y - 41), fill=rgb("ffd36a"))
    d.rectangle((x - 2, y - 55, x + 2, y - 44), fill=rgb("8a3346"))
    x, y = stand(MID + 98, 252, 0.95)  # a pearl
    d.ellipse((x - 15, y - 31, x + 15, y - 1), fill=rgb("8fd0ff"))
    d.ellipse((x - 11, y - 28, x + 6, y - 12), fill=rgb("e9fbff"))
    x, y = stand(MID - 188, 330, 1.45)  # a gourd
    d.ellipse((x - 21, y - 35, x + 21, y), fill=rgb("d9843a"))
    d.ellipse((x - 13, y - 57, x + 13, y - 31), fill=rgb("e89a48"))
    d.ellipse((x - 14, y - 30, x - 2, y - 12), fill=rgb("ffcf8a"))
    d.rectangle((x - 3, y - 64, x + 3, y - 55), fill=rgb("6a4a2c"))
    d.rectangle((x - 13, y - 36, x + 13, y - 32), fill=rgb("c23f3c"))
    x, y = stand(MID + 188, 330, 1.45)  # a tripod furnace
    d.ellipse((x - 25, y - 45, x + 25, y - 7), fill=rgb("3f8a74"))
    d.ellipse((x - 18, y - 40, x + 2, y - 20), fill=rgb("7fd0a8"))
    d.rectangle((x - 27, y - 46, x + 27, y - 39), fill=rgb("ffd36a"))
    for k in (-16, 0, 16):
        d.line([(x + k, y - 12), (x + k * 1.2, y)], fill=rgb("2f6a5c"), width=5)
    for k in range(5):
        d.ellipse((x - 4 + math.sin(k * 1.4) * 6 - k, y - 58 - k * 9, x + 4 + math.sin(k * 1.4) * 6 + k, y - 50 - k * 9), fill=mix(rgb("ffe6b0"), rgb("c08ac0"), k / 6))
    for x, y, r in ((MID - 58, 78, 9), (MID + 58, 78, 9), (MID - 206, 92, 13), (MID + 206, 92, 13)):
        d.line([(x, 46), (x, y - r)], fill=rgb("6b3048"), width=2)
        lantern(img, x, y, r, "ffb53f", "fff0b0")
    specks(img, ("fff6c0", "ffd98a"), 80, (30, 60, W - 30, 380), 5, glow=True)
    return img


ENCOUNTERS = {
    "hermits_gift": hermits_gift, "spirit_spring": spirit_spring, "ancient_tomb": ancient_tomb,
    "sect_library": sect_library, "gambling_den": gambling_den, "treasure_pavilion": treasure_pavilion,
}
