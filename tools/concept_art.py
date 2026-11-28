#!/usr/bin/env python3
"""Concept art for future Skins (GDD 14s, M27c). Nothing here goes into the game.

Usage: python3 tools/concept_art.py .     (needs Pillow and numpy)

Each Path gets one new character, drawn once as a list of shapes in the 64-unit art box that
every character sheet uses (inside an 80-unit frame), then rendered twice:

- in the current pixel style: 64x64 art, the shared palette from Content/sprites.json, a dark
  outline and the same edge shading as the game's sheets;
- in one alternate style: Sword ink-wash, Alchemy soft cel-shaded, Mage flat vector, Formation
  high-detail pixel at 128x128.

Writes docs/concept-art/<path>-<style>.png at in-game size and <path>-<style>-large.png
enlarged, an overview.png with all eight, and index.html, a page that shows them side by side.
Everything is seeded, so a rerun gives the same images.
"""
import json
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_sheets as ms  # noqa: E402
import native_art  # noqa: E402

FRAME = 80          # frame units; the art box is 64 units with an 8-unit margin
PAD = 8
NIGHT = (23, 20, 33)  # the Night Sect background, cosmetics.json
SMALL = 160         # on-page size of the in-game preview (about the arena's size on a phone)
LARGE = 480


# MARK: Shapes

def ellipse(x0, y0, x1, y1, n=40):
    cx, cy, rx, ry = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2, (y1 - y0) / 2
    return [(cx + rx * math.cos(2 * math.pi * i / n), cy + ry * math.sin(2 * math.pi * i / n)) for i in range(n)]


def bezier(*pts, n=16):
    """Points along a cubic Bezier curve through four control points."""
    p0, p1, p2, p3 = pts
    out = []
    for i in range(n + 1):
        t = i / n
        a, b, c, d = (1 - t) ** 3, 3 * (1 - t) ** 2 * t, 3 * (1 - t) * t ** 2, t ** 3
        out.append((a * p0[0] + b * p1[0] + c * p2[0] + d * p3[0], a * p0[1] + b * p1[1] + c * p2[1] + d * p3[1]))
    return out


def rotated(pts, angle, center):
    a = math.radians(angle)
    cx, cy = center
    return [(cx + (x - cx) * math.cos(a) - (y - cy) * math.sin(a), cy + (x - cx) * math.sin(a) + (y - cy) * math.cos(a))
            for x, y in pts]


def capsule(p0, p1, w, n=8):
    """The outline of a thick line with round ends, as a polygon."""
    (x0, y0), (x1, y1) = p0, p1
    a = math.atan2(y1 - y0, x1 - x0)
    r = w / 2
    pts = [(x1 + r * math.cos(a - math.pi / 2 + math.pi * i / n), y1 + r * math.sin(a - math.pi / 2 + math.pi * i / n))
           for i in range(n + 1)]
    pts += [(x0 + r * math.cos(a + math.pi / 2 + math.pi * i / n), y0 + r * math.sin(a + math.pi / 2 + math.pi * i / n))
            for i in range(n + 1)]
    return pts


def P(role, pts, **kw):
    return dict(kind="poly", role=role, pts=pts, **kw)


def L(role, p0, p1, w, **kw):
    return dict(kind="line", role=role, p0=p0, p1=p1, w=w, **kw)


def E(role, x0, y0, x1, y1, **kw):
    return P(role, ellipse(x0, y0, x1, y1), **kw)


# MARK: Characters

