"""Lantern pixel enemy batch for M38h (GDD 14y, "M37 sign-off"): the Mirror Palace, the third Region.
Ten enemies and two Bosses, the Mirror Sovereign and the Mirror Sovereign Ascendant.

Regular enemies get a hand-drawn `idle` (4 frames) and the other Poses from their Body Type's
transforms, as in M38f and M38g:
- figure (Terracotta Soldier, Inner Disciple, Core Disciple, Demonic Cultivator, Jiangshi): drawn on
  the Cultivator rig, facing right, and mirrored. `attack` lunges, `slain` falls backward in grey.
  The Jiangshi hops in place with its arms held out.
- brute (Stone Golem, Bronze Sentinel): `attack` leans into a heavy swing, `slain` topples in grey.
- demon (Blood Demon, Rakshasa): lunge, fall backward, hop with red sparkles.
- beast (Taotie): charge, roll onto its back, hop.
Bosses get every Pose hand-drawn: a floating hand mirror that throws a beam of light, cracks and
shatters when slain.

Each keeps the design it has today: a terracotta-armoured soldier with a spear; disciples in white
with a blue sash (Inner) or a gold one (Core); a Demonic Cultivator in purple with a red sash; a
Jiangshi in a blue robe with a talisman on its hat; a grey stone golem with cyan eyes and a bronze
one with red eyes; a red Blood Demon and a green Rakshasa, both horned; the Taotie, a gold beast that
is mostly mouth; a gold hand mirror; and a purple mirror with a crown and an angry face in the glass.

Enemies are drawn facing left on a 160 frame (Bosses 240) and mirrored into the sheets.

Contact sheet:  python3 tools/lantern_region3.py docs/concept-art/m38
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps

import lantern_art as la
import lantern_poses as lp
import lantern_sword as ls
from lantern_art import group
from lantern_cultivators import OUTLINE, SKIN, Pen, blush, sheen, small_eye, tones
from lantern_cultivators import MOUTH as LIP
from lantern_enemies import FANG
from lantern_poses import RED, arm_of, body, figure, place_head, shift
from lantern_region1 import GROUND, GLINT, beast_leg, grey, hoof_of, inside, lean, paw_of, toes, transforms, with_sparkles
from lantern_region2 import MOUTH_IN, bat_wing, claw_hand, demon_transforms, horn, soft_shade, under

GOLD = "f2c94c"


def rr(g, box, r, col):
    g.d.rounded_rectangle(box, r, fill=col + (255,))


# MARK: Rival Disciples (figure), drawn facing right on the Cultivator rig and mirrored

def bowl_hair(p, col, bun=False, crown=None):
    h = tones(col)
    if bun:
        p.ell((73, 1, 87, 13), h["base"], h["line"])
    p.poly([(63, 32), (63, 16), (72, 9), (88, 9), (97, 16), (97, 32), (93, 24), (66, 24)], h["base"], h["line"])
    sheen(p, h, (66, 8, 94, 22))
    if crown:
        c = tones(crown)
        p.poly([(74, 6), (78, 0), (80, 4), (82, 0), (86, 6), (86, 10), (74, 10)], c["base"], c["line"])


def face(p, iris, mood="calm", skin=SKIN):
    k = tones(skin)
    p.ell((66, 14, 94, 46), k["base"], k["line"])
    p.poly([(91, 34), (93, 37), (91, 42), (87, 44)], k["shadow"])


def inner_head(p):
    """Black hair in a topknot, a level gaze, a small smile."""
    face(p, None)
    bowl_hair(p, "2b2a33", bun=True)
    small_eye(p, 74, 32, (40, 60, 110))
    small_eye(p, 86, 32, (40, 60, 110))
    p.line([(79, 40), (83, 40)], LIP)
    blush(p)


def core_head(p):
    """Black hair with a gold hair crown, straight stern brows, a flat mouth."""
    face(p, None)
    bowl_hair(p, "2b2a33", bun=True, crown=GOLD)
    p.line([(70, 27), (77, 28)], OUTLINE, 2)
    p.line([(83, 28), (90, 27)], OUTLINE, 2)
    small_eye(p, 74, 32, (110, 80, 30))
    small_eye(p, 86, 32, (110, 80, 30))
    p.line([(78, 40), (84, 40)], LIP)


def demonic_head(p):
    """Dark, messy hair over red eyes, a smirk."""
    face(p, None)
    h = tones("3a2f4a")
    p.poly([(62, 34), (62, 16), (70, 8), (90, 8), (98, 16), (98, 34), (94, 26), (88, 30), (84, 23), (76, 29), (72, 23),
            (66, 30)], h["base"], h["line"])
    sheen(p, h, (66, 8, 94, 22))
    p.line([(70, 28), (77, 30)], OUTLINE, 2)
    p.line([(83, 30), (90, 28)], OUTLINE, 2)
    for x in (74, 86):
        p.poly([(x - 2, 31), (x + 2, 31), (x + 1, 35), (x - 1, 35)], (214, 40, 52))
        p.px(x, 32, (255, 200, 200))
    p.line([(78, 41), (82, 40), (85, 38)], LIP)


def terracotta_head(p):
    """A soldier's topknot to one side and a calm, still face."""
    face(p, None)
    bowl_hair(p, "5c3b21")
    h = tones("5c3b21")
    p.ell((84, 6, 94, 15), h["base"], h["line"])
    p.line([(85, 13), (92, 9)], tones("b0703e")["base"], 2)
    small_eye(p, 74, 32, (60, 44, 40))
    small_eye(p, 86, 32, (60, 44, 40))
    p.line([(78, 40), (83, 40)], LIP)


