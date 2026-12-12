"""Lantern pixel art for the 37 M48 Evolved Items, each Sect's Recipe for the shared Items (GDD 14ac).

Each is one new object drawn from the concepts signed off on 2026-12-11 (docs/concept-art/m48/,
tools/concept_m48.py), with the Lantern treatment: bright and hard-lit, three tones per color, a dark
outline. Items are drawn on 80 pixels to a cell and redrawn at 64 for the game, cleared outside the
footprint (lantern_evolved.item_art).

Contact sheet:  python3 tools/lantern_m48.py docs/concept-art/m48
"""
import math
import sys

from lantern_art import sparkle
from lantern_cultivators import OUTLINE, Pen, tones
from lantern_evolved import (GLINT, INK, bolt, cloth, contact_sheet, flame, glossy, item_art as _item_art, leaf,
                             paper, pole, rod)

RED, GOLD, GREEN, BLUE, PURPLE = "d9473d", "f2c64a", "4fae6a", "4f8ce0", "9c60d8"
WATER, ICE, JADE, BRONZE, IRON, STONE = "3f6fc0", "9fe0f0", "5fbf7a", "b07a3e", "7c8291", "9a9488"
ORANGE, CREAM, CORD, WOOD = "f28c33", "f6f1e6", "c0392b", "9c6b3b"
WIND = (220, 236, 246)


# MARK: shared parts

def fill(p, pts, col, shade=None, light=None):
    """A polygon in one color, with optional shadow and light polygons inside it."""
    t = tones(col)
    p.poly(pts, t["base"], t["line"])
    if shade:
        p.poly(shade, t["shadow"])
    if light:
        p.poly(light, t["light"])
    return t


def ball(p, x, y, rx, ry, col, lit=True):
    """A lit ellipse: base, a shadow crescent low right, a light arc high left."""
    t = tones(col)
    box = (x - rx, y - ry, x + rx, y + ry)
    p.ell(box, t["base"], t["line"])
    p.d.chord(box, -20, 160, fill=t["shadow"] + (255,))
    p.ell((x - rx + rx / 6, y - ry + ry / 10, x + rx - rx / 5, y + ry - ry / 3), t["base"])
    if lit:
        p.d.arc((x - rx + rx / 4, y - ry + ry / 5, x + rx / 3, y + ry / 3), 190, 260, fill=t["light"] + (255,),
                width=max(2, round(min(rx, ry) / 7)))
    return t


def coin(p, x, y, r, col=GOLD):
    """A cash coin with a raised rim and a square hole."""
    t = tones(col)
    p.ell((x - r, y - r, x + r, y + r), t["base"], t["line"])
    p.d.chord((x - r, y - r, x + r, y + r), -30, 150, fill=t["shadow"] + (255,))
    p.ell((x - r + 2, y - r + 2, x + r - 3, y + r - 4), t["base"])
    p.d.arc((x - r + 3, y - r + 3, x + r / 3, y + r / 3), 190, 260, fill=t["light"] + (255,), width=2)
    h = max(2, r * 0.32)
    p.poly([(x - h, y - h), (x + h, y - h), (x + h, y + h), (x - h, y + h)], t["line"])
    return t


def scroll(p, x0, y0, x1, y1, col="f3e8cf", rod_col=None):
    """A hanging scroll: paper between a top and a bottom rod."""
    t = paper(p, (x0, y0 + 4, x1, y1 - 4), col)
    rod(p, x0 - 6, x1 + 6, y0 - 4)
    rod(p, x0 - 6, x1 + 6, y1 - 4)
    return t


def cord(p, pts, w=3):
    t = tones(CORD)
    p.line(pts, t["line"], w + 2)
    p.line(pts, t["base"], w)


def tassel(p, x, y, h=18, col=CORD):
    t = tones(col)
    p.poly([(x - 4, y), (x + 4, y), (x + 7, y + h), (x - 7, y + h)], t["base"], t["line"])
    p.poly([(x + 1, y), (x + 4, y), (x + 7, y + h), (x + 2, y + h)], t["shadow"])
    g = tones(GOLD)
    p.poly([(x - 5, y - 3), (x + 5, y - 3), (x + 5, y + 3), (x - 5, y + 3)], g["base"], g["line"])


def drop(p, x, y, r, col=ICE):
    t = tones(col)
    p.poly([(x - r, y), (x, y - 2.2 * r), (x + r, y)], t["base"], t["line"])
    p.ell((x - r, y - r, x + r, y + r), t["base"], t["line"])
    p.poly([(x - r + 1, y - 1), (x, y - 2 * r + 2), (x - 1, y - 1)], t["base"])
    p.ell((x - r / 2, y - r / 2, x - r / 2 + 3, y - r / 2 + 3), GLINT)


def slash(p, a, b, w=4):
    """A Wind Slash cut: a white streak with a pale blue edge."""
    p.line([a, b], (150, 200, 230), w + 2)
    p.line([a, b], WIND, w)
    p.line([(a[0] + 1, a[1] - 1), (b[0] + 1, b[1] - 1)], GLINT, 1)


def wave_line(p, x0, x1, y, col, amp=5, period=8, w=3):
    pts = [(x, y + amp * math.sin((x - x0) / period)) for x in range(int(x0), int(x1) + 1, 2)]
    p.line(pts, col, w)


def vine(p, pts, leaves=True):
    v = tones("3f9b4b")
    p.line(pts, v["line"], 7)
    p.line(pts, v["base"], 4)
    if leaves:
        for k, (x, y) in enumerate(pts[1:-1]):
            leaf(p, x + (8 if k % 2 else -8), y, 9, "6fbe5a" if k % 2 else GREEN, -30 if k % 2 else 210)


def hexes(p, cells, col, line):
    for x, y, r in cells:
        pts = [(x + r * math.cos(math.radians(a)), y + r * 0.85 * math.sin(math.radians(a))) for a in range(0, 360, 60)]
        p.poly(pts, col, line)


