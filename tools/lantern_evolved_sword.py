"""Lantern pixel art for the Sword Sect's 15 Evolved Items, M47 step 4 (GDD 14ab).

Each Evolved Item is one new object in which a trait of each ingredient shows, drawn from the
concepts signed off on 2026-12-09 (docs/m47-sword-evolved-draft.md, docs/concept-art/m47/). The
footprints are unchanged. Items are drawn on 80 pixels to a cell, like lantern_sword's, and redrawn
at 64 for the game (item_art). Pixels outside the footprint's cells are cleared.

Contact sheet:  python3 tools/lantern_evolved_sword.py docs/concept-art/m47
"""
import json
import math
import sys
from pathlib import Path

from PIL import Image

import lantern_poses as lp
from lantern_art import sparkle
from lantern_cultivators import OUTLINE, Pen, tones
from lantern_sword import blade, curve, curved_blade, grip, guard, off, scroll, shaft, spearhead, sword, tassel, unit

ROOT = Path(__file__).resolve().parent.parent
GOLD, WOOD, STEEL = "c4932c", "5c3b21", "cfd5e0"
YELLOW = (255, 232, 110)
BOLT = (255, 240, 150)


def ghost(p, pts, alpha):
    """A see-through shape with no outline (an after-image)."""
    p.d.polygon(pts, fill=(150, 220, 250, alpha))


def with_ghosts(p, g):
    """The ghost pen's shapes under the outlined drawing."""
    out = g.img.copy()
    out.alpha_composite(p.finish())
    return out


def bolt(p, pts, w=3):
    p.line(pts, (120, 70, 170), w + 2)
    p.line(pts, BOLT, w)


def hawk_head(p, c, r, facing=1):
    """The Thunder Hawk's head: purple, a lighter crown, a gold hooked beak and a yellow eye."""
    t = tones("5d3b7a")
    x, y = c
    p.ell((x - r, y - r * 0.85, x + r, y + r * 0.85), t["base"], t["line"])
    p.ell((x - r * 0.6, y - r * 0.8, x + r * 0.5, y - r * 0.1), tones("9c7ad0")["base"])
    g = tones(GOLD)
    bx = x + facing * r
    p.poly([(bx - facing * 3, y - 4), (bx + facing * r * 0.8, y + 2), (bx - facing * 2, y + 7)], g["base"], g["line"])
    p.ell((x + facing * r * 0.25 - 3, y - 5, x + facing * r * 0.25 + 3, y + 1), YELLOW, OUTLINE)


def feather_guard(p, y, x0, x1, down=True):
    """A guard of thunder feathers across the blade's base."""
    g, yl = tones(GOLD), tones("f7d14e")
    n = 5
    step = (x1 - x0) / n
    for i in range(n):
        a = x0 + i * step
        tip = (a + step / 2 + (i - 2) * 2, y + (16 if down else -16))
        p.poly([(a, y), (a + step, y), tip], (yl if i % 2 else g)["base"], g["line"])


# MARK: the Rusty Jian line

def honed_jian():
    """The jian with its rust ground off to a mirror edge, the last flecks by the guard; the Whetstone is the pommel."""
    p = Pen(80, 240)
    sword(p, (40, 206), (40, 176), (40, 8), 16, tones("e6eaf2"), tones(GOLD), tones(WOOD), guard_len=34)
    for x, y in ((34, 156), (43, 164), (37, 168), (44, 148)):
        p.ell((x - 2, y - 2, x + 2, y + 2), tones("9c6b3b")["base"])
    stone = tones("c9b48a")
    p.poly([(22, 206), (58, 206), (62, 230), (18, 230)], stone["base"], stone["line"])
    p.poly([(22, 218), (60, 218), (62, 230), (18, 230)], stone["shadow"])
    p.line([(24, 209), (56, 209)], stone["light"])
    for x, y in ((50, 36), (32, 84), (50, 120)):
        sparkle(p, x, y, r=3)
    return p.finish()