def disciple(robe, head, blade, d=0):
    q = shift(dict(lp.SWORD_IDLE), lp.UPPER, 0, d)
    p = Pen()
    figure(p, body(q), *robe)
    arm_of(p, q["back"], robe[0], -1)
    place_head(p, body(q), head)
    blade(p, q["front"][2])
    arm_of(p, q["front"], robe[0], 1)
    return ImageOps.mirror(p.finish())


INNER = ("f6f1e6", "4a86d8", "dfe8f2", "4a86d8", "5d6274", "3a2a20")
CORE = ("f6f1e6", "d9a63a", "fff4d6", GOLD, "6b4226", "3a2a20")
DEMONIC = ("6b3f8f", "c8323c", "2b2a33", "c8323c", "2b2a33", "1c1a22")


def red_jian(p, grip):
    ls.flying_jian(p, grip, 40, glow=0)
    gx, gy = grip
    for i in range(3):
        la.sparkle(p, gx + 12 + i * 9, gy - 14 - i * 12, (240, 80, 90), r=2)


def disciple_poses(robe, head, blade):
    idle = [disciple(robe, head, blade, d) for d in (0, 1, 2, 1)]
    return (idle, *transforms("figure", idle))


def inner_poses():
    return disciple_poses(INNER, inner_head, lambda p, g: ls.flying_jian(p, g, 40, glow=0))


def core_poses():
    return disciple_poses(CORE, core_head, lambda p, g: ls.flying_jian(p, g, 40, glow=1.0))


def demonic_poses():
    return disciple_poses(DEMONIC, demonic_head, red_jian)


# MARK: Terracotta Soldier (figure): lamellar armour and a spear

TERRA = ("b0703e", "7a4a26", "d9b48a", "d9b48a", "7a4a26", "3a2a20")


def terracotta(d=0):
    q = shift(dict(lp.SWORD_IDLE), lp.UPPER, 0, d)
    q["front"] = ((92, 60 + d), (102, 78 + d), (114, 76 + d), False)
    p = Pen()
    clay = tones("b0703e")
    figure(p, body(q), *TERRA)
    p.poly([(67, 58 + d), (97, 58 + d), (95, 86 + d), (69, 86 + d)], clay["base"], clay["line"])
    for y in range(64, 86, 6):
        p.line([(68, y + d), (96, y + d)], clay["line"])
        for x in range(71, 95, 6):
            p.px(x, y + 3 + d, clay["light"])
    p.line([(68, 59 + d), (96, 59 + d)], clay["light"])
    arm_of(p, q["back"], TERRA[0], -1)
    place_head(p, body(q), terracotta_head)
    wood, steel = tones("6b4226"), tones("aeb4c0")
    p.line([(114, 148), (114, 30 + d)], OUTLINE, 6)
    p.line([(114, 148), (114, 30 + d)], wood["base"], 3)
    ls.spearhead(p, (114, 32 + d), (114, 12 + d), 12, steel)
    p.poly([(110, 34 + d), (118, 34 + d), (120, 44 + d), (114, 40 + d), (108, 44 + d)], RED, OUTLINE)
    arm_of(p, q["front"], TERRA[0], 1)
    return ImageOps.mirror(p.finish())


def terracotta_poses():
    idle = [terracotta(d) for d in (0, 1, 2, 1)]
    return (idle, *transforms("figure", idle))


# MARK: Jiangshi (figure): the hopping corpse, arms held out stiff

def jiangshi_head(p):
    """Pale green skin, a black official's hat with a red knob, and a yellow talisman down the face."""
    face(p, None, skin="b8d4a0")
    hat = tones("2b2a33")
    p.poly([(62, 26), (62, 14), (70, 6), (90, 6), (98, 14), (98, 26)], hat["base"], hat["line"])
    p.poly([(58, 24), (102, 24), (102, 29), (58, 29)], hat["shadow"], hat["line"])
    p.ell((77, 2, 83, 8), RED, OUTLINE)
    for x in (73, 87):
        p.line([(x - 3, 34), (x + 3, 34)], OUTLINE, 2)
    p.line([(76, 41), (84, 41)], OUTLINE)
    paper = tones("f2d36b")
    p.poly([(76, 26), (86, 26), (87, 46), (81, 44), (75, 46)], paper["base"], paper["line"])
    p.line([(81, 29), (79, 33), (83, 36), (79, 40)], RED, 1)


