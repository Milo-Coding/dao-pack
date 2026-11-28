#!/usr/bin/env python3
"""Characters drawn natively at their sheet size, not upscaled from 16 pixels (GDD 14s, M27b).

tools/make_sheets.py uses a drawing from here in place of the upscaled one when a character is
in NATIVE. Each drawing works on a palette-symbol grid the size of a whole sheet frame (80x80 for
a 64x64 character: the 1/8 margin is free room for a blade or a hop), using the shared palette
from Content/sprites.json, then gets a 2-pixel outline and the same shading pass as every sheet.

Preview one character's sheet:  python3 tools/native_art.py cultivator_sword out.png
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_sheets as ms  # noqa: E402

FRAME = 80
PAD = 8  # art origin inside the frame


class Canvas:
    """A grid of palette symbols drawn with PIL shapes (no anti-aliasing)."""

    def __init__(self, size=FRAME):
        self.symbols = ["."] + list("kwgGdrRoyYbBclnNpPtuUsm")
        self.img = Image.new("L", (size, size), 0)
        self.draw = ImageDraw.Draw(self.img)

    def ix(self, ch):
        return self.symbols.index(ch)

    @staticmethod
    def at(pts):
        return [(x + PAD, y + PAD) for x, y in pts]

    def poly(self, pts, ch):
        self.draw.polygon(self.at(pts), fill=self.ix(ch))

    def rect(self, x0, y0, x1, y1, ch):
        self.draw.rectangle((x0 + PAD, y0 + PAD, x1 + PAD, y1 + PAD), fill=self.ix(ch))

    def ellipse(self, x0, y0, x1, y1, ch):
        self.draw.ellipse((x0 + PAD, y0 + PAD, x1 + PAD, y1 + PAD), fill=self.ix(ch))

    def chord(self, x0, y0, x1, y1, a0, a1, ch):
        self.draw.chord((x0 + PAD, y0 + PAD, x1 + PAD, y1 + PAD), a0, a1, fill=self.ix(ch))

    def line(self, p0, p1, width, ch, caps=True):
        self.draw.line(self.at([p0, p1]), fill=self.ix(ch), width=width)
        if caps and width > 2:
            r = (width - 1) / 2
            for x, y in (p0, p1):
                self.draw.ellipse((x + PAD - r, y + PAD - r, x + PAD + r, y + PAD + r), fill=self.ix(ch))

    def outlined_line(self, p0, p1, width, ch):
        """A limb or blade with its own outline, so it reads over the body."""
        self.line(p0, p1, width + 2, "k")
        self.line(p0, p1, width, ch)

    def outlined_rect(self, x0, y0, x1, y1, ch):
        self.rect(x0 - 1, y0 - 1, x1 + 1, y1 + 1, "k")
        self.rect(x0, y0, x1, y1, ch)

    def arc(self, box, a0, a1, width, ch):
        x0, y0, x1, y1 = box
        self.draw.arc((x0 + PAD, y0 + PAD, x1 + PAD, y1 + PAD), a0, a1, fill=self.ix(ch), width=width)

    def grid(self):
        px = self.img.load()
        n = self.img.size[0]
        return [[self.symbols[px[x, y]] for x in range(n)] for y in range(n)]


def outline(grid, thickness=2):
    """Grow a dark outline around the drawing, into clear pixels only."""
    for _ in range(thickness):
        h, w = len(grid), len(grid[0])
        out = [row[:] for row in grid]
        for y in range(h):
            for x in range(w):
                if grid[y][x] != ".":
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    if ms.at(grid, x + dx, y + dy) not in (".",):
                        out[y][x] = "k"
                        break
        grid = out
    return grid


def finish(canvas, palette):
    return ms.to_image(ms.shade(outline(canvas.grid())), palette)


# MARK: Sword Cultivator

SHOULDER_BACK = (23, 31)
SHOULDER_FRONT = (39, 31)


def direction(angle):
    """0 degrees points up, 90 forward (right), 180 down."""
    a = math.radians(angle)
    return math.sin(a), -math.cos(a)


def blade(c, hand, angle, length=24):
    """A straight double-edged blade and its guard, held at `hand`."""
    dx, dy = direction(angle)
    hx, hy = hand
    p = lambda d: (hx + dx * d, hy + dy * d)
    c.outlined_line(p(-7), p(1), 3, "U")
    base, tip = p(5), p(length)
    c.outlined_line(base, p(length - 4), 4, "g")
    nx, ny = -dy, dx
    t0, t1 = p(length - 5), p(length + 1)
    c.poly([(t0[0] + nx * 3, t0[1] + ny * 3), (t0[0] - nx * 3, t0[1] - ny * 3), (t1[0], t1[1])], "k")
    c.poly([(t0[0] + nx * 2, t0[1] + ny * 2), (t0[0] - nx * 2, t0[1] - ny * 2), (tip[0], tip[1])], "g")
    c.line(base, p(length - 3), 1, "w", caps=False)
    g = p(4)
    c.outlined_line((g[0] + nx * 4, g[1] + ny * 4), (g[0] - nx * 4, g[1] - ny * 4), 2, "Y")


def pommel_and_tassel(c, hand, angle):
    """The gold pommel past the hand and a red tassel that always hangs down from it."""
    dx, dy = direction(angle)
    px, py = round(hand[0] - dx * 6), round(hand[1] - dy * 6)
    c.ellipse(px - 2, py - 2, px + 2, py + 2, "k")
    c.ellipse(px - 1, py - 1, px + 1, py + 1, "Y")
    sway = -1 if dx > 0.3 else 0
    # Cord, a small knot, then a fringe that narrows to a point.
    kx, ky = px + sway, py + 4
    c.line((px, py + 2), (kx, ky), 1, "R", caps=False)
    c.poly([(kx - 2, ky - 1), (kx + 2, ky - 1), (kx + 2, ky + 6), (kx, ky + 9), (kx - 2, ky + 6)], "k")
    c.poly([(kx - 1, ky), (kx + 1, ky), (kx + 1, ky + 6), (kx, ky + 7), (kx - 1, ky + 6)], "r")
    c.rect(kx - 1, ky, kx + 1, ky, "R")


def fist(c, hand):
    """A closed hand, the thumb folded over the fingers."""
    hx, hy = hand
    c.rect(hx - 4, hy - 1, hx + 3, hy + 5, "k")
    c.rect(hx - 3, hy, hx + 2, hy + 4, "s")
    c.rect(hx - 3, hy + 2, hx + 1, hy + 2, "t")
    c.rect(hx + 2, hy + 4, hx + 2, hy + 4, "t")


def scabbard(c, hand, angle=200):
    """The back hand holds the scabbard at the hip; it hangs back and down from the hand."""
    dx, dy = direction(angle)
    hx, hy = hand[0], hand[1] + 2
    p = lambda d: (hx + dx * d, hy + dy * d)
    c.outlined_line(p(-3), p(21), 4, "U")
    c.line(p(-3), p(-1), 4, "Y", caps=False)
    c.line(p(18), p(21), 4, "Y", caps=False)
    c.line(p(1), p(17), 1, "u", caps=False)


def arm(c, shoulder, hand, width=7, sleeve="b"):
    """A sleeve from the shoulder to the hand."""
    c.outlined_line(shoulder, hand, width, sleeve)


def body(c, eyes="open"):
    # Boots.
    c.rect(18, 59, 26, 63, "d")
    c.rect(34, 59, 42, 63, "d")
    # Robe: blue, darker at the back, white trim at the hem.
    c.poly([(19, 28), (41, 28), (47, 60), (13, 60)], "b")
    c.poly([(19, 28), (25, 28), (21, 60), (13, 60)], "B")
    c.poly([(14, 56), (46, 56), (47, 60), (13, 60)], "w")
    # Crossed collar and its line down the chest.
    c.poly([(25, 28), (35, 28), (30, 36)], "w")
    c.poly([(27, 28), (33, 28), (30, 33)], "s")
    c.line((30, 35), (36, 42), 2, "w", caps=False)
    # Sash with a knot at the front.
    c.rect(16, 41, 44, 45, "w")
    c.rect(16, 45, 44, 45, "g")
    c.rect(37, 40, 41, 47, "w")
    c.line((38, 47), (36, 53), 2, "g", caps=False)
    c.line((40, 47), (42, 53), 2, "g", caps=False)
    head(c, eyes)


def head(c, eyes):
    c.rect(27, 23, 33, 28, "s")
    c.ellipse(19, 5, 41, 27, "s")
    # Hair: a dark brown cap, bangs and side locks.
    c.chord(18, 1, 42, 27, 180, 360, "U")
    c.poly([(19, 13), (41, 13), (41, 16), (37, 14), (34, 17), (30, 14), (26, 17), (22, 14), (19, 17)], "U")
    c.rect(18, 10, 21, 23, "U")
    c.rect(39, 10, 42, 19, "U")
    c.line((24, 5), (33, 4), 2, "u", caps=False)
    # Face, turned a little toward the enemy.
    if eyes == "open":
        c.rect(26, 17, 27, 20, "k")
        c.rect(35, 17, 36, 20, "k")
        c.rect(26, 17, 26, 17, "w")
        c.rect(35, 17, 35, 17, "w")
    else:
        c.rect(25, 19, 28, 19, "k")
        c.rect(34, 19, 37, 19, "k")
    c.rect(23, 21, 24, 22, "m")
    c.rect(38, 21, 39, 22, "m")
    c.rect(30, 23, 32, 23, "R")


def sword_cultivator(palette, *, front_hand, angle, back_hand=(22, 44), eyes="open", slash=None):
    c = Canvas()
    if slash:
        # A pale arc along the path of the blade's tip, around the front shoulder.
        a0, a1 = slash
        hx, hy = front_hand
        for r, w in ((25, 3), (20, 2)):
            c.arc((hx - r, hy - r, hx + r, hy + r), a0 - 90, a1 - 92, w, "c")
    body(c, eyes)
    scabbard(c, back_hand)
    arm(c, SHOULDER_BACK, back_hand)
    fist(c, back_hand)
    blade(c, front_hand, angle)
    arm(c, SHOULDER_FRONT, front_hand)
    hx, hy = front_hand
    c.rect(hx - 3, hy - 3, hx + 3, hy + 3, "k")
    c.ellipse(hx - 2, hy - 2, hx + 2, hy + 2, "s")
    pommel_and_tassel(c, front_hand, angle)
    return finish(c, palette)


def draw_sword_cultivator(palette):
    idle = sword_cultivator(palette, front_hand=(45, 43), angle=138)
    u = 2
    frames = {
        "idle": [ms.shifted(idle, 0, dy * u) for dy in (0, 1, 2, 1)],
        "idle_shop": [ms.shifted(idle, 0, dy * u) for dy in (0, 1, 2, 1)],
        # Raise, cut forward and down, follow through, recover.
        "attack": [
            sword_cultivator(palette, front_hand=(42, 30), angle=15),
            sword_cultivator(palette, front_hand=(47, 33), angle=70, slash=(0, 70)),
            sword_cultivator(palette, front_hand=(49, 38), angle=110, slash=(40, 110)),
            sword_cultivator(palette, front_hand=(46, 41), angle=135),
        ],
        "hit": [ms.shifted(sword_cultivator(palette, front_hand=(44, 44), angle=165, eyes="shut"), dx * u, 0)
                for dx in (0, -2, 1, -1)],
        "afflicted": [ms.darkened(ms.shifted(sword_cultivator(palette, front_hand=(44, 46), angle=175,
                                                              back_hand=(23, 46), eyes="shut"),
                                             0, dy * u), k)
                      for dy, k in ((0, 0), (1, 0.1), (1, 0.15), (0, 0.1))],
        "victory": [ms.shifted(sword_cultivator(palette, front_hand=(44, 22), angle=5), 0, -dy * u)
                    for dy in (0, 2, 3, 2)],
    }
    # Slain: fallen on the back, fading.
    fallen = sword_cultivator(palette, front_hand=(45, 43), angle=150, eyes="shut").rotate(
        90, resample=Image.NEAREST)
    fallen = ms.shifted(fallen, 0, 10)
    frames["slain"] = [ms.faded(fallen, a) for a in (1, 0.9, 0.8, 0.8)]
    return frames


# MARK: Alchemy, Mage and Formation Cultivators (GDD 14u, M29a)
#
# The same build as the Sword Cultivator (robe, sash, head turned a little toward the enemy),
# in each Path's colors, hair and prop. A Look holds what differs; `robed` draws one frame.


class Look:
    def __init__(self, robe, back, trim, collar, sash, knot, hair, sleeve=None, hairdo="bun"):
        self.robe, self.back, self.trim, self.collar = robe, back, trim, collar
        self.sash, self.knot, self.hair, self.hairdo = sash, knot, hair, hairdo
        self.sleeve = sleeve or robe


def robe_body(c, look):
    c.rect(18, 59, 26, 63, "d")
    c.rect(34, 59, 42, 63, "d")
    c.poly([(19, 28), (41, 28), (47, 60), (13, 60)], look.robe)
    c.poly([(19, 28), (25, 28), (21, 60), (13, 60)], look.back)
    c.poly([(14, 56), (46, 56), (47, 60), (13, 60)], look.trim)
    c.poly([(25, 28), (35, 28), (30, 36)], look.collar)
    c.poly([(27, 28), (33, 28), (30, 33)], "s")
    c.line((30, 35), (36, 42), 2, look.collar, caps=False)
    c.rect(16, 41, 44, 45, look.sash)
    c.rect(37, 40, 41, 47, look.sash)
    c.line((38, 47), (36, 53), 2, look.knot, caps=False)
    c.line((40, 47), (42, 53), 2, look.knot, caps=False)


def face(c, eyes):
    c.rect(27, 23, 33, 28, "s")
    c.ellipse(19, 5, 41, 27, "s")
    if eyes == "open":
        c.rect(26, 17, 27, 20, "k")
        c.rect(35, 17, 36, 20, "k")
        c.rect(26, 17, 26, 17, "w")
        c.rect(35, 17, 35, 17, "w")
    else:
        c.rect(25, 19, 28, 19, "k")
        c.rect(34, 19, 37, 19, "k")
    c.rect(23, 21, 24, 22, "m")
    c.rect(38, 21, 39, 22, "m")
    c.rect(30, 23, 32, 23, "R")


def hair(c, look):
    h = look.hair
    if look.hairdo == "bun":
        # Swept-back hair with a topknot bun and a red cord.
        c.ellipse(25, -4, 35, 5, "k")
        c.ellipse(26, -3, 34, 4, h)
        c.rect(26, 4, 34, 5, "r")
        c.chord(18, 2, 42, 26, 180, 360, h)
        c.poly([(19, 13), (41, 13), (41, 15), (30, 12), (19, 15)], h)
        c.rect(18, 10, 21, 22, h)
        c.rect(39, 10, 42, 18, h)
        c.line((24, 6), (33, 5), 2, "u", caps=False)
    elif look.hairdo == "cap":
        # A scholar's flat-topped cap over short dark hair.
        c.chord(18, 3, 42, 27, 180, 360, h)
        c.rect(18, 10, 21, 21, h)
        c.rect(39, 10, 42, 18, h)
        c.poly([(20, 1), (40, 1), (42, 12), (18, 12)], "k")
        c.poly([(21, 2), (39, 2), (41, 11), (19, 11)], "d")
        c.rect(19, 9, 41, 11, "G")
        c.rect(28, 4, 32, 7, "y")
    else:
        # Hair tied back under a red headband, the ends trailing behind.
        c.chord(18, 1, 42, 27, 180, 360, h)
        c.poly([(19, 13), (41, 13), (41, 16), (35, 14), (30, 16), (25, 14), (19, 16)], h)
        c.rect(18, 10, 21, 24, h)
        c.rect(39, 10, 42, 18, h)
        c.rect(18, 8, 42, 10, "r")
        c.line((19, 10), (13, 16), 2, "r", caps=False)
        c.line((19, 9), (14, 12), 2, "r", caps=False)


def hand(c, at):
    hx, hy = at
    c.rect(hx - 3, hy - 3, hx + 3, hy + 3, "k")
    c.ellipse(hx - 2, hy - 2, hx + 2, hy + 2, "s")


def robed(palette, look, prop, *, front_hand, back_hand=(23, 45), eyes="open", effect=None, in_front=False,
          **kw):
    """One frame: body and head, back arm, then the prop in the front hand and the front arm. A
    small prop (`in_front`) is drawn over the hand instead of behind the arm."""
    c = Canvas()
    robe_body(c, look)
    face(c, eyes)
    hair(c, look)
    arm(c, SHOULDER_BACK, back_hand, sleeve=look.sleeve)
    fist(c, back_hand)
    if not in_front:
        prop(c, front_hand, **kw)
    arm(c, SHOULDER_FRONT, front_hand, sleeve=look.sleeve)
    hand(c, front_hand)
    if in_front:
        prop(c, front_hand, **kw)
    if effect:
        effect(c)
    return finish(c, palette)


def standard_poses(palette, draw, *, idle, attack, hit, afflicted, victory):
    """Every Cultivator Pose from keyword sets for `draw`, with the Sword's moves."""
    u = 2
    still = draw(**idle)
    fallen = ms.shifted(draw(**dict(idle, eyes="shut")).rotate(90, resample=Image.NEAREST), 0, 10)
    return {
        "idle": [ms.shifted(still, 0, dy * u) for dy in (0, 1, 2, 1)],
        "idle_shop": [ms.shifted(still, 0, dy * u) for dy in (0, 1, 2, 1)],
        "attack": [draw(**k) for k in attack],
        "hit": [ms.shifted(draw(**dict(hit, eyes="shut")), dx * u, 0) for dx in (0, -2, 1, -1)],
        "afflicted": [ms.darkened(ms.shifted(draw(**dict(afflicted, eyes="shut")), 0, dy * u), k)
                      for dy, k in ((0, 0), (1, 0.1), (1, 0.15), (0, 0.1))],
        "victory": [ms.shifted(draw(**victory), 0, -dy * u) for dy in (0, 2, 3, 2)],
        "slain": [ms.faded(fallen, a) for a in (1, 0.9, 0.8, 0.8)],
    }