def dragon_hook(p, at, out, up):
    """A Twin Hook curled into a dragon's head at the end of a guard."""
    g = tones(GOLD)
    end = (at[0] + out[0] * 16 + up[0] * 6, at[1] + out[1] * 16 + up[1] * 6)
    ctrl = (at[0] + out[0] * 20 - up[0] * 4, at[1] + out[1] * 20 - up[1] * 4)
    pts = curve(at, ctrl, end, 10)
    for a, b in zip(pts, pts[1:]):
        p.line([a, b], g["line"], 8)
    for a, b in zip(pts, pts[1:]):
        p.line([a, b], g["base"], 5)
    x, y = end
    p.ell((x - 7, y - 6, x + 7, y + 6), g["base"], g["line"])
    p.ell((x - 2, y - 3, x + 2, y + 1), (217, 71, 61))


def twin_dragon_jian():
    """Two jian crossed in an X; each guard is a Twin Hook curled into a dragon's head."""
    p = Pen(160)
    steel, gt, ht = tones("e6eaf2"), tones(GOLD), tones(WOOD)
    for pommel, hilt, tip in (((20, 150), (38, 130), (148, 14)), ((140, 150), (122, 130), (12, 14))):
        sword(p, pommel, hilt, tip, 14, steel, gt, ht, guard_len=30)
        ux, uy, _ = unit(hilt, tip)
        n = (-uy, ux)
        for s in (1, -1):
            dragon_hook(p, off(hilt, n, 15 * s), (n[0] * s, n[1] * s), (ux, uy))
    p.ell((72, 70, 88, 86), tones("f7d14e")["base"], tones("f7d14e")["line"])
    sparkle(p, 80, 60, r=3)
    return p.finish()


def heaven_splitting_sword():
    """A two-hand greatsword split down the middle by Sword Intent lightning; the dragons join as one
    guard; the scroll winds the grip."""
    p = Pen(160, 240)
    st = tones("dfe3ea")
    p.poly([(40, 34), (80, 4), (120, 34), (116, 158), (44, 158)], st["base"], st["line"])
    p.poly([(80, 4), (120, 34), (116, 158), (80, 158)], st["shadow"])
    p.line([(43, 36), (47, 156)], st["light"], 2)
    bolt(p, [(80, 8), (72, 36), (88, 56), (70, 86), (90, 110), (74, 134), (82, 158)], 4)
    g = tones(GOLD)
    for s in (1, -1):
        p.poly([(80, 156), (80 + s * 70, 148), (80 + s * 76, 170), (80 + s * 30, 178)], g["base"], g["line"])
        x = 80 + s * 66
        p.ell((x - 9, 144, x + 9, 160), g["base"], g["line"])
        p.ell((x - 2, 148, x + 2, 152), (217, 71, 61))
    grip(p, (80, 176), (80, 224), 14, tones(WOOD), tones(GOLD))
    paper, ink = tones("f3e8cf"), tones("9c60d8")
    for y in (184, 198, 212):
        p.poly([(66, y), (94, y + 6), (94, y + 11), (66, y + 5)], paper["base"], paper["line"])
        p.ell((78, y + 3, 82, y + 7), ink["base"])
    p.poly([(94, 206), (130, 200), (136, 230), (100, 232)], paper["base"], paper["line"])
    p.line([(104, 214), (126, 210)], ink["base"], 2)
    sparkle(p, 106, 30, (230, 210, 255), 3)
    return p.finish()


# MARK: the Flame Edge line

def phoenix_edge():
    """The flaming blade, its guard a crow's wing swept back over the hand; the crow's head is the pommel."""
    p = Pen(160)
    curved_blade(p, (40, 102), (46, 56), (40, 6), 18, tones("f28c33"), wave=3, edge=(255, 222, 110))
    for pts, col in (([(50, 104), (156, 84), (150, 106)], "d9473d"), ([(50, 110), (154, 116), (134, 134)], "f28c33"),
                     ([(50, 116), (132, 148), (104, 152)], "f7d14e")):
        t = tones(col)
        p.poly(pts + [(56, 122)], t["base"], t["line"])
        p.line([pts[0], pts[1]], t["light"])
    guard(p, (40, 106), (0, -1), 34, 7, tones("8c2533"))
    grip(p, (40, 110), (40, 138), 7, tones("8c2533"))
    crow = tones("d9473d")
    p.ell((28, 136, 52, 158), crow["base"], crow["line"])
    p.poly([(50, 142), (64, 148), (50, 154)], tones(GOLD)["base"], tones(GOLD)["line"])
    p.ell((40, 141, 46, 147), YELLOW, OUTLINE)
    return p.finish()