JIANG = ("2f4f9a", GOLD, "5d6274", GOLD, "2b2a33", "1c1a22")


def jiangshi(lift=0):
    q = dict(lp.SWORD_IDLE)
    q["back"] = ((72, 60), (94, 60), (114, 63), True)
    q["front"] = ((92, 60), (114, 62), (134, 65), True)
    p = Pen()
    figure(p, body(q), *JIANG, skirt=True)
    gold = tones(GOLD)
    p.line([(72, 74), (92, 74)], gold["light"], 1)
    arm_of(p, q["back"], JIANG[0], -1, cuff=14)
    place_head(p, body(q), jiangshi_head)
    arm_of(p, q["front"], JIANG[0], 1, cuff=14)
    for x, y in ((114, 63), (134, 65)):
        p.d.arc((x - 6, y - 2, x + 6, y + 8), 20, 160, fill=tones("b8d4a0")["line"] + (255,))
    return lp.hop(ImageOps.mirror(p.finish()), -lift)


def jiangshi_poses():
    idle = [jiangshi(h) for h in (0, 3, 6, 3)]
    attack, slain, _ = transforms("figure", idle)
    sp = [[(30, 40), (128, 30)], [(24, 60), (134, 44)], [(36, 30), (122, 56)], [(28, 50), (130, 36)]]
    victory = [with_sparkles(f, s) for f, s in zip(idle, sp)]  # it already hops
    return idle, attack, slain, victory


# MARK: Golems (brute)

def golem(stone, eye, k=0, d=0, bronze=False):
    p = Pen()
    t = tones(stone)
    far = tones(stone)
    dark = {key: tuple(int(v * 0.8) for v in val) for key, val in far.items()}

    def farm(g):
        rr(g, (110, 58 + d, 142, 118 + d), 10, dark["base"])
    group(p, farm, OUTLINE)

    def legs(g):
        rr(g, (54, 112, 80, 148), 6, dark["base"])
        rr(g, (88, 112, 114, 148), 6, t["base"])
    group(p, legs, OUTLINE)
    p.line([(90, 144), (112, 144)], t["shadow"], 3)

    def shape(g):
        rr(g, (38, 42 + d, 124, 122 + d), 14, t["base"])
        rr(g, (58, 14 + d, 104, 52 + d), 10, t["base"])
    group(p, shape, OUTLINE)
    p.d.rounded_rectangle((40, 96 + d, 122, 120 + d), 12, fill=t["shadow"] + (255,))
    p.line([(42, 44 + d), (120, 44 + d)], t["light"], 2)
    p.line([(60, 16 + d), (102, 16 + d)], t["light"], 2)
    p.d.rounded_rectangle((62, 38 + d, 100, 50 + d), 4, fill=t["shadow"] + (255,))
    if bronze:
        gold, patina = tones(GOLD), (95, 174, 154)
        p.line([(40, 92 + d), (122, 92 + d)], gold["base"], 4)
        for x in range(46, 122, 12):
            p.ell((x - 2, 90 + d, x + 2, 94 + d), gold["light"], gold["line"])
        for cx in (66, 94):
            p.d.arc((cx - 10, 58 + d, cx + 10, 78 + d), 0, 300, fill=t["line"] + (255,), width=2)
            p.d.arc((cx - 5, 63 + d, cx + 5, 73 + d), 180, 480, fill=t["line"] + (255,), width=2)
        for x, y in ((50, 60), (108, 104), (72, 112), (98, 24), (118, 70)):
            p.ell((x - 3, y - 2 + d, x + 3, y + 2 + d), patina)
    else:
        moss = tones("6aa84f")
        for pts in ([(42, 52), (48, 46), (60, 44), (70, 46), (62, 50), (52, 52), (46, 56)],
                    [(92, 44), (108, 44), (118, 48), (110, 52), (100, 50)]):
            p.poly([(x, y + d) for x, y in pts], moss["base"], moss["line"])
        for pts in ([(96, 60), (90, 70), (94, 78), (88, 88)], [(52, 70), (58, 78), (54, 84)],
                    [(66, 20), (70, 28), (68, 32)]):
            p.line([(x, y + d) for x, y in pts], t["line"], 2)
        glyph = [(74, 64), (86, 64), (80, 64), (80, 84), (72, 76), (88, 76)]
        p.line([(x, y + d) for x, y in glyph[:2]], eye, 2)
        p.line([(x, y + d) for x, y in glyph[2:4]], eye, 2)
        p.line([(x, y + d) for x, y in glyph[4:]], eye, 2)

    def arm(g):
        rr(g, (16, 54 + d, 50, 116 + d), 10, t["base"])
        rr(g, (12, 104 + d, 52, 134 + d), 10, t["base"])
    group(p, arm, OUTLINE)
    p.d.rounded_rectangle((14, 116 + d, 50, 132 + d), 8, fill=t["shadow"] + (255,))
    for x in (22, 32, 42):
        p.line([(x, 106 + d), (x, 114 + d)], t["line"])
    p.line([(18, 56 + d), (48, 56 + d)], t["light"], 2)
    if bronze:
        for y in (64, 84):
            p.ell((30, y + d, 36, y + 6 + d), tones(GOLD)["base"], OUTLINE)
    else:
        p.line([(26, 70 + d), (32, 80 + d), (28, 90 + d)], t["line"], 2)
    for x in (66, 86):
        p.d.rectangle((x, 26 + d, x + 9, 33 + d), fill=OUTLINE + (255,))
        p.d.rectangle((x + 1, 27 + d, x + 8, 32 + d), fill=eye + (255,))
        p.px(x + 2, 28 + d, (255, 255, 255))
    out = p.finish()
    glow_a = (50, 80, 110, 80)[k]
    return under(out, lambda dr: [dr.ellipse((x - 8, 20 + d, x + 17, 40 + d), fill=eye + (glow_a,))
                                  for x in (66, 86)])


