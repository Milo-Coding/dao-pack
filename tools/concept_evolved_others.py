"""Concept sheets for the M47 step 4 Evolved Item redesign: Alchemy, Mage, Formation and the shared Items (GDD 14ab).

Usage: python3 tools/concept_evolved_others.py docs/concept-art/m47   (needs Pillow)
Like tools/concept_evolved_sword.py: each Evolved Item as one new object at 32 pixels per cell, next to
today's sprite. Concepts for sign-off, not game art. Footprints are unchanged.
"""
import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from concept_evolved_sword import Art, font, grid, wrap

L3 = [[0, 0], [0, 1], [1, 1]]
T4 = [[0, 0], [1, 0], [2, 0], [1, 1]]
P5 = [[0, 0], [1, 0], [0, 1], [1, 1], [0, 2]]
L4 = [[0, 0], [0, 1], [0, 2], [1, 2]]
R3 = [[0, 0], [1, 0], [0, 1]]
TALL2, TALL3 = [[0, 0], [0, 1]], [[0, 0], [0, 1], [0, 2]]
WIDE2, WIDE3 = [[0, 0], [1, 0]], [[0, 0], [1, 0], [2, 0]]
SQ = [[0, 0], [1, 0], [0, 1], [1, 1]]
B6 = [[0, 0], [1, 0], [0, 1], [1, 1], [0, 2], [1, 2]]


# MARK: shared motifs

