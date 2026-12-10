"""Lantern pixel art for the Alchemy Sect's 14 Evolved Items and the 3 Evolved Items no Sect owns,
M47 step 4 (GDD 14ab).

Each is one new object in which a trait of each ingredient shows, drawn from the concepts signed off
on 2026-12-09 (docs/m47-alchemy-evolved-draft.md, docs/m47-shared-evolved-draft.md,
docs/concept-art/m47/). Footprints are unchanged. See lantern_evolved for the scale and clearing.

Contact sheet:  python3 tools/lantern_evolved_alchemy.py docs/concept-art/m47
"""
import math
import sys

import lantern_enemies as le
from lantern_art import sparkle
from lantern_cultivators import OUTLINE, Pen, tones
from lantern_evolved import (GLINT, GOLD, INK, bolt, contact_sheet, flame, glossy, item_art as _item_art,
                             leaf, paper, rod, text_lines)

PURPLE, RED, GREEN, JADE = "9c60d8", "d9473d", "4fae6a", "3f9b4b"


def thunderfire_pill():
    """One capsule, half fire, half thunder, a crackling seam where the two pills fused."""
    p = Pen(160, 80)
    red, pur = tones("d9473d"), tones(PURPLE)
    p.ell((20, 14, 140, 66), red["line"])
    p.d.pieslice((22, 16, 138, 64), 90, 270, fill=red["base"] + (255,))
    p.d.pieslice((22, 16, 138, 64), 270, 450, fill=pur["base"] + (255,))
    p.d.chord((22, 16, 138, 64), 20, 160, fill=(0, 0, 0, 0))
    p.d.pieslice((22, 16, 138, 64), 90, 160, fill=red["shadow"] + (255,))
    p.d.pieslice((22, 16, 138, 64), 20, 90, fill=pur["shadow"] + (255,))
    p.ell((26, 22, 134, 56), red["base"])
    p.d.pieslice((26, 22, 134, 56), 270, 450, fill=pur["base"] + (255,))
    p.d.arc((32, 22, 76, 46), 190, 260, fill=red["light"] + (255,), width=3)
    p.d.arc((84, 22, 128, 46), 200, 300, fill=pur["light"] + (255,), width=3)
    p.ell((40, 26, 46, 32), GLINT)
    bolt(p, [(82, 12), (74, 30), (88, 44), (78, 68)], 3)
    for x, y, h in ((14, 44, 18), (24, 30, 14), (18, 60, 10)):
        flame(p, x, y, h)
    for pts in ([(140, 22), (148, 14), (146, 24), (156, 18)], [(144, 52), (152, 60), (148, 62), (156, 70)]):
        bolt(p, pts, 1)
    return p.finish()


def spirit_spring_pill():
    """A jade-green pill floating over a little spring that wells up inside the Herb Basket's rim."""
    p = Pen(80, 160)
    wv, water = tones("c4a26a"), tones("5aa9e6")
    p.poly([(8, 124), (72, 124), (64, 154), (16, 154)], wv["base"], wv["line"])
    p.poly([(54, 124), (72, 124), (64, 154), (52, 154)], wv["shadow"])
    for y in range(130, 154, 7):
        p.line([(12, y), (68, y)], wv["line"])
    for x in (22, 34, 46, 58):
        p.line([(x, 126), (x + 1, 152)], wv["light"])
    p.ell((6, 112, 74, 130), wv["shadow"], wv["line"])
    p.ell((12, 114, 68, 128), water["base"], water["line"])
    p.d.line([(40, 120), (40, 82)], fill=(160, 220, 255, 90), width=10)
    p.line([(40, 120), (40, 84)], water["light"], 3)
    for x, y in ((24, 104), (56, 100), (32, 92), (50, 86)):
        p.ell((x - 3, y - 3, x + 3, y + 3), water["light"], water["line"])
    glossy(p, "6fd08a", 22, (40, 54), glow=(170, 255, 200))
    for k in range(3):
        a = k * 2.1
        pts = [(40 + math.cos(a + s / 6) * (5 + s), 54 + math.sin(a + s / 6) * (5 + s)) for s in range(0, 12, 2)]
        p.line(pts, (235, 255, 240), 2)
    leaf(p, 14, 30, 12, GREEN, -40)
    leaf(p, 66, 72, 12, GREEN, 30)
    sparkle(p, 64, 18, (220, 255, 230), 3)
    return p.finish()


