"""Lantern pixel Mage Sect batch for M38d (GDD 14y, "M37 sign-off"): the three bought Mage
Cultivators with every Pose, and the Mage Sect's 13 other Items (the Fireball Scroll came in M38a).

Each subject keeps the design it has in the game today with the Lantern treatment
(tools/lantern_poses.py, tools/lantern_sword.py, tools/lantern_alchemy.py):

- Young Scholar: brown hair under a black scholar's cap with side wings, a purple robe over white
  with a green sash, a big hanging scroll with red characters, and paper talismans floating near.
- Thunder Sage: a topknot with a gold crown, a long brown beard, eyes closed, a blue robe trimmed in
  gold, a white feather fan, and lightning crackling at his other hand. His Innate powers Lightning.
- Moon Priestess: long silver hair with a blue jewel, a gold crescent moon behind her head, a white
  robe with pale blue bands, and water orbs floating around her. Her Innate opens with chill.

Items are drawn on 80 pixels to a cell and redrawn at 64 for the game.

Contact sheet:  python3 tools/lantern_mage.py docs/concept-art/m38
"""
import math
import sys
from pathlib import Path

from PIL import Image

import lantern_poses as lp
import lantern_sword as ls
from lantern_art import sparkle
from lantern_cultivators import OUTLINE, SKIN, Pen, blush, sheen, small_eye, tones
from lantern_cultivators import MOUTH as LIP
from lantern_poses import RED, XPen, arm_of, body, closed_eyes, figure, hop, place_head, shift, with_, xf

GLINT = (255, 252, 236)
INK = (90, 84, 104)


# MARK: Shared props

def paper_tag(p, x, y, angle=0):
    """A small floating paper talisman with a red stroke, centered on (x, y)."""
    paper = tones("f6f1e6")
    t = XPen(p, xf((0, 0), angle, (x, y)))
    t.poly([(-5, -9), (5, -9), (5, 9), (-5, 9)], paper["base"], paper["line"])
    t.line([(0, -6), (0, 6)], RED, 2)
    t.line([(-3, -2), (3, -3)], RED)


def orb(p, x, y, r=5, col="5aa9e6"):
    """A floating water orb with a highlight."""
    t = tones(col)
    p.ell((x - r, y - r, x + r, y + r), t["base"], t["line"])
    p.ell((x - r + 2, y - r + 2, x, y), t["light"])
    p.px(x - r + 2, y - r + 2, GLINT)