def swordswoman():
    """Sword: a wandering swordswoman in a wide bamboo hat, a jian on her back."""
    colors = dict(skin="f1c9a2", hair="1b1626", robe="dfe6ee", inner="3f7f8a", sash="4b4f5c", boot="4b4f5c",
                  hat="c4932c", hat2="9c6b3b", metal="bcc1cc", hilt="5c3b21", gold="f7d14e", accent="d9473d",
                  eye="1b1626", mouth="8c2533", blush="f28db3")
    s = [
        P("hair", bezier((18, 16), (8, 22), (8, 40), (12, 48)) + bezier((15, 44), (14, 34), (16, 24), (22, 18))),
        L("metal", (19, 26), (50, 57), 3),
        L("hilt", (12, 17), (19, 26), 3),
        L("gold", (16, 28), (22, 23), 2),
        P("accent", [(11, 17), (13, 18), (11, 27), (8, 26)]),
        L("boot", (21, 58), (21, 63), 6), L("boot", (38, 58), (38, 63), 6),
        P("robe", [(20, 27), (40, 27), (47, 60), (13, 60)]),
        P("inner", [(30, 28), (36, 28), (44, 60), (33, 60)]),
        P("inner", [(26, 27), (34, 27), (30, 34)]),
        P("sash", [(16, 41), (44, 41), (45, 45), (15, 45)]),
        P("accent", [(37, 44), (40, 44), (41, 52), (38, 52)], detail=True),
        L("robe", (22, 31), (18, 45), 6),
        E("skin", 15, 43, 21, 49),
        E("skin", 21, 6, 39, 27),
        P("hair", bezier((21, 16), (21, 8), (39, 8), (39, 16)) + [(38, 13), (34, 15), (29, 13), (24, 15)]),
        P("hair", [(21, 14), (24, 14), (23, 24), (20, 22)]),
        E("eye", 25, 17, 27.5, 20.5, flat=True), E("eye", 33, 17, 35.5, 20.5, flat=True),
        E("blush", 23, 21, 26, 23, flat=True, detail=True), E("blush", 35, 21, 38, 23, flat=True, detail=True),
        L("mouth", (29.5, 23.5), (31.5, 23.5), 1, flat=True),
        P("hat", [(5, 13), (55, 13), (31, 0)]),
        P("hat2", [(5, 13), (55, 13), (53, 15.5), (7, 15.5)]),
        L("hat2", (31, 1), (17, 13), 1, flat=True, detail=True), L("hat2", (31, 1), (45, 13), 1, flat=True, detail=True),
        L("accent", (20, 15), (24, 25), 1, flat=True), L("accent", (42, 15), (37, 25), 1, flat=True),
        L("robe", (39, 31), (46, 21), 6),
        E("skin", 43, 13, 49, 19),
    ]
    return dict(colors=colors, shapes=s, accent={"accent", "blush"})


def pill_refiner():
    """Alchemy: an old pill-refiner with a gourd at the hip and a small floating cauldron."""
    colors = dict(skin="e8b98f", hair="f6f1e6", robe="c9772e", inner="f1e0b8", sash="5c3b21", boot="4b4f5c",
                  gourd="e0a040", cord="8c2533", bronze="5f7f5a", rim="3f5a40", glow="9be38a", smoke="cfe8d0",
                  eye="1b1626", mouth="8c2533", accent="d9473d")
    s = [
        E("glow", 40, 22, 64, 46, soft=True),
        E("gourd", 6, 38, 15, 47), E("gourd", 4, 44, 17, 58), L("cord", (10, 39), (16, 42), 1),
        L("boot", (21, 58), (21, 63), 6), L("boot", (37, 58), (37, 63), 6),
        P("robe", [(19, 28), (40, 28), (46, 60), (12, 60)]),
        P("inner", [(27, 28), (33, 28), (36, 60), (30, 60)]),
        P("sash", [(15, 42), (44, 42), (45, 46), (14, 46)]),
        L("robe", (21, 32), (16, 46), 8),
        E("skin", 13, 44, 19, 50),
        E("skin", 21, 7, 39, 28),
        P("hair", [(20, 12), (23, 12), (23, 22), (20, 20)]), P("hair", [(37, 12), (40, 12), (40, 20), (37, 22)]),
        E("hair", 27, 1, 33, 8), L("cord", (27, 7), (33, 7), 1),
        L("hair", (23, 15), (28, 16), 2, flat=True), L("hair", (32, 16), (37, 15), 2, flat=True),
        L("eye", (24.5, 18.5), (27.5, 18.5), 1, flat=True), L("eye", (32.5, 18.5), (35.5, 18.5), 1, flat=True),
        P("hair", [(24, 22), (36, 22), (35, 33), (31, 45), (28, 44), (25, 33)]),
        P("hair", [(25, 21), (30, 23), (28, 25)], detail=True), P("hair", [(35, 21), (30, 23), (32, 25)], detail=True),
        P("robe", [(37, 30), (42, 29), (51, 42), (45, 45)]),
        E("skin", 45, 40, 51, 46),
        # The cauldron (ding) floats over the open hand.
        L("rim", (48, 38), (47, 42), 1.5), L("rim", (56, 38), (57, 42), 1.5), L("rim", (52, 38), (52, 42), 1.5),
        P("bronze", [(44, 28), (60, 28), (59, 34), (55, 38), (49, 38), (45, 34)]),
        P("rim", [(43, 26), (61, 26), (61, 28.5), (43, 28.5)]),
        L("rim", (45, 26), (45, 23), 1.5), L("rim", (59, 26), (59, 23), 1.5),
        L("glow", (48, 32), (56, 32), 1, flat=True, detail=True),
        E("smoke", 47, 17, 53, 23, flat=True), E("smoke", 51, 12, 56, 17, flat=True), E("smoke", 48, 7, 51, 10, flat=True),
    ]
    return dict(colors=colors, shapes=s, accent={"cord", "gourd"})