def nine_heavens_thunder_pill():
    """A thunder pill with a cinnabar-red core ringed by nine sparks; two bolts leap out of it, one up,
    one sideways."""
    p = Pen(160)
    bolt(p, [(40, 86), (28, 64), (50, 48), (32, 26), (46, 4)], 5)
    bolt(p, [(70, 116), (96, 98), (110, 124), (132, 104), (158, 116)], 5)
    glossy(p, PURPLE, 28, (40, 116))
    core = tones("d9473d")
    p.ell((30, 106, 50, 126), core["base"], core["line"])
    p.ell((34, 110, 40, 116), (255, 190, 160))
    for i in range(9):
        t = math.radians(i * 40 + 10)
        sparkle(p, 40 + 35 * math.cos(t), 116 + 35 * math.sin(t), (255, 240, 150), 2)
    return p.finish()


def heaven_fire_cauldron():
    """A great bronze cauldron on its fire; the Nine Heavens Thunder Pill sits on the lid as its finial."""
    p = Pen(160, 240)
    br, dark, fire = tones("b07a3a"), tones(WOOD_DARK), tones("f28c33")
    for x in (34, 80, 126):
        p.poly([(x - 9, 170), (x + 9, 170), (x + 6, 214), (x - 6, 214)], dark["base"], dark["line"])
    for x, h in ((80, 34), (52, 22), (108, 22), (34, 14), (126, 14)):
        flame(p, x, 236, h)
    p.poly([(14, 108), (146, 108), (140, 156), (114, 186), (46, 186), (20, 156)], br["base"], br["line"])
    p.poly([(104, 108), (146, 108), (140, 156), (114, 186), (96, 186)], br["shadow"])
    p.line([(24, 116), (30, 160)], br["light"], 3)
    for x in (50, 80, 110):
        p.line([(x - 8, 140), (x + 8, 160)], tones("8c2533")["base"], 3)
    gold = tones("d9a63a")
    p.poly([(4, 98), (156, 98), (156, 112), (4, 112)], gold["base"], gold["line"])
    p.line([(6, 100), (154, 100)], gold["light"], 2)
    for hx in (4, 156):
        p.ell((hx - 9, 88, hx + 9, 116), gold["shadow"], gold["line"])
    p.poly([(22, 98), (40, 70), (80, 58), (120, 70), (138, 98)], br["base"], br["line"])
    p.poly([(80, 58), (120, 70), (138, 98), (80, 98)], br["shadow"])
    p.line([(32, 92), (46, 72)], br["light"], 2)
    for x, y in ((26, 62), (138, 64)):
        for dx, r in ((-8, 9), (6, 11), (16, 7)):
            p.ell((x + dx - r, y - r, x + dx + r, y + r), (190, 196, 210))
        p.ell((x - 12, y - 8, x + 2, y - 2), (236, 238, 244))
    glossy(p, PURPLE, 20, (80, 38), glow=(214, 180, 255))
    p.ell((74, 32, 86, 44), tones("d9473d")["base"])
    bolt(p, [(66, 26), (56, 18), (60, 12), (50, 4)], 2)
    bolt(p, [(94, 26), (104, 18), (100, 12), (112, 2)], 2)
    return p.finish()


WOOD_DARK = "5c3b21"