# Alchemy: a white porcelain pill bottle with a red stopper and label.

ALCHEMY = Look(robe="o", back="r", trim="y", collar="y", sash="R", knot="y", hair="U", hairdo="bun")


def pill_bottle(c, at, tilt=0):
    hx, hy = at
    bx, by = hx + tilt, hy - 8
    c.ellipse(bx - 5, by - 5, bx + 5, by + 6, "k")
    c.ellipse(bx - 4, by - 4, bx + 4, by + 5, "w")
    c.rect(bx - 3, by - 9, bx + 3, by - 4, "k")
    c.rect(bx - 2, by - 8, bx + 2, by - 4, "w")
    c.rect(bx - 3, by - 11, bx + 3, by - 8, "k")
    c.rect(bx - 2, by - 10, bx + 2, by - 9, "r")
    c.poly([(bx, by - 2), (bx + 3, by + 1), (bx, by + 4), (bx - 3, by + 1)], "R")
    c.rect(bx - 3, by - 3, bx - 3, by, "g")


def pills(*spots):
    def draw(c):
        for x, y, r in spots:
            c.ellipse(x - r - 1, y - r - 1, x + r + 1, y + r + 1, "k")
            c.ellipse(x - r, y - r, x + r, y + r, "r")
            c.rect(x - r + 1, y - r + 1, x - r + 1, y - r + 1, "m")
    return draw


