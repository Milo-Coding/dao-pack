"""Lantern pixel art for the Mage Sect's 14 Evolved Items, M47 step 4 (GDD 14ab).

Each is one new object in which a trait of each ingredient shows, drawn from the concepts signed off
on 2026-12-09 (docs/m47-mage-evolved-draft.md, docs/concept-art/m47/). Footprints are unchanged. See
lantern_evolved for the scale and clearing.

Contact sheet:  python3 tools/lantern_evolved_mage.py docs/concept-art/m47
"""
import math
import sys

from lantern_art import sparkle
from lantern_cultivators import OUTLINE, Pen, tones
from lantern_evolved import (GLINT, INK, bolt, cloud, contact_sheet, flame, glossy, item_art as _item_art,
                             paper, rod, text_lines)
from lantern_poses import XPen, xf

PINK, ICE, GOLD_L = "f28db3", "8fd8f0", "f2c94c"


def vscroll(p, x0, y0, x1, y1, col="f3e8cf"):
    """A hanging scroll: paper from (x0, y0) to (x1, y1) with a rod across each end."""
    t = paper(p, (x0, y0 + 4, x1, y1 - 4), col)
    rod(p, x0 - 4, x1 + 4, y0 - 4)
    rod(p, x0 - 4, x1 + 4, y1 - 4)
    return t


def fireball(p, x, y, r):
    fire = tones("d9473d")
    p.ell((x - r, y - r, x + r, y + r), fire["base"], fire["line"])
    p.ell((x - r * 0.6, y - r * 0.5, x + r * 0.6, y + r * 0.7), tones("f28c33")["base"])
    p.ell((x - r * 0.3, y - r * 0.1, x + r * 0.3, y + r * 0.5), (255, 230, 150))


def lotus(p, x, y, s, petal="cdeefa", inner=ICE):
    """A lotus in bloom whose petals rise from (x, y), s pixels tall."""
    pt = tones(petal)
    for a in (-60, -30, 30, 60):
        q = XPen(p, xf((0, 0), a, (x, y)))
        q.poly([(0, 0), (-s * 0.2, -s * 0.45), (0, -s * 0.75), (s * 0.2, -s * 0.45)], pt["shadow"], pt["line"])
    q = XPen(p, xf((0, 0), 0, (x, y)))
    for dx in (-s * 0.25, s * 0.25):
        q.poly([(dx / 2, 0), (dx - s * 0.2, -s * 0.5), (dx, -s * 0.85), (dx + s * 0.2, -s * 0.5)], pt["base"], pt["line"])
    q.poly([(0, 0), (-s * 0.2, -s * 0.55), (0, -s), (s * 0.2, -s * 0.55)], pt["light"], pt["line"])
    it = tones(inner)
    p.ell((x - s * 0.15, y - s * 0.3, x + s * 0.15, y), it["base"], it["line"])


def steam_burst_scroll():
    """One scroll, the top half fire, the bottom half ice; steam bursts out where they meet."""
    p = Pen(80, 160)
    vscroll(p, 14, 6, 66, 154)
    red, blue = tones("d9473d"), tones("3f6fc0")
    p.poly([(16, 12), (64, 12), (64, 72), (16, 72)], red["base"])
    p.poly([(16, 84), (64, 84), (64, 146), (16, 146)], blue["base"])
    flame(p, 40, 62, 34, "f7d14e")
    ice = tones(ICE)
    p.poly([(28, 136), (40, 100), (52, 136)], ice["base"], ice["line"])
    p.line([(36, 130), (40, 108)], ice["light"], 2)
    for x, y, r in ((22, 80, 14), (58, 80, 14), (40, 74, 17), (10, 84, 9), (70, 82, 9)):
        p.ell((x - r, y - r, x + r, y + r), (240, 244, 250))
    for x, y, r in ((22, 80, 14), (40, 74, 17)):
        p.ell((x - r * 0.5, y - r * 0.7, x + r * 0.2, y - r * 0.1), (255, 255, 255))
    return p.finish()