def scholar():
    """Mage: a young scholar in layered robes, holding an unrolled talisman scroll."""
    colors = dict(skin="f1c9a2", hair="1b1626", cap="2b2140", robe="6b4fb3", robe2="a46be2", inner="f6f1e6",
                  belt="3f9b4b", boot="4b4f5c", paper="f3e2b0", rod="5c3b21", glyph="d9473d", gold="f7d14e",
                  eye="1b1626", mouth="8c2533")
    tal1 = rotated([(4, 6), (10, 6), (10, 18), (4, 18)], -14, (7, 12))
    tal2 = rotated([(52, 2), (57, 2), (57, 12), (52, 12)], 12, (54, 7))
    s = [
        P("paper", tal1), L("glyph", rotated([(7, 8)], -14, (7, 12))[0], rotated([(7, 16)], -14, (7, 12))[0], 1, flat=True),
        P("paper", tal2), L("glyph", rotated([(54.5, 4)], 12, (54, 7))[0], rotated([(54.5, 10)], 12, (54, 7))[0], 1, flat=True),
        L("boot", (22, 58), (22, 63), 6), L("boot", (37, 58), (37, 63), 6),
        P("inner", [(21, 27), (39, 27), (44, 60), (16, 60)]),
        P("robe", [(19, 27), (27, 27), (25, 60), (12, 60)]),
        P("robe", [(33, 27), (41, 27), (48, 60), (36, 60)]),
        P("robe2", [(14, 54), (25, 54), (25, 60), (12, 60)], detail=True),
        P("robe2", [(36, 54), (47, 54), (48, 60), (36, 60)], detail=True),
        P("belt", [(24, 41), (37, 41), (37, 44), (24, 44)]),
        P("robe", [(19, 30), (24, 30), (22, 50), (13, 52)]),
        E("skin", 16, 47, 22, 53),
        E("skin", 21, 7, 39, 27),
        P("hair", bezier((20, 18), (19, 6), (41, 6), (40, 18)) + [(37, 13), (33, 15), (28, 13), (23, 15)]),
        P("hair", [(19, 13), (22, 13), (22, 26), (19, 24)]),
        P("cap", [(25, 1), (35, 1), (36, 8), (24, 8)]), L("gold", (21, 5), (39, 5), 1, flat=True),
        E("eye", 25, 17, 27.5, 20.5, flat=True), E("eye", 33, 17, 35.5, 20.5, flat=True),
        L("mouth", (29.5, 23.5), (31.5, 23.5), 1, flat=True),
        # The scroll, held open in front by both hands.
        P("paper", [(39, 23), (54, 23), (54, 53), (39, 53)]),
        L("glyph", (43, 27), (50, 27), 1, flat=True), L("glyph", (46.5, 27), (46.5, 34), 1, flat=True),
        L("glyph", (43, 37), (50, 41), 1, flat=True), L("glyph", (50, 37), (43, 41), 1, flat=True),
        L("glyph", (43, 45), (50, 45), 1, flat=True), L("glyph", (43, 48), (50, 48), 1, flat=True),
        L("rod", (37, 22.5), (56, 22.5), 2.5), L("rod", (37, 53.5), (56, 53.5), 2.5),
        P("robe", [(37, 30), (42, 29), (44, 24), (39, 24)]),
        E("skin", 41, 19, 47, 25),
        P("robe", [(30, 40), (36, 38), (42, 52), (37, 54)]),
        E("skin", 40, 50, 46, 56),
    ]
    return dict(colors=colors, shapes=s, accent={"glyph"})


