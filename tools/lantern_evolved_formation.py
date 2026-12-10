"""Lantern pixel art for the Formation Sect's 14 Evolved Items, M47 step 4 (GDD 14ab).

Each is one new object in which a trait of each ingredient shows, drawn from the concepts signed off
on 2026-12-09 (docs/m47-formation-evolved-draft.md, docs/concept-art/m47/). Footprints are unchanged
but for Storm Banner, which turns from an L to an r (the same 3 cells), so its thundercloud can hang
beside the flag's top. See lantern_evolved for the scale and clearing.

Contact sheet:  python3 tools/lantern_evolved_formation.py docs/concept-art/m47
"""
import math
import sys

from lantern_art import sparkle
from lantern_cultivators import OUTLINE, Pen, tones
from lantern_evolved import (GLINT, bolt, cloth, cloud, contact_sheet, flame, item_art as _item_art, leaf,
                             pole)

RED, BLUE, GREEN = "d9473d", "3f6fc0", "3f9b4b"


def wall(p, x0, y0, x1, y1):
    """A crenellated stone wall, the Ward Flag's emblem."""
    st = tones("a0703e")
    p.poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], st["base"], st["line"])
    w = (x1 - x0) / 5
    for k in (0, 2, 4):
        p.poly([(x0 + k * w, y0 - 6), (x0 + (k + 1) * w, y0 - 6), (x0 + (k + 1) * w, y0), (x0 + k * w, y0)],
               st["base"], st["line"])
    for y in range(int(y0) + 6, int(y1), 7):
        p.line([(x0 + 2, y), (x1 - 2, y)], st["shadow"])
    p.line([((x0 + x1) / 2, y0 + 1), ((x0 + x1) / 2, y0 + 6)], st["shadow"])


def gong(p, x, y, r):
    """A bronze gong with a boss, lit on its upper left."""
    g = tones("c4932c")
    p.ell((x - r, y - r, x + r, y + r), g["shadow"], g["line"])
    p.ell((x - r + 3, y - r + 3, x + r - 3, y + r - 3), g["base"], g["line"])
    p.d.arc((x - r + 5, y - r + 5, x + r - 5, y + r - 5), 190, 260, fill=g["light"] + (255,), width=2)
    p.ell((x - r * 0.3, y - r * 0.3, x + r * 0.3, y + r * 0.3), g["shadow"], g["line"])


def generals_standard():
    """One banner: the Command Flag's red arrow on top, the Ward Flag's stone wall below."""
    p = Pen(80, 160)
    pole(p, 14, 16, 156)
    cloth(p, 14, 18, 128, 56, "8c2533")
    red, gold = tones(RED), tones("f7d14e")
    p.poly([(24, 28), (62, 30), (62, 62), (24, 62)], red["base"], red["line"])
    p.poly([(30, 46), (52, 34), (46, 46), (52, 58)], gold["base"], gold["line"])
    wall(p, 24, 78, 62, 110)
    return p.finish()


def marshals_standard():
    """A tall standard with a tiger's-head finial; the Tiger Banner's face roars on the cloth."""
    p = Pen(80, 240)
    pole(p, 14, 40, 236)
    cloth(p, 14, 46, 186, 56, "2b4f9c")
    o, y = tones("f28c33"), tones("f7d14e")
    for x0, y0, r in ((42, 100, 20),):
        p.ell((x0 - r, y0 - r, x0 + r, y0 + r), o["base"], o["line"])
        p.ell((x0 - r * 0.6, y0 - r * 0.2, x0 + r * 0.6, y0 + r * 0.8), y["base"])
        for dx in (-8, 0, 8):
            p.line([(x0 + dx, y0 - r + 2), (x0 + dx, y0 - r + 10)], OUTLINE, 3)
        for dx in (-8, 8):
            p.ell((x0 + dx - 3, y0 - 4, x0 + dx + 3, y0 + 2), OUTLINE)
        p.poly([(x0 - 8, y0 + 8), (x0 + 8, y0 + 8), (x0, y0 + 16)], tones(RED)["base"], OUTLINE)
    hx, hy, r = 14, 22, 15
    for s in (1, -1):
        p.poly([(hx + s * 4, hy - 10), (hx + s * 13, hy - 20), (hx + s * 14, hy - 6)], o["base"], o["line"])
    p.ell((hx - r, hy - r, hx + r, hy + r), o["base"], o["line"])
    p.ell((hx - 8, hy, hx + 8, hy + 12), y["base"])
    for dx in (-5, 5):
        p.ell((hx + dx - 2, hy - 5, hx + dx + 2, hy - 1), OUTLINE)
    for dx in (-6, 0, 6):
        p.line([(hx + dx, hy - r + 2), (hx + dx, hy - r + 7)], OUTLINE, 2)
    return p.finish()


