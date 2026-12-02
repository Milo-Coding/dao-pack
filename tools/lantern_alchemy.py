"""Lantern pixel Alchemy Sect batch for M38c (GDD 14y, "M37 sign-off"): the three bought Alchemy
Cultivators with every Pose, and the Alchemy Sect's 13 other Items (the Fire Pill came in M38a).

Each subject keeps the design it has in the game today with the Lantern treatment
(tools/lantern_poses.py, tools/lantern_sword.py):

- Old Pill-Refiner: a white topknot on a bald crown, long drooping brows, eyes always closed, a long
  white beard, a gold robe to the floor, and a small green tripod cauldron that steams.
- Herb-Gatherer: long brown hair with a pink flower, a green robe with a basket strap, a woven herb
  basket on her back and a sickle. Her Innate poisons with Wood, so her slash scatters leaves.
- Furnace Apprentice: spiky hair under a white headband, soot on the cheeks and no eyebrows (he
  burned them off), a maroon robe with a leather apron, a big palm fan and fire wisps. His Innate
  starts battles with burn, so his fan blows fire.

Items are drawn on 80 pixels to a cell and redrawn at 64 for the game.

Contact sheet:  python3 tools/lantern_alchemy.py docs/concept-art/m38
"""
import math
import sys
from pathlib import Path

from PIL import Image

import lantern_enemies as le
import lantern_poses as lp
import lantern_sword as ls
from lantern_art import sparkle
from lantern_cultivators import OUTLINE, SKIN, Pen, blush, hexrgb, mix, sheen, small_eye, tones
from lantern_cultivators import MOUTH as LIP
from lantern_poses import RED, XPen, arm_of, body, closed_eyes, figure, hop, place_head, shift, with_, xf

GLINT = (255, 252, 236)
LEAF = (111, 190, 90)


def flame(p, x, y, h):
    """A small fire wisp rising from (x, y), h pixels tall."""
    le.wisp(p, x, y, h, (242, 140, 51))
    p.poly([(x - h * 0.08, y), (x, y - h * 0.4), (x + h * 0.1, y)], (255, 230, 150))


def puff(p, x, y, r, col=(200, 196, 210)):
    t = tones(col)
    p.ell((x - r, y - r, x + r, y + r), t["base"], t["line"])
    p.ell((x - r * 0.6, y - r * 0.7, x, y - r * 0.1), t["light"])


# MARK: Heads (face centered on 80, 30; neck at 80, 46)

def refiner_head(p):
    """A bald crown with a white topknot, white fringe at the sides, long drooping brows, eyes
    closed in a content squint, a mustache and a long white beard."""
    k, h = tones(SKIN), tones("ece8de")
    p.ell((72, -2, 88, 12), h["base"], h["line"])
    p.line([(72, 10), (88, 10)], tones("d9a63a")["base"], 2)
    p.ell((66, 12, 94, 46), k["base"], k["line"])
    p.d.arc((69, 14, 91, 34), 200, 300, fill=k["light"] + (255,), width=2)
    p.poly([(91, 34), (93, 37), (91, 42), (87, 44)], k["shadow"])
    for x0, s in ((64, 1), (96, -1)):
        p.poly([(x0, 22), (x0 + s * 5, 20), (x0 + s * 4, 38), (x0, 36)], h["base"], h["line"])
    for x in (74, 86):
        p.line([(x - 3, 32), (x, 34), (x + 3, 32)], OUTLINE)
    p.poly([(68, 27), (76, 26), (78, 28), (70, 31), (64, 34)], h["light"], h["line"])
    p.poly([(92, 27), (84, 26), (82, 28), (90, 31), (96, 34)], h["light"], h["line"])
    p.poly([(67, 38), (74, 44), (80, 46), (86, 44), (93, 38), (95, 52), (91, 68), (85, 82), (80, 90), (75, 82),
            (69, 68), (65, 52)], h["base"], h["line"])
    p.poly([(86, 44), (93, 38), (95, 52), (91, 68), (85, 82), (83, 66), (87, 52)], h["shadow"])
    for x0, x1 in ((74, 76), (80, 80), (86, 84)):
        p.line([(x0, 50), (x1, 78)], h["line"])
    p.poly([(71, 39), (80, 37), (89, 39), (85, 43), (80, 41), (75, 43)], h["light"], h["line"])
    blush(p, 36)


