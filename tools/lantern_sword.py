"""Lantern pixel Sword Sect batch for M38b (GDD 14y, "M37 sign-off"): the three bought Sword
Cultivators with every Pose, and the Sword Sect's 14 other Items.

Each subject keeps the design it has in the game today (tools/skin_characters.py, the Item sheets)
with the Lantern treatment from tools/lantern_poses.py: Cultivators about 4.5 heads tall with quiet
faces and their own poses, three hand-placed tones per color, colored line art inside and the navy
outline round the silhouette.

- Wandering Swordswoman: a wide straw hat, a long brown ponytail with a red tie, a white robe with a
  blue panel, a jian. Her Innate is Water, so her slash leaves a water arc.
- Blind Sword Elder: a white topknot, a blue blindfold with tails, a long white beard, a grey robe
  to the floor, and a gold-banded cane that hides a blade.
- Flying-Sword Prodigy: twin buns with red ribbons, a white robe with red trim, and a glowing jian
  that floats beside her and flies at her command.

Items are drawn like lantern_art's, on 80 pixels to a cell, and redrawn at 64 for the game
(lantern_poses.item_art).

Contact sheet:  python3 tools/lantern_sword.py docs/concept-art/m38
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

import lantern_poses as lp
from lantern_art import sparkle
from lantern_cultivators import OUTLINE, SKIN, Pen, mix, hexrgb, place_head, small_eye, blush, sheen, tones
from lantern_cultivators import MOUTH as LIP
from lantern_poses import (JIAN_ANGLE, JIAN_GRIP, RED, XPen, arm_of, body, closed_eyes, figure, hop, jian_blade,
                           jian_hilt, shift, then, with_, xf)

GLINT = (255, 252, 236)
WATER = (120, 200, 240)
SPIRIT = (200, 245, 255)

# Colors a Skin may change (tools/lantern_skins.py); these are each Cultivator's own look.
HAT, HAT_BAND, HAT_VEIL = "d9a63a", "8c2533", None
TIE = RED
BLINDFOLD = "3f6fc0"
CANE_WOOD, CANE_BAND = "8a5a2b", "f7d14e"
RIBBON = RED
FLYING_BLADE = "cfeefa"


# MARK: Heads (face centered on 80, 30; neck at 80, 46)

def straw_hat(p, f=None, veil=True):
    """The wide conical straw hat, drawn with its brim centered on (80, 22), through `f`."""
    x = XPen(p, f or xf())
    h, band = tones(HAT), tones(HAT_BAND)
    x.poly([(44, 23), (80, 1), (116, 23), (110, 27), (50, 27)], h["base"], h["line"])
    x.poly([(80, 1), (116, 23), (110, 27), (82, 26)], h["shadow"])
    for dx in (-24, -12, 12, 24):
        x.line([(80, 3), (80 + dx, 25)], h["line"])
    x.line([(50, 24), (80, 4)], h["light"])
    x.poly([(64, 13), (96, 13), (99, 17), (61, 17)], band["base"], band["line"])
    if HAT_VEIL and veil:
        # Gauze curtains hanging from the brim at the sides and back, in thin strands.
        v = tones(HAT_VEIL)
        for x0 in list(range(46, 60, 2)) + list(range(104, 116, 2)):
            x.line([(x0, 26), (x0 + (1 if x0 > 80 else -1), 46 - abs(x0 - 80) // 4)], v["light"] if x0 % 4 else v["base"])
        x.line([(45, 26), (115, 26)], v["line"])


def wanderer_head(p, hat=True):
    """A long ponytail falling behind, side locks, a red hair tie, small eyes and a calm mouth, under
    the straw hat (or bare, when it has fallen off)."""
    k, h = tones(SKIN), tones("8a5a2b")
    p.poly([(66, 22), (58, 30), (52, 48), (50, 70), (54, 88), (60, 82), (62, 64), (66, 42), (72, 28)],
           h["shadow"], h["line"])
    p.line([(58, 38), (54, 74)], h["base"])
    p.line([(62, 44), (58, 78)], h["light"])
    p.poly([(64, 20), (96, 20), (98, 40), (95, 48), (90, 40), (70, 40), (65, 48), (62, 40)], h["shadow"], h["line"])
    p.ell((66, 14, 94, 46), k["base"], k["line"])
    p.poly([(91, 34), (93, 37), (91, 42), (87, 44)], k["shadow"])
    p.poly([(64, 34), (64, 20), (72, 14), (88, 14), (96, 20), (96, 34), (92, 26), (86, 30), (80, 22), (74, 30),
            (68, 26)], h["base"], h["line"])
    sheen(p, h, (66, 12, 94, 30))
    tie = tones(TIE) if isinstance(TIE, str) else None
    p.ell((60, 22, 68, 30), *((tie["base"], tie["line"]) if tie else (TIE, (120, 30, 30))))
    small_eye(p, 74, 33, (60, 90, 140))
    small_eye(p, 86, 33, (60, 90, 140))
    p.line([(78, 40), (82, 40)], LIP)
    blush(p)
    if hat:
        p.poly([(67, 26), (93, 26), (93, 28), (67, 28)], k["shadow"])
        straw_hat(p)


def elder_head(p):
    """A white topknot, receding white hair, bushy brows over a blue blindfold with tails, a
    mustache and a long white beard to the chest."""
    k, h, band = tones(SKIN), tones("e8e4dc"), tones(BLINDFOLD)
    p.poly([(64, 22), (70, 12), (80, 9), (90, 12), (96, 22), (97, 38), (66, 38), (63, 30)], h["shadow"], h["line"])
    p.ell((72, -3, 88, 12), h["base"], h["line"])
    p.d.arc((74, -1, 86, 10), 200, 290, fill=h["light"] + (255,), width=2)
    p.line([(72, 10), (88, 10)], tones("6b4a2e")["base"], 2)
    p.ell((66, 14, 94, 46), k["base"], k["line"])
    p.poly([(91, 34), (93, 37), (91, 42), (87, 44)], k["shadow"])
    p.poly([(64, 24), (70, 14), (80, 12), (90, 14), (96, 24), (91, 19), (80, 16), (69, 19)], h["base"], h["line"])
    for a, b in (((70, 25), (77, 24)), ((83, 24), (90, 25))):
        p.line([a, b], h["light"], 2)
    # Blindfold with two tails blowing back.
    p.poly([(64, 27), (96, 27), (96, 34), (64, 34)], band["base"], band["line"])
    p.line([(65, 28), (95, 28)], band["light"])
    p.poly([(65, 29), (52, 33), (44, 44), (49, 46), (56, 38), (65, 33)], band["base"], band["line"])
    p.poly([(65, 31), (54, 40), (50, 52), (55, 52), (58, 43), (65, 34)], band["shadow"], band["line"])
    # Beard and mustache.
    p.poly([(67, 38), (74, 44), (80, 46), (86, 44), (93, 38), (95, 52), (91, 68), (85, 82), (80, 90), (75, 82),
            (69, 68), (65, 52)], h["base"], h["line"])
    p.poly([(86, 44), (93, 38), (95, 52), (91, 68), (85, 82), (83, 66), (87, 52)], h["shadow"])
    for x0, x1 in ((74, 76), (80, 80), (86, 84)):
        p.line([(x0, 50), (x1, 78)], h["line"])
    p.poly([(71, 39), (80, 37), (89, 39), (85, 43), (80, 41), (75, 43)], h["light"], h["line"])


def prodigy_head(p):
    """Twin buns with red ribbons, blunt bangs, a round face, small bright eyes and a small smile."""
    k, h = tones(SKIN), tones("6b4226")
    p.poly([(64, 20), (96, 20), (98, 40), (94, 46), (66, 46), (62, 40)], h["shadow"], h["line"])
    for cx in (62, 98):
        p.ell((cx - 9, 2, cx + 9, 20), h["base"], h["line"])
        p.d.arc((cx - 7, 4, cx + 7, 18), 200, 290, fill=h["light"] + (255,), width=2)
        s = -1 if cx < 80 else 1
        r = (RIBBON, (120, 30, 30)) if RIBBON == RED else (tones(RIBBON)["base"], tones(RIBBON)["line"])
        p.poly([(cx, 16), (cx + s * 8, 12), (cx + s * 8, 22)], *r)
        p.poly([(cx, 16), (cx + s * 4, 24), (cx + s * 8, 32), (cx + s * 2, 26)], *r)
    p.ell((65, 14, 95, 46), k["base"], k["line"])
    p.poly([(92, 34), (94, 37), (92, 42), (88, 44)], k["shadow"])
    p.poly([(64, 28), (66, 16), (74, 11), (86, 11), (94, 16), (96, 28), (92, 26), (88, 29), (84, 24), (78, 29),
            (72, 24), (68, 29)], h["base"], h["line"])
    small_eye(p, 74, 33, (180, 60, 60))
    small_eye(p, 86, 33, (180, 60, 60))
    p.line([(78, 40), (80, 41), (82, 40)], LIP)
    blush(p)


# MARK: Props

def flying_jian(p, grip, angle, glow=1.0, streak=0):
    """The Prodigy's jian, floating: a pale spirit glow round the blade, a cyan-steel blade, the
    hilt and tassel. `grip` is where the guard sits; `streak` draws speed lines behind it."""
    f = xf(JIAN_GRIP, angle - JIAN_ANGLE, grip)
    x = XPen(p, f)
    if glow:
        c = mix(SPIRIT, (90, 96, 120), max(0.0, 1 - glow)) if glow < 1 else SPIRIT
        x.line([(124, 62), (155, 19)], c, 7 if glow >= 1 else 5)
    if streak:
        a = math.radians(angle)
        gx, gy = grip
        for off in (-5, 0, 5):
            nx, ny = -math.sin(a) * off, -math.cos(a) * off
            p.line([(gx - math.cos(a) * 8 + nx, gy + math.sin(a) * 8 + ny),
                    (gx - math.cos(a) * (8 + streak) + nx, gy + math.sin(a) * (8 + streak) + ny)], SPIRIT)
    blade = tones(FLYING_BLADE)
    x.poly([(124, 60), (153, 20), (157, 17), (156, 22), (128, 63)], blade["base"], blade["line"])
    x.line([(125, 60), (153, 22)], (255, 255, 255))
    jian_hilt(p, f)


CANE_LEN = 84


def cane(p, top, angle=0, blade_out=False):
    """The Elder's cane drawn from its top (a round knob) downward by CANE_LEN, turned by `angle`,
    with gold bands. With `blade_out` it is the empty sheath."""
    wood, gold = tones(CANE_WOOD), tones(CANE_BAND)
    x = XPen(p, xf((0, 0), angle, top))
    x.line([(0, 0), (0, CANE_LEN)], wood["line"], 6)
    x.line([(0, 1), (0, CANE_LEN - 1)], wood["base"], 4)
    x.line([(-1, 2), (-1, CANE_LEN - 2)], wood["light"])
    for y in (6, 30, 58):
        x.poly([(-3, y), (3, y), (3, y + 3), (-3, y + 3)], gold["base"], gold["line"])
    if not blade_out:
        x.ell((-4, -5, 4, 3), wood["base"], wood["line"])
        x.px(-1, -3, wood["light"])


def cane_blade(p, grip, angle):
    """The blade drawn from the cane: a thin straight blade and a short wooden grip that ends just
    past the fist (drawn before the arm, so the hand closes over it), with no guard."""
    f = xf(JIAN_GRIP, angle - JIAN_ANGLE, grip)
    jian_blade(XPen(p, f))
    wood = tones("8a5a2b")
    x = XPen(p, f)
    x.line([(124, 64), (118, 71)], wood["line"], 6)
    x.line([(124, 64), (118, 71)], wood["base"], 4)
    x.ell((115, 69, 121, 75), wood["base"], wood["line"])


def slash_arc(p, box, a0, a1, col, width=3):
    p.d.arc(box, a0, a1, fill=col + (255,), width=width)
    x0, y0, x1, y1 = box
    p.d.arc((x0 + 3, y0 + 3, x1 - 3, y1 - 3), a0 + 8, a1 - 8, fill=(255, 255, 255, 255), width=1)


# MARK: Wandering Swordswoman

WANDERER = ("f3efe6", "2f5fb0", "2f5fb0", "4b4f5c", "4b4f5c", "5c3b21")


def wanderer_draw(q):
    p = Pen()
    f = xf(JIAN_GRIP, q["blade"] - JIAN_ANGLE, q[q.get("blade_hand", "back")][2])
    if q.get("arc"):
        slash_arc(p, *q["arc"])
    figure(p, body(q), *WANDERER)
    if q.get("blade_hand", "back") == "back":
        jian_blade(XPen(p, f), q.get("glint", True))
    arm_of(p, q["back"], WANDERER[0], -1)
    if q.get("blade_hand", "back") == "back":
        jian_hilt(p, f)
    place_head(p, body(q), q.get("head", wanderer_head))
    if q.get("blade_hand") == "front":
        jian_blade(XPen(p, f), q.get("glint", True))
    if "hat_at" in q:
        cx, cy, a = q["hat_at"]
        straw_hat(p, xf((80, 22), a, (cx, cy)), veil=not q.get("hat_fallen"))
    arm_of(p, q["front"], WANDERER[0], 1)
    if q.get("blade_hand") == "front":
        jian_hilt(p, f)
    for dx, dy in q.get("drops", []):
        p.line([(dx, dy), (dx - 1, dy + 3)], WATER)
    return p.finish()


WANDERER_IDLE = dict(
    lp.SWORD_IDLE, back=((70, 60), (62, 76), (64, 90), False), front=((92, 60), (104, 50), (108, 34), True),
    blade=-112, glint=False)
WANDERER_ATTACK = dict(
    lp.SWORD_ATTACK, back=((74, 60), (60, 66), (46, 58), True), front=((98, 60), (108, 66), (114, 62), False),
    blade=35, blade_hand="front", speed=[], arc=((84, 2, 164, 96), 280, 400, WATER, 4),
    drops=[(150, 70), (142, 84), (156, 90)])
WANDERER_SLAIN = dict(
    lp.SWORD_SLAIN, front=((98, 88), (110, 96), (118, 96), False), blade=-90, blade_hand="front", glint=False,
    head=closed_eyes(lambda q: wanderer_head(q, hat=False)), hat_at=(34, 140, 14), hat_fallen=True)
WANDERER_VICTORY = dict(
    lp.SWORD_VICTORY, back=((70, 58), (62, 74), (64, 88), False), front=((92, 58), (106, 40), (110, 22), True),
    blade=-100, blade_behind=False, glint=False, hat_at=(108, 24, -10),
    head=closed_eyes(lambda q: wanderer_head(q, hat=False), happy=True))


def wanderer_poses():
    idle = [wanderer_draw(shift(WANDERER_IDLE, lp.UPPER, 0, d)) for d in (0, 1, 2, 1)]
    attack = [wanderer_draw(with_(lp.reach(WANDERER_ATTACK, "front", dx, -dx // 2),
                                  drops=[(x + dx, y + k) for x, y in WANDERER_ATTACK["drops"]]))
              for k, dx in enumerate((0, 2, 4, 2))]
    slain = [wanderer_draw(shift(WANDERER_SLAIN, ["shoulders", "neck", "back"], 0, d)) for d in (0, 0, 1, 1)]
    victory = [hop(wanderer_draw(with_(WANDERER_VICTORY, hat_at=(108, 24 - d, -10 + 3 * d))), -d)
               for d in (0, 2, 3, 2)]
    return idle, attack, slain, victory


# MARK: Blind Sword Elder

ELDER = ("8e95a3", "c8ccd6", "f6f1e6", "6b4a2e", "4b4f5c", "4b4f5c")


def elder_draw(q):
    p = Pen()
    if q.get("cane_ground"):
        cane(p, q["cane_ground"], -90)
    if q.get("arc"):
        slash_arc(p, *q["arc"])
    figure(p, body(q), *ELDER, skirt=True)
    arm_of(p, q["back"], ELDER[0], -1, cuff=15)
    if "sheath" in q:
        cane(p, q["back"][2], q["sheath"], blade_out=True)
    place_head(p, body(q), elder_head)
    if "cane" in q:
        top, a = q["cane"]
        cane(p, top, a)
    if "draw" in q:
        cane_blade(p, q["front"][2], q["draw"])
    arm_of(p, q["front"], ELDER[0], 1, cuff=15)
    for sx, sy in q.get("sparkles", []):
        sparkle(p, sx, sy, r=2)
    return p.finish()


ELDER_BASE = dict(lp.MAGE_IDLE, tilt=2)
ELDER_IDLE = with_(ELDER_BASE, back=((66, 58), (74, 78), (94, 76), False), front=((94, 58), (106, 72), (100, 70), False),
                   cane=((100, 68), 0))
ELDER_ATTACK = with_(ELDER_BASE, tilt=-6, back=((66, 58), (58, 76), (64, 92), False), sheath=40,
                     front=((94, 58), (110, 56), (122, 46), False), draw=48,
                     arc=((86, -6, 162, 84), 290, 380, (230, 236, 250), 3))
ELDER_SLAIN = with_(lp.MAGE_SLAIN, back=((70, 98), (64, 114), (66, 128), False),
                    front=((94, 100), (102, 116), (100, 128), False), cane_ground=(150, 146), staff=None,
                    paper_ground=False)
ELDER_VICTORY = with_(ELDER_BASE, tilt=6, back=((66, 58), (72, 76), (82, 74), False),
                      front=((94, 58), (106, 72), (100, 70), False), cane=((100, 68), 0),
                      sparkles=[(50, 20), (114, 14), (40, 50)])


def elder_poses():
    idle = [elder_draw(shift(ELDER_IDLE, lp.UPPER + ["cane"], 0, d)) for d in (0, 1, 1, 0)]
    attack = [elder_draw(with_(lp.reach(ELDER_ATTACK, "front", dx, -dx // 2), draw=48 + dx * 2)) for dx in (0, 2, 4, 2)]
    slain = [elder_draw(shift(ELDER_SLAIN, ["shoulders", "neck", "back", "front"], 0, d)) for d in (0, 0, 1, 1)]
    victory = []
    for k, d in enumerate((0, 1, 2, 1)):
        q = with_(ELDER_VICTORY, back=((66, 58), (72, 76), (82, 72 + d)), sparkles=ELDER_VICTORY["sparkles"][: k % 3 + 1])
        q["back"] = q["back"] + (False,)
        victory.append(hop(elder_draw(q), -d // 2))
    return idle, attack, slain, victory


# MARK: Flying-Sword Prodigy

PRODIGY = ("f6f1e6", "d9473d", "d9473d", "c0392b", "e6e1d6", "5c3b21")


def prodigy_draw(q):
    p = Pen()
    if q.get("ground_jian"):
        flying_jian(p, q["ground_jian"], -90, glow=0)
    figure(p, body(q), *PRODIGY)
    arm_of(p, q["back"], PRODIGY[0], -1)
    place_head(p, body(q), q.get("head", prodigy_head))
    arm_of(p, q["front"], PRODIGY[0], 1)
    if "jian" in q:
        grip, a = q["jian"]
        flying_jian(p, grip, a, q.get("glow", 1.0), q.get("streak", 0))
    for sx, sy in q.get("sparkles", []):
        sparkle(p, sx, sy, SPIRIT, 2)
    return p.finish()


PRODIGY_IDLE = dict(
    lp.SWORD_IDLE, back=((70, 60), (60, 74), (68, 88), False), front=((92, 60), (102, 70), (98, 54), True),
    jian=((128, 74), 64), sparkles=[(150, 30)])
PRODIGY_ATTACK = dict(
    lp.ALCHEMY_ATTACK, back=((72, 60), (60, 68), (50, 62), True), front=((96, 60), (112, 56), (126, 50), True),
    jian=((96, 70), -8), streak=26)
PRODIGY_ATTACK.pop("throw")
PRODIGY_ATTACK.pop("gourd_back")
PRODIGY_SLAIN = dict(lp.ALCHEMY_SLAIN, head=closed_eyes(prodigy_head), ground_jian=(130, 96))
PRODIGY_SLAIN.pop("ground")
PRODIGY_VICTORY = dict(
    lp.ALCHEMY_VICTORY, back=((66, 58), (56, 44), (58, 30), True), front=((94, 58), (106, 44), (104, 30), True),
    jian=((128, 66), 90), glow=1.0, sparkles=[(146, 20), (112, 8), (150, 60)],
    head=closed_eyes(prodigy_head, happy=True))
PRODIGY_VICTORY.pop("gourd")


def prodigy_poses():
    idle = [prodigy_draw(with_(shift(PRODIGY_IDLE, lp.UPPER, 0, d), jian=((128, 74 - j), 64)))
            for d, j in ((0, 0), (1, 2), (2, 3), (1, 2))]
    attack = [prodigy_draw(with_(PRODIGY_ATTACK, jian=((96 + dx, 70), -8), streak=22 + dx)) for dx in (0, 3, 6, 3)]
    slain = [prodigy_draw(shift(PRODIGY_SLAIN, ["shoulders", "neck"], 0, d)) for d in (0, 0, 1, 1)]
    victory = [hop(prodigy_draw(with_(PRODIGY_VICTORY, jian=((128, 66 - d), 90))), -d) for d in (0, 3, 5, 3)]
    return idle, attack, slain, victory


SUBJECTS = [
    ("skin_sword_wanderer", "Wandering Swordswoman", 160, wanderer_poses, -1),
    ("skin_sword_blind_elder", "Blind Sword Elder", 160, elder_poses, -1),
    ("skin_sword_flying_prodigy", "Flying-Sword Prodigy", 160, prodigy_poses, -1),
]


# MARK: Item shapes (80 pixels to a cell, like lantern_art)

def unit(a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    l = math.hypot(dx, dy) or 1
    return dx / l, dy / l, l


def off(pt, n, s):
    return (pt[0] + n[0] * s, pt[1] + n[1] * s)


def blade(p, base, tip, w, t, point=12, fuller=True):
    """A straight blade from `base` to `tip`: one half in shadow, a light edge, a fuller."""
    ux, uy, _ = unit(base, tip)
    n = (-uy, ux)
    sp = (tip[0] - ux * point, tip[1] - uy * point)
    p.poly([off(base, n, w / 2), off(sp, n, w / 2), tip, off(sp, n, -w / 2), off(base, n, -w / 2)], t["base"], t["line"])
    p.poly([off(base, n, -w / 2), off(sp, n, -w / 2), tip, sp, base], t["shadow"])
    p.line([off(base, n, w / 2 - 2), off(sp, n, w / 2 - 2)], t["light"])
    if fuller:
        p.line([off(base, n, 0.5), off(sp, n, 0.5)], t["line"])


def curve(a, c, b, n=24):
    return [((1 - s) ** 2 * a[0] + 2 * (1 - s) * s * c[0] + s * s * b[0],
             (1 - s) ** 2 * a[1] + 2 * (1 - s) * s * c[1] + s * s * b[1]) for s in (i / n for i in range(n + 1))]


def curved_blade(p, base, ctrl, tip, w, t, wave=0.0, edge=None):
    """A blade along a curve, tapering to the tip; `wave` ripples its edges (a flame blade);
    `edge` paints the cutting edge in another color."""
    pts = curve(base, ctrl, tip)
    left, right = [], []
    for i, pt in enumerate(pts):
        a, b = pts[max(0, i - 1)], pts[min(len(pts) - 1, i + 1)]
        ux, uy, _ = unit(a, b)
        n = (-uy, ux)
        s = i / (len(pts) - 1)
        hw = w / 2 * (1 - s ** 3) + wave * math.sin(s * math.pi * 5) * (1 - s)
        left.append(off(pt, n, hw))
        right.append(off(pt, n, -hw))
    p.poly(left + right[::-1], t["base"], t["line"])
    p.poly([pts[i] for i in range(len(pts))] + right[::-1], t["shadow"])
    p.line(left[1:-2], t["light"])
    if edge:
        p.line(right[:-1], edge, 2)


def guard(p, at, along, length, thick, t, ends=True):
    ux, uy = along
    n = (-uy, ux)
    a, b = off(at, n, length / 2), off(at, n, -length / 2)
    p.poly([off(a, (ux, uy), -thick / 2), off(a, (ux, uy), thick / 2), off(b, (ux, uy), thick / 2),
            off(b, (ux, uy), -thick / 2)], t["base"], t["line"])
    p.line([off(a, (ux, uy), thick / 2 - 1), off(b, (ux, uy), thick / 2 - 1)], t["light"])
    if ends:
        for e, c in ((a, t["base"]), (b, t["shadow"])):
            p.ell((e[0] - 3, e[1] - 3, e[0] + 3, e[1] + 3), c, t["line"])


def grip(p, a, b, w, t, pommel=None):
    ux, uy, l = unit(a, b)
    n = (-uy, ux)
    p.poly([off(a, n, w / 2), off(b, n, w / 2), off(b, n, -w / 2), off(a, n, -w / 2)], t["base"], t["line"])
    for k in range(1, int(l // 4)):
        c = (a[0] + ux * k * 4, a[1] + uy * k * 4)
        p.line([off(c, n, w / 2 - 1), off((c[0] + ux * 2, c[1] + uy * 2), n, -w / 2 + 1)], t["light"])
    if pommel:
        r = w / 2 + 2
        p.ell((b[0] - r, b[1] - r, b[0] + r, b[1] + r), pommel["base"], pommel["line"])


def sword(p, pommel, hilt, tip, w, bt, gt, ht, guard_len=None, grip_w=6):
    ux, uy, _ = unit(pommel, tip)
    grip(p, hilt, pommel, grip_w, ht, gt)
    blade(p, (hilt[0] + ux * 3, hilt[1] + uy * 3), tip, w, bt)
    guard(p, hilt, (ux, uy), guard_len or w * 2.4, 6, gt)


def tassel(p, at, col="d9473d", dx=4):
    t = tones(col)
    x, y = at
    p.line([(x, y), (x + dx, y + 4)], t["line"])
    p.poly([(x + dx - 3, y + 3), (x + dx + 3, y + 3), (x + dx + 5, y + 12), (x + dx - 3, y + 12)], t["base"], t["line"])
    p.line([(x + dx, y + 5), (x + dx + 1, y + 11)], t["shadow"])


def shaft(p, a, b, w, t, segments=()):
    ux, uy, l = unit(a, b)
    n = (-uy, ux)
    p.poly([off(a, n, w / 2), off(b, n, w / 2), off(b, n, -w / 2), off(a, n, -w / 2)], t["base"], t["line"])
    p.line([off(a, n, w / 2 - 1), off(b, n, w / 2 - 1)], t["light"])
    p.line([off(a, n, -w / 2 + 1), off(b, n, -w / 2 + 1)], t["shadow"])
    for s in segments:
        c = (a[0] + ux * l * s, a[1] + uy * l * s)
        p.line([off(c, n, w / 2), off(c, n, -w / 2)], t["line"], 2)


def spearhead(p, base, tip, w, t):
    ux, uy, l = unit(base, tip)
    n = (-uy, ux)
    mid = (base[0] + ux * l * 0.35, base[1] + uy * l * 0.35)
    p.poly([base, off(mid, n, w / 2), tip, off(mid, n, -w / 2)], t["base"], t["line"])
    p.poly([base, tip, off(mid, n, -w / 2)], t["shadow"])
    p.line([base, tip], t["line"])
    p.line([off(base, n, 1), off(mid, n, w / 2 - 2)], t["light"])


def scroll(p, w, h, glyph, tag="7c8291"):
    """A hanging scroll on a w x h canvas: rods with gold caps, cream paper, `glyph(p, cx, cy)` in
    the middle, ink lines of text below it and a seal tag."""
    wood, gold, paper = tones("9c6b3b"), tones("f7d14e"), tones("f3e8cf")
    p.poly([(14, 14), (w - 14, 14), (w - 14, h - 18), (14, h - 18)], paper["base"], paper["line"])
    p.poly([(w - 24, 14), (w - 14, 14), (w - 14, h - 18), (w - 24, h - 18)], paper["shadow"])
    p.line([(15, 16), (15, h - 20)], paper["light"])
    glyph(p, w // 2, 44)
    for y in range(78, h - 26, 10):
        p.line([(24, y), (w - 30, y)], (90, 84, 104), 2)
    for y0 in (6, h - 22):
        p.poly([(10, y0), (w - 10, y0), (w - 10, y0 + 8), (10, y0 + 8)], wood["base"], wood["line"])
        p.line([(11, y0 + 1), (w - 11, y0 + 1)], wood["light"])
        p.ell((4, y0 - 1, 12, y0 + 9), gold["base"], gold["line"])
        p.ell((w - 12, y0 - 1, w - 4, y0 + 9), gold["shadow"], gold["line"])
    t = tones(tag)
    p.line([(w // 2, h - 14), (w // 2, h - 11)], t["line"])
    p.poly([(w // 2 - 5, h - 11), (w // 2 + 5, h - 11), (w // 2 + 5, h - 2), (w // 2, h - 5), (w // 2 - 5, h - 2)],
           t["base"], t["line"])


def sword_glyph(col, bolt=False):
    def g(p, cx, cy):
        t = tones(col)
        if bolt:
            p.d.ellipse((cx - 20, cy - 24, cx + 20, cy + 24), fill=(214, 180, 255, 90))
        sword(p, (cx - 12, cy + 18), (cx - 6, cy + 10), (cx + 14, cy - 22), 6, t, tones("f7d14e"), tones("5c3b21"),
              guard_len=14, grip_w=4)
        if bolt:
            p.line([(cx + 14, cy + 4), (cx + 6, cy + 10), (cx + 12, cy + 12), (cx + 2, cy + 22)], (255, 235, 120), 2)
    return g


# MARK: Items

def flying_dagger():
    p = Pen(80)
    sword(p, (16, 66), (28, 54), (66, 14), 9, tones("cfd5e0"), tones("c4932c"), tones("8c2533"), guard_len=20)
    tassel(p, (14, 68), dx=-2)
    for a, b in (((40, 64), (60, 44)), ((48, 70), (66, 52))):
        p.line([a, b], (220, 226, 240))
    sparkle(p, 68, 10)
    return p.finish()


def heavy_broadsword():
    p = Pen(160)
    sword(p, (22, 142), (44, 120), (146, 18), 26, tones("aeb4c0"), tones("5d6274"), tones("5c3b21"), guard_len=48,
          grip_w=10)
    p.ell((14, 134, 30, 150), tones("5d6274")["base"], tones("5d6274")["line"])
    for k in (0.3, 0.55, 0.8):
        x, y = 44 + (146 - 44) * k, 120 + (18 - 120) * k
        p.line([(x - 4, y - 4), (x + 2, y + 2)], tones("aeb4c0")["light"])
    sparkle(p, 140, 12, r=3)
    return p.finish()


def iron_spear():
    p = Pen(160, 80)
    shaft(p, (6, 42), (110, 40), 11, tones("9c6b3b"), (0.2, 0.6))
    spearhead(p, (108, 40), (156, 38), 30, tones("aeb4c0"))
    p.poly([(104, 32), (114, 32), (114, 48), (104, 48)], tones("5d6274")["base"], tones("5d6274")["line"])
    tassel(p, (112, 46), dx=-6)
    tassel(p, (108, 46), dx=-12)
    return p.finish()


def hook_sword(p, pommel, hilt, tip, hook_ctrl, hook_end):
    steel, gt, ht = tones("cfd5e0"), tones("c4932c"), tones("5c3b21")
    ux, uy, _ = unit(pommel, hilt)
    grip(p, hilt, pommel, 9, ht, gt)
    blade(p, (hilt[0] + ux * 3, hilt[1] + uy * 3), tip, 13, steel, point=2, fuller=False)
    pts = curve(tip, hook_ctrl, hook_end, 16)
    for a, b in zip(pts, pts[1:]):
        p.line([a, b], steel["line"], 14)
    for a, b in zip(pts, pts[1:]):
        p.line([a, b], steel["base"], 9)
    p.line(pts[2:-2], steel["light"])
    # Crescent hand guard.
    n = (-uy, ux)
    c = hilt
    p.poly([off(c, n, 12), off((c[0] + ux * 6, c[1] + uy * 6), n, 8), off((c[0] + ux * 6, c[1] + uy * 6), n, -8),
            off(c, n, -12), off((c[0] - ux * 3, c[1] - uy * 3), n, 0)], gt["base"], gt["line"])


def twin_hooks():
    """The L-shaped pair: one hook sword upright in the left column, one along the bottom row with
    its hook curling up short of the empty top-right cell."""
    p = Pen(160)
    hook_sword(p, (40, 150), (40, 124), (40, 34), (40, 8), (64, 16))
    hook_sword(p, (68, 120), (90, 120), (138, 120), (156, 120), (150, 96))
    return p.finish()


def thunder_saber():
    p = Pen(80, 160)
    gt, ht = tones("c4932c"), tones("5d3b7a")
    grip(p, (40, 118), (40, 146), 7, ht, gt)
    curved_blade(p, (40, 112), (52, 60), (34, 6), 14, tones("9c7ad0"), edge=(255, 230, 110))
    guard(p, (40, 116), (0, -1), 30, 6, gt)
    for pts in ([(50, 40), (56, 46), (52, 50), (60, 58)], [(24, 70), (18, 76), (24, 80), (16, 88)]):
        p.line(pts, (255, 240, 150), 2)
    tassel(p, (40, 148), "f7d14e")
    return p.finish()


def flame_edge():
    p = Pen(80, 160)
    gt, ht = tones("c4932c"), tones("8c2533")
    grip(p, (40, 118), (40, 146), 7, ht, gt)
    curved_blade(p, (40, 112), (46, 60), (40, 6), 18, tones("f28c33"), wave=3, edge=(255, 222, 110))
    p.poly([(38, 96), (42, 70), (40, 44), (38, 70)], tones("f7d14e")["base"])
    guard(p, (40, 116), (0, -1), 30, 6, gt)
    for x, y in ((24, 30), (58, 54), (22, 82)):
        p.poly([(x, y), (x + 3, y - 6), (x + 6, y)], (255, 170, 80), (180, 70, 40))
    tassel(p, (40, 148))
    return p.finish()


def jade_guard_blade():
    p = Pen(80, 160)
    jade, gt, ht = tones("4fae6a"), tones("7fe0c0"), tones("5c3b21")
    grip(p, (40, 120), (40, 146), 7, ht, tones("c4932c"))
    blade(p, (40, 112), (40, 8), 16, jade)
    p.ell((26, 106, 54, 128), gt["base"], gt["line"])
    p.ell((33, 112, 47, 122), gt["shadow"], gt["line"])
    p.d.arc((28, 108, 52, 126), 200, 280, fill=gt["light"] + (255,), width=2)
    sparkle(p, 50, 20)
    tassel(p, (40, 148), "7fe0c0")
    return p.finish()


def needle(p, base, tip, col, wisp=None):
    t = tones(col)
    steel = tones("e6e8ee")
    p.line([base, tip], steel["line"], 8)
    p.line([base, tip], steel["base"], 5)
    ux, uy, _ = unit(base, tip)
    p.line([(base[0] + ux * 4, base[1] + uy * 4), tip], steel["light"])
    p.ell((base[0] - 9, base[1] - 9, base[0] + 9, base[1] + 9), t["base"], t["line"])
    p.ell((base[0] - 3, base[1] - 5, base[0] + 2, base[1] - 1), t["light"])
    p.ell((base[0] + ux * 8 - 3, base[1] + uy * 8 - 3, base[0] + ux * 8 + 3, base[1] + uy * 8 + 3), OUTLINE)
    if wisp:
        for k, (dx, dy) in enumerate(wisp):
            p.ell((base[0] + dx - 3 + k, base[1] + dy - 3 + k, base[0] + dx + 3 - k, base[1] + dy + 3 - k),
                  t["light"])


def ghost_needle():
    p = Pen(80)
    needle(p, (18, 62), (66, 14), "3f8fd0", wisp=[(-6, 8), (-12, 4), (-14, -4)])
    sparkle(p, 68, 10, (200, 240, 255))
    return p.finish()


def paralysis_needle():
    p = Pen(80)
    needle(p, (18, 62), (66, 14), "9c60d8")
    for pts in ([(60, 26), (66, 30), (62, 32), (70, 36)], [(48, 18), (44, 12), (50, 10), (46, 4)]):
        p.line(pts, (255, 235, 120), 2)
    return p.finish()


def bamboo_staff():
    p = Pen(80, 160)
    bamboo, leaf, orb = tones("6fae48"), tones("3f9b4b"), tones("4fae6a")
    shaft(p, (40, 34), (40, 154), 10, bamboo, (0.2, 0.42, 0.64, 0.86))
    for y in (60, 86, 112):
        p.poly([(44, y), (60, y - 10), (66, y - 6), (48, y + 2)], leaf["base"], leaf["line"])
    p.ell((26, 8, 54, 36), orb["base"], orb["line"])
    p.d.arc((29, 11, 51, 33), 200, 290, fill=orb["light"] + (255,), width=3)
    p.ell((32, 14, 38, 20), GLINT)
    for (x, y), s in (((20, 30), -1), ((60, 28), 1)):
        p.poly([(x, y), (x + s * 8, y - 10), (x + s * 12, y - 4)], leaf["base"], leaf["line"])
    return p.finish()


def sword_scripture():
    p = Pen(80, 160)
    scroll(p, 80, 160, sword_glyph("aeb4c0"))
    return p.finish()


def sword_intent_scroll():
    p = Pen(80, 160)
    scroll(p, 80, 160, sword_glyph("b48ae8", bolt=True), tag="9c60d8")
    sparkle(p, 66, 26, (230, 210, 255), 3)
    return p.finish()


def hundred_cuts_manual():
    p = Pen(80)
    cover, page, gold = tones("3f5a8c"), tones("f3e8cf"), tones("f7d14e")
    p.poly([(18, 12), (64, 10), (66, 68), (20, 70)], page["shadow"], page["line"])
    p.poly([(14, 10), (60, 8), (62, 66), (16, 68)], cover["base"], cover["line"])
    p.poly([(50, 9), (60, 8), (62, 66), (52, 67)], cover["shadow"])
    p.line([(15, 12), (17, 66)], cover["light"], 2)
    for y in (18, 32, 46, 60):
        p.line([(20, y), (24, y)], gold["base"])
    p.poly([(30, 22), (54, 21), (55, 54), (31, 55)], page["base"], page["line"])
    for a, b in (((34, 48), (50, 26)), ((36, 52), (52, 32)), ((34, 40), (46, 26))):
        p.line([a, b], (90, 84, 104), 2)
    p.ell((38, 34, 46, 42), (217, 71, 61), (120, 30, 30))
    return p.finish()


def glacier_spear():
    p = Pen(160, 80)
    shaft(p, (6, 42), (106, 40), 11, tones("8fa6c0"), (0.3, 0.7))
    ice = tones("9fdcf5")
    spearhead(p, (104, 40), (156, 38), 34, ice)
    for x, y, s in ((112, 28, 8), (114, 52, 7), (130, 26, 5)):
        p.poly([(x, y), (x + s, y - s), (x + s + 3, y + 1), (x + 2, y + 2)], ice["light"], ice["line"])
    p.poly([(104, 33), (112, 33), (112, 47), (104, 47)], tones("5d6274")["base"], tones("5d6274")["line"])
    for x, y in ((140, 18), (96, 62), (150, 60)):
        sparkle(p, x, y, (220, 245, 255), 2)
    return p.finish()


ITEMS = {
    "flying_dagger": flying_dagger, "heavy_broadsword": heavy_broadsword, "iron_spear": iron_spear,
    "twin_hooks": twin_hooks, "thunder_saber": thunder_saber, "flame_edge": flame_edge,
    "jade_guard_blade": jade_guard_blade, "ghost_needle": ghost_needle, "bamboo_staff": bamboo_staff,
    "sword_scripture": sword_scripture, "hundred_cuts_manual": hundred_cuts_manual,
    "sword_intent_scroll": sword_intent_scroll, "paralysis_needle": paralysis_needle, "glacier_spear": glacier_spear,
}


def item_art(item_id):
    """A Sword Item at 64 pixels to a cell (see lantern_poses.item_art)."""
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


# MARK: Contact sheet

def items_sheet(current, ids=None, art=None, title="Sword Items"):
    """Each Item at 64 pixels to a cell on a Backpack-like grid, today's sheet beside it."""
    cell, gap, top = 64, 10, 18
    ids = ids or list(ITEMS)
    art = art or item_art
    rows = -(-len(ids) // 7)
    cols = 7
    tile = 2 * cell + gap
    w = cols * (2 * tile + gap) + gap
    h = top + rows * (tile + 26) + gap
    img = Image.new("RGBA", (w, h), lp.BG + (255,))
    d = ImageDraw.Draw(img)
    d.text((6, 4), f"{title} at 64 px to a cell: today (left), Lantern (right)", fill=lp.TEXT)
    for k, iid in enumerate(ids):
        r, c = divmod(k, cols)
        x0, y0 = gap + c * (2 * tile + gap), top + r * (tile + 26)
        for j, im in enumerate((current(iid), art(iid))):
            x = x0 + j * tile
            d.rectangle((x, y0, x + tile - gap - 1, y0 + tile - gap - 1), fill=lp.PANEL + (255,))
            for cx in range(0, im.width, cell):
                for cy in range(0, im.height, cell):
                    d.rectangle((x + cx + 1, y0 + cy + 1, x + cx + cell - 2, y0 + cy + cell - 2), outline=(70, 62, 92))
            img.alpha_composite(im, (x, y0))
        d.text((x0, y0 + tile - gap + 2), iid, fill=lp.TEXT)
    return img.resize((w * 2, h * 2), Image.NEAREST)


def main(out_dir):
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    root = Path(__file__).resolve().parent.parent
    import json
    sheets = json.loads((root / "Content" / "sheets.json").read_text())

    def current(iid):
        im = Image.open(root / "Content" / sheets["items"][iid]).convert("RGBA")
        return im if sheets["itemCell"] == 64 else im.resize((im.width * 2, im.height * 2), Image.NEAREST)

    all_frames = []
    for sid, name, size, fn, back in SUBJECTS:
        fr = lp.poses(fn, back)
        all_frames.append(((sid, name, size, fn, back), fr))
        lp.subject_sheet(name, size, fr).save(out / f"sword-poses-{sid}.png")
    lp.key_sheet(all_frames).save(out / "sword-poses-key.png")
    lp.animation(all_frames, out / "sword-poses.gif")
    items_sheet(current).save(out / "sword-items.png")
    print("wrote the Sword batch contact sheets to", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/m38")