def heavenly_gate_banner():
    """Two banners hung as the leaves of a gate under a red roof, the Five Element disc on the doors."""
    p = Pen(160, 240)
    for x in (16, 144):
        pole(p, x, 46, 214, "f7d14e")
    red, gold = tones("8c2533"), tones("c4932c")
    p.poly([(20, 58), (78, 62), (78, 210), (20, 200)], red["base"], red["line"])
    p.poly([(82, 62), (140, 58), (140, 200), (82, 210)], red["shadow"], red["line"])
    for y in (90, 130, 170):
        p.line([(24, y), (76, y + 3)], gold["base"], 3)
        p.line([(84, y + 3), (136, y)], gold["base"], 3)
    wood = tones("5c3b21")
    p.poly([(4, 36), (156, 36), (156, 50), (4, 50)], wood["base"], wood["line"])
    roof = tones("8c2533")
    p.poly([(0, 38), (80, 12), (160, 38), (150, 42), (10, 42)], roof["base"], roof["line"])
    p.line([(0, 38), (80, 12), (160, 38)], gold["base"], 3)
    p.ell((56, 102, 104, 150), gold["base"], gold["line"])
    for i, c in enumerate(("d9473d", "4fae6a", "f7d14e", "8a5a2b", "4f8ce0")):
        t = math.radians(i * 72 - 90)
        x, y = 80 + 13 * math.cos(t), 126 + 13 * math.sin(t)
        p.ell((x - 6, y - 6, x + 6, y + 6), tones(c)["base"], tones(c)["line"])
    st = tones("a7adb8")
    for i in range(4):
        p.poly([(44 + i * 8, 210 + i * 8), (116 - i * 8, 210 + i * 8), (116 - i * 8, 218 + i * 8), (44 + i * 8, 218 + i * 8)],
               st["base"], st["line"])
    return p.finish()


def gale_banner():
    """Two Wind Pennants twisted into one banner that never hangs limp, streaming in its own wind."""
    p = Pen(80, 160)
    pole(p, 12, 16, 156)
    for y0, col in ((16, "a46be2"), (46, "5b3a8c")):
        t = tones(col)
        p.poly([(15, y0), (78, y0 - 4), (58, y0 + 12), (78, y0 + 26), (15, y0 + 24)], t["base"], t["line"])
        p.line([(17, y0 + 3), (72, y0 - 1)], t["light"], 2)
    p.d.arc((26, 22, 50, 40), 0, 300, fill=(147, 226, 242, 255), width=3)
    wind = (147, 226, 242)
    for y, x0 in ((90, 26), (110, 34), (130, 24)):
        p.line([(x0, y), (x0 + 40, y - 4)], wind, 3)
        p.d.arc((x0 + 30, y - 14, x0 + 46, y - 2), 270, 90, fill=wind + (255,), width=3)
    return p.finish()


def beacon_banner():
    """A War Banner with the Signal Fire burning in a brazier at its top, sparks drifting up."""
    p = Pen(80, 160)
    pole(p, 14, 46, 156)
    iron = tones("4b4f5c")
    p.poly([(2, 36), (28, 36), (22, 50), (8, 50)], iron["base"], iron["line"])
    p.line([(4, 38), (26, 38)], iron["light"], 2)
    flame(p, 15, 38, 34)
    flame(p, 8, 38, 18)
    flame(p, 22, 38, 20)
    cloth(p, 14, 58, 136, 56, "f28c33")
    gold, red = tones("f7d14e"), tones(RED)
    p.ell((28, 76, 60, 108), red["base"], red["line"])
    p.ell((36, 84, 52, 100), gold["base"], gold["line"])
    for x, y in ((60, 14), (70, 34), (48, 6)):
        p.ell((x - 2, y - 2, x + 2, y + 2), (255, 220, 150))
    return p.finish()


