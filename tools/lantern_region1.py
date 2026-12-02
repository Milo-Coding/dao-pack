"""Lantern pixel enemy batch for M38f (GDD 14y, "M37 sign-off"): the Thunder Peak Foothills, the first
Region. The Fang Wolf came in M38a; this batch draws the rest of the Region's enemies and its two
Bosses.

Regular enemies get a hand-drawn `idle` (4 frames of breathing) and the other Poses from their Body
Type's transforms, like the old sprites:
- beast (Wild Boar, Kui, Nian): `attack` charges forward and dips the head, `slain` rolls onto its
  back in grey, `victory` hops with sparkles.
- brute (Iron-Back Ape): `attack` leans into a heavy swing, `slain` rears up and tips over backward onto
  its iron back in grey.
- figure (Outer Disciple): `attack` lunges, `slain` falls backward in grey.
Bosses get every Pose hand-drawn: the Lesser and Greater Heavenly Tribulation, storm clouds with
eyes that throw lightning.

Each keeps the design it has today: a brown boar with a white tusk and red eye; Kui, a purple
one-legged thunder ox with silver horns, a drum on its flank and a lightning tail; a grey ape with
an iron back and a brown face; a young disciple in grey with a sword; Nian, a red horned beast with
a gold mane; a grey storm cloud with a gold bolt; and a purple storm cloud with a gold crown and a
blue bolt.

Enemies are drawn facing left on a 160 frame (Bosses 240) and mirrored into the sheets.

Contact sheet:  python3 tools/lantern_region1.py docs/concept-art/m38
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps

import lantern_poses as lp
import lantern_sword as ls
from lantern_art import group, leg
from lantern_cultivators import OUTLINE, SKIN, Pen, blush, sheen, small_eye, tones
from lantern_cultivators import MOUTH as LIP
from lantern_enemies import FANG, EYE_GOLD, part
from lantern_poses import RED, XPen, arm_of, body, figure, place_head, shift, with_, xf

GLINT = (255, 252, 236)
GROUND = 150


# MARK: Body Type transforms (on finished frames, facing left)

def ground(img, y=GROUND):
    bb = img.getbbox()
    return lp.nudge(img, 0, y - bb[3]) if bb else img


def inside(img, dx, margin=2):
    """Nudge by dx, but never past the frame's edge: a lunge stops where the snout would be cut off."""
    bb = img.getbbox()
    if bb:
        dx = max(dx, margin - bb[0]) if dx < 0 else min(dx, img.width - margin - bb[2])
        return lp.nudge(img, dx, min(0, img.height - margin - bb[3]))
    return img