def tempest_scroll():
    """A scroll unrolling into a whirlwind column of paper, with lightning inside and steam on the wind."""
    p = Pen(80, 240)
    pp = tones("f3e8cf")
    for i, y in enumerate(range(28, 212, 18)):
        w = 64 - i * 4.4
        col = pp["base"] if i % 2 else pp["light"]
        p.ell((40 - w / 2, y - 9, 40 + w / 2, y + 9), col, pp["line"])
        p.d.arc((40 - w / 2, y - 9, 40 + w / 2, y + 9), 20, 160, fill=pp["shadow"] + (255,), width=3)
    rod(p, 6, 74, 6, 10)
    bolt(p, [(56, 40), (42, 74), (58, 84), (38, 126)], 3)
    for pts in ([(4, 150), (16, 160), (8, 166)], [(60, 176), (74, 166), (76, 176)]):
        p.line(pts, (220, 240, 250), 3)
    wood = tones("9c6b3b")
    p.ell((32, 216, 48, 232), wood["base"], wood["line"])
    return p.finish()


def starfall_scripture():
    """A great open book; a meteor tears out of its pages in a tempest swirl, trailing stars."""
    p = Pen(160, 240)
    cover, pg = tones("7a3a28"), tones("f3e8cf")
    p.poly([(4, 150), (80, 166), (156, 150), (156, 230), (80, 240), (4, 230)], cover["base"], cover["line"])
    p.poly([(10, 146), (78, 160), (78, 228), (10, 220)], pg["light"], pg["line"])
    p.poly([(82, 160), (150, 146), (150, 220), (82, 228)], pg["base"], pg["line"])
    p.poly([(82, 160), (96, 157), (96, 225), (82, 228)], pg["shadow"])
    for y in range(170, 216, 10):
        p.line([(20, y), (68, y + 4)], INK, 2)
        p.line([(92, y + 4), (140, y)], INK, 2)
    sw = (147, 226, 242)
    p.d.arc((76, 28, 156, 108), 0, 270, fill=sw + (255,), width=4)
    p.d.arc((92, 44, 140, 92), 90, 330, fill=sw + (255,), width=3)
    fire = tones("f28c33")
    for k, w in enumerate((22, 14, 6)):
        p.line([(80, 158), (34, 52)], (fire["shadow"], fire["base"], (255, 230, 150))[k], w)
    fireball(p, 30, 44, 24)
    p.ell((18, 30, 28, 40), GLINT)
    for x, y in ((110, 24), (136, 66), (100, 86), (140, 116), (66, 14), (120, 136)):
        sparkle(p, x, y, (255, 230, 150), 4)
    return p.finish()


def twin_flame_scroll():
    """One scroll unrolled sideways, two fireballs painted on it, both rods burning."""
    p = Pen(160, 80)
    pp = tones("f3e8cf")
    p.poly([(14, 16), (146, 16), (146, 66), (14, 66)], pp["base"], pp["line"])
    p.poly([(14, 58), (146, 58), (146, 66), (14, 66)], pp["shadow"])
    p.line([(16, 18), (144, 18)], pp["light"])
    wood, gold = tones("9c6b3b"), tones("f7d14e")
    for x in (10, 150):
        p.poly([(x - 4, 14), (x + 4, 14), (x + 4, 74), (x - 4, 74)], wood["base"], wood["line"])
        p.ell((x - 5, 70, x + 5, 80), gold["base"], gold["line"])
        flame(p, x, 16, 18)
    fireball(p, 52, 41, 17)
    fireball(p, 108, 41, 17)
    return p.finish()


def mirror_ward_scroll():
    """A scroll whose paper is a bronze mirror; the Mana Spring ripples across its face."""
    p = Pen(80, 160)
    vscroll(p, 12, 6, 68, 154, "d9b46a")
    br, gl = tones("c4932c"), tones(ICE)
    p.ell((18, 24, 62, 136), br["base"], br["line"])
    p.ell((22, 28, 58, 132), gl["base"], gl["line"])
    p.d.chord((22, 28, 58, 132), -30, 120, fill=tones("5aa9e6")["base"] + (255,))
    p.line([(30, 44), (30, 96)], (240, 252, 255), 3)
    for r in (7, 13):
        p.d.ellipse((40 - r, 106 - r / 2.5, 40 + r, 106 + r / 2.5), outline=(240, 252, 255, 255), width=2)
    return p.finish()