def perched_bird(p, x, y, col, wing, beak=GOLD, s=1.0, legs=2, flip=False):
    """A perched bird facing right (left when flipped), centered on its body, s=1 about 40 pixels long."""
    f = -1 if flip else 1
    b, w, k = tones(col), tones(wing), tones(beak)
    S = 2.5 * s
    for i in range(legs):
        lx = x + (i - (legs - 1) / 2) * 3 * S
        p.line([(lx, y + 3 * S), (lx, y + 8 * S)], k["line"], 4)
        p.line([(lx, y + 3 * S), (lx, y + 8 * S)], k["base"], 2)
    p.poly([(x - f * 5 * S, y - S), (x - f * 15 * S, y - 5 * S), (x - f * 14 * S, y + 2 * S)], w["base"], w["line"])
    p.ell((x - 8 * S, y - 5 * S, x + 8 * S, y + 5 * S), b["base"], b["line"])
    p.d.chord((x - 8 * S, y - 5 * S, x + 8 * S, y + 5 * S), 10, 170, fill=b["shadow"] + (255,))
    hx, hy, hr = x + f * 7 * S, y - 5 * S, 4 * S
    p.ell((hx - hr, hy - hr, hx + hr, hy + hr), b["base"], b["line"])
    p.poly([(x + f * 10 * S, y - 7 * S), (x + f * 15 * S, y - 5 * S), (x + f * 10 * S, y - 3 * S)], k["base"], k["line"])
    ex, ey = x + f * 8 * S, y - 6 * S
    p.ell((ex - 3, ey - 3, ex + 3, ey + 3), (250, 245, 230), OUTLINE)
    p.ell((ex - 1, ey - 1, ex + 2, ey + 2), OUTLINE)
    p.ell((x - f * S - 6 * S, y - S - 3 * S, x - f * S + 6 * S, y - S + 3 * S), w["base"], w["line"])
    p.d.chord((x - f * S - 6 * S, y - S - 3 * S, x - f * S + 6 * S, y - S + 3 * S), 200, 340, fill=w["light"] + (255,))
    return b


# MARK: Sword

def mending_needle():
    """A long acupuncture needle trailing blue thread; the Minor Healing Pill is threaded on as a bead."""
    p = Pen(80, 160)
    st = tones("c9ced8")
    p.poly([(37, 16), (43, 16), (42, 144), (40, 158), (38, 144)], st["base"], st["line"])
    p.line([(38, 18), (38, 142)], st["light"])
    p.ell((32, 2, 48, 24), st["base"], st["line"])
    p.ell((37, 7, 43, 19), (0, 0, 0))
    p.d.ellipse((37, 7, 43, 19), fill=(0, 0, 0, 0))
    th = tones(BLUE)
    path = [(44, 10), (60, 24), (52, 46), (66, 66), (56, 86)]
    p.line(path, th["line"], 4)
    p.line(path, th["base"], 2)
    glossy(p, GREEN, 15, (40, 104), glow=(170, 240, 190))
    w = (250, 250, 250)
    p.poly([(36, 96), (44, 96), (44, 112), (36, 112)], w)
    p.poly([(32, 100), (48, 100), (48, 108), (32, 108)], w)
    sparkle(p, 14, 130, GLINT, 4)
    return p.finish()


def ironhide_pike():
    """A pike whose shaft is cased in bronze scales, the Iron Skin Pill's hide grown over the wood."""
    p = Pen(240, 80)
    wd = fill(p, [(4, 34), (168, 34), (168, 46), (4, 46)], WOOD)
    for x in range(18, 162, 18):
        ball(p, x, 40, 11, 10, BRONZE)
        p.line([(x - 6, 47), (x + 6, 47)], tones(BRONZE)["line"], 1)
    fill(p, [(164, 26), (176, 26), (176, 54), (164, 54)], GOLD)
    st = tones("c9ced8")
    p.poly([(176, 28), (228, 40), (176, 52)], st["base"], st["line"])
    p.poly([(176, 40), (236, 40), (176, 44)], st["light"])
    p.poly([(176, 44), (228, 40), (176, 52)], st["shadow"])
    for sgn in (1, -1):
        p.poly([(178, 40 - sgn * 10), (194, 40 - sgn * 24), (194, 40 - sgn * 10)], tones(IRON)["base"], tones(IRON)["line"])
    sparkle(p, 222, 26, GLINT, 4)
    return p.finish()


def tidal_glaive():
    """A long glaive whose blade is a breaking wave; the Qi Gourd hangs from the shaft as its tassel."""
    p = Pen(240, 80)
    fill(p, [(4, 38), (160, 38), (160, 48), (4, 48)], WOOD)
    fill(p, [(156, 30), (168, 30), (168, 56), (156, 56)], GOLD)
    wv = fill(p, [(166, 52), (166, 18), (192, 4), (228, 12), (214, 28), (236, 38), (210, 56)], WATER,
              shade=[(196, 40), (236, 38), (210, 56), (176, 52)])
    p.poly([(170, 46), (170, 22), (194, 10), (218, 16), (200, 28)], tones(ICE)["base"])
    p.line([(194, 7), (226, 13)], GLINT, 2)
    for x, y in ((180, 64), (200, 66), (220, 62)):
        drop(p, x, y, 4)
    p.line([(36, 48), (36, 54)], tones(GOLD)["line"], 3)
    g = tones("e3c493")
    p.ell((28, 52, 44, 64), g["base"], g["line"])
    p.ell((24, 60, 48, 78), g["base"], g["line"])
    p.d.chord((24, 60, 48, 78), -20, 160, fill=g["shadow"] + (255,))
    p.poly([(26, 60), (46, 60), (46, 63), (26, 63)], tones(BLUE)["base"])
    return p.finish()


def shellback_greatsword():
    """A broad blade pointing down; its guard is the whole Turtle Shell, covering the hand and arm."""
    p = Pen(160, 240)
    st = tones("c9ced8")
    p.poly([(20, 80), (60, 80), (60, 214), (40, 238), (20, 214)], st["base"], st["line"])
    p.poly([(40, 80), (60, 80), (60, 214), (40, 238)], st["shadow"])
    p.line([(40, 84), (40, 230)], st["light"], 2)
    gr = fill(p, [(32, 14), (48, 14), (48, 70), (32, 70)], "5c3b21")
    for y in range(18, 68, 8):
        p.line([(32, y), (48, y + 4)], gr["light"], 2)
    p.ell((28, 0, 52, 20), tones(GOLD)["base"], tones(GOLD)["line"])
    sh = tones("3f8f8a")
    p.ell((44, 20, 158, 136), sh["line"])
    p.ell((46, 22, 156, 134), sh["base"])
    p.d.chord((46, 22, 156, 134), -20, 160, fill=sh["shadow"] + (255,))
    p.ell((50, 24, 150, 122), sh["base"])
    lit = tones("5fb3c6")
    hexes(p, [(100, 78, 18), (72, 62, 12), (128, 62, 12), (76, 102, 12), (124, 102, 12), (100, 42, 11)],
          lit["base"], sh["line"])
    p.d.arc((54, 28, 120, 90), 200, 260, fill=lit["light"] + (255,), width=4)
    gd = tones(GOLD)
    p.poly([(14, 70), (66, 70), (66, 82), (14, 82)], gd["base"], gd["line"])
    p.line([(16, 72), (64, 72)], gd["light"], 2)
    sparkle(p, 66, 150, GLINT, 4)
    return p.finish()