def vermilion_bird_blade():
    """A crescent glaive: the Vermilion Bird's spread wings are the blade, its head at the centre;
    Spirit Fox tails hang as the tassel."""
    p = Pen(240, 160)
    red, org = tones("d9473d"), tones("f28c33")
    outer = [(120 + 118 * math.cos(math.radians(a)), -6 + 82 * math.sin(math.radians(a))) for a in range(0, 181, 6)]
    inner = [(120 + 100 * math.cos(math.radians(a)), -24 + 62 * math.sin(math.radians(a))) for a in range(180, -1, -6)]
    p.poly(outer + inner, red["base"], red["line"])
    for a in range(12, 170, 12):
        r = math.radians(a)
        o = (120 + 116 * math.cos(r), -6 + 80 * math.sin(r))
        i = (120 + 102 * math.cos(r), -24 + 64 * math.sin(r))
        p.line([i, o], (org if a % 24 else tones("f7d14e"))["base"], 3)
    p.line(outer[2:-2], (255, 222, 110), 2)
    shaft(p, (120, 64), (120, 130), 10, tones("8c2533"), (0.5,))
    for dx, col in ((-16, "f28c33"), (0, "d9473d"), (16, "f28c33")):
        t = tones(col)
        x = 120 + dx
        p.poly([(120, 126), (x - 9, 138), (x, 156), (x + 9, 138)], t["base"], t["line"])
        p.ell((x - 4, 148, x + 4, 156), (246, 241, 230))
    p.ell((104, 40, 136, 70), red["base"], red["line"])
    p.ell((108, 42, 128, 56), org["base"])
    p.poly([(134, 52), (148, 56), (134, 61)], tones(GOLD)["base"], tones(GOLD)["line"])
    p.ell((122, 48, 128, 54), YELLOW, OUTLINE)
    return p.finish()


# MARK: the Thunder Saber line

def storm_saber():
    """The lightning saber with the Wind Slash Talisman tied to its spine, snapping in its own wind."""
    p = Pen(80, 240)
    gt = tones(GOLD)
    grip(p, (40, 184), (40, 222), 7, tones("5d3b7a"), gt)
    curved_blade(p, (40, 178), (56, 96), (34, 8), 14, tones("9c7ad0"), edge=YELLOW)
    guard(p, (40, 182), (0, -1), 30, 6, gt)
    paper = tones("f3e8cf")
    p.line([(46, 84), (40, 80)], tones("d9473d")["base"], 2)
    p.poly([(44, 80), (66, 76), (76, 108), (62, 122), (46, 112)], paper["base"], paper["line"])
    p.line([(56, 88), (60, 110)], (217, 71, 61), 2)
    p.line([(52, 98), (66, 96)], (217, 71, 61), 2)
    for y in (30, 136, 150):
        p.line([(6, y), (22, y - 8)], (190, 240, 250), 2)
    for y in (50, 160):
        p.line([(58, y + 8), (74, y)], (190, 240, 250), 2)
    tassel(p, (40, 224), "f7d14e")
    return p.finish()


def thunderclap_saber():
    """Held point down, the saber hooks at its tip into the Thunder Hawk's beak, and thunder cracks off
    the hook. The hilt is the hawk's head; the guard is thunder feathers."""
    p = Pen(160, 240)
    grip(p, (40, 72), (40, 40), 13, tones("5d3b7a"))
    hawk_head(p, (40, 22), 18, -1)
    base, ctrl, tip, w = (40, 86), (42, 236), (152, 198), 30
    pts = curve(base, ctrl, tip)
    y = tones("f7d14e")
    for i in (3, 6, 9, 12, 15):  # thunder feathers rooted along the blade's back
        a, b = pts[i - 1], pts[i + 1]
        ux, uy, _ = unit(a, b)
        n = (-uy, ux)
        hw = w / 2 * (1 - (i / (len(pts) - 1)) ** 3)
        root = off(pts[i], n, hw - 3)
        p.poly([off(root, (ux, uy), -6), off(off(pts[i], n, hw + 12), (ux, uy), -4), off(root, (ux, uy), 6)],
               y["base"], y["line"])
    curved_blade(p, base, ctrl, tip, w, tones("9c7ad0"), edge=YELLOW)
    feather_guard(p, 72, 16, 64)
    bolt(p, [(152, 198), (142, 182), (154, 178), (140, 166)])
    bolt(p, [(126, 210), (118, 228)], 2)
    return p.finish()