def puff(c):
    for x, y, r in ((62, 30, 5), (67, 36, 4), (60, 38, 3)):
        c.ellipse(x - r - 1, y - r - 1, x + r + 1, y + r + 1, "k")
        c.ellipse(x - r, y - r, x + r, y + r, "l")


def draw_alchemy_cultivator(palette):
    draw = lambda **k: robed(palette, ALCHEMY, pill_bottle, in_front=True, **k)
    return standard_poses(
        palette, draw,
        idle=dict(front_hand=(44, 42)),
        attack=[dict(front_hand=(42, 28), tilt=-1),
                dict(front_hand=(49, 33), tilt=2, effect=pills((60, 26, 2))),
                dict(front_hand=(50, 37), tilt=3, effect=lambda c: (pills((66, 24, 2), (62, 31, 1))(c), puff(c))),
                dict(front_hand=(46, 40))],
        hit=dict(front_hand=(43, 44)),
        afflicted=dict(front_hand=(43, 48), back_hand=(23, 47)),
        victory=dict(front_hand=(43, 22)),
    )


# Mage: a long staff with a pale blue gem in a gold ring.

MAGE = Look(robe="p", back="P", trim="y", collar="y", sash="y", knot="Y", hair="U", hairdo="cap")


def staff(c, at, angle=180, glow=False):
    """A staff held at `at`; `angle` points from the hand toward the gem (0 up, 90 forward)."""
    dx, dy = direction(angle + 180)
    hx, hy = at
    p = lambda d: (hx + dx * d, hy + dy * d)
    c.outlined_line(p(-30), p(20), 3, "u")
    gx, gy = p(-33)
    if glow:
        c.ellipse(gx - 7, gy - 7, gx + 7, gy + 7, "c")
        c.ellipse(gx - 5, gy - 5, gx + 5, gy + 5, "w")
    c.ellipse(gx - 4, gy - 4, gx + 4, gy + 4, "k")
    c.ellipse(gx - 3, gy - 3, gx + 3, gy + 3, "Y")
    c.ellipse(gx - 2, gy - 2, gx + 2, gy + 2, "c")
    c.rect(gx - 1, gy - 1, gx - 1, gy - 1, "w")