def centre(img, size):
    bb = img.getbbox()
    return lp.nudge(img, size // 2 - (bb[0] + bb[2]) // 2) if bb else img


def grey(img):
    """The slain grey: mostly desaturated and a little darker, alpha kept."""
    g = ImageOps.grayscale(img.convert("RGB")).convert("RGB")
    out = Image.blend(img.convert("RGB"), g, 0.75)
    out = Image.eval(out, lambda v: int(v * 0.8)).convert("RGBA")
    out.putalpha(img.getchannel("A"))
    return out


def lean(img, angle, pivot):
    return img.rotate(angle, Image.NEAREST, center=pivot)


def with_sparkles(img, pts, col=(255, 240, 180)):
    out = img.copy()
    d = ImageDraw.Draw(out)
    for x, y in pts:
        d.line([(x - 3, y), (x + 3, y)], fill=col + (255,))
        d.line([(x, y - 3), (x, y + 3)], fill=col + (255,))
    return out


def topple(img, angle, pivot=(118, 150), size=160, margin=2, ground=GROUND):
    """Tip a facing-left brute backward (away from the Cultivator) about its back heel, so it lands on its
    back: the heel stays put but never past the frame's edge, and it stands on the ground."""
    pad = size // 2
    big = Image.new("RGBA", (size + 2 * pad, size + 2 * pad), (0, 0, 0, 0))
    big.alpha_composite(img, (pad, pad))
    big = big.rotate(angle, Image.NEAREST, center=(pivot[0] + pad, pivot[1] + pad))
    x0, y0, x1, y1 = big.getbbox()
    dx = min(max(pad, x0 - margin), x1 + margin - size)
    dy = min(y1 - ground, y0 - margin)  # a tall subject partway over stays whole, a little off the ground
    return big.crop((dx, dy, dx + size, dy + size))


ATTACK = {"beast": [(-4, 3), (-10, 7), (-14, 9), (-8, 5)], "brute": [(-2, 4), (-6, 10), (-8, 12), (-4, 6)],
          "figure": [(-4, 4), (-10, 8), (-14, 10), (-8, 6)]}


def transforms(kind, idle, size=160, fall=(-30, -65, -90, -90)):
    """attack, slain and victory from the idle frames, by Body Type. A brute tips backward through the
    `fall` angles: an upright brute stops at 90 degrees, one on all fours goes on over onto its back."""
    pivot = (size // 2, GROUND)
    attack = [inside(lean(f, a, pivot), dx) for f, (dx, a) in zip(idle, ATTACK[kind])]
    if kind == "brute":
        slain = [grey(topple(idle[0], a, size=size)) for a in fall]
        slain[3] = lp.nudge(slain[3], 0, 1)
    else:
        if kind == "beast":
            down = ground(grey(ImageOps.flip(idle[0])))
        else:
            down = centre(ground(grey(idle[0].rotate(-90, Image.NEAREST, center=(size // 2, size // 2)))), size)
        slain = [lp.nudge(down, 0, dy) for dy in (-4, -1, 0, 0)]
    sp = [[(30, 40), (128, 30)], [(24, 60), (134, 44)], [(36, 30), (122, 56)], [(28, 50), (130, 36)]]
    victory = [with_sparkles(lp.hop(f, -d), s) for f, d, s in zip(idle, (0, 4, 6, 4), sp)]
    return attack, slain, victory


# MARK: Legs: one jointed shape each, so thigh, shin and foot show no seams

def beast_leg(p, hip, knee, paw, w, t, shade, foot=None, cut=None, hock=None):
    """A whole leg on one group layer (thigh, knee, shin and the foot), with a single outline round
    it. `foot(q, x, y)` paints the hoof or paw inside the same layer. A near leg passes `cut` and
    grows out of the body: its outline is left off wherever the body already is, and its fill covers
    the body's own outline, so the body and leg share one silhouette with no seam or notch at the
    hip. A hind leg passes `hock`: the knee bends forward, the hock back, and the foot comes straight
    down from the hock, as on a real beast."""
    def draw(q):
        if hock:
            leg(q, hip, knee, hock, *w, t, shade)
            hx, hy = hock
            q.ell((hx - w[2] / 2, hy - w[2] / 2, hx + w[2] / 2, hy + w[2] / 2), t["base"])
            q.limb(hock, paw, w[2], w[2] - 1, t, shade)
        else:
            leg(q, hip, knee, paw, *w, t, shade)
        if foot:
            foot(q, *paw)
    if cut is None:
        group(p, draw, OUTLINE)
        return
    from PIL import ImageChops, ImageFilter
    sub = Pen(*p.img.size)
    sub.plain = True
    draw(sub)
    a = sub.img.getchannel("A").point(lambda v: 255 if v else 0)
    ring = ImageChops.subtract(a.filter(ImageFilter.MaxFilter(3)), a)
    body_now = p.img.getchannel("A").point(lambda v: 255 if v else 0)
    inner = ImageChops.subtract(body_now, body_now.filter(ImageFilter.MinFilter(3)))  # the body's outline
    ring = ImageChops.subtract(ring, ImageChops.subtract(body_now, inner))  # no line inside the body
    edge = Pen(*p.img.size).img
    edge.paste(OUTLINE + (255,), (0, 0), ring)
    p.img.alpha_composite(edge)
    p.img.alpha_composite(sub.img)


def hoof_of(col, w):
    def foot(q, x, y):
        q.poly([(x - w / 2, y - 4), (x + w / 2, y - 4), (x + w / 2 + 1, 149), (x - w / 2 - 1, 149)], col)
    return foot


def paw_of(t, w):
    def foot(q, x, y):
        q.ell((x - w / 2 - 3, y - 6, x + w / 2 + 2, 150), t["base"])
    return foot


def toes(p, x, w, col=OUTLINE):
    for tx in (x - w // 4, x + w // 4):
        p.line([(tx, 146), (tx, 149)], col)


# MARK: Wild Boar (beast)

def boar(d=0, tail=0):
    p = Pen()
    fur, dark, snout, hoof = tones("6b4226"), tones("3a2a20"), tones("c98b7a"), tones("2b2a33")
    far = tones("4e301b")
    beast_leg(p, (68, 112), (64, 132), (66, 145), (16, 11, 10), far, 1, hoof_of(hoof["base"], 10))
    beast_leg(p, (118, 108), (110, 124), (122, 145), (18, 12, 10), far, 1, hoof_of(hoof["base"], 10),
              hock=(122, 134))
    for x in (66, 122):
        p.line([(x, 145), (x, 149)], hoof["light"])

    def bodyshape(g):
        g.ell((40, 70 + d, 136, 128 + d), fur["base"])
        g.poly([(56, 80 + d), (30, 90 + d), (14, 104 + d), (14, 118 + d), (30, 124 + d), (60, 120 + d)], fur["base"])
        g.ell((8, 102 + d, 22, 122 + d), snout["base"])
    group(p, bodyshape, OUTLINE)
    p.d.chord((40, 70 + d, 136, 128 + d), 20, 160, fill=fur["shadow"] + (255,))
    p.d.arc((46, 74 + d, 128, 118 + d), 200, 300, fill=fur["light"] + (255,), width=2)
    p.ell((8, 102 + d, 22, 122 + d), snout["base"], snout["line"])
    for y in (108, 114):
        p.px(12, y + d, snout["line"])
    for k in range(9):
        x = 56 + k * 8
        p.poly([(x, 76 + d - (2 if k % 2 else 0)), (x + 4, 62 + d + abs(k - 4)), (x + 8, 76 + d)], dark["base"],
               dark["line"])
    p.poly([(52, 80 + d), (58, 64 + d), (66, 80 + d)], fur["shadow"], fur["line"])
    p.ell((34, 96 + d, 42, 104 + d), RED, OUTLINE)
    p.px(36, 98 + d, GLINT)
    p.line([(26, 120 + d), (20, 114 + d), (18, 104 + d)], OUTLINE, 5)
    p.line([(26, 120 + d), (20, 114 + d), (18, 104 + d)], FANG, 3)
    p.line([(134, 92 + d), (142, 86 + d + tail), (140, 80 + d + tail), (146, 78 + d + tail)], dark["base"], 2)
    beast_leg(p, (82, 110 + d), (78, 132), (80, 145), (18, 12, 11), fur, 1, hoof_of(hoof["base"], 11), cut=120)
    beast_leg(p, (128, 106 + d), (120, 124), (134, 145), (26, 14, 11), fur, 1, hoof_of(hoof["base"], 11), cut=118,
              hock=(134, 134))
    for x in (80, 134):
        p.line([(x, 145), (x, 149)], hoof["light"])
    return p.finish()


def boar_poses():
    idle = [boar(d, t) for d, t in ((0, 0), (1, 1), (2, 2), (1, 1))]
    return (idle, *transforms("beast", idle))


# MARK: Kui, the one-legged Thunder Ox (beast)

def kui(d=0, k=0):
    p = Pen()
    hide, horn, drum, gold = tones("5b3f8f"), tones("d8dde6"), tones("a0703e"), tones("f2c94c")
    zig = [(126, 82), (137, 70), (131, 66), (144, 52), (138, 50), (147, 36)]
    p.line([(x + (k % 2) * 2, y) for x, y in zig], OUTLINE, 7)
    p.line([(x + (k % 2) * 2, y) for x, y in zig], gold["base"], 4)
    for base, ctrl, tip in (((48, 68), (68, 52), (56, 30)), ((36, 70), (12, 54), (24, 32))):
        pts = ls.curve((base[0], base[1] + d), (ctrl[0], ctrl[1] + d), (tip[0], tip[1] + d), 10)
        for i, (a, b) in enumerate(zip(pts, pts[1:])):
            p.line([a, b], horn["line"], 9 - i * 6 // 10)
        for i, (a, b) in enumerate(zip(pts, pts[1:])):
            p.line([a, b], horn["base"] if i < 7 else horn["light"], max(1, 6 - i * 6 // 10))

    def bodyshape(g):
        g.ell((36, 62 + d, 132, 118 + d), hide["base"])
        g.poly([(50, 64 + d), (24, 64 + d), (12, 78 + d), (12, 92 + d), (24, 100 + d), (56, 100 + d)], hide["base"])
    group(p, bodyshape, OUTLINE)
    p.d.chord((36, 62 + d, 132, 118 + d), 20, 160, fill=hide["shadow"] + (255,))
    p.d.arc((42, 66 + d, 124, 110 + d), 200, 300, fill=hide["light"] + (255,), width=2)
    beast_leg(p, (88, 106 + d), (84, 128), (88, 143), (28, 20, 20), hide, 1, hoof_of(tones("2b2a33")["base"], 30),
              cut=114)
    p.line([(76, 144), (100, 144)], tones("2b2a33")["light"])
    p.ell((8, 82 + d, 22, 98 + d), tones("8c6fbf")["base"], hide["line"])
    p.px(12, 88 + d, hide["line"])
    p.poly([(52, 70 + d), (66, 64 + d), (62, 76 + d)], hide["shadow"], hide["line"])
    p.ell((28, 74 + d, 38, 82 + d), EYE_GOLD, OUTLINE)
    p.line([(32, 75 + d), (32, 81 + d)], OUTLINE, 2)
    p.line([(24, 70 + d), (40, 74 + d)], OUTLINE, 2)
    cx, cy = 92, 88 + d
    p.ell((cx - 22, cy - 20, cx + 22, cy + 20), drum["base"], drum["line"])
    p.ell((cx - 15, cy - 13, cx + 15, cy + 13), gold["base"], gold["line"])
    p.ell((cx - 6, cy - 5, cx + 6, cy + 5), RED, gold["line"])
    for a in range(0, 360, 45):
        r = math.radians(a)
        p.px(cx + math.cos(r) * 19, cy + math.sin(r) * 17, gold["light"])
    for sx, sy in ((8, 56), (84, 46), (146, 98))[k % 2::2]:
        lp.bolt(p, [(sx - 4, sy - 4), (sx, sy - 1), (sx - 2, sy + 1), (sx + 4, sy + 4)])
    return p.finish()


def kui_poses():
    idle = [kui(d, k) for k, d in enumerate((0, 1, 2, 1))]
    return (idle, *transforms("beast", idle))


# MARK: Iron-Back Ape (brute)

def ape(d=0):
    p = Pen()
    fur, face, iron = tones("5d6274"), tones("a0703e"), tones("aeb4c0")
    far = tones("454a5a")
    beast_leg(p, (74, 92 + d), (66, 118), (62, 142), (20, 15, 13), far, 1, paw_of(far, 16))

    def bodyshape(g):
        g.ell((44, 46 + d, 134, 124 + d), fur["base"])
        g.ell((18, 58 + d, 64, 104 + d), fur["base"])
    group(p, bodyshape, OUTLINE)
    p.d.chord((44, 46 + d, 134, 124 + d), 30, 150, fill=fur["shadow"] + (255,))
    beast_leg(p, (118, 104 + d), (106, 126), (118, 142), (30, 22, 18), fur, 1, paw_of(fur, 24), cut=116)
    toes(p, 118, 24, fur["line"])
    for k, (x0, y0) in enumerate(((70, 50), (92, 52), (112, 62))):
        p.poly([(x0, y0 + 8 + d), (x0 + 8, y0 + d), (x0 + 26, y0 + 2 + d), (x0 + 30, y0 + 16 + d), (x0 + 6, y0 + 20 + d)],
               iron["base"], iron["line"])
        p.line([(x0 + 8, y0 + 3 + d), (x0 + 24, y0 + 5 + d)], iron["light"], 2)
        for rx in (x0 + 8, x0 + 22):
            p.px(rx, y0 + 12 + d, iron["line"])
    beast_leg(p, (66, 82 + d), (46, 114 + d // 2), (34, 141), (24, 19, 16), fur, -1, paw_of(fur, 22), cut=92)
    toes(p, 34, 22, fur["line"])
    p.ell((22, 66 + d, 54, 100 + d), face["base"], face["line"])
    p.poly([(20, 70 + d), (56, 70 + d), (54, 78 + d), (22, 78 + d)], fur["base"], fur["line"])
    for x in (30, 44):
        p.ell((x - 3, 79 + d, x + 3, 84 + d), RED, OUTLINE)
    p.ell((26, 88 + d, 44, 98 + d), face["shadow"], face["line"])
    for x in (31, 39):
        p.px(x, 92 + d, OUTLINE)
    p.line([(28, 98 + d), (42, 98 + d)], OUTLINE)
    return p.finish()


def ape_poses():
    idle = [ape(d) for d in (0, 1, 2, 1)]
    return (idle, *transforms("brute", idle, fall=(-50, -110, -150, -155)))


# MARK: Outer Disciple (figure), drawn facing right on a Cultivator rig and mirrored

OUTER = ("8e95a3", "5d6274", "f6f1e6", "4b4f5c", "4b4f5c", "3a2a20")


def outer_head(p):
    """A brown bowl cut, small keen eyes, a cocky half-smile."""
    k, h = tones(SKIN), tones("6b4226")
    p.ell((66, 14, 94, 46), k["base"], k["line"])
    p.poly([(91, 34), (93, 37), (91, 42), (87, 44)], k["shadow"])
    p.poly([(63, 32), (63, 16), (72, 9), (88, 9), (97, 16), (97, 32), (93, 24), (66, 24)], h["base"], h["line"])
    sheen(p, h, (66, 8, 94, 22))
    small_eye(p, 74, 32, (60, 50, 40))
    small_eye(p, 86, 32, (60, 50, 40))
    p.line([(78, 40), (82, 39), (84, 38)], LIP)
    blush(p)


def outer(d=0):
    q = shift(dict(lp.SWORD_IDLE), lp.UPPER, 0, d)
    p = Pen()
    figure(p, body(q), *OUTER)
    arm_of(p, q["back"], OUTER[0], -1)
    place_head(p, body(q), outer_head)
    ls.flying_jian(p, q["front"][2], 40, glow=0)
    arm_of(p, q["front"], OUTER[0], 1)
    return ImageOps.mirror(p.finish())


def outer_poses():
    idle = [outer(d) for d in (0, 1, 2, 1)]
    return (idle, *transforms("figure", idle))


# MARK: Nian (beast)

def nian(d=0, tail=0):
    p = Pen()
    hide, mane, horn = tones("c0392b"), tones("f2c94c"), tones("d8dde6")
    far = tones("8c2533")
    beast_leg(p, (72, 108), (66, 130), (68, 144), (18, 12, 11), far, 1, paw_of(far, 14))
    beast_leg(p, (122, 106), (114, 122), (126, 144), (20, 13, 11), far, 1, paw_of(far, 14), hock=(126, 133))
    p.line([(136, 84 + d), (144, 66 + d), (145, 52 + d + tail)], OUTLINE, 6)
    p.line([(136, 84 + d), (144, 66 + d), (145, 52 + d + tail)], hide["base"], 3)
    p.ell((137, 38 + d + tail, 153, 56 + d + tail), mane["base"], mane["line"])

    def bodyshape(g):
        g.ell((48, 64 + d, 140, 122 + d), hide["base"])
    group(p, bodyshape, OUTLINE)
    p.d.chord((48, 64 + d, 140, 122 + d), 20, 160, fill=hide["shadow"] + (255,))
    p.d.arc((54, 68 + d, 132, 112 + d), 200, 300, fill=hide["light"] + (255,), width=2)
    for a in range(0, 360, 30):
        r = math.radians(a)
        x, y = 42 + math.cos(r) * 26, 70 + d + math.sin(r) * 26
        p.ell((x - 9, y - 9, x + 9, y + 9), mane["base"], mane["line"])
    p.ell((18, 44 + d, 66, 96 + d), hide["base"], hide["line"])
    p.d.chord((18, 44 + d, 66, 96 + d), 20, 140, fill=hide["shadow"] + (255,))
    pts = ls.curve((42, 48 + d), (40, 32 + d), (48, 16 + d), 8)
    for a, b in zip(pts, pts[1:]):
        p.line([a, b], horn["line"], 7)
    for a, b in zip(pts, pts[1:]):
        p.line([a, b], horn["base"], 4)
    p.poly([(22, 60 + d), (34, 58 + d), (36, 64 + d), (24, 66 + d)], mane["base"], OUTLINE)
    p.ell((26, 64 + d, 36, 72 + d), EYE_GOLD, OUTLINE)
    p.line([(28, 68 + d), (34, 68 + d)], OUTLINE)
    p.poly([(12, 78 + d), (40, 82 + d), (36, 92 + d), (16, 92 + d)], tones("8c2533")["shadow"], OUTLINE)
    for x in (18, 30):
        p.poly([(x, 80 + d), (x + 4, 80 + d), (x + 2, 88 + d)], FANG, OUTLINE)
    p.ell((8, 70 + d, 18, 80 + d), tones("2b2a33")["base"], OUTLINE)
    beast_leg(p, (86, 108 + d), (80, 130), (82, 144), (20, 13, 12), hide, 1, paw_of(hide, 15), cut=118)
    beast_leg(p, (132, 104 + d), (124, 122), (138, 144), (28, 15, 12), hide, 1, paw_of(hide, 15), cut=116,
              hock=(138, 133))
    for x in (82, 138):
        toes(p, x, 15)
    return p.finish()


def nian_poses():
    idle = [lp.nudge(nian(d, t), -3) for d, t in ((0, 0), (1, -2), (2, -3), (1, -2))]
    return (idle, *transforms("beast", idle))


# MARK: Heavenly Tribulation Bosses (240 frame, hand-drawn)

PUFFS = [(70, 108, 34), (100, 80, 40), (142, 74, 44), (180, 98, 36), (120, 116, 42), (164, 124, 30), (84, 128, 28),
         (52, 128, 22), (200, 120, 22)]


def cloud(p, col, puff=0, spread=0.0, alpha=255):
    """The storm cloud: overlapping puffs with one outline round the whole, shadow below and light
    above. `puff` breathes the puffs; `spread` pushes them apart (slain)."""
    t = tones(col)
    pts = []
    for k, (x, y, r) in enumerate(PUFFS):
        dx, dy = (x - 120) * spread, (y - 100) * spread
        pts.append((x + dx, y + dy + (spread * 40 * (k % 3)), r + (puff if k % 2 else -puff) - spread * 14))

    def shape(g):
        for x, y, r in pts:
            g.ell((x - r, y - r, x + r, y + r), t["shadow"])
    group(p, shape, OUTLINE)
    for x, y, r in pts:
        p.ell((x - r + 3, y - r - 2, x + r - 6, y + r - 10), t["base"])
    for x, y, r in pts:
        if y < 100:
            p.d.arc((x - r + 6, y - r + 2, x + r - 10, y + r - 12), 200, 290, fill=t["light"] + (255,), width=3)
    if alpha < 255:
        a = p.img.getchannel("A").point(lambda v: min(v, alpha))
        p.img.putalpha(a)


def storm_eyes(p, col, mood="idle", dy=0):
    for x, s in ((98, 1), (142, -1)):
        if mood == "slain":
            p.line([(x - 7, 92 + dy), (x + 7, 98 + dy)], OUTLINE, 3)
            continue
        h = 3 if mood == "attack" else 6
        p.d.ellipse((x - 12, 94 - h - 3 + dy, x + 12, 94 + h + 3 + dy), fill=col + (90,))
        p.poly([(x - 9, 94 + dy), (x + 9, 94 - h + dy), (x + 9, 94 + h + dy)] if s > 0 else
               [(x + 9, 94 + dy), (x - 9, 94 - h + dy), (x - 9, 94 + h + dy)], col, OUTLINE)
        p.line([(x - 12, 84 - (2 if mood == "attack" else 0) + dy), (x + 12, 88 + dy)] if s > 0 else
               [(x + 12, 84 - (2 if mood == "attack" else 0) + dy), (x - 12, 88 + dy)], OUTLINE, 3)
    if mood in ("attack", "victory"):
        p.poly([(104, 112 + dy), (112, 118 + dy), (120, 112 + dy), (128, 118 + dy), (136, 112 + dy), (130, 124 + dy),
                (110, 124 + dy)], (40, 36, 56), OUTLINE)


def big_bolt(p, pts, col, w=8):
    c = tones(col)
    p.d.line(pts, fill=c["light"] + (90,), width=w + 10)
    p.line(pts, OUTLINE, w + 2)
    p.line(pts, c["base"], w)
    p.line(pts, (255, 255, 240), max(1, w // 3))


def crown(p, dy=0):
    gold = tones("f2c94c")
    p.poly([(96, 46 + dy), (104, 28 + dy), (112, 42 + dy), (120, 22 + dy), (128, 42 + dy), (136, 28 + dy),
            (144, 46 + dy), (144, 56 + dy), (96, 56 + dy)], gold["base"], gold["line"])
    p.line([(98, 50 + dy), (142, 50 + dy)], gold["light"], 2)
    for x in (108, 120, 132):
        p.ell((x - 3, 48 + dy, x + 3, 54 + dy), RED, OUTLINE)


def tribulation(col, eye_col, bolt_col, crowned, mood, k):
    p = Pen(240)
    dy = (0, 2, 3, 2)[k]
    if mood == "slain":
        cloud(p, "8e95a3", spread=0.06 + k * 0.035, alpha=255 - k * 40)
        storm_eyes(p, (120, 120, 130), "slain", k * 3)
        return p.finish()
    hang = [(118, 140 + dy), (108, 156 + dy), (120, 160 + dy), (110, 176 + dy)]
    if mood == "idle":
        big_bolt(p, hang if k % 2 == 0 else [(x + 4, y) for x, y in hang], bolt_col, 6)
    cloud(p, col, puff=(0, 2, 3, 2)[k] if mood != "victory" else 4)
    if mood == "attack":
        strike = [(96, 132), (72, 158), (85, 163), (56, 192), (69, 196), (36, 222)]
        big_bolt(p, [(x + (k % 2) * 3, y) for x, y in strike], bolt_col, 6 + k * 2)
        fx, fy = 36 + (k % 2) * 3, 224
        for a in range(0, 180, 30):
            r = math.radians(a)
            p.line([(fx - math.cos(r) * (10 + k * 3), fy - math.sin(r) * (6 + k * 2)), (fx, fy)],
                   tones(bolt_col)["light"], 2)
    if mood == "victory":
        for pts in ([(40, 60), (26, 82), (38, 84), (20, 112)], [(204, 52), (220, 76), (208, 78), (228, 104)],
                    [(120, 140), (110, 162), (124, 164), (114, 196)])[: 2 + k % 2]:
            big_bolt(p, [(x, y - dy) for x, y in pts], bolt_col, 6)
    if crowned:
        crown(p, -dy if mood == "victory" else 0)
    storm_eyes(p, eye_col, mood)
    out = p.finish()
    return lp.hop(out, -dy * 2) if mood == "victory" else out


def tribulation_poses(col, eye_col, bolt_col, crowned):
    return tuple([tribulation(col, eye_col, bolt_col, crowned, m, k) for k in range(4)]
                 for m in ("idle", "attack", "slain", "victory"))


def lesser_poses():
    return tribulation_poses("6b7083", (255, 236, 120), "f2c94c", False)


def greater_poses():
    return tribulation_poses("5b3f8f", (160, 230, 255), "8fd8f0", True)


SUBJECTS = [
    ("wild_boar", "Wild Boar", 160, boar_poses, 1),
    ("kui", "Kui, Thunder Ox", 160, kui_poses, 1),
    ("iron_back_ape", "Iron-Back Ape", 160, ape_poses, 1),
    ("outer_disciple", "Outer Disciple", 160, outer_poses, 1),
    ("nian", "Nian", 160, nian_poses, 1),
    ("boss_tribulation", "Lesser Heavenly Tribulation", 240, lesser_poses, 1),
    ("boss_endless_tribulation", "Greater Heavenly Tribulation", 240, greater_poses, 1),
]


def main(out_dir):
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    all_frames = []
    for sid, name, size, fn, back in SUBJECTS:
        fr = lp.poses(fn, back)
        all_frames.append(((sid, name, size, fn, back), fr))
        lp.subject_sheet(name, size, fr).save(out / f"region1-poses-{sid}.png")
    lp.key_sheet(all_frames).save(out / "region1-poses-key.png")
    lp.animation(all_frames, out / "region1-poses.gif")
    print("wrote the Thunder Peak Foothills contact sheets to", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/m38")