def spark(p, x, y, s=6):
    """A small lightning crackle around (x, y)."""
    lp.bolt(p, [(x - s, y - s), (x, y - s // 2), (x - s // 2, y), (x + s, y + s // 2)])


# MARK: Heads (face centered on 80, 30; neck at 80, 46)

def scholar_head(p):
    """A brown bob, a black scholar's cap with two stiff wings out to the sides, bright eyes and a
    small smile."""
    k, h, cap = tones(SKIN), tones("6b4226"), tones("2b2a33")
    p.poly([(63, 22), (97, 22), (99, 44), (94, 50), (90, 40), (70, 40), (66, 50), (61, 44)], h["shadow"], h["line"])
    p.ell((66, 14, 94, 46), k["base"], k["line"])
    p.poly([(91, 34), (93, 37), (91, 42), (87, 44)], k["shadow"])
    p.poly([(64, 30), (66, 16), (80, 12), (94, 16), (96, 30), (90, 22), (80, 20), (70, 22)], h["base"], h["line"])
    sheen(p, h, (66, 12, 94, 26))
    small_eye(p, 74, 33, (90, 60, 40))
    small_eye(p, 86, 33, (90, 60, 40))
    p.line([(78, 40), (80, 41), (82, 40)], LIP)
    blush(p)
    p.poly([(66, 4), (94, 4), (96, 17), (64, 17)], cap["base"], cap["line"])
    p.poly([(86, 4), (94, 4), (96, 17), (88, 17)], cap["shadow"])
    p.line([(67, 6), (92, 6)], cap["light"])
    for x0, s in ((64, -1), (96, 1)):
        p.poly([(x0, 10), (x0 + s * 14, 8), (x0 + s * 14, 12), (x0, 14)], cap["base"], cap["line"])
    p.poly([(64, 15), (96, 15), (96, 18), (64, 18)], tones("6a3fa0")["base"], cap["line"])


def sage_head(p):
    """A brown topknot in a gold crown, eyes closed, a mustache and a long brown beard to the
    chest."""
    k, h, gold = tones(SKIN), tones("6b4226"), tones("f2c94c")
    p.ell((72, 0, 88, 14), h["base"], h["line"])
    p.poly([(70, 6), (90, 6), (90, 14), (70, 14)], gold["base"], gold["line"])
    p.poly([(74, 6), (76, 1), (80, 5), (84, 1), (86, 6)], gold["light"], gold["line"])
    p.ell((66, 12, 94, 46), k["base"], k["line"])
    p.poly([(91, 34), (93, 37), (91, 42), (87, 44)], k["shadow"])
    p.poly([(64, 32), (64, 18), (72, 12), (88, 12), (96, 18), (96, 32), (92, 22), (80, 18), (68, 22)],
           h["base"], h["line"])
    sheen(p, h, (66, 10, 94, 24))
    for x in (74, 86):
        p.line([(x - 3, 32), (x, 34), (x + 3, 32)], OUTLINE)
        p.line([(x - 4, 27), (x + 3, 26)], h["line"], 2)
    p.poly([(67, 38), (74, 44), (80, 46), (86, 44), (93, 38), (94, 52), (90, 66), (84, 76), (80, 80), (76, 76),
            (70, 66), (66, 52)], h["base"], h["line"])
    p.poly([(86, 44), (93, 38), (94, 52), (90, 66), (84, 76), (83, 62), (86, 50)], h["shadow"])
    for x0, x1 in ((75, 77), (80, 80), (85, 83)):
        p.line([(x0, 50), (x1, 72)], h["line"])
    p.poly([(70, 39), (80, 37), (90, 39), (86, 43), (80, 41), (74, 43)], h["light"], h["line"])
    blush(p, 36)


def priestess_head(glow=1.0):
    """Long silver hair past the shoulders, a blue jewel at the parting, calm blue eyes, and a gold
    crescent moon behind the head that glows brighter with `glow`, or dims below 1."""
    def draw(p):
        k, h = tones(SKIN), tones("d8dde6")
        moon = tones("f2c94c" if glow >= 1 else "a89a70")
        if glow > 1:
            r = 4 * (glow - 1)
            p.d.ellipse((46 - r, -10 - r, 88 + r, 32 + r), fill=(255, 236, 160, 70))
        p.ell((48, -8, 86, 30), moon["base"], moon["line"])
        p.d.ellipse((56, -12, 96, 26), fill=(0, 0, 0, 0))
        p.d.arc((49, -7, 85, 29), 110, 200, fill=moon["light"] + (255,), width=2)
        p.poly([(63, 18), (97, 18), (100, 44), (102, 72), (94, 76), (92, 46), (68, 46), (66, 76), (58, 72), (60, 44)],
               h["shadow"], h["line"])
        p.line([(62, 46), (62, 70)], h["line"])
        p.line([(98, 46), (98, 70)], h["line"])
        p.ell((67, 13, 93, 47), k["base"], k["line"])
        p.poly([(90, 34), (92, 38), (90, 43), (86, 45)], k["shadow"])
        p.poly([(64, 34), (65, 18), (72, 11), (88, 11), (95, 18), (96, 34), (90, 22), (80, 18), (70, 22)],
               h["base"], h["line"])
        sheen(p, h, (66, 10, 94, 26))
        jewel = tones("5aa9e6")
        p.poly([(80, 11), (84, 15), (80, 20), (76, 15)], jewel["base"], jewel["line"])
        p.px(79, 14, GLINT)
        small_eye(p, 74, 33, (70, 120, 190))
        small_eye(p, 86, 33, (70, 120, 190))
        p.line([(78, 40), (80, 41), (82, 40)], LIP)
        blush(p)
    return draw


# MARK: Young Scholar

SCHOLAR = ("6a3fa0", "f6f1e6", "f6f1e6", "3f9b4b", "4b4f5c", "2b2a33")


def held_scroll(p, hand, angle=0, length=48):
    """The Scholar's big hanging scroll held by its top rod at `hand`: cream paper with red
    characters, and a lower rod `length` pixels down."""
    wood, gold, paper = tones("9c6b3b"), tones("f7d14e"), tones("f3e8cf")
    x = XPen(p, xf((0, 0), angle, hand))
    x.poly([(-2, 0), (24, 0), (24, length), (-2, length)], paper["base"], paper["line"])
    x.poly([(18, 0), (24, 0), (24, length), (18, length)], paper["shadow"])
    for y0 in (6, 6 + (length - 12) // 2):
        x.line([(8, y0), (8, y0 + 12)], RED, 2)
        x.line([(4, y0 + 4), (12, y0 + 3)], RED)
        x.line([(14, y0 + 2), (14, y0 + 10)], INK)
    for y0 in (-3, length - 3):
        x.poly([(-6, y0), (28, y0), (28, y0 + 6), (-6, y0 + 6)], wood["base"], wood["line"])
        x.ell((-9, y0 - 1, -3, y0 + 7), gold["base"], gold["line"])
        x.ell((25, y0 - 1, 31, y0 + 7), gold["shadow"], gold["line"])


def scholar_draw(q):
    p = Pen()
    if "ground_scroll" in q:
        wood, paper = tones("9c6b3b"), tones("f3e8cf")
        p.poly([(104, 140), (150, 138), (152, 148), (106, 150)], paper["base"], paper["line"])
        for x in (114, 126, 138):
            p.line([(x, 142), (x + 2, 146)], RED, 2)
        p.poly([(98, 136), (104, 136), (106, 152), (100, 152)], wood["base"], wood["line"])
    figure(p, body(q), *SCHOLAR, skirt=True)
    arm_of(p, q["back"], SCHOLAR[0], -1, cuff=15)
    place_head(p, body(q), q.get("head", scholar_head))
    if "scroll" in q:
        held_scroll(p, *q["scroll"])
    arm_of(p, q["front"], SCHOLAR[0], 1, cuff=15)
    for x, y, a in q.get("tags", []):
        paper_tag(p, x, y, a)
    for sx, sy in q.get("sparkles", []):
        sparkle(p, sx, sy, (255, 230, 200), 2)
    return p.finish()


SCHOLAR_BASE = dict(lp.MAGE_IDLE)
SCHOLAR_BASE.pop("tal")
SCHOLAR_IDLE = with_(SCHOLAR_BASE, back=((66, 58), (62, 74), (72, 80), False),
                     front=((94, 58), (106, 70), (106, 56), False), scroll=((104, 54), 0, 48),
                     tags=[(36, 36, -12), (134, 22, 10)])
SCHOLAR_ATTACK = with_(SCHOLAR_BASE, tilt=-4, back=((66, 58), (56, 70), (48, 80), True),
                       front=((94, 58), (110, 58), (120, 50), False), scroll=((118, 48), -8, 48),
                       tags=[(142, 30, -60), (152, 56, -80), (130, 84, -70)])
SCHOLAR_SLAIN = with_(lp.MAGE_SLAIN, head=closed_eyes(scholar_head), ground_scroll=True,
                      tags=[(28, 146, 80), (150, 128, -70)])
for k in ("staff", "glow", "paper_ground"):
    SCHOLAR_SLAIN.pop(k)
SCHOLAR_VICTORY = with_(SCHOLAR_BASE, tilt=4, back=((66, 58), (56, 44), (54, 30), False),
                        front=((94, 58), (108, 44), (114, 30), False), scroll=((112, 28), 0, 48),
                        head=closed_eyes(scholar_head, happy=True),
                        tags=[(30, 30, -20), (148, 20, 20), (24, 70, 10), (150, 88, -10)])


def scholar_poses():
    idle = [scholar_draw(with_(shift(SCHOLAR_IDLE, lp.UPPER, 0, d), scroll=((104, 54 + d), 0, 48),
                               tags=[(36, 36 - b, -12), (134, 22 + b, 10)]))
            for d, b in ((0, 0), (1, 2), (2, 3), (1, 2))]
    attack = [scholar_draw(with_(lp.reach(SCHOLAR_ATTACK, "front", dx, -dx // 2),
                                 scroll=((118 + dx, 48 - dx // 2), -8, 48),
                                 tags=[(x + dx * 2, y, a) for x, y, a in SCHOLAR_ATTACK["tags"]]))
              for dx in (0, 2, 4, 2)]
    slain = [scholar_draw(shift(SCHOLAR_SLAIN, ["shoulders", "neck", "back", "front"], 0, d)) for d in (0, 0, 1, 1)]
    victory = []
    for k, d in enumerate((0, 2, 3, 2)):
        tags = [(x, y - (k % 2) * 3, a + k * 8) for x, y, a in SCHOLAR_VICTORY["tags"]]
        victory.append(hop(scholar_draw(with_(SCHOLAR_VICTORY, tags=tags)), -d))
    return idle, attack, slain, victory


# MARK: Thunder Sage

SAGE = ("2f5fb0", "f2c94c", "f6f1e6", "f2c94c", "4b4f5c", "2b2a33")


def feather_fan(p, grip, angle=0):
    """A white feather fan on a short handle held at `grip`, turned by `angle`."""
    feather, wood = tones("eef0f5"), tones("8a5a2b")
    x = XPen(p, xf((0, 0), angle, grip))
    x.line([(0, 4), (0, -8)], wood["line"], 5)
    x.line([(0, 4), (0, -8)], wood["base"], 3)
    pts = [(0, -8)] + [(math.sin(a) * 20, -8 - math.cos(a) * 26) for a in (i * math.pi / 10 for i in range(-4, 5))]
    x.poly(pts, feather["base"], feather["line"])
    x.poly([(0, -8)] + pts[5:], feather["shadow"])
    for i in range(-3, 4):
        a = i * math.pi / 10
        x.line([(0, -8), (math.sin(a) * 18, -8 - math.cos(a) * 23)], feather["line"])
    x.ell((-3, -11, 3, -5), tones("2f5fb0")["base"], wood["line"])


def sage_draw(q):
    p = Pen()
    if "fan_ground" in q:
        feather_fan(p, *q["fan_ground"])
    figure(p, body(q), *SAGE, skirt=True)
    arm_of(p, q["back"], SAGE[0], -1, cuff=15)
    place_head(p, body(q), q.get("head", sage_head))
    if "fan" in q:
        feather_fan(p, q["back"][2], q["fan"])
    arm_of(p, q["front"], SAGE[0], 1, cuff=15)
    for x, y, s in q.get("sparks", []):
        spark(p, x, y, s)
    for pts in q.get("bolts", []):
        lp.bolt(p, pts)
    for x, y, r in q.get("smoke", []):
        t = tones("8e95a3")
        p.ell((x - r, y - r, x + r, y + r), t["base"], t["line"])
    return p.finish()


SAGE_BASE = dict(lp.MAGE_IDLE)
SAGE_BASE.pop("tal")
SAGE_IDLE = with_(SAGE_BASE, back=((66, 58), (60, 74), (70, 72), False), fan=-20,
                  front=((94, 58), (106, 50), (112, 38), True), sparks=[(118, 28, 6), (126, 40, 5)])
BOLT = [(126, 42), (136, 36), (134, 46), (146, 40), (144, 52), (156, 46)]
SAGE_ATTACK = with_(SAGE_BASE, tilt=-4, back=((66, 58), (54, 66), (44, 62), False), fan=60,
                    front=((94, 58), (108, 54), (120, 48), True), bolts=[BOLT], sparks=[(124, 40, 4)])
SAGE_SLAIN = with_(lp.MAGE_SLAIN, head=closed_eyes(sage_head), fan_ground=((122, 146), -80),
                   smoke=[(96, 80, 4), (104, 72, 3)], sparks=[(132, 128, 4)])
for k in ("staff", "glow", "paper_ground"):
    SAGE_SLAIN.pop(k)
SAGE_VICTORY = with_(SAGE_BASE, tilt=4, back=((66, 58), (56, 42), (54, 28), False), fan=-10,
                     front=((94, 58), (106, 42), (110, 28), True), head=closed_eyes(sage_head, happy=True),
                     sparks=[(118, 18, 6), (128, 32, 5), (30, 46, 5), (132, 60, 4)])


def sage_poses():
    idle = [sage_draw(with_(shift(SAGE_IDLE, lp.UPPER, 0, d),
                            sparks=[(118 + j, 28 + d, 6 - j), (126 - j, 40 + d, 5)][:1 + k % 2]))
            for k, (d, j) in enumerate(((0, 0), (1, 2), (2, 1), (1, 3)))]
    attack = []
    for k, dx in enumerate((0, 2, 4, 2)):
        jag = [(x + dx, y + (k % 2) * (2 if i % 2 else -2)) for i, (x, y) in enumerate(BOLT)]
        attack.append(sage_draw(with_(lp.reach(SAGE_ATTACK, "front", dx, -dx // 2), bolts=[jag],
                                      sparks=[(124 + dx, 40 - dx // 2, 4)])))
    slain = [sage_draw(with_(shift(SAGE_SLAIN, ["shoulders", "neck", "back", "front"], 0, d),
                             smoke=[(96, 80 - k, 4), (104, 72 - k, 3)], sparks=[(132, 128, 4)][:k % 2]))
             for k, d in enumerate((0, 0, 1, 1))]
    victory = [hop(sage_draw(with_(SAGE_VICTORY, sparks=SAGE_VICTORY["sparks"][k % 2:] if k % 2 else
                                   SAGE_VICTORY["sparks"])), -d) for k, d in enumerate((0, 2, 3, 2))]
    return idle, attack, slain, victory


# MARK: Moon Priestess

PRIESTESS = ("eef2f7", "8fc8e8", "8fc8e8", "6aa8d8", "4b4f5c", "6a7fa0")


def bands(p, q):
    """Two pale blue bands across her long robe."""
    (wlx, wly), (wrx, wry) = q["waist"]
    b = tones("b8dcf0")
    for y0, s in ((wly + 30, 10), (wly + 44, 13)):
        p.poly([(wlx - s, y0), (wrx + s, y0), (wrx + s + 1, y0 + 4), (wlx - s - 1, y0 + 4)], b["base"], b["line"])


def priestess_draw(q):
    p = Pen()
    for x, y, r in q.get("puddle", []):
        t = tones("5aa9e6")
        p.ell((x - r * 2, y - r // 2, x + r * 2, y + r // 2), t["base"], t["line"])
    if q.get("wave"):
        ls.slash_arc(p, *q["wave"])
    figure(p, body(q), *PRIESTESS, skirt=True)
    bands(p, q)
    arm_of(p, q["back"], PRIESTESS[0], -1, cuff=15)
    place_head(p, body(q), q.get("head", priestess_head()))
    arm_of(p, q["front"], PRIESTESS[0], 1, cuff=15)
    for x, y, r in q.get("orbs", []):
        orb(p, x, y, r)
    for sx, sy in q.get("sparkles", []):
        sparkle(p, sx, sy, (220, 240, 255), 2)
    return p.finish()


PRIESTESS_BASE = dict(lp.MAGE_IDLE)
PRIESTESS_BASE.pop("tal")
ORBS = [(28, 80, 5), (132, 70, 5), (138, 96, 4)]
PRIESTESS_IDLE = with_(PRIESTESS_BASE, back=((66, 58), (66, 76), (76, 82), False),
                       front=((94, 58), (94, 76), (84, 82), False), orbs=ORBS)
PRIESTESS_ATTACK = with_(PRIESTESS_BASE, tilt=-4, back=((66, 58), (56, 70), (50, 80), True),
                         front=((94, 58), (110, 56), (122, 52), True), wave=((96, 18, 156, 92), 300, 400, (90, 169, 230), 4),
                         orbs=[(138, 40, 5), (148, 56, 6), (140, 74, 5)])
PRIESTESS_SLAIN = with_(lp.MAGE_SLAIN, head=closed_eyes(priestess_head(0.5)), puddle=[(128, 148, 6), (30, 148, 4)],
                        orbs=[(140, 136, 3)])
for k in ("staff", "glow", "paper_ground"):
    PRIESTESS_SLAIN.pop(k)
PRIESTESS_VICTORY = with_(PRIESTESS_BASE, tilt=4, back=((66, 58), (56, 42), (52, 28), True),
                          front=((94, 58), (104, 42), (108, 28), True),
                          head=closed_eyes(priestess_head(1.6), happy=True), sparkles=[(30, 20), (134, 14)])


def priestess_poses():
    idle = [priestess_draw(with_(shift(PRIESTESS_IDLE, lp.UPPER, 0, d),
                                 orbs=[(x, y + (b if i % 2 else -b), r) for i, (x, y, r) in enumerate(ORBS)]))
            for d, b in ((0, 0), (1, 2), (2, 3), (1, 2))]
    attack = [priestess_draw(with_(lp.reach(PRIESTESS_ATTACK, "front", dx, -dx // 2),
                                   orbs=[(x + dx * 2, y, r) for x, y, r in PRIESTESS_ATTACK["orbs"]]))
              for dx in (0, 2, 4, 2)]
    slain = [priestess_draw(shift(PRIESTESS_SLAIN, ["shoulders", "neck", "back", "front"], 0, d))
             for d in (0, 0, 1, 1)]
    victory = []
    for k, d in enumerate((0, 2, 3, 2)):
        a0 = k * math.pi / 8
        orbs = [(80 + math.cos(a0 + i * 2.1) * 56, 64 + math.sin(a0 + i * 2.1) * 18, 5) for i in range(3)]
        victory.append(hop(priestess_draw(with_(PRIESTESS_VICTORY, orbs=orbs)), -d))
    return idle, attack, slain, victory


SUBJECTS = [
    ("skin_mage_scholar", "Young Scholar", 160, scholar_poses, -1),
    ("skin_mage_thunder_sage", "Thunder Sage", 160, sage_poses, -1),
    ("skin_mage_moon_priestess", "Moon Priestess", 160, priestess_poses, -1),
]


# MARK: Items (80 pixels to a cell, like lantern_art)

def small_scroll(p, glyph, tag):
    """lantern_art's Fireball Scroll body: a 1x1 hanging Scroll with `glyph(p, cx, cy)` between
    ink lines and a seal tag of color `tag`."""
    wood, gold, paper = tones("9c6b3b"), tones("f7d14e"), tones("f3e8cf")
    p.poly([(14, 12), (66, 12), (66, 62), (14, 62)], paper["base"], paper["line"])
    p.poly([(56, 12), (66, 12), (66, 62), (56, 62)], paper["shadow"])
    p.line([(15, 14), (15, 60)], paper["light"])
    for y in (24, 50):
        p.line([(20, y), (28, y)], INK, 2)
        p.line([(52, y), (60, y)], INK, 2)
    glyph(p, 40, 36)
    for y0 in (6, 60):
        p.poly([(10, y0), (70, y0), (70, y0 + 7), (10, y0 + 7)], wood["base"], wood["line"])
        p.line([(11, y0 + 1), (69, y0 + 1)], wood["light"])
        p.line([(11, y0 + 6), (69, y0 + 6)], wood["shadow"])
        p.ell((4, y0 - 1, 12, y0 + 8), gold["base"], gold["line"])
        p.ell((68, y0 - 1, 76, y0 + 8), gold["shadow"], gold["line"])
    t = tones(tag)
    p.line([(40, 67), (40, 70)], t["line"])
    p.poly([(35, 70), (45, 70), (45, 78), (40, 76), (35, 78)], t["base"], t["line"])
    p.line([(37, 72), (43, 72)], t["light"])


def ice_glyph(p, cx, cy):
    ice = tones("8fd8f0")
    p.poly([(cx - 16, cy + 10), (cx + 2, cy - 6), (cx - 2, cy - 10), (cx + 16, cy - 16), (cx + 10, cy + 2),
            (cx + 6, cy - 2), (cx - 10, cy + 16)], ice["base"], ice["line"])
    p.line([(cx - 12, cy + 10), (cx + 12, cy - 12)], ice["light"], 2)
    for dx, dy in ((-6, -8), (8, 8)):
        p.line([(cx + dx - 3, cy + dy), (cx + dx + 3, cy + dy)], ice["line"])
        p.line([(cx + dx, cy + dy - 3), (cx + dx, cy + dy + 3)], ice["line"])


def echo_glyph(p, cx, cy):
    t = tones("9c60d8")
    for r in (14, 9, 4):
        p.d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=t["base"] + (255,), width=2)
    p.line([(cx - 16, cy), (cx + 16, cy)], t["line"])


def shield_glyph(p, cx, cy):
    t = tones("a0703e")
    p.poly([(cx - 12, cy - 14), (cx + 12, cy - 14), (cx + 12, cy), (cx, cy + 14), (cx - 12, cy)], t["base"], t["line"])
    p.poly([(cx + 2, cy - 14), (cx + 12, cy - 14), (cx + 12, cy), (cx + 2, cy + 12)], t["shadow"])
    p.line([(cx - 9, cy - 11), (cx - 9, cy - 2)], t["light"], 2)
    p.ell((cx - 4, cy - 6, cx + 4, cy + 2), tones("f7d14e")["base"], t["line"])


def heart_glyph(p, cx, cy):
    red, leaf = tones("d9473d"), tones("4fae6a")
    p.ell((cx - 12, cy - 10, cx, cy + 2), red["base"], red["line"])
    p.ell((cx, cy - 10, cx + 12, cy + 2), red["base"], red["line"])
    p.poly([(cx - 12, cy - 3), (cx + 12, cy - 3), (cx, cy + 12)], red["base"], red["line"])
    p.ell((cx - 9, cy - 7, cx - 4, cy - 2), red["light"])
    p.poly([(cx, cy - 10), (cx + 6, cy - 18), (cx + 10, cy - 14)], leaf["base"], leaf["line"])


def ink_glyph(p, cx, cy):
    t = tones("3f9b4b")
    p.ell((cx - 12, cy - 12, cx + 12, cy + 10), t["base"], t["line"])
    for dx, dy, r in ((-14, 8, 4), (14, -10, 3), (10, 12, 3)):
        p.ell((cx + dx - r, cy + dy - r, cx + dx + r, cy + dy + r), t["base"], t["line"])
    p.ell((cx - 8, cy - 8, cx - 2, cy - 2), t["light"])
    p.line([(cx + 2, cy - 28), (cx - 2, cy - 14)], OUTLINE, 3)


def bolt_glyph(p, cx, cy):
    t = tones("b48ae8")
    p.d.ellipse((cx - 18, cy - 22, cx + 18, cy + 22), fill=(214, 180, 255, 90))
    pts = [(cx + 6, cy - 22), (cx - 8, cy - 2), (cx + 4, cy), (cx - 6, cy + 22)]
    p.line(pts, t["line"], 6)
    p.line(pts, (255, 235, 120), 3)


def star_glyph(p, cx, cy):
    t = tones("3f6fc0")
    stars = [(cx - 14, cy + 12), (cx - 4, cy - 2), (cx + 12, cy + 4), (cx + 8, cy - 18), (cx - 12, cy - 16)]
    p.line(stars[:4], t["base"], 1)
    p.line([stars[1], stars[4]], t["base"], 1)
    for x, y in stars:
        p.ell((x - 3, y - 3, x + 3, y + 3), (255, 230, 150), t["line"])


def ice_lance_scroll():
    p = Pen(80)
    small_scroll(p, ice_glyph, "3f8fd0")
    return p.finish()


def echo_scroll():
    p = Pen(80)
    small_scroll(p, echo_glyph, "9c60d8")
    return p.finish()


def barrier_scroll():
    p = Pen(80)
    small_scroll(p, shield_glyph, "8a5a2b")
    return p.finish()


def healing_sutra():
    p = Pen(80)
    small_scroll(p, heart_glyph, "3f9b4b")
    return p.finish()


def spirit_ink_scroll():
    p = Pen(80, 160)
    ls.scroll(p, 80, 160, ink_glyph, tag="3f9b4b")
    return p.finish()


def chain_lightning_scroll():
    p = Pen(80, 160)
    ls.scroll(p, 80, 160, bolt_glyph, tag="9c60d8")
    sparkle(p, 66, 26, (230, 210, 255), 3)
    return p.finish()


def star_chart():
    p = Pen(80, 160)
    ls.scroll(p, 80, 160, star_glyph, tag="3f6fc0")
    return p.finish()


def meteor_scroll():
    """The 2x2 Scroll: a wide hanging Scroll with a blazing meteor and its trail across the paper."""
    p = Pen(160)
    wood, gold, paper = tones("9c6b3b"), tones("f7d14e"), tones("f3e8cf")
    fire, core = tones("f28c33"), tones("f7d14e")
    p.poly([(16, 20), (144, 20), (144, 130), (16, 130)], paper["base"], paper["line"])
    p.poly([(130, 20), (144, 20), (144, 130), (130, 130)], paper["shadow"])
    p.line([(18, 22), (18, 128)], paper["light"], 2)
    for k, w in enumerate((10, 7, 4)):
        p.line([(34 + k * 4, 104 - k * 6), (82, 72)], fire["base"] if k else fire["shadow"], w)
    p.line([(36, 92), (84, 64)], (90, 84, 104), 3)
    p.ell((74, 42, 114, 82), fire["base"], fire["line"])
    p.ell((82, 50, 106, 74), core["base"])
    p.ell((86, 54, 94, 62), GLINT)
    for x, y in ((120, 40), (112, 92), (60, 50)):
        sparkle(p, x, y, (255, 220, 150), 3)
    for y in (112, 120):
        p.line([(30, y), (60, y)], INK, 2)
        p.line([(100, y), (130, y)], INK, 2)
    for y0 in (10, 128):
        p.poly([(10, y0), (150, y0), (150, y0 + 12), (10, y0 + 12)], wood["base"], wood["line"])
        p.line([(11, y0 + 2), (149, y0 + 2)], wood["light"], 2)
        p.ell((2, y0 - 2, 14, y0 + 14), gold["base"], gold["line"])
        p.ell((146, y0 - 2, 158, y0 + 14), gold["shadow"], gold["line"])
    red = tones("d9473d")
    p.poly([(72, 142), (88, 142), (88, 158), (80, 154), (72, 158)], red["base"], red["line"])
    return p.finish()


def arcane_focus():
    """A crystal ball on a gold three-claw stand, with a swirl of light inside."""
    p = Pen(80)
    gold, wood = tones("f2c94c"), tones("8a5a2b")
    p.poly([(18, 64), (62, 64), (66, 74), (14, 74)], wood["base"], wood["line"])
    p.poly([(24, 56), (56, 56), (60, 66), (20, 66)], gold["base"], gold["line"])
    p.d.ellipse((10, 4, 70, 64), fill=(170, 220, 255, 60))
    p.ell((16, 8, 64, 56), (196, 228, 246), (90, 120, 150))
    p.d.chord((16, 8, 64, 56), -20, 140, fill=(150, 190, 226, 255))
    p.d.arc((24, 18, 56, 48), 200, 470, fill=(240, 250, 255, 255), width=2)
    p.ell((22, 14, 32, 24), GLINT)
    for x in (24, 40, 56):
        p.line([(x, 60), (x + (40 - x) // 4, 50)], gold["line"], 3)
    return p.finish()


def mana_spring():
    """The 1x2 Charm: a grey stone basin with a jet of glowing blue water rising and falling back as
    droplets."""
    p = Pen(80, 160)
    stone, water = tones("a7adb8"), tones("5aa9e6")
    p.d.line([(40, 132), (40, 20)], fill=(160, 220, 255, 90), width=14)
    p.line([(40, 132), (40, 18)], water["base"], 7)
    p.line([(39, 130), (39, 20)], water["light"], 2)
    for k in range(6):
        a = math.radians(200 + k * 28)
        p.ell((40 + math.cos(a) * 22 - 3, 26 - math.sin(a) * 12 + k * 4 - 3, 40 + math.cos(a) * 22 + 3,
               26 - math.sin(a) * 12 + k * 4 + 3), water["light"], water["line"])
    p.poly([(8, 128), (72, 128), (66, 152), (14, 152)], stone["base"], stone["line"])
    p.poly([(52, 128), (72, 128), (66, 152), (50, 152)], stone["shadow"])
    p.poly([(4, 122), (76, 122), (76, 130), (4, 130)], stone["light"], stone["line"])
    p.poly([(12, 124), (68, 124), (68, 128), (12, 128)], water["base"])
    sparkle(p, 60, 12, (220, 240, 255), 3)
    return p.finish()


def paper_crane():
    """The Beast: a white folded paper crane, wings raised, with a red dot on its head."""
    p = Pen(80)
    t = tones("f3efe6")
    p.poly([(8, 50), (34, 46), (40, 58), (20, 58)], t["shadow"], t["line"])
    p.poly([(34, 46), (66, 42), (74, 20), (78, 22), (70, 48), (46, 60), (40, 58)], t["base"], t["line"])
    p.poly([(30, 46), (16, 10), (44, 40)], t["light"], t["line"])
    p.poly([(36, 46), (58, 8), (50, 44)], t["base"], t["line"])
    p.poly([(44, 44), (58, 8), (52, 44)], t["shadow"])
    p.poly([(26, 58), (54, 58), (40, 66)], t["shadow"], t["line"])
    p.ell((72, 18, 78, 24), RED, (120, 30, 30))
    p.line([(78, 22), (79, 26)], t["line"])
    return p.finish()


def thunderclap_bell():
    """A gold temple bell on a short red cord, with lightning marks ringing out from it."""
    p = Pen(80)
    gold, cord = tones("f2c94c"), tones("d9473d")
    p.line([(40, 2), (40, 14)], cord["base"], 3)
    p.ell((34, 10, 46, 20), gold["shadow"], gold["line"])
    p.poly([(28, 18), (52, 18), (56, 44), (64, 60), (16, 60), (24, 44)], gold["base"], gold["line"])
    p.poly([(44, 18), (52, 18), (56, 44), (64, 60), (48, 60)], gold["shadow"])
    p.line([(30, 24), (26, 52)], gold["light"], 3)
    p.poly([(14, 58), (66, 58), (66, 64), (14, 64)], gold["base"], gold["line"])
    p.ell((36, 62, 44, 70), gold["shadow"], gold["line"])
    for pts in ([(8, 32), (4, 38), (10, 40), (4, 48)], [(72, 32), (76, 38), (70, 40), (76, 48)]):
        lp.bolt(p, pts)
    return p.finish()


def frost_lotus():
    """A pale ice-blue lotus in full bloom on a round leaf, with frost sparkles."""
    p = Pen(80)
    leaf, petal, inner = tones("3f8f8a"), tones("cdeefa"), tones("8fd8f0")
    p.ell((6, 52, 74, 74), leaf["base"], leaf["line"])
    p.line([(40, 62), (60, 56)], leaf["light"])
    for a in (-60, -30, 30, 60):
        x = XPen(p, xf((0, 0), a, (40, 58)))
        x.poly([(0, 0), (-8, -18), (0, -30), (8, -18)], petal["shadow"], petal["line"])
    x = XPen(p, xf((0, 0), 0, (40, 58)))
    for dx in (-10, 10):
        x.poly([(dx // 2, 0), (dx - 8, -20), (dx, -34), (dx + 8, -20)], petal["base"], petal["line"])
    x.poly([(0, 0), (-8, -22), (0, -40), (8, -22)], petal["light"], petal["line"])
    p.ell((34, 44, 46, 56), inner["base"], inner["line"])
    for sx, sy in ((14, 20), (66, 28), (60, 8)):
        sparkle(p, sx, sy, (230, 248, 255), 3)
    return p.finish()


ITEMS = {
    "ice_lance_scroll": ice_lance_scroll, "spirit_ink_scroll": spirit_ink_scroll, "echo_scroll": echo_scroll,
    "arcane_focus": arcane_focus, "mana_spring": mana_spring, "chain_lightning_scroll": chain_lightning_scroll,
    "barrier_scroll": barrier_scroll, "meteor_scroll": meteor_scroll, "healing_sutra": healing_sutra,
    "star_chart": star_chart, "paper_crane": paper_crane, "thunderclap_bell": thunderclap_bell,
    "frost_lotus": frost_lotus,
}


def item_art(item_id):
    """A Mage Item at 64 pixels to a cell (see lantern_poses.item_art)."""
    import lantern_cultivators

    def scaled_pen(w=160, h=None):
        p = lantern_cultivators.Pen(round(w * lp.ITEM_SCALE), round((h or w) * lp.ITEM_SCALE))
        p.d = lp.ScaledDraw(p.d, lp.ITEM_SCALE)
        return p
    g = globals()
    saved = g["Pen"]
    g["Pen"] = scaled_pen
    try:
        return ITEMS[item_id]()
    finally:
        g["Pen"] = saved


def main(out_dir):
    import json
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    root = Path(__file__).resolve().parent.parent
    sheets = json.loads((root / "Content" / "sheets.json").read_text())

    def current(iid):
        return Image.open(root / "Content" / sheets["items"][iid]).convert("RGBA")

    all_frames = []
    for sid, name, size, fn, back in SUBJECTS:
        fr = lp.poses(fn, back)
        all_frames.append(((sid, name, size, fn, back), fr))
        lp.subject_sheet(name, size, fr).save(out / f"mage-poses-{sid}.png")
    lp.key_sheet(all_frames).save(out / "mage-poses-key.png")
    lp.animation(all_frames, out / "mage-poses.gif")
    ls.items_sheet(current, list(ITEMS), item_art, "Mage Items").save(out / "mage-items.png")
    print("wrote the Mage batch contact sheets to", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/m38")