def coin_sword():
    """A coin sword charm: a red-wrapped hilt, a gold guard, a blade of coins strung on red cord."""
    p = Pen(80, 240)
    gr = fill(p, [(30, 14), (50, 14), (50, 62), (30, 62)], CORD,
              shade=[(42, 14), (50, 14), (50, 62), (42, 62)])
    for y in range(18, 60, 9):
        p.line([(30, y), (50, y + 5)], gr["line"], 2)
    gold = tones(GOLD)
    p.ell((28, 0, 52, 22), gold["base"], gold["line"])
    p.ell((35, 7, 45, 15), gold["shadow"])
    cord(p, [(48, 14), (62, 30), (66, 36)])
    tassel(p, 66, 36, 24)
    fill(p, [(4, 62), (76, 62), (76, 74), (4, 74)], GOLD, shade=[(4, 70), (76, 70), (76, 74), (4, 74)],
         light=[(6, 64), (74, 64), (74, 66), (6, 66)])
    cord(p, [(40, 74), (40, 214)], 4)
    for y in range(92, 214, 30):
        coin(p, 40, y, 17)
    fill(p, [(26, 212), (54, 212), (40, 238)], GOLD, shade=[(40, 212), (54, 212), (40, 238)])
    sparkle(p, 14, 120, GLINT, 4)
    return p.finish()


# MARK: Alchemy

def bellows_furnace():
    """The Alchemy Furnace with a leather bellows at its foot; wind-slash cuts streak through its fire."""
    p = Pen(160, 240)
    br = tones(BRONZE)
    fill(p, [(30, 10), (130, 10), (124, 30), (36, 30)], BRONZE, shade=[(110, 10), (130, 10), (124, 30), (106, 30)])
    fill(p, [(20, 30), (140, 30), (140, 40), (20, 40)], "7a5230")
    ball(p, 80, 96, 66, 56, BRONZE)
    p.ell((50, 74, 110, 122), tones("8c2533")["base"], tones("8c2533")["line"])
    flame(p, 80, 120, 44)
    flame(p, 62, 120, 26, "f2c94c")
    flame(p, 98, 120, 26, "f2c94c")
    for y in (70, 90):
        slash(p, (104, y + 10), (136, y - 8))
    for x in (40, 120):
        fill(p, [(x - 8, 146), (x + 8, 146), (x + 6, 160), (x - 6, 160)], "7a5230")
    lth = tones("b07a3e")
    fill(p, [(12, 180), (60, 170), (64, 214), (12, 206)], "7a5230")
    p.poly([(18, 184), (56, 176), (58, 208), (18, 202)], lth["light"])
    for y in (186, 194, 202):
        p.line([(20, y), (56, y - 4)], lth["shadow"], 2)
    fill(p, [(52, 154), (60, 154), (60, 180), (52, 180)], IRON)
    fill(p, [(0, 188), (14, 188), (14, 198), (0, 198)], WOOD)
    sparkle(p, 150, 40, GLINT, 4)
    return p.finish()


def jade_marrow_pill():
    """A jade pill set in the Jade Pendant's gold claws, hung on its ring like a jewel."""
    p = Pen(80, 160)
    g = tones(GOLD)
    p.ell((20, 4, 60, 52), g["base"], g["line"])
    p.ell((28, 12, 52, 44), (0, 0, 0))
    p.d.ellipse((28, 12, 52, 44), fill=(0, 0, 0, 0), outline=g["line"] + (255,))
    p.d.arc((22, 6, 50, 34), 190, 260, fill=g["light"] + (255,), width=3)
    p.line([(40, 50), (40, 70)], g["line"], 6)
    p.line([(40, 50), (40, 70)], g["base"], 3)
    fill(p, [(20, 70), (60, 70), (54, 84), (26, 84)], GOLD)
    glossy(p, JADE, 28, (40, 116), glow=(170, 240, 190))
    for sx in (-1, 1):
        claw = [(40 + sx * 18, 80), (40 + sx * 28, 96), (40 + sx * 24, 98), (40 + sx * 14, 84)]
        p.poly(claw, g["base"], g["line"])
    p.line([(18, 116), (62, 116)], (240, 250, 240), 2)
    sparkle(p, 70, 140, GLINT, 4)
    return p.finish()


def blood_qi_pill():
    """One pill pressed into the shape of a drop of blood, warm red with a pink shine."""
    p = Pen(80, 160)
    r = tones(RED)
    p.poly([(40, 8), (8, 96), (72, 96)], r["base"], r["line"])
    p.ell((6, 70, 74, 142), r["base"], r["line"])
    p.poly([(40, 10), (10, 94), (70, 94)], r["base"])
    p.d.chord((6, 70, 74, 142), -30, 150, fill=r["shadow"] + (255,))
    p.poly([(44, 30), (66, 96), (56, 100)], r["shadow"])
    p.poly([(36, 30), (18, 86), (26, 88)], r["light"])
    p.ell((18, 88, 32, 102), tones("f28db3")["base"])
    p.ell((20, 90, 26, 96), GLINT)
    p.line([(30, 112), (40, 122), (50, 112)], (250, 236, 236), 3)
    sparkle(p, 70, 30, (255, 210, 210), 4)
    return p.finish()


def copper_skin_pill():
    """A capsule plated in copper, riveted and banded like armour."""
    p = Pen(160, 80)
    t = tones(BRONZE)
    p.ell((6, 10, 154, 70), t["base"], t["line"])
    p.d.chord((6, 10, 154, 70), 0, 180, fill=t["shadow"] + (255,))
    p.ell((10, 12, 150, 58), t["base"])
    p.ell((28, 18, 80, 30), t["light"])
    fill(p, [(72, 8), (88, 8), (88, 72), (72, 72)], GOLD, shade=[(82, 8), (88, 8), (88, 72), (82, 72)])
    for x, y in ((26, 50), (50, 56), (110, 56), (134, 50), (80, 20), (80, 60)):
        p.ell((x - 3, y - 3, x + 3, y + 3), tones(GOLD)["light"], tones(GOLD)["line"])
    p.ell((30, 20, 36, 26), GLINT)
    return p.finish()


