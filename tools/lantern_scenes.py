"""Lantern pixel Scenes (GDD 14af): the picture behind a screen that shows where the Cultivator is.

Each Scene is one 640 x 400 drawing. A battle's arena shows most of it and a phone's full screen
only the middle quarter, so the composition holds up cropped to its center: nothing that matters
sits near the left or right edge. The ground starts a little above the middle, because fighters
stand at about 60% of the arena's height, one above another when there are several.

A Region's Boss version is the same drawing under another light: only the palette and the weather
change (`Light`). Scenes sit behind outlined sprites, so they have no navy outlines, low contrast
in the middle and their detail toward the edges.

Run it to write the concept sheet: python3 tools/lantern_scenes.py
"""
import math
import random
from dataclasses import dataclass
from pathlib import Path

from PIL import Image, ImageDraw

from lantern_cultivators import hexrgb, mix

W, H = 640, 400
HORIZON = 206
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


@dataclass(frozen=True)
class Light:
    """One time of day and weather over a Region."""
    sky: tuple          # colors from the top of the sky to the horizon
    glow: str           # the sun or moon's color
    disc: tuple         # its center and radius
    hills: tuple        # far to near
    bamboo: tuple       # stalk color for each layer, far to near
    leaf: tuple         # leaf color for each layer, far to near
    mist: str
    mist_strength: float
    ground: tuple       # far to near
    path: tuple         # lit, base, shadow
    petals: tuple       # drifting leaves
    wind: float = 0.0   # how far stalks lean and leaves stream
    fireflies: str = ""
    rim: float = 0.35   # how strongly the light catches a stalk's edge
    halo: float = 0.55  # how far the disc's glow spreads


DAY = Light(
    sky=("8fc7b8", "b4dcc0", "dcefcf", "f4f4d8"), glow="fffbe2", disc=(352, 92, 30),
    hills=("a9d0bd", "8dbfa9"),
    bamboo=("9cc79c", "78ad7c", "548f5c", "356f47"), leaf=("a6cf9f", "80b67d", "5a9a58", "357746"),
    mist="e9f5dc", mist_strength=0.8,
    ground=("9fc48a", "7fae6f", "5f9357", "426f45"), path=("ddd0a0", "c9b987", "a8976a"),
    petals=("d5df8c", "a9c86a", "e8d58a"))

BOSS = Light(
    sky=("1d1638", "33204f", "5c2c5d", "93434f"), glow="ffd9a0", disc=(352, 96, 44),
    hills=("4a2b56", "3a2450"),
    bamboo=("55405f", "3f3a58", "2c3350", "1b2540"), leaf=("5d4766", "443f5e", "2e3b55", "1c2c46"),
    mist="8a4a6a", mist_strength=0.55,
    ground=("4b3a56", "3a334e", "2b2b45", "1d2038"), path=("8a6670", "6d5265", "4f3e56"),
    petals=("d98a52", "b85a4a", "e8b465"), wind=1.0, fireflies="b6f28a", rim=0.2, halo=0.3)


# MARK: Pieces

def dithered(img, box, color_at):
    """Fills a box pixel by pixel; color_at(x, y, threshold) gives a color or None to leave it."""
    px = img.load()
    for y in range(max(0, box[1]), min(H, box[3])):
        for x in range(max(0, box[0]), min(W, box[2])):
            c = color_at(x, y, (BAYER[y % 4][x % 4] + 0.5) / 16)
            if c:
                px[x, y] = c


def sky(img, light):
    """Flat bands of color that meet in a dither, as in the character sheets' few-tone shading."""
    steps = []
    colors = [hexrgb(c) for c in light.sky]
    for a, b in zip(colors, colors[1:]):
        steps += [a, mix(a, b, 0.5)]
    steps.append(colors[-1])

    def at(x, y, t):
        v = y / HORIZON * (len(steps) - 1)
        i = min(len(steps) - 1, int(v + (t - 0.5) * 0.7 + 0.5))
        return steps[max(0, i)]
    dithered(img, (0, 0, W, HORIZON + 30), at)
    # The disc, with two dithered rings of glow.
    (cx, cy, r), glow = light.disc, hexrgb(light.glow)
    px = img.load()
    for y in range(max(0, cy - r * 3), cy + r * 3):
        for x in range(cx - r * 3, cx + r * 3):
            d = math.hypot(x - cx, y - cy) / r
            t = (BAYER[y % 4][x % 4] + 0.5) / 16
            if d <= 1:
                px[x, y] = glow if d < 0.93 else mix(glow, px[x, y], 0.35)
            elif d < 2.9 and (2.9 - d) / 1.9 * light.halo > t:
                px[x, y] = mix(px[x, y], glow, 0.35 if light.halo > 0.4 else 0.2)