def topple(img, angle, pivot=(118, 150), size=160, margin=2):
    """Tip a facing-left figure backward (away from the Cultivator) about its back heel, keeping the heel
    in place but never past the frame's edge, standing on the ground."""
    pad = size // 2
    big = Image.new("RGBA", (size + 2 * pad, size + 2 * pad), (0, 0, 0, 0))
    big.alpha_composite(img, (pad, pad))
    big = big.rotate(angle, Image.NEAREST, center=(pivot[0] + pad, pivot[1] + pad))
    x0, y0, x1, y1 = big.getbbox()
    dx = min(max(pad, x0 - margin), x1 + margin - size)
    dy = y1 - GROUND
    return big.crop((dx, dy, dx + size, dy + size))


def brute_poses(idle):
    attack, _, victory = transforms("brute", idle)
    slain = [grey(topple(idle[0], a)) for a in (-30, -65, -90, -90)]
    slain[3] = lp.nudge(slain[3], 0, 1)
    return attack, slain, victory


def stone_poses():
    idle = [golem("8e95a3", (110, 220, 245), k, d) for k, d in enumerate((0, 1, 2, 1))]
    return (idle, *brute_poses(idle))


def bronze_poses():
    idle = [golem("c4932c", (232, 64, 52), k, d, bronze=True) for k, d in enumerate((0, 1, 2, 1))]
    return (idle, *brute_poses(idle))


# MARK: Demons

def blood_demon(d=0, k=0):
    """A hulking red demon with curved gold horns, a spined back and claws that drip blood."""
    p = Pen()
    red, gold = tones("a8202c"), tones(GOLD)
    far = tones("861a24")
    blood = (200, 24, 40)
    for x, y in ((112, 64), (120, 78), (124, 94)):
        p.poly([(x - 6, y + 6 + d), (x + 10, y - 6 + d), (x + 4, y + 10 + d)], far["base"], OUTLINE)
    beast_leg(p, (96, 112), (106, 130), (100, 146), (24, 17, 14), far, 1, hoof_of(tones("2b2a33")["base"], 16))
    reach = (0, -2, -4, -2)[k]
    beast_leg(p, (106, 62 + d), (124, 84 + d), (120, 104 + d + reach), (18, 14, 12), far, 1, claw_hand(far["base"]))

    def shape(g):
        g.ell((48, 50 + d, 122, 124 + d), red["base"])
        g.ell((50, 20 + d, 100, 70 + d), red["base"])
    group(p, shape, OUTLINE)
    soft_shade(p, (48, 50 + d, 122, 124 + d), red)
    p.d.chord((50, 20 + d, 100, 70 + d), -10, 80, fill=red["shadow"] + (255,))
    for y in (76, 88, 100):
        p.d.arc((60, y - 8 + d, 86, y + 8 + d), 20, 160, fill=red["line"] + (255,), width=1)
    horn(p, (58, 30 + d), (40, 28 + d), (42, 14 + d), gold, 10)
    horn(p, (90, 26 + d), (106, 22 + d), (104, 12 + d), gold, 10)
    p.line([(56, 38 + d), (70, 42 + d)], OUTLINE, 3)
    p.line([(74, 42 + d), (86, 38 + d)], OUTLINE, 3)
    for x in (58, 74):
        p.ell((x, 42 + d, x + 10, 50 + d), (247, 209, 78), OUTLINE)
        p.px(x + 3, 46 + d, OUTLINE)
    p.poly([(54, 54 + d), (90, 52 + d), (86, 64 + d), (58, 64 + d)], MOUTH_IN, OUTLINE)
    for x in (58, 66, 74, 82):
        p.poly([(x, 54 + d), (x + 4, 54 + d), (x + 2, 60 + d)], FANG, OUTLINE)
    beast_leg(p, (72, 116 + d), (64, 132), (66, 146), (26, 18, 15), red, 1, hoof_of(tones("2b2a33")["base"], 18),
              cut=124)
    hand = (30, 78 + d + reach)
    beast_leg(p, (62, 66 + d), (40, 94 + d), hand, (20, 15, 12), red, -1, claw_hand(red["base"]))
    for a in (-0.9, -0.3, 0.3):
        p.line([hand, (hand[0] - 8 * math.cos(a), hand[1] + 8 * math.sin(a) - 2)], FANG, 2)
    for i, (x, y) in enumerate(((28, 88), (34, 92))):
        drop = (k + i) % 4 * 4
        p.ell((x - 2, y + drop + d, x + 2, y + 5 + drop + d), blood, OUTLINE)
    return p.finish()