def spirit_dew_pill():
    """The Qi Gourd tipped over a blue pill on a lotus leaf; one drop of dew falls between them."""
    p = Pen(80, 160)
    g = tones("e3c493")
    p.ell((22, 2, 58, 30), g["base"], g["line"])
    p.ell((16, 22, 64, 56), g["base"], g["line"])
    p.d.chord((16, 22, 64, 56), -20, 160, fill=g["shadow"] + (255,))
    fill(p, [(16, 28), (64, 28), (64, 34), (16, 34)], BLUE)
    fill(p, [(34, 52), (46, 52), (44, 58), (36, 58)], "5c3b21")
    drop(p, 40, 78, 6)
    lf = tones("3f9b4b")
    p.ell((4, 126, 76, 150), lf["base"], lf["line"])
    p.ell((8, 128, 72, 142), tones(GREEN)["base"])
    p.line([(40, 130), (40, 146)], lf["shadow"], 2)
    glossy(p, BLUE, 22, (40, 112), glow=(170, 220, 250))
    sparkle(p, 68, 90, GLINT, 3)
    return p.finish()


def tortoise_longevity_elixir():
    """A round elixir jar shaped like a tortoise: the shell is its lid and its head peeks out the side."""
    p = Pen(160)
    sk = tones("6fae48")
    p.ell((124, 66, 156, 96), sk["base"], sk["line"])
    p.ell((136, 74, 142, 80), OUTLINE)
    for x in (30, 112):
        p.ell((x - 14, 136, x + 14, 156), sk["base"], sk["line"])
    ball(p, 80, 112, 62, 40, WATER)
    fill(p, [(34, 134), (126, 134), (120, 150), (40, 150)], "2b4f9c")
    pp = tones("f3e8cf")
    p.poly([(62, 96), (98, 96), (98, 128), (62, 128)], pp["base"], pp["line"])
    r = tones(RED)
    p.line([(80, 100), (80, 124)], r["base"], 3)
    p.line([(68, 112), (92, 112)], r["base"], 3)
    sh = tones("3f8f4a")
    p.ell((22, 22, 138, 86), sh["line"])
    p.ell((24, 24, 136, 84), sh["base"])
    p.d.chord((24, 24, 136, 84), -20, 160, fill=sh["shadow"] + (255,))
    hexes(p, [(80, 54, 16), (50, 50, 12), (110, 50, 12)], tones("7cc46a")["base"], sh["line"])
    ball(p, 80, 18, 10, 10, GOLD)
    sparkle(p, 20, 20, GLINT, 4)
    return p.finish()


def spirit_herb_chest():
    """A tall apothecary cabinet of little drawers, herbs growing from the top, the Lucky Coin as its lock."""
    p = Pen(80, 240)
    fill(p, [(6, 40), (74, 40), (74, 236), (6, 236)], "7a5230", shade=[(62, 40), (74, 40), (74, 236), (62, 236)])
    fill(p, [(2, 34), (78, 34), (78, 44), (2, 44)], "5c3b21")
    for y in range(52, 196, 34):
        dr = fill(p, [(14, y), (60, y), (60, y + 26), (14, y + 26)], "c8a070",
                  shade=[(14, y + 20), (60, y + 20), (60, y + 26), (14, y + 26)])
        p.ell((32, y + 9, 42, y + 15), tones(GOLD)["base"], tones(GOLD)["line"])
    coin(p, 38, 214, 14)
    v = tones("3f9b4b")
    p.line([(40, 34), (40, 8)], v["line"], 6)
    p.line([(40, 34), (40, 8)], v["base"], 3)
    leaf(p, 24, 22, 13, GREEN, 200)
    leaf(p, 58, 16, 13, "6fbe5a", -20)
    p.ell((32, 0, 48, 14), tones("f28db3")["base"], tones("f28db3")["line"])
    return p.finish()


def withering_vine_pill():
    """A purple pill at the bend of two dead vines; they drip green poison as they wither."""
    p = Pen(160)
    dv = tones("6a4a2a")
    for path in ([(30, 2), (20, 36), (40, 64), (26, 100)], [(74, 124), (110, 104), (130, 130), (158, 114)]):
        p.line(path, dv["line"], 7)
        p.line(path, dv["base"], 4)
        for x, y in path[1:-1]:
            leaf(p, x + 9, y + 4, 8, "8a7a42", 40)
    glossy(p, PURPLE, 30, (46, 120), glow=(180, 140, 230))
    p.ell((36, 110, 56, 130), tones("3f9b4b")["base"], tones("3f9b4b")["line"])
    p.ell((40, 114, 46, 120), (190, 240, 170))
    for x, y in ((28, 154), (66, 156), (100, 146)):
        drop(p, x, y, 4, "8fdc5a")
    return p.finish()


def golden_crow_pill():
    """The three-legged golden crow beside the sun; the sun is the pill."""
    p = Pen(160, 80)
    for k in range(12):
        a = math.radians(k * 30)
        p.line([(106 + 30 * math.cos(a), 40 + 30 * math.sin(a)), (106 + 38 * math.cos(a), 40 + 38 * math.sin(a))],
               tones(ORANGE)["base"], 3)
    glossy(p, "f7c43a", 28, (106, 40), glow=(255, 220, 120))
    perched_bird(p, 42, 40, "e0a92c", ORANGE, beak=RED, legs=3)
    flame(p, 60, 18, 12, ORANGE)
    return p.finish()


def fox_pearl_pill():
    """A whole orange fox spirit, tail up, carrying its pearl in its mouth among small fox fires."""
    p = Pen(160, 80)
    f, w, dk = tones("f28c33"), tones(CREAM), tones("6a2f2a")
    tail = [(36, 44), (8, 26), (4, 8), (14, 2), (24, 12), (44, 36)]
    p.poly(tail, f["base"], f["line"])
    p.poly([(4, 8), (14, 2), (16, 14), (8, 18)], w["base"], w["line"])
    for x, top in ((38, 60), (50, 62), (76, 60), (88, 62)):
        p.poly([(x - 4, top), (x + 4, top), (x + 3, 76), (x - 5, 76)], dk["base"], dk["line"])
    p.ell((28, 32, 96, 66), f["base"], f["line"])
    p.d.chord((28, 32, 96, 66), 10, 170, fill=f["shadow"] + (255,))
    p.poly([(44, 58), (86, 58), (80, 64), (48, 64)], w["base"])
    p.ell((82, 16, 118, 52), f["base"], f["line"])
    for x0 in (86, 104):
        p.poly([(x0, 22), (x0 + 3, 2), (x0 + 13, 18)], f["base"], f["line"])
        p.poly([(x0 + 3, 18), (x0 + 5, 8), (x0 + 9, 17)], dk["base"])
    p.poly([(110, 26), (130, 32), (130, 38), (110, 44)], f["base"], f["line"])
    p.poly([(108, 44), (128, 48), (114, 54), (98, 50)], w["base"], w["line"])
    p.ell((98, 24, 104, 30), OUTLINE)
    p.px(99, 25, GLINT)
    glossy(p, "8fdcf0", 15, (138, 42), glow=(160, 230, 250))
    p.poly([(120, 30), (138, 28), (128, 36)], f["base"], f["line"])
    p.ell((134, 26, 140, 31), OUTLINE)
    for x, y in ((150, 14), (66, 14), (152, 72)):
        flame(p, x, y + 6, 12, "6fc6e8")
    return p.finish()