def bolt(x, y):
    def draw(c):
        c.ellipse(x - 5, y - 5, x + 5, y + 5, "k")
        c.ellipse(x - 4, y - 4, x + 4, y + 4, "c")
        c.ellipse(x - 2, y - 2, x + 2, y + 2, "w")
        c.line((x - 9, y + 2), (x - 5, y + 1), 2, "c", caps=False)
    return draw


def draw_mage_cultivator(palette):
    draw = lambda **k: robed(palette, MAGE, staff, **k)
    return standard_poses(
        palette, draw,
        idle=dict(front_hand=(45, 40), angle=2),
        attack=[dict(front_hand=(44, 36), angle=0, glow=True),
                dict(front_hand=(47, 34), angle=40, glow=True),
                dict(front_hand=(48, 36), angle=70, effect=bolt(66, 22)),
                dict(front_hand=(46, 39), angle=15)],
        hit=dict(front_hand=(45, 41), angle=10),
        afflicted=dict(front_hand=(45, 44), angle=18, back_hand=(23, 47)),
        victory=dict(front_hand=(44, 40), angle=0, glow=True),
    )


# Formation: a pole with a red array flag.

FORMATION = Look(robe="t", back="u", trim="R", collar="R", sash="u", knot="R", hair="U", hairdo="band")