def array_master():
    """Formation: an array master with a compass disk (luopan) and small orbiting flags."""
    colors = dict(skin="e8b98f", hair="2b2140", streak="bcc1cc", robe="2f5e4a", trim="d9a93a", inner="e9dfc4",
                  boot="4b4f5c", wood="8a5a2b", face="ecdcaa", needle="d9473d", pole="5c3b21",
                  flag1="d9473d", flag2="f7d14e", flag3="4f8ce0", pin="f7d14e", eye="1b1626", mouth="8c2533")

    def flag(x, y, angle, role):
        pole = rotated([(x, y), (x, y + 12)], angle, (x, y + 6))
        cloth = rotated([(x + 0.5, y), (x + 8, y + 2.5), (x + 0.5, y + 5)], angle, (x, y + 6))
        return [L("pole", pole[0], pole[1], 1.2), P(role, cloth)]

    s = flag(4, 4, -18, "flag1") + flag(52, 1, 14, "flag2") + flag(54, 40, 24, "flag3") + [
        L("boot", (22, 58), (22, 63), 6), L("boot", (37, 58), (37, 63), 6),
        P("robe", [(20, 27), (40, 27), (46, 60), (14, 60)]),
        P("trim", [(15, 56), (45, 56), (46, 60), (14, 60)]),
        P("inner", [(26, 27), (34, 27), (30, 35)]),
        L("trim", (26, 27), (31, 36), 1.5, flat=True), L("trim", (34, 27), (29, 36), 1.5, flat=True),
        P("trim", [(17, 42), (43, 42), (44, 45), (16, 45)]),
        L("robe", (22, 31), (17, 45), 6),
        E("skin", 14, 43, 20, 49),
        # Hair up in a bun with a hairpin; a grey streak.
        E("hair", 24, 0, 36, 9), L("pin", (21, 3), (39, 6), 1.2, flat=True),
        E("skin", 21, 7, 39, 27),
        P("hair", bezier((20, 20), (19, 6), (41, 6), (40, 20)) + [(38, 13), (31, 12), (24, 14), (22, 20)]),
        L("streak", (34, 9), (38, 16), 1.5, flat=True),
        E("eye", 25, 17, 27.5, 20, flat=True), E("eye", 33, 17, 35.5, 20, flat=True),
        L("eye", (24, 15.5), (28, 15), 1, flat=True, detail=True), L("eye", (32, 15), (36, 15.5), 1, flat=True, detail=True),
        L("mouth", (29.5, 23.5), (31.5, 23.5), 1, flat=True),
        # The luopan, held up in front.
        E("wood", 33, 29, 53, 49),
        E("face", 35.5, 31.5, 50.5, 46.5),
        E("wood", 38.5, 34.5, 47.5, 43.5, flat=True, detail=True), E("face", 39.5, 35.5, 46.5, 42.5, flat=True, detail=True),
        L("needle", (40, 44), (46, 34), 1.4, flat=True),
        L("robe", (39, 31), (37, 43), 6),
        E("skin", 34, 40, 40, 46),
    ]
    return dict(colors=colors, shapes=s, accent={"needle", "flag1", "flag2", "flag3"})


CHARACTERS = {
    "sword": ("Wandering swordswoman", swordswoman, "ink", "Ink-wash"),
    "alchemy": ("Old pill-refiner", pill_refiner, "cel", "Soft cel-shaded"),
    "mage": ("Young scholar", scholar, "vector", "Flat vector"),
    "formation": ("Array master", array_master, "pixel128", "High-detail pixel, 128 px"),
}


# MARK: Colors

def hexrgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def luminance(c):
    return (0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]) / 255


# MARK: Pixel renderer (the current style, and the 128 px variant)

