"""Lantern pixel enemy batch for M38i (GDD 14y, "M37 sign-off"): the alternate Regions. Each of the
Bamboo Sea, the Ember Wastes and the Frost Peak Monastery shares most of its enemies with a main
Region, and has one enemy and one Boss of its own:
- Bamboo Sea: Qing She, the Green Snake, and the Withering Bamboo Elder.
- Ember Wastes: Bi Fang, the Fire Crane, and the Molten Tortoise.
- Frost Peak Monastery: Xue Seng, the Frost Monk, and the Bronze Colossus.

Qing She is drawn on the Coiled Matriarch's serpent rig, smaller, green and without hood or crown, so
every Pose is a pose of the rig. Bi Fang is a beast that tips over when slain. Xue Seng is a figure on
the Cultivator rig. The three Bosses get every Pose hand-drawn on the 240 frame.

Each keeps the design it has today: a green coiled snake with yellow eyes and a red tongue; a red
crane with a yellow beak, an orange crest and yellow legs (one leg, as the name says); a monk in pale
blue with a blue sash and a staff; an old man in green with white hair and a staff; a dark red
tortoise whose shell glows orange on top; and an orange bronze golem with dark red limbs and yellow
eyes.

Enemies are drawn facing left on a 160 frame (Bosses 240) and mirrored into the sheets.

Contact sheet:  python3 tools/lantern_alternate.py docs/concept-art/m38
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps

import lantern_art as la
import lantern_enemies as le
import lantern_poses as lp
from lantern_art import group
from lantern_cultivators import OUTLINE, SKIN, Pen, sheen, tones
from lantern_cultivators import MOUTH as LIP
from lantern_poses import RED, XPen, arm_of, body, figure, place_head, shift
from lantern_region1 import (GLINT, beast_leg, grey, inside, lean, topple, transforms, with_sparkles)
from lantern_region2 import MOUTH_IN, under
from lantern_region3 import GOLD, rr

SNOW = (230, 246, 255)
EMBER = (255, 170, 60)
ROT = (170, 120, 190)
BOSS_GROUND = 232


# MARK: Qing She, the Green Snake: the Matriarch's rig, smaller and plain

QING = dict(body="5cb85c", belly="e3f2b0")


def qing_draw(q):
    base = Pen()
    sc = 0.7
    p = XPen(base, lambda x, y: (6 + x * sc, 6 + y * sc))
    t = tones(QING["body"])
    le.body_tube(p, lp.COIL + q["neck"], lp.WIDTHS, t, QING["belly"])
    hx, hy = q["head"]
    lp.serpent_head(p, t, hx, hy, q.get("eyes", "open"), q.get("jaw", 0), q.get("tongue", 1.0), crowned=False,
                    hood=0)
    return base.finish()


def qing_poses():
    idle = []
    for dx, tg in ((0, 0), (-1, 0.6), (-2, 1.0), (-1, 0)):
        neck, head = lp.sway(lp.SERPENT_IDLE["neck"], lp.SERPENT_IDLE["head"], dx)
        idle.append(qing_draw(dict(neck=neck, head=head, tongue=tg)))
    attack = []
    for dx in (0, -3, -6, -3):
        neck, head = lp.sway(lp.SERPENT_ATTACK["neck"], lp.SERPENT_ATTACK["head"], dx)
        attack.append(qing_draw(dict(lp.SERPENT_ATTACK, neck=neck, head=head)))
    down = grey(qing_draw(dict(lp.SERPENT_SLAIN)))
    slain = [lp.nudge(down, 0, dy) for dy in (-3, -1, 0, 0)]
    victory = []
    sp = [[(30, 30), (140, 40)], [(24, 50), (146, 26)], [(36, 24), (136, 60)], [(28, 44), (142, 34)]]
    for k, (dx, tg) in enumerate(((0, 1.2), (1, 0.6), (2, 1.2), (1, 0))):
        neck, head = lp.sway(lp.SERPENT_VICTORY["neck"], lp.SERPENT_VICTORY["head"], dx)
        victory.append(with_sparkles(qing_draw(dict(lp.SERPENT_VICTORY, neck=neck, head=head, tongue=tg)), sp[k]))
    return idle, attack, slain, victory


# MARK: Bi Fang, the Fire Crane: one leg, a crest of flame and a burning tail

def flame(p, base, h, w, k, col=EMBER):
    """A small licking flame rising from `base`."""
    bx, by = base
    sway = (0, 2, 0, -2)[k % 4]
    o, y = tones("f28c28"), tones(GOLD)
    p.poly([(bx - w, by), (bx - w // 2 + sway, by - h // 2), (bx + sway, by - h), (bx + w // 2 + sway, by - h // 2),
            (bx + w, by)], o["base"], o["line"])
    p.poly([(bx - w // 2, by), (bx + sway, by - h // 2), (bx + w // 2, by)], y["light"])


def bi_fang(d=0, k=0):
    p = Pen()
    red, wing, leg_t, beak = tones("c8323c"), tones("8c2533"), tones(GOLD), tones("f2c94c")
    for i, (x, y, h) in enumerate(((128, 70, 22), (138, 80, 26), (132, 92, 20))):
        flame(p, (x, y + d), h, 7, k + i)
    p.poly([(120, 66 + d), (146, 70 + d), (150, 84 + d), (144, 98 + d), (118, 92 + d)], wing["base"], wing["line"])
    beast_leg(p, (88, 100), (96, 124), (86, 146), (10, 7, 6), leg_t, 1,
              lambda q, x, y: [q.line([(x, y), (x + dx, y + 2)], leg_t["base"], 3) for dx in (-10, 8)])

    def shape(g):
        g.ell((56, 56 + d, 132, 108 + d), red["base"])
        g.poly([(64, 70 + d), (52, 46 + d), (44, 34 + d), (58, 30 + d), (66, 44 + d), (78, 64 + d)], red["base"])
        g.ell((30, 16 + d, 62, 44 + d), red["base"])
    group(p, shape, OUTLINE)
    p.d.chord((56, 56 + d, 132, 108 + d), -10, 140, fill=red["shadow"] + (255,))
    p.d.arc((62, 60 + d, 126, 100 + d), 190, 280, fill=red["light"] + (255,), width=2)
    p.poly([(76, 66 + d), (118, 62 + d), (130, 78 + d), (110, 96 + d), (80, 90 + d)], wing["base"], wing["line"])
    for i, x in enumerate((90, 102, 114)):
        p.line([(x, 70 + d), (x - 6, 90 + d)], wing["line"])
        p.px(x - 2, 76 + d, (90, 200, 230))
    p.poly([(34, 26 + d), (6, 34 + d), (34, 36 + d)], beak["base"], beak["line"])
    p.line([(10, 34 + d), (32, 32 + d)], beak["shadow"])
    p.ell((40, 22 + d, 50, 32 + d), (255, 255, 255), OUTLINE)
    p.ell((41, 25 + d, 46, 30 + d), OUTLINE)
    p.px(42, 26 + d, (255, 255, 255))
    flame(p, (48, 18 + d), 9, 5, k)
    flame(p, (56, 20 + d), 7, 4, k + 1)
    return p.finish()


def bi_fang_poses():
    idle = [bi_fang(d, k) for k, d in enumerate((0, 1, 2, 1))]
    attack, _, _ = transforms("beast", idle)
    sp = [[(20, 60), (140, 30)], [(14, 80), (146, 50)], [(26, 50), (136, 70)], [(18, 70), (142, 40)]]
    victory = [with_sparkles(lp.hop(f, -h), s, EMBER) for f, h, s in zip(idle, (0, 3, 5, 3), sp)]
    slain = [grey(topple(idle[0], a, pivot=(96, 150))) for a in (-30, -65, -90, -90)]
    return idle, attack, slain, victory


# MARK: Xue Seng, the Frost Monk (figure): frost on a bald head, a beard of icicles, a ringed staff

XUE = ("a8dcf0", "f6f1e6", "dfe8f2", "4a86d8", "5d6274", "3a4a5c")


def xue_head(p):
    k, white = tones(SKIN), tones("f6f1e6")
    p.ell((66, 14, 94, 46), k["base"], k["line"])
    p.poly([(91, 34), (93, 37), (91, 42), (87, 44)], k["shadow"])
    p.poly([(68, 22), (74, 13), (86, 12), (92, 20), (86, 18), (80, 21), (74, 18)], white["base"], white["line"])
    sheen(p, k, (68, 14, 92, 34))
    for x in (74, 86):
        p.line([(x - 3, 31), (x + 3, 31)], OUTLINE)
    p.line([(68, 27), (77, 28), (65, 33)], white["base"], 2)
    p.line([(83, 28), (92, 27), (95, 33)], white["base"], 2)
    p.poly([(72, 39), (88, 39), (90, 46), (84, 58), (80, 52), (76, 58), (70, 46)], white["base"], white["line"])
    for x, y in ((76, 58), (84, 58), (80, 53)):
        p.line([(x, y), (x, y + 4)], (150, 214, 240))
    p.line([(77, 41), (83, 41)], LIP)


def xue(d=0, k=0):
    q = shift(dict(lp.SWORD_IDLE), lp.UPPER, 0, d)
    q["front"] = ((92, 60 + d), (102, 78 + d), (114, 76 + d), False)
    p = Pen()
    figure(p, body(q), *XUE)
    beads = tones("8c5a3a")
    for i in range(7):
        a = math.radians(200 + i * 20)
        p.ell((82 + 11 * math.cos(a) - 2, 62 + d - 9 * math.sin(a) - 2, 82 + 11 * math.cos(a) + 2,
               62 + d - 9 * math.sin(a) + 2), beads["base"], beads["line"])
    arm_of(p, q["back"], XUE[0], -1)
    place_head(p, body(q), xue_head)
    wood, metal, ice = tones("6b4226"), tones("aeb4c0"), tones("9ad8f0")
    p.line([(114, 148), (114, 32 + d)], OUTLINE, 6)
    p.line([(114, 148), (114, 32 + d)], wood["base"], 3)
    p.d.ellipse((104, 14 + d, 124, 36 + d), outline=OUTLINE + (255,), width=4)
    p.d.ellipse((105, 15 + d, 123, 35 + d), outline=metal["base"] + (255,), width=2)
    for x, y in ((104, 28), (124, 28)):
        p.ell((x - 3, y + d, x + 3, y + 6 + d), metal["light"], metal["line"])
    p.poly([(114, 10 + d), (119, 18 + d), (114, 26 + d), (109, 18 + d)], ice["base"], ice["line"])
    p.px(113, 15 + d, (255, 255, 255))
    arm_of(p, q["front"], XUE[0], 1)
    out = ImageOps.mirror(p.finish())
    flakes = [(20, 30), (40, 70), (130, 20), (146, 90), (28, 110)]
    return with_sparkles(out, [(x, (y + k * 6) % 140 + 6) for x, y in flakes[: 3 + k % 3]], SNOW)


def xue_poses():
    idle = [xue(d, k) for k, d in enumerate((0, 1, 2, 1))]
    return (idle, *transforms("figure", idle))


# MARK: Withering Bamboo Elder (Boss): an old sage rotting from the heart, with a bamboo staff

def bamboo_staff(p, hand, angle, length=(92, 100)):
    """A bamboo staff held at `hand`, `angle` degrees from straight up (negative leans toward the
    Cultivator): green segments going yellow and brown with rot, dead leaves at the top."""
    a = math.radians(angle)
    ux, uy = math.sin(a), -math.cos(a)
    hx, hy = hand
    up, down = length
    top, bot = (hx + ux * up, hy + uy * up), (hx - ux * down, hy - uy * down)
    p.line([bot, top], OUTLINE, 9)
    p.line([bot, top], (184, 196, 90), 6)
    p.line([(bot[0] + 2, bot[1]), (top[0] + 2, top[1])], (140, 150, 60), 2)
    for t in range(-down + 10, up, 26):
        c = (hx + ux * t, hy + uy * t)
        n = (-uy * 5, ux * 5)
        p.line([(c[0] - n[0], c[1] - n[1]), (c[0] + n[0], c[1] + n[1])], (110, 96, 50), 3)
    rot = (hx + ux * 40, hy + uy * 40)
    p.ell((rot[0] - 3, rot[1] - 5, rot[0] + 3, rot[1] + 5), (106, 74, 90))
    leaf = tones("a8a050")
    for da, l in ((-40, 18), (20, 22), (60, 16)):
        b = math.radians(angle + da)
        tip = (top[0] + math.sin(b) * l, top[1] - math.cos(b) * l)
        mid = ((top[0] + tip[0]) / 2 - math.cos(b) * 3, (top[1] + tip[1]) / 2 - math.sin(b) * 3)
        p.poly([top, mid, tip, ((top[0] + tip[0]) / 2 + math.cos(b) * 3, (top[1] + tip[1]) / 2 + math.sin(b) * 3)],
               leaf["base"], leaf["line"])
    return top


def falling_leaves(p, k, n=4):
    leaf = tones("b8c45a")
    for i, (x, y) in enumerate(((30, 60), (190, 40), (200, 150), (20, 170), (170, 210))[:n]):
        yy = (y + k * 9 + i * 7) % 200 + 14
        tilt = (k + i) % 2 * 4 - 2
        p.poly([(x - 6, yy - tilt), (x, yy - 2), (x + 6, yy + tilt), (x, yy + 2)], leaf["base"], leaf["line"])


def elder(mood="idle", k=0):
    p = Pen(240)
    d = (0, 1, 2, 1)[k] if mood in ("idle", "slain") else 0
    robe, hem, skin, white = tones("3f7a3a"), tones("2a5a2a"), tones("e8c9a0"), tones("eeeae0")
    rot = tones("6b4a5a")
    p.poly([(112, 24 + d), (138, 34 + d), (156, 96 + d), (146, 120 + d), (124, 104 + d)], white["shadow"], white["line"])
    if mood == "attack":
        hand, ang = (62 - (0, 4, 6, 4)[k], 116), (-10, -20, -26, -16)[k]
    elif mood == "victory":
        hand, ang = (72, 118 - (0, 1, 2, 1)[k]), (6, 10, 12, 10)[k]
    else:
        hand, ang = (70, 124 + d), 0

    def shape(g):
        g.poly([(100, 66 + d), (150, 66 + d), (192, 228), (66, 228)], robe["base"])
        g.ell((92, 56 + d, 164, 110 + d), robe["base"])
    group(p, shape, OUTLINE)
    p.poly([(130, 70 + d), (150, 66 + d), (192, 228), (148, 228)], robe["shadow"])
    p.poly([(68, 216), (190, 216), (192, 228), (66, 228)], hem["base"], hem["line"])
    p.poly([(84, 116 + d), (160, 116 + d), (162, 126 + d), (84, 126 + d)], tones("8a7a3a")["base"], OUTLINE)
    for x, y in ((92, 160), (150, 180), (118, 200), (170, 150)):
        p.poly([(x, y), (x + 8, y - 6), (x + 4, y + 2)], hem["base"])
    p.ell((108, 86 + d, 132, 112 + d), rot["shadow"], rot["line"])
    p.ell((114, 92 + d, 126, 106 + d), (120, 200, 90))
    p.px(119, 96 + d, (220, 255, 200))
    for x, y, l in ((112, 108, 10), (126, 110, 16), (120, 112, 6)):
        p.line([(x, y + d), (x, y + l + d)], rot["base"], 2)
    for x, y, r in ((96, 140, 7), (140, 150, 9), (110, 176, 6), (160, 196, 8)):
        p.ell((x - r, y - r, x + r, y + r), rot["base"])
    p.ell((70, 22 + d, 116, 70 + d), skin["base"], skin["line"])
    p.poly([(110, 34 + d), (114, 44 + d), (110, 56 + d), (104, 62 + d)], skin["shadow"])
    p.poly([(70, 34 + d), (80, 18 + d), (100, 14 + d), (116, 24 + d), (118, 40 + d), (106, 28 + d), (82, 26 + d)],
           white["base"], white["line"])
    p.ell((94, 8 + d, 110, 22 + d), white["base"], white["line"])
    p.line([(92, 16 + d), (114, 10 + d)], (150, 160, 70), 3)
    for y in (46, 52):
        p.line([(96, y + d), (104, y + 1 + d)], skin["line"])
    eyes_open = mood in ("attack", "victory")
    for x in (78, 92):
        if eyes_open:
            p.poly([(x - 3, 38 + d), (x + 3, 38 + d), (x + 3, 42 + d), (x - 3, 42 + d)], (140, 230, 120))
            p.line([(x - 4, 37 + d), (x + 4, 37 + d)], OUTLINE)
        elif mood == "slain":
            p.line([(x - 3, 38 + d), (x + 3, 42 + d)], OUTLINE)
            p.line([(x - 3, 42 + d), (x + 3, 38 + d)], OUTLINE)
        else:
            p.line([(x - 3, 40 + d), (x + 3, 40 + d)], OUTLINE)
    p.line([(84, 34 + d), (70, 30 + d), (58, 38 + d)], white["base"], 3)
    p.line([(98, 34 + d), (106, 32 + d)], white["base"], 3)
    beard = [(74, 50 + d), (100, 52 + d), (102, 70 + d), (96, 100 + d), (88, 132 + d), (82, 150 + d), (78, 128 + d),
             (72, 98 + d), (68, 70 + d)]
    p.poly(beard, white["base"], white["line"])
    for x0, x1 in ((80, 82), (88, 86), (94, 90)):
        p.line([(x0, 60 + d), (x1, 120 + d)], white["shadow"])
    p.line([(80, 52 + d), (92, 52 + d)], LIP)
    top = bamboo_staff(p, hand, ang, (80, 100) if mood == "attack" else (92, 100))
    sleeve = [(112, 72 + d), (128, 96 + d), (hand[0] + 18, hand[1] + 18), (hand[0] - 2, hand[1] + 12)]
    p.poly(sleeve, robe["base"], robe["line"])
    p.poly([sleeve[1], sleeve[2], ((sleeve[1][0] + sleeve[2][0]) / 2 + 4, (sleeve[1][1] + sleeve[2][1]) / 2 + 4)],
           robe["shadow"])
    p.ell((hand[0] - 8, hand[1] - 6, hand[0] + 8, hand[1] + 8), skin["base"], skin["line"])
    if mood == "attack" and k >= 1:
        cloud = tones("8a5a9a")
        for i, (dx, dy, r) in enumerate(((-6, -4, 10), (-20, 6, 12), (-34, -6, 14), (-50, 4, 12))[: 1 + k]):
            cx, cy = max(r + 3, top[0] + dx - k * 4), max(r + 3, top[1] + dy)
            p.ell((cx - r, cy - r, cx + r, cy + r), cloud["base"] if i % 2 else (120, 180, 90), cloud["line"])
    if mood != "slain":
        falling_leaves(p, k)
    out = p.finish()
    if mood == "victory":
        out = under(out, lambda dr: dr.ellipse((40, 10, 200, 230), fill=(150, 220, 120, 60)))
        out = with_sparkles(out, [(30, 40), (200, 30), (210, 120), (24, 140)][k % 4: k % 4 + 2], (200, 255, 170))
    return out


def elder_heap():
    """The Elder slain: crumpled into a heap of robe, head bowed to the ground, beard pooled in front
    of him and his staff fallen beside him."""
    p = Pen(240)
    robe, hem, skin, white, rot = tones("3f7a3a"), tones("2a5a2a"), tones("e8c9a0"), tones("eeeae0"), tones("6b4a5a")
    p.line([(14, 226), (186, 228)], OUTLINE, 9)
    p.line([(14, 226), (186, 228)], (184, 196, 90), 6)
    for x in range(30, 186, 26):
        p.line([(x, 222), (x, 231)], (110, 96, 50), 3)

    def heap(g):
        g.poly([(76, 230), (88, 178), (124, 156), (168, 164), (200, 230)], robe["base"])
        g.ell((112, 146, 184, 196), robe["base"])
    group(p, heap, OUTLINE)
    p.poly([(150, 160), (184, 178), (200, 230), (156, 230)], robe["shadow"])
    p.poly([(76, 220), (200, 220), (200, 230), (76, 230)], hem["base"], hem["line"])
    for x, y, r in ((104, 200, 7), (150, 190, 9), (176, 214, 6), (132, 172, 6)):
        p.ell((x - r, y - r, x + r, y + r), rot["base"])
    p.poly([(124, 150), (150, 146), (168, 176), (150, 190)], white["shadow"], white["line"])
    p.poly([(40, 230), (58, 196), (98, 196), (108, 230)], white["base"], white["line"])
    for x0, x1 in ((66, 58), (78, 74), (90, 92)):
        p.line([(x0, 200), (x1, 228)], white["shadow"])
    p.ell((60, 150, 106, 198), skin["base"], skin["line"])
    p.poly([(70, 156), (90, 148), (110, 156), (112, 176), (100, 162), (78, 162)], white["base"], white["line"])
    p.ell((94, 140, 110, 154), white["base"], white["line"])
    for x in (72, 86):
        p.line([(x - 3, 176), (x + 3, 180)], OUTLINE)
        p.line([(x - 3, 180), (x + 3, 176)], OUTLINE)
    sleeve = [(120, 170), (132, 188), (96, 214), (80, 208)]
    p.poly(sleeve, robe["base"], robe["line"])
    p.ell((70, 204, 86, 218), skin["base"], skin["line"])
    return p.finish()


def elder_poses():
    idle = [elder("idle", k) for k in range(4)]
    attack = [inside(elder("attack", k), 0) for k in range(4)]
    heap = grey(elder_heap())
    slain = [lp.nudge(Image.blend(elder("slain", 0), grey(elder("slain", 0)), 0.6), 0, 3),
             lp.nudge(heap, 0, -8), lp.nudge(heap, 0, -2), heap]
    victory = [elder("victory", k) for k in range(4)]
    return idle, attack, slain, victory


# MARK: Molten Tortoise (Boss): a tortoise whose shell is a volcano

def tortoise(mood="idle", k=0):
    p = Pen(240)
    skin, legs, rock, lava = tones("a8443a"), tones("6b4226"), tones("4a3a40"), tones("f28c28")
    cool = mood == "slain"
    lit = lava if not cool else tones("8a6a5a")
    d = (0, 1, 2, 1)[k] if mood == "idle" else 0
    far = {key: tuple(int(v * 0.8) for v in val) for key, val in legs.items()}
    for x in (92, 132):
        rr(p, (x, 176, x + 28, 226), 8, far["base"])
        p.d.rounded_rectangle((x, 176, x + 28, 226), 8, outline=OUTLINE + (255,), width=1)
    tail = [(196, 180), (214, 186), (226, 182)]
    p.line(tail, OUTLINE, 10)
    p.line(tail, skin["base"], 7)
    reach = {"attack": (0, -4, -8, -4)[k], "victory": -2, "slain": 6}.get(mood, 0)
    neck_y = {"victory": 140, "slain": 196}.get(mood, 164)
    head_y = {"victory": 118, "slain": 196}.get(mood, 150 - (2 if mood == "attack" else 0))

    def shape(g):
        g.ell((40, 140, 210, 206), skin["base"])
        g.poly([(64, neck_y - 10), (60 + reach, head_y), (60 + reach, head_y + 28), (72, neck_y + 18)], skin["base"])
        g.ell((12 + reach, head_y - 10, 64 + reach, head_y + 30), skin["base"])
    group(p, shape, OUTLINE)
    hx = 12 + reach
    p.d.chord((12 + reach, head_y - 10, 64 + reach, head_y + 30), 0, 180, fill=skin["shadow"] + (255,))
    if mood == "slain":
        p.line([(hx + 14, head_y + 4), (hx + 24, head_y + 2)], OUTLINE, 2)
    else:
        p.ell((hx + 14, head_y - 2, hx + 26, head_y + 8), (247, 209, 78), OUTLINE)
        p.ell((hx + 18, head_y, hx + 23, head_y + 6), OUTLINE)
    jaw = 8 if mood in ("attack", "victory") and k % 2 else 0
    p.poly([(hx + 2, head_y + 14), (hx + 26, head_y + 16 + jaw), (hx + 4, head_y + 20 + jaw)], MOUTH_IN, OUTLINE)
    for x in (44, 150):
        rr(p, (x, 180, x + 34, 228), 10, legs["base"])
        p.d.rounded_rectangle((x, 180, x + 34, 228), 10, outline=OUTLINE + (255,), width=1)
        for tx in (x + 6, x + 16, x + 26):
            p.ell((tx - 3, 222, tx + 3, 229), tones("f6f1e6")["shadow"], OUTLINE)

    def shell(g):
        g.ell((44, 92, 206, 196), rock["base"])
        g.poly([(92, 110), (108, 50), (152, 50), (168, 110)], rock["base"])
    group(p, shell, OUTLINE)
    p.d.chord((44, 92, 206, 196), -20, 120, fill=rock["shadow"] + (255,))
    p.poly([(48, 160), (202, 160), (196, 180), (54, 180)], tones("6b5050")["base"], OUTLINE)
    for x in range(64, 196, 22):
        p.line([(x, 162), (x - 4, 178)], OUTLINE)
    glow = (0.6, 0.8, 1.0, 0.8)[k] if not cool else 0
    for pts in ([(70, 150), (86, 132), (82, 112)], [(120, 156), (126, 128), (138, 116)], [(170, 150), (162, 128),
                (176, 112)], [(100, 104), (96, 128)], [(150, 104), (156, 132)]):
        p.line(pts, OUTLINE, 5)
        p.line(pts, lit["base"] if glow < 0.9 else lit["light"], 2)
    p.ell((108, 42, 152, 60), lit["shadow"] if cool else lava["base"], OUTLINE)
    if not cool:
        p.ell((116, 46, 144, 56), tones(GOLD)["light"])
        for x, y in ((112, 60), (148, 60)):
            p.line([(x, y), (x - 2, y + 18 + k * 2)], lava["base"], 3)
    smoke = tones("8e95a3")
    if mood in ("idle", "slain"):
        for i, (x, y, r) in enumerate(((124, 30, 8), (136, 20, 10), (126, 10, 7))):
            yy = y - (k * 3 if mood == "idle" else 0)
            if yy - r > 2:
                p.ell((x - r, yy - r, x + r, yy + r), smoke["base"] if not cool else smoke["shadow"], smoke["line"])
    if mood in ("attack", "victory"):
        burst = (0, 1, 2, 1)[k] if mood == "attack" else 2
        for i in range(burst * 3):
            a = math.radians(70 + i * 15 + (0 if mood == "attack" else -20))
            l = 14 + burst * 8 + (i % 3) * 4
            x, y = 130 + math.cos(a) * l, 46 - math.sin(a) * l
            if y > 16:
                p.ell((x - 4, y - 4, x + 4, y + 4), lava["base"], OUTLINE)
        if mood == "attack" and k >= 1:
            bx, by = (60, 40), (24, 70)
            bomb = [(96, 34), bx, by][min(k, 2)] if k < 3 else (16, 110)
            p.ell((bomb[0] - 9, bomb[1] - 9, bomb[0] + 9, bomb[1] + 9), lava["base"], OUTLINE)
            p.ell((bomb[0] - 4, bomb[1] - 4, bomb[0] + 3, bomb[1] + 3), tones(GOLD)["light"])
    out = p.finish()
    if mood == "victory":
        out = lp.nudge(out, 0, -(0, 3, 5, 3)[k])
        out = with_sparkles(out, [(30, 40), (210, 50), (200, 120), (40, 100)][k % 2: k % 2 + 3], EMBER)
    return out


def tortoise_poses():
    idle = [tortoise("idle", k) for k in range(4)]
    attack = [tortoise("attack", k) for k in range(4)]
    s = tortoise("slain", 0)
    slain = [s, grey(s), grey(s), grey(s)]
    slain[0] = Image.blend(s, grey(s), 0.5)
    victory = [tortoise("victory", k) for k in range(4)]
    return idle, attack, slain, victory


# MARK: Bronze Colossus (Boss): a temple-gate guardian with a door ring on its chest

def colossus(mood="idle", k=0):
    p = Pen(240)
    bronze, lacquer, gold = tones("d9822b"), tones("8c2533"), tones(GOLD)
    dark = {key: tuple(int(v * 0.8) for v in val) for key, val in lacquer.items()}
    d = (0, 1, 2, 1)[k] if mood in ("idle", "victory") else 0
    patina = (95, 174, 154)
    raise_far = mood == "victory"

    def farm(g):
        if raise_far:
            rr(g, (168, 26 + d, 206, 100 + d), 12, dark["base"])
        else:
            rr(g, (164, 80 + d, 206, 170 + d), 12, dark["base"])
    group(p, farm, OUTLINE)

    def legs(g):
        rr(g, (80, 172, 116, 228), 8, dark["base"])
        rr(g, (128, 172, 166, 228), 8, lacquer["base"])
    group(p, legs, OUTLINE)
    for x in (78, 126):
        p.d.rounded_rectangle((x, 216, x + 42, 230), 4, fill=bronze["shadow"] + (255,), outline=OUTLINE + (255,))

    def shape(g):
        rr(g, (54, 62 + d, 182, 182 + d), 20, bronze["base"])
        rr(g, (86, 26 + d, 150, 78 + d), 12, bronze["base"])
    group(p, shape, OUTLINE)
    p.d.rounded_rectangle((56, 150 + d, 180, 180 + d), 16, fill=bronze["shadow"] + (255,))
    p.line([(58, 64 + d), (178, 64 + d)], bronze["light"], 2)
    p.line([(56, 152 + d), (180, 152 + d)], gold["base"], 5)
    for x in range(64, 178, 14):
        p.ell((x - 2, 150 + d, x + 2, 154 + d), gold["light"], gold["line"])
        p.ell((x - 2, 70 + d, x + 2, 74 + d), gold["light"], gold["line"])
    p.ell((90, 86 + d, 146, 140 + d), bronze["shadow"], bronze["line"])
    for cx in (106, 130):
        p.d.arc((cx - 8, 96 + d, cx + 8, 110 + d), 180, 360, fill=OUTLINE + (255,), width=2)
        p.ell((cx - 3, 102 + d, cx + 3, 108 + d), RED if mood != "slain" else (90, 80, 80))
    p.d.arc((100, 104 + d, 136, 128 + d), 20, 160, fill=OUTLINE + (255,), width=2)
    p.d.ellipse((104, 116 + d, 132, 146 + d), outline=OUTLINE + (255,), width=6)
    p.d.ellipse((105, 117 + d, 131, 145 + d), outline=gold["base"] + (255,), width=3)
    for x, y in ((66, 92), (168, 120), (76, 168), (160, 74), (100, 44)):
        p.ell((x - 4, y - 3 + d, x + 4, y + 3 + d), patina)
    roof = tones("2f6f5a")
    p.poly([(70, 38 + d), (118, 10 + d), (166, 38 + d), (160, 44 + d), (118, 22 + d), (76, 44 + d)], roof["base"],
           roof["line"])
    p.ell((112, 4 + d, 124, 16 + d), gold["base"], gold["line"])
    eye = (255, 220, 90) if mood != "slain" else (90, 80, 70)
    for x in (96, 126):
        p.d.rectangle((x, 46 + d, x + 14, 56 + d), fill=OUTLINE + (255,))
        p.d.rectangle((x + 1, 47 + d, x + 13, 55 + d), fill=eye + (255,))
    p.line([(100, 68 + d), (136, 66 + d)], OUTLINE, 3)
    if mood == "attack":
        shoulder = (60, 80)
        fist = [(48, 32), (36, 40), (32, 186), (40, 178)][k]
    elif mood == "victory":
        shoulder, fist = (60, 80 + d), (46, 32 + d)
    else:
        shoulder, fist = (60, 80 + d), (40, 186 + d)

    def arm(g):
        sx, sy = shoulder
        fx, fy = fist
        g.d.line([(sx, sy), (fx, fy)], fill=lacquer["base"] + (255,), width=36)
        g.ell((sx - 22, sy - 22, sx + 22, sy + 22), lacquer["base"])
        rr(g, (fx - 26, fy - 22, fx + 26, fy + 22), 10, bronze["base"])
    group(p, arm, OUTLINE)
    fx, fy = fist
    p.d.rounded_rectangle((fx - 24, fy + 4, fx + 24, fy + 20), 8, fill=bronze["shadow"] + (255,))
    for x in (fx - 14, fx - 2, fx + 10):
        p.line([(x, fy - 20), (x, fy - 8)], bronze["line"])
    p.ell((shoulder[0] - 16, shoulder[1] - 16, shoulder[0] + 16, shoulder[1] + 16), bronze["base"], bronze["line"])
    if mood == "attack" and k >= 2:
        for i, (dx, l) in enumerate(((-18, 12), (0, 20), (18, 16))):
            p.line([(fx + dx, 230), (fx + dx - l // 2, 230 - l)], (255, 230, 150), 2)
        for sx, sy in ((14, 150), (70, 140), (40, 128)):
            la.sparkle(p, sx, sy, (255, 240, 120), r=4)
    if mood == "slain":
        for pts in ([(70, 90), (84, 110), (78, 130)], [(150, 80), (160, 100)], [(120, 160), (132, 176)]):
            p.line(pts, OUTLINE, 2)
    out = p.finish()
    if mood == "victory":
        out = with_sparkles(out, [(20, 40), (220, 30), (214, 120), (30, 120)][k % 2: k % 2 + 3])
    return out


def colossus_poses():
    idle = [colossus("idle", k) for k in range(4)]
    attack = [inside(colossus("attack", k), 0) for k in range(4)]
    s = colossus("slain", 0)
    slain = [grey(topple(s, a, pivot=(166, 228), size=240, ground=BOSS_GROUND)) for a in (-20, -55, -90, -90)]
    victory = [colossus("victory", k) for k in range(4)]
    return idle, attack, slain, victory


SUBJECTS = [
    ("qing_she", "Qing She", 160, qing_poses, 1),
    ("bi_fang", "Bi Fang", 160, bi_fang_poses, 1),
    ("xue_seng", "Xue Seng", 160, xue_poses, 1),
    ("boss_bamboo_elder", "Withering Bamboo Elder", 240, elder_poses, 1),
    ("boss_molten_tortoise", "Molten Tortoise", 240, tortoise_poses, 1),
    ("boss_bronze_colossus", "Bronze Colossus", 240, colossus_poses, 1),
]


def main(out_dir):
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    all_frames = []
    for sid, name, size, fn, back in SUBJECTS:
        fr = lp.poses(fn, back)
        all_frames.append(((sid, name, size, fn, back), fr))
        lp.subject_sheet(name, size, fr).save(out / f"alternate-poses-{sid}.png")
    lp.key_sheet(all_frames).save(out / "alternate-poses-key.png")
    lp.animation(all_frames, out / "alternate-poses.gif")
    print("wrote the alternate Regions' contact sheets to", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/m38")