def sanctuary_flag():
    """A green Healing Flag with the Ward Flag's wall stitched on it; leaves grow round the foot of the pole."""
    p = Pen(80, 160)
    pole(p, 14, 16, 146)
    cloth(p, 14, 18, 118, 56, GREEN)
    wall(p, 26, 46, 62, 74)
    leaf(p, 44, 58, 10, "8fe07a", -20)
    leaf(p, 30, 146, 14, "4fae6a", -20)
    leaf(p, 6, 150, 10, "3f9b4b", 30)
    leaf(p, 38, 154, 10, "8fe07a", 10)
    return p.finish()


def bronze_lion():
    """A Guardian Lion cast in bronze, one paw resting on the Bronze Gong beside it, still ringing."""
    p = Pen(160)
    br, dark = tones("c4932c"), tones("8a5a2b")
    p.poly([(10, 156), (14, 92), (40, 74), (66, 92), (70, 156)], br["base"], br["line"])
    p.poly([(40, 74), (66, 92), (70, 156), (48, 156)], br["shadow"])
    for x in (16, 50):
        p.poly([(x, 128), (x + 14, 128), (x + 14, 156), (x, 156)], dark["base"], dark["line"])
    p.line([(22, 100), (22, 126)], br["light"], 3)
    for i in range(10):
        t = math.radians(i * 36)
        x, y = 40 + 27 * math.cos(t), 44 + 27 * math.sin(t)
        p.ell((x - 10, y - 10, x + 10, y + 10), dark["base"], dark["line"])
    p.ell((18, 22, 62, 66), br["base"], br["line"])
    p.d.chord((18, 22, 62, 66), -20, 120, fill=br["shadow"] + (255,))
    for x in (30, 50):
        p.ell((x - 4, 34, x + 4, 42), OUTLINE)
        p.px(x - 2, 36, GLINT)
    p.ell((30, 46, 50, 56), dark["base"], dark["line"])
    p.poly([(32, 58), (48, 58), (44, 64), (36, 64)], tones("8c2533")["base"], OUTLINE)
    p.ell((64, 120, 100, 140), br["base"], br["line"])
    for x in (86, 92, 98):
        p.line([(x, 124), (x, 136)], br["line"], 2)
    gong(p, 120, 114, 32)
    gold = tones("f7d14e")
    for r in (38, 44):
        p.d.arc((120 - r, 114 - r, 120 + r, 114 + r), 300, 60, fill=gold["light"] + (255,), width=2)
    return p.finish()


def steel_command_flag():
    """A Command Flag with a whetted spear-blade for its tip and a blade-sharp edge on its cloth."""
    p = Pen(80, 160)
    wood = tones("8a5a2b")
    p.poly([(11, 34), (17, 34), (17, 156), (11, 156)], wood["base"], wood["line"])
    st = tones("cfd5e0")
    p.poly([(4, 36), (14, 0), (24, 36)], st["base"], st["line"])
    p.poly([(14, 0), (24, 36), (14, 36)], st["shadow"])
    p.line([(14, 4), (14, 34)], GLINT, 2)
    p.poly([(4, 34), (24, 34), (24, 40), (4, 40)], tones("c4932c")["base"], tones("c4932c")["line"])
    red = tones("8c2533")
    p.poly([(17, 42), (76, 38), (60, 62), (76, 86), (17, 82)], red["base"], red["line"])
    p.line([(19, 44), (74, 40)], red["light"], 2)
    p.line([(60, 62), (76, 86)], st["light"], 4)
    p.line([(60, 62), (76, 38)], st["base"], 3)
    gold = tones("f7d14e")
    p.poly([(28, 62), (48, 50), (44, 62), (48, 74)], gold["base"], gold["line"])
    sparkle(p, 70, 86, GLINT, 3)
    return p.finish()


def lightning_array_core():
    """The Array Core disc with the Thunder Flag planted in it, lightning running round the rings."""
    p = Pen(160, 80)
    wood, gold = tones("a0703e"), tones("c4932c")
    p.ell((4, 22, 84, 78), wood["shadow"], wood["line"])
    p.ell((6, 20, 82, 70), wood["base"], wood["line"])
    for r in (12, 24):
        p.d.ellipse((44 - r, 45 - r * 0.62, 44 + r, 45 + r * 0.62), outline=gold["base"] + (255,), width=2)
    bolt(p, [(16, 46), (26, 36), (36, 42), (50, 32), (62, 38), (72, 48)], 2)
    pole(p, 44, 14, 46)
    pur = tones("5b3a8c")
    p.poly([(47, 6), (128, 10), (110, 22), (132, 34), (47, 30)], pur["base"], pur["line"])
    p.line([(49, 9), (122, 13)], tones("a46be2")["base"], 2)
    bolt(p, [(70, 10), (64, 18), (74, 20), (66, 28)], 2)
    bolt(p, [(112, 40), (126, 52), (122, 58), (150, 66)], 3)
    return p.finish()