def pill(a, x, y, r, c, hi="w", dark=None):
    a.circ(x, y, r, dark or c)
    a.circ(x - 1, y - 1, r - 1, c)
    a.circ(x - r // 3, y - r // 3, max(1, r // 3), hi)


def bolt(a, pts, w=2):
    a.line(pts, "P", w + 2)
    a.line(pts, "y", w)


def flame(a, x, y, s=6):
    a.poly([(x - s, y), (x, y - 2 * s), (x + s, y)], "r")
    a.poly([(x - s // 2, y), (x, y - s), (x + s // 2, y)], "y")


def rods(a, x0, x1, y):
    a.rect(x0, y - 2, x1, y + 2, "U")
    a.rect(x0 - 2, y - 2, x0, y + 2, "Y")
    a.rect(x1, y - 2, x1 + 2, y + 2, "Y")


def scroll_v(a, x0, y0, x1, y1, paper="t"):
    a.rect(x0, y0, x1, y1, paper)
    a.rect(x0, y0, x0 + 1, y1, "w")
    rods(a, x0 - 2, x1 + 2, y0)
    rods(a, x0 - 2, x1 + 2, y1)


def pole(a, x, y0, y1, tip="Y"):
    a.rect(x - 1, y0, x + 1, y1, "U")
    a.poly([(x - 2, y0), (x, y0 - 5), (x + 2, y0)], tip)


def cloth(a, x, y0, y1, w, c, tails=True):
    """A banner hanging from a pole at x, flying to the right."""
    pts = [(x + 2, y0), (x + 2 + w, y0 + 2), (x + 2 + w, y1)]
    if tails:
        pts += [(x + 2 + w * 2 // 3, y1 - 4), (x + 2 + w // 3, y1)]
    pts += [(x + 2, y1 - 2)]
    a.poly(pts, c)
    a.line([(x + 3, y0 + 1), (x + 2 + w, y0 + 3)], "w")


def cloud(a, puffs, c="d", hi="G"):
    for x, y, r in puffs:
        a.circ(x, y, r, c)
    for x, y, r in puffs[:2]:
        a.circ(x - 1, y - 2, max(1, r - 4), hi)


def leaf(a, x, y, s, c="l"):
    a.ell(x, y, s, s // 2 + 1, c)
    a.line([(x - s + 1, y), (x + s - 1, y)], "n")


# MARK: Alchemy

def thunderfire_pill():
    a = Art(WIDE2)
    a.ell(32, 16, 26, 11, "R")
    a.d.pieslice((6, 5, 58, 27), 90, 270, fill=(217, 71, 61, 255))
    a.d.pieslice((6, 5, 58, 27), 270, 450, fill=(164, 107, 226, 255))
    a.ell(22, 12, 8, 3, "o"); a.ell(42, 12, 8, 3, "c")
    bolt(a, [(32, 5), (29, 12), (35, 18), (31, 27)])
    flame(a, 8, 10, 4); flame(a, 14, 6, 3)
    a.line([(56, 8), (61, 4)], "y"); a.line([(58, 20), (63, 24)], "y")
    return a


def spirit_spring_pill():
    a = Art(TALL2)
    a.poly([(4, 50), (28, 50), (24, 62), (8, 62)], "u")
    for x in range(6, 28, 4):
        a.line([(x, 50), (x + 2, 62)], "U")
    a.ell(16, 48, 12, 4, "c"); a.ell(16, 47, 9, 2, "b")
    for x, y in ((10, 42), (16, 38), (22, 42)):
        a.circ(x, y, 1, "c")
    pill(a, 16, 22, 9, "l", dark="n")
    leaf(a, 6, 14, 5); leaf(a, 26, 28, 5)
    a.line([(16, 32), (16, 44)], "c")
    return a


def nine_heavens_thunder_pill():
    a = Art(L3)
    bolt(a, [(18, 40), (12, 26), (20, 18), (14, 2)], 3)
    bolt(a, [(26, 46), (40, 40), (46, 50), (62, 44)], 3)
    pill(a, 16, 46, 12, "p", dark="P")
    a.circ(16, 46, 5, "r"); a.circ(15, 45, 2, "o")
    for i in range(9):
        t = math.radians(i * 40)
        a.px(16 + round(14 * math.cos(t)), 46 + round(14 * math.sin(t)), "y")
    return a


def heaven_fire_cauldron():
    a = Art(B6)
    for x in (14, 50):
        a.poly([(x - 4, 70), (x + 4, 70), (x + 2, 94), (x - 2, 94)], "U")
    a.ell(32, 58, 28, 20, "u"); a.ell(32, 54, 26, 16, "Y"); a.ell(32, 50, 22, 8, "u")
    a.rect(2, 44, 62, 48, "U"); a.rect(0, 40, 6, 48, "Y"); a.rect(58, 40, 64, 48, "Y")
    for x in (20, 32, 44):
        a.line([(x, 58), (x + 4, 66)], "R", 2)
    flame(a, 32, 94, 9); flame(a, 18, 94, 5); flame(a, 46, 94, 5)
    a.poly([(10, 40), (32, 24), (54, 40)], "u")
    pill(a, 32, 16, 9, "p", dark="P")
    bolt(a, [(26, 10), (20, 4)], 1); bolt(a, [(38, 10), (46, 2)], 1)
    cloud(a, [(12, 28, 6), (54, 30, 6)], "G", "w")
    return a


def rebirth_elixir():
    a = Art(SQ)
    a.ell(32, 40, 22, 20, "N"); a.ell(31, 39, 20, 18, "n")
    a.rect(26, 10, 38, 22, "n"); a.rect(24, 8, 40, 11, "Y")
    for r in range(4, 18, 3):
        a.d.arc((32 - r, 40 - r, 32 + r, 40 + r), 0, 300, fill=(227, 196, 147, 255), width=1)
    a.line([(32, 8), (30, 2)], "n", 2)
    leaf(a, 24, 4, 6); leaf(a, 40, 4, 6)
    pill(a, 32, 40, 5, "l")
    for x, y in ((12, 52), (54, 54), (50, 24)):
        a.circ(x, y, 2, "c")
    return a


def foundation_pill():
    a = Art(TALL2)
    a.rect(4, 52, 28, 62, "G"); a.rect(4, 52, 28, 54, "g")
    a.rect(8, 42, 24, 52, "t"); a.rect(8, 42, 24, 44, "w")
    pill(a, 16, 32, 9, "l", dark="n")
    pill(a, 16, 13, 7, "l", dark="n")
    a.line([(16, 20), (16, 24)], "Y", 2)
    return a


def toad_venom_pill():
    a = Art(WIDE2)
    a.ell(16, 20, 14, 10, "n"); a.ell(16, 22, 10, 7, "l")
    a.circ(8, 10, 4, "n"); a.circ(20, 10, 4, "n")
    a.circ(8, 10, 2, "y"); a.circ(20, 10, 2, "y")
    a.line([(26, 18), (48, 16)], "m", 3)
    pill(a, 52, 16, 8, "b", dark="B")
    a.circ(52, 26, 2, "l"); a.circ(56, 29, 1, "l")
    return a


def bone_forging_pill():
    a = Art(TALL2)
    for y in (6, 58):
        a.circ(10, y, 6, "w"); a.circ(22, y, 6, "w")
    a.rect(11, 6, 21, 58, "w")
    a.line([(13, 10), (13, 54)], "g")
    for x, y in ((14, 20), (18, 28), (15, 38), (19, 46)):
        a.px(x, y, "u"); a.px(x + 1, y, "U")
    pill(a, 16, 32, 6, "g", dark="G")
    return a


def golden_body_pill():
    a = Art(TALL2)
    a.ell(16, 56, 14, 6, "G")
    a.poly([(4, 54), (16, 26), (28, 54)], "Y")
    a.circ(16, 18, 7, "Y"); a.circ(15, 17, 5, "y")
    a.line([(8, 44), (24, 44)], "y")
    pill(a, 16, 40, 5, "y", dark="o")
    a.d.arc((2, 4, 30, 32), 200, 340, fill=(247, 209, 78, 255), width=2)
    return a


def hundred_venom_gu():
    a = Art(L3)
    pts = [(16, 4), (14, 16), (18, 28), (14, 40), (22, 50), (36, 50), (48, 46), (58, 50)]
    for i, (x, y) in enumerate(pts):
        a.circ(x, y, 5, "B" if i % 2 else "b")
        a.line([(x - 7, y + 2), (x - 3, y)], "d"); a.line([(x + 3, y), (x + 7, y + 2)], "d")
    a.circ(16, 4, 5, "p")
    a.poly([(12, 2), (8, -2), (12, 6)], "P"); a.poly([(20, 2), (24, -2), (20, 6)], "P")
    a.circ(14, 3, 1, "y"); a.circ(18, 3, 1, "y")
    a.circ(60, 52, 3, "l")
    return a


def jade_viper():
    a = Art(WIDE3)
    pts = [(4, 22), (16, 12), (30, 22), (44, 12), (58, 20), (72, 14)]
    for p0, p1 in zip(pts, pts[1:]):
        a.line([p0, p1], "N", 9)
        a.line([p0, p1], "n", 6)
    for x, y in pts[1:-1]:
        a.line([(x - 1, y - 4), (x + 1, y + 4)], "N", 2)
    a.ell(82, 14, 10, 7, "n"); a.circ(84, 11, 2, "y")
    a.line([(90, 18), (94, 22)], "w"); a.line([(88, 19), (90, 25)], "w")
    for dx, dy in ((-3, -6), (0, -8), (3, -6)):
        a.circ(78 + dx, 7 + dy // 2, 3, "p")
    a.circ(78, 5, 1, "y")
    return a


def diamond_body_pill():
    a = Art(L3)
    a.poly([(6, 56), (8, 20), (16, 8), (24, 20), (26, 56)], "Y")
    a.rect(4, 54, 28, 58, "Y"); a.rect(14, 2, 18, 8, "U")
    a.line([(10, 22), (10, 52)], "y")
    a.poly([(16, 42), (22, 48), (16, 58), (10, 48)], "c")
    a.line([(16, 42), (16, 58)], "w")
    a.rect(36, 48, 58, 52, "u"); a.ell(56, 50, 5, 6, "U")
    for r in (10, 16):
        a.d.arc((16 - r, 30 - r, 16 + r, 30 + r), 300, 360, fill=(247, 209, 78, 255), width=1)
    return a


def pill_refining_codex():
    a = Art(TALL3)
    scroll_v(a, 5, 6, 26, 90)
    a.circ(16, 24, 7, "G"); a.circ(16, 24, 5, "u")
    for i in range(3):
        pill(a, 11 + i * 5, 40, 2, "rlb"[i])
    for y in range(50, 80, 6):
        a.line([(9, y), (23, y)], "d")
    leaf(a, 24, 30, 6, "l"); leaf(a, 6, 70, 5, "n"); leaf(a, 26, 84, 5, "l")
    return a


def vermilion_cinnabar_pill():
    a = Art(WIDE2)
    for i in range(5):
        x = 8 + i * 7
        a.poly([(x, 16), (x + 6, 10 + i), (x + 8, 16), (x + 6, 22 - i)], "r" if i % 2 else "o")
    pill(a, 48, 16, 11, "r", dark="R")
    a.d.arc((36, 4, 60, 28), 200, 520, fill=(247, 209, 78, 255), width=1)
    a.circ(48, 16, 3, "y")
    return a


# MARK: Mage

def steam_burst_scroll():
    a = Art(TALL2)
    scroll_v(a, 6, 4, 26, 60)
    a.rect(8, 6, 26, 30, "r"); a.rect(8, 34, 26, 58, "b")
    flame(a, 17, 24, 5)
    a.poly([(12, 52), (17, 40), (22, 52)], "c")
    cloud(a, [(12, 32, 6), (22, 32, 6), (17, 30, 7)], "w", "c")
    return a


def tempest_scroll():
    a = Art(TALL3)
    for i, y in enumerate(range(8, 84, 8)):
        w = 26 - i * 2
        a.ell(16, y, w // 2 + 1, 4, "t" if i % 2 else "w")
        a.line([(16 - w // 2, y), (16 + w // 2, y + 1)], "u")
    rods(a, 2, 30, 4)
    bolt(a, [(26, 18), (20, 30), (26, 34), (18, 50)])
    a.line([(4, 60), (10, 64)], "c"); a.line([(24, 70), (30, 66)], "c")
    a.circ(16, 90, 3, "u")
    return a


def starfall_scripture():
    a = Art(B6)
    a.poly([(2, 60), (32, 66), (62, 60), (62, 92), (32, 96), (2, 92)], "U")
    a.poly([(4, 58), (31, 64), (31, 92), (4, 88)], "w")
    a.poly([(33, 64), (60, 58), (60, 88), (33, 92)], "t")
    for y in range(68, 86, 5):
        a.line([(8, y), (27, y + 2)], "d"); a.line([(37, y + 2), (56, y)], "d")
    a.line([(32, 62), (14, 22)], "o", 6); a.line([(32, 62), (14, 22)], "y", 2)
    pill(a, 12, 18, 9, "r", dark="R"); a.circ(10, 16, 3, "y")
    for x, y in ((44, 10), (54, 26), (40, 34), (56, 46), (26, 6)):
        a.line([(x - 2, y), (x + 2, y)], "y"); a.line([(x, y - 2), (x, y + 2)], "y")
    a.d.arc((34, 14, 62, 42), 0, 270, fill=(147, 226, 242, 255), width=2)
    return a


def twin_flame_scroll():
    a = Art(WIDE2)
    a.rect(6, 6, 58, 26, "t"); a.rect(6, 6, 58, 7, "w")
    for x in (4, 60):
        a.rect(x - 2, 2, x + 2, 30, "U")
    for x in (20, 44):
        a.circ(x, 17, 7, "r"); a.circ(x, 18, 4, "o"); a.circ(x, 19, 2, "y")
    flame(a, 4, 2, 3); flame(a, 60, 2, 3)
    return a


def mirror_ward_scroll():
    a = Art(TALL2)
    scroll_v(a, 5, 4, 27, 60)
    a.ell(16, 30, 9, 17, "Y"); a.ell(16, 30, 7, 15, "c")
    a.line([(12, 20), (12, 38)], "w", 2)
    for r in (3, 6):
        a.d.ellipse((16 - r, 40 - r // 2, 16 + r, 40 + r // 2), outline=(79, 140, 224, 255))
    return a


def lotus_sutra():
    a = Art(TALL2)
    scroll_v(a, 6, 26, 26, 60)
    for y in range(32, 56, 5):
        a.line([(9, y), (23, y)], "n")
    a.circ(12, 58, 1, "n"); a.circ(20, 62, 1, "n")
    for dx, h in ((-8, 10), (8, 10), (-4, 14), (4, 14), (0, 18)):
        a.poly([(16 + dx - 4, 24), (16 + dx, 24 - h), (16 + dx + 4, 24)], "m")
    a.circ(16, 22, 3, "y")
    a.ell(6, 26, 5, 2, "n"); a.ell(26, 26, 5, 2, "n")
    return a


def steel_crane():
    a = Art(WIDE2)
    a.poly([(4, 20), (26, 16), (34, 24), (22, 26)], "G")
    a.poly([(20, 18), (40, 2), (40, 18)], "g")
    a.poly([(40, 18), (62, 6), (48, 20)], "w")
    a.poly([(30, 20), (44, 22), (52, 28), (36, 28)], "G")
    a.line([(4, 20), (2, 14)], "G", 2)
    a.line([(40, 3), (62, 7)], "c")
    a.line([(52, 28), (58, 30)], "G", 2)
    return a


def resonance_focus():
    a = Art(TALL2)
    a.ell(16, 58, 12, 4, "U")
    a.rect(8, 42, 24, 56, "t"); a.rect(6, 42, 26, 44, "U"); a.rect(6, 54, 26, 56, "U")
    a.poly([(10, 42), (16, 34), (22, 42)], "Y")
    a.circ(16, 22, 10, "c"); a.circ(14, 19, 4, "w"); a.circ(18, 25, 3, "b")
    for r in (13, 15):
        a.d.arc((16 - r, 22 - r, 16 + r, 22 + r), 300, 60, fill=(164, 107, 226, 255), width=1)
        a.d.arc((16 - r, 22 - r, 16 + r, 22 + r), 120, 240, fill=(164, 107, 226, 255), width=1)
    return a


def celestial_orrery():
    a = Art(L3)
    scroll_v(a, 6, 4, 26, 24, "B")
    for x, y in ((10, 10), (18, 14), (22, 8), (14, 20)):
        a.px(x, y, "y")
    a.line([(10, 10), (18, 14), (22, 8)], "c")
    a.rect(14, 56, 18, 62, "Y"); a.ell(16, 62, 8, 2, "Y")
    a.d.ellipse((4, 32, 28, 56), outline=(196, 147, 44, 255), width=2)
    a.d.ellipse((4, 40, 28, 48), outline=(196, 147, 44, 255), width=2)
    a.circ(16, 44, 5, "c")
    a.line([(26, 44), (52, 44)], "Y", 2)
    a.circ(54, 44, 6, "p"); a.d.ellipse((46, 42, 62, 46), outline=(247, 209, 78, 255))
    a.circ(40, 56, 3, "r")
    return a


def frostfire_scroll():
    a = Art(L3)
    # One scroll hung from its top rod, unrolled down and out across the floor.
    a.rect(8, 6, 24, 60, "t"); a.rect(8, 46, 56, 60, "t")
    a.rect(8, 6, 9, 60, "w"); a.rect(8, 59, 56, 60, "u")
    a.line([(8, 60), (24, 46)], "u")  # the crease where it turns the corner
    a.rect(4, 3, 28, 7, "U"); a.rect(2, 3, 4, 7, "Y"); a.rect(28, 3, 30, 7, "Y")
    a.rect(56, 42, 60, 63, "U"); a.rect(56, 40, 60, 42, "Y")
    # The twin flames painted on it: the first burns, the second freezes on the way down.
    a.circ(16, 18, 6, "r"); a.circ(16, 19, 3, "y"); flame(a, 16, 13, 3)
    a.circ(16, 34, 5, "o"); a.d.pieslice((11, 29, 21, 39), 0, 180, fill=(147, 226, 242, 255)); a.circ(16, 34, 2, "w")
    for x in (22, 28, 34):  # frost creeping along the paper
        a.line([(x, 50), (x + 3, 56)], "c"); a.line([(x + 3, 50), (x, 56)], "c")
    # where the paper ends, the flame has frozen into a Frost Lotus
    for dx, h in ((-9, 9), (9, 9), (-5, 14), (5, 14), (0, 18)):
        a.poly([(46 + dx - 4, 54), (46 + dx, 54 - h), (46 + dx + 4, 54)], "c" if abs(dx) == 5 else "w")
    a.ell(46, 54, 10, 3, "b"); a.circ(46, 48, 2, "o")
    return a


def sanctum_scroll():
    a = Art(T4)
    a.poly([(2, 22), (48, 2), (94, 22), (82, 28), (14, 28)], "R")
    a.line([(2, 22), (48, 2), (94, 22)], "Y", 2)
    a.rect(14, 26, 82, 30, "t")
    a.rect(34, 30, 62, 62, "t"); a.rect(34, 30, 35, 62, "w")
    a.rect(40, 36, 56, 62, "U")
    a.ell(48, 44, 5, 6, "c"); a.line([(46, 40), (46, 48)], "w")
    for dx in (-6, 0, 6):
        a.poly([(48 + dx - 3, 34), (48 + dx, 28), (48 + dx + 3, 34)], "m")
    a.rect(30, 58, 66, 62, "U")
    return a


def heaven_thunder_bell():
    a = Art(L3)
    a.rect(14, 2, 18, 8, "U")
    a.poly([(6, 50), (8, 18), (16, 8), (24, 18), (26, 50)], "Y")
    a.rect(4, 48, 28, 52, "Y")
    a.line([(10, 22), (10, 46)], "y")
    for y in (26, 36):
        a.line([(8, y), (24, y)], "u")
    a.circ(16, 56, 3, "u")
    bolt(a, [(28, 50), (36, 42), (40, 52), (50, 44), (54, 56), (62, 48)])
    for r in (8, 13):
        a.d.arc((16 - r - 12, 30 - r, 16 + r - 12, 30 + r), 150, 210, fill=(247, 209, 78, 255))
    return a


def thunder_crane():
    a = Art(WIDE3)
    cloud(a, [(48, 18, 9), (38, 16, 7), (58, 16, 7)], "d", "G")
    a.poly([(40, 14), (4, 2), (16, 14), (2, 20), (36, 20)], "P")
    a.poly([(56, 14), (92, 2), (80, 14), (94, 20), (60, 20)], "P")
    a.line([(38, 14), (6, 3)], "p", 2); a.line([(58, 14), (90, 3)], "p", 2)
    for x in (10, 22, 74, 86):
        bolt(a, [(x, 8), (x - 2, 14), (x + 2, 16)], 1)
    a.line([(48, 12), (52, 4)], "d", 3); a.poly([(52, 4), (60, 6), (52, 8)], "Y")
    a.circ(51, 5, 1, "y")
    a.line([(48, 26), (44, 31)], "d", 2); a.line([(50, 26), (54, 31)], "d", 2)
    return a


def falling_star_scroll():
    a = Art(P5)
    scroll_v(a, 6, 60, 26, 92)
    for y in (66, 72, 78, 84):
        a.line([(9, y), (23, y)], "d")
    a.poly([(10, 60), (30, 36), (40, 44), (22, 62)], "o")
    a.poly([(14, 60), (32, 40), (36, 44), (20, 60)], "y")
    a.circ(40, 26, 18, "R"); a.circ(38, 24, 15, "r"); a.circ(36, 22, 9, "o")
    a.circ(40, 26, 6, "c"); a.circ(38, 24, 2, "w")
    for x, y in ((8, 8), (60, 52), (12, 30)):
        a.line([(x - 2, y), (x + 2, y)], "y"); a.line([(x, y - 2), (x, y + 2)], "y")
    return a


# MARK: Formation

def generals_standard():
    a = Art(TALL2)
    pole(a, 6, 6, 62)
    cloth(a, 6, 6, 50, 22, "R")
    a.rect(10, 12, 26, 24, "r"); a.poly([(12, 18), (22, 14), (22, 22)], "y")
    a.rect(10, 28, 26, 42, "u")
    for x in (10, 16, 22):
        a.rect(x, 26, x + 3, 28, "u")
    a.line([(10, 35), (26, 35)], "U")
    return a


def marshals_standard():
    a = Art(TALL3)
    pole(a, 6, 14, 94)
    cloth(a, 6, 18, 74, 22, "B")
    a.circ(17, 40, 8, "o"); a.circ(17, 42, 5, "y")
    for dx in (-4, 0, 4):
        a.line([(17 + dx, 34), (17 + dx, 38)], "d")
    a.circ(14, 40, 1, "d"); a.circ(20, 40, 1, "d")
    a.circ(6, 8, 6, "o"); a.poly([(1, 4), (3, -1), (5, 3)], "o"); a.poly([(7, 3), (9, -1), (11, 4)], "o")
    a.circ(4, 8, 1, "d"); a.circ(8, 8, 1, "d"); a.line([(4, 11), (8, 11)], "d")
    return a


def heavenly_gate_banner():
    a = Art(B6)
    for x in (6, 58):
        pole(a, x, 18, 94, "y")
    a.poly([(8, 24), (31, 26), (31, 84), (8, 80)], "R")
    a.poly([(33, 26), (56, 24), (56, 80), (33, 84)], "R")
    for y in (36, 52, 68):
        a.line([(10, y), (30, y + 1)], "Y"); a.line([(34, y + 1), (54, y)], "Y")
    a.rect(2, 14, 62, 20, "U"); a.poly([(0, 14), (32, 6), (64, 14)], "R")
    a.circ(32, 50, 9, "Y")
    for i, c in enumerate("rnyub"):
        t = math.radians(i * 72 - 90)
        a.circ(32 + round(5 * math.cos(t)), 50 + round(5 * math.sin(t)), 2, c)
    for i in range(4):
        a.rect(20 + i * 3, 84 + i * 3, 44 - i * 3, 86 + i * 3, "g")
    return a


def gale_banner():
    a = Art(TALL2)
    pole(a, 5, 6, 62)
    a.poly([(7, 6), (32, 4), (24, 10), (32, 14), (7, 16)], "p")
    a.poly([(7, 18), (30, 20), (22, 24), (32, 30), (7, 28)], "P")
    for y in (36, 44, 52):
        a.line([(12, y), (28, y - 2)], "c")
    a.line([(8, 11), (28, 7)], "y")
    return a


def beacon_banner():
    a = Art(TALL2)
    pole(a, 6, 18, 62)
    a.poly([(2, 16), (10, 16), (8, 22), (4, 22)], "d")
    flame(a, 6, 16, 6)
    cloth(a, 6, 24, 54, 22, "o")
    a.circ(17, 38, 6, "r"); a.circ(17, 38, 3, "y")
    for x, y in ((24, 6), (28, 14), (20, 2)):
        a.circ(x, y, 1, "t")
    return a


def sanctuary_flag():
    a = Art(TALL2)
    pole(a, 6, 6, 58)
    cloth(a, 6, 6, 46, 22, "n")
    a.rect(11, 14, 25, 28, "u")
    for x in (11, 17, 23):
        a.rect(x, 12, x + 2, 14, "u")
    leaf(a, 18, 22, 5, "l")
    leaf(a, 12, 58, 5, "l"); leaf(a, 2, 60, 4, "n")
    return a


def bronze_lion():
    a = Art(L3)
    a.poly([(4, 62), (6, 36), (16, 30), (26, 36), (28, 62)], "Y")  # seated body
    a.rect(6, 52, 12, 62, "u"); a.rect(20, 52, 26, 62, "u")  # forelegs
    a.line([(9, 40), (9, 50)], "y")
    for i in range(10):  # curled mane
        t = math.radians(i * 36)
        a.circ(16 + round(11 * math.cos(t)), 18 + round(11 * math.sin(t)), 4, "u")
    a.circ(16, 18, 9, "Y")
    a.circ(12, 15, 2, "d"); a.circ(20, 15, 2, "d"); a.ell(16, 21, 4, 2, "u"); a.rect(13, 24, 19, 25, "R")
    a.ell(32, 52, 7, 4, "u")  # paw reaching onto the gong
    a.circ(48, 46, 12, "u"); a.circ(48, 46, 9, "Y"); a.circ(48, 46, 3, "u")
    a.d.arc((34, 32, 62, 60), 300, 60, fill=(247, 209, 78, 255))
    return a


def steel_command_flag():
    a = Art(TALL2)
    a.rect(5, 14, 7, 62, "U")
    a.poly([(2, 14), (6, 0), (10, 14)], "g"); a.line([(6, 2), (6, 13)], "w")
    a.poly([(8, 16), (30, 14), (24, 24), (30, 34), (8, 32)], "R")
    a.line([(9, 17), (29, 15)], "w")
    a.line([(24, 24), (30, 34)], "g", 2)
    a.poly([(12, 22), (20, 20), (20, 28)], "y")
    return a


def lightning_array_core():
    a = Art(WIDE2)
    a.ell(18, 18, 16, 12, "u"); a.ell(18, 17, 13, 9, "t")
    for r in (4, 8):
        a.d.ellipse((18 - r, 17 - r * 3 // 4, 18 + r, 17 + r * 3 // 4), outline=(156, 107, 59, 255))
    a.rect(17, 0, 19, 17, "U")
    a.poly([(20, 1), (44, 4), (38, 9), (50, 12), (20, 14)], "p")
    bolt(a, [(34, 18), (42, 22), (48, 18), (58, 26)], 1)
    a.d.arc((2, 4, 34, 32), 200, 340, fill=(247, 209, 78, 255), width=2)
    return a


def storm_banner():
    a = Art(R3)
    # The flag stands in the left column; its thundercloud hangs beside its top.
    pole(a, 6, 10, 62)
    a.poly([(8, 12), (28, 14), (28, 38), (19, 33), (8, 40)], "P")  # the Thunder Flag's cloth
    a.line([(9, 13), (27, 15)], "p")
    a.d.arc((12, 18, 24, 30), 0, 300, fill=(147, 226, 242, 255), width=2)  # the Gale Banner's spiral
    a.circ(18, 24, 1, "c")
    cloud(a, [(44, 12, 8), (54, 14, 7), (38, 18, 6), (50, 20, 7), (58, 21, 5)], "d", "G")
    bolt(a, [(36, 14), (28, 8), (22, 10), (8, 4)], 1)  # the cloud strikes the flag's finial
    bolt(a, [(48, 22), (44, 25), (50, 26), (46, 29)], 1)
    for y, x0 in ((26, 34), (30, 54)):  # the gale off its underside
        a.line([(x0, y), (x0 + 8, y)], "c")
    return a
def guardian_qilin():
    a = Art(L4)
    # A qilin sitting like a guardian statue: head high, haunch low, tail out behind.
    a.ell(36, 80, 16, 11, "n")                      # haunch
    a.poly([(8, 40), (24, 38), (40, 72), (20, 86)], "n")  # back and chest
    a.ell(16, 50, 10, 14, "n")                      # chest
    a.ell(14, 54, 5, 10, "t")                       # gold belly scales
    for y in range(46, 62, 4):
        a.line([(10, y), (18, y)], "Y")
    a.rect(8, 60, 12, 90, "N"); a.rect(16, 62, 20, 90, "N")  # forelegs
    a.rect(7, 90, 13, 94, "k"); a.rect(15, 90, 21, 94, "k")  # hooves
    flame(a, 10, 96, 3); flame(a, 18, 96, 3)
    a.ell(40, 90, 8, 4, "N"); a.rect(44, 89, 50, 94, "k")      # folded hind leg
    for x, y in ((28, 74), (36, 70), (44, 76), (32, 82), (40, 84), (24, 62)):
        a.circ(x, y, 2, "N")                        # scales
    # the War Banner, draped over its back like a saddle cloth
    a.poly([(18, 60), (30, 54), (42, 70), (30, 78)], "r")
    a.line([(18, 60), (30, 78)], "y", 1); a.line([(30, 54), (42, 70)], "y", 1)
    a.line([(30, 78), (30, 86)], "y", 1); a.circ(30, 87, 2, "R")
    # neck, head with its single antler, and a flame mane down the back of the neck
    a.poly([(8, 30), (22, 26), (26, 44), (8, 44)], "n")
    a.poly([(20, 8), (30, 14), (26, 20), (31, 26), (26, 32), (30, 40), (22, 46), (18, 26)], "r")
    a.poly([(21, 14), (26, 18), (23, 24), (27, 30), (23, 36), (25, 40), (20, 40), (19, 22)], "o")
    a.ell(14, 22, 9, 8, "n"); a.ell(6, 26, 5, 4, "l")  # head and snout
    a.poly([(16, 14), (20, 2), (22, 4), (19, 15)], "Y")  # antler
    a.circ(12, 19, 2, "y"); a.px(12, 19, "k")
    a.line([(2, 28), (8, 29)], "N"); a.line([(4, 30), (0, 36)], "y")  # whisker
    # flame tail sweeping out behind
    a.poly([(46, 84), (54, 70), (58, 76), (63, 66), (63, 84), (56, 90)], "r")
    a.poly([(48, 84), (55, 76), (58, 80), (61, 74), (61, 84), (55, 87)], "o")
    a.poly([(52, 84), (57, 80), (60, 84), (56, 86)], "y")
    return a


def mountain_ward_flag():
    a = Art(L3)
    a.circ(46, 32, 10, "Y"); a.circ(46, 32, 6, "y")
    a.poly([(0, 64), (20, 36), (34, 50), (44, 40), (64, 64)], "u")
    a.poly([(20, 36), (14, 44), (20, 42), (26, 44)], "w")
    a.poly([(44, 40), (40, 46), (48, 46)], "w")
    pole(a, 20, 4, 38)
    cloth(a, 20, 4, 28, 10, "n", tails=False)
    return a


def landslide_talisman():
    a = Art(TALL2)
    a.poly([(6, 2), (26, 2), (26, 40), (16, 46), (6, 40)], "t")
    a.circ(16, 14, 6, "Y"); a.circ(16, 14, 3, "u")
    a.line([(10, 26), (22, 26)], "r", 2); a.line([(16, 22), (16, 34)], "r", 2)
    for x, y, r in ((10, 50, 4), (20, 54, 5), (12, 60, 3), (24, 62, 3)):
        a.circ(x, y, r, "u")
    a.poly([(6, 40), (2, 62), (30, 62), (26, 40)], "U")
    return a


def wildfire_beacon():
    a = Art(T4)
    a.poly([(36, 62), (40, 28), (56, 28), (60, 62)], "G")
    for y in (36, 46, 56):
        a.line([(38, y), (58, y)], "d")
    a.rect(30, 24, 66, 30, "d")
    for x, s in ((8, 7), (20, 9), (34, 11), (48, 14), (62, 11), (76, 9), (88, 7)):
        flame(a, x, 26, s)
    cloth(a, 40, 34, 46, 8, "r", tails=False)
    return a


# MARK: shared Items

def greater_healing_pill():
    a = Art(TALL2)
    a.circ(16, 42, 13, "N"); a.circ(16, 42, 11, "n")
    a.circ(16, 18, 10, "N"); a.circ(16, 18, 8, "l")
    a.rect(12, 26, 20, 32, "n")
    a.circ(12, 14, 3, "w")
    a.rect(15, 37, 17, 47, "w"); a.rect(11, 41, 21, 43, "w")
    return a


def black_tortoise_shell():
    a = Art(P5)
    a.ell(32, 30, 28, 24, "N"); a.ell(32, 28, 24, 20, "n")
    for x, y in ((32, 28), (18, 22), (46, 22), (20, 38), (44, 38)):
        a.poly([(x - 6, y), (x - 3, y - 5), (x + 3, y - 5), (x + 6, y), (x + 3, y + 5), (x - 3, y + 5)], "N")
    pts = [(54, 40), (48, 56), (30, 58), (18, 62), (12, 74), (18, 84)]
    for p0, p1 in zip(pts, pts[1:]):
        a.line([p0, p1], "B", 6); a.line([p0, p1], "b", 3)
    a.ell(20, 86, 5, 4, "B"); a.circ(22, 85, 1, "y")
    a.ell(8, 70, 5, 7, "t"); a.circ(8, 61, 3, "t"); a.rect(6, 56, 10, 58, "R")
    return a


def jade_fortune_charm():
    a = Art(WIDE2)
    a.circ(18, 16, 14, "l"); a.circ(18, 16, 12, "n")
    a.rect(14, 12, 22, 20, "k")
    a.d.rectangle((14, 12, 22, 20), fill=(0, 0, 0, 0))
    for dx, dy in ((-8, 0), (8, 0), (0, -8), (0, 8)):
        a.rect(18 + dx - 1, 16 + dy - 1, 18 + dx + 1, 16 + dy + 1, "Y")
    a.line([(32, 16), (44, 16)], "r", 2)
    a.circ(46, 16, 3, "Y")
    a.poly([(46, 18), (40, 30), (52, 30)], "r")
    a.line([(46, 20), (46, 30)], "R")
    return a


ALCHEMY = [
    ("thunderfire_pill", thunderfire_pill, "line: a capsule", "One capsule, half fire, half thunder, a crackling seam where the two pills fused. Flames lick one end, sparks the other."),
    ("spirit_spring_pill", spirit_spring_pill, "line: pill over spring", "A jade-green pill floating over a little spring that wells up inside the Herb Basket's rim."),
    ("nine_heavens_thunder_pill", nine_heavens_thunder_pill, "L: it throws bolts up and out", "A thunder pill with a cinnabar-red core, ringed by nine sparks; two bolts leap out of it, one up, one sideways."),
    ("heaven_fire_cauldron", heaven_fire_cauldron, "block: a tripod cauldron", "A great bronze cauldron on its fire; the Nine Heavens Thunder Pill sits on the lid as its finial, crackling."),
    ("rebirth_elixir", rebirth_elixir, "block: a round flask", "A round green flask swirled with nine turns, a new sprout growing from the stopper; spring water beads on it."),
    ("foundation_pill", foundation_pill, "line: a stacked foundation", "Two Qi Condensing Pills set one on the other on a stone plinth, like the first course of a building."),
    ("toad_venom_pill", toad_venom_pill, "line: toad and tongue", "The Cauldron Toad, tongue stretched out with the Venom Pill stuck to its tip, dripping."),
    ("bone_forging_pill", bone_forging_pill, "line: a bone", "A pill forged into a white bone, crusted with whetstone grit, the pill set in its middle."),
    ("golden_body_pill", golden_body_pill, "line: a statuette", "A small gold statue of a cultivator in meditation; the Golden Core Pill is its belly, iron bones its base."),
    ("hundred_venom_gu", hundred_venom_gu, "L: the body bends", "A blue gu centipede crawling out of the venom pill, its head crowned with nightshade-purple mandibles."),
    ("jade_viper", jade_viper, "line: a snake", "A bamboo-green viper, its body jointed like bamboo, a nightshade flower on its head and fangs dripping."),
    ("diamond_body_pill", diamond_body_pill, "L: a bell and its striker", "A gold bell whose clapper is a diamond-faceted pill; its striker rests beside it. Bones that ring like bells."),
    ("pill_refining_codex", pill_refining_codex, "line: a scroll", "The Thousand Herbs Manual as a tall scroll with a cauldron diagram, pill recipes, and herbs pressed in its pages."),
    ("vermilion_cinnabar_pill", vermilion_cinnabar_pill, "line: a comet", "A red cinnabar pill flying like a comet, nine rings of fire trailing behind it."),
]

MAGE = [
    ("steam_burst_scroll", steam_burst_scroll, "line: a scroll", "One scroll, the top half fire, the bottom half ice; steam bursts out where they meet."),
    ("tempest_scroll", tempest_scroll, "line: a whirlwind", "A scroll unrolling into a whirlwind column of paper, with lightning inside and steam on the wind."),
    ("starfall_scripture", starfall_scripture, "block: an open book", "A great open book; a meteor tears out of its pages in a tempest swirl, trailing stars."),
    ("twin_flame_scroll", twin_flame_scroll, "line: an unrolled scroll", "One scroll unrolled sideways, two fireballs painted on it, both rods burning."),
    ("mirror_ward_scroll", mirror_ward_scroll, "line: a scroll", "A scroll whose paper is a bronze mirror; the Mana Spring ripples across its face."),
    ("lotus_sutra", lotus_sutra, "line: a scroll", "A Healing Sutra in wet green spirit ink; a pink lotus blooms out of its top rod."),
    ("steel_crane", steel_crane, "line: a crane in flight", "A paper crane folded from sheet steel, its wing edge honed to a glinting blade."),
    ("resonance_focus", resonance_focus, "line: orb on stand", "The Arcane Focus orb set on a stand made from a rolled Echo Scroll, humming in rings."),
    ("celestial_orrery", celestial_orrery, "L: the orbiting arm", "A small armillary sphere under the Star Chart; its arm swings out to a ringed planet beside it."),
    ("frostfire_scroll", frostfire_scroll, "L: unrolled onto the floor", "One scroll hung from its rod and unrolled down onto the floor. Of its twin flames, the first burns, the second freezes on the way down, and where the paper ends it has bloomed into a Frost Lotus."),
    ("sanctum_scroll", sanctum_scroll, "T: roof across, door down", "A little paper shrine: a wide red roof over a doorway with a mirror inside and lotus petals above."),
    ("heaven_thunder_bell", heaven_thunder_bell, "L: chain lightning", "A gold bell still ringing, chain lightning arcing off its rim and bouncing away to the side."),
    ("thunder_crane", thunder_crane, "line: wings spread", "A paper crane folded from a storm cloud, wings spread wide with lightning feathers and a hawk's beak."),
    ("falling_star_scroll", falling_star_scroll, "P: the star plus its scroll", "A burning star erupting from an unrolled scroll, the Arcane Focus lens glowing at its heart."),
]

FORMATION = [
    ("generals_standard", generals_standard, "line: a standard", "One banner: the Command Flag's red arrow on top, the Ward Flag's stone wall below."),
    ("marshals_standard", marshals_standard, "line: a tall standard", "A tall standard with a tiger's-head finial; the Tiger Banner's face roars on the cloth."),
    ("heavenly_gate_banner", heavenly_gate_banner, "block: a gate", "Two banners hung as the leaves of a gate under a red roof, the Five Element disc on the doors, stairs below."),
    ("gale_banner", gale_banner, "line: a standard", "Two Wind Pennants twisted into one banner that never hangs limp, streaming in its own wind."),
    ("beacon_banner", beacon_banner, "line: a standard", "A War Banner with the Signal Fire burning in a brazier at its top, sparks drifting up."),
    ("sanctuary_flag", sanctuary_flag, "line: a standard", "A green Healing Flag with the Ward Flag's wall stitched on it; leaves grow round the foot of the pole."),
    ("bronze_lion", bronze_lion, "L: the paw on the gong", "A Guardian Lion cast in bronze, one paw resting on the Bronze Gong beside it, still ringing."),
    ("steel_command_flag", steel_command_flag, "line: a standard", "A Command Flag with a whetted spear-blade for its tip and a blade-sharp edge on its cloth."),
    ("lightning_array_core", lightning_array_core, "line: disc and flag", "The Array Core disc with the Thunder Flag planted in it, lightning running round the rings."),
    ("storm_banner", storm_banner, "r: the thundercloud beside it", "The Thunder Flag with the Gale Banner's spiral on its cloth, and its own thundercloud hanging beside its top, striking the finial and blowing the gale out underneath. The footprint turns from L to r: the same 3 cells, rotated."),
    ("guardian_qilin", guardian_qilin, "L: seated, haunch and tail behind", "A green qilin sitting like a guardian lion statue, head high with one gold antler and a flame mane; the War Banner is draped over its back as a saddle cloth, and its flame tail streams out behind."),
    ("mountain_ward_flag", mountain_ward_flag, "L: the mountain at its foot", "A flag planted on a mountain that spreads out at its foot, the Earthshaker Gong rising behind it as a sun."),
    ("landslide_talisman", landslide_talisman, "line: a talisman", "A Mudslide Talisman stamped with the Gong's seal; mud and rocks slide off its foot."),
    ("wildfire_beacon", wildfire_beacon, "T: flames across, tower down", "A beacon tower crowned with a wall of flame; the Beacon Banner hangs on the tower."),
]

SHARED = [
    ("greater_healing_pill", greater_healing_pill, "line: a gourd", "Two Minor Healing Pills fused into one gourd-shaped pill with a white cross."),
    ("black_tortoise_shell", black_tortoise_shell, "P: the shell plus the serpent", "The Black Tortoise's shell with its serpent coiling down beside it; the Qi Gourd hangs from its tail."),
    ("jade_fortune_charm", jade_fortune_charm, "line: disc and tassel", "A jade bi disc with a coin's square hole, tied with a red cord and tassel."),
]


def sheet(title, concepts, out):
    items = {i["id"]: i for i in json.load(open("Content/items.json"))}
    recipes = {r["result"]: r for r in json.load(open("Content/recipes.json"))}
    CW, CH, COLS = 560, 380, 3
    rows = math.ceil(len(concepts) / COLS)
    img = Image.new("RGBA", (CW * COLS + 40, CH * rows + 110), (24, 22, 36, 255))
    d = ImageDraw.Draw(img)
    d.text((24, 22), title, font=font(30, True), fill=(247, 209, 78))
    d.text((24, 62), "Left: today. Right: concept, 32 px per cell shown at 64. Same footprints and cell counts.", font=font(18), fill=(200, 200, 210))
    for n, (iid, make, why, text) in enumerate(concepts):
        x0, y0 = 20 + (n % COLS) * CW, 100 + (n // COLS) * CH
        d.rounded_rectangle((x0 + 4, y0 + 4, x0 + CW - 8, y0 + CH - 8), 14, fill=(38, 35, 54, 255))
        it, rec = items[iid], recipes[iid]
        d.text((x0 + 20, y0 + 14), it["name"], font=font(22, True), fill=(246, 241, 230))
        sub = f"{items[rec['vessel']]['name']} + {items[rec['reagent']]['name']}  ·  T{it['tier']} {it['element']}"
        d.text((x0 + 20, y0 + 42), sub, font=font(15), fill=(170, 170, 185))
        cells = it["footprint"]
        now = grid(Image.open(f"Content/sheets/items/{iid}.png").convert("RGBA"), cells, 64)
        made = make()  # a concept may turn the footprint; it draws on its own cells
        art = made.done()
        art = grid(art.resize((art.width * 2, art.height * 2), Image.NEAREST), made.cells, 64)
        by = y0 + 70
        img.alpha_composite(now, (x0 + 20, by))
        d.text((x0 + 20 + now.width + 12, by + 40), "→", font=font(30, True), fill=(242, 140, 51))
        cx = x0 + 20 + now.width + 50
        img.alpha_composite(art, (cx, by))
        tx, ty = cx + art.width + 16, by
        tw = x0 + CW - 22 - tx
        if tw < 200:
            tx, tw, ty = x0 + 20, CW - 50, by + max(now.height, art.height) + 14
        d.text((tx, ty), why, font=font(15, True), fill=(147, 213, 102)); ty += 22
        for line in wrap(d, text, font(15), tw):
            d.text((tx, ty), line, font=font(15), fill=(230, 228, 236)); ty += 20
    img.convert("RGB").save(out)


def main(out_dir):
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    for name, title, concepts in (("alchemy", "Alchemy", ALCHEMY), ("mage", "Mage", MAGE),
                                  ("formation", "Formation", FORMATION), ("shared", "Shared", SHARED)):
        sheet(f"M47 step 4 concepts: {title} Evolved Items, one new object each", concepts,
              out / f"m47-{name}-evolved.png")
    print("wrote the concept sheets to", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/m47")