def rebirth_elixir():
    """A round green flask swirled with nine turns, a new sprout from the stopper; spring water beads on it."""
    p = Pen(160)
    glass, liq, cork = (200, 236, 220), tones("3f9b4b"), tones("b07a4a")
    p.poly([(64, 26), (96, 26), (96, 62), (64, 62)], glass, (100, 150, 130))
    p.ell((22, 50, 138, 156), glass, (100, 150, 130))
    p.ell((28, 62, 132, 152), liq["base"])
    p.d.chord((28, 62, 132, 152), 10, 170, fill=liq["shadow"] + (255,))
    for r in range(8, 46, 5):
        p.d.arc((80 - r, 104 - r * 0.9, 80 + r, 104 + r * 0.9), r * 20, r * 20 + 250, fill=(227, 230, 160, 255), width=2)
    glossy(p, "8fe07a", 9, (80, 104))
    p.line([(70, 30), (70, 60)], (240, 255, 250), 2)
    p.d.arc((30, 58, 92, 128), 160, 240, fill=(240, 255, 250, 255), width=4)
    p.poly([(60, 14), (100, 14), (100, 30), (60, 30)], cork["base"], cork["line"])
    p.line([(62, 16), (98, 16)], cork["light"])
    stem = tones(GREEN)
    p.line([(80, 14), (78, 2)], stem["line"], 4)
    p.line([(80, 14), (78, 2)], stem["base"], 2)
    leaf(p, 62, 6, 14, GREEN, -15)
    leaf(p, 96, 6, 14, GREEN, 15)
    water = tones("8fd8f0")
    for x, y, r in ((28, 128, 4), (138, 116, 5), (124, 66, 4), (36, 80, 3)):
        p.ell((x - r, y - r, x + r, y + r), water["base"], water["line"])
        p.px(x - 1, y - 1, GLINT)
    return p.finish()


def foundation_pill():
    """Two Qi Condensing Pills set one on the other on a stone plinth, like the first course of a building."""
    p = Pen(80, 160)
    st, wood = tones("a7adb8"), tones("e3c493")
    p.poly([(8, 132), (72, 132), (72, 154), (8, 154)], st["base"], st["line"])
    p.poly([(56, 132), (72, 132), (72, 154), (56, 154)], st["shadow"])
    p.line([(10, 134), (70, 134)], st["light"], 2)
    p.line([(40, 136), (40, 152)], st["line"])
    p.poly([(18, 106), (62, 106), (62, 132), (18, 132)], wood["base"], wood["line"])
    p.poly([(52, 106), (62, 106), (62, 132), (52, 132)], wood["shadow"])
    p.line([(20, 108), (60, 108)], wood["light"], 2)
    glossy(p, "8fd8f0", 24, (40, 80), glow=(170, 235, 255))
    p.line([(36, 52), (44, 52)], tones(GOLD)["base"], 4)
    glossy(p, "8fd8f0", 18, (40, 32), glow=(170, 235, 255))
    for c, r in (((40, 80), 24), ((40, 32), 18)):
        for k in range(2):
            a = k * 3.1
            pts = [(c[0] + math.cos(a + s / 6) * (4 + s), c[1] + math.sin(a + s / 6) * (4 + s)) for s in range(0, r - 8, 2)]
            p.line(pts, (240, 255, 255), 2)
    return p.finish()


def toad_venom_pill():
    """The Cauldron Toad, tongue stretched out with the Venom Pill stuck to its tip, dripping."""
    p = Pen(160, 80)
    g, belly, gold = tones("4fae6a"), tones("c9e8a0"), tones("f7d14e")
    for x, s in ((10, 1), (62, -1)):
        p.poly([(x, 70), (x + s * 12, 56), (x + s * 18, 70), (x + s * 8, 76)], g["shadow"], g["line"])
    p.ell((8, 28, 66, 76), g["base"], g["line"])
    p.d.chord((8, 28, 66, 76), -20, 120, fill=g["shadow"] + (255,))
    p.ell((20, 48, 50, 76), belly["base"], belly["line"])
    for ex in (20, 50):
        p.ell((ex - 9, 14, ex + 9, 32), g["base"], g["line"])
        p.ell((ex - 5, 18, ex + 5, 28), gold["base"], OUTLINE)
        p.line([(ex - 3, 23), (ex + 3, 23)], OUTLINE, 2)
        p.px(ex - 2, 20, GLINT)
    p.d.arc((16, 36, 58, 56), 20, 160, fill=gold["base"] + (255,), width=2)
    pink = tones("f28db3")
    p.line([(56, 44), (80, 38), (104, 36), (118, 38)], pink["line"], 7)
    p.line([(56, 44), (80, 38), (104, 36), (118, 38)], pink["base"], 4)
    glossy(p, JADE, 20, (134, 36))
    drop = tones("a6e07a")
    p.poly([(134, 24), (140, 36), (137, 42), (131, 42), (128, 36)], drop["base"], drop["line"])
    for x, y in ((128, 62), (138, 72)):
        p.poly([(x, y - 6), (x + 4, y), (x, y + 4), (x - 4, y)], drop["base"], drop["line"])
    return p.finish()