def nearest_symbol(rgb, palette):
    best, dist = None, 1e9
    for ch, h in palette.items():
        if ch == "k":
            continue
        d = sum((a - b) ** 2 for a, b in zip(rgb, hexrgb(h)))
        if d < dist:
            best, dist = ch, d
    return best


def draw_mask(draw, shape, s, fill, offset=PAD):
    tx = lambda p: ((p[0] + offset) * s, (p[1] + offset) * s)
    if shape["kind"] == "poly":
        draw.polygon([tx(p) for p in shape["pts"]], fill=fill)
    else:
        w = max(1, round(shape["w"] * s))
        a, b = tx(shape["p0"]), tx(shape["p1"])
        draw.line([a, b], fill=fill, width=w)
        if w > 2:
            r = w / 2
            for x, y in (a, b):
                draw.ellipse((x - r, y - r, x + r, y + r), fill=fill)


def render_pixel(char, palette, k=1):
    """k=1 is the game's current look (64x64 art); k=2 is the 128x128 high-detail variant."""
    symbols = ["."] + [c for c in palette]
    size = FRAME * k
    img = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(img)
    for sh in char["shapes"]:
        if sh.get("soft"):
            continue
        if sh.get("detail") and k == 1:
            continue
        ch = nearest_symbol(hexrgb(char["colors"][sh["role"]]), palette)
        # A `cut` shape clears what is under it (the bite out of a crescent).
        draw_mask(d, sh, k, 0 if sh.get("cut") else symbols.index(ch))
    px = img.load()
    grid = [[symbols[px[x, y]] for x in range(size)] for y in range(size)]
    grid = native_art.outline(grid, 2)
    grid = ms.shade(grid) if k == 1 else detail_shade(grid)
    return ms.to_image(grid, palette)


def detail_shade(grid):
    """Light from the top left: a solid then dithered shadow band inside each area's lower right
    edge, and a 1-pixel highlight on its upper left edge."""
    h, w = len(grid), len(grid[0])
    out = [row[:] for row in grid]
    for y in range(h):
        for x in range(w):
            p = grid[y][x]
            if p in (".", "k"):
                continue
            if ms.at(grid, x - 1, y - 1) != p and p in ms.LIGHTER:
                out[y][x] = ms.LIGHTER[p]
                continue
            for dist in range(1, 6):
                if ms.at(grid, x + dist, y + dist) != p:
                    if p in ms.DARKER and (dist <= 2 or (dist <= 4 and (x + y) % 2 == 0)):
                        out[y][x] = ms.DARKER[p]
                    break
    return out


# MARK: Smooth renderers (supersampled, then reduced)

SS = 3


def mask_of(shape, W):
    m = Image.new("L", (W, W), 0)
    draw_mask(ImageDraw.Draw(m), shape, W / FRAME, 255)
    return m


def shifted(mask, dx, dy):
    return ImageChops.offset(mask, int(round(dx)), int(round(dy)))


def odd(n):
    n = max(3, int(round(n)))
    return n if n % 2 else n + 1


def render_cel(char, size):
    """Soft cel shading: a blurred cool shadow on the side away from the light, a sheen on the
    lit edge, and an outline in a darker shade of each part's own color."""
    W = size * SS
    u = W / FRAME
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    for sh in char["shapes"]:
        base = hexrgb(char["colors"][sh["role"]])
        m = mask_of(sh, W)
        if sh.get("soft"):
            glow = Image.new("RGBA", (W, W), base + (0,))
            glow.putalpha(m.filter(ImageFilter.GaussianBlur(4 * u)).point(lambda v: v * 0.55))
            img = Image.alpha_composite(img, glow)
            continue
        layer = Image.new("RGBA", (W, W), base + (0,))
        layer.putalpha(m)
        if not sh.get("flat"):
            o = 3 * u
            shadow = ImageChops.subtract(m, shifted(m, -o, -o)).filter(ImageFilter.GaussianBlur(1.6 * u))
            shadow = ImageChops.multiply(shadow, m)
            shade_rgb = mix(mix(base, (0, 0, 0), 0.22), (58, 47, 110), 0.25)
            layer = Image.composite(Image.new("RGBA", (W, W), shade_rgb + (255,)), layer, shadow)
            sheen = ImageChops.subtract(m, shifted(m, 1.4 * u, 1.4 * u)).filter(ImageFilter.GaussianBlur(0.6 * u))
            sheen = ImageChops.multiply(sheen, m).point(lambda v: v * 0.55)
            layer = Image.composite(Image.new("RGBA", (W, W), mix(base, (255, 255, 255), 0.5) + (255,)), layer, sheen)
            edge = ImageChops.subtract(m, m.filter(ImageFilter.MinFilter(odd(1.6 * u))))
            layer = Image.composite(Image.new("RGBA", (W, W), mix(base, (40, 24, 40), 0.6) + (255,)), layer, edge)
            layer.putalpha(m)
        img = Image.alpha_composite(img, layer)
    return img.resize((size, size), Image.LANCZOS)