def storm_banner():
    """The Thunder Flag with the Gale Banner's spiral on its cloth, and its own thundercloud hanging
    beside its top, striking the finial and blowing the gale out underneath."""
    p = Pen(160)
    pole(p, 14, 24, 156)
    pur = tones("5b3a8c")
    p.poly([(17, 28), (72, 34), (72, 96), (48, 84), (17, 100)], pur["base"], pur["line"])
    p.poly([(60, 33), (72, 34), (72, 96), (60, 90)], pur["shadow"])
    p.line([(19, 31), (70, 37)], tones("a46be2")["base"], 3)
    p.d.arc((28, 44, 62, 78), 0, 300, fill=(147, 226, 242, 255), width=4)
    p.ell((43, 59, 47, 63), (147, 226, 242))
    cloud(p, [(112, 30, 22), (138, 34, 18), (96, 46, 16), (126, 50, 18), (150, 52, 10)])
    bolt(p, [(92, 34), (70, 18), (52, 24), (16, 10)], 3)
    bolt(p, [(122, 62), (112, 70), (128, 72), (116, 80)], 2)
    wind = (147, 226, 242)
    for y, x0 in ((66, 84), (74, 136)):
        p.line([(x0, y), (x0 + 20, y)], wind, 3)
    return p.finish()


def guardian_qilin():
    """A green qilin sitting like a guardian lion statue, head high with one gold antler and a flame mane;
    the War Banner is draped over its back as a saddle cloth, and its flame tail streams out behind."""
    p = Pen(160, 240)
    g, belly, gold = tones("3f9b4b"), tones("e3c493"), tones("c4932c")
    p.ell((50, 172, 130, 226), g["base"], g["line"])
    p.poly([(20, 100), (60, 94), (100, 180), (50, 216)], g["base"])
    p.ell((14, 90, 66, 160), g["base"], g["line"])
    p.ell((22, 110, 50, 156), belly["base"], belly["line"])
    for y in range(118, 156, 8):
        p.line([(26, y), (46, y)], gold["base"], 2)
    dark = tones("25613b")
    for x in (20, 40):
        p.poly([(x, 150), (x + 11, 150), (x + 11, 226), (x, 226)], dark["base"], dark["line"])
        p.poly([(x - 2, 224), (x + 13, 224), (x + 13, 236), (x - 2, 236)], OUTLINE)
    p.ell((84, 216, 116, 234), dark["base"], dark["line"])
    p.poly([(110, 222), (126, 222), (126, 236), (110, 236)], OUTLINE)
    for x, y in ((70, 186), (90, 176), (110, 190), (80, 206), (100, 210)):
        p.ell((x - 5, y - 5, x + 5, y + 5), dark["base"])
    red = tones("d9473d")
    p.poly([(46, 150), (76, 136), (106, 176), (76, 196)], red["base"], red["line"])
    p.line([(46, 150), (76, 196)], tones("f7d14e")["base"], 3)
    p.line([(76, 136), (106, 176)], tones("f7d14e")["base"], 3)
    p.line([(76, 196), (76, 214)], tones("f7d14e")["base"], 2)
    p.ell((71, 212, 81, 222), red["shadow"], red["line"])
    p.poly([(20, 74), (56, 64), (66, 110), (20, 110)], g["base"])
    fire = tones("d9473d")
    p.poly([(50, 20), (76, 34), (66, 50), (78, 64), (66, 80), (76, 100), (56, 116), (46, 64)], fire["base"], fire["line"])
    p.poly([(52, 34), (64, 44), (58, 58), (68, 74), (58, 90), (62, 100), (50, 100), (48, 54)], tones("f28c33")["base"])
    p.ell((12, 34, 58, 76), g["base"], g["line"])
    p.ell((-2, 52, 28, 74), tones("8fd566")["base"], tones("8fd566")["line"])
    p.poly([(38, 36), (50, 4), (56, 8), (46, 38)], gold["base"], gold["line"])
    p.ell((24, 42, 34, 52), (255, 232, 110), OUTLINE)
    p.px(29, 47, OUTLINE)
    p.line([(4, 70), (20, 72)], dark["base"], 2)
    p.line([(8, 74), (0, 90)], tones("f7d14e")["base"], 2)
    p.poly([(114, 212), (134, 176), (144, 190), (158, 164), (158, 212), (140, 226)], fire["base"], fire["line"])
    p.poly([(120, 210), (138, 190), (146, 200), (154, 186), (154, 210), (138, 218)], tones("f28c33")["base"])
    p.poly([(130, 210), (142, 200), (150, 210), (140, 216)], (255, 230, 150))
    return p.finish()


