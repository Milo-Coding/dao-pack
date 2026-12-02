"""Lantern pixel enemy batch for M38g (GDD 14y, "M37 sign-off"): the Jade Serpent Marsh, the second
Region. Its Boss, the Jade Serpent Matriarch, came in M38a; this batch draws the Region's seven
enemies and its Greater Boss, the Jade Serpent Empress.

Regular enemies get a hand-drawn `idle` (4 frames) and the other Poses from their Body Type's
transforms, like the old sprites:
- spirit (Spirit Wisp, Weeping Ghost, Hungry Ghost, Shui Gui): they float and bob. `attack` drifts
  forward, `slain` fades out grey as it sinks, `victory` rises with pale blue sparkles.
- demon (Lesser Imp, Yaksha): `attack` lunges, `slain` falls backward in grey, `victory` hops with
  red sparkles.
- beast (Fox Spirit): as in M38f.
The Jade Serpent Empress is the Matriarch's rig in blue, with a gold hood and shining scales.

Each keeps the design it has today: a pale blue wisp with a white face band; a green ghost with a
huge toothy mouth and thin arms; a red imp with white horns and dark wings; a white fox with a
pink-tipped tail; a white sheet ghost with purple eyes and blue tears; a blue demon with gold horns;
a dark blue drowned ghost under green waterweed with a lotus; and a blue crowned serpent.

Enemies are drawn facing left on a 160 frame (the Boss 240) and mirrored into the sheets.

Contact sheet:  python3 tools/lantern_region2.py docs/concept-art/m38
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

import lantern_art as la
import lantern_poses as lp
import lantern_sword as ls
from lantern_art import group
from lantern_cultivators import OUTLINE, Pen, tones
from lantern_enemies import FANG
from lantern_poses import RED
from lantern_region1 import (GLINT, beast_leg, centre, grey, ground, hoof_of, inside, lean, paw_of, toes,
                             transforms, with_sparkles)

MOUTH_IN = (90, 26, 44)
SPIRIT_SPARK = (190, 236, 255)
DEMON_SPARK = (255, 120, 100)


# MARK: Body Type transforms (on finished frames, facing left)

def fade(img, keep):
    """Dissolve: keep about `keep` of the pixels in an even ordered pattern, the rest go clear."""
    bayer = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
    out = img.copy()
    a = out.getchannel("A")
    px = a.load()
    for y in range(a.height):
        for x in range(a.width):
            if px[x, y] and bayer[y % 4][x % 4] >= keep * 16:
                px[x, y] = 0
    out.putalpha(a)
    return out


def spirit_transforms(idle, size=160):
    pivot = (size // 2, size // 2)
    attack = [inside(lean(f, a, pivot), dx) for f, (dx, a) in zip(idle, [(-6, 3), (-14, 6), (-18, 8), (-10, 4)])]
    room = size - 3 - idle[0].getbbox()[3]
    slain = [lp.nudge(fade(grey(idle[0]), keep), 0, min(dy, room))
             for keep, dy in ((0.9, 2), (0.7, 6), (0.5, 9), (0.35, 12))]
    sp = [[(30, 40), (128, 30)], [(24, 60), (134, 44)], [(36, 30), (122, 56)], [(28, 50), (130, 36)]]
    victory = [with_sparkles(lp.hop(f, -d), s, SPIRIT_SPARK) for f, d, s in zip(idle, (2, 6, 8, 6), sp)]
    return attack, slain, victory


def demon_transforms(idle, size=160):
    attack, slain, _ = transforms("figure", idle, size)
    slain = [lp.nudge(f, 0, max(0, 2 - f.getbbox()[1])) for f in slain]  # a raised club stays in the frame
    sp = [[(30, 40), (128, 30)], [(24, 60), (134, 44)], [(36, 30), (122, 56)], [(28, 50), (130, 36)]]
    victory = [with_sparkles(lp.hop(f, -d), s, DEMON_SPARK) for f, d, s in zip(idle, (0, 4, 6, 4), sp)]
    return attack, slain, victory


def glow(p, box, col, a=60):
    p.d.ellipse(box, fill=col + (a,))


def under(img, draw):
    """Paint `draw(d)` on a layer beneath a finished drawing, so a soft glow or a ripple gets no outline."""
    base = Image.new("RGBA", img.size, (0, 0, 0, 0))
    draw(ImageDraw.Draw(base))
    base.alpha_composite(img)
    return base


def soft_shade(p, box, t, start=-20, end=110):
    """Shadow on the lower right of a round shape and a light arc on its upper left."""
    p.d.chord(box, start, end, fill=t["shadow"] + (255,))
    x0, y0, x1, y1 = box
    p.d.arc((x0 + 6, y0 + 4, x1 - 8, y1 - 8), 200, 280, fill=t["light"] + (255,), width=2)


def claw_hand(col):
    def foot(q, x, y):
        q.ell((x - 4, y - 4, x + 4, y + 4), col)
    return foot


def horn(p, base, ctrl, tip, t, w=8):
    pts = ls.curve(base, ctrl, tip, 10)
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        p.line([a, b], t["line"], max(2, w + 2 - i * w // 10))
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        p.line([a, b], t["base"] if i < 7 else t["light"], max(1, w - 1 - i * w // 10))


# MARK: Spirit Wisp (spirit)

def spirit_wisp(k=0):
    p = Pen()
    d = (0, -2, -4, -2)[k]
    s = (0, 3, 5, 3)[k]
    c, face = tones("8fd8f0"), tones("f6f1e6")

    def shape(g):
        g.ell((44, 34 + d, 116, 104 + d), c["base"])
        g.poly([(46, 78 + d), (114, 78 + d), (104, 104 + d), (90, 122 + d), (78 + s, 134 + d), (70 + s, 144 + d),
                (72 + s // 2, 126 + d), (60, 106 + d)], c["base"])
        g.poly([(68, 40 + d), (74, 20 + d - s // 2), (80, 34 + d), (90, 14 + d + s // 2), (94, 38 + d)], c["base"])
    group(p, shape, OUTLINE)
    p.d.chord((44, 34 + d, 116, 104 + d), -40, 100, fill=c["shadow"] + (255,))
    p.poly([(104, 92 + d), (90, 122 + d), (78 + s, 134 + d), (84, 112 + d)], c["shadow"])
    p.d.arc((50, 38 + d, 106, 94 + d), 190, 270, fill=c["light"] + (255,), width=3)
    p.poly([(74, 38 + d), (78, 26 + d), (80, 36 + d)], c["light"])
    p.ell((48, 54 + d, 100, 80 + d), face["base"], c["line"])
    p.d.chord((48, 54 + d, 100, 80 + d), 10, 170, fill=face["shadow"] + (255,))
    for x in (58, 76):
        p.ell((x, 60 + d, x + 7, 72 + d), (40, 52, 96), OUTLINE)
        p.px(x + 2, 62 + d, GLINT)
    motes = []
    for i in range(3):
        a = math.radians(40 + k * 22 + i * 120)
        mx, my = 80 + math.cos(a) * 58, 74 + d // 2 + math.sin(a) * 44
        motes.append((mx, my))
        p.ell((mx - 3, my - 3, mx + 3, my + 3), c["light"], c["line"])
        p.px(mx - 1, my - 1, GLINT)
    return p.finish()


def wisp_poses():
    idle = [spirit_wisp(k) for k in range(4)]
    return (idle, *spirit_transforms(idle))


# MARK: Hungry Ghost (spirit)

def hungry_ghost(k=0):
    p = Pen()
    d = (0, -2, -4, -2)[k]
    s = (0, 2, 4, 2)[k]
    jaw = (0, 3, 5, 3)[k]
    g_ = tones("7ccf5c")
    far = tones("5ea845")
    beast_leg(p, (106, 70 + d), (124, 94 + d), (128, 118 + d), (12, 8, 7), far, 1, claw_hand(far["base"]))

    def shape(g):
        g.ell((42, 28 + d, 118, 112 + d), g_["base"])
        g.poly([(48, 92 + d), (112, 92 + d), (108, 118 + d), (96 - s, 136 + d), (88, 122 + d), (78 + s, 144 + d),
                (70, 124 + d), (56 - s, 132 + d)], g_["base"])
    group(p, shape, OUTLINE)
    p.d.chord((42, 28 + d, 118, 112 + d), -30, 110, fill=g_["shadow"] + (255,))
    p.poly([(108, 100 + d), (96 - s, 136 + d), (90, 118 + d)], g_["shadow"])
    p.d.arc((48, 32 + d, 110, 100 + d), 190, 270, fill=g_["light"] + (255,), width=3)
    for y in (78, 86, 94):
        p.d.arc((92, y - 10 + d, 112, y + 6 + d), 300, 30, fill=g_["line"] + (255,), width=1)
    mx0, my0, mx1, my1 = 48, 58 + d, 88, 96 + d + jaw
    p.ell((mx0, my0, mx1, my1), MOUTH_IN, OUTLINE)
    p.ell((mx0 + 10, my1 - 14, mx1 - 8, my1 - 2), (214, 110, 130))
    for i in range(5):
        x = mx0 + 6 + i * 7
        p.poly([(x, my0 + 3 + abs(i - 2)), (x + 5, my0 + 3 + abs(i - 2)), (x + 2, my0 + 11)], FANG, OUTLINE)
    for i in range(4):
        x = mx0 + 9 + i * 7
        p.poly([(x, my1 - 3 - abs(i - 1.5)), (x + 5, my1 - 3 - abs(i - 1.5)), (x + 2, my1 - 10)], FANG, OUTLINE)
    for x in (54, 72):
        p.ell((x, 38 + d, x + 12, 52 + d), (246, 246, 236), OUTLINE)
        p.ell((x + 1, 43 + d, x + 6, 49 + d), OUTLINE)
        p.px(x + 2, 44 + d, GLINT)
    beast_leg(p, (62, 100 + d), (40, 110 + d), (24, 98 + d - s), (12, 8, 7), g_, -1, claw_hand(g_["base"]))
    for a in (-0.6, 0, 0.6):
        x, y = 24, 98 + d - s
        p.line([(x, y), (x - 7 * math.cos(a), y - 7 * math.sin(a) - 2)], OUTLINE, 2)
    return p.finish()


def hungry_poses():
    idle = [hungry_ghost(k) for k in range(4)]
    return (idle, *spirit_transforms(idle))


# MARK: Lesser Imp (demon)

def bat_wing(p, root, tips, t, flap=0):
    """A bat wing from `root` out to its finger tips, scalloped between them."""
    rx, ry = root
    pts = [root]
    for i, (x, y) in enumerate(tips):
        pts.append((x, y + flap * (i + 1) // len(tips)))
        if i + 1 < len(tips):
            nx, ny = tips[i + 1]
            pts.append(((x + nx) / 2 + (rx - (x + nx) / 2) * 0.25, (y + ny) / 2 + (ry - (y + ny) / 2) * 0.25 + flap))
    pts.append((rx, ry + 20))
    p.poly(pts, t["base"], t["line"])
    for x, y in tips:
        p.line([root, (x, y + flap)], t["shadow"])


def imp(d=0, k=0):
    p = Pen()
    red, wing, horn_t = tones("d64a3a"), tones("8c2533"), tones("f6f1e6")
    flap = (0, -4, -6, -4)[k]
    bat_wing(p, (100, 72 + d), [(128, 42), (148, 52), (152, 74), (140, 92)], wing, flap)
    bat_wing(p, (62, 72 + d), [(36, 42), (16, 52), (10, 74), (22, 92)], wing, flap)
    tail = [(104, 124), (124, 128), (138, 118), (142, 104)]
    p.line(tail, OUTLINE, 6)
    p.line(tail, red["shadow"], 3)
    p.poly([(136, 104), (142, 92), (148, 106)], red["shadow"], OUTLINE)
    far = tones("a83a30")
    beast_leg(p, (90, 120), (96, 134), (94, 146), (16, 12, 10), far, 1, hoof_of(tones("2b2a33")["base"], 12))

    def shape(g):
        g.ell((56, 64 + d, 108, 130 + d), red["base"])
        g.ell((50, 26 + d, 110, 82 + d), red["base"])
    group(p, shape, OUTLINE)
    soft_shade(p, (56, 64 + d, 108, 130 + d), red)
    p.d.chord((50, 26 + d, 110, 82 + d), -10, 80, fill=red["shadow"] + (255,))
    p.d.arc((56, 30 + d, 104, 76 + d), 190, 270, fill=red["light"] + (255,), width=2)
    p.ell((64, 90 + d, 92, 122 + d), red["light"])
    horn(p, (62, 36 + d), (50, 26 + d), (48, 8 + d), horn_t)
    horn(p, (92, 32 + d), (104, 24 + d), (106, 6 + d), horn_t)
    for x in (58, 76):
        p.ell((x, 46 + d, x + 10, 55 + d), (247, 209, 78), OUTLINE)
        p.line([(x + 3, 47 + d), (x + 3, 54 + d)], OUTLINE, 2)
    p.poly([(56, 64 + d), (88, 62 + d), (84, 70 + d), (60, 70 + d)], MOUTH_IN, OUTLINE)
    for x in (62, 78):
        p.poly([(x, 64 + d), (x + 4, 64 + d), (x + 2, 70 + d)], FANG, OUTLINE)
    beast_leg(p, (70, 120 + d), (64, 134), (66, 146), (18, 13, 11), red, 1, hoof_of(tones("2b2a33")["base"], 13),
              cut=124)
    beast_leg(p, (62, 86 + d), (46, 100 + d), (38, 90 + d + flap // 2), (12, 9, 8), red, -1,
              claw_hand(red["base"]))
    for a in (-0.7, 0, 0.7):
        x, y = 38, 90 + d + flap // 2
        p.line([(x, y), (x - 6 * math.cos(a), y - 6 * math.sin(a) - 1)], OUTLINE, 2)
    return p.finish()


def imp_poses():
    idle = [imp(d, k) for k, d in enumerate((0, 1, 2, 1))]
    return (idle, *demon_transforms(idle))


# MARK: Fox Spirit (beast)

def fox(d=0, k=0):
    p = Pen()
    fur, pink, paw = tones("f2efe8"), tones("f08fb0"), tones("e0c9a0")
    far = tones("d6d0c8")
    sway = (0, 2, 4, 2)[k]
    beast_leg(p, (70, 108), (66, 128), (68, 144), (14, 10, 9), far, 1, paw_of(paw, 12))
    beast_leg(p, (114, 104), (108, 120), (118, 144), (18, 11, 9), far, 1, paw_of(paw, 12), hock=(118, 132))
    tail = ls.curve((120, 96 + d), (148, 84 + d), (126 + sway, 34 + d), 16)
    radii = [6, 8, 10, 12, 13, 14, 14, 14, 13, 13, 12, 11, 10, 9, 8, 7, 6]

    def tailshape(g):
        for (x, y), r in zip(tail, radii):
            g.ell((x - r, y - r, x + r, y + r), fur["base"])
    group(p, tailshape, OUTLINE)
    for (x, y), r in list(zip(tail, radii))[3:14]:
        p.ell((x + r * 0.2, y - r * 0.4, x + r * 0.9, y + r * 0.7), fur["shadow"])
    tx, ty = tail[-1]
    p.ell((tx - 11, ty - 11, tx + 9, ty + 9), pink["base"], pink["line"])
    p.poly([(tx - 6, ty - 8), (tx - 2, ty - 22 - sway), (tx + 4, ty - 8)], pink["light"], pink["line"])
    p.ell((tx - 6, ty - 6, tx + 2, ty + 2), pink["light"])

    def shape(g):
        g.ell((46, 74 + d, 132, 120 + d), fur["base"])
        g.poly([(64, 82 + d), (48, 66 + d), (36, 62 + d), (52, 96 + d)], fur["base"])
        g.ell((18, 42 + d, 62, 84 + d), fur["base"])
        g.poly([(24, 64 + d), (8, 74 + d), (10, 80 + d), (30, 82 + d)], fur["base"])
        g.poly([(26, 50 + d), (24, 20 + d), (42, 44 + d)], fur["base"])
        g.poly([(42, 44 + d), (48, 16 + d), (58, 46 + d)], fur["base"])
    group(p, shape, OUTLINE)
    p.d.chord((46, 74 + d, 132, 120 + d), 20, 160, fill=fur["shadow"] + (255,))
    p.d.arc((52, 78 + d, 126, 112 + d), 200, 300, fill=(255, 255, 255, 255), width=2)
    p.poly([(28, 46 + d), (27, 28 + d), (37, 44 + d)], pink["base"])
    p.poly([(46, 42 + d), (49, 24 + d), (54, 44 + d)], pink["base"])
    p.poly([(10, 78 + d), (30, 82 + d), (40, 78 + d), (24, 74 + d)], fur["shadow"])
    p.ell((6, 73 + d, 12, 79 + d), OUTLINE)
    p.d.arc((22, 54 + d, 34, 64 + d), 200, 340, fill=RED + (255,), width=2)
    p.line([(20, 58 + d), (16, 56 + d)], RED)
    p.poly([(38, 64 + d), (50, 60 + d), (46, 68 + d)], pink["base"])
    p.d.arc((10, 70 + d, 26, 84 + d), 20, 120, fill=OUTLINE + (255,), width=1)
    for x, y in ((44, 76), (52, 72)):
        p.poly([(x, y + d), (x + 6, y - 2 + d), (x + 3, y + 6 + d)], pink["base"])
    beast_leg(p, (80, 108 + d), (74, 128), (76, 144), (16, 11, 10), fur, 1, paw_of(paw, 13), cut=114)
    beast_leg(p, (122, 102 + d), (114, 120), (128, 144), (22, 12, 10), fur, 1, paw_of(paw, 13), cut=112,
              hock=(128, 132))
    for x in (76, 128):
        toes(p, x, 13, paw["line"])
    return p.finish()


def fox_poses():
    idle = [fox(d, k) for k, d in enumerate((0, 1, 2, 1))]
    return (idle, *transforms("beast", idle))


# MARK: Weeping Ghost (spirit)

def weeping_ghost(k=0):
    p = Pen()
    d = (0, -2, -4, -2)[k]
    s = (0, 3, 6, 3)[k]
    sheet, purple, tear = tones("eef0f6"), tones("6a4c9c"), tones("8fd8f0")

    def shape(g):
        g.ell((42, 22 + d, 118, 98 + d), sheet["base"])
        pts = [(42, 60 + d), (118, 60 + d), (122, 130 + d)]
        for i in range(6):
            x0 = 122 - i * 14
            pts += [(x0 - 7 + s // 2, 140 + d + (i % 2) * 4), (x0 - 14, 128 + d)]
        pts += [(38, 132 + d)]
        g.poly(pts, sheet["base"])
        g.poly([(46, 84 + d), (30, 96 + d), (34, 104 + d), (52, 98 + d)], sheet["base"])
    group(p, shape, OUTLINE)
    p.poly([(96, 40 + d), (118, 60 + d), (122, 130 + d), (100, 134 + d), (104, 96 + d)], sheet["shadow"])
    p.d.arc((48, 26 + d, 110, 90 + d), 190, 260, fill=(255, 255, 255, 255), width=3)
    for i in range(3):
        x = 60 + i * 20
        p.line([(x, 104 + d), (x + 4, 126 + d)], sheet["shadow"])
    for x in (52, 72):
        p.ell((x, 46 + d, x + 13, 66 + d), purple["shadow"], OUTLINE)
        p.ell((x + 2, 50 + d, x + 8, 58 + d), purple["base"])
        p.line([(x - 2, 46 + d), (x + 12, 40 + d)] if x == 52 else [(x + 1, 40 + d), (x + 14, 45 + d)], OUTLINE, 2)
        p.poly([(x + 3, 66 + d), (x + 10, 66 + d), (x + 8, 74 + d), (x + 4, 74 + d)], tear["base"])
        ty = 76 + d + (k * 7 + (0 if x == 52 else 12)) % 26
        p.poly([(x + 6, ty - 5), (x + 9, ty + 1), (x + 6, ty + 4), (x + 3, ty + 1)], tear["base"], tear["line"])
        p.px(x + 5, ty, GLINT)
    p.ell((58, 78 + d, 70, 94 + d), purple["shadow"], OUTLINE)
    return p.finish()


def weeping_poses():
    idle = [weeping_ghost(k) for k in range(4)]
    return (idle, *spirit_transforms(idle))


# MARK: Yaksha (demon)

def club(p, grip, angle):
    """An iron club with gold bands and studs, held at `grip`, pointing up at `angle` degrees."""
    iron, gold = tones("5d6274"), tones("f2c94c")
    a = math.radians(angle)
    ux, uy = math.cos(a), -math.sin(a)
    gx, gy = grip
    shaft = [(gx - ux * 10, gy - uy * 10), (gx + ux * 26, gy + uy * 26)]
    p.line(shaft, OUTLINE, 8)
    p.line(shaft, tones("6b4226")["base"], 5)
    nx, ny = -uy, ux
    at = lambda t, w=0: (gx + ux * t + nx * w, gy + uy * t + ny * w)
    for t in (30, 40, 50):
        for sgn in (-1, 1):
            p.poly([at(t - 3, sgn * 9), at(t, sgn * 16), at(t + 3, sgn * 9)], iron["light"], iron["line"])
    p.poly([at(22, -6), at(30, -10), at(50, -11), at(58, -7), at(60, 0), at(58, 7), at(50, 11), at(30, 10),
            at(22, 6)], iron["base"], iron["line"])
    p.poly([at(26, -3), at(30, -8), at(50, -9), at(56, -5), at(50, -3), at(30, -2)], iron["light"])
    p.poly([at(30, 2), at(50, 3), at(56, 5), at(50, 9), at(30, 8)], iron["shadow"])
    for t in (26, 54):
        p.line([at(t, -10), at(t, 10)], gold["base"], 3)
    for t, w in ((36, -4), (44, 4), (40, 0), (48, -5)):
        x, y = at(t, w)
        p.px(x, y, iron["line"])


def yaksha(d=0, k=0):
    p = Pen()
    blue, gold, kilt = tones("4a86d8"), tones("f2c94c"), tones("8c2533")
    far = tones("3a6cb4")
    wing = tones("2e4f8f")
    flap = (0, -3, -5, -3)[k]
    bat_wing(p, (100, 62 + d), [(124, 34), (142, 40), (148, 58)], wing, flap)
    beast_leg(p, (98, 112), (106, 130), (102, 146), (22, 16, 14), far, 1, hoof_of(tones("2b2a33")["base"], 16))
    beast_leg(p, (108, 64 + d), (122, 88 + d), (114, 108 + d), (18, 14, 12), far, 1, claw_hand(far["base"]))

    def shape(g):
        g.ell((52, 52 + d, 116, 120 + d), blue["base"])
        g.ell((56, 18 + d, 104, 66 + d), blue["base"])
    group(p, shape, OUTLINE)
    soft_shade(p, (52, 52 + d, 116, 120 + d), blue)
    p.d.chord((56, 18 + d, 104, 66 + d), -10, 80, fill=blue["shadow"] + (255,))
    p.d.arc((60, 22 + d, 100, 62 + d), 190, 270, fill=blue["light"] + (255,), width=2)
    for y in (78, 90):
        p.d.arc((66, y - 8 + d, 88, y + 8 + d), 20, 160, fill=blue["line"] + (255,), width=1)
    p.poly([(52, 104 + d), (116, 104 + d), (118, 126 + d), (100, 122 + d), (84, 128 + d), (66, 122 + d),
            (50, 126 + d)], kilt["base"], kilt["line"])
    p.line([(52, 106 + d), (116, 106 + d)], gold["base"], 3)
    horn(p, (64, 28 + d), (54, 22 + d), (54, 12 + d), gold, 9)
    horn(p, (94, 24 + d), (102, 18 + d), (100, 10 + d), gold, 9)
    p.line([(58, 36 + d), (72, 40 + d)], OUTLINE, 3)
    p.line([(76, 40 + d), (88, 36 + d)], OUTLINE, 3)
    for x in (60, 76):
        p.ell((x, 40 + d, x + 10, 48 + d), (247, 209, 78), OUTLINE)
        p.px(x + 3, 44 + d, OUTLINE)
    p.poly([(58, 54 + d), (86, 52 + d), (82, 60 + d), (62, 60 + d)], MOUTH_IN, OUTLINE)
    for x in (60, 80):
        p.poly([(x, 60 + d), (x + 4, 60 + d), (x + 2, 50 + d)], FANG, OUTLINE)
    beast_leg(p, (74, 114 + d), (66, 130), (68, 146), (24, 17, 15), blue, 1, hoof_of(tones("2b2a33")["base"], 18),
              cut=122)
    grip = (36, 82 + d + flap // 2)
    club(p, grip, 108 + k)
    beast_leg(p, (64, 64 + d), (46, 92 + d), grip, (18, 14, 12), blue, -1, claw_hand(blue["base"]))
    p.line([(48, 88 + d), (56, 84 + d)], gold["base"], 3)
    return p.finish()


def yaksha_poses():
    idle = [yaksha(d, k) for k, d in enumerate((0, 1, 2, 1))]
    return (idle, *demon_transforms(idle))


# MARK: Shui Gui, the Drowned Ghost (spirit)

def shui_gui(k=0):
    p = Pen()
    d = (0, -2, -3, -2)[k]
    s = (0, 2, 4, 2)[k]
    body, weed, eye, water = tones("34509a"), tones("2f7a4a"), (168, 230, 240), tones("8fd8f0")
    lotus, pad = tones("f6c0d4"), tones("4f9b4f")

    def shape(g):
        g.ell((46, 26 + d, 114, 96 + d), body["base"])
        g.poly([(46, 70 + d), (114, 70 + d), (112, 118 + d), (100, 132 + d), (88, 124 + d), (76, 136 + d),
                (64, 124 + d), (50, 130 + d)], body["base"])
    group(p, shape, OUTLINE)
    p.d.chord((46, 26 + d, 114, 96 + d), -30, 100, fill=body["shadow"] + (255,))
    p.poly([(106, 84 + d), (112, 118 + d), (100, 132 + d), (98, 100 + d)], body["shadow"])
    for x in (62, 80):
        p.ell((x - 2, 62 + d, x + 11, 72 + d), body["shadow"])
        p.ell((x, 64 + d, x + 9, 71 + d), eye, OUTLINE)
        p.px(x + 2, 66 + d, GLINT)
    p.line([(64, 86 + d), (72, 84 + d), (82, 87 + d)], OUTLINE, 2)
    def hair(g):
        g.ell((44, 20 + d, 116, 64 + d), weed["base"])
        g.poly([(44, 44 + d), (56, 44 + d), (54, 80 + d), (50, 110 + d + s), (42, 96 + d), (40, 66 + d)], weed["base"])
        g.poly([(104, 44 + d), (116, 44 + d), (120, 70 + d), (118, 112 + d - s), (110, 100 + d), (106, 76 + d)],
               weed["base"])
    group(p, hair, OUTLINE)
    p.d.chord((44, 20 + d, 116, 64 + d), -20, 90, fill=weed["shadow"] + (255,))
    p.d.arc((50, 24 + d, 110, 58 + d), 190, 270, fill=weed["light"] + (255,), width=2)
    for x0, x1 in ((58, 54), (70, 66), (90, 94), (102, 106)):
        p.line([(x0, 40 + d), (x1, 56 + d)], weed["shadow"], 2)
    p.poly([(56, 44 + d), (80, 30 + d), (104, 44 + d), (100, 54 + d), (80, 42 + d), (60, 54 + d)], weed["base"])
    p.line([(80, 26 + d), (80, 40 + d)], weed["line"])
    for x, y0 in ((46, 60), (112, 64)):
        p.line([(x, y0 + d), (x + (1 if x < 80 else -1), y0 + 30 + d)], weed["shadow"], 2)
    for x in (56, 104):
        p.line([(x, 52 + d), (x, 70 + d + s)], water["base"])
        p.px(x, 74 + d + (k * 3) % 10, water["light"])
    lx, ly = 36, 132 + d // 2
    p.ell((lx - 18, ly - 2, lx + 18, ly + 8), pad["base"], pad["line"])
    for a in (-60, -30, 0, 30, 60):
        r = math.radians(a - 90)
        tip = (lx + math.cos(r) * 14, ly - 2 + math.sin(r) * 14)
        p.poly([(lx - 4, ly), tip, (lx + 4, ly)], lotus["base"], lotus["line"])
    p.ell((lx - 3, ly - 4, lx + 3, ly + 1), (247, 209, 78), OUTLINE)

    def ripples(g):
        for i, r in enumerate((44, 34, 24)):
            g.ellipse((80 - r - s, 140 - r // 5, 80 + r + s, 140 + r // 5), outline=water["light"] + (150 - i * 40,),
                      width=2)
    return under(p.finish(), ripples)


def shui_poses():
    idle = [shui_gui(k) for k in range(4)]
    return (idle, *spirit_transforms(idle))


# MARK: Jade Serpent Empress (Boss, 240): the Matriarch's rig in blue, gold-hooded, her scales shining

EMPRESS = dict(body="2f6fb5", belly="a8d8f0", spines="f2c94c", hood_col="1f3f7a")
SHINE = [(60, 172), (110, 196), (150, 188), (176, 164), (96, 142), (40, 168), (136, 154)]


def shine(k):
    def draw(p):
        for i, (x, y) in enumerate(SHINE):
            if (i + k) % 3 == 0:
                la.sparkle(p, x, y, (240, 250, 255), r=4)
                p.px(x, y, (255, 255, 255))
            elif (i + k) % 3 == 1:
                la.sparkle(p, x, y, (190, 230, 255), r=2)
    return draw


def empress_poses():
    idle = []
    for k, (dx, tg) in enumerate(((0, 0), (-1, 0.6), (-2, 1.0), (-1, 0))):
        neck, head = lp.sway(lp.SERPENT_IDLE["neck"], lp.SERPENT_IDLE["head"], dx)
        idle.append(lp.serpent_draw(dict(EMPRESS, neck=neck, head=head, tongue=tg, extra=[shine(k)])))
    attack = []
    for k, dx in enumerate((0, -3, -6, -3)):
        neck, head = lp.sway(lp.SERPENT_ATTACK["neck"], lp.SERPENT_ATTACK["head"], dx)
        attack.append(lp.serpent_draw(dict(lp.SERPENT_ATTACK, **EMPRESS, neck=neck, head=head, extra=[shine(k)])))
    slain = [grey(lp.serpent_draw(dict(lp.SERPENT_SLAIN, **EMPRESS)))] * 4
    victory = []
    for k, (dx, tg) in enumerate(((0, 1.2), (1, 0.6), (2, 1.2), (1, 0))):
        neck, head = lp.sway(lp.SERPENT_VICTORY["neck"], lp.SERPENT_VICTORY["head"], dx)
        victory.append(lp.serpent_draw(dict(lp.SERPENT_VICTORY, **EMPRESS, neck=neck, head=head, tongue=tg,
                                            extra=[shine(k), shine(k + 1)])))
    return idle, attack, slain, victory


SUBJECTS = [
    ("spirit_wisp", "Spirit Wisp", 160, wisp_poses, 1),
    ("hungry_ghost", "Hungry Ghost", 160, hungry_poses, 1),
    ("lesser_imp", "Lesser Imp", 160, imp_poses, 1),
    ("fox_spirit", "Fox Spirit", 160, fox_poses, 1),
    ("weeping_ghost", "Weeping Ghost", 160, weeping_poses, 1),
    ("yaksha", "Yaksha", 160, yaksha_poses, 1),
    ("shui_gui", "Shui Gui", 160, shui_poses, 1),
    ("boss_endless_serpent", "Jade Serpent Empress", 240, empress_poses, 1),
]


def main(out_dir):
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    all_frames = []
    for sid, name, size, fn, back in SUBJECTS:
        fr = lp.poses(fn, back)
        all_frames.append(((sid, name, size, fn, back), fr))
        lp.subject_sheet(name, size, fr).save(out / f"region2-poses-{sid}.png")
    lp.key_sheet(all_frames).save(out / "region2-poses-key.png")
    lp.animation(all_frames, out / "region2-poses.gif")
    print("wrote the Jade Serpent Marsh contact sheets to", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/m38")