def render_vector(char, size):
    """Flat vector: flat fills, one hard-edged shadow tone, thin inner lines and a bold outline
    around the whole silhouette, like a mobile card game's character art."""
    W = size * SS
    u = W / FRAME
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    for sh in char["shapes"]:
        if sh.get("soft"):
            continue
        base = hexrgb(char["colors"][sh["role"]])
        m = mask_of(sh, W)
        layer = Image.new("RGBA", (W, W), base + (0,))
        layer.putalpha(m)
        if not sh.get("flat"):
            o = 3.5 * u
            shadow = ImageChops.multiply(ImageChops.subtract(m, shifted(m, -o, -o * 0.4)), m)
            shadow = shadow.point(lambda v: 255 if v > 128 else 0)
            layer = Image.composite(Image.new("RGBA", (W, W), mix(base, (30, 20, 60), 0.28) + (255,)), layer, shadow)
            edge = ImageChops.subtract(m, m.filter(ImageFilter.MinFilter(odd(0.9 * u))))
            layer = Image.composite(Image.new("RGBA", (W, W), mix(base, (27, 22, 38), 0.65) + (255,)), layer, edge)
            layer.putalpha(m)
        img = Image.alpha_composite(img, layer)
    sil = img.getchannel("A").point(lambda v: 255 if v > 40 else 0).filter(ImageFilter.MaxFilter(odd(2.4 * u)))
    back = Image.new("RGBA", (W, W), (27, 22, 38, 0))
    back.putalpha(sil)
    return Image.alpha_composite(back, img).resize((size, size), Image.LANCZOS)