def lotus_sutra():
    """A Healing Sutra in wet green spirit ink; a pink lotus blooms out of its top rod."""
    p = Pen(80, 160)
    vscroll(p, 14, 64, 66, 154)
    ink = tones("3f9b4b")
    text_lines(p, 22, 56, 82, 140, 10)
    for y in range(82, 140, 10):
        p.line([(22, y), (56, y)], ink["base"], 2)
    for x, y in ((30, 146), (50, 152)):
        p.ell((x - 2, y - 2, x + 2, y + 2), ink["base"], ink["line"])
    leafc = tones("4fae6a")
    p.ell((2, 56, 34, 68), leafc["base"], leafc["line"])
    p.ell((46, 56, 78, 68), leafc["base"], leafc["line"])
    lotus(p, 40, 60, 54, "f7b6cf", "f7d14e")
    return p.finish()


def steel_crane():
    """A paper crane folded from sheet steel, its wing edge honed to a glinting blade."""
    p = Pen(160, 80)
    t = tones("aab2c0")
    p.poly([(10, 52), (66, 42), (84, 62), (54, 66)], t["shadow"], t["line"])
    p.poly([(50, 46), (100, 6), (100, 46)], t["base"], t["line"])
    p.poly([(100, 46), (156, 14), (122, 52)], t["light"], t["line"])
    p.poly([(74, 52), (110, 56), (130, 70), (90, 70)], t["shadow"], t["line"])
    p.line([(10, 52), (4, 34)], t["line"], 5)
    p.line([(10, 52), (4, 34)], t["base"], 3)
    p.line([(100, 8), (154, 16)], (240, 250, 255), 3)
    p.line([(130, 70), (146, 76)], t["line"], 4)
    sparkle(p, 128, 10, GLINT, 4)
    return p.finish()


def resonance_focus():
    """The Arcane Focus orb set on a stand made from a rolled Echo Scroll, humming in rings."""
    p = Pen(80, 160)
    wood, pp, gold = tones("9c6b3b"), tones("f3e8cf"), tones("f2c94c")
    p.ell((10, 138, 70, 156), wood["base"], wood["line"])
    p.poly([(20, 104), (60, 104), (60, 142), (20, 142)], pp["base"], pp["line"])
    p.poly([(50, 104), (60, 104), (60, 142), (50, 142)], pp["shadow"])
    for r in (10, 6):
        p.d.ellipse((40 - r, 123 - r, 40 + r, 123 + r), outline=tones("9c60d8")["base"] + (255,), width=2)
    for y in (102, 138):
        p.poly([(14, y), (66, y), (66, y + 6), (14, y + 6)], wood["base"], wood["line"])
    p.poly([(24, 104), (40, 84), (56, 104)], gold["base"], gold["line"])
    p.ell((14, 26, 66, 78), (196, 228, 246), (90, 120, 150))
    p.d.chord((14, 26, 66, 78), -20, 140, fill=(150, 190, 226, 255))
    p.d.arc((24, 36, 56, 68), 200, 470, fill=(240, 250, 255, 255), width=2)
    p.ell((22, 32, 32, 42), GLINT)
    ring = tones("9c60d8")
    for r in (32, 37):
        for a0, a1 in ((300, 60), (120, 240)):
            p.d.arc((40 - r, 52 - r, 40 + r, 52 + r), a0, a1, fill=ring["base"] + (255,), width=2)
    return p.finish()


def celestial_orrery():
    """A small armillary sphere under the Star Chart; its arm swings out to a ringed planet beside it."""
    p = Pen(160)
    vscroll(p, 14, 6, 66, 62, "2b4f9c")
    stars = [(26, 24), (44, 34), (56, 20), (36, 50)]
    p.line(stars[:3], (147, 226, 242), 1)
    for x, y in stars:
        p.ell((x - 3, y - 3, x + 3, y + 3), (255, 230, 150), OUTLINE)
    gold = tones("c4932c")
    p.poly([(34, 136), (46, 136), (46, 150), (34, 150)], gold["base"], gold["line"])
    p.ell((18, 146, 62, 158), gold["base"], gold["line"])
    p.d.ellipse((10, 80, 70, 140), outline=gold["line"] + (255,), width=6)
    p.d.ellipse((10, 80, 70, 140), outline=gold["base"] + (255,), width=3)
    p.d.ellipse((10, 100, 70, 120), outline=gold["base"] + (255,), width=3)
    p.d.ellipse((30, 80, 50, 140), outline=gold["shadow"] + (255,), width=2)
    glossy(p, "5aa9e6", 11, (40, 110))
    p.line([(64, 110), (122, 110)], gold["line"], 5)
    p.line([(64, 110), (122, 110)], gold["base"], 3)
    glossy(p, "9c60d8", 15, (134, 110))
    p.d.ellipse((112, 104, 156, 116), outline=(247, 209, 78, 255), width=3)
    glossy(p, "d9473d", 7, (98, 140))
    return p.finish()


