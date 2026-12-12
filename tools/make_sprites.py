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


SCALE = 1  # set by scaled()


class C:
    """A canvas of w x h pixels (square n x n by default). k scales every coordinate, so a
    16x16 motif can be redrawn at a larger size with finer lines."""
    def __init__(self, w=None, h=None, k=None):
        self.k = k or SCALE
        self.w = w or N * self.k
        self.h = h if h is not None else self.w
        self.g = [["."] * self.w for _ in range(self.h)]

    @property
    def n(self):
        return self.w

    def px(self, x, y, c):
        if self.k > 1:
            return self.dot(x, y, c)
        self.set(x, y, c)

    def set(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.g[y][x] = c

    def dot(self, x, y, c):
        """One pixel at k=1, a k x k block when scaled."""
        k = self.k
        for dy in range(k):
            for dx in range(k):
                self.set(round(x * k) + dx, round(y * k) + dy, c)

    def line(self, x0, y0, x1, y1, c, w=1):
        k = self.k
        x0, y0, x1, y1 = x0 * k, y0 * k, x1 * k, y1 * k
        steps = max(abs(x1 - x0), abs(y1 - y0), 1)
        steps = int(math.ceil(steps))
        for i in range(steps + 1):
            x = round(x0 + (x1 - x0) * i / steps)
            y = round(y0 + (y1 - y0) * i / steps)
            for dx in range(w * k if k > 1 and w > 1 else w):
                for dy in range(w * k if k > 1 and w > 1 else w):
                    self.set(x + dx, y + dy, c)

    def rect(self, x0, y0, x1, y1, c):
        k = self.k
        for y in range(round(y0 * k), round(y1 * k) + k):
            for x in range(round(x0 * k), round(x1 * k) + k):
                self.set(x, y, c)

    def circle(self, cx, cy, r, c):
        k = self.k
        cx, cy, r = cx * k + (k - 1) / 2, cy * k + (k - 1) / 2, r * k
        for y in range(self.h):
            for x in range(self.w):
                if (x - cx) ** 2 + (y - cy) ** 2 <= r * r + r * 0.6:
                    self.set(x, y, c)

    def ellipse(self, cx, cy, rx, ry, c):
        for y in range(self.h):
            for x in range(self.w):
                if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.05:
                    self.set(x, y, c)

    def ring(self, cx, cy, r, c):
        k = self.k
        cx, cy, r = cx * k + (k - 1) / 2, cy * k + (k - 1) / 2, r * k
        for y in range(self.h):
            for x in range(self.w):
                d = math.hypot(x - cx, y - cy)
                if r - 0.6 <= d <= r + 0.5:
                    self.set(x, y, c)

    def tri(self, pts, c):
        k = self.k
        (ax, ay), (bx, by), (cx, cy) = [(x * k + (k - 1) / 2, y * k + (k - 1) / 2) for x, y in pts]
        def s(px, py, qx, qy, rx, ry):
            return (px - rx) * (qy - ry) - (qx - rx) * (py - ry)
        for y in range(self.h):
            for x in range(self.w):
                d1 = s(x, y, ax, ay, bx, by); d2 = s(x, y, bx, by, cx, cy); d3 = s(x, y, cx, cy, ax, ay)
                neg = d1 < 0 or d2 < 0 or d3 < 0; pos = d1 > 0 or d2 > 0 or d3 > 0
                if not (neg and pos):
                    self.set(x, y, c)

    def paste(self, other, ox, oy):
        """Copies another canvas's opaque pixels in, its top left at (ox, oy)."""
        for y, row in enumerate(other.g):
            for x, ch in enumerate(row):
                if ch != ".":
                    self.set(ox + x, oy + y, ch)
        return self

    def outline(self):
        out = [row[:] for row in self.g]
        for y in range(self.h):
            for x in range(self.w):
                if self.g[y][x] != ".":
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < self.w and 0 <= ny < self.h and self.g[ny][nx] not in ".k":
                        out[y][x] = "k"
                        break
        self.g = out
        return self

    def mask(self, cells):
        """Clears every pixel outside the footprint's cells ([column, row], 16 pixels each)."""
        keep = {(c, r) for c, r in cells}
        for y in range(self.h):
            for x in range(self.w):
                if (x // N, y // N) not in keep:
                    self.g[y][x] = "."
        return self

    def rows(self):
        return ["".join(r) for r in self.g]


# ---------- Footprint-sized Item motifs (SPRITES.md 2) ----------
# 16 pixels per footprint cell, drawn in the unrotated footprint. Pixels outside the cells
# are cleared by mask(), so a drawing may lean on its own outline at the edge.

TALL, WIDE, SQUARE = [(0, 0), (0, 1)], [(0, 0), (1, 0)], [(0, 0), (1, 0), (0, 1), (1, 1)]
ELL = [(0, 0), (0, 1), (1, 1)]


def fit(c, cells):
    return c.outline().mask(cells)


def jian_v(el, blade="g", edge="w", width=1, tassel=None, curve=0, tip=2, h=32):
    """A straight or curved blade, point up, 16 wide and h tall (32, or 48 for a 1x3 blade)."""
    c = C(16, h); m, d, l = EL[el]
    top, bottom = tip, h - 11
    for y in range(top, bottom + 1):
        t = (y - top) / (bottom - top)
        bend = round(curve * math.sin(t * math.pi))
        span = 0 if y < top + 2 else width
        x0 = 7 - span // 2 + bend
        for x in range(x0, x0 + span + 1):
            c.px(x, y, blade)
        c.px(x0 + span + 1, y, edge)
    g = h - 10
    c.rect(3, g, 12, g + 1, m); c.rect(4, g, 11, g, l); c.px(2, g + 1, d); c.px(13, g + 1, d)   # guard
    for y in range(g + 2, h - 2):                                                                 # wrapped handle
        c.rect(7, y, 8, y, "u" if y % 2 else "U")
    c.rect(6, h - 2, 9, h - 2, m)                                                                 # pommel
    if tassel:
        c.line(10, h - 2, 11, h - 1, tassel); c.px(12, h - 1, tassel)
    return fit(c, [(0, r) for r in range(h // N)])


def staff_v(el, top="l"):
    c = C(16, 32); m, d, l = EL[el]
    c.line(7, 8, 7, 31, "u"); c.line(8, 8, 8, 31, "U")
    for y in (13, 19, 25):
        c.rect(7, y, 8, y, l)
    c.circle(7.5, 4.5, 3.4, top); c.circle(6.5, 3.5, 1.2, "w")
    c.px(3, 8, m); c.px(12, 7, m); c.px(11, 10, l); c.px(4, 11, l)
    return fit(c, TALL)


def emblem_layer(emblem, el, dy):
    e = C(); m, d, l = EL[el]
    emblem(e, m, d, l)
    out = C(16, 32)
    return out.paste(e, 0, dy)


def scroll_v(el, emblem=None, ribbon=None):
    """A hanging scroll, 16x32."""
    c = C(16, 32); m, d, l = EL[el]
    c.line(7, 0, 4, 2, "U"); c.line(8, 0, 11, 2, "U")
    c.rect(1, 2, 14, 3, "u"); c.px(0, 2, "U"); c.px(15, 3, "U")
    c.rect(3, 4, 12, 26, "t"); c.rect(4, 4, 11, 25, "w")
    for y, x1 in ((15, 10), (17, 9), (19, 10), (21, 8), (23, 10)):
        c.line(5, y, x1, y, "G")
    if emblem:
        c.paste(emblem_layer(emblem, el, 2), 0, 0)
    c.rect(1, 27, 14, 28, "u"); c.px(0, 28, "U"); c.px(15, 27, "U")
    c.rect(7, 29, 8, 31, ribbon or m)
    return fit(c, TALL)


def book_v(el, emblem=None):
    """A tall bound manual, 16x32."""
    c = C(16, 32); m, d, l = EL[el]
    c.rect(2, 1, 13, 30, m); c.rect(3, 2, 13, 29, d); c.rect(11, 2, 13, 29, "w")
    for y in range(3, 30, 3):
        c.px(11, y, "g")
    c.rect(4, 3, 9, 12, "t")
    c.line(2, 1, 2, 30, "U")
    for y in (5, 12, 19, 26):
        c.px(3, y, "Y")
    if emblem:
        c.paste(emblem_layer(emblem, el, 1), 0, 0)
    c.rect(5, 17, 8, 17, l); c.rect(5, 19, 7, 19, l)
    return fit(c, TALL)


def gourd_v(el):
    c = C(16, 32); m, d, l = EL[el]
    c.circle(7.5, 9, 4.2, "t"); c.circle(7.5, 21.5, 6.6, "t")
    c.circle(9.5, 23.5, 3, "Y"); c.circle(7.5, 21.5, 5.4, "t")
    c.rect(6, 2, 9, 4, "u"); c.rect(7, 1, 8, 1, "U")
    c.rect(4, 14, 11, 15, m); c.line(11, 15, 13, 19, m); c.px(13, 20, l)
    c.px(5, 7, "w"); c.px(6, 6, "w"); c.px(4, 19, "w"); c.px(4, 20, "w")
    return fit(c, TALL)


def elixir_v(el):
    c = C(16, 32); m, d, l = EL[el]
    c.rect(5, 1, 10, 3, "u"); c.rect(6, 4, 9, 12, "c")
    c.circle(7.5, 21.5, 6.6, "c"); c.circle(7.5, 23, 5.4, m); c.rect(3, 16, 12, 18, "c")
    c.circle(7.5, 23, 5.4, m); c.circle(9.5, 25, 1.4, l); c.circle(5.5, 21, 1, l)
    c.line(4, 17, 4, 20, "w"); c.px(7, 6, "w"); c.px(7, 7, "w")
    return fit(c, TALL)


def pill_bowl_v(el, main, light, glow=True):
    """A glowing pill floating over a jade bowl, 16x32."""
    c = C(16, 32); m, d, l = EL[el]
    if glow:
        c.ring(7.5, 10, 6.4, l)
    c.circle(7.5, 10, 4.2, main); c.circle(8.5, 11, 2.6, "b"); c.circle(7.5, 10, 3, main)
    c.circle(6, 8.4, 1.3, light); c.px(5, 7, "w")
    c.px(3, 19, l); c.px(11, 18, l); c.px(7, 20, light)
    c.rect(1, 22, 14, 23, m); c.tri([(1, 23), (14, 23), (7.5, 30)], m); c.rect(3, 24, 12, 25, d)
    c.rect(5, 30, 10, 31, d); c.px(2, 22, light)
    return fit(c, TALL)


def basket_v(el):
    c = C(16, 32); m, d, l = EL[el]
    c.ring(7.5, 15, 6.2, "u"); c.rect(0, 15, 15, 31, ".")
    c.line(6, 3, 5, 15, "n"); c.line(9, 5, 10, 15, "N"); c.line(7, 8, 8, 15, "n")
    c.circle(5, 5, 2.2, "l"); c.circle(10, 6, 2, "n"); c.circle(7.5, 2.5, 1.6, "m"); c.circle(4, 11, 1.4, "l")
    c.circle(11, 11, 1.6, "l"); c.px(7, 2, "y")
    c.rect(1, 16, 14, 30, "t")
    for y in (18, 21, 24, 27):
        c.line(1, y, 14, y, "u")
    for x in (4, 8, 12):
        c.line(x, 16, x, 30, "Y")
    c.rect(1, 16, 14, 16, "U")
    return fit(c, TALL)


def spring_v(el):
    c = C(16, 32); m, d, l = EL[el]
    c.rect(1, 25, 14, 29, "g"); c.rect(2, 25, 13, 26, "b"); c.rect(1, 29, 14, 30, "G"); c.rect(3, 31, 12, 31, "G")
    c.line(7, 24, 7, 6, "c"); c.line(8, 24, 8, 6, "b")
    for (x, y) in ((5, 4), (10, 4), (3, 8), (12, 8), (2, 13), (13, 13), (4, 18), (11, 19)):
        c.px(x, y, "c")
    c.px(6, 2, "w"); c.px(9, 3, "c"); c.px(8, 1, "w"); c.px(4, 6, "b"); c.px(11, 6, "b")
    return fit(c, TALL)


def gong_v(el):
    c = C(16, 32); m, d, l = EL[el]
    c.line(1, 1, 14, 1, "u"); c.line(1, 2, 14, 2, "U")
    c.line(1, 1, 1, 29, "u"); c.line(14, 1, 14, 29, "u")
    c.rect(0, 29, 3, 30, "U"); c.rect(12, 29, 15, 30, "U")
    c.line(6, 3, 7, 5, "d"); c.line(9, 3, 8, 5, "d")
    c.circle(7.5, 11, 5.4, "Y"); c.circle(7.5, 11, 3.6, "y"); c.circle(7.5, 11, 1.2, "Y"); c.px(5, 8, "w")
    c.line(2, 22, 13, 22, "U")
    c.line(4, 24, 10, 19, "u"); c.circle(11, 18, 1.4, "r")       # mallet
    return fit(c, TALL)


def lion_v(el):
    """A seated guardian lion on a plinth, 16x32."""
    c = C(16, 32)
    c.rect(3, 14, 12, 24, "y"); c.rect(10, 14, 12, 24, "Y")
    c.rect(3, 22, 6, 25, "t"); c.rect(9, 22, 12, 25, "t"); c.px(4, 25, "u"); c.px(10, 25, "u")
    c.circle(13, 17, 1.6, "u")
    c.rect(1, 26, 14, 28, "g"); c.rect(0, 29, 15, 31, "G"); c.line(1, 26, 14, 26, "w")
    c.paste(lion(el), 0, 0)
    return fit(c, TALL)


def spear_h(el, head="g"):
    """A spear lying point right, 32x16."""
    c = C(32, 16); m, d, l = EL[el]
    c.line(1, 8, 21, 8, "u"); c.line(1, 9, 21, 9, "U")
    c.tri([(21, 5), (31, 8), (21, 12)], head); c.line(22, 8, 30, 8, "w")
    c.rect(19, 6, 20, 11, m); c.line(18, 10, 16, 14, m); c.px(17, 13, l)
    c.rect(0, 8, 1, 9, "Y")
    return fit(c, WIDE)


def fox_h(el):
    """A fire fox running left with a long flame tail, 32x16."""
    c = C(32, 16)
    c.ellipse(14, 9.5, 7, 3.4, "o")
    c.circle(6, 7, 3.3, "o"); c.tri([(3, 5), (4, 0), (7, 4)], "o"); c.tri([(6, 4), (9, 0), (9, 5)], "o")
    c.px(4, 1, "r"); c.px(8, 1, "r")
    c.rect(1, 8, 4, 9, "o"); c.px(0, 9, "k"); c.rect(3, 9, 7, 11, "w")
    c.px(5, 6, "k")
    c.ellipse(24.5, 6.5, 5.5, 3, "o"); c.ellipse(28.5, 5, 2.6, 2, "y"); c.px(30, 4, "w"); c.px(31, 5, "y")
    c.line(19, 9, 21, 8, "o", 2)
    for x in (9, 12, 17, 20):
        c.line(x, 12, x - 1, 15, "R")
    c.ellipse(13, 10.5, 4, 1.4, "w")
    return fit(c, WIDE)


def hooks_l(el):
    """Twin hook swords: one standing in the left column, one lying along the bottom row."""
    c = C(32, 32); m, d, l = EL[el]
    # Standing hook.
    c.line(6, 7, 6, 23, "g"); c.line(7, 7, 7, 23, "w")
    c.line(6, 6, 8, 3, "g"); c.line(9, 2, 11, 2, "g"); c.line(12, 3, 12, 6, "g"); c.px(11, 6, "w"); c.px(13, 5, "w")
    c.rect(3, 20, 10, 20, m); c.rect(4, 21, 9, 21, d)
    c.rect(6, 22, 7, 28, "u"); c.rect(6, 29, 7, 29, m)
    # Lying hook.
    c.line(15, 24, 27, 24, "g"); c.line(15, 25, 27, 25, "w")
    c.line(28, 24, 30, 22, "g"); c.line(30, 21, 30, 18, "g"); c.line(29, 18, 27, 18, "g"); c.px(27, 19, "w")
    c.rect(14, 21, 14, 28, m); c.rect(13, 22, 13, 27, d)
    c.rect(10, 24, 12, 25, "u")
    return fit(c, ELL)


def vine_l(el):
    """A charm vine climbing the left column and trailing along the bottom row."""
    c = C(32, 32); m, d, l = EL[el]
    path = [(8, 1), (6, 6), (9, 11), (6, 16), (8, 21), (12, 25), (18, 26), (23, 23), (27, 25), (30, 28)]
    for (x0, y0), (x1, y1) in zip(path, path[1:]):
        c.line(x0, y0, x1, y1, "n"); c.line(x0 + 1, y0, x1 + 1, y1, "N")
    for (x, y) in ((3, 4), (11, 8), (3, 13), (10, 18), (4, 22), (15, 22), (20, 28), (25, 20)):
        c.rect(x, y, x + 1, y + 1, "l"); c.px(x + 1, y, "n")
    c.ring(26, 26, 3, "Y"); c.circle(26, 26, 1, "m")
    c.circle(8, 2, 1.2, "m")
    return fit(c, ELL)


def living_staff_l(el):
    """A staff in the left column with a living vine trailing off it along the bottom row (M13)."""
    c = C(32, 32); m, d, l = EL[el]
    c.line(7, 8, 7, 31, "u"); c.line(8, 8, 8, 31, "U")
    c.circle(7.5, 4.5, 3.4, m); c.circle(6.5, 3.5, 1.2, "w")
    path = [(9, 14), (11, 19), (10, 23), (14, 26), (19, 25), (23, 22), (27, 24), (30, 28)]
    for (x0, y0), (x1, y1) in zip(path, path[1:]):
        c.line(x0, y0, x1, y1, "n"); c.line(x0, y0 + 1, x1, y1 + 1, "N")
    for (x, y) in ((4, 11), (11, 16), (4, 20), (16, 22), (21, 28), (25, 20)):
        c.rect(x, y, x + 1, y + 1, "l"); c.px(x + 1, y, "n")
    c.ring(27, 27, 3, "Y"); c.circle(27, 27, 1, "m")
    return fit(c, ELL)


def broadsword_sq(el):
    """A heavy broadsword lying diagonally, 32x32."""
    c = C(32, 32); m, d, l = EL[el]
    for i in range(19):
        x, y = 9 + i, 22 - i
        for w in range(4):
            c.px(x + w, y, "G" if w < 2 else "g")
        c.px(x + 4, y, "w")
    c.px(28, 3, "g"); c.px(29, 3, "w"); c.px(29, 2, "w")
    c.line(4, 20, 12, 28, m, 2); c.line(5, 20, 12, 27, l)
    c.line(2, 30, 7, 25, "u", 2); c.px(4, 27, "U"); c.px(6, 25, "U")
    c.rect(0, 30, 1, 31, m)
    return fit(c, SQUARE)


def repaint(c, mapping):
    """Swaps palette keys in a finished sprite, for an Evolved Item drawn like its ingredient."""
    c.g = [[mapping.get(ch, ch) for ch in row] for row in c.g]
    return c


def scaled(make, k=2):
    """Redraws a 16x16 motif at k times the size, with a finer outline."""
    global SCALE
    SCALE = k
    try:
        return make()
    finally:
        SCALE = 1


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

def viper(el):
    """A coiled bamboo viper (M20)."""
    c = C(); m, d, l = EL[el]
    c.circle(7.5, 10, 4.5, m); c.circle(7.5, 10, 2.5, "."); c.circle(7.5, 10, 2.5, d)
    c.circle(7.5, 10, 1.2, m)
    c.rect(9, 3, 13, 6, m); c.rect(10, 4, 12, 5, l); c.px(12, 4, "y"); c.px(13, 6, "r"); c.px(14, 7, "r")
    c.line(10, 6, 11, 8, m)
    return c.outline()

def bell(el):
    """A hanging bronze bell with a lightning mark (M20)."""
    c = C(); m, d, l = EL[el]
    c.rect(7, 1, 8, 3, "u")
    c.tri([(3, 13), (7.5, 3), (12, 13)], "Y"); c.rect(4, 8, 11, 13, "Y"); c.rect(5, 7, 10, 12, "y")
    c.line(3, 13, 12, 13, "Y"); c.circle(7.5, 14, 1.2, "u")
    c.line(8, 7, 6, 10, l); c.line(6, 10, 9, 10, l); c.line(9, 10, 7, 12, l)
    return c.outline()

def lotus(el):
    """A frosted lotus (M20)."""
    c = C(); m, d, l = EL[el]
    c.tri([(7.5, 2), (5, 10), (10, 10)], "c"); c.tri([(2, 6), (5, 12), (8, 11)], "w")
    c.tri([(13, 6), (10, 12), (7, 11)], "w"); c.tri([(7.5, 4), (6, 10), (9, 10)], "w")
    c.rect(3, 12, 12, 13, m); c.rect(5, 11, 10, 12, l); c.px(7, 6, "b")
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
    "rusty_jian": lambda: jian_v("metal", blade="u", edge="t", tassel="R"),
    "flying_dagger": lambda: blade("metal", length=7),
    "heavy_broadsword": lambda: broadsword_sq("metal"),
    "iron_spear": lambda: spear_h("metal"),
    "twin_hooks": lambda: hooks_l("metal"),
    "thunder_saber": lambda: jian_v("lightning", blade="p", edge="y", curve=-2),
    "flame_edge": lambda: jian_v("fire", blade="o", edge="y", curve=-1.5),
    "jade_guard_blade": lambda: jian_v("earth", blade="n", edge="l", width=2, tip=4),
    "ghost_needle": lambda: needle("water"),
    "bamboo_staff": lambda: staff_v("wood", top="n"),
    "sword_scripture": lambda: scroll_v("metal", em_sword),
    "hundred_cuts_manual": lambda: book("metal", lambda c, m, d, l: c.line(5, 8, 8, 5, "G")),
    "sword_intent_scroll": lambda: scroll_v("lightning", em_sword, "p"),
    "wind_slash_talisman": lambda: talisman("lightning"),
    "jade_pendant": lambda: pendant("earth", gem="n"),
    "minor_healing_pill": lambda: pill("wood"),
    "iron_skin_pill": lambda: pill("earth", main="u", light="t"),
    "qi_gourd": lambda: gourd_v("water"),
    "turtle_shell": lambda: scaled(lambda: shell("water")),
    "whetstone": lambda: stone("earth"),
    "lucky_coin": lambda: coin("metal"),
    "vine_charm": lambda: vine_l("wood"),
    "fire_crow": lambda: bird("fire", "R", "r", beak="o", crest="o"),
    "spirit_fox": lambda: fox_h("fire"),
    "thunder_hawk": lambda: bird("lightning", "P", "p", beak="y", crest="y"),
    "honed_jian": lambda: jian_v("metal", blade="w", edge="c", tassel="b", tip=1),
    "phoenix_edge": lambda: jian_v("fire", blade="r", edge="y", tassel="y", curve=-1.8, tip=1),
    "storm_saber": lambda: jian_v("lightning", blade="y", edge="w", tassel="c", curve=-2.4, width=2),
    "living_staff": lambda: living_staff_l("wood"),
    "phantom_dagger": lambda: blade("water", blade="c", edge="w", length=8, tassel="p"),
    "thousand_cuts_canon": lambda: book_v("metal", lambda c, m, d, l: (c.line(5, 8, 8, 5, "y"), c.line(5, 5, 8, 8, "y"))),
    "qi_condensing_pill": lambda: pill("wood", main="c", light="w"),
    "fire_pill": lambda: pill("fire"),
    "thunder_pellet": lambda: pill("lightning", size=3.4),
    "iron_bone_pill": lambda: capsule("metal", "g", "G"),
    "alchemy_furnace": lambda: scaled(lambda: furnace("fire")),
    "herb_basket": lambda: basket_v("wood"),
    "venom_pill": lambda: pill("water", main="n", light="l"),
    "golden_core_pill": lambda: pill("earth", main="y", light="w", glow=True),
    "cauldron_toad": lambda: toad("water"),
    "thousand_herbs_manual": lambda: book_v("earth", em_herb),
    "nine_turn_elixir": lambda: elixir_v("earth"),
    "cinnabar_pill": lambda: pill("fire", main="R", light="r"),
    "thunderfire_pill": lambda: pill("lightning", main="o", light="y", glow=True),
    "spirit_spring_pill": lambda: pill_bowl_v("wood", main="c", light="w"),
    "fireball_scroll": lambda: scroll("fire", em_flame),
    "ice_lance_scroll": lambda: scroll("water", em_snow),
    "spirit_ink_scroll": lambda: scroll_v("wood", em_leaf),
    "echo_scroll": lambda: scroll("lightning", em_spiral),
    "arcane_focus": lambda: orb("metal"),
    "mana_spring": lambda: spring_v("water"),
    "chain_lightning_scroll": lambda: scroll_v("lightning", em_bolt),
    "barrier_scroll": lambda: scroll("earth", em_shield),
    "meteor_scroll": lambda: scaled(lambda: scroll("fire", lambda c, m, d, l: (c.circle(8, 6, 1.6, "o"), c.line(5, 9, 7, 7, "r")), "R")),
    "healing_sutra": lambda: scroll("wood", em_cross),
    "star_chart": lambda: scroll_v("metal", em_star, "B"),
    "paper_crane": lambda: crane("metal"),
    "steam_burst_scroll": lambda: scroll("water", lambda c, m, d, l: (c.circle(6, 6, 1.5, "g"), c.circle(9, 7, 1.5, "w")), "c"),
    "command_flag": lambda: flag("metal", cloth="r", emblem=lambda c, m, d, l: c.rect(6, 4, 9, 6, "y")),
    "war_banner": lambda: flag("fire", shape="banner", emblem=lambda c, m, d, l: c.rect(6, 4, 8, 9, "y")),
    "ward_flag": lambda: flag("earth", cloth="t", emblem=em_shield),
    "wind_pennant": lambda: flag("lightning", shape="tri"),
    "array_core": lambda: array_disc("earth"),
    "bronze_gong": lambda: gong_v("metal"),
    "healing_flag": lambda: flag("wood", cloth="w", emblem=em_cross),
    "thunder_flag": lambda: flag("lightning", shape="swallow", emblem=em_bolt),
    "signal_fire_flag": lambda: flag("fire", cloth="o", emblem=em_flame),
    "tiger_banner": lambda: flag("metal", shape="banner", cloth="y", emblem=em_tiger),
    "guardian_lion": lambda: lion_v("earth"),
    "five_element_array": lambda: array_disc("earth", colors=["r", "b", "n", "g", "y"]),
    "generals_standard": lambda: flag("metal", shape="banner", cloth="R", pole="Y", emblem=lambda c, m, d, l: (c.rect(5, 4, 9, 8, "y"), c.rect(6, 5, 8, 7, "R"))),
    # M16: Evolved Items from the reviewed Recipe table (GDD 14l).
    "twin_dragon_jian": lambda: hooks_l("lightning"),
    "heaven_splitting_sword": lambda: broadsword_sq("lightning"),
    "vermilion_bird_blade": lambda: jian_v("fire", blade="R", edge="o", tassel="y", curve=-2.2, width=2, tip=1),
    "thunderclap_saber": lambda: jian_v("lightning", blade="w", edge="y", tassel="p", curve=-2.8, width=2, tip=1),
    "thousand_phantom_blades": lambda: jian_v("water", blade="c", edge="w", tassel="p", tip=1),
    "nine_heavens_thunder_pill": lambda: pill("lightning", main="y", light="w", glow=True),
    "heaven_fire_cauldron": lambda: scaled(lambda: furnace("lightning")),
    "rebirth_elixir": lambda: elixir_v("wood"),
    "foundation_pill": lambda: pill("wood", main="n", light="l", glow=True),
    "toad_venom_pill": lambda: pill("water", main="N", light="n", glow=True),
    "bone_forging_pill": lambda: capsule("metal", "w", "g"),
    "golden_body_pill": lambda: pill("earth", main="Y", light="y", glow=True, size=4.6),
    "tempest_scroll": lambda: scroll_v("lightning", em_spiral, "c"),
    "starfall_scripture": lambda: scaled(lambda: book("fire", em_star)),
    "twin_flame_scroll": lambda: scroll("fire", lambda c, m, d, l: (c.circle(6, 6, 1.4, "o"), c.circle(9, 6, 1.4, "y")), "R"),
    "mirror_ward_scroll": lambda: scroll_v("earth", em_shield, "c"),
    "lotus_sutra": lambda: book_v("wood", em_leaf),
    "steel_crane": lambda: repaint(crane("lightning"), {"w": "c", "g": "b"}),
    "resonance_focus": lambda: orb("lightning", glow="y"),
    "celestial_orrery": lambda: book_v("metal", em_star),
    "marshals_standard": lambda: flag("metal", shape="banner", cloth="B", pole="Y", emblem=em_tiger),
    "heavenly_gate_banner": lambda: flag("earth", shape="banner", cloth="Y", pole="Y", emblem=em_star),
    "gale_banner": lambda: flag("lightning", shape="swallow", cloth="c", emblem=em_spiral),
    "beacon_banner": lambda: flag("fire", shape="banner", cloth="r", emblem=em_flame),
    "sanctuary_flag": lambda: flag("wood", cloth="l", emblem=em_shield),
    "bronze_lion": lambda: repaint(lion_v("metal"), {"y": "o", "Y": "R", "t": "Y"}),
    "steel_command_flag": lambda: flag("metal", cloth="g", emblem=em_sword),
    "lightning_array_core": lambda: array_disc("lightning"),
    "greater_healing_pill": lambda: pill("wood", main="l", light="w", glow=True, size=4.8),
    "black_tortoise_shell": lambda: repaint(scaled(lambda: shell("metal")), {"n": "d", "l": "G", "N": "k"}),
    "jade_fortune_charm": lambda: pendant("wood", gem="y"),
    # M20: Items that apply the new Statuses (GDD 14p).
    "green_bamboo_viper": lambda: viper("wood"),
    "nightshade_pill": lambda: pill("wood", main="P", light="p"),
    "paralysis_needle": lambda: needle("lightning"),
    "thunderclap_bell": lambda: bell("lightning"),
    "frost_lotus": lambda: lotus("water"),
    "glacier_spear": lambda: spear_h("water", head="c"),
    "mudslide_talisman": lambda: repaint(talisman("earth"), {"y": "u", "t": "t", "r": "U"}),
    "earthshaker_gong": lambda: repaint(gong("earth"), {"y": "t", "Y": "u"}),
    # M30: new Sword Evolved Items (GDD 14v).
    "tribulation_saber": lambda: repaint(broadsword_sq("lightning"), {"G": "P", "g": "p", "w": "y"}),
    "mountain_cleaver": lambda: repaint(broadsword_sq("earth"), {"G": "d", "g": "G"}),
    "frost_iron_halberd": lambda: repaint(spear_h("water", head="w"), {"u": "G", "U": "d", "t": "g", "Y": "c", "y": "c"}),
    "jade_ward_blade": lambda: jian_v("earth", blade="l", edge="w", tassel="y", width=2, tip=4),
    # M31: new Alchemy, Mage and Formation Evolved Items (GDD 14v).
    "hundred_venom_gu": lambda: repaint(toad("water"), {"n": "p", "N": "P", "l": "m"}),
    "jade_viper": lambda: repaint(viper("wood"), {"n": "l", "N": "n", "l": "w"}),
    "diamond_body_pill": lambda: pill("earth", main="w", light="c", glow=True, size=4.6),
    "pill_refining_codex": lambda: book_v("fire", em_herb),
    "vermilion_cinnabar_pill": lambda: pill("fire", main="R", light="o", glow=True, size=4.6),
    "frostfire_scroll": lambda: scroll("water", lambda c, m, d, l: (c.circle(6, 6, 1.4, "c"), c.circle(9, 6, 1.4, "o")), "w"),
    "sanctum_scroll": lambda: scroll_v("earth", em_shield, "y"),
    "heaven_thunder_bell": lambda: repaint(bell("lightning"), {"Y": "P", "u": "Y"}),
    "thunder_crane": lambda: repaint(crane("lightning"), {"w": "y", "g": "p", "G": "P"}),
    "falling_star_scroll": lambda: scaled(lambda: scroll("fire", em_star, "R")),
    "storm_banner": lambda: flag("lightning", shape="swallow", cloth="p", emblem=em_bolt),
    "guardian_qilin": lambda: repaint(lion_v("earth"), {"u": "n", "y": "l", "U": "N"}),
    "mountain_ward_flag": lambda: flag("earth", shape="banner", cloth="u", emblem=em_shield),
    "landslide_talisman": lambda: repaint(talisman("earth"), {"y": "U", "t": "u", "r": "k"}),
    "wildfire_beacon": lambda: flag("fire", shape="banner", cloth="o", pole="R", emblem=em_flame),
}



# ---------- M32: Evolved Items grow (GDD 14w) ----------
# Merging makes an Item bigger, so each Evolved Item is drawn at its new shape. Most are
# built from their ingredients' drawings, one per cell or block, plus a few pieces made for
# the extra cells (poles, plinths, flames, falling stars).

def flip(c):
    """Mirrors a finished drawing left to right."""
    c.g = [row[::-1] for row in c.g]
    return c


def shape(cells, *parts):
    """A canvas covering `cells`, with each (drawing, column, row) pasted in at that cell."""
    w = max(col for col, _ in cells) + 1; h = max(row for _, row in cells) + 1
    c = C(w * N, h * N)
    for part, col, row in parts:
        c.paste(part, col * N, row * N)
    return fit(c, cells)


S12, S21, S13, S31 = TALL, WIDE, [(0, 0), (0, 1), (0, 2)], [(0, 0), (1, 0), (2, 0)]
L3, S22 = ELL, SQUARE
L4 = [(0, 0), (0, 1), (0, 2), (1, 2)]
T4 = [(0, 0), (1, 0), (2, 0), (1, 1)]
P5 = [(0, 0), (1, 0), (0, 1), (1, 1), (0, 2)]
S23 = [(0, 0), (1, 0), (0, 1), (1, 1), (0, 2), (1, 2)]


def pole(base=False, color="u"):
    """A flag's pole carried on into the cell below, ending in a stone foot if `base`."""
    c = C()
    c.line(2, 0, 2, 15 if not base else 11, color)
    if base:
        c.rect(0, 12, 5, 13, "g"); c.rect(0, 14, 6, 15, "G"); c.px(1, 12, "w")
    return c.outline()


def shaft_h():
    """The wooden butt of a long pole arm, 16x16."""
    c = C()
    c.line(0, 8, 15, 8, "u"); c.line(0, 9, 15, 9, "U"); c.rect(0, 7, 1, 10, "Y")
    for x in (5, 10):
        c.rect(x, 8, x, 9, "Y")
    return c.outline()


def snake_body(el):
    """A stretch of snake body, 16x16, meeting the next cell at the same height."""
    c = C(); m, d, l = EL[el]
    for x in range(16):
        y = 8 + round(2.4 * math.sin(x / 15 * 2 * math.pi))
        c.rect(x, y - 1, x, y + 1, m); c.px(x, y, l if x % 4 else d)
    return c.outline()


def flame_cell(el):
    """A tall flame, 16x16."""
    c = C(); m, d, l = EL[el]
    c.tri([(3, 15), (8, 1), (13, 15)], "r"); c.tri([(5, 15), (8, 5), (11, 15)], "o")
    c.tri([(6, 15), (8, 9), (10, 15)], "y"); c.px(4, 6, "o"); c.px(12, 8, "o")
    return c.outline()


def plinth(el, trim=None):
    """A stone plinth, 32x16, for a Tier 5 or 6 Item to stand on."""
    c = C(32, 16); m, d, l = EL[el]
    c.rect(2, 3, 29, 5, trim or m); c.rect(4, 6, 27, 12, "g"); c.rect(1, 13, 30, 15, "G")
    for x in (8, 15, 22):
        c.rect(x, 7, x + 1, 11, "G")
    c.rect(3, 3, 28, 3, l)
    return c.outline()


def flames_row(el):
    """A row of flames under a cauldron, 32x16."""
    c = C(32, 16)
    for x0 in (1, 9, 17, 24):
        c.tri([(x0, 15), (x0 + 4, 2), (x0 + 8, 15)], "r"); c.tri([(x0 + 2, 15), (x0 + 4, 6), (x0 + 6, 15)], "y")
    c.rect(0, 0, 31, 1, "d")
    return c.outline()


def starfall_row():
    """Stars falling with trails, 32x16."""
    c = C(32, 16)
    for (x, y) in ((5, 11), (16, 6), (26, 12)):
        c.line(x - 4, y - 5, x, y, "o"); c.line(x - 3, y - 5, x, y - 1, "y")
        c.rect(x - 1, y - 1, x + 1, y + 1, "y"); c.px(x, y, "w")
    return c.outline()


def gate_row():
    """The pillars and step of a gate, 32x16."""
    c = C(32, 16)
    c.rect(2, 0, 6, 12, "R"); c.rect(25, 0, 29, 12, "R"); c.rect(3, 0, 3, 12, "r"); c.rect(26, 0, 26, 12, "r")
    c.rect(0, 13, 31, 15, "G"); c.rect(1, 13, 30, 13, "g")
    c.rect(10, 4, 21, 6, "Y"); c.rect(12, 7, 19, 12, "y")
    return c.outline()


def clouds_row(el):
    """Storm clouds with a bolt, 32x16."""
    c = C(32, 16); m, d, l = EL[el]
    for (x, y, r) in ((6, 9, 4.5), (14, 7, 5.5), (23, 9, 5), (28, 11, 3)):
        c.circle(x, y, r, "g")
    c.rect(2, 11, 30, 14, "g"); c.rect(3, 13, 29, 14, "G")
    c.line(16, 2, 13, 8, l); c.line(13, 8, 17, 8, l); c.line(17, 8, 14, 15, l)
    return c.outline()


TALL_FLAG = lambda make, base=True, color="u": (make, pole(base, color))

M32_ITEMS = {
    # Sword
    "honed_jian": lambda: jian_v("metal", blade="w", edge="c", tassel="b", tip=1, h=48),
    "twin_dragon_jian": lambda: shape(S22, (jian_v("lightning", blade="y", edge="w", curve=-1.5), 0, 0),
                                      (flip(jian_v("lightning", blade="p", edge="y", curve=-1.5)), 1, 0)),
    "heaven_splitting_sword": lambda: shape(S23, (broadsword_sq("lightning"), 0, 0), (clouds_row("lightning"), 0, 2)),
    "phoenix_edge": lambda: shape(L3, (jian_v("fire", blade="r", edge="y", tassel="y", curve=-1.8, tip=1), 0, 0),
                                  (bird("fire", "R", "r", beak="o", crest="o"), 1, 1)),
    "vermilion_bird_blade": lambda: shape(T4, (bird("fire", "R", "o", beak="y", crest="y"), 0, 0),
                                          (jian_v("fire", blade="R", edge="o", tassel="y", width=2, tip=1), 1, 0),
                                          (flip(bird("fire", "R", "o", beak="y", crest="y")), 2, 0)),
    "storm_saber": lambda: jian_v("lightning", blade="y", edge="w", tassel="c", curve=-2.4, width=2, h=48),
    "thunderclap_saber": lambda: shape(L4, (jian_v("lightning", blade="w", edge="y", tassel="p", curve=-2.8, width=2, tip=1, h=48), 0, 0),
                                       (bird("lightning", "P", "p", beak="y", crest="y"), 1, 2)),
    "tribulation_saber": lambda: shape(P5, (repaint(broadsword_sq("lightning"), {"G": "P", "g": "p", "w": "y"}), 0, 0),
                                       (talisman("lightning"), 0, 2)),
    "phantom_dagger": lambda: shape(S12, (blade("water", blade="c", edge="w", length=8, tassel="p"), 0, 0),
                                    (blade("water", blade="c", edge="w", length=8, tassel="p"), 0, 1)),
    "thousand_phantom_blades": lambda: shape(S31, *[(blade("water", blade="c", edge="w", length=9, tassel=t), i, 0)
                                                    for i, t in enumerate("pbp")]),
    "thousand_cuts_canon": lambda: shape(S13, (book_v("metal", lambda c, m, d, l: (c.line(5, 8, 8, 5, "y"), c.line(5, 5, 8, 8, "y"))), 0, 0),
                                         (book("metal", lambda c, m, d, l: c.line(5, 8, 8, 5, "G")), 0, 2)),
    "mountain_cleaver": lambda: shape(P5, (repaint(broadsword_sq("earth"), {"G": "d", "g": "G"}), 0, 0), (stone("earth"), 0, 2)),
    "frost_iron_halberd": lambda: shape(S31, (shaft_h(), 0, 0),
                                        (repaint(spear_h("water", head="w"), {"u": "G", "U": "d", "t": "g", "Y": "c", "y": "c"}), 1, 0)),
    "jade_ward_blade": lambda: shape(L3, (jian_v("earth", blade="l", edge="w", tassel="y", width=2, tip=4), 0, 0),
                                     (pendant("earth", gem="n"), 1, 1)),
    # Alchemy
    "thunderfire_pill": lambda: shape(S21, (pill("fire"), 0, 0), (pill("lightning", main="o", light="y", glow=True), 1, 0)),
    "nine_heavens_thunder_pill": lambda: shape(L3, (pill_bowl_v("lightning", main="y", light="w"), 0, 0),
                                               (pill("fire", main="R", light="r"), 1, 1)),
    "heaven_fire_cauldron": lambda: shape(S23, (scaled(lambda: furnace("lightning")), 0, 0), (flames_row("fire"), 0, 2)),
    "rebirth_elixir": lambda: shape(S22, (elixir_v("wood"), 0, 0), (repaint(elixir_v("earth"), {"u": "Y"}), 1, 0)),
    "foundation_pill": lambda: shape(S12, (pill("wood", main="n", light="l", glow=True), 0, 0), (pill("wood", main="c", light="w"), 0, 1)),
    "toad_venom_pill": lambda: shape(S21, (toad("water"), 0, 0), (pill("water", main="N", light="n", glow=True), 1, 0)),
    "bone_forging_pill": lambda: shape(S12, (capsule("metal", "w", "g"), 0, 0), (stone("earth"), 0, 1)),
    "golden_body_pill": lambda: shape(S12, (pill("earth", main="Y", light="y", glow=True, size=4.6), 0, 0), (capsule("metal", "g", "G"), 0, 1)),
    "hundred_venom_gu": lambda: shape(L3, (pill("wood", main="P", light="p"), 0, 0),
                                      (repaint(toad("water"), {"n": "p", "N": "P", "l": "m"}), 0, 1),
                                      (repaint(viper("wood"), {"n": "p", "N": "P", "l": "m"}), 1, 1)),
    "jade_viper": lambda: shape(S31, (snake_body("wood"), 0, 0), (snake_body("wood"), 1, 0),
                                (repaint(viper("wood"), {"n": "l", "N": "n", "l": "w"}), 2, 0)),
    "diamond_body_pill": lambda: shape(L3, (elixir_v("earth"), 0, 0), (pill("earth", main="w", light="c", glow=True, size=4.6), 1, 1)),
    "pill_refining_codex": lambda: shape(S13, (book_v("fire", em_herb), 0, 0), (book("earth", em_herb), 0, 2)),
    "vermilion_cinnabar_pill": lambda: shape(S21, (pill("fire", main="R", light="o", glow=True, size=4.6), 0, 0), (pill("fire"), 1, 0)),
    # Mage
    "steam_burst_scroll": lambda: shape(S12, (scroll("water", lambda c, m, d, l: (c.circle(6, 6, 1.5, "g"), c.circle(9, 7, 1.5, "w")), "c"), 0, 0),
                                        (scroll("fire", em_flame), 0, 1)),
    "tempest_scroll": lambda: shape(S13, (scroll_v("lightning", em_spiral, "c"), 0, 0), (scroll("lightning", em_bolt), 0, 2)),
    "starfall_scripture": lambda: shape(S23, (scaled(lambda: book("fire", em_star)), 0, 0), (starfall_row(), 0, 2)),
    "twin_flame_scroll": lambda: shape(S21, (scroll("fire", em_flame), 0, 0), (scroll("fire", em_flame, "y"), 1, 0)),
    "frostfire_scroll": lambda: shape(L3, (scroll_v("fire", em_flame, "c"), 0, 0), (lotus("water"), 1, 1)),
    "sanctum_scroll": lambda: shape(T4, (lotus("wood"), 0, 0), (scroll_v("earth", em_shield, "y"), 1, 0), (scroll("earth", em_shield), 2, 0)),
    "celestial_orrery": lambda: shape(L3, (book_v("metal", em_star), 0, 0), (orb("lightning", glow="y"), 1, 1)),
    "resonance_focus": lambda: shape(S12, (orb("lightning", glow="y"), 0, 0), (scroll("lightning", em_spiral), 0, 1)),
    "steel_crane": lambda: shape(S21, (repaint(crane("lightning"), {"w": "c", "g": "b"}), 0, 0),
                                 (flip(repaint(crane("lightning"), {"w": "c", "g": "b"})), 1, 0)),
    "thunder_crane": lambda: shape(S31, (bird("lightning", "P", "p", beak="y", crest="y"), 0, 0),
                                   (repaint(crane("lightning"), {"w": "y", "g": "p", "G": "P"}), 1, 0),
                                   (flip(bird("lightning", "P", "p", beak="y", crest="y")), 2, 0)),
    "heaven_thunder_bell": lambda: shape(L3, (scroll_v("lightning", em_bolt), 0, 0), (repaint(bell("lightning"), {"Y": "P", "u": "Y"}), 1, 1)),
    "falling_star_scroll": lambda: shape(P5, (scaled(lambda: scroll("fire", em_star, "R")), 0, 0), (orb("metal"), 0, 2)),
    # Formation
    "generals_standard": lambda: shape(S12, (flag("metal", shape="banner", cloth="R", pole="Y",
                                                  emblem=lambda c, m, d, l: (c.rect(5, 4, 9, 8, "y"), c.rect(6, 5, 8, 7, "R"))), 0, 0),
                                       (pole(True, "Y"), 0, 1)),
    "marshals_standard": lambda: shape(S13, (flag("metal", shape="banner", cloth="B", pole="Y", emblem=em_tiger), 0, 0),
                                       (pole(False, "Y"), 0, 1), (pole(True, "Y"), 0, 2)),
    "heavenly_gate_banner": lambda: shape(S23, (scaled(lambda: flag("earth", shape="banner", cloth="Y", pole="Y", emblem=em_star)), 0, 0),
                                          (gate_row(), 0, 2)),
    "gale_banner": lambda: shape(S12, (flag("lightning", shape="swallow", cloth="c", emblem=em_spiral), 0, 0), (pole(True), 0, 1)),
    "beacon_banner": lambda: shape(S12, (flag("fire", shape="banner", cloth="r", emblem=em_flame), 0, 0), (pole(True), 0, 1)),
    "sanctuary_flag": lambda: shape(S12, (flag("wood", cloth="l", emblem=em_shield), 0, 0), (pole(True), 0, 1)),
    "steel_command_flag": lambda: shape(S12, (flag("metal", cloth="g", emblem=em_sword), 0, 0), (pole(True), 0, 1)),
    "storm_banner": lambda: shape(L3, (flag("lightning", shape="swallow", cloth="p", emblem=em_bolt), 0, 0), (pole(True), 0, 1),
                                  (flag("lightning", shape="tri", cloth="c"), 1, 1)),
    "mountain_ward_flag": lambda: shape(L3, (flag("earth", shape="banner", cloth="u", emblem=em_shield), 0, 0), (pole(True), 0, 1),
                                        (repaint(gong("earth"), {"y": "t", "Y": "u"}), 1, 1)),
    "wildfire_beacon": lambda: shape(T4, (flame_cell("fire"), 0, 0), (flag("fire", shape="banner", cloth="o", pole="R", emblem=em_flame), 1, 0),
                                     (pole(True, "R"), 1, 1), (flip(flame_cell("fire")), 2, 0)),
    "bronze_lion": lambda: shape(L3, (repaint(lion_v("metal"), {"y": "o", "Y": "R", "t": "Y"}), 0, 0), (gong("metal"), 1, 1)),
    "guardian_qilin": lambda: shape(L4, (repaint(lion_v("earth"), {"u": "n", "y": "l", "U": "N"}), 0, 0), (plinth("wood", "n"), 0, 2)),
    "lightning_array_core": lambda: shape(S21, (array_disc("lightning"), 0, 0), (flag("lightning", shape="swallow", emblem=em_bolt), 1, 0)),
    "landslide_talisman": lambda: shape(S12, (repaint(talisman("earth"), {"y": "U", "t": "u", "r": "k"}), 0, 0),
                                        (repaint(gong("earth"), {"y": "t", "Y": "u"}), 0, 1)),
    # Neutral
    "greater_healing_pill": lambda: shape(S12, (pill("wood", main="l", light="w", glow=True, size=4.8), 0, 0), (pill("wood"), 0, 1)),
    "black_tortoise_shell": lambda: shape(P5, (repaint(scaled(lambda: shell("metal")), {"n": "d", "l": "G", "N": "k"}), 0, 0),
                                          (gourd("water"), 0, 2)),
    "jade_fortune_charm": lambda: shape(S21, (coin("metal"), 0, 0), (pendant("wood", gem="y"), 1, 0)),
}
ITEMS.update(M32_ITEMS)

# ---------- M48: per-Sect Recipes for the shared Items (GDD 14ac) ----------
# The 16-pixel fallbacks: each pastes the Vessel's drawing beside the shared Item's in the new
# footprint, as M32 did. The game's sheets come from the Lantern drawings in tools/lantern_m48.py.

M48_ITEMS = {
    # Sword
    "mending_needle": lambda: shape(S12, (needle("water"), 0, 0), (pill("wood"), 0, 1)),
    "ironhide_pike": lambda: shape(S31, (pill("earth", main="u", light="t"), 0, 0), (spear_h("metal"), 1, 0)),
    "tidal_glaive": lambda: shape(S31, (gourd("water"), 0, 0), (spear_h("water", head="c"), 1, 0)),
    "shellback_greatsword": lambda: shape(P5, (broadsword_sq("water"), 0, 0), (shell("water"), 0, 2)),
    "coin_sword": lambda: shape(S13, (jian_v("metal", blade="y", edge="w", tassel="R"), 0, 0), (coin("metal"), 0, 2)),
    # Alchemy
    "bellows_furnace": lambda: shape(P5, (scaled(lambda: furnace("fire")), 0, 0), (talisman("lightning"), 0, 2)),
    "jade_marrow_pill": lambda: shape(S12, (pill("earth", main="y", light="w", glow=True), 0, 0), (pendant("earth", gem="n"), 0, 1)),
    "blood_qi_pill": lambda: shape(S12, (pill("wood", main="c", light="w"), 0, 0), (pill("fire", main="R", light="r", glow=True), 0, 1)),
    "copper_skin_pill": lambda: shape(S21, (capsule("metal", "g", "G"), 0, 0), (pill("earth", main="o", light="y"), 1, 0)),
    "spirit_dew_pill": lambda: shape(S12, (pill("water", main="n", light="l", glow=True), 0, 0), (gourd("water"), 0, 1)),
    "tortoise_longevity_elixir": lambda: shape(S22, (elixir_v("earth"), 0, 0), (shell("water"), 1, 0),
                                               (pill("water", main="b", light="c", glow=True), 1, 1)),
    "spirit_herb_chest": lambda: shape(S13, (basket_v("wood"), 0, 0), (coin("metal"), 0, 2)),
    "withering_vine_pill": lambda: shape(L3, (vine_l("wood"), 0, 0), (pill("wood", main="P", light="p", glow=True), 1, 1)),
    "golden_crow_pill": lambda: shape(S21, (pill("fire", main="o", light="y", glow=True), 0, 0), (flip(bird("fire", "R", "r", beak="o", crest="o")), 1, 0)),
    "fox_pearl_pill": lambda: shape(S21, (fox_h("fire"), 0, 0), (pill("fire", main="R", light="w", glow=True, size=3.4), 1, 0)),
    "thunderbird_pellet": lambda: shape(S21, (pill("lightning", size=3.4), 0, 0), (flip(bird("lightning", "P", "p", beak="y", crest="y")), 1, 0)),
    # Mage
    "wind_and_thunder_scroll": lambda: shape(S13, (scroll_v("lightning", em_bolt), 0, 0), (talisman("lightning"), 0, 2)),
    "jade_slip": lambda: shape(S12, (scroll("earth", em_shield, "n"), 0, 0), (pendant("earth", gem="n"), 0, 1)),
    "snow_lotus": lambda: shape(S12, (lotus("water"), 0, 0), (pill("wood"), 0, 1)),
    "iron_skin_sutra": lambda: shape(S12, (scroll("metal", em_shield, "u"), 0, 0), (pill("earth", main="u", light="t"), 0, 1)),
    "frozen_dew_scroll": lambda: shape(S12, (scroll("water", em_snow), 0, 0), (gourd("water"), 0, 1)),
    "luo_shu_shell": lambda: shape(S22, (scroll_v("metal", em_star, "B"), 0, 0), (shell("water"), 1, 0), (orb("metal", glow="y"), 1, 1)),
    "divination_scroll": lambda: shape(S13, (scroll_v("wood", em_leaf), 0, 0), (coin("metal"), 0, 2)),
    "evergreen_sutra": lambda: shape(S13, (scroll("wood", em_cross), 0, 0), (vine("wood"), 0, 1), (flip(vine("wood")), 0, 2)),
    "firebird_scroll": lambda: shape(S21, (scroll("fire", em_flame), 0, 0), (flip(bird("fire", "R", "r", beak="o", crest="o")), 1, 0)),
    "paper_fox": lambda: shape(S21, (repaint(fox_h("fire"), {"o": "w", "R": "g"}), 0, 0)),
    # Formation
    "cutting_wind_pennant": lambda: shape(S12, (flag("lightning", shape="tri", cloth="c"), 0, 0), (talisman("lightning"), 0, 1)),
    "jade_array_disc": lambda: shape(S21, (array_disc("earth"), 0, 0), (pendant("earth", gem="n"), 1, 0)),
    "physicians_flag": lambda: shape(S12, (flag("earth", cloth="t", emblem=em_cross), 0, 0), (pill("wood"), 0, 1)),
    "iron_mane_lion": lambda: shape(L3, (lion_v("metal"), 0, 0), (pill("earth", main="u", light="t"), 1, 1)),
    "flood_banner": lambda: shape(S12, (flag("water", shape="banner", cloth="b", emblem=em_snow), 0, 0), (gourd("water"), 0, 1)),
    "bixi_stone_tortoise": lambda: shape(S22, (repaint(scaled(lambda: shell("earth")), {"n": "u", "l": "t", "N": "U"}), 0, 0)),
    "treasury_flag": lambda: shape(S12, (flag("metal", cloth="y", emblem=lambda c, m, d, l: c.rect(6, 4, 9, 6, "Y")), 0, 0), (coin("metal"), 0, 1)),
    "creeping_vine_banner": lambda: shape(L3, (flag("wood", cloth="l", emblem=em_leaf), 0, 0), (pole(True), 0, 1), (vine("wood"), 1, 1)),
    "ember_crow_banner": lambda: shape(S12, (flag("fire", cloth="o", emblem=em_flame), 0, 0), (bird("fire", "R", "r", beak="o", crest="o"), 0, 1)),
    "fox_fire_banner": lambda: shape(S12, (flag("fire", shape="banner", cloth="r", emblem=em_flame), 0, 0), (fox("fire"), 0, 1)),
    "storm_hawk_banner": lambda: shape(S12, (flag("metal", shape="banner", cloth="y", emblem=em_tiger), 0, 0), (bird("lightning", "P", "p", beak="y", crest="y"), 0, 1)),
}
ITEMS.update(M48_ITEMS)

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

def figure(robe, trim, hair="U", weapon=None, sash=None, pose="idle"):
    """A robed figure. `pose` redraws the arms and weapon for the Cultivators' own
    attack and victory Poses; every other Pose comes from the figure Body Type."""
    c = C()
    c.circle(7.5, 3.5, 2.4, "s"); c.rect(5, 0, 10, 2, hair); c.px(7, 0, hair); c.px(8, -1, hair)
    c.px(6, 3, "k"); c.px(9, 3, "k")
    c.tri([(3, 15), (7.5, 6), (12, 15)], robe); c.rect(5, 6, 10, 10, robe); c.line(7, 6, 8, 11, trim)
    c.rect(5, 10, 10, 10, sash or trim)
    if pose == "attack":      # back arm braced, weapon arm thrust forward
        c.rect(2, 7, 4, 11, robe); c.px(3, 12, "s")
        c.rect(10, 7, 13, 9, robe); c.px(14, 8, "s")
    elif pose == "victory":   # both arms raised
        c.rect(2, 3, 4, 7, robe); c.px(3, 2, "s")
        c.rect(11, 3, 13, 7, robe); c.px(12, 2, "s")
    else:
        c.rect(2, 7, 4, 11, robe); c.rect(11, 7, 13, 11, robe)
        c.px(3, 12, "s"); c.px(12, 12, "s")
    if weapon: weapon(c, pose)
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

def w_sword(c, pose="idle"):
    if pose == "attack":
        c.line(15, 6, 15, 10, "Y"); c.line(15, 8, 15, 8, "g")
        c.line(14, 9, 15, 13, "g"); c.px(15, 14, "w"); c.px(15, 4, "w"); c.px(14, 3, "w")   # slash arc
    elif pose == "victory":
        c.line(12, 1, 12, -6, "g"); c.line(11, 1, 13, 1, "Y"); c.px(13, 0, "w")
    else:
        c.line(13, 13, 15, 4, "g")

def w_staff(c, pose="idle"):
    if pose == "attack":
        c.line(10, 11, 15, 6, "u"); c.px(15, 5, "c"); c.px(14, 4, "w"); c.px(15, 3, "c")
    elif pose == "victory":
        c.line(13, 8, 13, 0, "u"); c.px(13, 0, "c"); c.px(14, 0, "w"); c.px(11, 0, "c")
    else:
        c.line(13, 15, 14, 3, "u"); c.px(14, 2, "c")

def w_gourd(c, pose="idle"):
    if pose == "attack":
        c.circle(14.5, 9, 1.4, "t"); c.px(15, 6, "l"); c.px(14, 5, "l"); c.px(15, 4, "n")
    elif pose == "victory":
        c.circle(12.5, 0.5, 1.5, "t"); c.px(10, 0, "l"); c.px(15, 1, "l")
    else:
        c.circle(13.5, 12, 1.5, "t")

def w_flag(c, pose="idle"):
    if pose == "attack":
        c.line(10, 14, 15, 4, "u"); c.rect(14, 1, 15, 3, "r"); c.px(13, 1, "r")
    elif pose == "victory":
        c.line(13, 10, 13, 0, "u"); c.rect(14, 0, 15, 3, "r")
    else:
        c.line(13, 15, 13, 2, "u"); c.rect(14, 2, 15, 5, "r")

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

def w_spear(c, pose="idle"): c.line(13, 15, 13, 1, "u"); c.tri([(12, 2), (13, -1), (14, 2)], "G")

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
    # M22: the second Region of each slot (GDD 14p).
    "qing_she": lambda: serpent("l", "n"),
    "bi_fang": lambda: bird("fire", "R", "r", beak="y", crest="o"),
    "xue_seng": lambda: figure("c", "w", hair="w", weapon=w_staff, sash="b"),
    "boss_bamboo_elder": lambda: figure("N", "l", hair="w", weapon=w_staff, sash="n"),
    "boss_molten_tortoise": lambda: quad("R", "U", eye="y", back="o"),
    "boss_bronze_colossus": lambda: golem("o", "R", "y"),
}

CULTIVATORS = {
    "cultivator_sword": lambda: figure("b", "w", weapon=w_sword),
    "cultivator_alchemy": lambda: figure("o", "y", weapon=w_gourd, sash="R"),
    "cultivator_mage": lambda: figure("p", "y", hair="d", weapon=w_staff),
    "cultivator_formation": lambda: figure("t", "R", weapon=w_flag, sash="u"),
}

# ---------- Shared effect sprites (docs/SPRITES.md section 3) ----------

def flame(c, cx, base, h, outer="r", mid="o", core="y"):
    c.tri([(cx - 3, base), (cx, base - h), (cx + 3, base)], outer)
    c.tri([(cx - 2, base), (cx, base - h + 3), (cx + 2, base)], mid)
    c.tri([(cx - 1, base), (cx, base - h + 6), (cx + 1, base)], core)

def status_burn():
    """Drawn over a burning character: small flames licking up from its feet."""
    c = C()
    flame(c, 3, 15, 7); flame(c, 12, 15, 8); flame(c, 8, 15, 5)
    c.px(5, 6, "o"); c.px(11, 4, "y")
    return c

def badge_burn():
    c = C(); flame(c, 7.5, 14, 13); c.circle(7.5, 11, 2.2, "y")
    return c.outline()

def badge_shield():
    c = C()
    c.rect(3, 2, 12, 9, "b"); c.tri([(3, 9), (7.5, 15), (12, 9)], "b")
    c.rect(5, 4, 10, 9, "c"); c.tri([(5, 9), (7.5, 13), (10, 9)], "c"); c.px(5, 4, "w"); c.px(6, 4, "w")
    return c.outline()

def badge_armor():
    c = C()
    c.rect(3, 4, 12, 13, "G"); c.rect(5, 2, 10, 4, "g"); c.rect(4, 5, 11, 12, "g")
    c.line(4, 8, 11, 8, "G"); c.line(7, 5, 7, 12, "G"); c.px(5, 6, "w")
    return c.outline()

def fx_damage():
    c = C()
    c.line(2, 13, 13, 2, "w", 2); c.line(4, 13, 14, 3, "g"); c.px(14, 1, "w"); c.px(1, 14, "g")
    return c

def fx_damage_all():
    c = C()
    for off in (-4, 0, 4):
        c.line(2 + off, 13, 13 + off, 2, "w"); c.line(3 + off, 13, 14 + off, 2, "g")
    return c

def fx_burn():
    c = C(); flame(c, 7.5, 15, 14); flame(c, 3, 15, 6); flame(c, 12, 15, 7)
    return c

def fx_heal():
    c = C()
    c.rect(6, 2, 9, 13, "l"); c.rect(2, 6, 13, 9, "l"); c.rect(7, 3, 8, 12, "w"); c.rect(3, 7, 12, 8, "w")
    for x, y in ((1, 1), (14, 2), (13, 13), (2, 14)):
        c.px(x, y, "l")
    return c

def fx_shield():
    c = C()
    for i, (x, y) in enumerate([(7, 0), (12, 2), (15, 7), (12, 12), (7, 15), (2, 12), (0, 7), (2, 2)]):
        nx, ny = [(7, 0), (12, 2), (15, 7), (12, 12), (7, 15), (2, 12), (0, 7), (2, 2)][(i + 1) % 8]
        c.line(x, y, nx, ny, "c"); c.line(x + (1 if x < 7 else -1 if x > 7 else 0), y + (1 if y < 7 else -1 if y > 7 else 0),
                                           nx + (1 if nx < 7 else -1 if nx > 7 else 0), ny + (1 if ny < 7 else -1 if ny > 7 else 0), "b")
    c.px(5, 4, "w"); c.px(4, 5, "w")
    return c

def fx_trigger():
    c = C()
    c.line(9, 0, 5, 7, "y", 2); c.line(5, 7, 10, 8, "y", 2); c.line(10, 8, 6, 15, "y", 2)
    c.line(10, 0, 6, 7, "w"); c.px(1, 4, "y"); c.px(14, 10, "y"); c.px(2, 12, "w"); c.px(13, 3, "w")
    return c

def bubbles(c, color, light):
    for x, y, r in ((4, 12, 2.2), (10, 13, 1.8), (7, 7, 1.6), (12, 6, 1.2), (3, 4, 1.0)):
        c.circle(x, y, r, color); c.px(int(x - r / 2), int(y - r / 2), light)

def status_poison():
    """Green bubbles rising off a poisoned character."""
    c = C(); bubbles(c, "n", "l")
    return c

def badge_poison():
    c = C()
    c.tri([(7.5, 1), (3, 9), (12, 9)], "n"); c.circle(7.5, 10, 4.5, "n"); c.circle(7.5, 10, 3, "l")
    c.px(6, 9, "w"); c.rect(6, 11, 9, 12, "N")
    return c.outline()

def fx_poison():
    c = C(); bubbles(c, "l", "w"); c.circle(8, 10, 2.5, "n")
    return c

def star(c, x, y, color):
    c.px(x, y, color); c.px(x - 1, y, color); c.px(x + 1, y, color); c.px(x, y - 1, color); c.px(x, y + 1, color)

def status_stun():
    """Stars circling a stunned character's head."""
    c = C()
    for x, y in ((3, 3), (8, 1), (13, 3)):
        star(c, x, y, "y")
    c.px(5, 2, "w"); c.px(11, 2, "w")
    return c

def badge_stun():
    c = C()
    c.circle(7.5, 8, 6, "y"); c.circle(7.5, 8, 4.5, "Y")
    star(c, 7, 8, "w"); star(c, 4, 5, "y"); star(c, 11, 11, "y")
    return c.outline()

def fx_stun():
    c = C()
    for x, y in ((3, 4), (12, 3), (7, 8), (2, 12), (13, 12)):
        star(c, x, y, "y")
    c.px(7, 8, "w")
    return c

def snowflake(c, cx, cy, r, color):
    c.line(cx - r, cy, cx + r, cy, color); c.line(cx, cy - r, cx, cy + r, color)
    c.line(cx - r + 1, cy - r + 1, cx + r - 1, cy + r - 1, color); c.line(cx - r + 1, cy + r - 1, cx + r - 1, cy - r + 1, color)

def status_chill():
    """Frost creeping up a chilled character."""
    c = C()
    c.rect(1, 13, 14, 15, "c"); c.tri([(2, 13), (4, 8), (6, 13)], "c"); c.tri([(9, 13), (11, 9), (13, 13)], "c")
    c.px(4, 10, "w"); c.px(11, 11, "w"); snowflake(c, 8, 4, 2, "w")
    return c

def badge_chill():
    c = C(); c.circle(7.5, 7.5, 6, "b"); snowflake(c, 7, 7, 4, "w"); c.px(7, 7, "c")
    return c.outline()

def fx_chill():
    c = C(); snowflake(c, 7, 7, 6, "c"); snowflake(c, 7, 7, 3, "w"); snowflake(c, 13, 13, 1, "c")
    return c

def status_weaken():
    """A heavy purple haze pressing down on a weakened character."""
    c = C()
    for x in (3, 8, 13):
        c.line(x, 1, x, 6, "p"); c.tri([(x - 2, 6), (x, 9), (x + 2, 6)], "p")
    c.px(8, 2, "P")
    return c

def badge_weaken():
    c = C()
    c.rect(3, 2, 12, 13, "P"); c.rect(6, 3, 9, 8, "p"); c.tri([(3, 8), (7.5, 13), (12, 8)], "p")
    c.px(7, 4, "w")
    return c.outline()

def fx_weaken():
    c = C()
    for x in (4, 11):
        c.line(x, 1, x, 9, "p", 2); c.tri([(x - 3, 9), (x, 14), (x + 3, 9)], "p")
    c.line(7, 4, 8, 10, "P")
    return c

def ui_seal():
    """A paper talisman seal, drawn on a Sealed shop offer (GDD 14j)."""
    c = C()
    c.rect(4, 1, 11, 14, "t"); c.rect(5, 2, 10, 13, "w")
    c.rect(4, 6, 11, 9, "r"); c.rect(5, 7, 10, 8, "R")
    c.line(7, 3, 8, 3, "r"); c.line(6, 4, 9, 4, "r"); c.px(7, 5, "r"); c.px(8, 5, "r")
    c.line(7, 10, 7, 12, "r"); c.line(8, 10, 8, 12, "r"); c.line(6, 11, 9, 11, "r")
    return c.outline()

EFFECTS = {
    "ui_seal": ui_seal,
    "status_burn": status_burn,
    "badge_burn": badge_burn, "badge_shield": badge_shield, "badge_armor": badge_armor,
    "fx_damage": fx_damage, "fx_damage_all": fx_damage_all, "fx_burn": fx_burn,
    "fx_heal": fx_heal, "fx_shield": fx_shield, "fx_trigger": fx_trigger,
    "status_poison": status_poison, "badge_poison": badge_poison, "fx_poison": fx_poison,
    "status_stun": status_stun, "badge_stun": badge_stun, "fx_stun": fx_stun,
    "status_chill": status_chill, "badge_chill": badge_chill, "fx_chill": fx_chill,
    "status_weaken": status_weaken, "badge_weaken": badge_weaken, "fx_weaken": fx_weaken,
}


# ---------- Body Types and Poses (docs/SPRITES.md section 1) ----------
# Every character is drawn once, idle. Its other Poses come from transforms shared by its
# Body Type. OVERRIDES replace single Poses with their own drawing.

BODY_TYPES = {
    "figure": ["cultivator_sword", "cultivator_alchemy", "cultivator_mage", "cultivator_formation",
               "outer_disciple", "inner_disciple", "core_disciple", "demonic_cultivator",
               "terracotta_soldier", "jiangshi", "xue_seng", "boss_bamboo_elder"],
    "beast": ["wild_boar", "fang_wolf", "nian", "fox_spirit", "kui", "taotie", "bi_fang", "boss_molten_tortoise"],
    "brute": ["iron_back_ape", "stone_golem", "bronze_sentinel", "boss_bronze_colossus"],
    "demon": ["lesser_imp", "blood_demon", "yaksha", "rakshasa"],
    "spirit": ["spirit_wisp", "weeping_ghost", "hungry_ghost", "shui_gui"],
    "cloud": ["boss_tribulation", "boss_endless_tribulation"],
    "serpent": ["boss_jade_serpent", "boss_endless_serpent", "qing_she"],
    "mirror": ["boss_mirror_sovereign", "boss_endless_mirror"],
}
BODY_OF = {cid: body for body, ids in BODY_TYPES.items() for cid in ids}

CULTIVATOR_POSES = ["idle_shop", "idle", "attack", "cast", "hit", "afflicted", "slain", "victory"]
ENEMY_POSES = ["idle", "attack", "cast", "hit", "afflicted", "slain", "victory"]

LIGHTER = {"R": "r", "r": "m", "o": "y", "Y": "y", "y": "w", "U": "u", "u": "t", "t": "w", "B": "b", "b": "c",
           "c": "w", "N": "n", "n": "l", "l": "w", "P": "p", "p": "m", "G": "g", "g": "w", "d": "G", "s": "w", "m": "w"}
DARKER = {"r": "R", "m": "r", "o": "r", "y": "Y", "Y": "U", "t": "u", "u": "U", "w": "g", "g": "G", "G": "d", "c": "b",
          "b": "B", "l": "n", "n": "N", "p": "P", "s": "t"}


def _lum(ch):
    h = PALETTE[ch]
    return 0.3 * int(h[0:2], 16) + 0.59 * int(h[2:4], 16) + 0.11 * int(h[4:6], 16)


def grid(canvas):
    return [row[:] for row in canvas.g]


def blank():
    return [["."] * N for _ in range(N)]


def recolor(g, table):
    return [[table.get(ch, ch) for ch in row] for row in g]


def grey(g):
    out = blank()
    for y, row in enumerate(g):
        for x, ch in enumerate(row):
            if ch in ".k":
                out[y][x] = ch
            else:
                l = _lum(ch)
                out[y][x] = "d" if l < 90 else "G" if l < 170 else "g"
    return out


def shift(g, dx, dy):
    out = blank()
    for y, row in enumerate(g):
        for x, ch in enumerate(row):
            if ch != "." and 0 <= x + dx < N and 0 <= y + dy < N:
                out[y + dy][x + dx] = ch
    return out


def shear(g, rows, dx):
    """Shifts rows above `rows` sideways by dx: a lean."""
    out = [r[:] for r in g]
    for y in range(rows):
        out[y] = ["."] * N
        for x, ch in enumerate(g[y]):
            if ch != "." and 0 <= x + dx < N:
                out[y][x + dx] = ch
    return out


def slump(g, rows=8):
    """Drops the top part one pixel: a sag."""
    out = [r[:] for r in g]
    out[0] = ["."] * N
    for y in range(1, rows + 1):
        out[y] = g[y - 1][:]
    return out


def rot90(g):
    return [[g[N - 1 - x][y] for x in range(N)] for y in range(N)]


def flipv(g):
    return [r[:] for r in reversed(g)]


def ground(g):
    """Moves the drawing down so it rests on the bottom row."""
    rows = [y for y, r in enumerate(g) if any(ch != "." for ch in r)]
    return shift(g, 0, N - 1 - max(rows)) if rows else g


def dither(g, keep):
    """Drops pixels in a fixed checker pattern, keeping about `keep` of them: fading."""
    out = blank()
    for y, row in enumerate(g):
        for x, ch in enumerate(row):
            if ch != "." and ((x * 7 + y * 13) % 10) < keep * 10:
                out[y][x] = ch
    return out


def sparkle(g, color="y"):
    out = [r[:] for r in g]
    for x, y in ((1, 1), (14, 1), (0, 6), (15, 5), (2, 3)):
        if out[y][x] == ".":
            out[y][x] = color
    return out


def crack(g):
    out = [r[:] for r in g]
    for x, y in ((5, 2), (6, 3), (6, 4), (7, 5), (8, 6), (8, 7), (9, 8), (8, 9), (9, 10)):
        if out[y][x] != ".":
            out[y][x] = "w" if (x + y) % 2 else "k"
    return out


def bolt(g):
    out = [r[:] for r in g]
    for x, y in ((11, 10), (12, 11), (11, 12), (12, 13), (13, 14), (12, 15)):
        out[y][x] = "y"
    return out


def pose_set(body, idle):
    """The shared transforms of one Body Type. Characters face right, so forward is +x."""
    hit = recolor(shift(idle, -1, 0), LIGHTER)
    afflicted = recolor(slump(idle), DARKER)
    victory = sparkle(shift(idle, 0, -1))
    slain = grey(ground(rot90(idle)))
    if body == "figure":
        attack = shift(shear(idle, 9, 1), 1, 0)
    elif body == "beast":
        attack = shift(slump(idle, 7), 2, 0)
        slain = grey(ground(flipv(idle)))
    elif body == "brute":
        attack = shear(idle, 8, 2)
    elif body == "demon":
        attack = shift(shear(idle, 10, 1), 1, 0)
        victory = sparkle(shift(idle, 0, -1), "r")
    elif body == "spirit":
        attack = shift(idle, 2, 0)
        hit = dither(hit, 0.75)
        afflicted = recolor(shift(idle, 0, 2), DARKER)
        slain = grey(dither(idle, 0.35))
        victory = sparkle(shift(idle, 0, -2), "c")
    elif body == "cloud":
        attack = bolt(idle)
        afflicted = recolor(shift(idle, 0, 1), DARKER)
        slain = grey(dither(idle, 0.5))
    elif body == "serpent":
        attack = shear(idle, 8, 2)
    elif body == "mirror":
        attack = sparkle(recolor(idle, LIGHTER), "w")
        hit = crack(recolor(idle, LIGHTER))
        slain = grey(dither(crack(idle), 0.6))
    else:
        raise ValueError(f"Unknown Body Type {body}")
    return {"idle": idle, "attack": attack, "hit": hit, "afflicted": afflicted, "slain": slain, "victory": victory}


def jiangshi_attack():
    """Jiangshi hops at its target instead of leaning."""
    g = shift(grid(jiangshi()), 1, -3)
    for x in (6, 7, 8, 9):
        g[15][x] = "G"
    return g


OVERRIDES = {
    "jiangshi": {"attack": jiangshi_attack},
}
for _cid, _args in {
    "cultivator_sword": dict(robe="b", trim="w", weapon=w_sword),
    "cultivator_alchemy": dict(robe="o", trim="y", weapon=w_gourd, sash="R"),
    "cultivator_mage": dict(robe="p", trim="y", hair="d", weapon=w_staff),
    "cultivator_formation": dict(robe="t", trim="R", weapon=w_flag, sash="u"),
}.items():
    OVERRIDES[_cid] = {pose: (lambda a=_args, p=pose: grid(figure(pose=p, **a))) for pose in ("attack", "victory")}


def character_poses(cid, make, cultivator):
    idle = grid(make())
    poses = pose_set(BODY_OF[cid], idle)
    for pose, draw in OVERRIDES.get(cid, {}).items():
        poses[pose] = draw()
    if cultivator:
        poses["idle_shop"] = idle
    order = CULTIVATOR_POSES if cultivator else ENEMY_POSES
    return {pose: [["".join(r) for r in poses[pose]]] for pose in order if pose in poses}


# ---------- App icon ----------
ICON_N, ICON_PX = 32, 1024
ICON_PATH = "App/Assets.xcassets/AppIcon.appiconset/icon-1024.png"

def app_icon():
    """A spirit pouch with a jian (handle up) and a staff (crystal up) sticking out of it and
    Spirit Stones spilling from its mouth, fully opaque (SPRITES.md 4, GDD 14k)."""
    c = C(ICON_N)

    def stone_at(x, y, big=False):
        # A Spirit Stone: a small green diamond with a white glint.
        if big:
            c.rect(x - 1, y - 1, x + 1, y + 1, "l"); c.px(x, y - 2, "l"); c.px(x, y + 2, "n")
            c.px(x - 2, y, "l"); c.px(x + 2, y, "n"); c.px(x + 1, y + 1, "n"); c.px(x - 1, y - 1, "w")
        else:
            c.px(x, y - 1, "l"); c.px(x - 1, y, "l"); c.px(x, y, "l"); c.px(x + 1, y, "n"); c.px(x, y + 1, "n")
            c.px(x, y - 1, "w")

    # Staff, leaning right, crystal up.
    c.line(17, 15, 24, 5, "u"); c.line(18, 15, 25, 5, "U"); c.line(16, 15, 23, 5, "t")
    c.line(22, 6, 26, 6, "y")                            # gold band under the crystal
    c.rect(24, 2, 26, 4, "p"); c.px(25, 1, "c"); c.px(23, 3, "p"); c.px(27, 3, "P")
    c.px(24, 2, "w"); c.px(26, 4, "P"); c.px(25, 5, "P")
    # Jian, leaning left, handle up.
    c.line(12, 15, 9, 10, "g"); c.line(13, 15, 10, 10, "w"); c.line(11, 15, 8, 10, "G")
    c.line(6, 11, 11, 8, "y"); c.line(6, 10, 11, 7, "Y")  # guard
    c.line(8, 8, 5, 3, "U"); c.line(9, 8, 6, 3, "u"); c.px(7, 6, "t")  # wrapped grip
    c.rect(4, 1, 6, 2, "y"); c.px(4, 1, "Y")             # pommel
    c.line(4, 3, 2, 6, "r"); c.px(2, 7, "R")             # tassel
    # The pouch.
    c.ellipse(14, 24, 8.5, 7, "u")
    c.ellipse(17, 25, 5.5, 5.5, "U"); c.ellipse(13.5, 23.5, 6.5, 5.5, "u")
    c.ellipse(9, 22, 1.6, 2.6, "t")                      # highlight
    c.rect(10, 14, 18, 17, "u"); c.rect(9, 13, 19, 13, "t"); c.rect(17, 14, 18, 17, "U")  # neck and lip
    c.rect(10, 17, 18, 17, "r"); c.px(14, 18, "R"); c.px(13, 19, "r"); c.px(15, 19, "r")  # drawstring
    c.rect(12, 24, 16, 27, "Y"); c.rect(13, 25, 15, 26, "y")                              # gold clasp
    # Spirit Stones tumbling out of the mouth and piling up on the right.
    stone_at(21, 11); stone_at(25, 15)
    stone_at(27, 20, big=True)
    stone_at(24, 28, big=True); stone_at(28, 26, big=True)
    stone_at(20, 30); stone_at(7, 30)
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


SHEET_VERSION = 2


def write_sheet(repo, sprites, characters):
    def rows_json(rows, indent):
        pad = " " * indent
        return "[\n" + ",\n".join(pad + "  " + json.dumps(r) for r in rows) + "\n" + pad + "]"

    out = ["{", f'  "version": {SHEET_VERSION},', f'  "size": {N},', '  "palette": ' + json.dumps(PALETTE) + ","]
    out.append('  "sprites": {')
    keys = list(sprites)
    for i, key in enumerate(keys):
        out.append(f'    "{key}": ' + rows_json(sprites[key], 4) + ("," if i < len(keys) - 1 else ""))
    out.append("  },")
    out.append('  "characters": {')
    cids = list(characters)
    for i, cid in enumerate(cids):
        out.append(f'    "{cid}": {{')
        pose_names = list(characters[cid])
        for j, pose in enumerate(pose_names):
            frames = ",\n".join("        " + rows_json(f, 8) for f in characters[cid][pose])
            out.append(f'      "{pose}": [\n{frames}\n      ]' + ("," if j < len(pose_names) - 1 else ""))
        out.append("    }" + ("," if i < len(cids) - 1 else ""))
    out.append("  }")
    out.append("}")
    with open(f"{repo}/Content/sprites.json", "w") as f:
        f.write("\n".join(out) + "\n")


def write_status(repo, sprites, characters):
    """docs/sprite-status.md: which Poses each character has, and how they were made."""
    lines = ["# Sprite status", "",
             "Generated by `tools/make_sprites.py`; do not edit by hand. See [SPRITES.md](SPRITES.md) for the rules.", "",
             "Legend: **drawn** = its own drawing (idle or an override), **body** = from its Body Type's transforms, "
             "**fallback** = optional Pose not drawn, the app uses the fallback, **missing** = required and absent.", "",
             "## Characters", "",
             "| Character | Body Type | " + " | ".join(CULTIVATOR_POSES) + " |",
             "|---|---|" + "---|" * len(CULTIVATOR_POSES)]
    for cid, poses in characters.items():
        cultivator = cid.startswith("cultivator_")
        cells = []
        for pose in CULTIVATOR_POSES:
            if pose == "idle_shop" and not cultivator:
                cells.append("not used")
            elif pose in poses:
                own = pose in ("idle", "idle_shop") or pose in OVERRIDES.get(cid, {})
                cells.append("drawn" if own else "body")
            elif pose == "cast":
                cells.append("fallback")
            else:
                cells.append("**missing**")
        lines.append(f"| `{cid}` | {BODY_OF[cid]} | " + " | ".join(cells) + " |")
    lines += ["", "## Effect sprites", "", ", ".join(f"`{key}`" for key in EFFECTS)]
    sizes = {}
    for key, rows in sprites.items():
        if key in EFFECTS:
            continue
        sizes.setdefault(f"{len(rows[0])}x{len(rows)}", []).append(key)
    lines += ["", "## Items", "", "| Size | Count |", "|---|---|"]
    for size, keys in sorted(sizes.items()):
        lines.append(f"| {size} | {len(keys)} |")
    with open(f"{repo}/docs/sprite-status.md", "w") as f:
        f.write("\n".join(lines) + "\n")


def write_preview(preview, sprites, characters):
    from PIL import Image, ImageDraw
    scale, cols = 4, 12
    cell = 2 * N * scale + 8
    tiles = list(sprites.values())
    for cid, poses in characters.items():
        tiles += [frames[0] for frames in poses.values()]
    img = Image.new("RGB", (cols * cell, ((len(tiles) + cols - 1) // cols) * cell), "#2a2438")
    draw = ImageDraw.Draw(img)
    for i, rows in enumerate(tiles):
        ox, oy = (i % cols) * cell + 4, (i // cols) * cell + 4
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch != ".":
                    draw.rectangle([ox + x * scale, oy + y * scale, ox + x * scale + scale - 1, oy + y * scale + scale - 1], fill="#" + PALETTE[ch])
    img.save(preview)


def main(repo, preview):
    sprites = {key: make().rows() for key, make in ITEMS.items()}
    sprites.update({key: make().rows() for key, make in EFFECTS.items()})
    characters = {}
    for table, cultivator in ((ENEMIES, False), (CULTIVATORS, True)):
        for cid, make in table.items():
            characters[cid] = character_poses(cid, make, cultivator)
    missing = [cid for cid in characters if cid not in BODY_OF]
    if missing:
        raise SystemExit(f"No Body Type for {missing}")
    write_sheet(repo, sprites, characters)
    write_status(repo, sprites, characters)
    write_preview(preview, sprites, characters)
    write_icon(repo)
    print(len(ITEMS), "Item sprites,", len(EFFECTS), "effect sprites,", len(characters), "characters and the app icon")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
