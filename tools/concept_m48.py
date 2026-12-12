"""Concept sheets for the M48 Evolved Items made from the shared Items (GDD 14ac).

Usage: python3 tools/concept_m48.py docs/concept-art/m48   (needs Pillow)
Like tools/concept_evolved_others.py: each new Evolved Item as one new object at 32 pixels per cell,
next to today's temporary sprite. Concepts for sign-off, not game art: approved ones get Lantern drawings.
Footprints are the ones in Content/items.json.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from concept_evolved_sword import Art
from concept_evolved_others import (L3, P5, SQ, TALL2, TALL3, WIDE2, WIDE3, bolt, cloth, cloud, flame,
                                    leaf, pill, pole, rods, scroll_v, sheet)


def coin(a, x, y, r=6, c="y", dark="Y"):
    a.circ(x, y, r, dark)
    a.circ(x, y, r - 1, c)
    a.rect(x - r // 3, y - r // 3, x + r // 3, y + r // 3, "U")


def drop(a, x, y, r, c, hi="w"):
    a.poly([(x - r, y), (x, y - 2 * r), (x + r, y)], c)
    a.circ(x, y, r, c)
    a.px(x - r // 2, y - 1, hi)


def wave(a, x0, x1, y, c="c", h=3):
    pts = [(x, y + round(h * math.sin((x - x0) / 3))) for x in range(x0, x1 + 1)]
    a.line(pts, c, 2)


def vine_line(a, pts, c="n", leaves=True, lc="l"):
    a.line(pts, c, 2)
    if leaves:
        for i, (x, y) in enumerate(pts[1:-1]):
            leaf(a, x + (3 if i % 2 else -3), y, 4, lc)


def slash(a, x0, y0, x1, y1):
    a.line([(x0, y0), (x1, y1)], "w", 2)
    a.line([(x0 + 2, y0 + 2), (x1 + 2, y1 + 2)], "c")


def bird(a, x, y, body, wing, beak="o", s=1, flip=False, legs=2):
    """A perched bird facing right (left when flipped), centred on its body."""
    f = -1 if flip else 1
    a.poly([(x - f * 5 * s, y - s), (x - f * 15 * s, y - 5 * s), (x - f * 14 * s, y + 2 * s)], wing)
    a.ell(x, y, 8 * s, 5 * s, body)
    a.circ(x + f * 7 * s, y - 5 * s, 4 * s, body)
    a.poly([(x + f * 10 * s, y - 7 * s), (x + f * 15 * s, y - 5 * s), (x + f * 10 * s, y - 3 * s)], beak)
    a.px(x + f * 8 * s, y - 6 * s, "w")
    a.ell(x - f * s, y - s, 6 * s, 3 * s, wing)
    for i in range(legs):
        lx = x + (i - (legs - 1) / 2) * 3 * s
        a.line([(lx, y + 4 * s), (lx, y + 8 * s)], "Y")


# MARK: Sword

def mending_needle():
    a = Art(TALL2)
    a.line([(16, 4), (16, 58)], "g", 2)
    a.poly([(15, 58), (17, 58), (16, 63)], "w")
    a.ell(16, 6, 3, 4, "g"); a.ell(16, 6, 1, 2, "d")
    a.line([(17, 4), (24, 10), (20, 18), (26, 26), (22, 34)], "b", 1)
    pill(a, 16, 40, 6, "l", dark="n")
    a.line([(13, 40), (19, 40)], "w")
    return a


def ironhide_pike():
    a = Art(WIDE3)
    a.rect(2, 14, 66, 18, "U")
    for x in range(8, 64, 8):
        a.ell(x, 16, 4, 4, "u"); a.ell(x - 1, 15, 2, 2, "t")
    a.rect(66, 11, 70, 21, "Y")
    a.poly([(70, 12), (90, 16), (70, 20)], "g")
    a.poly([(70, 16), (94, 16), (70, 17)], "w")
    a.poly([(72, 8), (78, 12), (72, 12)], "G"); a.poly([(72, 24), (78, 20), (72, 20)], "G")
    return a


def tidal_glaive():
    a = Art(WIDE3)
    a.rect(2, 16, 64, 19, "U")
    a.rect(62, 13, 66, 22, "Y")
    a.poly([(66, 20), (66, 8), (78, 2), (92, 6), (86, 12), (94, 16), (84, 22)], "b")
    a.poly([(68, 18), (68, 10), (78, 5), (88, 7), (80, 12)], "c")
    a.line([(78, 3), (92, 6)], "w")
    for x in (72, 80, 88):
        a.circ(x, 24, 1, "c")
    a.line([(14, 19), (14, 23)], "Y")
    a.ell(14, 26, 3, 3, "t"); a.ell(14, 30, 4, 2, "t")
    return a


def shellback_greatsword():
    a = Art(P5)
    a.poly([(8, 36), (24, 36), (24, 86), (16, 95), (8, 86)], "g")
    a.line([(16, 36), (16, 92)], "w")
    a.ell(36, 30, 26, 22, "B"); a.ell(36, 28, 23, 19, "b")
    for x, y in ((28, 20), (44, 20), (36, 30), (26, 36), (46, 36)):
        a.poly([(x - 5, y), (x - 2, y - 5), (x + 3, y - 5), (x + 6, y), (x + 3, y + 5), (x - 2, y + 5)], "B")
    a.rect(13, 2, 19, 12, "U"); a.circ(16, 2, 3, "Y")
    a.line([(19, 6), (24, 10)], "c")
    return a


def coin_sword():
    a = Art(TALL3)
    a.rect(12, 6, 20, 24, "R")
    for y in range(8, 24, 4):
        a.line([(12, y), (20, y + 2)], "r")
    a.circ(16, 4, 4, "Y"); a.circ(16, 4, 2, "U")
    a.line([(18, 6), (26, 14)], "r"); a.poly([(24, 14), (30, 14), (29, 24), (25, 24)], "r")
    a.rect(2, 25, 30, 29, "Y"); a.rect(4, 26, 28, 28, "y")
    a.line([(16, 30), (16, 86)], "R", 2)
    for y in range(37, 86, 12):
        coin(a, 16, y, 7)
    a.poly([(11, 85), (21, 85), (16, 94)], "Y")
    return a


# MARK: Alchemy

def bellows_furnace():
    a = Art(P5)
    a.ell(32, 40, 26, 22, "U"); a.ell(32, 38, 23, 19, "u")
    a.rect(14, 4, 50, 14, "u"); a.rect(10, 12, 54, 16, "U")
    a.ell(32, 40, 10, 8, "R"); flame(a, 32, 46, 7)
    for y in (30, 38):
        slash(a, 40, y, 52, y - 6)
    a.poly([(6, 70), (26, 66), (26, 86), (6, 82)], "U")
    a.poly([(8, 72), (24, 69), (24, 83), (8, 80)], "t")
    a.rect(20, 60, 24, 70, "d")
    a.line([(4, 76), (0, 76)], "u", 2)
    return a


def jade_marrow_pill():
    a = Art(TALL2)
    a.ell(16, 12, 8, 10, "Y"); a.ell(16, 12, 5, 7, "k")
    a.line([(16, 20), (16, 28)], "Y", 2)
    a.poly([(8, 30), (24, 30), (22, 36), (10, 36)], "Y")
    pill(a, 16, 46, 12, "l", dark="n")
    a.line([(9, 46), (23, 46)], "w")
    for x in (9, 23):
        a.line([(x, 34), (x - 1 if x < 16 else x + 1, 40)], "Y", 2)
    return a


def blood_qi_pill():
    a = Art(TALL2)
    a.poly([(16, 4), (4, 36), (28, 36)], "R")
    a.circ(16, 42, 13, "R"); a.circ(15, 41, 11, "r")
    a.poly([(16, 10), (8, 34), (24, 34)], "r")
    a.circ(11, 36, 3, "m")
    a.line([(12, 44), (16, 48), (20, 44)], "w")
    return a


def copper_skin_pill():
    a = Art(WIDE2)
    a.ell(32, 16, 28, 12, "U")
    a.ell(32, 15, 26, 10, "u")
    a.rect(30, 4, 34, 28, "Y")
    a.ell(22, 11, 9, 3, "t")
    for x in (10, 20, 44, 54):
        a.circ(x, 20, 1, "Y")
    return a


def spirit_dew_pill():
    a = Art(TALL2)
    a.ell(16, 8, 7, 6, "t"); a.rect(13, 0, 19, 3, "u")
    a.poly([(10, 12), (22, 12), (20, 16), (12, 16)], "t")
    drop(a, 16, 26, 3, "c")
    a.ell(16, 54, 14, 5, "n"); a.ell(16, 53, 12, 3, "l")
    pill(a, 16, 44, 9, "b", dark="B")
    a.circ(19, 41, 2, "c")
    return a


def tortoise_longevity_elixir():
    a = Art(SQ)
    a.ell(32, 46, 24, 16, "B"); a.ell(32, 44, 22, 14, "b")
    a.rect(14, 54, 50, 60, "B")
    a.ell(32, 22, 22, 14, "n")
    for x, y in ((24, 18), (40, 18), (32, 26)):
        a.poly([(x - 4, y), (x - 2, y - 4), (x + 2, y - 4), (x + 4, y), (x + 2, y + 4), (x - 2, y + 4)], "N")
    a.circ(32, 8, 4, "y")
    a.circ(56, 34, 5, "n"); a.px(58, 33, "k")
    a.rect(26, 40, 38, 50, "w"); a.line([(32, 41), (32, 49)], "R"); a.line([(28, 45), (36, 45)], "R")
    return a


def spirit_herb_chest():
    a = Art(TALL3)
    a.rect(2, 16, 30, 94, "U"); a.rect(4, 18, 28, 92, "u")
    for y in range(22, 90, 14):
        a.rect(6, y, 26, y + 10, "t"); a.rect(14, y + 4, 18, y + 6, "Y")
    leaf(a, 8, 10, 5); leaf(a, 22, 8, 5); a.line([(16, 2), (16, 16)], "n", 2)
    coin(a, 16, 84, 5)
    return a


def withering_vine_pill():
    a = Art(L3)
    a.line([(12, 2), (8, 14), (16, 26), (10, 40)], "U", 2)
    a.line([(30, 50), (44, 42), (52, 52), (62, 46)], "U", 2)
    for x, y in ((8, 14), (16, 26), (44, 42), (52, 52)):
        a.ell(x + 3, y, 3, 2, "u")
    pill(a, 18, 48, 12, "p", dark="P")
    a.circ(18, 48, 4, "n")
    for x, y in ((12, 60), (26, 60)):
        drop(a, x, y, 2, "l")
    return a


def golden_crow_pill():
    a = Art(WIDE2)
    a.circ(42, 16, 13, "o"); a.circ(42, 16, 11, "y")
    a.circ(38, 12, 3, "w")
    for i in range(8):
        t = math.radians(i * 45)
        a.px(42 + round(15 * math.cos(t)), 16 + round(15 * math.sin(t)), "o")
    bird(a, 16, 16, "Y", "o", beak="R", legs=3)
    return a


def fox_pearl_pill():
    a = Art(WIDE2)
    a.poly([(14, 18), (2, 4), (8, 2), (18, 14)], "o"); a.circ(4, 4, 3, "w")
    a.ell(24, 19, 13, 7, "o"); a.ell(26, 23, 9, 3, "w")
    for x in (15, 20, 30, 35):
        a.rect(x, 24, x + 2, 30, "o"); a.rect(x, 29, x + 2, 30, "U")
    a.circ(40, 14, 7, "o")
    a.poly([(34, 10), (35, 1), (40, 8)], "o"); a.poly([(36, 8), (36, 4), (38, 8)], "R")
    a.poly([(40, 8), (45, 1), (46, 10)], "o"); a.poly([(42, 8), (44, 4), (44, 9)], "R")
    a.poly([(44, 11), (51, 13), (51, 15), (44, 18)], "o")
    a.poly([(44, 18), (51, 20), (46, 22)], "w")
    a.ell(41, 18, 4, 3, "w")
    a.rect(40, 11, 41, 12, "k")
    a.circ(55, 17, 8, "c", 90)
    pill(a, 55, 17, 6, "c", dark="b")
    a.px(53, 15, "w")
    a.poly([(48, 12), (55, 12), (51, 15)], "o"); a.rect(54, 11, 55, 12, "k")
    for x, y in ((60, 4), (61, 29)):
        flame(a, x, y + 2, 2); a.px(x, y, "c")
    return a


def thunderbird_pellet():
    a = Art(WIDE2)
    bolt(a, [(2, 16), (10, 12), (14, 20), (22, 14)])
    pill(a, 38, 16, 9, "p", dark="P")
    a.poly([(34, 10), (26, 0), (44, 8)], "y")
    a.poly([(34, 22), (26, 31), (44, 24)], "y")
    a.poly([(46, 12), (62, 16), (46, 20)], "y")
    a.px(44, 14, "k")
    return a


# MARK: Mage

def wind_and_thunder_scroll():
    a = Art(TALL3)
    scroll_v(a, 6, 8, 26, 88)
    bolt(a, [(18, 16), (12, 34), (20, 40), (13, 60)])
    for y in (48, 64, 76):
        a.line([(8, y), (14, y - 4), (20, y), (25, y - 3)], "b")
    slash(a, 4, 70, 28, 52)
    return a


def jade_slip():
    a = Art(TALL2)
    a.line([(16, 0), (16, 6)], "r", 2)
    for x in (6, 13, 20):
        a.rect(x, 6, x + 5, 56, "n"); a.rect(x + 1, 7, x + 4, 55, "l")
    a.line([(4, 14), (28, 14)], "Y"); a.line([(4, 48), (28, 48)], "Y")
    for y in range(20, 44, 6):
        for x in (8, 15, 22):
            a.rect(x, y, x + 1, y + 2, "N")
    a.poly([(12, 56), (20, 56), (18, 63), (14, 63)], "r")
    return a


def snow_lotus():
    a = Art(TALL2)
    a.line([(16, 30), (16, 62)], "n", 2)
    leaf(a, 10, 50, 6); leaf(a, 22, 42, 6)
    for x, y, r in ((8, 22, 7), (24, 22, 7), (16, 18, 8), (11, 12, 5), (21, 12, 5)):
        a.ell(x, y, r - 2, r, "w")
    a.ell(16, 24, 12, 4, "c")
    pill(a, 16, 18, 4, "l", dark="n")
    for x, y in ((4, 6), (28, 4), (26, 34), (6, 34)):
        a.px(x, y, "w"); a.px(x + 1, y, "c")
    return a


def iron_skin_sutra():
    a = Art(TALL2)
    a.rect(4, 4, 28, 60, "d"); a.rect(6, 6, 26, 58, "G")
    a.rect(6, 6, 7, 58, "g")
    for y in (12, 30, 50):
        a.rect(2, y, 30, y + 3, "U")
        a.circ(4, y + 1, 1, "Y"); a.circ(28, y + 1, 1, "Y")
    a.rect(11, 20, 21, 26, "u"); a.rect(11, 36, 21, 44, "u")
    return a


def frozen_dew_scroll():
    a = Art(TALL2)
    scroll_v(a, 6, 4, 26, 44, paper="c")
    for y in (12, 20, 28):
        a.line([(10, y), (22, y)], "b")
    for x, l in ((6, 12), (12, 8), (18, 14), (24, 9)):
        a.poly([(x - 2, 46), (x + 2, 46), (x, 46 + l)], "c")
        a.px(x, 46 + l + 2, "w")
    return a


def luo_shu_shell():
    a = Art(SQ)
    a.ell(32, 34, 28, 24, "B"); a.ell(32, 32, 26, 21, "b")
    for x in (2, 56):
        a.ell(x + 3, 46, 5, 4, "B")
    a.circ(32, 6, 5, "B")
    nums = [4, 9, 2, 3, 5, 7, 8, 1, 6]
    for i, n in enumerate(nums):
        cx, cy = 18 + (i % 3) * 14, 20 + (i // 3) * 12
        c = "w" if n % 2 else "k"
        for j in range(n):
            t = math.radians(j * 360 / n)
            r = 0 if n == 1 else 5
            x, y = cx + round(r * math.cos(t)), cy + round(r * math.sin(t))
            a.rect(x, y, x + 1, y + 1, c)
    return a


def divination_scroll():
    a = Art(TALL3)
    scroll_v(a, 6, 4, 26, 62)
    for i, y in enumerate(range(12, 54, 7)):
        if i % 2:
            a.rect(10, y, 14, y + 3, "k"); a.rect(18, y, 22, y + 3, "k")
        else:
            a.rect(10, y, 22, y + 3, "k")
    for x, y in ((8, 78), (24, 80), (16, 88)):
        coin(a, x, y, 6)
    return a


def evergreen_sutra():
    a = Art(TALL3)
    a.rect(7, 10, 25, 86, "t"); a.rect(7, 10, 8, 86, "w")
    for y in (10, 86):
        a.rect(3, y - 2, 29, y + 2, "n")
        for x in (8, 16, 24):
            a.px(x, y, "N")
    for y in range(20, 78, 8):
        a.line([(11, y), (21, y)], "N")
    vine_line(a, [(4, 6), (2, 30), (28, 46), (2, 64), (28, 80), (24, 94)])
    leaf(a, 6, 4, 4); leaf(a, 26, 4, 4)
    return a


def firebird_scroll():
    a = Art(WIDE2)
    a.rect(2, 10, 36, 26, "t")
    rods(a, 2, 2, 18); a.rect(0, 8, 4, 28, "U")
    for x in (10, 18, 26):
        a.line([(x, 14), (x, 22)], "u")
    a.poly([(24, 20), (34, 10), (44, 14), (40, 4), (52, 8), (62, 2), (56, 14), (48, 22), (36, 24)], "r")
    a.poly([(30, 20), (38, 14), (46, 16), (44, 20)], "o")
    a.circ(50, 10, 1, "y")
    flame(a, 16, 30, 3)
    return a


def paper_fox():
    a = Art(WIDE2)
    a.poly([(30, 26), (36, 10), (50, 10), (56, 26)], "w")
    a.poly([(50, 10), (52, 2), (56, 10)], "w"); a.poly([(54, 12), (60, 4), (62, 14)], "w")
    a.poly([(50, 10), (62, 14), (60, 22), (52, 18)], "t")
    a.px(56, 14, "k")
    a.line([(36, 10), (44, 26)], "g")
    for i, (x, y) in enumerate(((28, 14), (20, 8), (12, 4))):
        a.poly([(32, 20), (x - 6, y), (x, y - 2)], "w")
        flame(a, x - 6, y + 2, 3)
    a.rect(40, 16, 44, 22, "r")
    return a


# MARK: Formation

def cutting_wind_pennant():
    a = Art(TALL2)
    pole(a, 5, 6, 62)
    a.poly([(7, 4), (31, 10), (16, 18), (31, 30), (7, 34)], "c")
    a.poly([(7, 4), (31, 10), (10, 12)], "w")
    a.line([(8, 30), (28, 8)], "c", 3, 0)
    a.line([(4, 34), (30, 4)], "w")
    a.rect(10, 38, 20, 58, "y"); a.line([(13, 42), (17, 46), (13, 50), (17, 54)], "r")
    return a


def jade_array_disc():
    a = Art(WIDE2)
    a.circ(22, 16, 15, "n"); a.circ(22, 16, 13, "l")
    a.circ(22, 16, 5, "N")
    for i in range(8):
        t = math.radians(i * 45)
        x, y = 22 + round(10 * math.cos(t)), 16 + round(10 * math.sin(t))
        a.rect(x - 1, y - 1, x + 1, y + 1, "N")
    a.line([(37, 16), (50, 16)], "r", 2)
    a.poly([(50, 10), (58, 16), (50, 22)], "Y")
    a.poly([(56, 14), (63, 26), (55, 28)], "r")
    return a


def physicians_flag():
    a = Art(TALL2)
    pole(a, 5, 4, 62)
    cloth(a, 5, 4, 36, 22, "w", tails=False)
    a.rect(14, 12, 22, 28, "n"); a.rect(10, 16, 26, 24, "n")
    a.line([(26, 34), (26, 44)], "Y")
    pill(a, 26, 50, 5, "l", dark="n")
    return a


def iron_mane_lion():
    a = Art(L3)
    a.ell(16, 40, 13, 18, "G")
    for x, y in ((6, 10), (16, 6), (26, 10), (4, 22), (28, 22), (8, 32), (24, 32)):
        a.circ(x, y, 5, "d"); a.circ(x - 1, y - 1, 2, "g")
    a.ell(16, 20, 8, 9, "g")
    a.circ(13, 18, 1, "k"); a.circ(19, 18, 1, "k"); a.rect(13, 24, 19, 26, "R")
    a.rect(4, 58, 40, 63, "d")
    a.rect(24, 46, 36, 52, "G")
    pill(a, 46, 50, 10, "u", dark="U")
    a.line([(38, 50), (54, 50)], "Y")
    return a


def flood_banner():
    a = Art(TALL2)
    pole(a, 5, 4, 46)
    a.poly([(7, 4), (28, 6), (28, 34), (7, 32)], "B")
    for y in (12, 20, 28):
        wave(a, 9, 27, y, "c", 2)
    for x in (12, 20, 26):
        a.line([(x, 34), (x - 2, 46), (x + 1, 56)], "b", 2)
    a.ell(16, 60, 14, 3, "u"); a.ell(16, 59, 10, 2, "b")
    return a


def bixi_stone_tortoise():
    a = Art(SQ)
    a.ell(30, 46, 26, 14, "G"); a.ell(30, 44, 24, 11, "g")
    for x in (14, 30, 46):
        a.ell(x, 46, 6, 4, "G")
    a.circ(58, 46, 6, "G"); a.px(60, 44, "k")
    for x in (10, 48):
        a.ell(x, 58, 6, 4, "G")
    a.rect(20, 4, 40, 38, "d"); a.rect(22, 6, 38, 36, "G")
    a.ell(30, 6, 12, 4, "d")
    for y in range(12, 34, 5):
        a.line([(26, y), (34, y)], "d")
    return a


def treasury_flag():
    a = Art(TALL2)
    pole(a, 5, 4, 62)
    cloth(a, 5, 4, 30, 22, "y", tails=False)
    coin(a, 17, 16, 7, c="Y", dark="u")
    for x, y in ((12, 38), (20, 42), (28, 36)):
        a.line([(x, 30), (x, y - 4)], "r")
        coin(a, x, y, 4)
    return a


def creeping_vine_banner():
    a = Art(L3)
    pole(a, 6, 4, 60)
    cloth(a, 6, 4, 26, 20, "n")
    leaf(a, 16, 14, 5, "l")
    vine_line(a, [(6, 60), (8, 46), (4, 36), (8, 26)])
    vine_line(a, [(8, 60), (24, 54), (38, 60), (50, 50)])
    a.line([(52, 40), (52, 62)], "U")
    a.poly([(53, 40), (62, 44), (53, 48)], "l")
    return a


def ember_crow_banner():
    a = Art(TALL2)
    pole(a, 5, 14, 62)
    cloth(a, 5, 16, 46, 22, "R")
    a.circ(17, 28, 6, "o"); a.circ(17, 28, 4, "y")
    bird(a, 9, 8, "d", "R", beak="o")
    for x, y in ((24, 50), (14, 54), (28, 40)):
        a.px(x, y, "o"); a.px(x, y - 1, "y")
    return a


def fox_fire_banner():
    a = Art(TALL2)
    pole(a, 5, 4, 62)
    a.poly([(7, 4), (26, 6), (30, 30), (22, 46), (24, 36), (16, 40), (7, 30)], "r")
    a.poly([(22, 30), (30, 30), (22, 46)], "w")
    a.poly([(10, 12), (14, 6), (16, 12), (20, 6), (22, 12), (16, 22)], "o")
    a.px(14, 13, "k"); a.px(18, 13, "k")
    for x, y in ((14, 32), (26, 54), (14, 52)):
        flame(a, x, y, 3)
        a.circ(x, y - 2, 1, "c")
    return a


def storm_hawk_banner():
    a = Art(TALL2)
    pole(a, 5, 16, 62)
    cloth(a, 5, 18, 48, 22, "P")
    bolt(a, [(20, 22), (14, 32), (20, 34), (14, 44)])
    bird(a, 9, 8, "p", "P", beak="y")
    a.line([(18, 6), (24, 2)], "y")
    return a


SWORD = [
    ("mending_needle", mending_needle, "line: a needle and thread", "A long acupuncture needle with water-blue thread trailing from its eye; the Minor Healing Pill is threaded on it like a bead."),
    ("ironhide_pike", ironhide_pike, "line: a pike", "A pike whose shaft is cased in bronze scales, the Iron Skin Pill's hide grown over the wood."),
    ("tidal_glaive", tidal_glaive, "line: a glaive", "A long glaive whose blade is a breaking wave; the Qi Gourd hangs from the shaft as its tassel."),
    ("shellback_greatsword", shellback_greatsword, "P: blade plus shell guard", "A broad blade pointing down; its guard is the whole Turtle Shell, which covers the hand and the arm."),
    ("coin_sword", coin_sword, "line: a coin sword", "A real charm: a red-wrapped hilt and gold crossguard, and a blade of bronze coins strung on red cord, with a tassel at the pommel."),
]

ALCHEMY = [
    ("bellows_furnace", bellows_furnace, "P: furnace plus bellows", "The Alchemy Furnace with a leather bellows at its foot; the Wind Slash's cuts streak out through the flames."),
    ("jade_marrow_pill", jade_marrow_pill, "line: a pendant", "A green pill set in the Jade Pendant's gold claws, hung on its ring like a jewel."),
    ("blood_qi_pill", blood_qi_pill, "line: a blood drop", "One pill pressed into the shape of a drop of blood, warm red with a pink shine."),
    ("copper_skin_pill", copper_skin_pill, "line: a plated capsule", "A capsule plated in copper, riveted and banded like armour."),
    ("spirit_dew_pill", spirit_dew_pill, "line: gourd above, pill below", "The Qi Gourd tipped over a blue pill resting on a lotus leaf; one drop of dew falls between them."),
    ("tortoise_longevity_elixir", tortoise_longevity_elixir, "block: a jar", "A round elixir jar shaped like a tortoise: the shell is its lid, and its head peeks out of the side."),
    ("spirit_herb_chest", spirit_herb_chest, "line: a cabinet", "A tall apothecary cabinet of little drawers with herbs growing out of the top and the Lucky Coin as its lock."),
    ("withering_vine_pill", withering_vine_pill, "L: the vines spread", "A purple pill at the bend of two dead vines; they drip green poison as they wither."),
    ("golden_crow_pill", golden_crow_pill, "line: bird and sun", "The three-legged golden crow beside the sun; the sun is the pill."),
    ("fox_pearl_pill", fox_pearl_pill, "line: a fox and its pearl", "A whole orange fox spirit, tail up, carrying its pearl in its mouth: a glowing blue pill with little fox fires around it."),
    ("thunderbird_pellet", thunderbird_pellet, "line: a winged pellet", "A purple pellet with the Thunder Hawk's yellow wings and beak, a bolt trailing behind it."),
]

MAGE = [
    ("wind_and_thunder_scroll", wind_and_thunder_scroll, "line: a scroll", "A tall scroll with lightning and wind painted on it; the Wind Slash cuts across its lower half."),
    ("jade_slip", jade_slip, "line: a jade slip", "Three strips of jade bound with gold wire into a slip, engraved all over, hung on a red cord."),
    ("snow_lotus", snow_lotus, "line: a flower", "A white snow lotus on a long stem, the Minor Healing Pill at its heart, snowflakes falling round it."),
    ("iron_skin_sutra", iron_skin_sutra, "line: a bound book", "A sutra bound in iron covers and bronze straps; the Iron Skin Pill's copper shows through as its seals."),
    ("frozen_dew_scroll", frozen_dew_scroll, "line: a scroll", "A pale ice-blue scroll; the Qi Gourd's dew has frozen into icicles hanging from its bottom rod."),
    ("luo_shu_shell", luo_shu_shell, "block: a shell", "A blue tortoise shell with the Luo Shu square on its back: white dots for odd numbers, black for even."),
    ("divination_scroll", divination_scroll, "line: scroll and coins", "A scroll with an I Ching hexagram; three Lucky Coins are thrown at its foot."),
    ("evergreen_sutra", evergreen_sutra, "line: a scroll", "A sutra rolled on green bamboo rods; the Vine Charm's vine winds around it, leafing as it goes."),
    ("firebird_scroll", firebird_scroll, "line: unrolled sideways", "A scroll unrolled to the side; a firebird flies up out of the paper, its tail still on the page."),
    ("paper_fox", paper_fox, "line: a folded fox", "An origami fox folded from talisman paper; its nine tails trail behind with fire at each tip."),
]

FORMATION = [
    ("cutting_wind_pennant", cutting_wind_pennant, "line: a pennant", "A swallow-tailed pennant streaming hard in the wind, cut through by the Wind Slash; the talisman hangs below."),
    ("jade_array_disc", jade_array_disc, "line: disc and tassel", "A jade bi disc carved with the eight array points, tied to the Jade Pendant's gold drop and red tassel."),
    ("physicians_flag", physicians_flag, "line: a flag", "A white doctor's flag with a green cross; the Minor Healing Pill hangs from its corner."),
    ("iron_mane_lion", iron_mane_lion, "L: the paw on the ball", "A guardian lion with an iron mane, its paw on a bronze ball, as guardian lions sit; the ball is the Iron Skin Pill."),
    ("flood_banner", flood_banner, "line: a banner", "A dark blue banner of waves; water pours off its edge into a muddy pool at its foot."),
    ("bixi_stone_tortoise", bixi_stone_tortoise, "block: a tortoise and stele", "A bixi: the stone tortoise that carries a stele on its back. Grey stone, the stele carved with deeds."),
    ("treasury_flag", treasury_flag, "line: a flag", "A gold flag with a coin on it; more coins hang on red cords from its bottom edge."),
    ("creeping_vine_banner", creeping_vine_banner, "L: the vine grows a flag", "A green banner whose pole is wrapped in vine; the vine creeps along the ground and sprouts a second small flag."),
    ("ember_crow_banner", ember_crow_banner, "line: a banner", "A deep red banner with a sun on it; a dark crow perches on the pole top and embers drift off the cloth."),
    ("fox_fire_banner", fox_fire_banner, "line: a banner", "A red banner cut in the shape of a fox's tail with a white tip, a fox face on it and blue-hearted fox fire round it."),
    ("storm_hawk_banner", storm_hawk_banner, "line: a banner", "A purple storm banner with a bolt; the Thunder Hawk perches on the pole top, calling down lightning."),
]


def main(out_dir):
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    for name, title, concepts in (("sword", "Sword", SWORD), ("alchemy", "Alchemy", ALCHEMY),
                                  ("mage", "Mage", MAGE), ("formation", "Formation", FORMATION)):
        sheet(f"M48 concepts: {title} Recipes for the shared Items, one new object each", concepts,
              out / f"m48-{name}.png")
    print("wrote the concept sheets to", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/m48")