def frostfire_scroll():
    """One scroll hung from its rod and unrolled down onto the floor; of its twin flames the first burns,
    the second freezes on the way down, and where the paper ends it has bloomed into a Frost Lotus."""
    p = Pen(160)
    pp = tones("f3e8cf")
    p.poly([(20, 14), (60, 14), (60, 116), (140, 116), (140, 150), (20, 150)], pp["base"], pp["line"])
    p.poly([(20, 140), (140, 140), (140, 150), (20, 150)], pp["shadow"])
    p.line([(22, 16), (22, 148)], pp["light"], 2)
    p.line([(20, 150), (60, 116)], pp["shadow"], 3)
    rod(p, 12, 68, 6, 10)
    wood, gold = tones("9c6b3b"), tones("f7d14e")
    p.poly([(140, 108), (150, 108), (150, 158), (140, 158)], wood["base"], wood["line"])
    p.ell((139, 100, 151, 110), gold["base"], gold["line"])
    fireball(p, 40, 46, 15)
    flame(p, 40, 34, 16)
    ice = tones(ICE)
    p.ell((26, 70, 54, 98), tones("f28c33")["base"], tones("f28c33")["line"])
    p.d.pieslice((26, 70, 54, 98), 0, 180, fill=ice["base"] + (255,))
    p.ell((34, 78, 46, 90), GLINT)
    for x in (64, 82, 100):
        p.line([(x, 124), (x + 8, 140)], ice["line"], 2)
        p.line([(x + 8, 124), (x, 140)], ice["line"], 2)
    lotus(p, 116, 136, 44)
    return p.finish()


def sanctum_scroll():
    """A little paper shrine: a wide red roof over a doorway with a mirror inside and lotus petals above."""
    p = Pen(240, 160)
    roof, gold, pp, wood = tones("8c2533"), tones("c4932c"), tones("f3e8cf"), tones("5c3b21")
    p.poly([(86, 76), (154, 76), (154, 156), (86, 156)], pp["base"], pp["line"])
    p.poly([(140, 76), (154, 76), (154, 156), (140, 156)], pp["shadow"])
    p.poly([(100, 92), (140, 92), (140, 156), (100, 156)], wood["base"], wood["line"])
    gl = tones(ICE)
    p.ell((108, 100, 132, 134), gold["base"], gold["line"])
    p.ell((111, 103, 129, 131), gl["base"], gl["line"])
    p.line([(116, 108), (116, 124)], GLINT, 2)
    p.poly([(76, 146), (164, 146), (164, 156), (76, 156)], wood["base"], wood["line"])
    p.poly([(36, 66), (204, 66), (204, 76), (36, 76)], pp["base"], pp["line"])
    p.poly([(4, 56), (120, 6), (236, 56), (206, 70), (34, 70)], roof["base"], roof["line"])
    p.poly([(120, 6), (236, 56), (206, 70), (120, 70)], roof["shadow"])
    p.line([(4, 56), (120, 6), (236, 56)], gold["base"], 4)
    for dx in (-16, 0, 16):
        pk = tones(PINK)
        p.poly([(120 + dx - 7, 88), (120 + dx, 74), (120 + dx + 7, 88)], pk["base"], pk["line"])
    return p.finish()