def tribulation_saber():
    """A jagged bolt of a blade under a tribulation cloud that keeps striking it, with Thunderclap's hawk
    hilt; the Paralysis Needle is the pommel spike."""
    p = Pen(160, 240)
    bt = tones("9c7ad0")
    edge = [(36, 8), (48, 34), (37, 60), (51, 90), (40, 120), (50, 148), (44, 168), (30, 168), (33, 146),
            (22, 116), (32, 86), (20, 56), (30, 30)]
    p.poly(edge, bt["base"], bt["line"])
    p.line([(36, 14), (31, 56), (41, 86), (31, 116), (39, 146), (37, 164)], YELLOW, 3)
    dark, lit = tones("4b4f5c"), tones("7c8291")
    for x, y, r in ((100, 34, 30), (134, 54, 24), (86, 70, 26), (124, 96, 26), (92, 112, 20)):
        p.ell((x - r, y - r, x + r, y + r), dark["base"], dark["line"])
    for x, y, r in ((100, 28, 16), (134, 48, 11), (118, 90, 13)):
        p.ell((x - r, y - r, x + r, y + r), lit["base"])
    bolt(p, [(74, 50), (60, 64), (70, 70), (50, 84)])
    bolt(p, [(88, 118), (70, 130), (78, 134), (52, 150)])
    feather_guard(p, 166, 16, 64)
    grip(p, (40, 182), (40, 202), 12, tones("5d3b7a"))
    hawk_head(p, (40, 214), 16, 1)
    needle = tones("e6e8ee")
    p.poly([(34, 228), (46, 228), (40, 240)], needle["base"], needle["line"])
    p.line([(38, 229), (40, 236)], (200, 245, 255))
    return p.finish()


# MARK: the other blades

def living_staff():
    """The bamboo has taken root: the Vine Charm climbs it and a flowering shoot grows out to the side."""
    p = Pen(160)
    shaft(p, (40, 6), (40, 154), 12, tones("6fae48"), (0.18, 0.4, 0.62, 0.84))
    vine, leaf = tones("93d566"), tones("3f9b4b")
    for k, y in enumerate(range(14, 150, 20)):
        s = 1 if k % 2 else -1
        p.line([(40 - 9 * s, y), (40 + 9 * s, y + 10)], vine["line"], 4)
        p.line([(40 - 9 * s, y), (40 + 9 * s, y + 10)], vine["base"], 2)
    pts = curve((46, 112), (92, 84), (150, 122), 16)
    for a, b in zip(pts, pts[1:]):
        p.line([a, b], leaf["line"], 7)
    for a, b in zip(pts, pts[1:]):
        p.line([a, b], leaf["base"], 4)
    for x, y in ((76, 94), (100, 118), (120, 96), (146, 136)):
        p.ell((x - 12, y - 6, x + 12, y + 6), vine["base"], leaf["line"])
        p.line([(x - 10, y), (x + 10, y)], leaf["shadow"])
    pink = tones("f28db3")
    p.ell((134, 106, 150, 122), pink["base"], pink["line"])
    p.ell((139, 111, 145, 117), (247, 209, 78))
    return p.finish()


def phantom_dagger():
    """The flying dagger trailed by its ghostly after-images, pulled along by the Ghost Needle's thread."""
    p, g = Pen(80, 160), Pen(80, 160)
    for dy, alpha in ((-70, 70), (-38, 130)):
        ghost(g, [(30, 110 + dy), (40, 82 + dy), (50, 110 + dy), (48, 128 + dy), (32, 128 + dy)], alpha)
    g.line([(40, 4), (40, 80)], (79, 140, 224), 2)
    sword(p, (40, 152), (40, 130), (40, 82), 14, tones(STEEL), tones("2b4f9c"), tones(WOOD), guard_len=30)
    sparkle(p, 54, 92, (200, 240, 255), 3)
    return with_ghosts(p, g)


def thousand_phantom_blades():
    """One real dagger leading a volley of phantom copies, fanning out behind it."""
    p, g = Pen(240, 80), Pen(240, 80)
    for x, y, alpha in ((26, 18, 70), (34, 62, 70), (80, 26, 120), (88, 54, 120), (128, 40, 170)):
        ghost(g, [(x, y - 7), (x + 34, y - 7), (x + 50, y), (x + 34, y + 7), (x, y + 7)], alpha)
        g.line([(x - 22, y), (x - 4, y)], (150, 220, 250), 2)
    sword(p, (150, 40), (174, 40), (236, 40), 16, tones(STEEL), tones("2b4f9c"), tones(WOOD), guard_len=30)
    sparkle(p, 230, 26, (200, 240, 255), 3)
    return with_ghosts(p, g)