def render_ink(char, size, seed=7):
    """Ink-wash: grey washes laid by tone on a torn rice-paper ground, brush outlines that swell
    and break, and color only on the accent parts (here the red tassel and hat cords)."""
    rng = random.Random(seed)
    W = size * SS
    u = W / FRAME
    noise = np.random.default_rng(seed).random((W // 8 + 1, W // 8 + 1))
    tex = Image.fromarray((noise * 255).astype("uint8")).resize((W, W), Image.BICUBIC)

    # Paper: an irregular, soft-edged blob behind the figure.
    pts = []
    for i in range(48):
        a = 2 * math.pi * i / 48
        r = 33 + 2.5 * math.sin(a * 5 + 1) + rng.uniform(-1.5, 1.5)
        pts.append((32 + r * math.cos(a), 33 + r * 1.02 * math.sin(a)))
    paper_mask = mask_of(P("paper", pts), W).filter(ImageFilter.GaussianBlur(0.7 * u))
    paper_rgb = Image.merge("RGB", [tex.point(lambda v, c=c: int(c - 14 + v * 0.11)) for c in (240, 232, 214)])
    paper = paper_rgb.convert("RGBA")
    paper.putalpha(paper_mask)
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    img = Image.alpha_composite(img, paper)

    ink = (28, 24, 26)
    stroke_tex = tex.point(lambda v: 190 + v * 0.25)
    for sh in char["shapes"]:
        role = sh["role"]
        base = hexrgb(char["colors"][role])
        m = mask_of(sh, W)
        if not sh.get("soft") and not sh.get("flat"):
            # Paper over what lies behind, so each part hides the ones drawn before it.
            cover = paper.copy()
            cover.putalpha(m)
            img = Image.alpha_composite(img, cover)
        if role in char["accent"]:
            wash = Image.new("RGBA", (W, W), mix(base, (120, 20, 20), 0.15) + (0,))
            wash.putalpha(m.filter(ImageFilter.GaussianBlur(0.4 * u)).point(lambda v: v * 0.92))
            img = Image.alpha_composite(img, wash)
            continue
        if sh.get("flat"):
            # Small marks (eyes, a mouth, a hairpin) are a single touch of ink.
            dot = Image.new("RGBA", (W, W), ink + (0,))
            dot.putalpha(m.point(lambda v: int(v * 0.8)))
            img = Image.alpha_composite(img, dot)
            continue
        tone = 1 - luminance(base)
        strength = 0.06 + 0.5 * tone
        wash_alpha = ImageChops.multiply(m.filter(ImageFilter.GaussianBlur(0.5 * u)), tex.point(lambda v: 150 + v * 0.4))
        wash = Image.new("RGBA", (W, W), ink + (0,))
        wash.putalpha(wash_alpha.point(lambda v, s=strength: int(v * s)))
        img = Image.alpha_composite(img, wash)
        if sh.get("soft"):
            continue
        if sh["kind"] == "line":
            sh = P(role, capsule(sh["p0"], sh["p1"], max(sh["w"], 1.2)))
        # Brush outline: stamps along the edge whose size swells and fades, with dry gaps.
        ring = sh["pts"] + [sh["pts"][0]]
        path = []
        for a, b in zip(ring, ring[1:]):
            n = max(2, int(math.dist(a, b) * 2))
            path += [(a[0] + (b[0] - a[0]) * t / n, a[1] + (b[1] - a[1]) * t / n) for t in range(n)]
        strokes = Image.new("L", (W, W), 0)
        sd = ImageDraw.Draw(strokes)
        phase, freq = rng.uniform(0, 6), rng.uniform(0.15, 0.35)
        base_r = 0.45 * u
        gap = 0
        for i, (x, y) in enumerate(path):
            if gap > 0:
                gap -= 1
                continue
            if rng.random() < 0.012:
                gap = rng.randint(2, 5)
                continue
            r = base_r * (0.55 + 0.75 * abs(math.sin(i * freq + phase)))
            cx, cy = (x + PAD) * u, (y + PAD) * u
            sd.ellipse((cx - r, cy - r, cx + r, cy + r), fill=235)
        strokes = ImageChops.multiply(strokes, stroke_tex).filter(ImageFilter.GaussianBlur(0.25 * u))
        line = Image.new("RGBA", (W, W), ink + (0,))
        line.putalpha(strokes)
        img = Image.alpha_composite(img, line)
    # A small red seal stamp in the corner of the paper, as on a painting.
    seal = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    sdraw = ImageDraw.Draw(seal)
    x0, y0 = (56 + PAD) * u, (50 + PAD) * u
    sdraw.rectangle((x0, y0, x0 + 4.5 * u, y0 + 4.5 * u), fill=(190, 40, 40, 220))
    sdraw.rectangle((x0 + 1.2 * u, y0 + 1.2 * u, x0 + 3.3 * u, y0 + 3.3 * u), outline=(240, 232, 214, 200),
                    width=max(1, int(0.5 * u)))
    img = Image.alpha_composite(img, seal)
    return img.resize((size, size), Image.LANCZOS)


# MARK: Output

def on_night(art, size, pixelated):
    """The art at `size` on the Night Sect background, as the game would show it."""
    card = Image.new("RGBA", (size, size), NIGHT + (255,))
    art = art.resize((size, size), Image.NEAREST if pixelated else Image.LANCZOS)
    return Image.alpha_composite(card, art)


def render(char, style, palette, size):
    if style == "pixel64":
        return render_pixel(char, palette, 1)
    if style == "pixel128":
        return render_pixel(char, palette, 2)
    return {"cel": render_cel, "vector": render_vector, "ink": render_ink}[style](char, size)


def main(repo):
    root = Path(repo)
    out = root / "docs" / "concept-art"
    out.mkdir(parents=True, exist_ok=True)
    palette = json.loads((root / "Content" / "sprites.json").read_text())["palette"]
    rows = []
    for path_id, (who, make, alt, alt_name) in CHARACTERS.items():
        char = make()
        row = []
        for style, name in (("pixel64", "Current pixel style, 64 px"), (alt, alt_name)):
            pixelated = style.startswith("pixel")
            large_src = None if pixelated else render(char, style, palette, LARGE)
            small_src = render(char, style, palette, 0) if pixelated else large_src.resize((SMALL * 2, SMALL * 2),
                                                                                          Image.LANCZOS)
            if pixelated:
                large_src = small_src
            small = on_night(small_src, SMALL, pixelated)
            large = on_night(large_src, LARGE, pixelated)
            stem = f"{path_id}-{style}"
            small_src.save(out / f"{stem}-asset.png")
            small.save(out / f"{stem}.png")
            large.save(out / f"{stem}-large.png")
            row.append((stem, name, small, large))
        rows.append((path_id, who, row))
    write_overview(out, rows)
    write_page(out, rows)
    print("Wrote", sum(len(r[2]) for r in rows), "concepts to", out)


def write_overview(out, rows):
    gap = 16
    cols = 2 * (SMALL + LARGE) + 4 * gap + gap
    sheet = Image.new("RGBA", (cols, len(rows) * (LARGE + gap) + gap), (12, 10, 18, 255))
    for r, (_, _, row) in enumerate(rows):
        y = gap + r * (LARGE + gap)
        x = gap
        for _, _, small, large in row:
            sheet.paste(small, (x, y + LARGE - SMALL))
            x += SMALL + gap
            sheet.paste(large, (x, y))
            x += LARGE + gap * 2
    sheet.save(out / "overview.png")


def write_page(out, rows):
    cards = []
    for path_id, who, row in rows:
        pair = []
        for stem, name, _, _ in row:
            px = "pixelated" if "pixel" in stem else "auto"
            pair.append(f"""
      <figure>
        <div class="art">
          <img class="small" src="{stem}.png" style="image-rendering:{px}" alt="{who}, {name}, in-game size">
          <img class="large" src="{stem}-large.png" style="image-rendering:{px}" alt="{who}, {name}, enlarged">
        </div>
        <figcaption>{name}</figcaption>
      </figure>""")
        cards.append(f"""
    <section>
      <h2>{path_id.capitalize()} Path <span>{who}</span></h2>
      <div class="pair">{''.join(pair)}
      </div>
    </section>""")
    (out / "index.html").write_text(f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Dao Pack: Skin concept art (M27c)</title>
<style>
  :root {{ color-scheme: dark; }}
  body {{ margin: 0; background: #0c0a12; color: #e8e4f0; font: 15px/1.5 -apple-system, system-ui, sans-serif; }}
  main {{ max-width: 1400px; margin: 0 auto; padding: 32px 24px 64px; }}
  h1 {{ font-size: 24px; margin: 0 0 4px; }}
  p.lede {{ color: #a9a3b8; margin: 0 0 32px; max-width: 70ch; }}
  section {{ margin-bottom: 40px; }}
  h2 {{ font-size: 18px; margin: 0 0 12px; }}
  h2 span {{ color: #a9a3b8; font-weight: 400; margin-left: 8px; }}
  .pair {{ display: grid; grid-template-columns: repeat(auto-fit, minmax(420px, 1fr)); gap: 16px; }}
  figure {{ margin: 0; background: #171421; border-radius: 12px; padding: 16px; }}
  .art {{ display: flex; align-items: flex-end; gap: 16px; }}
  .small {{ width: 80px; height: 80px; border-radius: 6px; }}
  .large {{ width: min(100%, 320px); aspect-ratio: 1; border-radius: 8px; }}
  figcaption {{ margin-top: 10px; color: #a9a3b8; }}
</style>
</head>
<body>
<main>
  <h1>Skin concept art</h1>
  <p class="lede">One new character per Path, each drawn in the current pixel style and in one alternate style
  (GDD 14s, M27c). Each image shows the character at about its in-game size on the Night Sect background, then
  enlarged. Concept art only: none of it is in the game.</p>
  {''.join(cards)}
</main>
</body>
</html>
""")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else ".")