def bone_forging_pill():
    """A pill forged into a white bone, crusted with whetstone grit, the pill set in its middle."""
    p = Pen(80, 160)
    b = tones("f0eadc")
    for y in (18, 142):
        for x in (26, 54):
            p.ell((x - 15, y - 15, x + 15, y + 15), b["base"], b["line"])
    p.poly([(28, 16), (52, 16), (52, 144), (28, 144)], b["base"])
    p.line([(28, 30), (28, 130)], b["line"])
    p.line([(52, 30), (52, 130)], b["line"])
    p.poly([(44, 24), (52, 24), (52, 136), (44, 136)], b["shadow"])
    p.line([(32, 30), (32, 130)], b["light"], 2)
    for x, y in ((14, 12), (18, 146), (60, 140)):
        p.ell((x - 3, y - 3, x + 3, y + 3), b["light"])
    grit = tones("8a7a62")
    for x, y in ((36, 40), (44, 52), (34, 62), (46, 104), (36, 112), (42, 124), (48, 36)):
        p.ell((x - 2, y - 2, x + 2, y + 2), grit["base"])
    glossy(p, "aeb4c0", 15, (40, 80))
    p.poly([(36, 65), (44, 65), (44, 95), (36, 95)], tones("5d6274")["base"], tones("5d6274")["line"])
    return p.finish()


def golden_body_pill():
    """A small gold statue of a cultivator in meditation; the Golden Core Pill is its belly, iron bones its base."""
    p = Pen(80, 160)
    gold, iron = tones("f2c94c"), tones("8a90a0")
    p.d.arc((6, 10, 74, 78), 200, 340, fill=gold["light"] + (255,), width=3)
    p.ell((6, 134, 74, 156), iron["base"], iron["line"])
    p.poly([(6, 142), (74, 142), (74, 148), (6, 148)], iron["base"])
    p.line([(10, 140), (70, 140)], iron["light"], 2)
    for x in (18, 40, 62):
        p.ell((x - 5, 144, x + 5, 152), iron["shadow"])
    p.poly([(8, 138), (24, 104), (40, 64), (56, 104), (72, 138)], gold["base"], gold["line"])
    p.poly([(40, 64), (56, 104), (72, 138), (40, 138)], gold["shadow"])
    p.poly([(6, 126), (74, 126), (70, 142), (10, 142)], gold["base"], gold["line"])
    p.ell((26, 26, 54, 58), gold["base"], gold["line"])
    p.d.chord((26, 26, 54, 58), -30, 120, fill=gold["shadow"] + (255,))
    p.ell((34, 16, 46, 30), gold["base"], gold["line"])
    for x in (34, 46):
        p.line([(x - 3, 42), (x + 3, 42)], gold["line"], 2)
    p.line([(30, 34), (36, 32)], gold["light"], 2)
    glossy(p, "f7d14e", 12, (40, 108), glow=(255, 230, 120))
    p.line([(22, 104), (30, 112)], gold["line"], 3)
    p.line([(58, 104), (50, 112)], gold["line"], 3)
    return p.finish()


def hundred_venom_gu():
    """A blue gu centipede crawling out of the venom pill, its head crowned with nightshade-purple mandibles."""
    p = Pen(160)
    pts = [(40, 14), (36, 40), (46, 66), (36, 92), (52, 120), (82, 124), (110, 116), (138, 124)]
    body, dark = tones("4f8ce0"), tones("2b4f9c")
    for i, (x, y) in enumerate(pts[::-1]):
        nx, ny = pts[::-1][min(i + 1, len(pts) - 1)]
        a = math.atan2(ny - y, nx - x) + math.pi / 2
        for s in (1, -1):
            p.line([(x, y), (x + s * 18 * math.cos(a), y + s * 18 * math.sin(a) + 4)], OUTLINE, 3)
        t = dark if i % 2 else body
        p.ell((x - 13, y - 12, x + 13, y + 12), t["base"], t["line"])
        p.ell((x - 8, y - 9, x + 2, y - 3), t["light"])
    glossy(p, JADE, 16, (146, 132))
    head = tones("6a3fa0")
    x, y = pts[0]
    for s in (1, -1):
        p.poly([(x + s * 6, y - 4), (x + s * 18, y - 14), (x + s * 12, y + 4)], head["base"], head["line"])
    p.ell((x - 12, y - 10, x + 12, y + 12), body["base"], body["line"])
    for s in (1, -1):
        p.ell((x + s * 6 - 3, y - 4, x + s * 6 + 3, y + 2), (255, 232, 110), OUTLINE)
    return p.finish()