def gatherer_head(p):
    """Long brown hair to the shoulders, a side part, a pink flower tucked behind one ear, small warm
    eyes and a gentle smile."""
    k, h, pink = tones(SKIN), tones("7a4a28"), tones("f28db3")
    p.poly([(63, 22), (97, 22), (100, 44), (98, 64), (92, 66), (90, 44), (70, 44), (68, 66), (60, 64), (60, 44)],
           h["shadow"], h["line"])
    p.line([(64, 46), (64, 62)], h["line"])
    p.line([(96, 46), (96, 62)], h["line"])
    p.ell((66, 14, 94, 46), k["base"], k["line"])
    p.poly([(91, 34), (93, 37), (91, 42), (87, 44)], k["shadow"])
    p.poly([(64, 34), (64, 20), (74, 12), (88, 13), (96, 20), (96, 30), (88, 22), (80, 18), (70, 24), (66, 34)],
           h["base"], h["line"])
    sheen(p, h, (66, 12, 94, 30))
    for dx, dy in ((0, -4), (4, 0), (0, 4), (-4, 0)):
        p.ell((62 + dx - 3, 24 + dy - 3, 62 + dx + 3, 24 + dy + 3), pink["base"], pink["line"])
    p.ell((60, 22, 64, 26), (247, 209, 78))
    small_eye(p, 74, 33, (120, 80, 40))
    small_eye(p, 86, 33, (120, 80, 40))
    p.line([(78, 40), (80, 41), (82, 40)], LIP)
    blush(p)


def apprentice_head(p):
    """Spiky brown hair under a white headband with tails, no eyebrows, soot on the cheeks, small
    eyes and a set mouth."""
    k, h, band = tones(SKIN), tones("6b4226"), tones("f3efe6")
    p.poly([(62, 22), (58, 10), (66, 14), (66, 2), (74, 10), (78, -2), (84, 8), (92, 0), (94, 10), (102, 6),
            (98, 20), (98, 36), (62, 36)], h["base"], h["line"])
    p.poly([(84, 8), (92, 0), (94, 10), (102, 6), (98, 20), (98, 36), (88, 36)], h["shadow"])
    p.ell((66, 14, 94, 46), k["base"], k["line"])
    p.poly([(91, 34), (93, 37), (91, 42), (87, 44)], k["shadow"])
    p.poly([(64, 26), (66, 16), (72, 20), (76, 14), (82, 20), (88, 14), (94, 20), (96, 26), (92, 24), (86, 26),
            (80, 22), (74, 26), (68, 24)], h["base"], h["line"])
    p.poly([(63, 18), (97, 16), (98, 22), (63, 24)], band["base"], band["line"])
    p.line([(64, 19), (96, 17)], band["light"])
    p.poly([(63, 20), (48, 14), (42, 20), (52, 22), (46, 28), (63, 24)], band["base"], band["line"])
    small_eye(p, 74, 33, (90, 60, 40))
    small_eye(p, 86, 33, (90, 60, 40))
    p.line([(78, 40), (82, 40)], LIP)
    soot = (110, 100, 108)
    for x, y in ((69, 37), (71, 38), (90, 36), (88, 38), (91, 39)):
        p.px(x, y, soot)


# MARK: Props

def cauldron(p, at, angle=0, steam=0, spill=False):
    """The Refiner's small green tripod cauldron, its bowl centered on `at`, turned by `angle`;
    `steam` (0..3) picks a set of puffs."""
    br, gold = tones("4f9a6a"), tones("c4932c")
    x = XPen(p, xf((0, 0), angle, at))
    for lx in (-8, 0, 8):
        x.poly([(lx - 2, 6), (lx + 2, 6), (lx + 1, 14), (lx - 1, 14)], br["shadow"], br["line"])
    x.poly([(-14, -6), (14, -6), (12, 4), (6, 9), (-6, 9), (-12, 4)], br["base"], br["line"])
    x.poly([(4, -6), (14, -6), (12, 4), (6, 9), (2, 9)], br["shadow"])
    x.poly([(-16, -9), (16, -9), (16, -5), (-16, -5)], gold["base"], gold["line"])
    for hx in (-18, 18):
        x.ell((hx - 3, -10, hx + 3, -4), gold["shadow"], gold["line"])
    x.line([(-10, 0), (6, 0)], br["light"])
    if spill:
        x.poly([(16, -8), (30, -6), (36, 0), (22, 2)], (120, 200, 140), (60, 120, 80))
    if steam:
        cx, cy = x.f(0, -12)
        for k, (dx, dy, r) in enumerate(((0, -6, 4), (-4, -14, 3), (3, -20, 3))[:steam]):
            puff(p, cx + dx, cy + dy, r, (226, 230, 236))