def hills(img, light):
    d = ImageDraw.Draw(img)
    for layer, color in enumerate(light.hills):
        base = HORIZON - 40 + layer * 22
        c = hexrgb(color)
        for x in range(W):
            # Tall karst towers, rounded on top, the kind bamboo country is painted with.
            h = 0
            for k in range(9):
                center = (k * 83 + layer * 41) % (W + 60) - 20
                width, height = 26 + (k * 13 + layer * 7) % 22, 34 + (k * 29) % 46
                u = abs(x - center) / width
                if u < 1:
                    h = max(h, height * (1 - u ** 3) - layer * 14)
            top = int(base - h - 5 * math.sin(x / 37 + layer))
            d.line([(x, top), (x, HORIZON + 30)], fill=c)
            d.point((x, top), fill=mix(c, hexrgb(light.glow), 0.3))


def mist(img, light, y0, y1, seed, strength):
    """A bank of mist: thickest at its middle, broken by slow waves."""
    c = hexrgb(light.mist)
    px = img.load()
    mid, half = (y0 + y1) / 2, (y1 - y0) / 2
    for y in range(max(0, y0), min(H, y1)):
        for x in range(W):
            wave = math.sin(x / 61 + seed) * 7 + math.sin(x / 23 + seed * 2.3) * 3
            v = (1 - abs(y - mid + wave) / half) * strength * light.mist_strength
            t = (BAYER[y % 4][x % 4] + 0.5) / 16
            if v > 0:
                step = 0.65 if v > 0.55 + t * 0.35 else 0.38 if v > 0.18 + t * 0.3 else 0
                if step:
                    px[x, y] = mix(px[x, y], c, step)


def leaf(d, x, y, angle, length, width, color, shade):
    """One bamboo leaf: a narrow blade with a darker lower half."""
    dx, dy = math.cos(angle), math.sin(angle)
    nx, ny = -dy, dx
    tip = (x + dx * length, y + dy * length)
    belly = (x + dx * length * 0.35, y + dy * length * 0.35)
    d.polygon([(x, y), (belly[0] + nx * width, belly[1] + ny * width), tip, (belly[0] - nx * width, belly[1] - ny * width)], fill=color)
    if width >= 1.5:
        d.polygon([(x, y), (belly[0] + nx * width, belly[1] + ny * width), tip], fill=shade)


def spray(d, rng, x, y, side, size, light, color, count=5):
    """A drooping fan of leaves at the end of a twig."""
    c = hexrgb(color)
    tones = (mix(c, hexrgb(light.glow), 0.22), c, mix(c, hexrgb(light.sky[0]), 0.12))
    shade = mix(c, (24, 20, 60), 0.28)
    ex, ey = x + side * size * 1.1, y - size * 0.25
    d.line([(x, y), (ex, ey)], fill=shade)
    for i in range(count):
        spread = (i / max(1, count - 1) - 0.4) * 1.9
        angle = (0.45 + spread * 0.55) if side > 0 else (math.pi - 0.45 - spread * 0.55)
        angle += rng.uniform(-0.15, 0.15)
        if light.wind:  # everything streams to the left, away from the Boss's side
            angle = angle * 0.45 + (math.pi * 0.93) * 0.55
        k = rng.uniform(0.35, 1)
        leaf(d, x + (ex - x) * k, y + (ey - y) * k, angle, size * rng.uniform(0.9, 1.35), size * 0.13, tones[i % 3], shade)


