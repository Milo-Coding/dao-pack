"""The Lantern pixel Scenes of the other Regions and of the sect gate (GDD 14af).

Same rules as tools/lantern_scenes.py, which has the Bamboo Sea and explains them: 640 x 400,
composed to be cropped to the center, ground from a little above the middle, no navy outlines, low
contrast where the fighters stand. A Region is one function that takes a palette, and its Boss
version calls it with another one.
"""
import math
import random

from PIL import Image, ImageDraw

from lantern_cultivators import hexrgb, mix
from lantern_scenes import BAYER, H, W, dithered

INK = (24, 20, 60)
MID = 338  # the vanishing point, right of the middle so the Cultivator has more of the picture


def rgb(c):
    return hexrgb(c) if isinstance(c, str) else c


def dark(c, t=0.3):
    return mix(rgb(c), INK, t)


def lit(c, glow, t=0.3):
    return mix(rgb(c), rgb(glow), t)


# MARK: Toolkit

def bands(img, colors, y0, y1, soft=0.7):
    """Flat bands of color from y0 down to y1 that meet in a dither."""
    colors = [rgb(c) for c in colors]
    steps = []
    for a, b in zip(colors, colors[1:]):
        steps += [a, mix(a, b, 0.5)]
    steps.append(colors[-1])

    def at(x, y, t):
        v = (y - y0) / max(1, y1 - y0) * (len(steps) - 1)
        return steps[max(0, min(len(steps) - 1, int(v + (t - 0.5) * soft + 0.5)))]
    dithered(img, (0, y0, W, y1), at)


def disc(img, cx, cy, r, glow, halo=0.5, reach=3.0):
    glow, px = rgb(glow), img.load()
    span = int(r * reach)
    for y in range(max(0, cy - span), min(H, cy + span)):
        for x in range(max(0, cx - span), min(W, cx + span)):
            d = math.hypot(x - cx, y - cy) / r
            t = (BAYER[y % 4][x % 4] + 0.5) / 16
            if d <= 1:
                px[x, y] = glow if d < 0.93 else mix(glow, px[x, y], 0.35)
            elif (reach - d) / (reach - 1) * halo > t:
                px[x, y] = mix(px[x, y], glow, 0.28)


def light_pool(img, cx, cy, rx, ry, color, strength=0.5, step=0.3):
    """A dithered ellipse of light laid over what is there."""
    color, px = rgb(color), img.load()
    for y in range(max(0, int(cy - ry)), min(H, int(cy + ry))):
        for x in range(max(0, int(cx - rx)), min(W, int(cx + rx))):
            d = math.hypot((x - cx) / rx, (y - cy) / ry)
            v = (1 - d) * strength * 2
            t = (BAYER[y % 4][x % 4] + 0.5) / 16
            if v > t:
                px[x, y] = mix(px[x, y], color, step * (2 if v - 1 > t else 1))


def haze(img, color, y0, y1, seed, strength):
    """A bank of mist, thickest at its middle, broken by slow waves."""
    color, px = rgb(color), img.load()
    mid, half = (y0 + y1) / 2, (y1 - y0) / 2
    for y in range(max(0, y0), min(H, y1)):
        for x in range(W):
            wave = math.sin(x / 61 + seed) * 7 + math.sin(x / 23 + seed * 2.3) * 3
            v = (1 - abs(y - mid + wave) / half) * strength
            t = (BAYER[y % 4][x % 4] + 0.5) / 16
            step = 0.65 if v > 0.55 + t * 0.35 else 0.38 if v > 0.18 + t * 0.3 else 0
            if step:
                px[x, y] = mix(px[x, y], color, step)


def profile(seed, rough, lo, hi):
    """A mountain line across the picture by midpoint displacement, scaled to lo..hi."""
    rng = random.Random(seed)
    pts, amp = [rng.random() for _ in range(6)], 0.5
    while len(pts) < W + 2:
        amp *= rough
        out = []
        for a, b in zip(pts, pts[1:]):
            out += [a, (a + b) / 2 + rng.uniform(-amp, amp)]
        pts = out + [pts[-1]]
    pts = [pts[int(i * (len(pts) - 1) / (W + 1))] for i in range(W + 1)]
    a, b = min(pts), max(pts)
    return [lo + (p - a) / (b - a) * (hi - lo) for p in pts]


def ridge(img, line, foot, base, light=None, snow=None, snow_depth=0):
    """Fills under a mountain line. Slopes falling to the right are shaded, and a cap of snow or
    light sits on the peaks."""
    d = ImageDraw.Draw(img)
    base = rgb(base)
    shade, high = dark(base, 0.2), min(line)
    slope = lambda x: line[min(W, x + 13)] - line[max(0, x - 13)]
    falling = slope(0) > 0
    for x in range(W):
        top = int(line[x])
        # A face changes only where the slope clearly turns, so small bumps do not stripe it.
        falling = slope(x) > (-5 if falling else 5)
        d.line([(x, top), (x, foot)], fill=shade if falling else base)
        if snow:
            depth = snow_depth * max(0, 1 - (top - high) / (snow_depth * 3.2)) * (1 + 0.3 * math.sin(x / 5) + 0.2 * math.sin(x / 2.1))
            if depth > 3:
                d.line([(x, top), (x, min(foot, top + int(depth)))], fill=dark(snow, 0.18) if falling else rgb(snow))
        elif light:
            d.point((x, top), fill=lit(base, light, 0.35))


def ground(img, horizon, colors, path=None, bend=46, spread=104, seed=21, rough=1.0):
    """Ground that darkens toward the viewer, with a pale path if `path` gives (lit, base, shadow)."""
    tones = [rgb(c) for c in colors]
    rng = random.Random(seed)
    edge = [rough * (3 * math.sin(y / 7.3 + seed) + 2 * math.sin(y / 3.7 + 1) + rng.uniform(-1.5, 1.5)) for y in range(H)]
    span = H - horizon

    def sides(y):
        u = (y - horizon) / span
        center = MID - bend * math.sin(u * 4.4) * (1 - 0.45 * u) - 14 * u
        half = 5 + spread * u ** 1.3
        return center - half, center + half

    def at(x, y, t):
        u = (y - horizon) / span
        if path:
            left, right = sides(y)
            ragged = (edge[y] + (t - 0.5) * 5) * (0.3 + u)
            if left + ragged < x < right + ragged:
                v = (x - left) / (right - left) + (t - 0.5) * 0.25
                return rgb(path[2]) if v > 0.86 or v < 0.05 else rgb(path[0]) if 0.2 < v < 0.52 else rgb(path[1])
        v = u * (len(tones) - 0.8) + (t - 0.5) * 0.8
        return tones[max(0, min(len(tones) - 1, int(v + 0.35)))]
    dithered(img, (0, horizon, W, H), at)
    return sides


def scatter(horizon, count, seed, near=0.8):
    """Places on the ground, denser far away, as (rng, x, y, u) with u from 0 far to 1 near."""
    rng = random.Random(seed)
    spots = sorted((horizon + 5 + (H - horizon - 8) * rng.random() ** near, rng.uniform(0, W)) for _ in range(count))
    return [(rng, x, y, (y - horizon) / (H - horizon)) for y, x in spots]