def pellet(p, x, y, col="d9473d", r=4):
    t = tones(col)
    p.ell((x - r, y - r, x + r, y + r), t["base"], t["line"])
    p.px(x - r // 2, y - r // 2, t["light"])


def basket(p, at, angle=0, spilled=False):
    """The woven herb basket, its top-left corner at `at`, turned by `angle`, with herbs and pink
    flowers sticking out of the top."""
    wv, leaf, pink = tones("c4a26a"), tones("4fae6a"), tones("f28db3")
    x = XPen(p, xf((0, 0), angle, at))
    if not spilled:
        for sx, top in ((4, -18), (10, -24), (16, -16), (20, -22)):
            x.line([(sx, 2), (sx + 1, top)], leaf["line"], 3)
            x.line([(sx, 2), (sx + 1, top)], leaf["base"], 1)
        for fx, fy in ((10, -24), (20, -22)):
            x.ell((fx - 3, fy - 3, fx + 3, fy + 3), pink["base"], pink["line"])
        x.poly([(14, -14), (20, -18), (22, -12)], leaf["base"], leaf["line"])
    x.poly([(0, 0), (26, 0), (24, 40), (2, 40)], wv["base"], wv["line"])
    x.poly([(18, 0), (26, 0), (24, 40), (17, 40)], wv["shadow"])
    for yy in range(6, 40, 6):
        x.line([(1, yy), (25, yy)], wv["line"])
    for xx in (7, 13, 19):
        x.line([(xx, 1), (xx, 39)], wv["light"])
    x.poly([(-2, -3), (28, -3), (28, 2), (-2, 2)], wv["shadow"], wv["line"])


def sickle(p, grip, angle):
    """A sickle held at `grip`: a short wooden handle and a curved steel blade that hooks forward."""
    wood, steel = tones("8a5a2b"), tones("cfd5e0")
    x = XPen(p, xf((0, 0), angle, grip))
    pts = ls.curve((0, -8), (2, -28), (18, -26), 14)
    for a, b in zip(pts, pts[1:]):
        x.line([a, b], steel["line"], 6)
    for a, b in zip(pts, pts[1:]):
        x.line([a, b], steel["base"], 3)
    x.line(pts[3:-2], steel["light"])
    x.line([(0, 8), (0, -9)], wood["line"], 6)
    x.line([(0, 8), (0, -9)], wood["base"], 4)


def fan(p, grip, angle):
    """A big round palm-leaf fan on a short handle, held at `grip`, turned by `angle`."""
    leaf, wood = tones("f2c94c"), tones("8a5a2b")
    x = XPen(p, xf((0, 0), angle, grip))
    x.line([(0, 4), (0, -12)], wood["line"], 5)
    x.line([(0, 4), (0, -12)], wood["base"], 3)
    pts = [(math.sin(a) * 18, -28 - math.cos(a) * 18) for a in (i * math.pi / 8 for i in range(-8, 9))]
    x.poly(pts, leaf["base"], leaf["line"])
    x.poly([(0, -28)] + pts[9:], leaf["shadow"])
    for a in range(-6, 7, 2):
        r = math.radians(a * 22)
        x.line([(0, -12), (math.sin(r) * 16, -28 - math.cos(r) * 16)], leaf["line"])
    x.ell((-3, -15, 3, -9), wood["base"], wood["line"])


# MARK: Old Pill-Refiner

REFINER = ("d9a63a", "8a5a2b", "f6f1e6", "6b4a2e", "4b4f5c", "4b4f5c")


def refiner_draw(q):
    p = Pen()
    if "ground" in q:
        cauldron(p, q["ground"], -100, steam=1, spill=True)
    figure(p, body(q), *REFINER, skirt=True)
    arm_of(p, q["back"], REFINER[0], -1, cuff=15)
    place_head(p, body(q), refiner_head)
    if "pot" in q:
        at, a, st = q["pot"]
        cauldron(p, at, a, st)
    arm_of(p, q["front"], REFINER[0], 1, cuff=15)
    for x, y, c in q.get("pellets", []):
        pellet(p, x, y, c)
    for sx, sy in q.get("sparkles", []):
        sparkle(p, sx, sy, (255, 230, 150), 2)
    return p.finish()


REFINER_BASE = dict(lp.MAGE_IDLE, tilt=2)
REFINER_IDLE = with_(REFINER_BASE, back=((66, 58), (72, 76), (82, 72), False),
                     front=((94, 58), (106, 74), (108, 84), False), pot=((122, 84), 0, 2))
REFINER_ATTACK = with_(REFINER_BASE, tilt=-6, back=((66, 58), (56, 72), (50, 82), True),
                       front=((94, 58), (110, 62), (120, 60), False), pot=((132, 60), -40, 1),
                       pellets=[(148, 44, "d9473d"), (154, 56, "f7d14e")], sparkles=[(144, 34)])
REFINER_SLAIN = with_(lp.MAGE_SLAIN, back=((70, 98), (64, 114), (66, 128), False),
                      front=((94, 100), (102, 116), (100, 128), False), ground=(134, 138), staff=None)
REFINER_VICTORY = with_(REFINER_BASE, tilt=4, back=((66, 58), (60, 74), (72, 82), False),
                        front=((94, 58), (110, 48), (118, 38), False), pot=((126, 30), 0, 0),
                        sparkles=[(144, 22), (104, 14), (148, 44), (100, 30)],
                        pellets=[(116, 18, "d9473d"), (134, 14, "8fd8f0"), (126, 10, "f7d14e")])


def refiner_poses():
    idle = [refiner_draw(with_(shift(REFINER_IDLE, lp.UPPER, 0, d), pot=((122, 84 + d), 0, s)))
            for d, s in ((0, 1), (1, 2), (1, 3), (0, 2))]
    attack = [refiner_draw(with_(lp.reach(REFINER_ATTACK, "front", dx, -dx // 2),
                                 pot=((132 + dx, 60 - dx // 2), -40 - dx * 2, 1),
                                 pellets=[(148 + dx * 2, 44 - dx, "d9473d"), (154 + dx, 56, "f7d14e")]))
              for dx in (0, 2, 4, 2)]
    slain = [refiner_draw(shift(REFINER_SLAIN, ["shoulders", "neck", "back", "front"], 0, d)) for d in (0, 0, 1, 1)]
    victory = []
    for k, d in enumerate((0, 1, 2, 1)):
        q = with_(REFINER_VICTORY, pellets=[(x, y - 2 * k, c) for x, y, c in REFINER_VICTORY["pellets"]],
                  sparkles=REFINER_VICTORY["sparkles"][k % 2::2])
        victory.append(hop(refiner_draw(q), -d))
    return idle, attack, slain, victory


# MARK: Herb-Gatherer

GATHERER = ("4fae6a", "e6d3a8", "e6d3a8", "c4a26a", "e6d3a8", "5c3b21")


def leaves(p, pts):
    t = tones("6fae48")
    for x, y in pts:
        p.poly([(x, y), (x + 4, y - 3), (x + 7, y), (x + 3, y + 3)], t["base"], t["line"])


def gatherer_draw(q):
    p = Pen()
    s0 = q["shoulders"][0]
    if "basket_ground" in q:
        basket(p, *q["basket_ground"], spilled=True)
        leaves(p, [(10, 146), (20, 150), (30, 145)])
    else:
        basket(p, (s0[0] - 20, s0[1] - 2), q.get("basket_tilt", 8))
    if q.get("arc"):
        ls.slash_arc(p, *q["arc"])
    figure(p, body(q), *GATHERER)
    w1 = q["waist"][1]
    p.line([(s0[0] + 2, s0[1] - 1), (w1[0], w1[1] - 6)], tones("8a5a2b")["base"], 3)
    arm_of(p, q["back"], GATHERER[0], -1)
    place_head(p, body(q), q.get("head", gatherer_head))
    if "sickle" in q:
        sickle(p, q["front"][2], q["sickle"])
    if "sickle_ground" in q:
        sickle(p, *q["sickle_ground"])
    arm_of(p, q["front"], GATHERER[0], 1)
    if q.get("bouquet"):
        hx, hy = q["front"][2]
        pink, leaf = tones("f28db3"), tones("4fae6a")
        for dx, top in ((-4, -20), (0, -26), (4, -18)):
            p.line([(hx, hy), (hx + dx, hy + top)], leaf["base"], 2)
        for dx, dy in ((-4, -20), (0, -26), (4, -18)):
            p.ell((hx + dx - 4, hy + dy - 4, hx + dx + 4, hy + dy + 4), pink["base"], pink["line"])
            p.px(hx + dx, hy + dy, (247, 209, 78))
    leaves(p, q.get("leaves", []))
    for sx, sy in q.get("sparkles", []):
        sparkle(p, sx, sy, (255, 230, 240), 2)
    return p.finish()


GATHERER_IDLE = dict(lp.SWORD_IDLE, back=((70, 60), (70, 74), (80, 66), False),
                     front=((92, 60), (102, 76), (108, 88), False), sickle=0)
GATHERER_ATTACK = dict(lp.ALCHEMY_ATTACK, back=((72, 60), (60, 68), (50, 64), True),
                       front=((96, 60), (110, 60), (120, 56), False), sickle=-70, basket_tilt=-4,
                       arc=((92, 14, 156, 96), 290, 400, LEAF, 4), leaves=[(140, 40), (148, 66), (130, 80)])
for k in ("throw", "gourd_back"):
    GATHERER_ATTACK.pop(k)
GATHERER_SLAIN = dict(lp.ALCHEMY_SLAIN, head=closed_eyes(gatherer_head), basket_ground=((16, 126), 70),
                      sickle_ground=((128, 146), -90))
GATHERER_SLAIN.pop("ground")
GATHERER_VICTORY = dict(lp.ALCHEMY_VICTORY, back=((66, 58), (56, 44), (58, 30), False),
                        front=((94, 58), (106, 46), (106, 36), False), bouquet=True,
                        head=closed_eyes(gatherer_head, happy=True), sparkles=[(124, 8), (88, 4)])
GATHERER_VICTORY.pop("gourd")


def gatherer_poses():
    idle = [gatherer_draw(shift(GATHERER_IDLE, lp.UPPER, 0, d)) for d in (0, 1, 2, 1)]
    attack = [gatherer_draw(with_(lp.reach(GATHERER_ATTACK, "front", dx, -dx // 2), sickle=-70 - dx * 4,
                                  leaves=[(x + dx * 2, y + k) for x, y in GATHERER_ATTACK["leaves"]]))
              for k, dx in enumerate((0, 2, 4, 2))]
    slain = [gatherer_draw(shift(GATHERER_SLAIN, ["shoulders", "neck"], 0, d)) for d in (0, 0, 1, 1)]
    victory = [hop(gatherer_draw(GATHERER_VICTORY), -d) for d in (0, 3, 5, 3)]
    return idle, attack, slain, victory


# MARK: Furnace Apprentice

APPRENTICE = ("9c2b3b", "5c3b21", "f6f1e6", "5c3b21", "4b4f5c", "3a2a20")


def apprentice_draw(q):
    p = Pen()
    figure(p, body(q), *APPRENTICE)
    (wlx, wly), (wrx, wry) = q["waist"]
    apron = tones("8a5a2b")
    if not q.get("no_apron"):
        p.poly([(wlx + 2, wly - 4), (wrx - 1, wry - 4), (wrx + 3, wry + 22), (wlx - 1, wly + 24)], apron["base"],
               apron["line"])
        p.poly([(wrx - 6, wry - 4), (wrx - 1, wry - 4), (wrx + 3, wry + 22), (wrx - 4, wry + 23)], apron["shadow"])
    arm_of(p, q["back"], APPRENTICE[0], -1)
    place_head(p, body(q), q.get("head", apprentice_head))
    if "fan_ground" in q:
        fan(p, *q["fan_ground"])
    if "fan" in q:
        fan(p, q["front"][2], q["fan"])
    arm_of(p, q["front"], APPRENTICE[0], 1)
    for x, y, h in q.get("flames", []):
        flame(p, x, y, h)
    for x, y, r in q.get("smoke", []):
        puff(p, x, y, r, (120, 114, 126))
    for pts in q.get("gust", []):
        p.line(pts, (255, 220, 160))
    return p.finish()


FLAMES = [[(30, 60, 12), (138, 40, 10), (40, 110, 9)], [(30, 58, 14), (138, 38, 12), (40, 108, 8)],
          [(30, 56, 12), (138, 42, 14), (40, 106, 10)], [(30, 58, 10), (138, 40, 12), (40, 108, 12)]]
APPRENTICE_IDLE = dict(lp.SWORD_IDLE, back=((70, 60), (60, 74), (68, 88), False),
                       front=((92, 60), (104, 72), (112, 62), False), fan=-10, flames=FLAMES[0])
APPRENTICE_ATTACK = dict(lp.ALCHEMY_ATTACK, back=((72, 60), (60, 68), (50, 64), True),
                         front=((96, 60), (106, 62), (112, 58), False), fan=-50,
                         flames=[(140, 64, 14), (152, 50, 12), (146, 82, 10)],
                         gust=[[(128, 40), (156, 36)], [(128, 90), (156, 94)]])
for k in ("throw", "gourd_back"):
    APPRENTICE_ATTACK.pop(k)
APPRENTICE_SLAIN = dict(lp.ALCHEMY_SLAIN, head=closed_eyes(apprentice_head), fan_ground=((114, 146), -80),
                        smoke=[(118, 50, 7), (128, 40, 5), (112, 36, 4)], no_apron=True)
APPRENTICE_SLAIN.pop("ground")
APPRENTICE_VICTORY = dict(lp.ALCHEMY_VICTORY, back=((66, 58), (56, 44), (58, 30), False),
                          front=((94, 58), (108, 50), (114, 44), False), fan=-55,
                          head=closed_eyes(apprentice_head, happy=True),
                          flames=[(40, 50, 14), (136, 30, 12), (30, 100, 12), (140, 80, 10)])
APPRENTICE_VICTORY.pop("gourd")


def apprentice_poses():
    idle = [apprentice_draw(with_(shift(APPRENTICE_IDLE, lp.UPPER, 0, d), fan=f, flames=FLAMES[k]))
            for k, (d, f) in enumerate(((0, -10), (1, 6), (2, 16), (1, 6)))]
    attack = [apprentice_draw(with_(lp.reach(APPRENTICE_ATTACK, "front", dx, -dx // 2),
                                    flames=[(x + dx * 2, y, h) for x, y, h in APPRENTICE_ATTACK["flames"]]))
              for dx in (0, 2, 4, 2)]
    slain = [apprentice_draw(with_(shift(APPRENTICE_SLAIN, ["shoulders", "neck"], 0, d),
                                   smoke=[(x, y - k, r) for x, y, r in APPRENTICE_SLAIN["smoke"]]))
             for k, d in enumerate((0, 0, 1, 1))]
    victory = [hop(apprentice_draw(with_(APPRENTICE_VICTORY, flames=[(x, y - k % 2 * 2, h + k % 3)
                                                                     for x, y, h in APPRENTICE_VICTORY["flames"]])), -d)
               for k, d in enumerate((0, 3, 5, 3))]
    return idle, attack, slain, victory


SUBJECTS = [
    ("skin_alchemy_refiner", "Old Pill-Refiner", 160, refiner_poses, -1),
    ("skin_alchemy_herb_gatherer", "Herb-Gatherer", 160, gatherer_poses, -1),
    ("skin_alchemy_furnace_apprentice", "Furnace Apprentice", 160, apprentice_poses, -1),
]


# MARK: Items (80 pixels to a cell, like lantern_art)

def glossy(p, col, r=24, c=(40, 40), glow=None):
    """lantern_art's Fire Pill body: a glossy ball with a shadow crescent and a highlight."""
    t = tones(col)
    cx, cy = c
    if glow:
        for rr, a in ((r + 8, 40), (r + 6, 60)):
            p.d.ellipse((cx - rr, cy - rr, cx + rr, cy + rr), fill=glow + (a,))
    p.ell((cx - r, cy - r, cx + r, cy + r), t["base"], t["line"])
    p.d.chord((cx - r, cy - r, cx + r, cy + r), -30, 150, fill=t["shadow"] + (255,))
    p.ell((cx - r + 4, cy - r + 2, cx + r - 4, cy + r - 6), t["base"])
    p.d.arc((cx - r + 5, cy - r + 4, cx + r - 11, cy + r - 12), 190, 260, fill=t["light"] + (255,), width=3)
    p.ell((cx - r + 8, cy - r + 8, cx - r + 14, cy - r + 14), GLINT)
    return t


def qi_condensing_pill():
    p = Pen(80)
    glossy(p, "8fd8f0", glow=(170, 235, 255))
    for k in range(3):
        a = k * 2.1
        pts = [(40 + math.cos(a + s / 6) * (6 + s), 40 + math.sin(a + s / 6) * (6 + s)) for s in range(0, 14, 2)]
        p.line(pts, (240, 255, 255), 2)
    sparkle(p, 64, 14)
    return p.finish()


def thunder_pellet():
    p = Pen(80)
    glossy(p, "9c60d8", r=22)
    p.line([(44, 22), (34, 38), (44, 40), (34, 58)], (255, 235, 120), 3)
    for pts in ([(64, 22), (70, 18), (68, 26), (74, 24)], [(12, 52), (8, 58), (14, 58)]):
        p.line(pts, (255, 240, 150), 2)
    return p.finish()


def iron_bone_pill():
    """A grey capsule shaped like a small bone, with a dark band."""
    p = Pen(80)
    t, band = tones("aeb4c0"), tones("5d6274")
    f = xf((40, 40), 40)
    x = XPen(p, f)
    for ex in (16, 64):
        for ey in (32, 48):
            x.ell((ex - 8, ey - 8, ex + 8, ey + 8), t["base"], t["line"])
    x.poly([(16, 32), (64, 32), (64, 48), (16, 48)], t["base"])
    x.poly([(18, 34), (62, 34), (62, 46), (18, 46)], t["base"])
    x.poly([(18, 42), (62, 42), (62, 47), (18, 47)], t["shadow"])
    x.line([(20, 36), (60, 36)], t["light"], 2)
    x.poly([(36, 32), (44, 32), (44, 48), (36, 48)], band["base"], band["line"])
    sparkle(p, 62, 14)
    return p.finish()


def venom_pill():
    p = Pen(80)
    glossy(p, "3f9b4b", r=22)
    drop = tones("a6e07a")
    p.poly([(40, 26), (47, 40), (44, 48), (36, 48), (33, 40)], drop["base"], drop["line"])
    p.px(38, 40, GLINT)
    p.poly([(52, 64), (56, 70), (52, 74), (48, 70)], drop["base"], drop["line"])
    return p.finish()


def golden_core_pill():
    p = Pen(80)
    gold = tones("f7d14e")
    p.ell((8, 8, 72, 72), gold["shadow"], gold["line"])
    p.ell((12, 12, 68, 68), gold["base"], gold["line"])
    p.d.arc((14, 14, 66, 66), 200, 290, fill=gold["light"] + (255,), width=2)
    glossy(p, "f2c94c", r=18, glow=(255, 230, 120))
    for a in range(0, 360, 45):
        r = math.radians(a)
        p.px(40 + math.cos(r) * 30, 40 + math.sin(r) * 30, GLINT)
    return p.finish()


def cinnabar_pill():
    p = Pen(80)
    glossy(p, "c0392b", r=22)
    gold = tones("f7d14e")
    p.d.arc((22, 22, 58, 58), 20, 160, fill=gold["base"] + (255,), width=2)
    p.ell((36, 36, 44, 44), gold["base"], gold["line"])
    return p.finish()


def nightshade_pill():
    p = Pen(80)
    glossy(p, "6a3fa0", r=22)
    leaf = tones("4fae6a")
    p.poly([(40, 18), (50, 10), (56, 14), (46, 22)], leaf["base"], leaf["line"])
    p.line([(40, 18), (40, 22)], leaf["line"], 2)
    p.ell((48, 46, 54, 52), (190, 160, 230))
    return p.finish()


def alchemy_furnace():
    """The 2x2 Charm: a squat golden cauldron on three legs with a glowing fire window, handles and
    sparks rising from the rim."""
    p = Pen(160)
    gold, dark, fire = tones("d9a63a"), tones("5c3b21"), tones("f28c33")
    for lx in (36, 80, 124):
        p.poly([(lx - 10, 122), (lx + 10, 122), (lx + 8, 152), (lx - 8, 152)], dark["base"], dark["line"])
    p.poly([(20, 52), (140, 52), (134, 100), (116, 126), (44, 126), (26, 100)], gold["base"], gold["line"])
    p.poly([(100, 52), (140, 52), (134, 100), (116, 126), (96, 126)], gold["shadow"])
    p.line([(30, 60), (34, 100)], gold["light"], 3)
    p.poly([(12, 42), (148, 42), (148, 54), (12, 54)], gold["base"], gold["line"])
    p.line([(14, 44), (146, 44)], gold["light"], 2)
    for hx in (12, 148):
        p.ell((hx - 7, 38, hx + 7, 58), gold["shadow"], gold["line"])
    p.poly([(48, 76), (112, 76), (112, 100), (48, 100)], dark["shadow"], dark["line"])
    p.poly([(52, 80), (108, 80), (108, 96), (52, 96)], fire["base"])
    p.poly([(60, 84), (100, 84), (100, 92), (60, 92)], (255, 230, 150))
    for x, y, c in ((70, 26, "d9473d"), (86, 14, "f7d14e"), (100, 28, "f28c33"), (80, 32, "f7d14e")):
        pellet(p, x, y, c, 4)
    sparkle(p, 116, 14, r=3)
    return p.finish()


def herb_basket():
    p = Pen(80, 160)
    wv, leaf, pink = tones("c4a26a"), tones("4fae6a"), tones("f28db3")
    for sx, top, lean in ((22, 24, -6), (34, 12, -2), (46, 18, 4), (58, 30, 8)):
        p.line([(sx, 80), (sx + lean, top)], leaf["line"], 4)
        p.line([(sx, 80), (sx + lean, top)], leaf["base"], 2)
    for x, y in ((16, 40), (28, 56), (52, 44), (64, 58)):
        p.poly([(x, y), (x + 8, y - 6), (x + 12, y), (x + 4, y + 4)], leaf["base"], leaf["line"])
    for fx, fy in ((32, 12), (54, 30)):
        for dx, dy in ((0, -4), (4, 0), (0, 4), (-4, 0)):
            p.ell((fx + dx - 4, fy + dy - 4, fx + dx + 4, fy + dy + 4), pink["base"], pink["line"])
        p.ell((fx - 2, fy - 2, fx + 2, fy + 2), (247, 209, 78))
    p.poly([(10, 78), (70, 78), (66, 150), (14, 150)], wv["base"], wv["line"])
    p.poly([(54, 78), (70, 78), (66, 150), (52, 150)], wv["shadow"])
    for y in range(86, 150, 8):
        p.line([(12, y), (68, y)], wv["line"])
    for x in (22, 34, 46, 58):
        p.line([(x, 80), (x - 1, 148)], wv["light"])
    p.poly([(6, 72), (74, 72), (74, 82), (6, 82)], wv["shadow"], wv["line"])
    return p.finish()


def cauldron_toad():
    """The Beast: a plump green toad sitting up, with a pale belly, gold eyes and a cauldron-rim
    collar of gold."""
    p = Pen(80)
    g, belly, gold = tones("4fae6a"), tones("c9e8a0"), tones("f7d14e")
    for x, s in ((14, 1), (66, -1)):
        p.poly([(x, 66), (x + s * 12, 52), (x + s * 18, 66), (x + s * 8, 72)], g["shadow"], g["line"])
    p.ell((14, 26, 66, 72), g["base"], g["line"])
    p.d.chord((14, 26, 66, 72), -20, 120, fill=g["shadow"] + (255,))
    p.ell((26, 44, 54, 72), belly["base"], belly["line"])
    for ex in (24, 56):
        p.ell((ex - 9, 14, ex + 9, 32), g["base"], g["line"])
        p.ell((ex - 5, 18, ex + 5, 28), gold["base"], OUTLINE)
        p.line([(ex - 3, 23), (ex + 3, 23)], OUTLINE, 2)
        p.px(ex - 2, 20, GLINT)
    p.line([(30, 40), (40, 42), (50, 40)], g["line"], 2)
    p.ell((24, 38, 30, 42), mix(hexrgb("4fae6a"), (242, 141, 179), 0.5))
    p.ell((50, 38, 56, 42), mix(hexrgb("4fae6a"), (242, 141, 179), 0.5))
    p.d.arc((22, 34, 58, 52), 20, 160, fill=gold["base"] + (255,), width=2)
    for x, y in ((20, 50), (60, 54), (34, 32)):
        p.ell((x - 2, y - 2, x + 2, y + 2), g["light"])
    return p.finish()


def thousand_herbs_manual():
    """A tall brown book standing upright: a bamboo-leaf emblem, a cream label and gold corners."""
    p = Pen(80, 160)
    cover, page, gold, leaf = tones("7a4a28"), tones("f3e8cf"), tones("f7d14e"), tones("4fae6a")
    p.poly([(20, 10), (66, 8), (68, 152), (22, 154)], page["shadow"], page["line"])
    p.poly([(12, 8), (60, 6), (62, 150), (14, 152)], cover["base"], cover["line"])
    p.poly([(50, 7), (60, 6), (62, 150), (52, 151)], cover["shadow"])
    p.line([(14, 10), (16, 150)], cover["light"], 2)
    p.poly([(22, 20), (52, 19), (52, 72), (22, 73)], leaf["shadow"], cover["line"])
    p.line([(37, 68), (37, 24)], leaf["light"], 3)
    for y in (32, 46, 60):
        p.line([(37, y), (37, y + 1)], leaf["line"], 3)
    p.poly([(38, 34), (48, 28), (46, 36)], leaf["base"], leaf["line"])
    p.poly([(36, 50), (26, 44), (28, 52)], leaf["base"], leaf["line"])
    p.poly([(24, 86), (50, 85), (50, 112), (24, 113)], page["base"], page["line"])
    for y in (92, 100, 106):
        p.line([(28, y), (46, y)], (90, 84, 104), 2)
    for x, y in ((12, 8), (60, 6), (14, 150), (62, 148)):
        p.poly([(x - 4, y - 4), (x + 4, y - 4), (x + 4, y + 4), (x - 4, y + 4)], gold["base"], gold["line"])
    return p.finish()


def nine_turn_elixir():
    """The 1x2 Pill: a round glass flask with a long neck and a cork, half full of a swirling amber
    elixir, glowing."""
    p = Pen(80, 160)
    glass, liq, cork = (200, 230, 245), tones("c0782c"), tones("b07a4a")
    p.d.ellipse((4, 70, 76, 150), fill=(255, 210, 140, 60))
    p.poly([(30, 22), (50, 22), (50, 78), (30, 78)], glass, (110, 140, 160))
    p.ell((10, 70, 70, 148), glass, (110, 140, 160))
    p.d.chord((10, 70, 70, 148), 10, 170, fill=liq["base"] + (255,))
    p.d.chord((10, 70, 70, 148), 40, 140, fill=liq["shadow"] + (255,))
    p.d.arc((14, 74, 66, 144), 10, 170, fill=liq["line"] + (255,), width=1)
    for k in range(3):
        a0 = k * 120
        p.d.arc((24 + k * 4, 104 + k * 3, 56 - k * 4, 136 - k * 2), a0, a0 + 140, fill=(255, 220, 150, 255), width=2)
    p.line([(34, 26), (34, 74)], (240, 250, 255), 2)
    p.d.arc((16, 76, 50, 120), 160, 250, fill=(240, 250, 255, 255), width=3)
    p.poly([(28, 8), (52, 8), (52, 24), (28, 24)], cork["base"], cork["line"])
    p.line([(30, 10), (50, 10)], cork["light"])
    p.poly([(26, 22), (54, 22), (54, 27), (26, 27)], tones("d9473d")["base"], tones("d9473d")["line"])
    sparkle(p, 62, 80, (255, 230, 170), 3)
    return p.finish()


def green_bamboo_viper():
    """The Beast: a slim green viper coiled once, head raised, bamboo-segment bands down its body,
    a gold eye and a flicking tongue."""
    p = Pen(80)
    t = tones("6fae48")
    le.body_tube(p, [(66, 66), (40, 70), (16, 62), (20, 46), (44, 44), (58, 50), (54, 34), (44, 22), (34, 18)],
                 [3, 10, 12, 12, 12, 11, 10, 9, 8], t, "d8e8a0", bands=10, n=80)
    p.poly([(36, 10), (22, 12), (14, 18), (18, 22), (34, 24), (40, 18)], t["base"], t["line"])
    p.poly([(18, 21), (34, 24), (40, 18), (36, 20)], t["shadow"])
    le.eye(p, 26, 14, w=4)
    p.line([(14, 20), (6, 22)], RED, 2)
    p.line([(6, 22), (2, 19)], RED)
    p.line([(6, 22), (2, 25)], RED)
    return p.finish()


ITEMS = {
    "qi_condensing_pill": qi_condensing_pill, "thunder_pellet": thunder_pellet, "iron_bone_pill": iron_bone_pill,
    "alchemy_furnace": alchemy_furnace, "herb_basket": herb_basket, "venom_pill": venom_pill,
    "golden_core_pill": golden_core_pill, "cauldron_toad": cauldron_toad,
    "thousand_herbs_manual": thousand_herbs_manual, "nine_turn_elixir": nine_turn_elixir,
    "cinnabar_pill": cinnabar_pill, "green_bamboo_viper": green_bamboo_viper, "nightshade_pill": nightshade_pill,
}


def item_art(item_id):
    """An Alchemy Item at 64 pixels to a cell (see lantern_poses.item_art)."""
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
        lp.subject_sheet(name, size, fr).save(out / f"alchemy-poses-{sid}.png")
    lp.key_sheet(all_frames).save(out / "alchemy-poses-key.png")
    lp.animation(all_frames, out / "alchemy-poses.gif")
    ls.items_sheet(current, list(ITEMS), item_art, "Alchemy Items").save(out / "alchemy-items.png")
    print("wrote the Alchemy batch contact sheets to", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/m38")