def flag_pole(c, at, wave=0):
    """A pole through the hand, its foot on the ground unless lifted; the flag flies forward."""
    hx, hy = at
    top, foot = hy - 38, min(63, hy + 22)
    c.outlined_line((hx + 1, top), (hx + 1, foot), 3, "u")
    c.ellipse(hx - 1, top - 3, hx + 3, top + 1, "k")
    c.ellipse(hx, top - 2, hx + 2, top, "Y")
    fx, fy = hx + 3, top + 1
    pts = [(fx, fy), (fx + 13, fy + 1 + wave), (fx + 11, fy + 6 + wave), (fx + 13, fy + 11 + wave), (fx, fy + 11)]
    c.poly([(x + (1 if x > fx else -1), y + (1 if y > fy + 5 else -1)) for x, y in pts], "k")
    c.poly(pts, "r")
    c.rect(fx + 3, fy + 3, fx + 7, fy + 3, "y")
    c.rect(fx + 5, fy + 3, fx + 5, fy + 8, "y")
    c.rect(fx + 3, fy + 8, fx + 7, fy + 8, "y")


def array_ring(c):
    c.arc((8, 56, 66, 70), 0, 360, 2, "y")
    for x in (12, 37, 62):
        c.rect(x - 1, 60, x + 1, 62, "w")