def thunderbird_pellet():
    """A purple pellet with the Thunder Hawk's yellow wings and beak, a bolt trailing behind it."""
    p = Pen(160, 80)
    bolt(p, [(2, 40), (22, 30), (32, 50), (52, 34)], 4)
    y = tones(GOLD)
    p.poly([(88, 28), (64, 2), (110, 22)], y["base"], y["line"])
    p.poly([(88, 52), (64, 78), (110, 58)], y["base"], y["line"])
    p.poly([(88, 28), (70, 8), (98, 24)], y["light"])
    glossy(p, PURPLE, 24, (94, 40), glow=(200, 160, 250))
    p.poly([(114, 30), (156, 40), (114, 50)], y["base"], y["line"])
    p.poly([(114, 42), (156, 40), (114, 50)], y["shadow"])
    p.ell((104, 32, 112, 40), (250, 245, 230), OUTLINE)
    p.ell((107, 34, 111, 38), OUTLINE)
    sparkle(p, 140, 14, (255, 240, 150), 4)
    return p.finish()


# MARK: Mage

def wind_and_thunder_scroll():
    """A tall scroll with lightning and wind painted on it; the Wind Slash cuts across its lower half."""
    p = Pen(80, 240)
    scroll(p, 14, 16, 66, 228)
    bolt(p, [(46, 34), (30, 84), (50, 100), (32, 150)], 4)
    for y in (120, 160, 190):
        wave_line(p, 20, 60, y, (90, 150, 210), 4, 5, 2)
    slash(p, (6, 182), (74, 126), 5)
    sparkle(p, 66, 60, (255, 240, 150), 4)
    return p.finish()


def jade_slip():
    """Three strips of jade bound with gold wire into a slip, engraved all over, hung on a red cord."""
    p = Pen(80, 160)
    cord(p, [(40, 0), (40, 18)])
    for x in (14, 32, 50):
        fill(p, [(x, 16), (x + 14, 16), (x + 14, 142), (x, 142)], JADE,
             shade=[(x + 10, 16), (x + 14, 16), (x + 14, 142), (x + 10, 142)],
             light=[(x + 2, 18), (x + 4, 18), (x + 4, 140), (x + 2, 140)])
        for y in range(46, 112, 12):
            p.poly([(x + 5, y), (x + 9, y), (x + 9, y + 5), (x + 5, y + 5)], tones(JADE)["line"])
    g = tones(GOLD)
    for y in (32, 122):
        p.line([(10, y), (70, y)], g["line"], 5)
        p.line([(10, y), (70, y)], g["base"], 3)
    tassel(p, 40, 142, 16)
    sparkle(p, 70, 10, GLINT, 4)
    return p.finish()


def snow_lotus():
    """A white snow lotus on a long stem, the Minor Healing Pill at its heart, snow falling round it."""
    p = Pen(80, 160)
    st = tones("3f9b4b")
    p.line([(40, 70), (40, 158)], st["line"], 6)
    p.line([(40, 70), (40, 158)], st["base"], 3)
    leaf(p, 24, 124, 15, GREEN, 210)
    leaf(p, 56, 104, 15, "6fbe5a", -30)
    pet, ice = tones("f4f8fb"), tones(ICE)
    p.ell((6, 52, 74, 70), ice["base"], ice["line"])
    for x, y, rx, ry in ((18, 48, 11, 17), (62, 48, 11, 17), (30, 36, 10, 22), (50, 36, 10, 22), (40, 30, 11, 24)):
        p.ell((x - rx, y - ry, x + rx, y + ry), pet["base"], pet["line"])
        p.ell((x - rx + 3, y - ry + 6, x, y + ry - 6), pet["light"])
    glossy(p, GREEN, 10, (40, 48), glow=(190, 250, 200))
    for x, y in ((8, 14), (70, 10), (66, 84), (10, 88)):
        sparkle(p, x, y, (240, 250, 255), 3)
    return p.finish()


def iron_skin_sutra():
    """A sutra bound in iron covers and bronze straps; the Iron Skin Pill's copper shows as its seals."""
    p = Pen(80, 160)
    fill(p, [(10, 8), (70, 8), (70, 152), (10, 152)], "4b4f5c")
    fill(p, [(14, 12), (66, 12), (66, 148), (14, 148)], IRON, shade=[(56, 12), (66, 12), (66, 148), (56, 148)],
         light=[(16, 14), (20, 14), (20, 146), (16, 146)])
    for y in (28, 76, 124):
        fill(p, [(4, y), (76, y), (76, y + 9), (4, y + 9)], BRONZE)
        for x in (10, 70):
            p.ell((x - 3, y + 1, x + 3, y + 7), tones(GOLD)["base"], tones(GOLD)["line"])
    for y in (46, 94):
        ball(p, 40, y + 10, 14, 11, BRONZE)
    sparkle(p, 68, 6, GLINT, 4)
    return p.finish()


def frozen_dew_scroll():
    """A pale ice-blue scroll; the Qi Gourd's dew has frozen into icicles hanging from its bottom rod."""
    p = Pen(80, 160)
    scroll(p, 14, 10, 66, 112, "cfeef6")
    for y in (32, 52, 72):
        p.line([(24, y), (56, y)], (90, 140, 200), 2)
    ic = tones(ICE)
    for x, l in ((16, 30), (30, 20), (44, 38), (60, 24)):
        p.poly([(x - 6, 114), (x + 6, 114), (x, 114 + l)], ic["base"], ic["line"])
        p.line([(x - 3, 116), (x, 112 + l)], ic["light"], 2)
        drop(p, x, 124 + l, 3)
    sparkle(p, 70, 4, GLINT, 4)
    return p.finish()