def thousand_cuts_canon():
    """The Sword Scripture unrolled and ruled with a thousand tally-cuts, the Hundred Cuts Manual bound in at its foot."""
    from lantern_sword import sword_glyph
    p = Pen(80, 240)
    scroll(p, 80, 240, sword_glyph("aeb4c0"))
    for i in range(24):
        x, y = 24 + (i % 6) * 6, 120 + (i // 6) * 12
        p.line([(x, y), (x + 4, y + 8)], (140, 37, 51), 2)
    cover = tones("3f5a8c")
    p.poly([(20, 178), (60, 176), (62, 206), (22, 208)], cover["base"], cover["line"])
    p.line([(22, 180), (24, 204)], cover["light"], 2)
    p.line([(10, 192), (70, 190)], (217, 71, 61), 3)
    p.ell((36, 186, 44, 194), (247, 209, 78), OUTLINE)
    return p.finish()


def mountain_cleaver():
    """A cleaver as wide as a door; the Whetstone has grown into a mountain-ridge spine down its left
    side, over the handle, with the honed edge on the right."""
    p = Pen(160, 240)
    st = tones(STEEL)
    p.poly([(34, 10), (140, 16), (150, 152), (34, 156)], st["base"], st["line"])
    p.poly([(124, 15), (140, 16), (150, 152), (132, 152)], (240, 243, 248))
    p.line([(140, 18), (149, 150)], st["light"], 2)
    p.poly([(96, 150), (150, 118), (150, 152), (96, 154)], st["shadow"])
    stone, hi = tones("9c6b3b"), tones("e3c493")
    ridge = [(44, 4), (16, 18), (34, 36), (4, 58), (32, 80), (10, 102), (32, 122), (8, 144), (44, 158)]
    p.poly(ridge, stone["base"], stone["line"])
    p.poly([(34, 6), (46, 6), (46, 158), (34, 158)], stone["base"])
    for (x0, y0), (x1, y1) in (((16, 18), (34, 30)), ((4, 58), (28, 72)), ((10, 102), (30, 114)), ((8, 144), (30, 152))):
        p.line([(x0 + 2, y0), (x1, y1)], hi["base"], 2)
    p.ell((84, 24, 104, 44), tones("5d6274")["base"], tones("5d6274")["line"])
    p.ell((89, 29, 99, 39), (60, 56, 76))
    guard(p, (40, 162), (0, -1), 40, 8, tones(GOLD))
    grip(p, (40, 168), (40, 226), 16, tones(WOOD), tones(GOLD))
    return p.finish()


def frost_iron_halberd():
    """The iron spear with a glacier-ice crescent frozen onto its head, frost creeping down the shaft."""
    p = Pen(240, 80)
    shaft(p, (6, 42), (176, 40), 11, tones("9c6b3b"), (0.25, 0.6))
    for x in range(30, 170, 22):
        p.ell((x - 3, 34, x + 3, 40), (200, 240, 250))
    ice = tones("9fdcf5")
    p.poly([(150, 36), (158, 6), (180, 2), (200, 12), (184, 24), (172, 36)], ice["base"], ice["line"])
    p.poly([(150, 46), (164, 74), (186, 78), (176, 56), (172, 46)], ice["base"], ice["line"])
    p.line([(160, 10), (164, 32)], ice["light"], 2)
    p.line([(166, 70), (164, 50)], ice["light"], 2)
    spearhead(p, (174, 40), (236, 38), 30, tones("aeb4c0"))
    p.poly([(168, 30), (180, 30), (180, 50), (168, 50)], tones("2b4f9c")["base"], tones("2b4f9c")["line"])
    for x, y in ((206, 18), (150, 64), (226, 60)):
        sparkle(p, x, y, (220, 245, 255), 2)
    return p.finish()


def jade_ward_blade():
    """The jade blade with the Pendant grown into a jade bi disc hanging from the pommel as a hand shield."""
    p = Pen(160)
    jade, bright = tones("4fae6a"), tones("7fe0c0")
    blade(p, (40, 102), (40, 8), 16, jade)
    guard(p, (40, 104), (0, -1), 32, 7, tones(GOLD))
    grip(p, (40, 108), (40, 138), 7, tones(WOOD), tones(GOLD))
    cord = tones("d9473d")
    p.line([(40, 144), (70, 146), (90, 126)], cord["line"], 5)
    p.line([(40, 144), (70, 146), (90, 126)], cord["base"], 3)
    p.ell((82, 84, 154, 156), bright["base"], bright["line"])
    p.ell((88, 90, 148, 150), jade["base"])
    p.d.arc((90, 92, 146, 148), 200, 290, fill=bright["light"] + (255,), width=3)
    for a in range(0, 360, 40):
        r = math.radians(a)
        x, y = 118 + 22 * math.cos(r), 120 + 22 * math.sin(r)
        p.ell((x - 2, y - 2, x + 2, y + 2), jade["shadow"])
    p.ell((106, 108, 130, 132), bright["line"])
    p.d.ellipse((108, 110, 128, 130), fill=(0, 0, 0, 0))
    sparkle(p, 50, 20)
    return p.finish()


ITEMS = {
    "honed_jian": honed_jian, "twin_dragon_jian": twin_dragon_jian, "heaven_splitting_sword": heaven_splitting_sword,
    "phoenix_edge": phoenix_edge, "vermilion_bird_blade": vermilion_bird_blade, "storm_saber": storm_saber,
    "thunderclap_saber": thunderclap_saber, "tribulation_saber": tribulation_saber, "living_staff": living_staff,
    "phantom_dagger": phantom_dagger, "thousand_phantom_blades": thousand_phantom_blades,
    "thousand_cuts_canon": thousand_cuts_canon, "mountain_cleaver": mountain_cleaver,
    "frost_iron_halberd": frost_iron_halberd, "jade_ward_blade": jade_ward_blade,
}


def footprint(item_id):
    items = {i["id"]: i for i in json.loads((ROOT / "Content" / "items.json").read_text())}
    return {tuple(c) for c in items[item_id]["footprint"]}


def item_art(item_id):
    """A Sword Evolved Item at 64 pixels to a cell, cleared outside its footprint."""
    import lantern_cultivators

    def scaled_pen(w=160, h=None):
        p = lantern_cultivators.Pen(round(w * lp.ITEM_SCALE), round((h or w) * lp.ITEM_SCALE))
        p.d = lp.ScaledDraw(p.d, lp.ITEM_SCALE)
        return p
    g = globals()
    saved = g["Pen"]
    g["Pen"] = scaled_pen
    try:
        img = ITEMS[item_id]()
    finally:
        g["Pen"] = saved
    cells = footprint(item_id)
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            if (x // 64, y // 64) not in cells:
                px[x, y] = (0, 0, 0, 0)
    return img


def main(out_dir):
    from PIL import ImageDraw
    sheets = json.loads((ROOT / "Content" / "sheets.json").read_text())
    ids = list(ITEMS)
    cols, cell, gap = 5, 64, 12
    tile = 3 * cell + gap
    w = cols * (2 * tile + gap) + gap
    rows = -(-len(ids) // cols)
    h = 24 + rows * (tile + 22) + gap
    img = Image.new("RGBA", (w, h), lp.BG + (255,))
    d = ImageDraw.Draw(img)
    d.text((6, 6), "Sword Evolved Items at 64 px to a cell: today (left), M47 (right)", fill=lp.TEXT)
    for k, iid in enumerate(ids):
        r, c = divmod(k, cols)
        x0, y0 = gap + c * (2 * tile + gap), 24 + r * (tile + 22)
        cells = footprint(iid)
        today = Image.open(ROOT / "Content" / sheets["items"][iid]).convert("RGBA")
        for j, im in enumerate((today, item_art(iid))):
            x = x0 + j * tile
            for cx, cy in cells:
                d.rectangle((x + cx * cell + 1, y0 + cy * cell + 1, x + cx * cell + cell - 2, y0 + cy * cell + cell - 2),
                            fill=lp.PANEL + (255,), outline=(70, 62, 92))
            img.alpha_composite(im, (x, y0))
        d.text((x0, y0 + tile - gap + 2), iid, fill=lp.TEXT)
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    img.resize((w * 2, h * 2), Image.NEAREST).save(out / "sword-evolved-items.png")
    print("wrote", out / "sword-evolved-items.png")

if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/m47")