def jade_viper():
    """A bamboo-green viper, its body jointed like bamboo, a nightshade flower on its head and fangs dripping."""
    p = Pen(240, 80)
    t = tones("6fae48")
    le.body_tube(p, [(6, 60), (40, 30), (76, 56), (112, 28), (148, 52), (180, 36)],
                 [4, 12, 14, 14, 14, 13], t, "d8e8a0", bands=12, n=120)
    for x, y in ((40, 30), (76, 56), (112, 28), (148, 52)):
        p.line([(x - 2, y - 9), (x + 2, y + 9)], t["line"], 3)
    p.poly([(176, 24), (206, 22), (230, 32), (226, 44), (204, 50), (176, 48)], t["base"], t["line"])
    p.poly([(180, 44), (204, 50), (226, 44), (210, 44)], t["shadow"])
    le.eye(p, 204, 30, w=5)
    w = tones("f6f1e6")
    for x in (218, 224):
        p.poly([(x - 2, 46), (x + 2, 46), (x, 56)], w["base"], w["line"])
    drop = tones("a6e07a")
    p.poly([(224, 60), (227, 66), (224, 70), (221, 66)], drop["base"], drop["line"])
    fl = tones("9c6bd8")
    for dx, dy in ((-7, 0), (7, 0), (0, -7), (0, 7)):
        p.ell((192 + dx - 6, 14 + dy - 6, 192 + dx + 6, 14 + dy + 6), fl["base"], fl["line"])
    p.ell((188, 10, 196, 18), (247, 209, 78))
    return p.finish()


def diamond_body_pill():
    """A gold bell whose clapper is a diamond-faceted pill; its striker rests beside it."""
    p = Pen(160)
    gold, cord, ice = tones("f2c94c"), tones("d9473d"), tones("a8e8f8")
    p.line([(40, 2), (40, 16)], cord["base"], 4)
    p.ell((30, 12, 50, 26), gold["shadow"], gold["line"])
    p.poly([(22, 24), (58, 24), (64, 92), (76, 124), (4, 124), (16, 92)], gold["base"], gold["line"])
    p.poly([(46, 24), (58, 24), (64, 92), (76, 124), (54, 124)], gold["shadow"])
    p.line([(24, 32), (18, 110)], gold["light"], 4)
    for y in (50, 70):
        p.line([(20, y), (60, y)], gold["line"], 2)
    p.poly([(2, 120), (78, 120), (78, 130), (2, 130)], gold["base"], gold["line"])
    p.poly([(40, 118), (54, 134), (40, 156), (26, 134)], ice["base"], ice["line"])
    p.poly([(40, 118), (54, 134), (40, 156)], ice["shadow"])
    p.line([(26, 134), (54, 134)], ice["line"])
    p.px(34, 128, GLINT)
    wood = tones("9c6b3b")
    p.poly([(82, 124), (140, 116), (142, 124), (84, 132)], wood["base"], wood["line"])
    p.line([(84, 126), (138, 119)], wood["light"])
    p.ell((134, 104, 158, 136), wood["shadow"], wood["line"])
    p.ell((138, 108, 148, 120), wood["light"])
    for r in (26, 40):
        p.d.arc((40 - r, 74 - r, 40 + r, 74 + r), 300, 360, fill=gold["light"] + (255,), width=2)
    sparkle(p, 66, 142, (230, 250, 255), 3)
    return p.finish()


