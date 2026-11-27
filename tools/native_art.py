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


def sword_fingers(c, hand, raised=True):
    """The back hand in the sword-fingers sign: index and middle fingers held straight up."""
    hx, hy = hand
    if raised:
        # Two fingers, each 2 pixels wide, with a crease between and rounded tips.
        c.rect(hx - 3, hy - 9, hx + 2, hy, "k")
        c.rect(hx - 2, hy - 8, hx + 1, hy, "s")
        c.rect(hx - 2, hy - 8, hx - 2, hy - 8, "k")
        c.rect(hx + 1, hy - 9, hx + 1, hy - 9, "k")
        c.rect(hx + 1, hy - 8, hx + 1, hy - 8, "s")
        c.rect(hx, hy - 7, hx, hy - 1, "t")
    # The fist, with the thumb folded over the other fingers.
    c.rect(hx - 4, hy - 1, hx + 3, hy + 5, "k")
    c.rect(hx - 3, hy, hx + 2, hy + 4, "s")
    c.rect(hx - 3, hy + 2, hx + 1, hy + 2, "t")
    c.rect(hx + 2, hy + 4, hx + 2, hy + 4, "t")


def arm(c, shoulder, hand, width=7):
    """A sleeve from the shoulder to the hand."""
    c.outlined_line(shoulder, hand, width, "b")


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


def sword_cultivator(palette, *, front_hand, angle, back_hand=(23, 40), eyes="open", slash=None,
                     raised=True):
    c = Canvas()
    if slash:
        # A pale arc along the path of the blade's tip, around the front shoulder.
        a0, a1 = slash
        hx, hy = front_hand
        for r, w in ((25, 3), (20, 2)):
            c.arc((hx - r, hy - r, hx + r, hy + r), a0 - 90, a1 - 92, w, "c")
    body(c, eyes)
    arm(c, SHOULDER_BACK, back_hand)
    sword_fingers(c, back_hand, raised)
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
                                                              back_hand=(24, 44), eyes="shut", raised=False),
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


# Characters drawn here, by id: a function from the palette to {Pose: [4 frames of FRAME x FRAME]}.
NATIVE = {"cultivator_sword": draw_sword_cultivator}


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