def draw_formation_cultivator(palette):
    draw = lambda **k: robed(palette, FORMATION, flag_pole, **k)
    return standard_poses(
        palette, draw,
        idle=dict(front_hand=(46, 41)),
        attack=[dict(front_hand=(46, 34), wave=1),
                dict(front_hand=(47, 38), wave=2),
                dict(front_hand=(46, 41), wave=-1, effect=array_ring),
                dict(front_hand=(46, 41), effect=array_ring)],
        hit=dict(front_hand=(45, 43), wave=1),
        afflicted=dict(front_hand=(45, 46), back_hand=(23, 47), wave=2),
        victory=dict(front_hand=(45, 39), wave=-1),
    )


# Characters drawn here, by id: a function from the palette to {Pose: [4 frames of FRAME x FRAME]}.
NATIVE = {
    "cultivator_sword": draw_sword_cultivator,
    "cultivator_alchemy": draw_alchemy_cultivator,
    "cultivator_mage": draw_mage_cultivator,
    "cultivator_formation": draw_formation_cultivator,
}


if __name__ == "__main__":
    import json
    cid, out = sys.argv[1], sys.argv[2]
    root = Path(__file__).resolve().parent.parent
    palette = json.loads((root / "Content" / "sprites.json").read_text())["palette"]
    poses = NATIVE[cid](palette)
    names = sorted(poses)
    sheet = Image.new("RGBA", (FRAME * 4, FRAME * len(names)), (40, 36, 58, 255))
    for row, pose in enumerate(names):
        for col, frame in enumerate(poses[pose]):
            sheet.paste(frame, (col * FRAME, row * FRAME), frame)
    scale = int(sys.argv[3]) if len(sys.argv) > 3 else 3
    sheet.resize((sheet.width * scale, sheet.height * scale), Image.NEAREST).save(out)