def pill_refining_codex():
    """The Thousand Herbs Manual as a tall scroll with a cauldron diagram, pill recipes, and pressed herbs."""
    p = Pen(80, 240)
    paper(p, (14, 16, 66, 222))
    cau = tones("7a8a5a")
    p.ell((26, 40, 54, 70), cau["base"], cau["line"])
    p.poly([(22, 40), (58, 40), (58, 46), (22, 46)], cau["base"], cau["line"])
    for x in (30, 50):
        p.line([(x, 68), (x - 2, 76)], cau["line"], 2)
    for k, c in enumerate(("d9473d", "6fd08a", "4f8ce0")):
        glossy(p, c, 6, (26 + k * 14, 96))
    text_lines(p, 22, 56, 116, 200, 10)
    leaf(p, 56, 130, 12, GREEN, -30)
    leaf(p, 24, 172, 11, JADE, 20)
    leaf(p, 54, 196, 10, GREEN, -10)
    rod(p, 10, 70, 8)
    rod(p, 10, 70, 218)
    t = tones("3f9b4b")
    p.poly([(35, 228), (45, 228), (45, 238), (40, 235), (35, 238)], t["base"], t["line"])
    return p.finish()


def vermilion_cinnabar_pill():
    """A red cinnabar pill flying like a comet, rings of fire trailing behind it."""
    p = Pen(160, 80)
    fire, red = tones("f28c33"), tones("d9473d")
    p.poly([(6, 40), (70, 18), (110, 26), (110, 54), (70, 62)], fire["shadow"])
    p.poly([(26, 40), (76, 24), (110, 30), (110, 50), (76, 56)], fire["base"])
    p.poly([(56, 40), (84, 32), (110, 36), (110, 44), (84, 48)], (255, 230, 150))
    for k, x in enumerate((30, 52, 74, 94)):
        r = 8 + k * 4
        p.d.ellipse((x - r * 0.35, 40 - r, x + r * 0.35, 40 + r), outline=(247, 209, 78, 255), width=2)
    glossy(p, "c0392b", 26, (124, 40), glow=(255, 160, 120))
    gold = tones("f7d14e")
    p.d.arc((104, 20, 144, 60), 20, 160, fill=gold["base"] + (255,), width=3)
    p.ell((119, 35, 129, 45), gold["base"], gold["line"])
    return p.finish()


# MARK: the Evolved Items no Sect owns

def greater_healing_pill():
    """Two Minor Healing Pills fused into one gourd-shaped pill with a white cross."""
    p = Pen(80, 160)
    g = tones("4fae6a")
    p.ell((16, 10, 64, 60), g["base"], g["line"])
    p.ell((6, 62, 74, 152), g["base"], g["line"])
    p.poly([(28, 48), (52, 48), (52, 70), (28, 70)], g["base"])
    p.line([(28, 52), (28, 66)], g["line"])
    p.line([(52, 52), (52, 66)], g["line"])
    p.d.chord((6, 62, 74, 152), -30, 150, fill=g["shadow"] + (255,))
    p.d.chord((16, 10, 64, 60), -30, 150, fill=g["shadow"] + (255,))
    p.ell((10, 64, 70, 140), g["base"])
    p.ell((19, 12, 61, 52), g["base"])
    p.d.arc((22, 16, 50, 44), 190, 260, fill=g["light"] + (255,), width=3)
    p.d.arc((14, 70, 56, 120), 190, 260, fill=g["light"] + (255,), width=3)
    p.ell((24, 20, 32, 28), GLINT)
    w = tones("f6f1e6")
    p.poly([(35, 84), (45, 84), (45, 98), (59, 98), (59, 108), (45, 108), (45, 122), (35, 122), (35, 108), (21, 108),
            (21, 98), (35, 98)], w["base"], w["line"])
    return p.finish()


