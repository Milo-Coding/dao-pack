"""Authoring tool for Content/sprites.json: original 16x16 pixel sprites drawn from shapes.

Usage: python3 tools/make_sprites.py . preview.png   (needs Pillow for the preview sheet)
It rewrites Content/sprites.json and the app icon PNG from the shapes below, so make lasting changes here,
not by hand in the JSON. To add an Item, add a line to ITEMS and run it.
"""
import json, math, sys

N = 16
PALETTE = {
    "k": "1b1626", "w": "f6f1e6", "g": "bcc1cc", "G": "7c8291", "d": "4b4f5c",
    "r": "d9473d", "R": "8c2533", "o": "f28c33", "y": "f7d14e", "Y": "c4932c",
    "b": "4f8ce0", "B": "2b4f9c", "c": "93e2f2", "l": "93d566", "n": "3f9b4b",
    "N": "25613b", "p": "a46be2", "P": "5b3a8c", "t": "e3c493", "u": "9c6b3b",
    "U": "5c3b21", "s": "f1c9a2", "m": "f28db3",
}
# main, dark, light for each Element
EL = {"fire": "rRo", "water": "bBc", "wood": "nNl", "metal": "gGw", "earth": "uUt", "lightning": "pPy"}


class C:
    def __init__(self, n=N):
        self.n = n
        self.g = [["."] * n for _ in range(n)]

    def px(self, x, y, c):
        if 0 <= x < self.n and 0 <= y < self.n:
            self.g[y][x] = c

    def line(self, x0, y0, x1, y1, c, w=1):
        steps = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(steps + 1):
            x = round(x0 + (x1 - x0) * i / steps)
            y = round(y0 + (y1 - y0) * i / steps)
            for dx in range(w):
                for dy in range(w):
                    self.px(x + dx, y + dy, c)

    def rect(self, x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.px(x, y, c)

    def circle(self, cx, cy, r, c):
        for y in range(self.n):
            for x in range(self.n):
                if (x - cx) ** 2 + (y - cy) ** 2 <= r * r + r * 0.6:
                    self.px(x, y, c)

    def ring(self, cx, cy, r, c):
        for y in range(self.n):
            for x in range(self.n):
                d = math.hypot(x - cx, y - cy)
                if r - 0.6 <= d <= r + 0.5:
                    self.px(x, y, c)

    def tri(self, pts, c):
        (ax, ay), (bx, by), (cx, cy) = pts
        def s(px, py, qx, qy, rx, ry):
            return (px - rx) * (qy - ry) - (qx - rx) * (py - ry)
        for y in range(self.n):
            for x in range(self.n):
                d1 = s(x, y, ax, ay, bx, by); d2 = s(x, y, bx, by, cx, cy); d3 = s(x, y, cx, cy, ax, ay)
                neg = d1 < 0 or d2 < 0 or d3 < 0; pos = d1 > 0 or d2 > 0 or d3 > 0
                if not (neg and pos):
                    self.px(x, y, c)

    def outline(self):
        out = [row[:] for row in self.g]
        for y in range(self.n):
            for x in range(self.n):
                if self.g[y][x] != ".":
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < self.n and 0 <= ny < self.n and self.g[ny][nx] not in ".k":
                        out[y][x] = "k"
                        break
        self.g = out
        return self

    def rows(self):
        return ["".join(r) for r in self.g]


# ---------- Item motifs ----------

def blade(el, blade="g", edge="w", length=11, width=1, tassel=None, curve=0):
    c = C(); m, d, l = EL[el]
    x0, y0 = 4, 11
    for i in range(length):
        x, y = x0 + i, y0 - i
        bend = round(curve * math.sin(i / max(1, length - 1) * math.pi))
        for w in range(width + 1):
            c.px(x + w + bend, y + bend, blade)
        c.px(x + width + 1 + bend, y + bend, edge)
    c.line(2, 10, 6, 14, m); c.line(3, 10, 6, 13, l)  # guard
    c.line(1, 15, 3, 13, "u"); c.px(2, 13, "U")          # handle
    c.px(0, 15, tassel or m)
    return c.outline()

def spear(el, head="g"):
    c = C(); m, d, l = EL[el]
    c.line(1, 15, 11, 5, "u"); c.line(2, 15, 11, 6, "U")
    c.tri([(10, 6), (15, 0), (13, 7)], head); c.tri([(9, 5), (15, 0), (10, 7)], head)
    c.line(11, 5, 14, 1, "w")
    c.rect(8, 7, 9, 8, m); c.px(7, 9, l)
    return c.outline()

def hooks(el):
    c = C(); m, d, l = EL[el]
    for ox in (0, 6):
        c.line(2 + ox, 14, 2 + ox, 4, "g"); c.line(3 + ox, 14, 3 + ox, 5, "w")
        c.line(3 + ox, 3, 6 + ox, 2, "g"); c.px(7 + ox, 3, "g"); c.px(7 + ox, 4, "w")
        c.rect(1 + ox, 10, 4 + ox, 10, m); c.rect(2 + ox, 13, 3 + ox, 15, "u")
    return c.outline()

def staff(el, top="l"):
    c = C(); m, d, l = EL[el]
    c.line(3, 15, 11, 3, "u"); c.line(4, 15, 12, 3, "U")
    for i in (5, 9):
        c.px(3 + (15 - i) * 8 // 12, i, l)
    c.circle(12, 3, 2.2, top); c.px(11, 2, "w"); c.px(14, 6, m); c.px(9, 2, m)
    return c.outline()

def needle(el):
    c = C(); m, d, l = EL[el]
    c.line(2, 14, 13, 3, "g"); c.line(3, 14, 14, 3, "w")
    c.ring(3, 13, 1.2, m); c.px(14, 1, l); c.px(12, 1, l); c.px(15, 3, l)
    return c.outline()

def scroll(el, emblem=None, ribbon=None):
    c = C(); m, d, l = EL[el]
    c.rect(3, 3, 12, 12, "t"); c.rect(4, 4, 11, 11, "w")
    c.rect(2, 2, 13, 3, "u"); c.rect(2, 12, 13, 13, "u"); c.px(1, 2, "U"); c.px(14, 13, "U")
    c.rect(5, 6, 10, 6, "G"); c.rect(5, 8, 9, 8, "G")
    if emblem:
        emblem(c, m, d, l)
    c.rect(7, 12, 8, 15, ribbon or m)
    return c.outline()

def book(el, emblem=None):
    c = C(); m, d, l = EL[el]
    c.rect(3, 2, 12, 14, m); c.rect(4, 3, 12, 13, d); c.rect(10, 3, 12, 13, "w")
    c.rect(5, 5, 8, 8, "t"); c.line(3, 2, 3, 14, "U")
    if emblem:
        emblem(c, m, d, l)
    return c.outline()

def talisman(el):
    c = C(); m, d, l = EL[el]
    c.rect(5, 1, 10, 14, "y"); c.rect(6, 2, 9, 13, "t")
    c.line(7, 3, 8, 3, "r"); c.line(6, 5, 9, 5, "r"); c.line(8, 5, 7, 8, "r"); c.line(6, 9, 9, 11, "r")
    c.px(4, 6, l); c.px(11, 9, l); c.px(3, 10, l)
    return c.outline()

def pendant(el, gem=None):
    c = C(); m, d, l = EL[el]
    c.line(4, 1, 7, 7, "Y"); c.line(11, 1, 8, 7, "Y")
    c.circle(7.5, 10, 3.5, gem or m); c.circle(7, 9, 1.4, l); c.px(6, 8, "w")
    c.ring(7.5, 10, 3.6, "Y")
    return c.outline()

def gourd(el):
    c = C(); m, d, l = EL[el]
    c.circle(7.5, 5, 2.6, "t"); c.circle(7.5, 11, 3.8, "t"); c.rect(6, 1, 9, 2, "u")
    c.rect(5, 7, 10, 7, m); c.px(5, 10, "w"); c.px(6, 4, "w"); c.circle(9, 12, 1.2, "u")
    return c.outline()

def shell(el):
    c = C(); m, d, l = EL[el]
    c.circle(7.5, 8.5, 6, "n"); c.circle(7.5, 8.5, 4.4, "l")
    for (x, y) in ((7, 5), (5, 8), (10, 8), (7, 11), (4, 11), (11, 11)):
        c.px(x, y, "N"); c.px(x + 1, y, "N")
    c.rect(7, 1, 8, 2, "n"); c.rect(1, 12, 2, 13, "n"); c.rect(13, 12, 14, 13, "n")
    c.px(5, 5, "w")
    return c.outline()

def stone(el):
    c = C(); m, d, l = EL[el]
    c.tri([(2, 11), (13, 5), (14, 11)], "G"); c.tri([(2, 11), (3, 7), (13, 5)], "g")
    c.line(4, 8, 12, 6, "w"); c.rect(2, 11, 14, 12, "d")
    return c.outline()

def coin(el):
    c = C()
    c.circle(7.5, 7.5, 6, "y"); c.circle(7.5, 7.5, 4.5, "Y"); c.rect(6, 6, 9, 9, ".")
    c.rect(6, 6, 9, 9, "k"); c.px(4, 4, "w"); c.px(5, 3, "w")
    return c.outline()

def vine(el):
    c = C(); m, d, l = EL[el]
    c.ring(7.5, 7.5, 5, "n"); c.ring(7.5, 7.5, 2.5, "N")
    for (x, y) in ((2, 3), (12, 2), (13, 11), (3, 13), (8, 1)):
        c.rect(x, y, x + 1, y + 1, "l")
    c.circle(7.5, 7.5, 1, "m")
    return c.outline()

def furnace(el):
    c = C(); m, d, l = EL[el]
    c.circle(7.5, 9, 5.5, "Y"); c.rect(1, 3, 14, 6, "."); c.rect(2, 5, 13, 6, "Y")
    c.rect(3, 8, 12, 10, "u"); c.rect(5, 9, 10, 9, "o"); c.px(7, 9, "y")
    c.rect(3, 14, 4, 15, "U"); c.rect(11, 14, 12, 15, "U")
    c.px(6, 2, m); c.px(8, 1, "o"); c.px(9, 3, m); c.px(7, 3, "y")
    return c.outline()

def basket(el):
    c = C(); m, d, l = EL[el]
    c.ring(7.5, 7, 5, "u"); c.rect(1, 7, 14, 15, "."); c.rect(2, 8, 13, 14, "t")
    for y in (9, 11, 13):
        c.line(2, y, 13, y, "u")
    c.circle(5, 7, 2, "l"); c.circle(9, 6, 2, "n"); c.circle(11, 8, 1.4, "m")
    return c.outline()

def orb(el, glow=None):
    c = C(); m, d, l = EL[el]
    c.circle(7.5, 6.5, 4.8, glow or "c"); c.circle(6.5, 5.5, 2, "w"); c.circle(9, 8, 1.4, m)
    c.rect(4, 12, 11, 13, "Y"); c.rect(5, 11, 10, 11, "Y"); c.rect(3, 14, 12, 15, "U")
    return c.outline()

def spring(el):
    c = C(); m, d, l = EL[el]
    c.rect(2, 11, 13, 14, "g"); c.rect(3, 11, 12, 12, "b"); c.rect(2, 14, 13, 15, "G")
    c.line(7, 10, 7, 3, "c"); c.line(8, 10, 8, 3, "b")
    c.px(5, 3, "c"); c.px(10, 3, "c"); c.px(4, 5, "b"); c.px(11, 5, "b"); c.px(6, 1, "w"); c.px(9, 2, "c")
    return c.outline()

def gong(el):
    c = C(); m, d, l = EL[el]
    c.line(1, 1, 14, 1, "u"); c.line(1, 1, 1, 15, "u"); c.line(14, 1, 14, 15, "u")
    c.circle(7.5, 8, 4.8, "Y"); c.circle(7.5, 8, 3, "y"); c.circle(7.5, 8, 1, "Y"); c.px(6, 6, "w")
    c.line(6, 2, 7, 3, "d"); c.line(9, 2, 8, 3, "d")
    return c.outline()

def array_disc(el, colors=None):
    c = C(); m, d, l = EL[el]
    c.circle(7.5, 7.5, 6.3, "t"); c.circle(7.5, 7.5, 4.6, "U"); c.circle(7.5, 7.5, 3.4, "t")
    cols = colors or [m, l, m, l, m]
    for i, col in enumerate(cols):
        a = -math.pi / 2 + i * 2 * math.pi / len(cols)
        c.circle(7.5 + 5.4 * math.cos(a), 7.5 + 5.4 * math.sin(a), 0.9, col)
    c.circle(7.5, 7.5, 1.3, "y")
    return c.outline()

def pill(el, main=None, light=None, glow=False, size=4.2):
    c = C(); m, d, l = EL[el]
    if glow:
        c.ring(7.5, 7.5, 6.6, l)
    c.circle(7.5, 8, size, main or m); c.circle(8.5, 9, size - 1.6, d if main is None else main)
    c.circle(7.5, 8, size - 1.2, main or m)
    c.circle(6, 6.4, 1.3, light or l); c.px(5, 5, "w")
    return c.outline()

def capsule(el, a, b):
    c = C()
    c.line(3, 11, 11, 3, a, 3); c.line(7, 7, 11, 3, b, 3); c.line(8, 7, 12, 3, b, 3)
    c.px(5, 9, "w"); c.px(10, 4, "w")
    return c.outline()

def elixir(el):
    c = C(); m, d, l = EL[el]
    c.circle(7.5, 10, 4.5, "c"); c.circle(7.5, 11, 3.5, m); c.rect(6, 2, 9, 6, "c"); c.rect(5, 1, 10, 2, "u")
    c.px(5, 9, "w"); c.px(6, 8, "w"); c.circle(8.5, 11.5, 1, l)
    return c.outline()

def bird(el, body, wing, beak="y", crest=None):
    c = C()
    c.circle(7, 8, 3.4, body); c.circle(11, 5, 2.2, body)
    c.tri([(4, 7), (1, 2), (9, 7)], wing); c.tri([(5, 9), (0, 12), (8, 11)], wing)
    c.rect(13, 5, 14, 5, beak); c.px(11, 4, "w"); c.px(12, 4, "k")
    c.line(5, 12, 4, 14, beak); c.line(8, 12, 9, 14, beak)
    if crest:
        c.px(10, 2, crest); c.px(11, 2, crest); c.px(12, 1, crest)
    return c.outline()

def fox(el):
    c = C()
    c.circle(6, 9, 3.6, "o"); c.tri([(3, 6), (4, 1), (7, 5)], "o"); c.tri([(7, 5), (10, 1), (10, 6)], "o")
    c.circle(6, 10, 1.6, "w"); c.px(5, 7, "k"); c.px(8, 7, "k"); c.px(6, 9, "k")
    c.line(10, 12, 14, 7, "o", 2); c.px(14, 6, "w"); c.px(15, 6, "w"); c.px(4, 2, "r"); c.px(9, 2, "r")
    return c.outline()

def toad(el):
    c = C()
    c.circle(7.5, 9.5, 5.2, "n"); c.circle(4.5, 5.5, 1.8, "n"); c.circle(10.5, 5.5, 1.8, "n")
    c.px(4, 5, "y"); c.px(10, 5, "y"); c.px(5, 5, "k"); c.px(11, 5, "k")
    c.line(4, 10, 11, 10, "N"); c.circle(7.5, 12.5, 2, "l"); c.px(3, 9, "b"); c.px(12, 12, "b")
    c.rect(1, 14, 4, 15, "n"); c.rect(11, 14, 14, 15, "n")
    return c.outline()

def lion(el):
    c = C()
    c.circle(7.5, 7, 6, "u"); c.circle(7.5, 7.5, 4, "y"); c.rect(5, 13, 10, 15, "t")
    c.rect(5, 6, 6, 6, "k"); c.rect(9, 6, 10, 6, "k"); c.rect(7, 8, 8, 8, "R")
    c.line(5, 10, 10, 10, "w"); c.px(2, 2, "t"); c.px(13, 2, "t")
    return c.outline()

def crane(el):
    c = C()
    c.tri([(2, 9), (8, 3), (13, 9)], "w"); c.tri([(2, 9), (8, 12), (13, 9)], "g")
    c.line(8, 3, 11, 1, "w"); c.px(12, 1, "r"); c.line(8, 9, 8, 12, "G")
    return c.outline()

def flag(el, cloth=None, shape="rect", emblem=None, pole="u"):
    c = C(); m, d, l = EL[el]
    cloth = cloth or m
    c.line(2, 1, 2, 15, pole); c.px(2, 0, "y")
    if shape == "rect":
        c.rect(3, 2, 13, 8, cloth); c.line(3, 8, 13, 8, d)
    elif shape == "tri":
        c.tri([(3, 2), (14, 5), (3, 9)], cloth)
    elif shape == "banner":
        c.rect(3, 2, 11, 12, cloth); c.tri([(3, 12), (7, 15), (11, 12)], cloth); c.rect(3, 1, 12, 1, "Y")
    elif shape == "swallow":
        c.rect(3, 2, 13, 9, cloth); c.tri([(10, 5), (14, 2), (14, 9)], ".")
    if emblem:
        emblem(c, m, d, l)
    return c.outline()


def em_flame(c, m, d, l):
    c.tri([(6, 8), (8, 3), (10, 8)], "o"); c.circle(8, 7, 1, "y")

def em_snow(c, m, d, l):
    c.line(7, 4, 7, 9, "b"); c.line(5, 6, 9, 6, "b"); c.px(5, 4, "c"); c.px(9, 8, "c")

def em_leaf(c, m, d, l):
    c.circle(7.5, 6.5, 1.8, "n"); c.px(9, 9, "N")

def em_bolt(c, m, d, l):
    c.line(9, 3, 6, 6, "p"); c.line(6, 6, 9, 7, "p"); c.line(9, 7, 6, 10, "y")

def em_star(c, m, d, l):
    for (x, y) in ((5, 5), (9, 4), (7, 8), (10, 9), (4, 9)):
        c.px(x, y, "y")
    c.line(5, 5, 9, 4, "B"); c.line(9, 4, 7, 8, "B")

def em_sword(c, m, d, l):
    c.line(5, 10, 10, 4, "G"); c.line(4, 8, 7, 11, m)

def em_cross(c, m, d, l):
    c.rect(7, 4, 8, 9, "r"); c.rect(5, 6, 10, 7, "r")

def em_shield(c, m, d, l):
    c.rect(5, 4, 10, 7, "u"); c.tri([(5, 7), (7.5, 10), (10, 7)], "u")

def em_spiral(c, m, d, l):
    c.ring(7.5, 6.5, 2.4, "p"); c.px(7, 6, "p")

def em_herb(c, m, d, l):
    c.line(6, 9, 6, 4, "n"); c.px(5, 5, "l"); c.px(7, 6, "l"); c.px(5, 7, "l")

def em_tiger(c, m, d, l):
    c.rect(5, 3, 10, 7, "o"); c.line(5, 4, 6, 4, "k"); c.line(9, 4, 10, 4, "k"); c.line(7, 3, 8, 6, "k")

def em_eye(c, m, d, l):
    c.rect(5, 4, 10, 6, "w"); c.rect(7, 4, 8, 6, "B")


ITEMS = {
    "rusty_jian": lambda: blade("metal", blade="u", edge="t", tassel="R"),
    "flying_dagger": lambda: blade("metal", length=7),
    "heavy_broadsword": lambda: blade("metal", width=2, length=10, blade="G", edge="g"),
    "iron_spear": lambda: spear("metal"),
    "twin_hooks": lambda: hooks("metal"),
    "thunder_saber": lambda: blade("lightning", blade="p", edge="y", curve=-1.4),
    "flame_edge": lambda: blade("fire", blade="o", edge="y", curve=-1),
    "jade_guard_blade": lambda: blade("earth", blade="n", edge="l", width=2, length=9),
    "ghost_needle": lambda: needle("water"),
    "bamboo_staff": lambda: staff("wood", top="n"),
    "sword_scripture": lambda: scroll("metal", em_sword),
    "hundred_cuts_manual": lambda: book("metal", lambda c, m, d, l: c.line(5, 8, 8, 5, "G")),
    "sword_intent_scroll": lambda: scroll("lightning", em_sword, "p"),
    "wind_slash_talisman": lambda: talisman("lightning"),
    "jade_pendant": lambda: pendant("earth", gem="n"),
    "minor_healing_pill": lambda: pill("wood"),
    "iron_skin_pill": lambda: pill("earth", main="u", light="t"),
    "qi_gourd": lambda: gourd("water"),
    "turtle_shell": lambda: shell("water"),
    "whetstone": lambda: stone("earth"),
    "lucky_coin": lambda: coin("metal"),
    "vine_charm": lambda: vine("wood"),
    "fire_crow": lambda: bird("fire", "R", "r", beak="o", crest="o"),
    "spirit_fox": lambda: fox("fire"),
    "thunder_hawk": lambda: bird("lightning", "P", "p", beak="y", crest="y"),
    "honed_jian": lambda: blade("metal", blade="w", edge="c", tassel="b", length=12),
    "phoenix_edge": lambda: blade("fire", blade="r", edge="y", tassel="y", curve=-1.2, length=12),
    "storm_saber": lambda: blade("lightning", blade="y", edge="w", tassel="c", curve=-1.6, width=2),
    "living_staff": lambda: staff("wood", top="m"),
    "phantom_dagger": lambda: blade("water", blade="c", edge="w", length=8, tassel="p"),
    "thousand_cuts_canon": lambda: book("metal", lambda c, m, d, l: (c.line(5, 8, 8, 5, "y"), c.line(5, 5, 8, 8, "y"))),
    "qi_condensing_pill": lambda: pill("wood", main="c", light="w"),
    "fire_pill": lambda: pill("fire"),
    "thunder_pellet": lambda: pill("lightning", size=3.4),
    "iron_bone_pill": lambda: capsule("metal", "g", "G"),
    "alchemy_furnace": lambda: furnace("fire"),
    "herb_basket": lambda: basket("wood"),
    "venom_pill": lambda: pill("water", main="n", light="l"),
    "golden_core_pill": lambda: pill("earth", main="y", light="w", glow=True),
    "cauldron_toad": lambda: toad("water"),
    "thousand_herbs_manual": lambda: book("earth", em_herb),
    "nine_turn_elixir": lambda: elixir("earth"),
    "cinnabar_pill": lambda: pill("fire", main="R", light="r"),
    "thunderfire_pill": lambda: pill("lightning", main="o", light="y", glow=True),
    "spirit_spring_pill": lambda: pill("wood", main="c", light="w", glow=True),
    "fireball_scroll": lambda: scroll("fire", em_flame),
    "ice_lance_scroll": lambda: scroll("water", em_snow),
    "spirit_ink_scroll": lambda: scroll("wood", em_leaf),
    "echo_scroll": lambda: scroll("lightning", em_spiral),
    "arcane_focus": lambda: orb("metal"),
    "mana_spring": lambda: spring("water"),
    "chain_lightning_scroll": lambda: scroll("lightning", em_bolt),
    "barrier_scroll": lambda: scroll("earth", em_shield),
    "meteor_scroll": lambda: scroll("fire", lambda c, m, d, l: (c.circle(8, 6, 1.6, "o"), c.line(5, 9, 7, 7, "r")), "R"),
    "healing_sutra": lambda: scroll("wood", em_cross),
    "star_chart": lambda: scroll("metal", em_star, "B"),
    "paper_crane": lambda: crane("metal"),
    "steam_burst_scroll": lambda: scroll("water", lambda c, m, d, l: (c.circle(6, 6, 1.5, "g"), c.circle(9, 7, 1.5, "w")), "c"),
    "command_flag": lambda: flag("metal", cloth="r", emblem=lambda c, m, d, l: c.rect(6, 4, 9, 6, "y")),
    "war_banner": lambda: flag("fire", shape="banner", emblem=lambda c, m, d, l: c.rect(6, 4, 8, 9, "y")),
    "ward_flag": lambda: flag("earth", cloth="t", emblem=em_shield),
    "wind_pennant": lambda: flag("lightning", shape="tri"),
    "array_core": lambda: array_disc("earth"),
    "bronze_gong": lambda: gong("metal"),
    "healing_flag": lambda: flag("wood", cloth="w", emblem=em_cross),
    "thunder_flag": lambda: flag("lightning", shape="swallow", emblem=em_bolt),
    "signal_fire_flag": lambda: flag("fire", cloth="o", emblem=em_flame),
    "tiger_banner": lambda: flag("metal", shape="banner", cloth="y", emblem=em_tiger),
    "guardian_lion": lambda: lion("earth"),
    "five_element_array": lambda: array_disc("earth", colors=["r", "b", "n", "g", "y"]),
    "generals_standard": lambda: flag("metal", shape="banner", cloth="R", pole="Y", emblem=lambda c, m, d, l: (c.rect(5, 4, 9, 8, "y"), c.rect(6, 5, 8, 7, "R"))),
}


# ---------- Enemies and Cultivators ----------

def quad(body, dark, eye="r", tusk=None, ears=False, back=None):
    c = C()
    c.circle(7, 8, 4.6, body); c.circle(11.5, 7, 3, body); c.rect(3, 12, 4, 14, dark); c.rect(9, 12, 10, 14, dark)
    c.px(12, 6, eye); c.rect(14, 8, 15, 9, dark)
    if tusk: c.px(13, 10, tusk); c.px(14, 10, tusk)
    if ears: c.tri([(10, 4), (11, 1), (12, 4)], body); c.tri([(12, 4), (14, 1), (14, 5)], body)
    if back: c.line(3, 4, 9, 4, back)
    return c.outline()

def ape():
    c = C()
    c.circle(7.5, 9, 5, "d"); c.circle(7.5, 4.5, 3.2, "d"); c.circle(7.5, 5.5, 2, "t")
    c.px(6, 4, "r"); c.px(9, 4, "r"); c.rect(1, 9, 3, 14, "d"); c.rect(12, 9, 14, 14, "d"); c.line(5, 8, 10, 8, "G")
    c.rect(4, 14, 6, 15, "d"); c.rect(9, 14, 11, 15, "d")
    return c.outline()

def wisp():
    c = C()
    c.circle(7.5, 7, 4.2, "c"); c.circle(7.5, 7, 2.6, "w"); c.tri([(4, 9), (7.5, 15), (11, 9)], "c")
    c.px(6, 6, "B"); c.px(9, 6, "B"); c.px(2, 3, "c"); c.px(13, 2, "c"); c.px(13, 12, "c")
    return c.outline()

def ghost():
    c = C()
    c.circle(7.5, 6, 4.8, "w"); c.rect(3, 6, 12, 13, "w")
    for x in (3, 6, 9, 12): c.px(x, 14, "w")
    c.rect(5, 5, 6, 7, "P"); c.rect(9, 5, 10, 7, "P"); c.px(5, 8, "c"); c.px(10, 8, "c"); c.rect(7, 10, 8, 11, "P")
    return c.outline()

def imp(body="r", dark="R", size=1.0, horns="w"):
    c = C()
    c.circle(7.5, 9, 4.2 * size, body); c.circle(7.5, 4.5, 2.8, body)
    c.tri([(4, 3), (3, 0), (6, 2)], horns); c.tri([(9, 2), (12, 0), (11, 3)], horns)
    c.px(6, 4, "y"); c.px(9, 4, "y"); c.line(6, 6, 9, 6, dark)
    c.tri([(1, 6), (4, 9), (3, 12)], dark); c.tri([(14, 6), (11, 9), (12, 12)], dark)
    c.rect(5, 13, 6, 15, dark); c.rect(9, 13, 10, 15, dark)
    return c.outline()

def golem(body, dark, eye):
    c = C()
    c.rect(4, 1, 11, 6, body); c.rect(2, 7, 13, 12, body); c.rect(0, 7, 2, 13, dark); c.rect(13, 7, 15, 13, dark)
    c.rect(4, 13, 6, 15, dark); c.rect(9, 13, 11, 15, dark); c.rect(5, 3, 6, 4, eye); c.rect(9, 3, 10, 4, eye)
    c.line(5, 9, 10, 10, dark)
    return c.outline()

def figure(robe, trim, hair="U", weapon=None, sash=None):
    c = C()
    c.circle(7.5, 3.5, 2.4, "s"); c.rect(5, 0, 10, 2, hair); c.px(7, 0, hair); c.px(8, -1, hair)
    c.px(6, 3, "k"); c.px(9, 3, "k")
    c.tri([(3, 15), (7.5, 6), (12, 15)], robe); c.rect(5, 6, 10, 10, robe); c.line(7, 6, 8, 11, trim)
    c.rect(5, 10, 10, 10, sash or trim); c.rect(2, 7, 4, 11, robe); c.rect(11, 7, 13, 11, robe)
    c.px(3, 12, "s"); c.px(12, 12, "s")
    if weapon: weapon(c)
    return c.outline()

def cloud(color="d", bolt="y", crown=False):
    c = C()
    c.circle(5, 5, 3.5, color); c.circle(10, 4.5, 3.8, color); c.circle(7.5, 7, 3, color)
    c.line(8, 9, 6, 12, bolt); c.line(6, 12, 9, 12, bolt); c.line(9, 12, 7, 15, bolt)
    c.px(5, 5, "w"); c.px(10, 4, "w")
    if crown: c.rect(4, 0, 11, 1, "y"); c.px(4, -1, "y")
    return c.outline()

def serpent(body="n", light="l", crown=False):
    c = C()
    c.ring(8, 10, 4.5, body); c.ring(8, 10, 3.5, light); c.circle(4, 4.5, 2.8, body)
    c.px(3, 4, "y"); c.px(5, 4, "y"); c.line(1, 6, 0, 7, "r")
    c.line(4, 7, 4, 10, body)
    if crown: c.rect(2, 0, 6, 1, "y")
    return c.outline()

def mirror(frame="Y", glass="c", crown=False, angry=False):
    c = C()
    c.circle(7.5, 7, 5.6, frame); c.circle(7.5, 7, 4.2, glass); c.line(5, 4, 8, 3, "w"); c.line(4, 7, 9, 3, "w")
    c.rect(6, 12, 9, 15, frame)
    if angry: c.px(6, 7, "r"); c.px(9, 7, "r"); c.line(5, 5, 7, 6, "R"); c.line(10, 5, 8, 6, "R")
    if crown: c.rect(5, 0, 10, 0, "y")
    return c.outline()

def w_sword(c): c.line(13, 13, 15, 4, "g")
def w_staff(c): c.line(13, 15, 14, 3, "u"); c.px(14, 2, "c")
def w_gourd(c): c.circle(13.5, 12, 1.5, "t")
def w_flag(c): c.line(13, 15, 13, 2, "u"); c.rect(14, 2, 15, 5, "r")

def ox():
    # Kui: a one-legged thunder ox with a drum-hide back.
    c = C()
    c.circle(7, 8, 4.6, "P"); c.circle(11.5, 7, 3, "P"); c.rect(6, 12, 8, 15, "p")
    c.px(12, 6, "y"); c.rect(14, 8, 15, 9, "p")
    c.line(10, 4, 9, 1, "w"); c.line(13, 4, 14, 1, "w")
    c.circle(6, 6, 2, "t"); c.px(6, 6, "R"); c.line(1, 10, 0, 13, "y")
    return c.outline()

def nian():
    # A red New Year beast with a horn and a golden mane.
    c = C()
    c.circle(7, 9, 4.6, "r"); c.circle(11, 6.5, 3.4, "r"); c.circle(9, 5, 2.4, "y")
    c.line(12, 3, 14, 0, "w"); c.px(12, 6, "y"); c.rect(13, 8, 15, 9, "R"); c.px(14, 10, "w")
    c.rect(3, 12, 4, 15, "R"); c.rect(9, 12, 10, 15, "R"); c.line(2, 6, 1, 3, "y")
    return c.outline()

def fox_spirit():
    c = C()
    c.circle(7, 9, 3.6, "w"); c.circle(11, 6, 2.8, "w"); c.tri([(9, 4), (10, 0), (11, 4)], "w"); c.tri([(11, 4), (13, 0), (13, 5)], "w")
    c.px(12, 6, "m"); c.px(14, 7, "k"); c.rect(5, 12, 5, 14, "t"); c.rect(9, 12, 9, 14, "t")
    for i, x in enumerate((1, 2, 3)): c.line(4, 9, x, 3 + i * 3, "m")
    return c.outline()

def hungry_ghost():
    c = C()
    c.circle(7.5, 5, 3.6, "l"); c.rect(5, 5, 10, 13, "l"); c.circle(7.5, 11, 2.4, "l")
    c.px(6, 4, "k"); c.px(9, 4, "k"); c.rect(6, 7, 9, 9, "R"); c.px(7, 7, "w"); c.px(8, 9, "w")
    c.line(4, 8, 1, 12, "l"); c.line(11, 8, 14, 12, "l"); c.px(6, 14, "l"); c.px(9, 14, "l")
    return c.outline()

def shui_gui():
    c = C()
    c.circle(7.5, 6, 4.6, "B"); c.rect(3, 6, 12, 13, "B")
    for x in (3, 6, 9, 12): c.px(x, 14, "B")
    c.rect(3, 1, 12, 3, "N"); c.line(3, 3, 2, 10, "N"); c.line(12, 3, 13, 10, "N")
    c.px(6, 6, "c"); c.px(9, 6, "c"); c.line(6, 9, 9, 9, "k")
    c.px(10, 12, "w"); c.px(11, 11, "m")
    return c.outline()

def taotie():
    # The bronze-vessel mask: a great face that is mostly mouth.
    c = C()
    c.rect(1, 3, 14, 12, "Y"); c.rect(3, 1, 5, 3, "Y"); c.rect(10, 1, 12, 3, "Y")
    c.rect(3, 5, 5, 6, "k"); c.rect(10, 5, 12, 6, "k"); c.px(4, 5, "r"); c.px(11, 5, "r")
    c.rect(3, 8, 12, 11, "R"); for_x = [4, 6, 9, 11]
    for x in for_x: c.px(x, 8, "w"); c.px(x, 11, "w")
    c.line(1, 7, 0, 10, "U"); c.line(14, 7, 15, 10, "U"); c.rect(5, 13, 10, 14, "U")
    return c.outline()

def jiangshi():
    c = C()
    c.circle(7.5, 3.5, 2.4, "l"); c.rect(5, 0, 10, 1, "k"); c.rect(6, 2, 9, 4, "y"); c.line(7, 2, 7, 4, "r")
    c.tri([(4, 15), (7.5, 6), (11, 15)], "B"); c.rect(5, 6, 10, 10, "B"); c.rect(5, 10, 10, 10, "y")
    c.rect(0, 7, 4, 8, "B"); c.rect(11, 7, 15, 8, "B"); c.px(0, 7, "l"); c.px(15, 7, "l")
    return c.outline()

def w_spear(c): c.line(13, 15, 13, 1, "u"); c.tri([(12, 2), (13, -1), (14, 2)], "G")

ENEMIES = {
    "wild_boar": lambda: quad("u", "U", tusk="w", back="U"),
    "fang_wolf": lambda: quad("G", "d", eye="y", ears=True),
    "iron_back_ape": ape,
    "spirit_wisp": wisp,
    "weeping_ghost": ghost,
    "lesser_imp": lambda: imp(),
    "blood_demon": lambda: imp("R", "k", 1.25, "y"),
    "stone_golem": lambda: golem("G", "d", "c"),
    "bronze_sentinel": lambda: golem("Y", "U", "r"),
    "outer_disciple": lambda: figure("g", "G", weapon=w_sword),
    "inner_disciple": lambda: figure("w", "b", weapon=w_sword, sash="B"),
    "kui": ox,
    "nian": nian,
    "fox_spirit": fox_spirit,
    "hungry_ghost": hungry_ghost,
    "shui_gui": shui_gui,
    "yaksha": lambda: imp("b", "B", 1.1, "y"),
    "rakshasa": lambda: imp("n", "N", 1.25, "w"),
    "taotie": taotie,
    "terracotta_soldier": lambda: figure("u", "U", hair="U", weapon=w_spear, sash="t"),
    "jiangshi": jiangshi,
    "core_disciple": lambda: figure("w", "y", weapon=w_sword, sash="y"),
    "demonic_cultivator": lambda: figure("P", "R", hair="d", weapon=w_sword, sash="R"),
    "boss_tribulation": lambda: cloud(),
    "boss_jade_serpent": lambda: serpent(),
    "boss_mirror_sovereign": lambda: mirror(),
    "boss_endless_tribulation": lambda: cloud("P", "c", crown=True),
    "boss_endless_serpent": lambda: serpent("B", "c", crown=True),
    "boss_endless_mirror": lambda: mirror("P", "m", crown=True, angry=True),
}

CULTIVATORS = {
    "cultivator_sword": lambda: figure("b", "w", weapon=w_sword),
    "cultivator_alchemy": lambda: figure("o", "y", weapon=w_gourd, sash="R"),
    "cultivator_mage": lambda: figure("p", "y", hair="d", weapon=w_staff),
    "cultivator_formation": lambda: figure("t", "R", weapon=w_flag, sash="u"),
}

# ---------- App icon ----------
ICON_N, ICON_PX = 32, 1024
ICON_PATH = "App/Assets.xcassets/AppIcon.appiconset/icon-1024.png"

def app_icon():
    """The Sword Cultivator's Backpack with a jian sticking out of it, fully opaque (SPRITES.md 4)."""
    c = C(ICON_N)
    # Jian, blade up out of the Backpack's mouth toward the top right.
    for i in range(11):
        x, y = 15 + i, 14 - i
        c.px(x, y, "g"); c.px(x + 1, y, "w"); c.px(x, y - 1, "G")
    c.px(26, 3, "w")                                    # point
    # Backpack.
    c.rect(6, 14, 24, 29, "u"); c.rect(22, 14, 24, 29, "U"); c.rect(6, 15, 7, 28, "t")
    for x, y in ((6, 14), (24, 14), (6, 29), (24, 29)):
        c.px(x, y, ".")
    c.rect(7, 13, 23, 13, "u")                          # mouth
    c.rect(6, 15, 24, 20, "U"); c.rect(7, 21, 23, 21, "U"); c.rect(6, 15, 24, 15, "u")   # flap
    c.rect(14, 19, 16, 22, "y"); c.px(15, 20, "Y"); c.px(15, 21, "Y")                    # buckle
    c.rect(9, 24, 21, 28, "U"); c.rect(10, 25, 20, 27, "u"); c.rect(10, 25, 20, 25, "t")  # pocket
    c.line(9, 10, 13, 10, "U"); c.px(8, 11, "U"); c.px(8, 12, "U"); c.px(14, 11, "U"); c.px(14, 12, "U")  # carry loop
    # Guard across the blade at the Backpack's mouth, with a tassel.
    c.line(14, 10, 19, 15, "Y", w=2); c.px(16, 12, "y"); c.px(17, 13, "y")
    c.line(20, 16, 21, 20, "r"); c.px(21, 21, "R")
    c.outline()
    # Opaque background with a soft halo behind the silhouette.
    bg = C(ICON_N); bg.rect(0, 0, ICON_N - 1, ICON_N - 1, "B"); bg.circle(15.5, 16, 14, "b")
    for y in range(ICON_N):
        for x in range(ICON_N):
            if c.g[y][x] == ".":
                c.g[y][x] = bg.g[y][x]
    return c


def write_icon(repo):
    from PIL import Image
    rows = app_icon().rows()
    img = Image.new("RGB", (ICON_N, ICON_N))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            img.putpixel((x, y), tuple(int(PALETTE[ch][i:i + 2], 16) for i in (0, 2, 4)))
    img.resize((ICON_PX, ICON_PX), Image.NEAREST).save(f"{repo}/{ICON_PATH}")


def main(repo, preview):
    sprites = {}
    for table in (ITEMS, ENEMIES, CULTIVATORS):
        for key, make in table.items():
            sprites[key] = make().rows()
    data = {"size": N, "palette": PALETTE, "sprites": sprites}
    with open(f"{repo}/Content/sprites.json", "w") as f:
        f.write("{\n")
        f.write(f'  "size": {N},\n')
        f.write('  "palette": ' + json.dumps(PALETTE) + ",\n")
        f.write('  "sprites": {\n')
        keys = list(sprites)
        for i, key in enumerate(keys):
            rows = ",\n      ".join(json.dumps(r) for r in sprites[key])
            f.write(f'    "{key}": [\n      {rows}\n    ]' + ("," if i < len(keys) - 1 else "") + "\n")
        f.write("  }\n}\n")

    from PIL import Image, ImageDraw
    scale, cols = 5, 12
    cell = N * scale + 8
    keys = list(sprites)
    img = Image.new("RGB", (cols * cell, ((len(keys) + cols - 1) // cols) * cell), "#2a2438")
    for i, key in enumerate(keys):
        ox, oy = (i % cols) * cell + 4, (i // cols) * cell + 4
        for y, row in enumerate(sprites[key]):
            for x, ch in enumerate(row):
                if ch != ".":
                    ImageDraw.Draw(img).rectangle([ox + x * scale, oy + y * scale, ox + x * scale + scale - 1, oy + y * scale + scale - 1], fill="#" + PALETTE[ch])
    img.save(preview)
    write_icon(repo)
    print(len(sprites), "sprites and the app icon")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