def heaven_thunder_bell():
    """A gold bell still ringing, chain lightning arcing off its rim and bouncing away to the side."""
    p = Pen(160)
    gold, cord = tones(GOLD_L), tones("d9473d")
    p.line([(40, 2), (40, 18)], cord["base"], 4)
    p.ell((30, 14, 50, 28), gold["shadow"], gold["line"])
    p.poly([(22, 26), (58, 26), (64, 92), (72, 122), (8, 122), (16, 92)], gold["base"], gold["line"])
    p.poly([(46, 26), (58, 26), (64, 92), (72, 122), (52, 122)], gold["shadow"])
    p.line([(24, 34), (18, 112)], gold["light"], 4)
    for y in (60, 86):
        p.line([(18, y), (62, y)], gold["line"], 2)
    p.poly([(4, 118), (76, 118), (76, 128), (4, 128)], gold["base"], gold["line"])
    p.ell((32, 128, 48, 144), gold["shadow"], gold["line"])
    bolt(p, [(72, 124), (90, 104), (100, 130), (124, 110), (134, 140), (156, 118)], 4)
    for r in (20, 32):
        p.d.arc((40 - r - 30, 72 - r, 40 + r - 30, 72 + r), 150, 210, fill=gold["light"] + (255,), width=3)
    return p.finish()


def thunder_crane():
    """A paper crane folded from a storm cloud, wings spread wide with lightning feathers and a hawk's beak."""
    p = Pen(240, 80)
    pur = tones("5b3a8c")
    p.poly([(100, 34), (10, 4), (40, 34), (4, 50), (90, 50)], pur["base"], pur["line"])
    p.poly([(140, 34), (230, 4), (200, 34), (236, 50), (150, 50)], pur["base"], pur["line"])
    p.line([(96, 34), (14, 6)], tones("a46be2")["base"], 4)
    p.line([(144, 34), (226, 6)], tones("a46be2")["base"], 4)
    for x in (30, 60, 180, 210):
        bolt(p, [(x, 22), (x - 5, 34), (x + 5, 38)], 2)
    cloud(p, [(120, 46, 22), (96, 40, 16), (144, 40, 16)])
    g = tones("c4932c")
    p.line([(120, 30), (130, 8)], tones("4b4f5c")["base"], 7)
    p.poly([(128, 6), (150, 12), (130, 18)], g["base"], g["line"])
    p.ell((124, 6, 132, 14), (255, 232, 110), OUTLINE)
    for x, s in ((116, -1), (124, 1)):
        p.line([(x, 64), (x + s * 8, 76)], tones("4b4f5c")["base"], 4)
    return p.finish()


def falling_star_scroll():
    """A burning star erupting from an unrolled scroll, the Arcane Focus lens glowing at its heart."""
    p = Pen(160, 240)
    vscroll(p, 14, 150, 66, 232)
    text_lines(p, 22, 56, 172, 214, 12)
    fire = tones("f28c33")
    p.poly([(24, 152), (76, 90), (100, 110), (52, 156)], fire["base"], fire["line"])
    p.poly([(34, 152), (80, 100), (90, 110), (48, 152)], (255, 230, 150))
    red = tones("d9473d")
    p.ell((54, 20, 146, 112), red["shadow"], red["line"])
    p.ell((58, 22, 140, 104), red["base"])
    p.ell((66, 28, 122, 84), fire["base"])
    lens = tones("8fd0f0")
    p.ell((84, 48, 116, 80), lens["base"], lens["line"])
    p.ell((90, 54, 100, 64), GLINT)
    for x, y in ((20, 20), (150, 130), (30, 76), (150, 14)):
        sparkle(p, x, y, (255, 230, 150), 4)
    return p.finish()


ITEMS = {
    "steam_burst_scroll": steam_burst_scroll, "tempest_scroll": tempest_scroll,
    "starfall_scripture": starfall_scripture, "twin_flame_scroll": twin_flame_scroll,
    "mirror_ward_scroll": mirror_ward_scroll, "lotus_sutra": lotus_sutra, "steel_crane": steel_crane,
    "resonance_focus": resonance_focus, "celestial_orrery": celestial_orrery, "frostfire_scroll": frostfire_scroll,
    "sanctum_scroll": sanctum_scroll, "heaven_thunder_bell": heaven_thunder_bell, "thunder_crane": thunder_crane,
    "falling_star_scroll": falling_star_scroll,
}


def item_art(item_id):
    return _item_art(sys.modules[__name__], item_id)


def main(out_dir):
    contact_sheet(sys.modules[__name__], "Mage Evolved Items", f"{out_dir}/mage-evolved-items.png")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/m47")