def black_tortoise_shell():
    """The Black Tortoise's shell with its serpent coiling down beside it; the Qi Gourd hangs from its tail."""
    p = Pen(160, 240)
    sh, sc = tones("3f6b4a"), tones("2b4f9c")
    p.ell((8, 8, 152, 142), sh["base"], sh["line"])
    p.d.chord((8, 8, 152, 142), -20, 160, fill=sh["shadow"] + (255,))
    p.ell((16, 12, 144, 126), sh["base"])
    lit = tones("5a8f62")
    for x, y, r in ((80, 66, 20), (44, 50, 15), (116, 50, 15), (48, 96, 15), (112, 96, 15), (80, 26, 12)):
        pts = [(x + r * math.cos(math.radians(a)), y + r * 0.85 * math.sin(math.radians(a))) for a in range(0, 360, 60)]
        p.poly(pts, lit["base"], sh["line"])
        p.line(pts[3:5], lit["light"], 2)
    p.d.arc((22, 18, 100, 80), 200, 260, fill=lit["light"] + (255,), width=3)
    le.body_tube(p, [(140, 104), (126, 144), (80, 148), (44, 158), (32, 186), (46, 210)],
                 [6, 12, 13, 13, 12, 10], sc, "8fc8e8", bands=10, n=100)
    p.poly([(36, 204), (58, 202), (66, 214), (56, 224), (38, 220)], sc["base"], sc["line"])
    le.eye(p, 52, 208, w=4)
    p.line([(64, 216), (72, 220)], (217, 71, 61), 2)
    gd, cord = tones("e3c493"), tones("d9473d")
    p.line([(18, 150), (18, 170)], cord["base"], 2)
    p.ell((8, 166, 28, 186), gd["base"], gd["line"])
    p.ell((2, 180, 34, 222), gd["base"], gd["line"])
    p.d.chord((2, 180, 34, 222), -20, 140, fill=gd["shadow"] + (255,))
    p.ell((6, 186, 14, 196), gd["light"])
    p.poly([(12, 160), (24, 160), (24, 166), (12, 166)], cord["base"], cord["line"])
    return p.finish()


def jade_fortune_charm():
    """A jade bi disc with a coin's square hole, tied with a red cord and tassel."""
    p = Pen(160, 80)
    j, gold, red = tones("4fae6a"), tones("f7d14e"), tones("d9473d")
    p.ell((8, 6, 76, 74), j["base"], j["line"])
    p.d.chord((8, 6, 76, 74), -30, 150, fill=j["shadow"] + (255,))
    p.ell((12, 8, 72, 66), j["base"])
    p.d.ellipse((20, 14, 64, 66), outline=j["light"] + (255,), width=2)
    p.d.arc((14, 10, 60, 56), 190, 260, fill=(220, 255, 220, 255), width=3)
    for dx, dy in ((-18, 0), (18, 0), (0, -18), (0, 18)):
        p.poly([(42 + dx - 4, 40 + dy - 4), (42 + dx + 4, 40 + dy - 4), (42 + dx + 4, 40 + dy + 4),
                (42 + dx - 4, 40 + dy + 4)], gold["base"], gold["line"])
    p.poly([(33, 31), (51, 31), (51, 49), (33, 49)], OUTLINE)
    p.d.rectangle((35, 33, 49, 47), fill=(0, 0, 0, 0))
    p.line([(76, 40), (106, 40)], red["line"], 5)
    p.line([(76, 40), (106, 40)], red["base"], 3)
    p.ell((104, 30, 124, 50), gold["base"], gold["line"])
    p.ell((108, 34, 114, 40), gold["light"])
    p.poly([(114, 48), (100, 76), (132, 76)], red["base"], red["line"])
    p.poly([(114, 48), (118, 76), (132, 76)], red["shadow"])
    for x in (106, 114, 122):
        p.line([(114, 52), (x, 74)], red["line"])
    return p.finish()


ALCHEMY = {
    "thunderfire_pill": thunderfire_pill, "spirit_spring_pill": spirit_spring_pill,
    "nine_heavens_thunder_pill": nine_heavens_thunder_pill, "heaven_fire_cauldron": heaven_fire_cauldron,
    "rebirth_elixir": rebirth_elixir, "foundation_pill": foundation_pill, "toad_venom_pill": toad_venom_pill,
    "bone_forging_pill": bone_forging_pill, "golden_body_pill": golden_body_pill,
    "hundred_venom_gu": hundred_venom_gu, "jade_viper": jade_viper, "diamond_body_pill": diamond_body_pill,
    "pill_refining_codex": pill_refining_codex, "vermilion_cinnabar_pill": vermilion_cinnabar_pill,
}
SHARED = {
    "greater_healing_pill": greater_healing_pill, "black_tortoise_shell": black_tortoise_shell,
    "jade_fortune_charm": jade_fortune_charm,
}
ITEMS = {**ALCHEMY, **SHARED}


def item_art(item_id):
    return _item_art(sys.modules[__name__], item_id)


def main(out_dir):
    contact_sheet(sys.modules[__name__], "Alchemy and shared Evolved Items", f"{out_dir}/alchemy-evolved-items.png")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/m47")