def blood_poses():
    idle = [blood_demon(d, k) for k, d in enumerate((0, 1, 2, 1))]
    return (idle, *demon_transforms(idle))


def rakshasa(d=0, k=0):
    """A green demon with white horns, a black mane, tusks, small wings and gold armlets."""
    p = Pen()
    green, gold, horn_t = tones("3f9a4a"), tones(GOLD), tones("f6f1e6")
    far, mane, wing = tones("317a3a"), tones("2b2a33"), tones("24603a")
    flap = (0, -3, -5, -3)[k]
    bat_wing(p, (104, 64 + d), [(124, 40), (140, 46), (144, 64)], wing, flap)
    beast_leg(p, (96, 112), (106, 130), (102, 146), (22, 16, 14), far, 1, hoof_of(tones("2b2a33")["base"], 16))
    beast_leg(p, (104, 64 + d), (118, 90 + d), (110, 110 + d), (16, 12, 11), far, 1, claw_hand(far["base"]))
    p.poly([(92, 18 + d), (112, 30 + d), (118, 52 + d), (108, 70 + d), (98, 62 + d)], mane["base"], mane["line"])

    def shape(g):
        g.ell((50, 54 + d, 118, 124 + d), green["base"])
        g.ell((52, 20 + d, 102, 70 + d), green["base"])
    group(p, shape, OUTLINE)
    soft_shade(p, (50, 54 + d, 118, 124 + d), green)
    p.d.chord((52, 20 + d, 102, 70 + d), -10, 80, fill=green["shadow"] + (255,))
    p.ell((62, 84 + d, 96, 118 + d), green["light"])
    p.poly([(72, 18 + d), (98, 16 + d), (106, 28 + d), (96, 26 + d), (88, 30 + d), (82, 24 + d)], mane["base"],
           mane["line"])
    horn(p, (62, 28 + d), (52, 20 + d), (54, 13 + d), horn_t, 8)
    horn(p, (90, 24 + d), (100, 18 + d), (98, 12 + d), horn_t, 8)
    for x in (58, 74):
        p.ell((x, 38 + d, x + 10, 47 + d), (247, 209, 78), OUTLINE)
        p.line([(x + 3, 39 + d), (x + 3, 46 + d)], OUTLINE, 2)
    p.line([(56, 34 + d), (68, 38 + d)], OUTLINE, 2)
    p.line([(76, 38 + d), (86, 34 + d)], OUTLINE, 2)
    p.poly([(58, 54 + d), (86, 54 + d), (82, 62 + d), (62, 62 + d)], MOUTH_IN, OUTLINE)
    for x in (58, 82):
        p.poly([(x, 58 + d), (x + 5, 58 + d), (x + 2, 46 + d)], FANG, OUTLINE)
    p.d.arc((56, 62 + d, 96, 82 + d), 20, 160, fill=gold["base"] + (255,), width=3)
    p.ell((74, 76 + d, 80, 82 + d), RED, OUTLINE)
    beast_leg(p, (72, 116 + d), (64, 132), (66, 146), (22, 16, 14), green, 1, hoof_of(tones("2b2a33")["base"], 17),
              cut=124)
    hand = (34, 74 + d + flap // 2)
    beast_leg(p, (62, 70 + d), (42, 96 + d), hand, (18, 14, 12), green, -1, claw_hand(green["base"]))
    p.line([(46, 88 + d), (54, 94 + d)], gold["base"], 3)
    for a in (-0.7, 0, 0.7):
        p.line([hand, (hand[0] - 7 * math.cos(a), hand[1] - 7 * math.sin(a) - 1)], OUTLINE, 2)
    return p.finish()


def rakshasa_poses():
    idle = [rakshasa(d, k) for k, d in enumerate((0, 1, 2, 1))]
    return (idle, *demon_transforms(idle))


# MARK: Taotie (beast): the devourer, a bronze-gold beast that is mostly mouth

def taotie(d=0, k=0):
    p = Pen()
    gold, far = tones("d9a63a"), tones("b0842c")
    beast_leg(p, (122, 102), (134, 122), (130, 144), (20, 15, 13), far, 1, paw_of(far, 16))
    beast_leg(p, (94, 106), (88, 126), (90, 144), (20, 15, 13), far, 1, paw_of(far, 16))
    tail = [(136, 82 + d), (144, 72 + d), (142, 60 + d)]
    p.line(tail, OUTLINE, 8)
    p.line(tail, gold["base"], 5)
    # The near legs go behind the head, so they never cover the teeth.
    beast_leg(p, (40, 110 + d), (34, 128), (34, 144), (24, 18, 15), gold, -1, paw_of(gold, 20))
    toes(p, 34, 20, gold["line"])
    beast_leg(p, (80, 110 + d), (72, 128), (74, 144), (24, 18, 15), gold, 1, paw_of(gold, 20))
    toes(p, 74, 20, gold["line"])

    def shape(g):
        g.ell((76, 56 + d, 146, 118 + d), gold["base"])
        rr(g, (14, 30 + d, 104, 122 + d), 26, gold["base"])
    group(p, shape, OUTLINE)
    p.d.chord((76, 56 + d, 146, 118 + d), -30, 110, fill=gold["shadow"] + (255,))
    for cx, cy in ((116, 76), (130, 96)):
        p.d.arc((cx - 8, cy - 8 + d, cx + 8, cy + 8 + d), 0, 300, fill=gold["line"] + (255,), width=2)
        p.d.arc((cx - 3, cy - 3 + d, cx + 3, cy + 3 + d), 180, 480, fill=gold["line"] + (255,), width=1)
    p.line([(18, 34 + d), (98, 34 + d)], gold["light"], 2)
    for sgn, base in ((-1, (30, 38)), (1, (82, 36))):
        bx, by = base
        pts = ls.curve((bx, by + d), (bx + sgn * 20, by - 18 + d), (bx + sgn * 6, by - 22 + d), 8)
        for i, (a, b) in enumerate(zip(pts, pts[1:])):
            p.line([a, b], OUTLINE, 12 - i)
        for i, (a, b) in enumerate(zip(pts, pts[1:])):
            p.line([a, b], (tones("8c6a3a")["base"] if i % 2 else tones("a8844a")["base"]), 9 - i)
    for x in (26, 70):
        p.line([(x - 2, 46 + d), (x + 20, 50 + d)], OUTLINE, 4)
        p.ell((x, 50 + d, x + 16, 62 + d), (247, 209, 78), OUTLINE)
        p.ell((x + 5, 52 + d, x + 11, 60 + d), RED, OUTLINE)
        p.px(x + 7, 54 + d, (255, 230, 220))
    for cx in (34, 78):
        p.d.arc((cx - 14, 62 + d, cx + 14, 80 + d), 200, 340, fill=gold["line"] + (255,), width=2)
    gape = (0, 2, 4, 2)[k]
    top, bot = 74 + d, 112 + d + gape
    p.d.rounded_rectangle((20, top, 98, bot), 10, fill=MOUTH_IN + (255,), outline=OUTLINE + (255,), width=2)
    p.d.rounded_rectangle((28, top + 14, 90, bot - 8), 8, fill=(140, 37, 51, 255))
    for x in range(24, 96, 9):
        p.poly([(x, top + 1), (x + 7, top + 1), (x + 3, top + 10)], FANG, OUTLINE)
        p.poly([(x + 4, bot - 1), (x + 11, bot - 1), (x + 7, bot - 9)], FANG, OUTLINE)
    p.poly([(16, 116 + d), (40, 116 + d), (36, 126 + d)], gold["shadow"], OUTLINE)
    return p.finish()


def taotie_poses():
    idle = [taotie(d, k) for k, d in enumerate((0, 1, 2, 1))]
    return (idle, *transforms("beast", idle))


# MARK: Mirror Sovereign and the Ascendant (Bosses): a floating hand mirror

C = (120, 98)
GLASS = (64, 30, 176, 166)


def over(img, draw):
    """Paint `draw(d)` on a clear layer and lay it over `img`, so see-through light blends properly."""
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    draw(ImageDraw.Draw(layer))
    return Image.alpha_composite(img, layer)


BREAK = [(0, 0), (240, 0), (240, 104), (172, 96), (156, 112), (138, 92), (122, 108), (104, 90), (88, 110), (70, 94),
         (0, 104)]


def glass_art(face, mood, k, flash, cracks):
    """The glass's contents on their own layer, clipped to the oval."""
    W = 240
    g = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(g)
    if face:
        base, light = tones("f08cb0"), (255, 214, 230)
    else:
        base, light = tones("8fd8f0"), (230, 250, 255)
    d.ellipse(GLASS, fill=base["base"] + (255,))
    d.ellipse((GLASS[0] + 16, GLASS[1] + 70, GLASS[2] + 30, GLASS[3] + 40), fill=base["shadow"] + (255,))
    if not face:
        d.polygon([(64, 140), (96, 100), (116, 120), (140, 88), (176, 136), (176, 170), (64, 170)],
                  fill=(200, 236, 248, 255))
        d.polygon([(132, 98), (140, 88), (148, 98), (142, 96)], fill=(255, 255, 255, 255))
        d.polygon([(90, 108), (96, 100), (102, 106)], fill=(255, 255, 255, 255))
    off = (-40, -10, 20, 50)[k] if mood in ("idle", "afflicted") else 10
    g = over(g, lambda o: (o.polygon([(70 + off, 170), (100 + off, 30), (116 + off, 30), (86 + off, 170)],
                                     fill=light + (170,)),
                           o.polygon([(94 + off, 170), (124 + off, 30), (130 + off, 30), (100 + off, 170)],
                                     fill=light + (120,))))
    d = ImageDraw.Draw(g)
    if face:
        angry = mood != "victory"
        for x, sgn in ((96, 1), (144, -1)):
            if angry:
                d.polygon([(x - 14, 82 - sgn * 4), (x + 14, 82 + sgn * 6), (x + 12, 96), (x - 12, 96)],
                          fill=(255, 250, 250, 255), outline=OUTLINE + (255,))
                d.line([(x - 16, 78 - sgn * 6), (x + 16, 80 + sgn * 6)], fill=OUTLINE + (255,), width=4)
                d.ellipse((x - 4, 86, x + 4, 94), fill=(200, 30, 50, 255))
            else:
                d.arc((x - 12, 80, x + 12, 100), 200, 340, fill=OUTLINE + (255,), width=4)
        if mood == "victory":
            d.chord((96, 112, 144, 146), 0, 180, fill=MOUTH_IN + (255,), outline=OUTLINE + (255,))
        elif mood == "attack":
            d.ellipse((108, 114, 132, 140), fill=MOUTH_IN + (255,), outline=OUTLINE + (255,), width=2)
        else:
            d.arc((100, 118, 140, 146), 200, 340, fill=OUTLINE + (255,), width=4)
            for x in (110, 128):
                d.polygon([(x, 121), (x + 4, 121), (x + 2, 127)], fill=FANG + (255,))
    if flash:
        g = over(g, lambda o: o.ellipse(GLASS, fill=(255, 255, 255, int(255 * flash))))
        d = ImageDraw.Draw(g)
    for pts in cracks:
        d.line(pts, fill=OUTLINE + (255,), width=2)
        d.line([(x + 1, y + 1) for x, y in pts], fill=(255, 255, 255, 200), width=1)
    mask = Image.new("L", (W, W), 0)
    ImageDraw.Draw(mask).ellipse(GLASS, fill=255)
    out = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    out.paste(g, (0, 0), mask)
    return out


CRACKS = [[(120, 98), (100, 70), (92, 44)], [(120, 98), (150, 80), (170, 70)], [(120, 98), (112, 130), (96, 160)],
          [(120, 98), (144, 128), (160, 150)], [(100, 70), (78, 80)], [(112, 130), (130, 150)], [(150, 80), (154, 56)]]


def mirror(frame_col, face, mood, k, crowned=False, flash=0.0, cracks=(), shards=False):
    p = Pen(240)
    fr, gold = tones(frame_col), tones(GOLD)
    trim = gold if face else tones("fff0b0")

    def handle(g):
        rr(g, (108, 160, 132, 214), 8, fr["base"])
        g.ell((100, 206, 140, 230), fr["base"])
        g.ell((52, 22, 188, 174), fr["base"])
        for cx in (46, 194):
            g.ell((cx - 12, 86, cx + 12, 110), fr["base"])
        g.poly([(104, 26), (120, 4), (136, 26)], fr["base"])
    group(p, handle, OUTLINE)
    p.d.ellipse((52, 22, 188, 174), outline=fr["shadow"] + (255,), width=4)
    p.d.arc((54, 24, 186, 172), 190, 290, fill=fr["light"] + (255,), width=3)
    p.d.ellipse((58, 26, 182, 170), outline=trim["base"] + (255,), width=2)
    p.d.rounded_rectangle((110, 162, 130, 212), 6, fill=fr["shadow"] + (255,))
    for y in (170, 190):
        p.line([(110, y), (130, y)], trim["base"], 3)
    p.ell((106, 210, 134, 226), fr["light"], fr["line"])
    p.ell((114, 214, 126, 222), RED if face else (110, 220, 245), OUTLINE)
    for cx in (46, 194):
        p.ell((cx - 7, 91, cx + 7, 105), RED if face else (110, 220, 245), OUTLINE)
    p.ell((114, 12, 126, 24), RED if face else (110, 220, 245), OUTLINE)
    if crowned:
        p.poly([(94, 20), (100, 4), (110, 14), (120, 3), (130, 14), (140, 4), (146, 20), (146, 28), (94, 28)],
               gold["base"], gold["line"])
        p.line([(96, 24), (144, 24)], gold["light"], 2)
        for x in (108, 120, 132):
            p.ell((x - 3, 20, x + 3, 26), RED, OUTLINE)
    p.ell(GLASS, (40, 36, 60), OUTLINE)
    if shards:
        top = Image.new("L", (240, 240), 0)
        ImageDraw.Draw(top).polygon(BREAK, fill=255)
        glass = glass_art(face, mood, k, flash, cracks)
        clear = Image.new("RGBA", glass.size, (0, 0, 0, 0))
        p.img.alpha_composite(Image.composite(glass, clear, top))
        p.line(BREAK[3:-1], OUTLINE, 2)
    else:
        p.img.alpha_composite(glass_art(face, mood, k, flash, cracks))
    p.d.ellipse(GLASS, outline=OUTLINE + (255,), width=2)
    return p.finish()


SPARKS = [[(30, 40), (210, 60), (200, 150)], [(24, 70), (214, 36), (40, 150)], [(36, 30), (206, 100), (30, 120)],
          [(28, 56), (216, 48), (210, 130)]]


def sovereign_poses(frame_col, face, crowned):
    def m(mood, k, **kw):
        return mirror(frame_col, face, mood, k, crowned, **kw)

    idle = [lp.nudge(m("idle", k), 0, 2 + dy) for k, dy in enumerate((0, -2, -3, -2))]
    beam_col = (255, 200, 220) if face else (200, 245, 255)
    attack = []
    for k, (ang, flash, beam) in enumerate(((-6, 0.3, 0), (-12, 0.8, 1.0), (-12, 0.6, 1.0), (-8, 0.2, 0.4))):
        f = lean(lp.nudge(m("attack", k, flash=flash), 0, 4), -ang, C)
        if beam:
            b = Image.new("RGBA", f.size, (0, 0, 0, 0))
            bd = ImageDraw.Draw(b)
            a = int(200 * beam)
            bd.polygon([(110, 70), (4, 50 + k * 4), (4, 150 - k * 4), (110, 128)], fill=beam_col + (int(a * 0.7),))
            bd.polygon([(110, 88), (4, 86), (4, 112), (110, 108)], fill=(255, 255, 255, min(255, a + 40)))
            f = Image.alpha_composite(f, b)  # the beam leaves the glass in front of the mirror
        attack.append(inside(f, -6 - k * 2))
    slain = []
    for k in range(4):
        cr = CRACKS[: (3, 5, 7, 7)[k]]
        f = m("slain", 0, cracks=cr, shards=k >= 2)
        if k >= 2:
            sh = ImageDraw.Draw(f)
            for i, (x, y) in enumerate(((84, 150), (120, 168), (150, 156), (100, 190), (140, 196))[: 3 + k - 2]):
                y2 = y + (k - 2) * 14
                sh.polygon([(x, y2), (x + 10, y2 + 4), (x + 4, y2 + 12)],
                           fill=tones("8fd8f0" if not face else "f08cb0")["base"] + (255,), outline=OUTLINE + (255,))
        f = grey(f) if k >= 1 else f
        slain.append(lp.nudge(lean(f, -(0, 4, 8, 12)[k], (120, 220)), -(0, 0, 6, 10)[k], 4))
    victory = []
    for k, dy in enumerate((0, -2, -4, -2)):
        f = lp.nudge(m("victory", k), 0, 4 + dy)
        f = under(f, lambda dr, k=k: dr.ellipse((40, 18 + dy - k, 200, 182 + dy + k),
                                                fill=((255, 180, 210) if face else (200, 245, 255)) + (110,)))
        victory.append(with_sparkles(f, SPARKS[k], (255, 240, 180)))
    return idle, attack, slain, victory


def sovereign():
    return sovereign_poses("d9a63a", False, False)


def ascendant():
    return sovereign_poses("6b3f8f", True, True)


SUBJECTS = [
    ("terracotta_soldier", "Terracotta Soldier", 160, terracotta_poses, 1),
    ("blood_demon", "Blood Demon", 160, blood_poses, 1),
    ("jiangshi", "Jiangshi", 160, jiangshi_poses, 1),
    ("inner_disciple", "Inner Disciple", 160, inner_poses, 1),
    ("bronze_sentinel", "Bronze Sentinel", 160, bronze_poses, 1),
    ("core_disciple", "Core Disciple", 160, core_poses, 1),
    ("stone_golem", "Stone Golem", 160, stone_poses, 1),
    ("rakshasa", "Rakshasa", 160, rakshasa_poses, 1),
    ("demonic_cultivator", "Demonic Cultivator", 160, demonic_poses, 1),
    ("taotie", "Taotie", 160, taotie_poses, 1),
    ("boss_mirror_sovereign", "Mirror Sovereign", 240, sovereign, 1),
    ("boss_endless_mirror", "Mirror Sovereign Ascendant", 240, ascendant, 1),
]


def main(out_dir):
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    all_frames = []
    for sid, name, size, fn, back in SUBJECTS:
        fr = lp.poses(fn, back)
        all_frames.append(((sid, name, size, fn, back), fr))
        lp.subject_sheet(name, size, fr).save(out / f"region3-poses-{sid}.png")
    lp.key_sheet(all_frames).save(out / "region3-poses-key.png")
    lp.animation(all_frames, out / "region3-poses.gif")
    print("wrote the Mirror Palace contact sheets to", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/m38")