def rock(d, x, y, r, color, glow, snow=None):
    """A faceted boulder sitting on y."""
    c = rgb(color)
    d.ellipse((x - r * 1.2, y - r * 0.25, x + r * 1.3, y + r * 0.3), fill=dark(c, 0.5))
    body = [(x - r, y), (x - r * 0.8, y - r * 0.7), (x - r * 0.2, y - r * 1.15), (x + r * 0.5, y - r * 0.85), (x + r, y - r * 0.2), (x + r * 0.9, y + r * 0.1)]
    d.polygon(body, fill=c)
    d.polygon([(x - r * 0.2, y - r * 1.15), (x + r * 0.5, y - r * 0.85), (x + r, y - r * 0.2), (x + r * 0.9, y + r * 0.1), (x + r * 0.1, y)], fill=dark(c, 0.28))
    d.polygon([(x - r * 0.8, y - r * 0.7), (x - r * 0.2, y - r * 1.15), (x + r * 0.05, y - r * 0.6), (x - r * 0.5, y - r * 0.4)], fill=rgb(snow) if snow else lit(c, glow, 0.3))
    if snow:
        d.polygon([(x - r * 0.2, y - r * 1.15), (x + r * 0.5, y - r * 0.85), (x + r * 0.55, y - r * 0.6), (x + r * 0.05, y - r * 0.6)], fill=dark(snow, 0.15))