def mountain_ward_flag():
    """A flag planted on a mountain that spreads out at its foot, the Earthshaker Gong rising behind it as a sun."""
    p = Pen(160)
    gong(p, 116, 82, 26)
    m, snow = tones("8a5a2b"), tones("f6f1e6")
    p.poly([(0, 160), (50, 90), (84, 124), (110, 100), (160, 160)], m["base"], m["line"])
    p.poly([(50, 90), (84, 124), (110, 100), (160, 160), (70, 160)], m["shadow"])
    p.poly([(50, 90), (36, 110), (50, 104), (62, 110)], snow["base"], snow["line"])
    p.poly([(110, 100), (100, 114), (120, 114)], snow["base"], snow["line"])
    pole(p, 50, 14, 96)
    cloth(p, 50, 16, 70, 24, GREEN, tails=False)
    return p.finish()


def landslide_talisman():
    """A Mudslide Talisman stamped with the Gong's seal; mud and rocks slide off its foot."""
    p = Pen(80, 160)
    pp = tones("e3c493")
    p.poly([(14, 6), (66, 6), (66, 100), (40, 114), (14, 100)], pp["base"], pp["line"])
    p.poly([(56, 6), (66, 6), (66, 100), (56, 105)], pp["shadow"])
    gong(p, 40, 36, 14)
    red = tones(RED)
    p.line([(26, 66), (54, 66)], red["base"], 4)
    p.line([(40, 54), (40, 88)], red["base"], 4)
    mud = tones("5c3b21")
    p.poly([(14, 96), (66, 96), (76, 156), (4, 156)], mud["base"], mud["line"])
    p.poly([(52, 96), (66, 96), (76, 156), (54, 156)], mud["shadow"])
    rock = tones("8a7a62")
    for x, y, r in ((22, 124, 9), (52, 134, 11), (30, 148, 7), (64, 152, 6)):
        p.ell((x - r, y - r, x + r, y + r), rock["base"], rock["line"])
        p.ell((x - r * 0.6, y - r * 0.6, x, y), rock["light"])
    return p.finish()


def wildfire_beacon():
    """A beacon tower crowned with a wall of flame; the Beacon Banner hangs on the tower."""
    p = Pen(240, 160)
    st = tones("7c8291")
    p.poly([(90, 156), (100, 70), (140, 70), (150, 156)], st["base"], st["line"])
    p.poly([(124, 70), (140, 70), (150, 156), (130, 156)], st["shadow"])
    for y in (90, 112, 134):
        p.line([(96, y), (144, y)], st["line"], 2)
    iron = tones("4b4f5c")
    p.poly([(76, 58), (164, 58), (164, 74), (76, 74)], iron["base"], iron["line"])
    p.line([(78, 60), (162, 60)], iron["light"], 2)
    for x, h in ((14, 30), (40, 40), (66, 50), (92, 58), (120, 64), (148, 58), (174, 50), (200, 40), (226, 30)):
        flame(p, x, 64, h)
    cloth(p, 102, 82, 120, 20, "f28c33", tails=False)
    p.ell((108, 92, 120, 104), tones(RED)["base"], tones(RED)["line"])
    return p.finish()


ITEMS = {
    "generals_standard": generals_standard, "marshals_standard": marshals_standard,
    "heavenly_gate_banner": heavenly_gate_banner, "gale_banner": gale_banner, "beacon_banner": beacon_banner,
    "sanctuary_flag": sanctuary_flag, "bronze_lion": bronze_lion, "steel_command_flag": steel_command_flag,
    "lightning_array_core": lightning_array_core, "storm_banner": storm_banner, "guardian_qilin": guardian_qilin,
    "mountain_ward_flag": mountain_ward_flag, "landslide_talisman": landslide_talisman,
    "wildfire_beacon": wildfire_beacon,
}


def item_art(item_id):
    return _item_art(sys.modules[__name__], item_id)


def main(out_dir):
    contact_sheet(sys.modules[__name__], "Formation Evolved Items", f"{out_dir}/formation-evolved-items.png")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/m47")
