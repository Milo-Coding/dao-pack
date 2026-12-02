"""Lantern pixel Formation Sect batch for M38e (GDD 14y, "M37 sign-off"): the three bought Formation
Cultivators with every Pose, and the Formation Sect's 13 other Items (the Command Flag came in M38a).

Each subject keeps the design it has in the game today with the Lantern treatment
(tools/lantern_poses.py and the other lantern_<sect>.py batches):

- Array Master: grey hair in a bun with a gold hairpin, a green robe trimmed in gold, a feng-shui
  compass with a red needle, and little pennants floating near. Her Innate opens with weaken.
- Talisman Monk: a shaved head with a red mark on the brow, eyes closed, a brown robe under a red
  sash, and gold talismans floating around him. His Innate opens with shield.
- Jade-Disc Girl: brown pigtails tied with green ribbons, a pink robe with a green sash, and green
  jade discs circling her. Her Innate powers Earth.

Items are drawn on 80 pixels to a cell and redrawn at 64 for the game.

Contact sheet:  python3 tools/lantern_formation.py docs/concept-art/m38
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
JADE = "4fae6a"


# MARK: Shared props

def pennant(p, x, y, col, angle=0):
    """A little triangular pennant on a short stick, its foot at (x, y)."""
    t, wood = tones(col), tones("9c6b3b")
    f = XPen(p, xf((0, 0), angle, (x, y)))
    f.line([(0, 0), (0, -18)], wood["base"], 2)
    f.poly([(1, -18), (14, -14), (1, -9)], t["base"], t["line"])
    f.line([(2, -16), (9, -14)], t["light"])


def gold_talisman(p, x, y, angle=0):
    """A floating gold paper talisman with a red seal stroke, centered on (x, y)."""
    paper = tones("f2c94c")
    t = XPen(p, xf((0, 0), angle, (x, y)))
    t.poly([(-5, -9), (5, -9), (5, 9), (-5, 9)], paper["base"], paper["line"])
    t.line([(-4, -8), (-4, 8)], paper["light"])
    t.line([(1, -6), (1, 6)], RED, 2)
    t.line([(-2, -1), (3, -2)], RED)


def jade_disc(p, x, y, r=6, tilt=1.0):
    """A green jade bi: a flat ring with a hole, squashed by `tilt` as it turns."""
    t = tones(JADE)
    ry = max(2, r * tilt)
    p.ell((x - r, y - ry, x + r, y + ry), t["base"], t["line"])
    hr, hy = r * 0.4, ry * 0.4
    p.d.ellipse((x - hr, y - hy, x + hr, y + hy), fill=(0, 0, 0, 0), outline=t["line"] + (255,))
    p.px(x - r + 2, y - ry + 1 if ry > 2 else y, t["light"])


def compass(p, at, angle=0, needle=0):
    """The Array Master's luopan: a round wooden board with bronze rings and a red needle turned by
    `needle` degrees, centered on `at` and seen tilted toward the viewer by `angle`."""
    wood, bronze = tones("a0703e"), tones("c4932c")
    x = XPen(p, xf((0, 0), angle, at))
    x.ell((-14, -12, 14, 12), wood["base"], wood["line"])
    x.ell((-10, -8, 10, 8), bronze["base"], bronze["line"])
    x.ell((-5, -4, 5, 4), tones("f6f1e6")["base"], bronze["line"])
    for a in range(0, 360, 45):
        r = math.radians(a)
        x.px(math.cos(r) * 12, math.sin(r) * 10, bronze["light"])
    r = math.radians(needle)
    x.line([(-math.cos(r) * 5, -math.sin(r) * 4), (math.cos(r) * 6, math.sin(r) * 5)], RED, 2)


# MARK: Heads (face centered on 80, 30; neck at 80, 46)

def master_head(p):
    """Grey hair swept up into a high bun with a gold hairpin, eyes closed in a knowing squint, fine
    lines at the eyes and a small smile."""
    k, h, gold = tones(SKIN), tones("a7adb8"), tones("f2c94c")
    p.ell((70, -2, 90, 14), h["base"], h["line"])
    p.line([(62, 4), (98, 2)], gold["base"], 2)
    p.ell((94, 0, 100, 6), RED, (120, 30, 30))
    p.ell((66, 13, 94, 46), k["base"], k["line"])
    p.poly([(91, 34), (93, 37), (91, 42), (87, 44)], k["shadow"])
    p.poly([(63, 34), (64, 18), (72, 11), (88, 11), (96, 18), (97, 34), (93, 24), (80, 18), (67, 24)],
           h["base"], h["line"])
    sheen(p, h, (66, 9, 94, 24))
    for x in (74, 86):
        p.line([(x - 3, 32), (x, 34), (x + 3, 32)], OUTLINE)
    p.px(68, 31, k["line"])
    p.px(92, 31, k["line"])
    p.line([(78, 40), (80, 41), (82, 40)], LIP)
    blush(p)


def monk_head(p):
    """A shaved round head with a red mark on the brow, long earlobes, eyes closed in calm, and a
    gentle smile."""
    k = tones(SKIN)
    for x0 in (62, 92):
        p.ell((x0, 26, x0 + 6, 40), k["base"], k["line"])
    p.ell((64, 8, 96, 46), k["base"], k["line"])
    p.d.arc((67, 10, 93, 34), 200, 300, fill=k["light"] + (255,), width=2)
    p.poly([(92, 30), (95, 36), (92, 42), (87, 45)], k["shadow"])
    p.d.arc((68, 9, 92, 30), 210, 330, fill=k["shadow"] + (255,), width=1)
    p.poly([(80, 18), (83, 22), (80, 26), (77, 22)], RED, (120, 30, 30))
    for x in (73, 87):
        p.line([(x - 3, 32), (x, 34), (x + 3, 32)], OUTLINE)
    p.line([(77, 40), (80, 41), (83, 40)], LIP)
    blush(p, 36)


def jade_head(p):
    """Brown hair with straight bangs and two pigtails tied with green ribbons, big bright eyes and
    an open smile."""
    k, h, rib = tones(SKIN), tones("7a4a28"), tones(JADE)
    for x0, s in ((58, -1), (102, 1)):
        p.poly([(x0, 22), (x0 + s * 8, 26), (x0 + s * 10, 44), (x0 + s * 4, 52), (x0 - s * 2, 40)], h["base"], h["line"])
        p.line([(x0 + s * 4, 30), (x0 + s * 6, 46)], h["shadow"])
    p.ell((66, 14, 94, 46), k["base"], k["line"])
    p.poly([(91, 34), (93, 37), (91, 42), (87, 44)], k["shadow"])
    p.poly([(63, 28), (64, 16), (72, 10), (88, 10), (96, 16), (97, 28), (90, 26), (84, 22), (78, 26), (72, 22),
            (68, 27)], h["base"], h["line"])
    sheen(p, h, (66, 8, 94, 22))
    for x0, s in ((62, -1), (98, 1)):
        p.poly([(x0, 18), (x0 + s * 8, 12), (x0 + s * 8, 24)], rib["base"], rib["line"])
        p.poly([(x0, 18), (x0 + s * 6, 26), (x0 + s * 2, 28)], rib["shadow"], rib["line"])
        p.ell((x0 - 2, 16, x0 + 2, 20), rib["light"], rib["line"])
    small_eye(p, 74, 33, (90, 60, 40))
    small_eye(p, 86, 33, (90, 60, 40))
    p.poly([(78, 39), (82, 39), (80, 42)], LIP)
    blush(p)


# MARK: Array Master

MASTER = ("3f8f5a", "c4932c", "f6f1e6", "c4932c", "4b4f5c", "2b2a33")
PENNANTS = [(28, 46, "d9473d"), (128, 20, "f2c94c"), (138, 82, "3f6fc0")]


def master_draw(q):
    p = Pen()
    for x, y, c, a in q.get("ground", []):
        pennant(p, x, y, c, a)
    if "compass_ground" in q:
        compass(p, q["compass_ground"], 0, 90)
    figure(p, body(q), *MASTER, skirt=True)
    arm_of(p, q["back"], MASTER[0], -1, cuff=15)
    place_head(p, body(q), q.get("head", master_head))
    if "compass" in q:
        compass(p, *q["compass"])
    arm_of(p, q["front"], MASTER[0], 1, cuff=15)
    for x, y, c, a in q.get("pennants", []):
        pennant(p, x, y, c, a)
    if "ring" in q:
        lp.array_ring(p, *q["ring"])
    return p.finish()


MASTER_BASE = dict(lp.MAGE_IDLE)
MASTER_BASE.pop("tal")
MASTER_IDLE = with_(MASTER_BASE, back=((66, 58), (62, 74), (74, 80), False),
                    front=((94, 58), (104, 74), (100, 68), False), compass=((106, 66), -10, 0),
                    pennants=[(x, y, c, 0) for x, y, c in PENNANTS])
MASTER_ATTACK = with_(MASTER_BASE, tilt=-4, back=((66, 58), (56, 70), (48, 80), True),
                      front=((94, 58), (108, 58), (118, 52), False), compass=((124, 50), -20, 0),
                      pennants=[(142, 40, "d9473d", -70), (150, 64, "f2c94c", -80), (140, 90, "3f6fc0", -60)],
                      ring=((146, 66), 14))
MASTER_SLAIN = with_(lp.MAGE_SLAIN, head=closed_eyes(master_head), compass_ground=(126, 142),
                     ground=[(30, 150, "d9473d", -80), (148, 150, "3f6fc0", 70)])
for k in ("staff", "glow", "paper_ground"):
    MASTER_SLAIN.pop(k)
MASTER_VICTORY = with_(MASTER_BASE, tilt=4, back=((66, 58), (58, 76), (70, 84), False),
                       front=((94, 58), (108, 44), (114, 30), False), compass=((116, 24), 0, -90),
                       head=closed_eyes(master_head, happy=True))


def master_poses():
    idle = [master_draw(with_(shift(MASTER_IDLE, lp.UPPER, 0, d), compass=((106, 66 + d), -10, n),
                              pennants=[(x, y + (b if i % 2 else -b), c, 0) for i, (x, y, c) in enumerate(PENNANTS)]))
            for d, b, n in ((0, 0, -20), (1, 2, 10), (2, 3, -10), (1, 2, 20))]
    attack = [master_draw(with_(lp.reach(MASTER_ATTACK, "front", dx, -dx // 2),
                                compass=((124 + dx, 50 - dx // 2), -20, 0),
                                pennants=[(x + dx * 2, y, c, a) for x, y, c, a in MASTER_ATTACK["pennants"]],
                                ring=((146, 66), 12 + dx)))
              for dx in (0, 2, 4, 2)]
    slain = [master_draw(shift(MASTER_SLAIN, ["shoulders", "neck", "back", "front"], 0, d)) for d in (0, 0, 1, 1)]
    victory = []
    for k, d in enumerate((0, 2, 3, 2)):
        a0 = k * math.pi / 6
        pen = [(80 + math.cos(a0 + i * 2.1) * 56, 72 + math.sin(a0 + i * 2.1) * 16, c, 0)
               for i, (_, _, c) in enumerate(PENNANTS)]
        victory.append(hop(master_draw(with_(MASTER_VICTORY, pennants=pen, compass=((116, 24), 0, -90 + k * 90))), -d))
    return idle, attack, slain, victory


# MARK: Talisman Monk

MONK = ("8a5a2b", "5c3b21", "f6f1e6", "b0302f", "4b4f5c", "3a2a20")


def kasaya(p, q):
    """The red sash worn over one shoulder, across the chest to the far hip."""
    (slx, sly), (srx, sry) = q["shoulders"]
    (wlx, wly), (wrx, wry) = q["waist"]
    t = tones("b0302f")
    p.poly([(slx + 2, sly - 2), (slx + 10, sly - 2), (wrx + 2, wry - 2), (wrx - 2, wry + 8), (wrx - 10, wry + 4)],
           t["base"], t["line"])
    p.line([(slx + 5, sly), (wrx - 4, wry)], t["light"])


def beads(p, hand):
    t = tones("6b4226")
    hx, hy = hand
    for k in range(7):
        a = math.radians(70 + k * 25)
        p.ell((hx + math.cos(a) * 7 - 2, hy + math.sin(a) * 9 - 2, hx + math.cos(a) * 7 + 2,
               hy + math.sin(a) * 9 + 2), t["base"], t["line"])


def monk_draw(q):
    p = Pen()
    for x, y, a in q.get("ground", []):
        gold_talisman(p, x, y, a)
    if q.get("shield"):
        r, a = q["shield"]
        p.d.ellipse((80 - r, 78 - r * 1.3, 80 + r, 78 + r * 1.3), fill=(255, 220, 120, a))
        p.d.ellipse((80 - r, 78 - r * 1.3, 80 + r, 78 + r * 1.3), outline=(255, 230, 150, 200), width=2)
    figure(p, body(q), *MONK, skirt=True)
    kasaya(p, q)
    arm_of(p, q["back"], MONK[0], -1, cuff=15)
    if q.get("beads"):
        beads(p, q["back"][2])
    place_head(p, body(q), q.get("head", monk_head))
    arm_of(p, q["front"], MONK[0], 1, cuff=15)
    for x, y, a in q.get("talismans", []):
        gold_talisman(p, x, y, a)
    return p.finish()


TALISMANS = [(30, 40, -10), (134, 30, 10), (28, 92, 6), (136, 88, -8)]
MONK_BASE = dict(lp.MAGE_IDLE)
MONK_BASE.pop("tal")
MONK_IDLE = with_(MONK_BASE, back=((66, 58), (62, 76), (70, 84), False), beads=True,
                  front=((94, 58), (96, 74), (86, 62), True), talismans=TALISMANS)
MONK_ATTACK = with_(MONK_BASE, tilt=-4, back=((66, 58), (58, 72), (56, 84), False), beads=True,
                    front=((94, 58), (110, 58), (124, 54), True),
                    talismans=[(136, 36, -70), (146, 54, -90), (138, 72, -80), (150, 90, -100)])
MONK_SLAIN = with_(lp.MAGE_SLAIN, head=closed_eyes(monk_head),
                   ground=[(28, 148, 84), (124, 148, -80), (146, 146, 70)])
for k in ("staff", "glow", "paper_ground"):
    MONK_SLAIN.pop(k)
MONK_VICTORY = with_(MONK_BASE, tilt=2, back=((66, 58), (68, 76), (79, 66), True),
                     front=((94, 58), (92, 76), (81, 66), True), shield=(52, 40),
                     head=closed_eyes(monk_head, happy=True))


def monk_poses():
    idle = [monk_draw(with_(shift(MONK_IDLE, lp.UPPER, 0, d),
                            talismans=[(x, y + (b if i % 2 else -b), a) for i, (x, y, a) in enumerate(TALISMANS)]))
            for d, b in ((0, 0), (1, 2), (2, 3), (1, 2))]
    attack = [monk_draw(with_(lp.reach(MONK_ATTACK, "front", dx, -dx // 2),
                              talismans=[(x + dx * 2, y, a) for x, y, a in MONK_ATTACK["talismans"]]))
              for dx in (0, 2, 4, 2)]
    slain = [monk_draw(shift(MONK_SLAIN, ["shoulders", "neck", "back", "front"], 0, d)) for d in (0, 0, 1, 1)]
    victory = []
    for k, d in enumerate((0, 2, 3, 2)):
        a0 = k * math.pi / 8
        tal = [(80 + math.cos(a0 + i * math.pi / 2) * 64, 96 + math.sin(a0 + i * math.pi / 2) * 30, i * 20)
               for i in range(4)]
        victory.append(hop(monk_draw(with_(MONK_VICTORY, talismans=tal, shield=(52 + k % 2 * 2, 30 + k * 8))), -d))
    return idle, attack, slain, victory


# MARK: Jade-Disc Girl

JADE_GIRL = ("f28db3", "f6f1e6", "f6f1e6", JADE, "4b4f5c", "5c3b21")
DISCS = [(26, 60), (134, 50), (30, 104), (138, 96), (80, 4)]


def jade_draw(q):
    p = Pen()
    for x, y in q.get("ground", []):
        jade_disc(p, x, y, 6, 0.35)
    for x, y, r in q.get("dust", []):
        t = tones("c4a26a")
        p.ell((x - r, y - r, x + r, y + r), t["base"], t["line"])
    figure(p, body(q), *JADE_GIRL, skirt=True)
    arm_of(p, q["back"], JADE_GIRL[0], -1, cuff=14)
    place_head(p, body(q), q.get("head", jade_head))
    arm_of(p, q["front"], JADE_GIRL[0], 1, cuff=14)
    for x, y, tilt in q.get("discs", []):
        jade_disc(p, x, y, 6, tilt)
    for sx, sy in q.get("sparkles", []):
        sparkle(p, sx, sy, (210, 255, 220), 2)
    return p.finish()


JADE_BASE = dict(lp.MAGE_IDLE)
JADE_BASE.pop("tal")
JADE_IDLE = with_(JADE_BASE, back=((66, 58), (58, 72), (54, 84), True),
                  front=((94, 58), (102, 72), (108, 82), True), discs=[(x, y, 1.0) for x, y in DISCS])
JADE_ATTACK = with_(JADE_BASE, tilt=-4, back=((66, 58), (56, 70), (48, 80), True),
                    front=((94, 58), (110, 56), (124, 50), True),
                    discs=[(134, 40, 1.0), (146, 56, 0.5), (138, 74, 1.0)], dust=[(150, 140, 6), (138, 144, 4)])
JADE_SLAIN = with_(lp.MAGE_SLAIN, head=closed_eyes(jade_head), ground=[(28, 148), (122, 148), (146, 146)])
for k in ("staff", "glow", "paper_ground"):
    JADE_SLAIN.pop(k)
JADE_VICTORY = with_(JADE_BASE, tilt=4, back=((66, 58), (56, 42), (52, 28), True),
                     front=((94, 58), (104, 42), (108, 28), True), head=closed_eyes(jade_head, happy=True),
                     sparkles=[(30, 30), (134, 20)])


def jade_poses():
    idle = []
    for k, d in enumerate((0, 1, 2, 1)):
        discs = [(x, y + (d if i % 2 else -d), (1.0, 0.6, 0.3, 0.6)[(k + i) % 4]) for i, (x, y) in enumerate(DISCS)]
        idle.append(jade_draw(with_(shift(JADE_IDLE, lp.UPPER, 0, d), discs=discs)))
    attack = []
    for k, dx in enumerate((0, 2, 4, 2)):
        discs = [(x + dx * 2, y, (1.0, 0.5, 0.25, 0.5)[(k + i) % 4]) for i, (x, y, _) in enumerate(JADE_ATTACK["discs"])]
        attack.append(jade_draw(with_(lp.reach(JADE_ATTACK, "front", dx, -dx // 2), discs=discs)))
    slain = [jade_draw(shift(JADE_SLAIN, ["shoulders", "neck", "back", "front"], 0, d)) for d in (0, 0, 1, 1)]
    victory = []
    for k, d in enumerate((0, 2, 3, 2)):
        a0 = k * math.pi / 10
        discs = [(80 + math.cos(a0 + i * 1.26) * 58, 70 + math.sin(a0 + i * 1.26) * 20, 0.6) for i in range(5)]
        victory.append(hop(jade_draw(with_(JADE_VICTORY, discs=discs)), -d))
    return idle, attack, slain, victory


SUBJECTS = [
    ("skin_formation_array_master", "Array Master", 160, master_poses, -1),
    ("skin_formation_talisman_monk", "Talisman Monk", 160, monk_poses, -1),
    ("skin_formation_jade_disc_girl", "Jade-Disc Girl", 160, jade_poses, -1),
]


# MARK: Items (80 pixels to a cell, like lantern_art)

def pole(p, h=76):
    wood, gold = tones("9c6b3b"), tones("f7d14e")
    p.poly([(10, 6), (14, 6), (14, h), (10, h)], wood["base"], wood["line"])
    p.line([(11, 8), (11, h - 2)], wood["light"])
    p.poly([(12, 0), (16, 6), (12, 8), (8, 6)], gold["base"], gold["line"])


def square_flag(p, col, emblem, top=None, bottom=None):
    """lantern_art's Command Flag body: a rippling square cloth on a pole, with `emblem(p)` drawn on
    it and optional top and bottom bands."""
    cloth = tones(col)
    pole(p)
    p.poly([(14, 10), (40, 12), (70, 9), (72, 46), (56, 48), (40, 45), (24, 49), (14, 47)], cloth["base"],
           cloth["line"])
    p.poly([(56, 10), (70, 9), (72, 46), (56, 48), (58, 30)], cloth["shadow"])
    p.poly([(28, 12), (34, 12), (32, 46), (26, 48)], cloth["shadow"])
    if top:
        t = tones(top)
        p.poly([(14, 10), (40, 12), (70, 9), (70, 14), (40, 17), (14, 15)], t["base"], t["line"])
    if bottom:
        t = tones(bottom)
        p.poly([(14, 38), (24, 40), (40, 36), (56, 39), (72, 37), (72, 46), (56, 48), (40, 45), (24, 49), (14, 47)],
               t["base"], t["line"])
    emblem(p)


def swallowtail(p, col, emblem):
    """A long flag with a forked fly end, on a pole."""
    cloth = tones(col)
    pole(p)
    p.poly([(14, 10), (44, 14), (74, 10), (60, 30), (74, 50), (44, 46), (14, 50)], cloth["base"], cloth["line"])
    p.poly([(44, 14), (74, 10), (60, 30), (74, 50), (44, 46), (50, 30)], cloth["shadow"])
    p.line([(16, 12), (42, 16)], cloth["light"])
    emblem(p)


def vertical_banner(p, col, emblem, point=False):
    """A tall banner hanging from a crossbar on a pole, with a swallowtail or a point at the foot."""
    cloth, wood, gold = tones(col), tones("9c6b3b"), tones("f7d14e")
    pole(p)
    p.poly([(14, 8), (64, 8), (64, 12), (14, 12)], wood["base"], wood["line"])
    p.ell((62, 6, 68, 14), gold["base"], gold["line"])
    foot = [(64, 60), (40, 76), (18, 60)] if point else [(64, 72), (52, 62), (40, 72), (28, 62), (18, 72)]
    p.poly([(18, 12), (64, 12)] + foot, cloth["base"], cloth["line"])
    p.poly([(52, 12), (64, 12)] + foot[:2] + [(52, 60)], cloth["shadow"])
    p.line([(20, 14), (20, 58)], cloth["light"], 2)
    for y in (16, 54):
        p.line([(22, y), (60, y)], gold["base"], 2)
    emblem(p)


def war_banner():
    p = Pen(80)

    def emblem(p):
        gold = tones("f7d14e")
        p.poly([(34, 22), (46, 22), (48, 30), (46, 46), (34, 46), (32, 30)], gold["base"], gold["line"])
        p.line([(36, 26), (36, 42)], gold["light"])
    vertical_banner(p, "d9473d", emblem)
    return p.finish()


def tiger_banner():
    p = Pen(80)

    def emblem(p):
        face, dark = tones("f28c33"), OUTLINE
        p.ell((26, 20, 54, 46), face["base"], face["line"])
        for x0, s in ((26, 1), (54, -1)):
            p.poly([(x0, 24), (x0 + s * 2, 16), (x0 + s * 8, 20)], face["base"], face["line"])
        for x in (34, 46):
            p.line([(x - 2, 30), (x + 2, 31)], dark, 2)
        for x0, s in ((27, 1), (53, -1)):
            p.line([(x0, 34), (x0 + s * 6, 34)], dark, 2)
            p.line([(x0, 40), (x0 + s * 5, 38)], dark, 2)
        p.line([(36, 22), (40, 26), (44, 22)], dark, 2)
        p.poly([(38, 34), (42, 34), (40, 37)], dark)
        p.ell((36, 38, 44, 44), (250, 240, 220), face["line"])
    vertical_banner(p, "f2c94c", emblem, point=True)
    return p.finish()


def ward_flag():
    p = Pen(80)

    def emblem(p):
        t = tones("8a5a2b")
        p.poly([(32, 18), (52, 18), (52, 30), (42, 40), (32, 30)], t["base"], t["line"])
        p.poly([(42, 18), (52, 18), (52, 30), (42, 40)], t["shadow"])
        p.line([(34, 20), (34, 29)], t["light"], 2)
    square_flag(p, "f3e8cf", emblem, bottom="c4a26a")
    return p.finish()


def healing_flag():
    p = Pen(80)

    def emblem(p):
        red, leaf = tones("d9473d"), tones("4fae6a")
        p.poly([(38, 18), (46, 18), (46, 24), (52, 24), (52, 32), (46, 32), (46, 38), (38, 38), (38, 32), (32, 32),
                (32, 24), (38, 24)], red["base"], red["line"])
        p.poly([(48, 16), (56, 10), (58, 18)], leaf["base"], leaf["line"])
    square_flag(p, "f6f1e6", emblem, bottom="4fae6a")
    return p.finish()


def signal_fire_flag():
    p = Pen(80)

    def emblem(p):
        fire, core = tones("f7d14e"), tones("fff0b0")
        p.poly([(42, 14), (50, 26), (52, 36), (46, 42), (36, 42), (32, 34), (36, 26), (40, 30)], fire["base"],
               fire["line"])
        p.poly([(42, 28), (46, 34), (44, 40), (40, 40), (38, 34)], core["base"])
    square_flag(p, "f28c33", emblem, top="d9473d")
    return p.finish()


def wind_pennant():
    """A purple triangular pennant streaming in the wind, with wind lines."""
    p = Pen(80)
    cloth = tones("9c60d8")
    pole(p)
    p.poly([(14, 10), (44, 18), (76, 26), (44, 34), (14, 46)], cloth["base"], cloth["line"])
    p.poly([(44, 18), (76, 26), (44, 34), (50, 26)], cloth["shadow"])
    p.line([(16, 12), (42, 20)], cloth["light"])
    for y, x0 in ((54, 30), (62, 22)):
        p.line([(x0, y), (x0 + 30, y - 2)], (220, 210, 240), 2)
    return p.finish()


def thunder_flag():
    p = Pen(80)

    def emblem(p):
        pts = [(46, 14), (34, 30), (44, 32), (32, 48)]
        p.line(pts, OUTLINE, 6)
        p.line(pts, (255, 235, 120), 3)
    swallowtail(p, "9c60d8", emblem)
    sparkle(p, 66, 66, (255, 240, 150), 3)
    return p.finish()


def bronze_disc(p, c, r, col="c4932c"):
    t = tones(col)
    cx, cy = c
    pts = [(cx + math.cos(math.radians(22.5 + a)) * r, cy + math.sin(math.radians(22.5 + a)) * r)
           for a in range(0, 360, 45)]
    p.poly(pts, t["base"], t["line"])
    p.d.arc((cx - r + 4, cy - r + 4, cx + r - 4, cy + r - 4), 200, 290, fill=t["light"] + (255,), width=2)
    p.ell((cx - r * 0.7, cy - r * 0.7, cx + r * 0.7, cy + r * 0.7), t["shadow"], t["line"])
    return t


def array_core():
    """An eight-sided bronze disc with trigram marks round the rim and a glowing gold core."""
    p = Pen(80)
    t = bronze_disc(p, (40, 40), 32)
    for a in range(0, 360, 45):
        r = math.radians(a)
        cx, cy = 40 + math.cos(r) * 26, 40 + math.sin(r) * 26
        for k in (-2, 2):
            p.line([(cx - math.sin(r) * 3 + math.cos(r) * k, cy + math.cos(r) * 3 + math.sin(r) * k),
                    (cx + math.sin(r) * 3 + math.cos(r) * k, cy - math.cos(r) * 3 + math.sin(r) * k)], t["line"])
    p.d.ellipse((26, 26, 54, 54), fill=(255, 230, 140, 90))
    gold = tones("f7d14e")
    p.ell((32, 32, 48, 48), gold["base"], gold["line"])
    p.px(36, 36, GLINT)
    return p.finish()


def five_element_array():
    """A bronze disc with the five elements as gems round a jade core: fire, wood, earth, metal and
    water."""
    p = Pen(80)
    bronze_disc(p, (40, 40), 32)
    for k, col in enumerate(("d9473d", "4fae6a", "c4a26a", "e6e9ef", "3f8fd0")):
        a = math.radians(-90 + k * 72)
        x, y = 40 + math.cos(a) * 22, 40 + math.sin(a) * 22
        t = tones(col)
        p.ell((x - 6, y - 6, x + 6, y + 6), t["base"], t["line"])
        p.px(x - 2, y - 2, GLINT)
    p.d.line([(40 + math.cos(math.radians(-90 + k * 144)) * 22, 40 + math.sin(math.radians(-90 + k * 144)) * 22)
              for k in range(6)], fill=(255, 230, 150, 160), width=1)
    jade = tones(JADE)
    p.ell((34, 34, 46, 46), jade["base"], jade["line"])
    return p.finish()


def mudslide_talisman():
    """A tan paper talisman with a brown spiral seal, mud dripping from its foot."""
    p = Pen(80)
    paper, mud = tones("e6d3a8"), tones("8a5a2b")
    p.poly([(16, 4), (64, 4), (64, 62), (16, 62)], paper["base"], paper["line"])
    p.poly([(54, 4), (64, 4), (64, 62), (54, 62)], paper["shadow"])
    p.line([(18, 6), (18, 60)], paper["light"], 2)
    pts = [(40 + math.cos(a / 3) * a / 2.4, 34 + math.sin(a / 3) * a / 2.4) for a in range(0, 46, 2)]
    p.line(pts, mud["base"], 4)
    p.line([(40, 8), (40, 14)], RED, 3)
    p.poly([(16, 56), (64, 56), (64, 68), (56, 76), (50, 66), (40, 78), (30, 66), (22, 74), (16, 66)], mud["base"],
           mud["line"])
    p.line([(20, 58), (58, 58)], mud["light"])
    return p.finish()


def gong_frame(p, w, h, gong_c, gong_r, col="d9a63a"):
    wood, rope = tones("8a5a2b"), tones("d9473d")
    for x in (8, w - 14):
        p.poly([(x, 10), (x + 6, 10), (x + 6, h - 4), (x, h - 4)], wood["base"], wood["line"])
        p.line([(x + 1, 12), (x + 1, h - 6)], wood["light"])
    p.poly([(2, 6), (w - 2, 6), (w - 2, 14), (2, 14)], wood["base"], wood["line"])
    p.line([(3, 7), (w - 3, 7)], wood["light"])
    cx, cy = gong_c
    p.line([(cx - 8, 14), (cx - 4, cy - gong_r)], rope["base"], 2)
    p.line([(cx + 8, 14), (cx + 4, cy - gong_r)], rope["base"], 2)
    g = tones(col)
    p.ell((cx - gong_r, cy - gong_r, cx + gong_r, cy + gong_r), g["base"], g["line"])
    p.d.chord((cx - gong_r, cy - gong_r, cx + gong_r, cy + gong_r), -40, 120, fill=g["shadow"] + (255,))
    p.ell((cx - gong_r * 0.45, cy - gong_r * 0.45, cx + gong_r * 0.45, cy + gong_r * 0.45), g["light"], g["line"])
    p.d.arc((cx - gong_r + 3, cy - gong_r + 3, cx + gong_r - 3, cy + gong_r - 3), 190, 250, fill=GLINT + (255,),
            width=2)


def bronze_gong():
    """The 1x2 Charm: a round brass gong hanging in a tall wooden frame, with a red-tipped mallet."""
    p = Pen(80, 160)
    gong_frame(p, 80, 156, (40, 66), 24)
    wood, red = tones("9c6b3b"), tones("d9473d")
    p.line([(20, 138), (54, 102)], wood["line"], 5)
    p.line([(20, 138), (54, 102)], wood["base"], 3)
    p.ell((50, 96, 62, 108), red["base"], red["line"])
    for x in (2, 60):
        p.poly([(x, 148), (x + 18, 148), (x + 18, 156), (x, 156)], wood["shadow"], wood["line"])
    return p.finish()


def earthshaker_gong():
    """A heavy bronze gong in a squat stone-footed frame, with cracks shaking out across the ground."""
    p = Pen(80)
    gong_frame(p, 80, 70, (40, 38), 20, "a0703e")
    stone = tones("8e95a3")
    p.poly([(0, 66), (80, 66), (80, 76), (0, 76)], stone["base"], stone["line"])
    for pts in ([(20, 68), (16, 72), (20, 76)], [(58, 68), (64, 72), (60, 76)], [(40, 66), (42, 70), (38, 76)]):
        p.line(pts, OUTLINE, 2)
    for x0, s in ((4, -1), (76, 1)):
        p.line([(x0, 34), (x0 + s * 2, 40), (x0, 46)], (230, 210, 170), 2)
    return p.finish()


def guardian_lion():
    """The 1x2 Beast: a gold stone guardian lion sitting tall on a grey plinth, with a curly mane,
    a toothy grin and one paw on a ball."""
    p = Pen(80, 160)
    gold, mane, stone = tones("e0b04a"), tones("b07a2c"), tones("a7adb8")
    p.poly([(10, 132), (70, 132), (74, 156), (6, 156)], stone["base"], stone["line"])
    p.poly([(6, 126), (74, 126), (74, 134), (6, 134)], stone["light"], stone["line"])
    p.poly([(52, 132), (70, 132), (74, 156), (54, 156)], stone["shadow"])
    p.poly([(22, 70), (58, 70), (62, 126), (18, 126)], gold["base"], gold["line"])
    p.poly([(46, 70), (58, 70), (62, 126), (48, 126)], gold["shadow"])
    for x in (24, 40):
        p.poly([(x, 100), (x + 12, 100), (x + 12, 126), (x, 126)], gold["base"], gold["line"])
    p.ell((48, 104, 66, 122), tones("d9473d")["base"], tones("d9473d")["line"])
    p.ell((50, 96, 62, 108), gold["light"], gold["line"])
    p.ell((8, 10, 72, 74), mane["base"], mane["line"])
    for a in range(0, 360, 30):
        r = math.radians(a)
        x, y = 40 + math.cos(r) * 28, 42 + math.sin(r) * 28
        p.ell((x - 6, y - 6, x + 6, y + 6), mane["base"], mane["line"])
        p.px(x - 2, y - 2, mane["light"])
    p.ell((18, 20, 62, 64), gold["base"], gold["line"])
    for x in (31, 49):
        p.ell((x - 5, 30, x + 5, 40), (250, 245, 230), OUTLINE)
        p.ell((x - 2, 33, x + 2, 37), OUTLINE)
    p.ell((34, 40, 46, 48), mane["shadow"], mane["line"])
    p.poly([(26, 50), (54, 50), (50, 58), (30, 58)], (250, 245, 230), OUTLINE)
    for x in (32, 38, 44):
        p.line([(x, 50), (x, 57)], OUTLINE)
    return p.finish()


ITEMS = {
    "war_banner": war_banner, "ward_flag": ward_flag, "wind_pennant": wind_pennant, "array_core": array_core,
    "bronze_gong": bronze_gong, "healing_flag": healing_flag, "thunder_flag": thunder_flag,
    "signal_fire_flag": signal_fire_flag, "tiger_banner": tiger_banner, "guardian_lion": guardian_lion,
    "five_element_array": five_element_array, "mudslide_talisman": mudslide_talisman,
    "earthshaker_gong": earthshaker_gong,
}


def item_art(item_id):
    """A Formation Item at 64 pixels to a cell (see lantern_poses.item_art)."""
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
        lp.subject_sheet(name, size, fr).save(out / f"formation-poses-{sid}.png")
    lp.key_sheet(all_frames).save(out / "formation-poses-key.png")
    lp.animation(all_frames, out / "formation-poses.gif")
    ls.items_sheet(current, list(ITEMS), item_art, "Formation Items").save(out / "formation-items.png")
    print("wrote the Formation batch contact sheets to", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/m38")