def luo_shu_shell():
    """A blue tortoise shell with the Luo Shu square on its back: white dots for odd numbers, black for even."""
    p = Pen(160)
    sk = tones("5fa0c0")
    for box in ((66, 2, 94, 30), (6, 110, 34, 136), (126, 110, 154, 136)):
        p.ell(box, sk["base"], sk["line"])
    ball(p, 80, 84, 72, 62, "2f6fb0")
    sh = tones("2f6fb0")
    p.ell((24, 32, 136, 132), tones("3f80c4")["base"], sh["line"])
    nums = [4, 9, 2, 3, 5, 7, 8, 1, 6]
    for i, n in enumerate(nums):
        cx, cy = 46 + (i % 3) * 34, 50 + (i // 3) * 32
        c = (250, 248, 236) if n % 2 else OUTLINE
        for j in range(n):
            a = math.radians(j * 360 / n - 90)
            r = 0 if n == 1 else 10
            x, y = cx + r * math.cos(a), cy + r * math.sin(a)
            p.ell((x - 3, y - 3, x + 3, y + 3), c)
        if n > 1:
            for j in range(n - 1):
                a, b = math.radians(j * 360 / n - 90), math.radians((j + 1) * 360 / n - 90)
                p.line([(cx + 10 * math.cos(a), cy + 10 * math.sin(a)), (cx + 10 * math.cos(b), cy + 10 * math.sin(b))],
                       c, 1)
    p.d.arc((22, 26, 100, 90), 200, 260, fill=tones("3f80c4")["light"] + (255,), width=4)
    sparkle(p, 150, 20, GLINT, 4)
    return p.finish()


def divination_scroll():
    """A scroll with an I Ching hexagram; three Lucky Coins are thrown at its foot."""
    p = Pen(80, 240)
    scroll(p, 14, 10, 66, 160)
    ink = tones("3a3448")
    for i, y in enumerate(range(30, 140, 18)):
        if i % 2:
            for x0, x1 in ((24, 36), (44, 56)):
                p.poly([(x0, y), (x1, y), (x1, y + 8), (x0, y + 8)], ink["base"])
        else:
            p.poly([(24, y), (56, y), (56, y + 8), (24, y + 8)], ink["base"])
    for x, y in ((20, 196), (60, 200), (40, 222)):
        coin(p, x, y, 16)
    return p.finish()


def evergreen_sutra():
    """A sutra rolled on green bamboo rods; the Vine Charm's vine winds around it, leafing as it goes."""
    p = Pen(80, 240)
    paper(p, (18, 26, 62, 214))
    for y in range(44, 196, 16):
        p.line([(26, y), (54, y)], INK, 2)
    bm = tones("4fae6a")
    for y in (18, 210):
        p.poly([(6, y), (74, y), (74, y + 12), (6, y + 12)], bm["base"], bm["line"])
        p.line([(8, y + 2), (72, y + 2)], bm["light"], 2)
        for x in (24, 40, 56):
            p.line([(x, y), (x, y + 12)], bm["line"], 1)
    vine(p, [(10, 16), (6, 70), (72, 116), (6, 160), (72, 200), (64, 236)])
    leaf(p, 16, 8, 10, GREEN, 200)
    leaf(p, 64, 8, 10, "6fbe5a", -20)
    return p.finish()


def firebird_scroll():
    """A scroll unrolled to the side; a firebird flies up out of the paper, its tail still on the page."""
    p = Pen(160, 80)
    pp = tones("f3e8cf")
    p.poly([(8, 26), (92, 26), (92, 66), (8, 66)], pp["base"], pp["line"])
    p.poly([(8, 58), (92, 58), (92, 66), (8, 66)], pp["shadow"])
    wd = tones(WOOD)
    p.poly([(0, 20), (10, 20), (10, 72), (0, 72)], wd["base"], wd["line"])
    for x in (26, 44, 62):
        p.line([(x, 34), (x, 54)], INK, 2)
    r, o = tones(RED), tones(ORANGE)
    body = [(62, 52), (86, 28), (110, 36), (102, 10), (130, 20), (156, 4), (140, 36), (120, 56), (90, 60)]
    p.poly(body, r["base"], r["line"])
    p.poly([(76, 50), (96, 36), (116, 40), (110, 50)], o["base"])
    p.poly([(102, 10), (130, 20), (118, 26)], o["light"])
    p.ell((122, 22, 130, 30), (255, 240, 150), OUTLINE)
    flame(p, 40, 78, 16, ORANGE)
    flame(p, 70, 74, 12, "f2c94c")
    return p.finish()


def paper_fox():
    """An origami fox folded from talisman paper; its tails trail behind with fire at each tip."""
    p = Pen(160, 80)
    w = tones("f4eedc")
    for x, y in ((70, 34), (50, 18), (30, 8)):
        p.poly([(80, 52), (x - 14, y), (x, y - 6)], w["base"], w["line"])
        flame(p, x - 14, y + 4, 16, ORANGE)
    p.poly([(76, 66), (90, 26), (124, 26), (140, 66)], w["base"], w["line"])
    p.poly([(90, 26), (110, 66), (76, 66)], w["shadow"])
    p.poly([(124, 26), (130, 4), (140, 26)], w["base"], w["line"])
    p.poly([(134, 30), (150, 10), (154, 36)], w["base"], w["line"])
    p.poly([(124, 26), (156, 36), (150, 56), (130, 46)], tones("e3c493")["base"], tones("e3c493")["line"])
    p.ell((136, 32, 142, 38), OUTLINE)
    r = tones(RED)
    p.poly([(100, 40), (112, 40), (112, 56), (100, 56)], r["base"], r["line"])
    p.line([(103, 44), (109, 48), (103, 52)], (255, 230, 150), 2)
    return p.finish()


# MARK: Formation

def cutting_wind_pennant():
    """A swallow-tailed pennant streaming hard in the wind, cut through by the Wind Slash; the talisman
    hangs below."""
    p = Pen(80, 160)
    pole(p, 12, 14, 156)
    c = tones("7fcfe8")
    p.poly([(16, 10), (78, 26), (40, 46), (78, 74), (16, 86)], c["base"], c["line"])
    p.poly([(16, 10), (78, 26), (24, 30)], c["light"])
    p.poly([(40, 46), (78, 74), (16, 86), (16, 70)], c["shadow"])
    p.d.line([(20, 76), (70, 20)], fill=(0, 0, 0, 0), width=6)
    slash(p, (10, 86), (76, 12), 3)
    tl = tones("f2d36b")
    p.poly([(26, 96), (54, 96), (54, 148), (26, 148)], tl["base"], tl["line"])
    p.poly([(46, 96), (54, 96), (54, 148), (46, 148)], tl["shadow"])
    p.line([(34, 104), (44, 114), (34, 124), (44, 136)], tones(RED)["base"], 3)
    return p.finish()


def jade_array_disc():
    """A jade bi disc carved with the eight array points, tied to the Jade Pendant's gold drop and tassel."""
    p = Pen(160, 80)
    ball(p, 54, 40, 38, 38, JADE)
    j = tones(JADE)
    p.d.ellipse((24, 10, 84, 70), outline=j["line"] + (255,), width=2)
    for k in range(8):
        a = math.radians(k * 45)
        x, y = 54 + 26 * math.cos(a), 40 + 26 * math.sin(a)
        p.poly([(x - 3, y - 3), (x + 3, y - 3), (x + 3, y + 3), (x - 3, y + 3)], j["line"])
    p.ell((42, 28, 66, 52), j["line"])
    p.d.ellipse((45, 31, 63, 49), fill=(0, 0, 0, 0))
    cord(p, [(92, 40), (120, 40)])
    g = tones(GOLD)
    p.poly([(118, 28), (138, 40), (118, 52)], g["base"], g["line"])
    tassel(p, 146, 38, 30)
    sparkle(p, 30, 12, GLINT, 4)
    return p.finish()


def physicians_flag():
    """A white doctor's flag with a green cross; the Minor Healing Pill hangs from its corner."""
    p = Pen(80, 160)
    pole(p, 12, 12, 156)
    cloth(p, 12, 12, 92, 58, "f4eedc", tails=False)
    g = tones("3f9b4b")
    p.poly([(36, 28), (52, 28), (52, 76), (36, 76)], g["base"], g["line"])
    p.poly([(20, 44), (68, 44), (68, 60), (20, 60)], g["base"], g["line"])
    p.poly([(38, 30), (50, 30), (50, 74), (38, 74)], g["base"])
    p.line([(66, 92), (66, 112)], tones(GOLD)["line"], 3)
    glossy(p, GREEN, 11, (66, 124), glow=(190, 250, 200))
    return p.finish()


def iron_mane_lion():
    """A guardian lion with an iron mane, its paw on a bronze ball, as guardian lions sit; the ball is
    the Iron Skin Pill."""
    p = Pen(160)
    fill(p, [(4, 146), (116, 146), (116, 158), (4, 158)], "5d6274", light=[(6, 147), (114, 147), (114, 149), (6, 149)])
    body = tones("8f98a6")
    p.poly([(12, 146), (16, 92), (64, 86), (76, 146)], body["base"], body["line"])
    p.poly([(56, 88), (64, 86), (76, 146), (60, 146)], body["shadow"])
    for x in (20, 44):
        fill(p, [(x, 112), (x + 16, 112), (x + 16, 146), (x, 146)], "8f98a6",
             shade=[(x + 11, 112), (x + 16, 112), (x + 16, 146), (x + 11, 146)])
        for k in range(3):
            p.line([(x + 3 + k * 5, 140), (x + 3 + k * 5, 146)], body["line"], 1)
    fill(p, [(60, 104), (100, 112), (100, 126), (60, 122)], "8f98a6")
    ball(p, 118, 124, 26, 26, BRONZE)
    p.line([(94, 124), (142, 124)], tones(IRON)["base"], 4)
    for x in (104, 118, 132):
        p.ell((x - 2, 122, x + 2, 126), tones(GOLD)["base"])
    mn = tones("4b4f5c")
    for k in range(12):
        a = math.radians(k * 30)
        x, y = 40 + 30 * math.cos(a), 46 + 30 * math.sin(a)
        p.ell((x - 12, y - 12, x + 12, y + 12), mn["base"], mn["line"])
        p.d.arc((x - 9, y - 9, x + 7, y + 7), 160, 290, fill=mn["light"] + (255,), width=2)
    for x in (20, 60):
        p.ell((x - 8, 16, x + 8, 30), body["base"], body["line"])
    fc = tones("b4bac4")
    p.ell((18, 24, 62, 70), fc["base"], fc["line"])
    p.d.chord((18, 24, 62, 70), 10, 170, fill=fc["shadow"] + (255,))
    for x in (30, 50):
        p.line([(x - 7, 36), (x + 5, 38) if x < 40 else (x - 5, 38)], mn["base"], 3)
        p.ell((x - 4, 40, x + 4, 48), (250, 245, 230), OUTLINE)
        p.ell((x - 1, 42, x + 3, 47), OUTLINE)
    p.ell((32, 50, 48, 60), fc["light"], fc["line"])
    p.poly([(35, 50), (45, 50), (40, 56)], OUTLINE)
    p.poly([(28, 60), (52, 60), (48, 68), (32, 68)], tones(RED)["base"], OUTLINE)
    for x in (33, 47):
        p.poly([(x - 2, 60), (x + 2, 60), (x, 64)], (250, 248, 236))
    sparkle(p, 150, 92, GLINT, 4)
    return p.finish()


def flood_banner():
    """A dark blue banner of waves; water pours off its edge into a muddy pool at its foot."""
    p = Pen(80, 160)
    pole(p, 12, 12, 116)
    b = fill(p, [(16, 10), (72, 16), (72, 86), (16, 80)], "2b4f9c",
             shade=[(60, 14), (72, 16), (72, 86), (60, 84)])
    for y in (30, 50, 70):
        wave_line(p, 20, 68, y, tones(ICE)["base"], 4, 4, 3)
    w = tones(BLUE)
    for x in (30, 48, 64):
        path = [(x, 84), (x - 4, 112), (x + 2, 138)]
        p.line(path, w["line"], 7)
        p.line(path, w["base"], 4)
        p.line(path[:2], w["light"], 1)
    m = tones("6a4a2a")
    p.ell((2, 136, 78, 158), m["base"], m["line"])
    p.ell((10, 138, 70, 150), tones(BLUE)["base"])
    return p.finish()


def bixi_stone_tortoise():
    """A bixi: the stone tortoise that carries a stele on its back, the stele carved with deeds."""
    p = Pen(160)
    st = tones(STONE)
    for box in ((126, 96, 156, 126), (8, 134, 40, 156), (100, 134, 132, 156)):
        p.ell(box, st["base"], st["line"])
    p.ell((142, 104, 148, 110), OUTLINE)
    ball(p, 74, 118, 66, 34, STONE)
    hexes(p, [(36, 118, 14), (74, 122, 16), (112, 118, 14)], st["shadow"], st["line"])
    sl = tones("6d6a64")
    p.poly([(46, 18), (104, 18), (104, 100), (46, 100)], sl["base"], sl["line"])
    p.poly([(92, 18), (104, 18), (104, 100), (92, 100)], sl["shadow"])
    p.ell((40, 4, 110, 30), sl["base"], sl["line"])
    p.d.arc((44, 6, 90, 26), 190, 260, fill=sl["light"] + (255,), width=3)
    for y in range(38, 94, 10):
        p.line([(56, y), (86, y)], sl["line"], 2)
    p.ell((66, 12, 84, 22), sl["shadow"])
    return p.finish()


def treasury_flag():
    """A gold flag with a coin on it; more coins hang on red cords from its bottom edge."""
    p = Pen(80, 160)
    pole(p, 12, 12, 156)
    cloth(p, 12, 12, 76, 58, "f7d14e", tails=False)
    coin(p, 42, 42, 18, "c4932c")
    for x, y in ((28, 100), (48, 110), (66, 96)):
        cord(p, [(x, 76), (x, y - 10)], 2)
        coin(p, x, y, 9)
    sparkle(p, 70, 4, GLINT, 4)
    return p.finish()


def creeping_vine_banner():
    """A green banner whose pole is wrapped in vine; the vine creeps along the ground and sprouts a
    second small flag."""
    p = Pen(160)
    pole(p, 14, 12, 150)
    cloth(p, 14, 12, 66, 52, "3f9b4b")
    leaf(p, 42, 36, 14, "8fdc5a", 0)
    vine(p, [(14, 150), (22, 120), (8, 96), (22, 72)])
    vine(p, [(20, 150), (60, 136), (96, 150), (126, 128)])
    pole(p, 132, 98, 156, "8fdc5a")
    lf = tones("6fbe5a")
    p.poly([(135, 98), (158, 108), (135, 120)], lf["base"], lf["line"])
    return p.finish()


def ember_crow_banner():
    """A deep red banner with a sun on it; a dark crow perches on the pole top and embers drift off it."""
    p = Pen(80, 160)
    pole(p, 12, 40, 156)
    cloth(p, 12, 42, 118, 56, "8c2533")
    glossy(p, "f2a03a", 13, (40, 72), glow=(255, 200, 110))
    perched_bird(p, 24, 22, "4b4f5c", RED, beak=ORANGE, s=0.9)
    for x, y in ((62, 128), (34, 136), (70, 100)):
        p.ell((x - 3, y - 3, x + 3, y + 3), tones(ORANGE)["base"])
        p.px(x, y - 1, (255, 230, 150))
    return p.finish()


def fox_fire_banner():
    """A red banner cut like a fox's tail with a white tip, a fox face on it, blue-hearted fox fire round it."""
    p = Pen(80, 160)
    pole(p, 12, 12, 156)
    r = tones(RED)
    p.poly([(16, 10), (66, 16), (76, 76), (56, 116), (58, 90), (40, 100), (16, 76)], r["base"], r["line"])
    p.poly([(56, 16), (66, 16), (76, 76), (60, 80)], r["shadow"])
    w = tones(CREAM)
    p.poly([(58, 78), (76, 76), (56, 116)], w["base"], w["line"])
    f = tones(ORANGE)
    p.poly([(24, 30), (32, 14), (38, 30), (46, 30), (52, 14), (60, 30), (42, 56)], f["base"], f["line"])
    p.poly([(32, 40), (52, 40), (42, 56)], w["base"])
    for x in (34, 50):
        p.ell((x - 2, 32, x + 2, 36), OUTLINE)
    for x, y in ((34, 86), (62, 140), (30, 134)):
        flame(p, x, y, 16, "6fc6e8")
    return p.finish()


def storm_hawk_banner():
    """A purple storm banner with a bolt; the Thunder Hawk perches on the pole top, calling down lightning."""
    p = Pen(80, 160)
    pole(p, 12, 42, 156)
    cloth(p, 12, 44, 122, 56, "5b3a8c")
    bolt(p, [(50, 54), (34, 80), (50, 86), (34, 112)], 4)
    perched_bird(p, 24, 22, PURPLE, "5b3a8c", beak=GOLD, s=0.9)
    bolt(p, [(48, 12), (56, 4), (52, 2), (62, 0)], 2)
    return p.finish()


ITEMS = {
    # Sword
    "mending_needle": mending_needle, "ironhide_pike": ironhide_pike, "tidal_glaive": tidal_glaive,
    "shellback_greatsword": shellback_greatsword, "coin_sword": coin_sword,
    # Alchemy
    "bellows_furnace": bellows_furnace, "jade_marrow_pill": jade_marrow_pill, "blood_qi_pill": blood_qi_pill,
    "copper_skin_pill": copper_skin_pill, "spirit_dew_pill": spirit_dew_pill,
    "tortoise_longevity_elixir": tortoise_longevity_elixir, "spirit_herb_chest": spirit_herb_chest,
    "withering_vine_pill": withering_vine_pill, "golden_crow_pill": golden_crow_pill,
    "fox_pearl_pill": fox_pearl_pill, "thunderbird_pellet": thunderbird_pellet,
    # Mage
    "wind_and_thunder_scroll": wind_and_thunder_scroll, "jade_slip": jade_slip, "snow_lotus": snow_lotus,
    "iron_skin_sutra": iron_skin_sutra, "frozen_dew_scroll": frozen_dew_scroll, "luo_shu_shell": luo_shu_shell,
    "divination_scroll": divination_scroll, "evergreen_sutra": evergreen_sutra, "firebird_scroll": firebird_scroll,
    "paper_fox": paper_fox,
    # Formation
    "cutting_wind_pennant": cutting_wind_pennant, "jade_array_disc": jade_array_disc,
    "physicians_flag": physicians_flag, "iron_mane_lion": iron_mane_lion, "flood_banner": flood_banner,
    "bixi_stone_tortoise": bixi_stone_tortoise, "treasury_flag": treasury_flag,
    "creeping_vine_banner": creeping_vine_banner, "ember_crow_banner": ember_crow_banner,
    "fox_fire_banner": fox_fire_banner, "storm_hawk_banner": storm_hawk_banner,
}


def item_art(item_id):
    return _item_art(sys.modules[__name__], item_id)


def main(out_dir):
    contact_sheet(sys.modules[__name__], "M48 Evolved Items", f"{out_dir}/m48-lantern-items.png", right="Lantern")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/m48")