def pine(d, rng, x, foot, height, color, glow, trunk, wind=0.0, snow=None):
    """A mountain pine: flat ragged pads of needles stepping up a bent trunk."""
    c = rgb(color)
    lean = rng.uniform(-0.08, 0.08) - wind * 0.12
    at = lambda v: x + lean * height * v + math.sin(v * 3 + x) * height * 0.03
    w = max(2, height // 18)
    for i in range(int(height)):
        v = i / height
        half = max(1, w * (1 - v))
        d.line([(at(v) - half, foot - i), (at(v) + half, foot - i)], fill=rgb(trunk))
        d.point((at(v) - half, foot - i), fill=lit(trunk, glow, 0.35))
    for k in range(7):
        v = 0.3 + k * 0.115
        half = height * (0.34 - 0.036 * k) * rng.uniform(0.8, 1.15)
        cx, cy, deep = at(v) + rng.uniform(-0.05, 0.05) * height - wind * 5, foot - height * v, height * 0.075
        pts = [(cx - half, cy + deep * 0.3)]
        n = 7
        for i in range(n + 1):
            pts.append((cx - half + 2 * half * i / n, cy - deep * (0.4 + 1.1 * math.sin(math.pi * i / n)) + rng.uniform(-1.5, 1.5)))
        pts.append((cx + half, cy + deep * 0.3))
        for i in range(n, -1, -1):
            pts.append((cx - half + 2 * half * i / n, cy + deep * (0.35 + 0.5 * (i % 2))))
        d.polygon(pts, fill=dark(c, 0.28))
        d.polygon([(px, py - deep * 0.35) if py < cy else (px, cy + deep * 0.05) for px, py in pts], fill=c)
        d.line([(cx - half * 0.6, cy - deep * 1.1), (cx + half * 0.2, cy - deep * 1.45)], fill=rgb(snow) if snow else lit(c, glow, 0.3), width=max(1, int(height // 50)) + (1 if snow else 0))


def bolt(img, x, y0, y1, color, seed, width=2, forks=3):
    """A lightning bolt with a dithered glow."""
    rng = random.Random(seed)
    d = ImageDraw.Draw(img)
    pts, cx, y = [(x, y0)], x, y0
    while y < y1:
        y += rng.uniform(8, 20)
        cx += rng.uniform(-13, 13)
        pts.append((cx, min(y, y1)))
    for px, py in pts[::2]:
        light_pool(img, px, py, 26, 22, color, 0.3, 0.2)
    d.line(pts, fill=mix(rgb(color), (150, 130, 230), 0.45), width=width + 2)
    d.line(pts, fill=rgb(color), width=width)
    for _ in range(forks):
        fx, fy = pts[rng.randrange(2, max(3, len(pts) - 2))]
        fork = [(fx, fy)]
        side = rng.choice((-1, 1))
        for _ in range(4):
            fx += side * rng.uniform(4, 13)
            fy += rng.uniform(6, 14)
            fork.append((fx, fy))
        d.line(fork, fill=rgb(color), width=1)


def clouds(img, color, glow, y0, y1, seed, count, size):
    """Heavy cloud bellies: overlapping lobes, lit along the top."""
    rng = random.Random(seed)
    d = ImageDraw.Draw(img)
    for _ in range(count):
        cx, cy = rng.uniform(-40, W + 40), rng.uniform(y0, y1)
        c = mix(rgb(color), INK, rng.uniform(0, 0.22))
        lobes = [(cx + rng.uniform(-1.6, 1.6) * size, cy + rng.uniform(-0.2, 0.2) * size, size * rng.uniform(0.45, 0.8)) for _ in range(7)]
        for lx, ly, r in lobes:
            d.ellipse((lx - r * 1.5, ly - r * 0.62, lx + r * 1.5, ly + r * 0.58), fill=lit(c, glow, 0.22))
        for lx, ly, r in lobes:
            d.ellipse((lx - r * 1.5, ly - r * 0.5, lx + r * 1.5, ly + r * 0.62), fill=c)


def specks(img, colors, count, box, seed, streak=(0, 0), glow=False):
    """Snow, embers or fireflies."""
    rng = random.Random(seed)
    d, px = ImageDraw.Draw(img), img.load()
    for _ in range(count):
        x, y, c = rng.uniform(box[0] + 2, box[2] - 3), rng.uniform(box[1] + 2, box[3] - 3), rgb(rng.choice(colors))
        k = rng.uniform(0.4, 1.2)
        if any(streak):
            d.line([(x, y), (x + streak[0] * k, y + streak[1] * k)], fill=c)
        else:
            if glow:
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    px[int(x) + dx, int(y) + dy] = mix(px[int(x) + dx, int(y) + dy], c, 0.45)
            d.rectangle((x, y, x + (k > 0.95), y + (k > 0.95)), fill=c)


def roof(d, cx, eave, half, rise, tile, glow, trim, snow=None):
    """A curved hip roof seen from the front: upturned eaves, rows of tile and a ridge."""
    c = rgb(tile)
    n = 24
    top, low = [], []
    for i in range(n + 1):
        v = i / n * 2 - 1
        low.append((cx + v * half, eave - 0.32 * rise * abs(v) ** 3.5))
        top.append((cx + v * half * 0.52, eave - rise + rise * 0.1 * (1 - abs(v)) - 0.1 * rise * abs(v) ** 3))
    d.polygon(low + top[::-1], fill=c)
    for i in range(0, n + 1):
        d.line([low[i], top[i]], fill=dark(c, 0.25) if i % 2 else lit(c, glow, 0.14))
    d.line([(x, y + 1) for x, y in low], fill=dark(c, 0.55), width=3)
    d.line(low, fill=rgb(trim), width=1)
    d.line(top, fill=rgb(trim), width=3)
    if snow:
        d.line([(x, y - 2) for x, y in top], fill=rgb(snow), width=3)
        for i in range(n):
            (ax, ay), (bx, by) = low[i], top[i]
            for v in (0.22, 0.6):
                sx, sy = ax + (bx - ax) * v, ay + (by - ay) * v
                d.line([(sx, sy), (sx + half / 14, sy)], fill=rgb(snow), width=2)
    for side in (0, -1):
        x, y = low[side]
        d.line([(x, y), (x + (-4 if side == 0 else 4), y - 5)], fill=rgb(trim), width=2)


def lantern(img, x, y, r, color, glow):
    light_pool(img, x, y, r * 5, r * 4.4, glow, 0.32, 0.22)
    d = ImageDraw.Draw(img)
    c = rgb(color)
    d.line([(x, y - r * 2.2), (x, y - r)], fill=dark(c, 0.6))
    d.ellipse((x - r, y - r * 0.95, x + r, y + r * 0.95), fill=c)
    d.ellipse((x - r * 0.55, y - r * 0.8, x + r * 0.35, y + r * 0.8), fill=lit(c, glow, 0.6))
    d.rectangle((x - r * 0.5, y - r * 1.15, x + r * 0.5, y - r * 0.85), fill=dark(c, 0.5))
    d.rectangle((x - r * 0.5, y + r * 0.85, x + r * 0.5, y + r * 1.15), fill=dark(c, 0.5))
    d.line([(x, y + r), (x, y + r * 2)], fill=mix(c, rgb(glow), 0.3))


def pillar(d, x, top, foot, w, color, glow, trim):
    """A round column lit from the left, with a banded capital and base."""
    c = rgb(color)
    d.rectangle((x - w / 2, top, x + w / 2, foot), fill=c)
    d.rectangle((x - w / 2 + w * 0.12, top, x - w / 2 + w * 0.3, foot), fill=lit(c, glow, 0.35))
    d.rectangle((x + w * 0.18, top, x + w / 2, foot), fill=dark(c, 0.3))
    d.rectangle((x + w * 0.38, top, x + w / 2, foot), fill=dark(c, 0.48))
    for y, h in ((top + w * 0.5, w * 0.22), (foot - w * 0.75, w * 0.2)):
        d.rectangle((x - w * 0.56, y, x + w * 0.56, y + h), fill=rgb(trim))
        d.rectangle((x + w * 0.16, y, x + w * 0.56, y + h), fill=dark(trim, 0.35))
    d.rectangle((x - w * 0.68, foot - w * 0.4, x + w * 0.68, foot), fill=dark(c, 0.2))
    d.rectangle((x - w * 0.68, foot - w * 0.4, x + w * 0.1, foot - w * 0.3), fill=lit(c, glow, 0.3))


# MARK: Thunder Peak Foothills

THUNDER = dict(
    sky=("4a5a86", "6d7ea6", "9aa6bd", "c9c8c4"), glow="f3eccb", cloud="66739a", bolts=((452, 6),),
    peaks=("7f8cae", "66759b", "50607f"), trees=("4d6b67", "3d5c55", "2c4742"), trunk="4b3d3c",
    ground=("8b9a78", "74866a", "5a6d58", "415447"), path=("c3b79c", "aa9f88", "877f74"), rock="7c8296", rain=0, bolt="fdf6c4")
THUNDER_BOSS = dict(
    sky=("15122e", "2a2350", "4a3a78", "7a5a96"), glow="d9c6ff", cloud="2e2857", bolts=((176, 5), (352, 8), (520, 11)),
    peaks=("473d73", "352f5f", "28254d"), trees=("2b3355", "212a4a", "171e39"), trunk="231d38",
    ground=("474a6b", "373a5a", "292c49", "1d1f38"), path=("7a7196", "605a80", "464466"), rock="4c4b72", rain=1, bolt="fff3b8")


def thunder_peak(p):
    img, hz = Image.new("RGB", (W, H)), 208
    bands(img, p["sky"], 0, hz + 20)
    d = ImageDraw.Draw(img)
    line = profile(5, 0.56, 62, 168)
    line = [y - 46 * max(0, 1 - abs(x - MID - 40) / 74) for x, y in enumerate(line)]  # the Peak itself
    ridge(img, line, hz + 20, p["peaks"][0], p["glow"])
    clouds(img, p["cloud"], p["glow"], -6, 40, 3, 15, 34)
    for x, seed in p["bolts"]:
        bolt(img, x, 34, int(line[min(W, x)]) + 14, p["bolt"], seed, width=2 if p["rain"] else 1)
    ridge(img, profile(9, 0.52, 122, 190), hz + 20, p["peaks"][1], p["glow"])
    haze(img, p["sky"][3], 156, 214, 0.7, 0.7)
    ridge(img, [y + 14 * max(0, 1 - abs(x - MID) / 120) for x, y in enumerate(profile(14, 0.5, 164, 204))], hz + 20, p["peaks"][2], p["glow"])
    rng = random.Random(4)
    for x in list(range(4, W, 17)):
        if abs(x - MID) > 34:
            pine(d, rng, x + rng.uniform(-5, 5), hz + rng.uniform(0, 5), rng.uniform(22, 38), p["trees"][0], p["glow"], p["trunk"], p["rain"])
    haze(img, p["sky"][3], hz - 22, hz + 16, 2.2, 0.5)
    sides = ground(img, hz, p["ground"], p["path"], bend=52)
    for r, x, y, u in scatter(hz, 330, 12):
        left, right = sides(y)
        if not left - 5 < x < right + 5:
            c = p["ground"][min(3, int(u * 3.2))]
            for k in (-1, 0, 1):
                d.line([(x + k * (1 + u), y), (x + k * (2 + 2 * u) - 5 * p["rain"] * u, y - (2 + 6 * u) * (1 if k == 0 else 0.7))], fill=lit(c, p["glow"], 0.22) if r.random() < 0.5 else dark(c, 0.25))
        elif r.random() < 0.35:
            d.ellipse((x - 1 - u, y - 0.6 - u * 0.5, x + 1 + u, y + 0.6 + u * 0.5), fill=dark(p["path"][1], 0.22))
    for x, h in ((42, 92), (122, 76), (196, 58), (486, 60), (560, 80), (628, 96)):
        pine(d, rng, x, hz + 14 + h * 0.36, h, p["trees"][1], p["glow"], p["trunk"], p["rain"])
    # A lightning-struck trunk, split and still glowing.
    x, foot = 226, 274
    t = dark(p["trunk"], 0.15)
    d.polygon([(x - 6, foot), (x - 5, foot - 44), (x - 12, foot - 66), (x - 3, foot - 52), (x, foot - 30), (x + 5, foot - 56), (x + 9, foot - 74), (x + 7, foot - 40), (x + 7, foot)], fill=t)
    d.line([(x, foot - 28), (x + 1, foot - 6)], fill=rgb("ff9a4a"), width=2)
    d.line([(x - 5, foot - 42), (x - 5, foot - 4)], fill=lit(t, p["glow"], 0.3))
    for x, y, r in ((150, 330, 15), (172, 338, 8), (470, 292, 10), (530, 352, 18), (92, 292, 11), (590, 300, 12)):
        rock(d, x, y, r, p["rock"], p["glow"])
    for x, h in ((-2, 210), (648, 220)):
        pine(d, rng, x, 372, h, p["trees"][2], p["glow"], p["trunk"], p["rain"])
    if p["rain"]:
        specks(img, (mix(rgb("9a94cf"), rgb("3a3566"), 0.35), "6f6aa6"), 210, (0, 0, W, H), 2, (-4, 13))
    return img


# MARK: Jade Serpent Marsh

MARSH = dict(
    sky=("7fb8a4", "a5cfb0", "cfe3bd", "eef0cf"), glow="fbf7d8", disc=(300, 86, 26), halo=0.5,
    far=("9cc4a8", "7fae93"), tree=("5f8f74", "3f6d58", "2a5044"), moss=("8fb77a", "6b9a63"),
    water=("bfdcb8", "8fc0a0", "5f9e88", "3c7c70"), pad=("7db25f", "5c964f"), lily=("fffaf0", "f5c9d8"), mist="eaf4dc", flies=())
MARSH_BOSS = dict(
    sky=("081f2b", "0f3a41", "1d5a55", "3f8068"), glow="d8ffc9", disc=(338, 90, 40), halo=0.34,
    far=("1f5552", "174446"), tree=("174244", "103338", "0a242b"), moss=("2f6a50", "1f5145"),
    water=("4c9a7c", "24685f", "144a4c", "0b323a"), pad=("2c7350", "1d5944"), lily=("eaffdf", "9df0b4"), mist="2d7566", flies=("c9ff9a", "8affc0"))


def mangrove(d, rng, x, foot, height, color, glow, moss, spread=1.0):
    """A bent marsh tree on stilted roots, hung with moss."""
    c = rgb(color)
    w = max(3, height / 13)
    for side in (-1, -0.45, 0.35, 0.95):
        d.line([(x, foot - height * 0.2), (x + side * w * 2.1, foot - height * 0.07), (x + side * w * 3, foot + 2)], fill=dark(c, 0.15) if side > 0 else c, width=max(2, int(w * 0.45)))
    lean = rng.uniform(-0.12, 0.12)
    joints = [(x, foot - height * 0.15), (x + lean * height, foot - height * 0.45), (x + lean * height * 0.4, foot - height * 0.78)]
    d.line(joints, fill=c, width=int(w * 1.3), joint="curve")
    d.line([(a - w * 0.4, b) for a, b in joints], fill=lit(c, glow, 0.25), width=max(1, int(w * 0.25)))
    tops = []
    for k in range(6):
        side = -1 if k % 2 else 1
        a = joints[1 + k % 2]
        tip = (a[0] + side * height * rng.uniform(0.2, 0.42) * spread, a[1] - height * rng.uniform(0.12, 0.34))
        d.line([a, tip], fill=c, width=max(1, int(w * 0.4)))
        tops.append(tip)
    tops.append((joints[2][0], joints[2][1] - height * 0.1))
    for tx, ty in tops:
        r = height * rng.uniform(0.13, 0.2)
        d.ellipse((tx - r * 1.7, ty - r * 0.7, tx + r * 1.7, ty + r * 0.6), fill=dark(c, 0.12))
        d.ellipse((tx - r * 1.5, ty - r * 0.75, tx + r * 1.1, ty + r * 0.2), fill=mix(c, rgb(moss[1]), 0.55))
        d.ellipse((tx - r * 1.1, ty - r * 0.75, tx + r * 0.3, ty - r * 0.2), fill=mix(c, rgb(moss[0]), 0.7))
        for _ in range(int(r / 2)):
            hx = tx + rng.uniform(-1.4, 1.4) * r
            d.line([(hx, ty + r * 0.3), (hx, ty + r * rng.uniform(0.8, 2.1))], fill=rgb(moss[1]))


def lily_pad(d, rng, x, y, r, pad, lily, flower):
    c = rgb(pad[0])
    d.ellipse((x - r, y - r * 0.36 + 1, x + r, y + r * 0.36 + 2), fill=dark(pad[1], 0.45))
    d.ellipse((x - r, y - r * 0.36, x + r, y + r * 0.36), fill=rgb(pad[1]))
    d.ellipse((x - r * 0.9, y - r * 0.32, x + r * 0.7, y + r * 0.2), fill=c)
    a = rng.uniform(-0.6, 0.6)
    d.polygon([(x, y), (x + r * math.cos(a), y + r * 0.4 * math.sin(a) - 1), (x + r * math.cos(a + 0.5), y + r * 0.4 * math.sin(a + 0.5) + 1)], fill=dark(pad[1], 0.45))
    if flower:
        s = r * 0.5
        for k, (dx, up) in enumerate(((-1, 0.5), (1, 0.5), (-0.6, 1), (0.6, 1), (0, 1.25))):
            d.polygon([(x - s * 0.35, y), (x + dx * s, y - up * s), (x + s * 0.35, y)], fill=rgb(lily[0]) if k % 2 == 0 else mix(rgb(lily[0]), rgb(lily[1]), 0.6))
        d.line([(x - s * 0.2, y - 1), (x + s * 0.2, y - 1)], fill=rgb("f3c04a"), width=1)


def serpent_marsh(p):
    img, hz = Image.new("RGB", (W, H)), 204
    bands(img, p["sky"], 0, hz)
    disc(img, *p["disc"], p["glow"], p["halo"])
    d = ImageDraw.Draw(img)
    rng = random.Random(7)
    for layer, c in enumerate(p["far"]):
        for x in range(-10, W + 20, 13 + layer * 6):
            r, top = rng.uniform(12, 22) + layer * 3, hz - 26 + layer * 9 - rng.uniform(0, 24)
            d.ellipse((x - r, top - r * 0.7, x + r, top + r), fill=rgb(c))
            d.rectangle((x - r, top, x + r, hz), fill=rgb(c))
    haze(img, p["mist"], hz - 48, hz + 10, 0.5, 0.75)
    bands(img, p["water"], hz, H, 0.9)
    px = img.load()
    # Still water: the far bank and the light mirrored, broken by flat ripples.
    for y in range(hz, hz + 70):
        for x in range(W):
            sy = hz - 1 - int((y - hz) * 1.25)
            if (y * 3 + int(math.sin(x / 31 + y / 5) * 3)) % 5 < 3 and sy > 0:
                px[x, y] = mix(px[x, y], px[(x + int(math.sin(y / 2.2) * 2)) % W, sy], 0.42 * (1 - (y - hz) / 90))
    cx = p["disc"][0]
    for y in range(hz + 3, H - 20, 4):
        w = 8 + (y - hz) * 0.24 + 7 * math.sin(y * 1.7)
        if w > 3:
            d.line([(cx - w + 5 * math.sin(y), y), (cx + w + 5 * math.sin(y), y)], fill=mix(px[cx, y], rgb(p["glow"]), 0.4))
    for r, x, y, u in scatter(hz, 120, 5):
        w = 5 + 26 * u * r.random()
        d.line([(x - w, y), (x + w, y)], fill=mix(px[max(0, min(W - 1, int(x))), int(y)], rgb(p["water"][0]), 0.45))
    for x, h in ((26, 96), (92, 74), (150, 56), (478, 58), (536, 78), (606, 100)):
        mangrove(d, rng, x, hz + 6 + h * 0.18, h, p["tree"][0], p["glow"], p["moss"])
    haze(img, p["mist"], hz - 16, hz + 26, 2.9, 0.6)
    # A mossy bank where the fighters stand, low and wide, with the water still round it.
    bank = [(x, 262 - 17 * math.sin(math.pi * max(0, min(1, (x - 40) / 560))) + 3 * math.sin(x / 11) + 2 * math.sin(x / 5)) for x in range(40, 601, 4)]
    low = [(x, 330 + 20 * math.sin(math.pi * (x - 40) / 560) + 4 * math.sin(x / 13)) for x in range(600, 39, -4)]
    d.polygon([(x, y + 7) for x, y in bank + low], fill=dark(p["water"][3], 0.35))
    d.polygon(bank + low, fill=rgb(p["moss"][1]))
    d.polygon(bank + [(x, y - 26 - 6 * math.sin(x / 17)) for x, y in low], fill=mix(rgb(p["moss"][0]), rgb(p["moss"][1]), 0.35))
    d.polygon(bank + [(x, y - 52 - 4 * math.sin(x / 9)) for x, y in low], fill=rgb(p["moss"][0]))
    for r, x, y, u in scatter(250, 230, 9, 1.0):
        if 60 < x < 580 and y < 326 + 16 * math.sin(math.pi * (x - 40) / 560):
            c = lit(p["moss"][0], p["glow"], 0.25) if r.random() < 0.5 else dark(p["moss"][1], 0.22)
            for k in (-1, 0, 1):
                d.line([(x + k, y), (x + k * 2.5, y - r.uniform(2, 5))], fill=c)
    for x, y, r in ((30, 352, 24), (92, 374, 30), (176, 380, 20), (246, 368, 15), (322, 384, 24), (404, 374, 17), (470, 382, 26), (560, 366, 28), (622, 344, 20), (20, 296, 13), (628, 290, 13), (44, 262, 9), (600, 258, 9)):
        lily_pad(d, rng, x, y, r, p["pad"], p["lily"], r in (24, 15, 17, 28, 13, 30))
    for side, x0 in ((1, 0), (-1, W)):
        for k in range(22):  # reeds in the near corners
            x = x0 + side * rng.uniform(-4, 62)
            h = rng.uniform(60, 130) * (1 - abs(x - x0) / 110)
            d.line([(x, H), (x + side * 7, H - h)], fill=rgb(p["tree"][1 + k % 2]), width=2)
            if k % 4 == 0:
                d.line([(x + side * 6, H - h - 8), (x + side * 7, H - h + 7)], fill=mix(rgb("8a5a34"), rgb(p["tree"][1]), 0.35), width=4)
    mangrove(d, rng, 4, 330, 260, p["tree"][2], p["glow"], p["moss"], 0.9)
    mangrove(d, rng, 640, 336, 270, p["tree"][2], p["glow"], p["moss"], 0.9)
    if p["flies"]:
        specks(img, p["flies"], 46, (0, 120, W, H), 3, glow=True)
    return img


# MARK: Mirror Palace

PALACE = dict(
    wall=("6d5236", "4f3a2c"), panel="8a6840", glow="ffeab0", bronze="b98a48", trim="e3bd6a", floor=("c9a368", "a37f50", "7a5c40", "573f32"),
    mirror=("dff0ea", "a9cfcf", "6f9da6"), sky=("f2dca2", "ffeec0"), lamp="ffcf6a", drape="9c3b32")
PALACE_BOSS = dict(
    wall=("2f2140", "20172f"), panel="433055", glow="ffb0c0", bronze="6d4a68", trim="c0708a", floor=("8a4a6e", "5f3657", "412845", "2a1c34"),
    mirror=("ffd9e4", "c8607f", "6d2f56"), sky=("7a2142", "d2486a"), lamp="ff6a86", drape="5a1836")


def mirror_palace(p):
    img, hz = Image.new("RGB", (W, H)), 206
    bands(img, (p["wall"][1], p["wall"][0]), 0, hz, 1.2)
    d = ImageDraw.Draw(img)
    # Coffered ceiling running to the vanishing point.
    for k in range(-9, 10):
        d.line([(MID + k * 15, 62), (MID + k * 92, 0)], fill=dark(p["wall"][1], 0.35), width=2)
    for y in (4, 22, 38, 50, 58):
        d.line([(0, y), (W, y)], fill=dark(p["wall"][1], 0.35), width=2 if y < 40 else 1)
    d.rectangle((0, 62, W, 70), fill=rgb(p["bronze"]))
    d.line([(0, 62), (W, 62)], fill=rgb(p["trim"]))
    for x in range(-4, W, 22):
        d.rectangle((x, 72, x + 12, 77), fill=dark(p["bronze"], 0.3))
    # The great round mirror at the end of the hall, on a dais.
    light_pool(img, MID, 138, 150, 92, p["lamp"], 0.42, 0.2)
    d.ellipse((MID - 60, 78, MID + 60, 198), fill=dark(p["bronze"], 0.45))
    d.ellipse((MID - 57, 80, MID + 57, 194), fill=rgb(p["bronze"]))
    d.arc((MID - 57, 80, MID + 57, 194), 150, 300, fill=rgb(p["trim"]), width=3)
    for k in range(24):
        a = k * math.pi / 12
        d.rectangle((MID + 51 * math.cos(a) - 1, 137 + 51 * math.sin(a) - 1, MID + 51 * math.cos(a) + 1, 137 + 51 * math.sin(a) + 1), fill=rgb(p["trim"]))
    px = img.load()
    for y in range(92, 183):
        for x in range(MID - 45, MID + 46):
            u, v = (x - MID) / 45, (y - 137) / 45
            if u * u + v * v < 1:
                t = (BAYER[y % 4][x % 4] + 0.5) / 16
                s = (u + v) * 0.8 + 0.5 + (t - 0.5) * 0.35
                c = rgb(p["mirror"][0] if s < 0.18 else p["mirror"][1] if s < 0.85 else p["mirror"][2])
                if -0.52 < u + v < -0.34 or -0.24 < u + v < -0.17:
                    c = mix(c, (255, 255, 255), 0.55)
                px[x, y] = c
    if p is PALACE_BOSS:  # the mirror is cracked, and light leaks through it
        rng = random.Random(3)
        for a in (0.3, 1.2, 2.2, 3.4, 4.3, 5.4):
            pts, r = [(MID + 6, 130)], 0
            while r < 40:
                r += rng.uniform(7, 13)
                pts.append((MID + 6 + math.cos(a + rng.uniform(-0.25, 0.25)) * r, 130 + math.sin(a + rng.uniform(-0.25, 0.25)) * r))
            d.line(pts, fill=rgb("3d1230"), width=1)
    for step, (half, h) in enumerate(((74, 5), (88, 5), (104, 6))):
        y = 190 + step * 5
        d.rectangle((MID - half, y, MID + half, y + h), fill=lit(p["bronze"], p["glow"], 0.12) if step % 2 == 0 else rgb(p["bronze"]))
        d.line([(MID - half, y), (MID + half, y)], fill=rgb(p["trim"]))
    # Side walls: tall standing mirrors between columns, smaller toward the end.
    for side in (-1, 1):
        for k, (near, w, top, foot) in enumerate(((96, 15, 78, 204), (134, 22, 70, 212), (190, 32, 56, 226))):
            x = MID + side * (near + w * 0.9)
            d.rectangle((x - w / 2 - 2, top + 26, x + w / 2 + 2, foot - 14), fill=rgb(p["bronze"]))
            d.rectangle((x - w / 2, top + 28, x + w / 2, foot - 16), fill=rgb(p["mirror"][2]))
            d.polygon([(x - w / 2, foot - 16), (x - w / 2, foot - 50), (x + w / 2, top + 40), (x + w / 2, top + 72)], fill=rgb(p["mirror"][1]))
            d.line([(x - w / 2, foot - 60), (x + w / 2, top + 32)], fill=rgb(p["mirror"][0]))
    # A floor polished like the mirrors: tiles in perspective and everything above it reflected.
    bands(img, p["floor"], hz, H, 0.9)
    px = img.load()
    for y in range(hz, H):
        for x in range(W):
            sy = hz - 1 - int((y - hz) * 0.95)
            t = (BAYER[y % 4][x % 4] + 0.5) / 16
            if sy > 0 and t < 0.75 - (y - hz) / 260:
                px[x, y] = mix(px[x, y], px[x, sy], 0.34)
    for k in range(-16, 17):
        d.line([(MID + k * 22, hz), (MID + k * 118, H)], fill=dark(p["floor"][2], 0.12))
    y, gap = hz + 3.0, 4.0
    while y < H:
        d.line([(0, y), (W, y)], fill=dark(p["floor"][2], 0.12))
        d.line([(0, y + 1), (W, y + 1)], fill=mix(px[MID, min(H - 1, int(y) + 1)], rgb(p["glow"]), 0.16))
        y += gap
        gap *= 1.42
    light_pool(img, MID, 262, 170, 62, p["glow"], 0.36, 0.15)
    for x, w, top, foot in ((214, 15, 64, 216), (462, 15, 64, 216), (150, 24, 52, 242), (526, 24, 52, 242), (62, 38, 16, 292), (614, 38, 16, 292)):
        pillar(d, x, top, foot, w, p["bronze"], p["glow"], p["trim"])
        if w > 20:  # drapes tied against the columns
            s = 1 if x < MID else -1
            c = rgb(p["drape"])
            d.polygon([(x + s * w * 0.5, top), (x + s * w * 2.0, top), (x + s * w * 1.2, top + w * 2.2), (x + s * w * 0.62, top + w * 3.3), (x + s * w * 0.5, top + w * 3.2)], fill=c)
            d.polygon([(x + s * w * 0.5, top), (x + s * w * 1.0, top), (x + s * w * 0.7, top + w * 3.2), (x + s * w * 0.5, top + w * 3.2)], fill=dark(c, 0.3))
            d.line([(x + s * w * 0.5, top + w * 3.2), (x + s * w * 0.7, top + w * 3.25)], fill=rgb(p["trim"]), width=3)
    for x, y, r in ((214, 116, 7), (462, 116, 7), (106, 116, 11), (570, 116, 11)):
        lantern(img, x + (16 if x < MID else -16), y, r, p["lamp"], p["glow"])
    return img


# MARK: Ember Wastes

EMBER = dict(
    sky=("5a3b4a", "8a4f4c", "c4744c", "efb06a"), glow="ffe0a0", cloud="6a4450", far=("8a5550", "6a4148", "4d333f"),
    ash=("a07a6c", "86645e", "684c50", "4a3841"), path=("c79f84", "ab8371", "86655f"), lava=("fff0a0", "ff9a3c", "d9482c"), rock="5e4a54", embers=60, erupt=0)
EMBER_BOSS = dict(
    sky=("1c0d1c", "44142a", "86242c", "e0562c"), glow="ffc060", cloud="2f1626", far=("5a1f30", "421a2b", "2c1424"),
    ash=("5f3440", "4a2a38", "361f2e", "241624"), path=("8a4c48", "6d3b40", "4d2b36"), lava=("fff6b8", "ffb040", "f0502a"), rock="3a2434", embers=170, erupt=1)


def crack(d, rng, x, y, length, u, lava):
    """A glowing fissure: a zigzag with a hot core."""
    pts = [(x, y)]
    for _ in range(5):
        x += length * rng.uniform(0.12, 0.28) * rng.choice((1, 1, 1, -0.4))
        y += (2 + 7 * u) * rng.uniform(-0.8, 1.1)
        pts.append((x, y))
    w = 1 + int(3.4 * u)
    d.line(pts, fill=rgb(lava[2]), width=w + 2)
    d.line(pts, fill=rgb(lava[1]), width=w)
    if w > 1:
        d.line(pts[1:-1], fill=rgb(lava[0]), width=max(1, w - 2))


def ember_wastes(p):
    img, hz = Image.new("RGB", (W, H)), 206
    bands(img, p["sky"], 0, hz + 10)
    cone, cy = 372, 70
    light_pool(img, cone, cy + 10, 150, 90, p["lava"][1], 0.35 + 0.3 * p["erupt"], 0.24)
    clouds(img, p["cloud"], p["lava"][1], -8, 40, 6, 15, 36)
    d = ImageDraw.Draw(img)
    # Smoke, then the volcano with lava down its flanks.
    rng = random.Random(9)
    for k in range(15):
        r = 9 + k * 2.6
        sx, sy = cone + 4 * math.sin(k) - k * 7, cy - 4 - k * 5
        c = mix(rgb(p["cloud"]), rgb(p["lava"][1]), max(0, 0.42 - k * 0.05))
        d.ellipse((sx - r, sy - r * 0.8, sx + r, sy + r * 0.8), fill=c)
        d.ellipse((sx - r * 0.8, sy - r * 0.7, sx + r * 0.3, sy + r * 0.2), fill=lit(c, p["glow"], 0.12))
    noise = profile(31, 0.55, -5, 5)
    line = [min(hz + 10, cy + max(0, abs(x - cone) - 17) ** 0.86 * 1.62 + noise[x]) for x in range(W + 1)]
    ridge(img, line, hz + 10, p["far"][0], p["lava"][1])
    d.ellipse((cone - 18, cy - 6, cone + 18, cy + 5), fill=rgb(p["lava"][1]))
    d.ellipse((cone - 12, cy - 4, cone + 12, cy + 2), fill=rgb(p["lava"][0]))
    if p["erupt"]:
        for k in range(60):
            a, r = rng.uniform(-2.5, -0.64), rng.uniform(8, 66)
            x, y = cone + math.cos(a) * r, cy + math.sin(a) * r * 0.9
            d.line([(x, y), (x - math.cos(a) * 4, y - math.sin(a) * 4)], fill=rgb(p["lava"][k % 3]), width=2 if r < 40 else 1)
    for start, drift in ((-9, -1.05), (2, 0.18), (11, 1.1)):
        pts, x, y = [], cone + start, cy + 2
        while y < hz - 4:
            pts.append((x, y))
            y += 9
            x += drift * 5 + rng.uniform(-4, 4)
        d.line(pts, fill=rgb(p["lava"][2]), width=4)
        d.line(pts, fill=rgb(p["lava"][1]), width=2)
        d.line(pts[: len(pts) // 2], fill=rgb(p["lava"][0]), width=1)
    ridge(img, profile(17, 0.6, 150, 198), hz + 10, p["far"][1], p["lava"][1])
    haze(img, p["sky"][3], 172, 214, 1.4, 0.55)
    for x, w, h in ((28, 24, 88), (84, 15, 54), (152, 19, 68), (196, 10, 34), (470, 13, 42), (524, 22, 78), (590, 16, 56), (630, 26, 96)):
        c = rgb(p["far"][2])  # basalt spires
        d.polygon([(x - w, hz + 6), (x - w * 0.55, hz - h * 0.6), (x - w * 0.2, hz - h), (x + w * 0.2, hz - h * 0.82), (x + w * 0.6, hz - h * 0.4), (x + w, hz + 6)], fill=c)
        d.polygon([(x - w * 0.2, hz - h), (x + w * 0.2, hz - h * 0.82), (x + w * 0.6, hz - h * 0.4), (x + w, hz + 6), (x + w * 0.1, hz + 6)], fill=dark(c, 0.3))
        d.line([(x - w * 0.55, hz - h * 0.6), (x - w * 0.2, hz - h)], fill=lit(c, p["lava"][1], 0.45))
    sides = ground(img, hz, p["ash"], p["path"], bend=40, seed=5, rough=1.3)
    for r, x, y, u in scatter(hz, 46, 8, 0.7):
        left, right = sides(y)
        if x < left - 30 or x > right + 6:
            light_pool(img, x + 14 * u + 6, y, 18 + 46 * u, 6 + 13 * u, p["lava"][1], 0.3, 0.2)
            crack(d, r, x, y, 18 + 60 * u, u, p["lava"])
    for r, x, y, u in scatter(hz, 260, 10):
        c = p["ash"][min(3, int(u * 3.2))]
        w = 1 + 4 * u * r.random()
        d.ellipse((x - w, y - w * 0.4, x + w, y + w * 0.4), fill=dark(c, 0.3) if r.random() < 0.6 else lit(c, p["glow"], 0.2))
    for x, y, r in ((132, 322, 16), (156, 330, 8), (500, 296, 11), (552, 348, 21), (60, 288, 13), (606, 306, 13)):
        rock(d, x, y, r, p["rock"], p["lava"][1])
    for x, foot, w, h in ((8, 372, 46, 214), (640, 380, 50, 236)):
        c = dark(p["far"][2], 0.15)
        d.polygon([(x - w, foot), (x - w * 0.6, foot - h * 0.55), (x - w * 0.15, foot - h), (x + w * 0.25, foot - h * 0.8), (x + w * 0.6, foot - h * 0.35), (x + w, foot)], fill=c)
        d.polygon([(x - w * 0.15, foot - h), (x + w * 0.25, foot - h * 0.8), (x + w * 0.6, foot - h * 0.35), (x + w, foot), (x + w * 0.1, foot)], fill=dark(c, 0.3))
        crack(d, rng, x - w * 0.1, foot - h * 0.4, w * 1.4, 0.35, p["lava"])
    specks(img, p["lava"][:2] + (p["lava"][1],), p["embers"], (0, 20, W, H - 10), 14, glow=True)
    return img


# MARK: Frost Peak Monastery

FROST = dict(
    sky=("7fa6d2", "a8c6e2", "d3e2ee", "f6f0ea"), glow="fff8e6", peaks=("a9bfdb", "8ea9cb"), snow="f8fbff",
    sea=("e9f0f7", "cfdcec"), wall="d9c9b6", wood="8a4a42", tile="4f6a86", trim="d8b25e", ground=("f1f6fb", "dbe6f2", "bfd0e5", "9db3d1"),
    path=("cfd6e0", "b7c1d1", "97a5bd"), pine=("4d7480", "355a68"), stone="8f9db5", flakes=90, streak=(0, 0), lamp="ffb35c", aurora=())
FROST_BOSS = dict(
    sky=("0b1236", "16245a", "2b4482", "5a7fb0"), glow="cfe6ff", peaks=("33508c", "273f77"), snow="b9d2f2",
    sea=("5470a6", "3e578d"), wall="6a6a92", wood="3a2c58", tile="22335f", trim="8fb6e6", ground=("8ea9d4", "7189bb", "546b9f", "3b4e80"),
    path=("7482ab", "5e6b97", "485480"), pine=("22406a", "172c50"), stone="4c5f8e", flakes=330, streak=(-9, 5), lamp="8fe6ff", aurora=("6affc8", "7aa6ff", "c48aff"))


def frost_peak(p):
    img, hz = Image.new("RGB", (W, H)), 210
    bands(img, p["sky"], 0, hz)
    d, px = ImageDraw.Draw(img), img.load()
    for k, c in enumerate(p["aurora"]):
        for x in range(W):
            mid = 40 + k * 17 + 15 * math.sin(x / 70 + k * 1.3) + 6 * math.sin(x / 23 + k)
            for y in range(max(0, int(mid - 30)), int(mid + 9)):
                v = (y - mid + 30) / 39 * (0.55 + 0.3 * math.sin(x / 9 + k))
                if v > (BAYER[y % 4][x % 4] + 0.5) / 16:
                    px[x, y] = mix(px[x, y], rgb(c), 0.3)
    line = [y - 40 * max(0, 1 - abs(x - 214) / 82) - 26 * max(0, 1 - abs(x - 520) / 70) for x, y in enumerate(profile(23, 0.56, 74, 158))]
    ridge(img, line, hz, p["peaks"][0], snow=p["snow"], snow_depth=30)
    ridge(img, profile(27, 0.56, 128, 186), hz, p["peaks"][1], snow=p["snow"], snow_depth=16)
    # The sea of clouds the monastery stands in.
    rng = random.Random(5)
    for row, y in enumerate((172, 184, 196)):
        for x in range(-20, W + 30, 26):
            r = rng.uniform(15, 27)
            d.ellipse((x - r * 1.4, y - r * 0.45, x + r * 1.4, y + r), fill=rgb(p["sea"][0]))
            d.ellipse((x - r * 1.2, y - r * 0.12, x + r * 1.4, y + r), fill=mix(rgb(p["sea"][0]), rgb(p["sea"][1]), 0.4 + 0.3 * row))
    # The monastery: a hall of three roofs on a terrace, with two lower wings.
    cx = MID
    for side in (-1, 1):
        x = cx + side * 104
        d.rectangle((x - 34, 166, x + 34, 204), fill=rgb(p["wall"]))
        for k in range(-3, 4):
            d.rectangle((x + k * 10 - 1, 166, x + k * 10 + 1, 204), fill=rgb(p["wood"]))
        roof(d, x, 168, 48, 24, p["tile"], p["glow"], p["trim"], p["snow"])
    for half, top, foot, r_half, rise in ((58, 160, 206, 84, 30), (42, 124, 142, 62, 26), (27, 92, 108, 42, 24)):
        d.rectangle((cx - half, top, cx + half, foot), fill=rgb(p["wall"]))
        d.rectangle((cx + half * 0.35, top, cx + half, foot), fill=dark(p["wall"], 0.14))
        for k in range(7):
            x = cx - half + k * half / 3
            d.rectangle((x - 2, top, x + 1, foot), fill=rgb(p["wood"]))
            d.line([(x - 2, top), (x - 2, foot)], fill=lit(p["wood"], p["glow"], 0.25))
        roof(d, cx, top + 2, r_half, rise, p["tile"], p["glow"], p["trim"], p["snow"])
    d.rectangle((cx - 13, 172, cx + 13, 206), fill=dark(p["wood"], 0.45))
    d.rectangle((cx - 10, 176, cx + 10, 206), fill=mix(rgb(p["lamp"]), rgb(p["wood"]), 0.25))
    d.line([(cx, 64), (cx, 78)], fill=rgb(p["trim"]), width=3)
    d.rectangle((cx - 166, 204, cx + 166, 212), fill=rgb(p["stone"]))
    d.line([(cx - 166, 204), (cx + 166, 204)], fill=rgb(p["snow"]), width=3)
    sides = ground(img, hz, p["ground"], p["path"], bend=16, spread=92, seed=3, rough=0.7)
    # Worn steps up to the hall.
    y, gap = hz + 2.0, 3.0
    while y < H:
        left, right = sides(min(H - 1, int(y)))
        d.line([(left + 3, y), (right - 3, y)], fill=dark(p["path"][2], 0.15))
        d.line([(left + 3, y + 1), (right - 3, y + 1)], fill=lit(p["path"][0], p["snow"], 0.5))
        y += gap
        gap *= 1.22
    for r, x, y, u in scatter(hz, 150, 13):
        left, right = sides(y)
        if not left - 8 < x < right + 8:
            w = 4 + 24 * u * r.random()
            c = p["ground"][min(3, int(u * 3.2))]
            d.line([(x - w, y), (x + w, y)], fill=dark(c, 0.09) if r.random() < 0.6 else lit(c, p["snow"], 0.6))
    for x, h in ((26, 78), (74, 62), (120, 50), (556, 52), (600, 66), (640, 80)):
        pine(d, rng, x, hz + 8 + h * 0.2, h, p["pine"][0], p["glow"], "5a4650", 1 if p["aurora"] else 0, p["snow"])
    # Stone lanterns along the way, and drifted rocks.
    for x, y, s in ((236, 254, 0.8), (430, 254, 0.8), (170, 316, 1.35), (500, 316, 1.35)):
        light_pool(img, x, y - 21 * s, 30 * s, 25 * s, p["lamp"], 0.36, 0.24)
        st = rgb(p["stone"])
        d.rectangle((x - 3 * s, y - 15 * s, x + 3 * s, y), fill=st)
        d.rectangle((x + 0.5 * s, y - 15 * s, x + 3 * s, y), fill=dark(st, 0.25))
        d.rectangle((x - 7 * s, y - 3 * s, x + 7 * s, y), fill=dark(st, 0.12))
        d.rectangle((x - 6 * s, y - 26 * s, x + 6 * s, y - 15 * s), fill=st)
        d.rectangle((x - 3 * s, y - 24 * s, x + 3 * s, y - 17 * s), fill=rgb(p["lamp"]))
        d.polygon([(x - 11 * s, y - 25 * s), (x - 5 * s, y - 32 * s), (x + 5 * s, y - 32 * s), (x + 11 * s, y - 25 * s)], fill=dark(st, 0.2))
        d.polygon([(x - 10 * s, y - 27 * s), (x - 5 * s, y - 34 * s), (x + 5 * s, y - 34 * s), (x + 10 * s, y - 27 * s)], fill=rgb(p["snow"]))
    for x, y, r in ((116, 344, 15), (92, 350, 9), (556, 350, 17), (60, 286, 10), (600, 284, 11)):
        rock(d, x, y, r, p["stone"], p["glow"], p["snow"])
    for x, h in ((-4, 236), (646, 246)):
        pine(d, rng, x, 384, h, p["pine"][1], p["glow"], "4a3a48", 1 if p["aurora"] else 0, p["snow"])
    specks(img, (p["snow"], "ffffff"), p["flakes"], (0, 0, W, H), 6, p["streak"])
    return img


# MARK: The sect gate

def sect_gate():
    """The menus' Scene: a mountain sect's gate at night, its lanterns lit, stairs climbing beyond."""
    img, hz = Image.new("RGB", (W, H)), 236
    glow, lamp, stone = "ffe9b8", "ff9a3c", "4d4a6e"
    bands(img, ("0f0d24", "1b1838", "2e2752", "54406e"), 0, hz)
    specks(img, ("cfc8f2", "8f88c0", "fff6da"), 130, (0, 0, W, 150), 8)
    disc(img, 392, 62, 27, "fdf0cf", 0.32, 3.2)
    d = ImageDraw.Draw(img)
    ridge(img, [y - 58 * max(0, 1 - abs(x - 300) / 120) for x, y in enumerate(profile(41, 0.56, 104, 186))], hz, "3a3260", "a890d0")
    haze(img, "6a5488", 150, 206, 0.6, 0.6)
    ridge(img, profile(44, 0.54, 158, 216), hz, "2a2549", "8a78b8")
    rng = random.Random(6)
    for x in range(2, W, 19):
        if abs(x - 320) > 70:
            pine(d, rng, x + rng.uniform(-6, 6), hz + 4, rng.uniform(26, 46), "23264a", "8a88c0", "1d1a34")
    haze(img, "5a4a7c", 204, 246, 2.4, 0.55)
    # Stairs beyond the gate, up to a small lit hall.
    cx = 320
    d.rectangle((cx - 20, 164, cx + 20, 186), fill=rgb("5a3a44"))
    d.rectangle((cx - 5, 170, cx + 5, 186), fill=rgb("ffb95c"))
    roof(d, cx, 166, 34, 18, "2f3560", glow, "c99a4c")
    for k in range(15):
        y, half = 186 + k * 3.5, 16 + k * 3.1
        d.rectangle((cx - half, y, cx + half, y + 3.5), fill=mix(rgb("6a648e"), rgb("4a456c"), (k % 2) * 0.8))
        d.line([(cx - half, y), (cx + half, y)], fill=rgb("8f88b4"))
    ground(img, hz, ("5c5780", "4b466c", "3a3658", "2a2744"), None)
    # Flagstones to the gate, in perspective.
    for k in range(-13, 14):
        d.line([(cx + k * 15, hz), (cx + k * 74, H)], fill=rgb("332f50"))
    y, gap = hz + 3.0, 5.0
    while y < H:
        d.line([(0, y), (W, y)], fill=rgb("332f50"))
        d.line([(0, y + 1), (W, y + 1)], fill=mix(rgb("5c5780"), rgb("332f50"), (y - hz) / (H - hz)))
        y += gap
        gap *= 1.36
    # The gate: four red posts under three roofs, a name board, and lanterns.
    for x, top, foot, w in ((cx - 148, 112, 262, 13), (cx + 148, 112, 262, 13), (cx - 78, 84, 266, 17), (cx + 78, 84, 266, 17)):
        pillar(d, x, top, foot, w, "a83a3c", glow, "d9a44c")
    for a, b, y, h in ((-154, -72, 122, 9), (72, 154, 122, 9), (-84, 84, 92, 11), (-84, 84, 116, 7)):
        d.rectangle((cx + a, y, cx + b, y + h), fill=rgb("7a2c38"))
        d.line([(cx + a, y), (cx + b, y)], fill=rgb("d9a44c"))
        for x in range(cx + a + 6, cx + b - 4, 12):
            d.rectangle((x, y + 3, x + 5, y + h - 3), fill=rgb("3f6f7a"))
    roof(d, cx - 113, 118, 58, 24, "33406e", glow, "d9a44c")
    roof(d, cx + 113, 118, 58, 24, "33406e", glow, "d9a44c")
    roof(d, cx, 88, 110, 38, "3a487a", glow, "e6b45a")
    d.rectangle((cx - 27, 91, cx + 27, 119), fill=rgb("d9a44c"))
    d.rectangle((cx - 24, 94, cx + 24, 116), fill=rgb("232044"))
    for bx in (-15, 0, 15):  # brush marks, not real characters
        x = cx + bx
        d.line([(x - 5, 100), (x + 5, 100)], fill=rgb("f3cf7a"), width=2)
        d.line([(x, 97), (x - 1, 112)], fill=rgb("f3cf7a"), width=2)
        d.line([(x - 5, 107), (x + 5, 106 + bx % 4)], fill=rgb("f3cf7a"))
    for x, y, r in ((cx - 48, 146, 10), (cx + 48, 146, 10), (cx - 113, 150, 9), (cx + 113, 150, 9)):
        lantern(img, x, y, r, "e0523a", lamp)
    light_pool(img, cx, 292, 210, 56, lamp, 0.3, 0.16)
    # Guardian lions, reduced to their outlines, on plinths either side.
    for side in (-1, 1):
        x = cx + side * 196
        d.rectangle((x - 25, 282, x + 25, 312), fill=rgb(stone))
        d.rectangle((x - 28, 278, x + 28, 284), fill=lit(stone, glow, 0.2))
        d.rectangle((x + (6 if side < 0 else -25), 284, x + (25 if side < 0 else -6), 312), fill=dark(stone, 0.3))
        c = rgb("6f6a94")
        d.ellipse((x - 18, 246, x + 18, 282), fill=c)
        d.ellipse((x - side * 6 - 16, 222, x - side * 6 + 16, 252), fill=lit(c, lamp, 0.14))
        for k in range(8):
            a = k * math.pi / 4
            d.ellipse((x - side * 6 + 14 * math.cos(a) - 5, 237 + 13 * math.sin(a) - 5, x - side * 6 + 14 * math.cos(a) + 5, 237 + 13 * math.sin(a) + 5), fill=dark(c, 0.12))
        d.ellipse((x - side * 9 - 10, 228, x - side * 9 + 10, 248), fill=lit(c, lamp, 0.25))
        d.rectangle((x - side * 13 - 2, 235, x - side * 13, 237), fill=rgb("ffd27a"))
        d.line([(x - side * 17, 243), (x - side * 9, 244)], fill=dark(c, 0.5))
        d.rectangle((x - side * 14 - 4, 262, x - side * 14 + 4, 282), fill=lit(c, lamp, 0.14))
    for x, h in ((4, 250), (640, 262)):
        pine(d, rng, x, 392, h, "1a1c3a", "7a78b8", "15132a")
    specks(img, ("ffd27a", "ffb35c"), 26, (60, 130, W - 60, 350), 17, glow=True)
    # Lowered under more sky, where the game's title goes.
    low = Image.new("RGB", (W, H), rgb("0f0d24"))
    specks(low, ("cfc8f2", "8f88c0"), 30, (0, 0, W, 44), 9)
    low.paste(img.crop((0, 0, W, H - 44)), (0, 44))
    return low


PLACES = {
    "thunder_peak_foothills": lambda: thunder_peak(THUNDER), "thunder_peak_foothills_boss": lambda: thunder_peak(THUNDER_BOSS),
    "jade_serpent_marsh": lambda: serpent_marsh(MARSH), "jade_serpent_marsh_boss": lambda: serpent_marsh(MARSH_BOSS),
    "mirror_palace": lambda: mirror_palace(PALACE), "mirror_palace_boss": lambda: mirror_palace(PALACE_BOSS),
    "ember_wastes": lambda: ember_wastes(EMBER), "ember_wastes_boss": lambda: ember_wastes(EMBER_BOSS),
    "frost_peak_monastery": lambda: frost_peak(FROST), "frost_peak_monastery_boss": lambda: frost_peak(FROST_BOSS),
    "sect_gate": sect_gate,
}