def stalk(d, rng, x, foot, thick, node, light, stem, leaf_color, lean=0.0, leaves=0.5):
    """A stalk from the top of the picture down to its foot: lit on the left, ringed at each node."""
    c = hexrgb(stem)
    lit, dark, ring = mix(c, hexrgb(light.glow), light.rim), mix(c, (24, 20, 60), 0.32), mix(c, (24, 20, 60), 0.5)
    lean -= light.wind * 0.05
    at = lambda y: x + (foot - y) * lean + light.wind * -10 * (1 - y / foot) ** 2
    for y in range(0, int(foot)):
        left = round(at(y) - thick / 2)
        d.line([(left, y), (left + thick - 1, y)], fill=c)
        if thick >= 3:
            d.line([(left, y), (left + max(0, thick // 4 - 1), y)], fill=lit)
            d.line([(left + thick - max(1, thick // 3), y), (left + thick - 1, y)], fill=dark)
    y = foot - rng.uniform(0.3, 1) * node
    while y > -10:
        left = round(at(y) - thick / 2)
        d.line([(left - (thick >= 5), y), (left + thick - 1 + (thick >= 5), y)], fill=ring)
        d.line([(left, y + 1), (left + thick - 1, y + 1)], fill=lit)
        if rng.random() < leaves and y < foot - node * 1.4:
            side = rng.choice((-1, 1))
            spray(d, rng, left + (thick if side > 0 else 0), y, side, thick * 1.1 + 6, light, leaf_color)
        y -= node * rng.uniform(0.9, 1.1)
    # Grass and a soft shadow at the foot, so the stalk grows out of the ground.
    if thick >= 6:
        moss, deep = hexrgb(light.ground[2]), hexrgb(light.ground[3])
        d.ellipse((x - thick * 1.5, foot - 3, x + thick * 2.1, foot + thick * 0.4), fill=deep)
        for k in range(thick * 2):
            gx = x + rng.uniform(-1.3, 1.3) * thick
            h = rng.uniform(0.4, 1.0) * thick * 0.8
            d.line([(gx, foot + 2), (gx + rng.uniform(-3, 3) - 3 * light.wind, foot + 2 - h)], fill=mix(moss, hexrgb(light.glow), 0.2) if k % 3 == 0 else moss if k % 3 == 1 else deep)


def grove(img, light, layer, xs, foot, thick, node, seed, leaves=0.5):
    rng = random.Random(seed)
    d = ImageDraw.Draw(img)
    for x in xs:
        t = max(1, round(thick * rng.uniform(0.8, 1.2)))
        stalk(d, rng, x + rng.uniform(-6, 6), foot + rng.uniform(-3, 5), t, node, light, light.bamboo[layer], light.leaf[layer],
              lean=rng.uniform(-0.035, 0.035), leaves=leaves)


def forest_floor(img, light):
    """Mossy ground in four bands that darken toward the viewer, with a pale path to the horizon."""
    bands = [hexrgb(c) for c in light.ground]
    lit, base, shadow = (hexrgb(c) for c in light.path)

    rng = random.Random(21)
    rough = [3 * math.sin(y / 7.3) + 2 * math.sin(y / 3.7 + 1) + rng.uniform(-1.5, 1.5) for y in range(H)]

    def path_edges(y):
        u = (y - HORIZON) / (H - HORIZON)
        center = 338 - 46 * math.sin(u * 4.4) * (1 - 0.45 * u) - 14 * u
        half = 5 + 104 * u ** 1.3
        return center - half, center + half

    def at(x, y, t):
        u = (y - HORIZON) / (H - HORIZON)
        left, right = path_edges(y)
        ragged = (rough[y] + (t - 0.5) * 5) * (0.3 + u)
        if left + ragged < x < right + ragged:
            v = (x - left) / (right - left) + (t - 0.5) * 0.25
            return shadow if v > 0.86 or v < 0.05 else lit if 0.2 < v < 0.52 else base
        edge = min(abs(x - left), abs(x - right))
        v = u * 3.2 + (t - 0.5) * 0.8 - (0.35 if edge < 10 * (0.4 + u) else 0)
        return bands[max(0, min(3, int(v + 0.35)))]
    dithered(img, (0, HORIZON, W, H), at)

    # Undergrowth along the horizon breaks up the line where the ground begins.
    d = ImageDraw.Draw(img)
    far = [mix(bands[0], hexrgb(light.mist), 0.35), bands[0], mix(bands[0], bands[1], 0.6)]
    for x in range(-2, W, 2):
        if abs(x - 338) > 9:
            h = 3 + 4 * abs(math.sin(x / 19)) + 3 * abs(math.sin(x / 7.7)) + rng.uniform(0, 3)
            d.line([(x, HORIZON + 3), (x + rng.uniform(-2, 2) - 2 * light.wind, HORIZON - h)], fill=far[rng.randrange(3)], width=2)

    # Tufts, stones and fallen leaves, larger toward the viewer and kept off the middle.
    rng = random.Random(11)
    d = ImageDraw.Draw(img)
    for _ in range(420):
        y = HORIZON + 6 + (H - HORIZON - 8) * rng.random() ** 0.8
        u = (y - HORIZON) / (H - HORIZON)
        x = rng.uniform(0, W)
        left, right = path_edges(y)
        on_path = left - 4 < x < right + 4
        band = bands[min(3, int(u * 3.2))]
        if not on_path:
            h = 2 + 6 * u
            blade = mix(band, hexrgb(light.glow), 0.2) if rng.random() < 0.5 else mix(band, (24, 20, 60), 0.22)
            for k in (-1, 0, 1):
                d.line([(x + k * (1 + u), y), (x + k * (2 + 2 * u) - light.wind * 3 * u, y - h * (1 if k == 0 else 0.7))], fill=blade)
        elif rng.random() < 0.3:
            c = hexrgb(rng.choice(light.petals))
            leaf(d, x, y, rng.uniform(0, math.pi), 3 + 4 * u, 0.6 + 0.7 * u, mix(c, base, 0.35), c)
    for x, y, r in ((205, 300, 8), (222, 306, 5), (497, 282, 6), (150, 356, 13), (540, 345, 11), (556, 352, 7)):
        stone = mix(bands[2], (150, 150, 165), 0.5)
        d.ellipse((x - r, y - r * 0.6, x + r, y + r * 0.6), fill=mix(stone, (24, 20, 60), 0.35))
        d.ellipse((x - r, y - r * 0.6, x + r * 0.7, y + r * 0.35), fill=stone)
        d.ellipse((x - r * 0.7, y - r * 0.5, x + r * 0.1, y - r * 0.05), fill=mix(stone, hexrgb(light.glow), 0.35))


def drifting(img, light, seed):
    """Leaves in the air, and fireflies at night."""
    rng = random.Random(seed)
    d = ImageDraw.Draw(img)
    for _ in range(26 if light.wind else 12):
        x, y, s = rng.uniform(0, W), rng.uniform(40, H - 60), rng.uniform(4, 8)
        c = hexrgb(rng.choice(light.petals))
        angle = math.pi * rng.uniform(0.85, 1.05) if light.wind else rng.uniform(0, math.pi)
        leaf(d, x, y, angle, s, s * 0.2, c, mix(c, (24, 20, 60), 0.3))
    if light.fireflies:
        c = hexrgb(light.fireflies)
        px = img.load()
        for _ in range(30):
            x, y = rng.randrange(4, W - 4), rng.randrange(130, H - 30)
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                px[x + dx, y + dy] = mix(px[x + dx, y + dy], c, 0.45)
            px[x, y] = c


# MARK: Scenes

def bamboo_sea(light):
    img = Image.new("RGB", (W, H))
    sky(img, light)
    hills(img, light)
    mist(img, light, HORIZON - 62, HORIZON + 26, 0.4, 0.9)
    # Thin far stalks everywhere, then each nearer layer opens wider around the middle.
    grove(img, light, 0, range(-6, W + 10, 15), HORIZON + 6, 2, 17, 1, leaves=0.3)
    mist(img, light, HORIZON - 74, HORIZON + 18, 1.9, 0.75)
    grove(img, light, 1, [x for x in range(0, W + 20, 27) if abs(x - 338) > 46], HORIZON + 12, 4, 26, 2, leaves=0.4)
    mist(img, light, HORIZON - 40, HORIZON + 24, 3.1, 0.7)
    forest_floor(img, light)
    grove(img, light, 2, [22, 68, 112, 158, 206, 462, 505, 548, 596, 632], HORIZON + 34, 8, 40, 3, leaves=0.5)
    mist(img, light, HORIZON + 2, HORIZON + 48, 4.4, 0.4)
    grove(img, light, 3, [-2, 46, 100, 556, 604, 646], HORIZON + 92, 15, 62, 4, leaves=0.65)
    # Leaves hanging into the top corners, close to the viewer.
    rng = random.Random(8)
    d = ImageDraw.Draw(img)
    for x, y, side, size in ((0, 8, 1, 34), (58, -4, 1, 30), (120, -8, 1, 26), (176, -10, 1, 22), (640, 10, -1, 34), (590, -4, -1, 30), (524, -8, -1, 26), (468, -10, -1, 22)):
        spray(d, rng, x, y, side, size, light, light.leaf[3], count=7)
    drifting(img, light, 6)
    return img


SCENES = {"bamboo_sea": lambda: bamboo_sea(DAY), "bamboo_sea_boss": lambda: bamboo_sea(BOSS)}


def main():
    out = Path(__file__).resolve().parent.parent / "docs" / "concept-art" / "m51"
    out.mkdir(parents=True, exist_ok=True)
    for name, draw in SCENES.items():
        img = draw().quantize(128, dither=Image.Dither.NONE)
        img.save(out / f"{name}.png", optimize=True)
        print(name, img.size, (out / f"{name}.png").stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main()
