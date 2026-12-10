"""Lantern pixel Poses for M38a (GDD 14y, "M37 sign-off").

The M37 drawings (tools/lantern_cultivators.py, tools/lantern_art.py, tools/lantern_enemies.py)
are one still pose each. Here each subject becomes a rig: joint positions, a head tilt and props
that follow the hand. Every Pose is one hand-placed key pose, and its 4 frames are small changes
to the joints (breathing, a thrust, a ripple), because the app plays a Pose's frames on a clock
that does not start with the Pose, and `attack` shows for only about 0.25 s.

- Hand-drawn: `idle`, `attack`, `slain` and `victory`.
- Built from `idle`: `hit` (a recoil with a white flash) and `afflicted` (a slump with a purple
  tint). `idle_shop` is `idle`.

Cultivators face right on a 160-pixel frame. Enemies face left, toward the Cultivator, as in the
arena (the sheets for the game mirror them, since enemies face right in the data). The Fang Wolf
uses a 160-pixel frame and the Jade Serpent, a Boss, a 240-pixel frame.

Contact sheets for the developer's approval:  python3 tools/lantern_poses.py docs/concept-art/m38
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

import lantern_art as la
import lantern_cultivators as lc
import lantern_enemies as le
from lantern_cultivators import OUTLINE, SKIN, Pen, Pose, arm, figure, place_head, tones

FRAMES = 4
POSES = ["idle", "attack", "hit", "afflicted", "slain", "victory"]
BODY = ["shoulders", "waist", "neck", "tilt", "back_leg", "front_leg", "panel_l", "panel_r", "tails", "ribbon"]
UPPER = ["shoulders", "neck", "back", "front"]
GLINT = (255, 252, 236)
RED = (217, 71, 61)
TASSEL = RED  # the jian's tassel; a Skin may change it (tools/lantern_skins.py)


# MARK: Transforms

class XPen(Pen):
    """A pen that moves every point through `f` before drawing, so a prop or a whole body drawn at
    its own coordinates can be turned and placed. Ellipses keep their size and move their center."""

    def __init__(self, base, f):
        self.img, self.d, self.f, self.plain = base.img, base.d, f, base.plain

    def _t(self, pts):
        return [self.f(x, y) for x, y in pts]

    def poly(self, pts, col, line=None):
        Pen.poly(self, self._t(pts), col, line)

    def line(self, pts, col, w=1):
        Pen.line(self, self._t(pts), col, w)

    def px(self, x, y, col):
        Pen.px(self, *self.f(x, y), col)

    def ell(self, box, col, line=None):
        x0, y0, x1, y1 = box
        cx, cy = self.f((x0 + x1) / 2, (y0 + y1) / 2)
        w, h = (x1 - x0) / 2, (y1 - y0) / 2
        Pen.ell(self, (cx - w, cy - h, cx + w, cy + h), col, line)


def xf(pivot=(0, 0), angle=0.0, to=None):
    """Turn about `pivot` by `angle` degrees (positive turns counterclockwise on screen), then move
    the pivot to `to`."""
    px, py = pivot
    tx, ty = to if to is not None else pivot
    c, s = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    return lambda x, y: (tx + (x - px) * c + (y - py) * s, ty - (x - px) * s + (y - py) * c)


def then(f, g):
    return lambda x, y: g(*f(x, y))


def group(p, draw, line, cut=None):
    """lantern_art.group through a transform: the shapes are merged on a plain layer and get one
    outline round the outside."""
    f = getattr(p, "f", None)
    la.group(p, (lambda q: draw(XPen(q, f))) if f else draw, line, cut)


def moved(v, dx, dy):
    """Every (x, y) point inside `v` moved by (dx, dy)."""
    if isinstance(v, tuple) and len(v) == 2 and all(isinstance(c, (int, float)) and not isinstance(c, bool) for c in v):
        return (v[0] + dx, v[1] + dy)
    if isinstance(v, (list, tuple)):
        return type(v)(moved(c, dx, dy) for c in v)
    return v


def shift(q, keys, dx, dy):
    q = dict(q)
    for k in keys:
        q[k] = moved(q[k], dx, dy)
    return q


def with_(q, **kw):
    return dict(q, **kw)


def reach(q, key, dx, dy):
    """Push an arm's hand by (dx, dy) and its elbow by half that; the shoulder stays on the body."""
    s, e, h, open_hand = q[key]
    return dict(q, **{key: (s, (e[0] + dx / 2, e[1] + dy / 2), (h[0] + dx, h[1] + dy), open_hand)})


# MARK: Frame effects

def hop(img, dy):
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.alpha_composite(img, (0, dy)) if dy >= 0 else out.alpha_composite(img.crop((0, -dy, img.width, img.height)))
    return out


def nudge(img, dx, dy=0):
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste(img, (dx, dy), img)
    return out


def tint(img, col, k):
    """Blend the color toward `col` by k, keeping the alpha."""
    if k <= 0:
        return img
    solid = Image.new("RGBA", img.size, col + (255,))
    mixed = Image.blend(img, solid, k)
    mixed.putalpha(img.getchannel("A"))
    return mixed


def reactions(idle, back):
    """`hit` and `afflicted` from the first `idle` frame. `back` is the direction away from the
    enemy (-1 for a Cultivator, +1 for an enemy)."""
    hit = [tint(nudge(idle, back * dx), (255, 255, 255), k) for dx, k in ((5, 0.55), (3, 0.3), (-1, 0.1), (2, 0))]
    slump = [tint(nudge(idle, 0, dy), (120, 70, 170), k) for dy, k in ((1, 0.18), (2, 0.24), (3, 0.28), (2, 0.24))]
    return hit, slump


# MARK: Heads

def closed_eyes(head, happy=False):
    """The same head with its eyes closed: a lash line, or an upward arc for a happy face."""
    def draw(p):
        head(p)
        k = tones(SKIN)
        for x in (74, 86):
            p.poly([(x - 3, 29), (x + 3, 29), (x + 3, 34), (x - 3, 34)], k["base"])
            pts = [(x - 2, 33), (x, 31), (x + 2, 33)] if happy else [(x - 2, 32), (x, 33), (x + 2, 32)]
            p.line(pts, OUTLINE)
    return draw


def body(q):
    return Pose(**{k: q[k] for k in BODY})


def arm_of(p, a, col, shade, cuff=12):
    s, e, h, open_hand = a
    arm(p, s, e, h, col, shade, cuff=cuff, open_hand=open_hand)


# MARK: Sword Disciple

JIAN_GRIP, JIAN_ANGLE = (124, 64), math.degrees(math.atan2(45, 31))
SWORD = ("4f8ce0", "f6f1e6", "f6f1e6", "243a63", "e6e1d6", "5c3b21")


def jian_blade(p, glint=True):
    blade = tones("cfd5e0")
    p.poly([(124, 60), (153, 20), (157, 17), (156, 22), (128, 63)], blade["base"], blade["line"])
    p.line([(125, 60), (153, 22)], blade["light"])
    if glint:
        for a, b in (((156, 8), (156, 14)), ((153, 11), (159, 11))):
            p.line([a, b], (255, 255, 240))


def jian_hilt(p, f):
    """Guard and grip through `f`, and a tassel that always hangs down from the pommel."""
    gold, hilt = tones("f7d14e"), tones("5c3b21")
    x = XPen(p, f)
    x.poly([(116, 58), (120, 55), (132, 66), (129, 69)], gold["base"], gold["line"])
    x.line([(122, 66), (116, 72)], hilt["base"], 3)
    tx, ty = f(116, 72)
    c = (RED, (120, 30, 30)) if TASSEL == RED else (tones(TASSEL)["base"], tones(TASSEL)["line"])
    p.poly([(tx - 1, ty - 1), (tx + 2, ty), (tx + 1, ty + 12), (tx - 3, ty + 11)], *c)


def sword_draw(q):
    p = Pen()
    f = xf(JIAN_GRIP, q["blade"] - JIAN_ANGLE, q["front"][2])
    figure(p, body(q), *SWORD)
    arm_of(p, q["back"], SWORD[0], -1)
    if q.get("blade_behind"):
        jian_blade(XPen(p, f), q.get("glint", True))
    place_head(p, body(q), q.get("head", lc.sword_head))
    if not q.get("blade_behind"):
        jian_blade(XPen(p, f), q.get("glint", True))
    for dx, dy in q.get("speed", []):
        for y in (44, 50):
            p.line([(134 + dx, y + 8 + dy), (146 + dx, y - 6 + dy)], (200, 210, 240))
    arm_of(p, q["front"], SWORD[0], 1)
    jian_hilt(p, f)
    return p.finish()


SWORD_IDLE = dict(
    shoulders=((70, 56), (94, 56)), waist=((71, 90), (92, 90)), neck=(83, 52), tilt=-4,
    back_leg=((75, 92), (66, 118), (60, 142), -1), front_leg=((88, 92), (98, 118), (104, 142), 1),
    panel_l=((71, 90), (81, 90), (68, 116), (58, 120)), panel_r=((84, 90), (92, 90), (102, 114), (94, 118)),
    tails=[(73, 86), (90, 86), (86, 104), (68, 122), (52, 126), (58, 110), (66, 96)], ribbon=-1,
    back=((70, 60), (62, 76), (66, 90), False), front=((92, 60), (104, 76), (112, 70), False), blade=70)
# The approved M37 drawing: the lunge.
SWORD_ATTACK = dict(
    shoulders=((74, 56), (100, 56)), waist=((72, 90), (94, 90)), neck=(88, 52), tilt=-10,
    back_leg=((76, 92), (60, 114), (42, 140), -1), front_leg=((90, 92), (110, 112), (112, 140), 1),
    panel_l=((72, 90), (82, 90), (62, 118), (48, 124)), panel_r=((86, 90), (95, 90), (114, 110), (104, 118)),
    tails=[(74, 86), (92, 86), (84, 108), (56, 124), (28, 128), (44, 112), (62, 96)], ribbon=-1,
    back=((74, 60), (60, 66), (46, 58), True), front=((98, 60), (112, 66), (124, 64), False), blade=JIAN_ANGLE,
    speed=[(0, 0)])
SWORD_SLAIN = dict(
    shoulders=((76, 82), (100, 84)), waist=((74, 114), (95, 114)), neck=(92, 80), tilt=-22,
    back_leg=((78, 116), (70, 142), (50, 146), -1), front_leg=((90, 116), (106, 122), (106, 144), 1),
    panel_l=((74, 114), (84, 114), (68, 138), (58, 142)), panel_r=((87, 114), (95, 114), (110, 130), (102, 136)),
    tails=[(76, 110), (94, 110), (80, 128), (50, 142), (34, 146), (52, 132)], ribbon=-1,
    back=((76, 86), (72, 102), (80, 116), False), front=((98, 88), (110, 96), (118, 96), False), blade=-90,
    glint=False, head=closed_eyes(lc.sword_head))
SWORD_VICTORY = dict(
    shoulders=((68, 54), (94, 54)), waist=((70, 90), (92, 90)), neck=(81, 50), tilt=4,
    back_leg=((74, 92), (64, 118), (56, 142), -1), front_leg=((88, 92), (98, 118), (106, 142), 1),
    panel_l=((70, 90), (80, 90), (64, 116), (54, 120)), panel_r=((84, 90), (92, 90), (104, 114), (96, 118)),
    tails=[(72, 86), (90, 86), (86, 104), (66, 120), (50, 124), (58, 108)], ribbon=-1,
    back=((70, 58), (56, 72), (68, 86), False), front=((92, 58), (104, 72), (96, 62), False), blade=125,
    blade_behind=True, head=closed_eyes(lc.sword_head, happy=True))


def sword_poses():
    idle = [sword_draw(shift(SWORD_IDLE, UPPER, 0, d)) for d in (0, 1, 2, 1)]
    attack = [sword_draw(with_(reach(SWORD_ATTACK, "front", dx, -dx // 2), speed=[(dx, -dx // 2)]))
              for dx in (0, 2, 4, 2)]
    slain = [sword_draw(shift(SWORD_SLAIN, ["shoulders", "neck", "back"], 0, d)) for d in (0, 0, 1, 1)]
    v = sword_draw(SWORD_VICTORY)
    victory = [hop(v, -d) for d in (0, 2, 3, 2)]
    return idle, attack, slain, victory


# MARK: Alchemy Disciple

ALCHEMY = ("f28c33", "f7d14e", "f6e3c0", "9c2b2b", "4b4f5c", "5c3b21")


def gourd(p, hand, angle=0, pill=None, dots=(), hand_over=True):
    """The gourd held at `hand` (its bottom rests in the hand), turned by `angle`; `pill` is an
    offset for a Pill popping out of it."""
    g = tones("f6f1e6")
    x = XPen(p, xf((0, 0), angle, hand))
    x.ell((-8, -22, 8, -6), g["base"], g["line"])
    x.ell((-4, -30, 4, -21), g["base"], g["line"])
    x.line([(-2, -31), (2, -31)], (156, 107, 59), 2)
    x.poly([(2, -18), (8, -14), (6, -8), (0, -7)], g["shadow"])
    x.poly([(-4, -16), (3, -16), (-1, -10)], RED, (120, 30, 30))
    if pill:
        px, py = pill
        x.ell((px - 4, py - 4, px + 4, py + 4), RED, (120, 30, 30))
        x.px(px - 2, py - 2, (255, 200, 180))
    for dx, dy in dots:
        x.px(dx, dy, (255, 230, 150))
    if hand_over:
        hx, hy = hand
        p.ell((hx - 4, hy - 4, hx + 3, hy + 3), tones(SKIN)["base"], tones(SKIN)["line"])


def thrown_pill(p, x, y):
    """A Pill flying right with a flame trail and speed lines."""
    flame = tones("f28c33")
    p.poly([(x - 4, y - 3), (x - 16, y - 1), (x - 22, y + 2), (x - 14, y + 3), (x - 4, y + 4)], flame["base"],
           flame["line"])
    p.poly([(x - 4, y - 1), (x - 12, y + 1), (x - 4, y + 2)], (255, 230, 150))
    p.ell((x - 4, y - 4, x + 4, y + 4), RED, (120, 30, 30))
    p.px(x - 2, y - 2, (255, 200, 180))
    for dy in (-8, 9):
        p.line([(x - 26, y + dy), (x - 14, y + dy)], (255, 230, 170))


def alchemy_draw(q):
    p = Pen()
    figure(p, body(q), *ALCHEMY)
    if q.get("gourd_back"):
        gourd(p, q["back"][2], q["gourd_back"], hand_over=False)
    arm_of(p, q["back"], ALCHEMY[0], -1)
    place_head(p, body(q), q.get("head", lc.alchemy_head))
    arm_of(p, q["front"], ALCHEMY[0], 1)
    if "gourd" in q:
        gourd(p, q["front"][2], 0, q.get("pill"), q.get("dots", ()))
    if "ground" in q:
        hx, hy = q["ground"]
        gourd(p, (hx, hy), -90, hand_over=False)
        for dx, dy in ((36, 6), (32, 9), (40, 8)):
            p.ell((hx + dx - 2, hy + dy - 2, hx + dx + 2, hy + dy + 2), RED, (120, 30, 30))
    if "throw" in q:
        thrown_pill(p, *q["throw"])
    return p.finish()


DOTS = [((20, -42), (16, -30), (22, -34), (-12, -32)), ((16, -30), (-12, -32)), ((20, -42), (22, -34)),
        ((16, -30), (22, -34), (-12, -32))]
# The approved M37 drawing: balanced on one leg, the gourd held up.
ALCHEMY_IDLE = dict(
    shoulders=((66, 54), (94, 54)), waist=((68, 90), (92, 90)), neck=(80, 50), tilt=10,
    back_leg=((86, 92), (98, 116), (114, 110), 1), front_leg=((74, 92), (74, 120), (72, 142), -1),
    panel_l=((68, 90), (78, 90), (70, 112), (58, 114)), panel_r=((84, 90), (92, 90), (102, 108), (92, 114)),
    tails=[(70, 86), (90, 86), (110, 102), (118, 118), (100, 112), (80, 112)], ribbon=1,
    back=((66, 58), (54, 74), (66, 86), False), front=((94, 58), (108, 66), (110, 44), False), gourd=True,
    pill=(12, -38))
ALCHEMY_ATTACK = dict(
    shoulders=((72, 56), (98, 57)), waist=((70, 90), (92, 90)), neck=(88, 52), tilt=-8,
    back_leg=((74, 92), (62, 116), (50, 140), -1), front_leg=((88, 92), (104, 114), (108, 140), 1),
    panel_l=((70, 90), (80, 90), (62, 116), (50, 120)), panel_r=((84, 90), (92, 90), (108, 110), (98, 116)),
    tails=[(72, 86), (90, 86), (82, 106), (56, 120), (36, 122), (50, 108), (62, 96)], ribbon=-1,
    back=((72, 60), (60, 70), (50, 80), False), gourd_back=40, front=((96, 60), (112, 58), (126, 52), True),
    throw=(140, 44))
ALCHEMY_SLAIN = dict(
    shoulders=((74, 90), (98, 92)), waist=((70, 116), (92, 116)), neck=(94, 88), tilt=-28,
    back_leg=((74, 118), (80, 142), (58, 146), -1), front_leg=((88, 118), (98, 142), (76, 146), -1),
    panel_l=((70, 116), (80, 116), (66, 140), (56, 142)), panel_r=((84, 116), (92, 116), (104, 136), (94, 140)),
    tails=[(72, 112), (90, 112), (84, 130), (56, 144), (44, 146), (60, 130)], ribbon=1,
    back=((76, 94), (86, 114), (96, 138), True), front=((96, 96), (106, 116), (112, 138), True),
    ground=(114, 140), head=closed_eyes(lc.alchemy_head))
ALCHEMY_VICTORY = dict(
    shoulders=((66, 54), (94, 54)), waist=((68, 90), (92, 90)), neck=(80, 50), tilt=-6,
    back_leg=((74, 92), (70, 118), (70, 142), -1), front_leg=((86, 92), (102, 106), (96, 124), 1),
    panel_l=((68, 90), (78, 90), (66, 114), (56, 116)), panel_r=((84, 90), (92, 90), (106, 104), (96, 112)),
    tails=[(70, 86), (90, 86), (96, 104), (84, 118), (66, 118), (60, 104)], ribbon=1,
    back=((66, 58), (56, 44), (58, 30), False), front=((94, 58), (106, 46), (106, 36), False), gourd=True,
    dots=((14, -26), (-14, -30), (18, -12)), head=closed_eyes(lc.alchemy_head, happy=True))


def alchemy_poses():
    idle = [alchemy_draw(with_(shift(ALCHEMY_IDLE, UPPER, 0, d), pill=(12, -38 - d), dots=DOTS[k]))
            for k, d in enumerate((0, 1, 2, 1))]
    attack = [alchemy_draw(with_(ALCHEMY_ATTACK, throw=(140 + dx, 44 - dx // 3))) for dx in (0, 6, 12, 6)]
    slain = [alchemy_draw(shift(ALCHEMY_SLAIN, ["shoulders", "neck"], 0, d)) for d in (0, 0, 1, 1)]
    v = alchemy_draw(ALCHEMY_VICTORY)
    victory = [hop(v, -d) for d in (0, 3, 5, 3)]
    return idle, attack, slain, victory


# MARK: Mage Disciple

MAGE = ("a660d8", "f7d14e", "f6f1e6", "f7d14e", "4b4f5c", "4b4f5c")
STAFF_GRIP = (114, 84)


def staff(p, f, glow=1.0):
    """The staff through `f` (drawn upright with its grip at STAFF_GRIP) and its orb, which glows
    brighter with `glow`, or dims below 1."""
    wood = tones("9c6b3b")
    orb = tones(lc.mix(lc.hexrgb("8fd8f0"), (90, 96, 120), max(0.0, 1 - glow)) if glow < 1 else "8fd8f0")
    x = XPen(p, f)
    x.line([(114, 22), (114, 152)], wood["base"], 3)
    x.line([(113, 24), (113, 148)], wood["light"])
    cx, cy = f(114, 17)
    if glow > 1:
        r = 9 + 5 * (glow - 1)
        p.ell((cx - r, cy - r, cx + r, cy + r), (200, 245, 255))
    p.ell((cx - 9, cy - 9, cx + 9, cy + 9), orb["base"], orb["line"])
    p.ell((cx - 6, cy - 6, cx + 1, cy + 1), orb["light"])
    p.poly([(cx + 1, cy + 3), (cx + 7, cy - 3), (cx + 7, cy + 5), (cx + 1, cy + 8)], orb["shadow"])


def talisman(p, hand, off=(0, 0), angle=0, sparkles=4):
    """The glowing talisman above the casting hand (offsets from the M37 drawing)."""
    paper = tones("f6f1e6")
    hx, hy = hand
    x = XPen(p, xf((-3, -17), angle, (hx - 3 + off[0], hy - 17 + off[1])))
    x.poly([(-10, -28), (2, -30), (4, -10), (-8, -8)], paper["base"], paper["line"])
    x.line([(-3, -25), (-2, -13)], RED, 2)
    x.line([(-6, -21), (1, -22)], RED)
    for sx, sy in ((-14, -16), (8, -24), (6, -6), (-12, -30))[:sparkles]:
        x.line([(sx - 2, sy), (sx + 2, sy)], (220, 250, 255))
        x.line([(sx, sy - 2), (sx, sy + 2)], (220, 250, 255))


def bolt(p, pts):
    p.line(pts, (255, 250, 200), 3)
    p.line(pts, (255, 255, 255), 1)


def mage_draw(q):
    p = Pen()
    st = q.get("staff", (STAFF_GRIP, 0))
    staff(p, xf(STAFF_GRIP, st[1], st[0]), q.get("glow", 1.0))
    figure(p, body(q), *MAGE, skirt=True)
    if q.get("paper_ground"):
        paper = tones("f6f1e6")
        p.poly([(22, 146), (36, 143), (38, 148), (24, 151)], paper["base"], paper["line"])
        p.line([(28, 145), (31, 149)], RED)
    place_head(p, body(q), q.get("head", lc.mage_head))
    arm_of(p, q["back"], MAGE[0], -1, cuff=16)
    if "tal" in q:
        talisman(p, q["back"][2], *q["tal"])
    if "bolts" in q:
        for pts in q["bolts"]:
            bolt(p, pts)
    arm_of(p, q["front"], MAGE[0], 1)
    return p.finish()


# The approved M37 drawing: still, casting.
MAGE_IDLE = dict(
    shoulders=((66, 54), (94, 54)), waist=((68, 90), (92, 90)), neck=(80, 50), tilt=0,
    back_leg=None, front_leg=None, panel_l=((68, 90),) * 4, panel_r=((92, 90),) * 4, tails=None, ribbon=-1,
    back=((66, 58), (54, 50), (50, 34), True), front=((94, 58), (104, 74), (112, 84), False), tal=((0, 0), 0, 4))
MAGE_ATTACK = with_(
    MAGE_IDLE, tilt=-4, back=((66, 58), (84, 58), (100, 50), True), tal=((26, 8), -20, 2),
    bolts=[[(130, 26), (138, 32), (134, 36), (146, 44)], [(132, 40), (142, 42), (140, 48), (152, 52)]], glow=1.4)
MAGE_SLAIN = dict(
    shoulders=((70, 94), (96, 96)), waist=((70, 118), (92, 118)), neck=(86, 92), tilt=-18,
    back_leg=None, front_leg=None, panel_l=((70, 118),) * 4, panel_r=((92, 118),) * 4, tails=None, ribbon=-1,
    back=((70, 98), (64, 114), (64, 128), True), front=((94, 100), (102, 116), (100, 128), False),
    staff=((72, 144), -84), glow=0.4, paper_ground=True, head=closed_eyes(lc.mage_head))
MAGE_VICTORY = with_(
    MAGE_IDLE, tilt=6, back=((66, 58), (52, 44), (46, 30), True), tal=((-2, 2), 10, 4), glow=1.6,
    head=closed_eyes(lc.mage_head, happy=True))


def mage_poses():
    idle = [mage_draw(with_(shift(MAGE_IDLE, UPPER, 0, d), tal=((0, -d), 0, s)))
            for d, s in ((0, 4), (1, 2), (2, 3), (1, 1))]
    attack = [mage_draw(with_(MAGE_ATTACK, tal=((26 + dx, 8 - dx // 3), -20, 2), glow=1.2 + dx / 20))
              for dx in (0, 4, 8, 4)]
    slain = [mage_draw(shift(MAGE_SLAIN, ["shoulders", "neck", "back", "front"], 0, d)) for d in (0, 0, 1, 1)]
    victory = [hop(mage_draw(with_(MAGE_VICTORY, glow=g)), -d) for d, g in ((0, 1.4), (2, 1.7), (3, 1.9), (2, 1.7))]
    return idle, attack, slain, victory


# MARK: Formation Disciple

FORMATION = ("d8b98a", "8c2533", "f6f1e6", "8c2533", "4b4f5c", "5c3b21")
POLE_GRIP = (122, 64)


def flag(p, f, wave=0, limp=False):
    """The command flag drawn upright with its grip at POLE_GRIP, through `f`. `wave` ripples the
    cloth; `limp` lets it hang down the pole."""
    pole, cloth, gold = tones("9c6b3b"), tones("d9473d"), tones("f7d14e")
    x = XPen(p, f)
    x.line([(124, 6), (122, 152)], pole["base"], 3)
    x.line([(123, 8), (121, 148)], pole["light"])
    if limp:
        x.poly([(125, 8), (132, 10), (136, 36), (130, 44), (125, 38)], cloth["base"], cloth["line"])
        x.poly([(130, 12), (132, 10), (136, 36), (130, 44)], cloth["shadow"])
        x.ell((121, 1, 127, 7), gold["base"], gold["line"])
        return
    r = lambda pts: [(124 + dx, 6 + dy + round(wave * math.sin(dx / 34 * math.pi))) for dx, dy in pts]
    x.poly(r([(1, 4), (16, 0), (34, 6), (26, 14), (34, 24), (16, 20), (1, 26)]), cloth["base"], cloth["line"])
    x.poly(r([(16, 18), (34, 24), (26, 14), (18, 10)]), cloth["shadow"])
    x.line(r([(2, 6), (16, 2)]), cloth["light"])
    x.poly(r([(7, 8), (13, 8), (13, 18), (7, 18)]), gold["base"], gold["line"])
    x.line(r([(10, 10), (10, 16)]), cloth["line"])
    x.ell((121, 1, 127, 7), gold["base"], gold["line"])


def array_ring(p, c, r):
    jade, gold = tones("7fe0c0"), tones("f7d14e")
    x, y = c
    p.d.ellipse((x - r, y - r * 0.6, x + r, y + r * 0.6), outline=jade["light"] + (255,), width=2)
    p.d.ellipse((x - r + 3, y - r * 0.6 + 2, x + r - 3, y + r * 0.6 - 2), outline=gold["base"] + (255,), width=1)


def formation_draw(q):
    p = Pen()
    fl = q.get("flag", (POLE_GRIP, 0))
    behind = q.get("flag_behind", True)
    f = xf(POLE_GRIP, fl[1], fl[0])
    if behind:
        flag(p, f, q.get("wave", 0), q.get("limp", False))
    figure(p, body(q), *FORMATION)
    s0 = q["shoulders"][0]
    w1 = q["waist"][1]
    p.line([(s0[0] + 3, s0[1] - 2), (w1[0], w1[1] - 8)], tones("d9473d")["base"], 2)
    arm_of(p, q["back"], FORMATION[0], -1)
    for dx, dy in q.get("speed", []):
        for y in (50, 56):
            p.line([(10 + dx, y + dy), (22 + dx, y + 1 + dy)], (200, 200, 220))
    place_head(p, body(q), q.get("head", lc.formation_head))
    if not behind:
        flag(p, f, q.get("wave", 0))
    arm_of(p, q["front"], FORMATION[0], 1)
    if "ring" in q:
        array_ring(p, *q["ring"])
    return p.finish()


# The approved M37 drawing: feet planted, the flag gripped, pointing out an order.
FORMATION_IDLE = dict(
    shoulders=((64, 56), (94, 56)), waist=((66, 92), (92, 92)), neck=(78, 52), tilt=6,
    back_leg=((72, 94), (58, 118), (50, 142), -1), front_leg=((88, 94), (100, 118), (106, 142), 1),
    panel_l=((66, 92), (76, 92), (62, 116), (50, 120)), panel_r=((84, 92), (92, 92), (104, 112), (94, 118)),
    tails=[(66, 88), (92, 88), (108, 112), (114, 128), (98, 120), (64, 120), (46, 128), (52, 110)], ribbon=-1,
    back=((64, 60), (46, 62), (30, 58), True), front=((94, 60), (108, 72), (121, 64), False), speed=[(0, 0)])
FORMATION_ATTACK = dict(
    shoulders=((72, 56), (98, 56)), waist=((70, 90), (92, 90)), neck=(86, 52), tilt=-8,
    back_leg=((74, 92), (58, 114), (42, 140), -1), front_leg=((88, 92), (108, 112), (110, 140), 1),
    panel_l=((70, 90), (80, 90), (60, 118), (46, 124)), panel_r=((84, 90), (93, 90), (112, 110), (102, 118)),
    tails=[(72, 86), (90, 86), (82, 108), (54, 124), (28, 128), (42, 112), (60, 96)], ribbon=-1,
    back=((72, 60), (58, 68), (46, 62), True), front=((98, 60), (110, 70), (118, 70), False),
    flag=((118, 70), -35), flag_behind=False, ring=((146, 28), 10))
FORMATION_SLAIN = with_(
    SWORD_SLAIN, back=((76, 86), (72, 102), (80, 116), False), front=((98, 88), (106, 104), (100, 116), False),
    flag=((134, 112), -10), limp=True, head=closed_eyes(lc.formation_head))
FORMATION_VICTORY = with_(
    FORMATION_IDLE, tilt=0, speed=[], back=((64, 60), (54, 44), (50, 28), False),
    front=((94, 60), (110, 52), (121, 44), False), flag=((122, 54), 0))


def formation_poses():
    idle = [formation_draw(with_(shift(FORMATION_IDLE, UPPER, 0, d), wave=w))
            for d, w in ((0, 0), (1, 2), (2, 3), (1, 1))]
    attack = [formation_draw(with_(reach(FORMATION_ATTACK, "front", dx, -dx // 2),
                                   flag=((118 + dx, 70 - dx // 2), -35), wave=w, ring=((146 + dx, 28), r)))
              for dx, w, r in ((0, 2, 8), (2, 4, 11), (4, 3, 14), (2, 1, 11))]
    slain = [formation_draw(shift(FORMATION_SLAIN, ["shoulders", "neck", "back"], 0, d)) for d in (0, 0, 1, 1)]
    victory = [hop(formation_draw(with_(FORMATION_VICTORY, wave=w)), -d) for d, w in ((0, 3), (2, 5), (3, 4), (2, 2))]
    return idle, attack, slain, victory


# MARK: Fang Wolf (160, facing left)

def foot(p, paw, t, line):
    x, y = paw
    p.poly([(x - 9, y - 3), (x + 5, y - 3), (x + 7, y + 3), (x - 11, y + 3)], t, line)


def wolf_draw(q):
    """lantern_art.fang_wolf as a rig. `body` moves the body, head and tail (drawn at the M37
    coordinates); legs are (hip at the M37 coordinates, knee, paw) with knee and paw placed
    directly; `tail` turns the tail about its root; `jaw` opens the mouth by degrees."""
    p = Pen(160)
    fur, dark, pale = tones("7d8394"), tones("5d6274"), tones("c9ccd6")
    bf = q["body"]
    b = XPen(p, bf)
    legs = q["legs"]

    def leg_group(name, t, shade, w):
        hip, knee, paw = legs[name]
        h = bf(*hip)
        group(p, lambda g: la.leg(g, h, knee, paw, *w, t, shade), t["line"], cut=round(h[1] + 10))

    leg_group("far_back", dark, 1, (14, 10, 8))
    leg_group("far_front", dark, -1, (14, 10, 8))
    foot(p, legs["far_back"][2], dark["shadow"], dark["line"])
    foot(p, legs["far_front"][2], dark["shadow"], dark["line"])

    tf = then(xf((108, 88), q.get("tail", 0)), bf)

    def tail(g):
        g.poly([(108, 88), (130, 66), (144, 44), (150, 52), (146, 70), (134, 90), (116, 104)], fur["base"])
        g.poly([(140, 48), (150, 52), (146, 70), (138, 62)], fur["shadow"])
        g.poly([(144, 44), (148, 40), (151, 52)], pale["base"])
    la.group(p, lambda g: tail(XPen(g, tf)), fur["line"])

    def torso(g):
        g.poly([(46, 80), (56, 68), (62, 72), (66, 62), (72, 70), (78, 60), (84, 70), (100, 70), (118, 78),
                (124, 94), (116, 112), (92, 116), (64, 114), (48, 104)], fur["base"])
        g.poly([(40, 62), (58, 56), (68, 64), (66, 80), (54, 88), (40, 84)], fur["base"])
        g.poly([(42, 62), (30, 64), (20, 68), (16, 71), (18, 74), (30, 74), (42, 76)], fur["base"])
        g.poly([(92, 104), (116, 98), (124, 94), (116, 112), (92, 116), (64, 114), (60, 108)], fur["shadow"])
        g.poly([(56, 104), (80, 108), (92, 104), (80, 116), (64, 114)], pale["base"])
        g.poly([(30, 70), (18, 72), (18, 74), (30, 74), (42, 76), (42, 70)], pale["base"])
    group(b, torso, fur["line"])
    for a, c in (((70, 80), (74, 88)), ((84, 78), (88, 86)), ((100, 82), (104, 90))):
        b.line([a, c], fur["line"])
    b.line([(56, 74), (64, 66), (72, 64)], fur["light"])
    b.line([(22, 67), (33, 65)], fur["light"])
    b.line([(46, 74), (60, 70)], fur["light"])
    leg_group("near_front", fur, -1, (15, 11, 9))
    leg_group("near_back", fur, 1, (16, 11, 9))
    foot(p, legs["near_front"][2], pale["base"], pale["line"])
    foot(p, legs["near_back"][2], pale["base"], pale["line"])
    # Ears, nose, an opening jaw, fangs, eye.
    b.poly([(58, 56), (64, 44), (70, 60)], fur["shadow"], fur["line"])
    b.poly([(50, 58), (54, 46), (60, 58)], fur["base"], fur["line"])
    b.poly([(54, 50), (56, 54), (58, 57), (54, 57)], (217, 140, 150))
    b.poly([(14, 69), (18, 69), (18, 73), (14, 73)], OUTLINE)
    j = XPen(p, then(xf((42, 78), q.get("jaw", 0)), bf))
    mouth = [bf(20, 75), bf(42, 76), j.f(42, 78), j.f(22, 80)]
    Pen.poly(p, mouth, le.MOUTH)
    if q.get("jaw", 0) > 8:
        Pen.poly(p, [j.f(24, 79), j.f(38, 78), j.f(36, 81), j.f(26, 82)], (217, 120, 140))
    j.poly([(42, 78), (30, 79), (22, 81), (26, 84), (42, 86)], pale["shadow"], pale["line"])
    for x in (24, 32):
        b.poly([(x, 75), (x + 3, 75), (x + 1, 79)], le.FANG, OUTLINE)
    j.poly([(30, 80), (33, 80), (31, 77)], le.FANG, OUTLINE)
    if q.get("eye", "open") == "open":
        b.poly([(42, 66), (48, 64), (48, 68), (43, 69)], (247, 209, 78), OUTLINE)
        b.px(45, 66, OUTLINE)
        b.line([(40, 63), (50, 62)], OUTLINE)
    else:
        b.line([(42, 67), (45, 68), (48, 66)], OUTLINE)
    for pts in q.get("lines", []):
        Pen.line(p, pts, (230, 232, 240))
    return p.finish()


WOLF_LEGS = dict(far_back=((104, 98), (112, 128), (118, 145)), far_front=((58, 98), (48, 128), (44, 145)),
                 near_front=((66, 96), (52, 122), (40, 141)), near_back=((106, 94), (100, 124), (104, 143)))
WOLF_IDLE = dict(body=xf(), legs=WOLF_LEGS)
WOLF_ATTACK = dict(
    body=xf((85, 95), -10, (72, 88)), tail=-15, jaw=20,
    legs=dict(far_back=((104, 98), (118, 122), (134, 142)), far_front=((58, 98), (36, 112), (22, 124)),
              near_front=((66, 96), (34, 104), (16, 112)), near_back=((106, 94), (122, 114), (142, 128))))
WOLF_SLAIN = dict(
    body=xf((85, 95), 8, (80, 124)), tail=-68, jaw=-4, eye="closed",
    legs=dict(far_back=((104, 98), (120, 140), (136, 148)), far_front=((58, 98), (44, 140), (30, 148)),
              near_front=((66, 96), (42, 140), (20, 148)), near_back=((106, 94), (126, 140), (146, 148))))
WOLF_VICTORY = dict(
    body=xf((110, 110), -28, (106, 118)), tail=28, jaw=22, eye="closed",
    legs=dict(far_back=((104, 98), (110, 132), (88, 146)), far_front=((58, 98), (70, 124), (68, 146)),
              near_front=((66, 96), (60, 124), (56, 146)), near_back=((106, 94), (120, 130), (98, 146))))


def wolf_poses():
    def breathe(d, t):
        legs = {k: (h, kn, pw) for k, (h, kn, pw) in WOLF_LEGS.items()}
        return wolf_draw(dict(body=xf((0, 0), 0, (0, d)), legs=legs, tail=t))
    idle = [breathe(d, t) for d, t in ((0, 0), (1, 3), (1, 5), (0, 3))]
    attack = []
    for dx in (0, -2, -4, -2):
        q = dict(WOLF_ATTACK, body=then(WOLF_ATTACK["body"], lambda x, y, dx=dx: (x + dx, y)),
                 lines=[[(128, y), (150 + dx, y)] for y in (60, 72, 84)])
        attack.append(wolf_draw(q))
    slain = [wolf_draw(WOLF_SLAIN)] * FRAMES
    victory = [wolf_draw(dict(WOLF_VICTORY, jaw=j)) for j in (18, 22, 25, 22)]
    return idle, attack, slain, victory


# MARK: Jade Serpent (Boss, 240, facing left)

COIL = [(156, 150), (120, 142), (70, 144), (40, 160), (52, 182), (104, 190), (160, 186), (184, 168), (170, 152),
        (134, 150), (106, 140)]
WIDTHS = [4, 14, 22, 28, 30, 30, 30, 30, 30, 30, 28, 26, 24, 20, 18, 16]


def crown(p, cx, y):
    gold, jade = tones("f7d14e"), tones("7fe0c0")
    p.poly([(cx - 10, y - 1), (cx - 9, y - 12), (cx - 4, y - 6), (cx, y - 16), (cx + 4, y - 6), (cx + 9, y - 12),
            (cx + 10, y - 1)], gold["base"], gold["line"])
    p.line([(cx - 9, y - 3), (cx + 9, y - 3)], gold["light"])
    p.ell((cx - 3, y - 10, cx + 3, y - 4), jade["base"], jade["line"])
    p.px(cx - 1, y - 9, GLINT)


def serpent_head(p, body_t, x, y, eyes="open", jaw=0, tongue=1.0, crowned=True, hood=1.0, hood_col="25613b",
                 hood_inner="7fe0c0"):
    """lantern_enemies.serpent_head with a closing eye, an opening jaw, a tongue length and a hood
    that flares with `hood`."""
    dark, jade = tones(hood_col), tones(hood_inner)
    if hood:
        h = hood
        p.poly([(x - 4, y + 6), (x - 8, y - 14 * h), (x + 2, y - 4), (x + 8, y - 22 * h), (x + 12, y - 2),
                (x + 22 * h, y - 12 * h), (x + 18, y + 12), (x + 6, y + 18)], dark["base"], dark["line"])
        p.poly([(x + 2, y - 4), (x + 8, y - 22 * h), (x + 12, y - 2)], jade["shadow"])
    if jaw:
        p.poly([(x - 34, y + 12), (x - 8, y + 12), (x - 6, y + 14 + jaw), (x - 30, y + 14 + jaw)], le.MOUTH)
        p.poly([(x - 36, y + 14 + jaw), (x - 8, y + 12 + jaw), (x + 4, y + 10), (x - 6, y + 20 + jaw),
                (x - 30, y + 20 + jaw)], body_t["shadow"], body_t["line"])
        for fx in (x - 30, x - 22):
            p.poly([(fx, y + 13 + jaw), (fx + 3, y + 13 + jaw), (fx + 1, y + 9 + jaw)], le.FANG, OUTLINE)
    p.poly([(x + 8, y), (x - 10, y - 2), (x - 30, y + 4), (x - 38, y + 10), (x - 34, y + 15), (x - 12, y + 16),
            (x + 8, y + 12)], body_t["base"], body_t["line"])
    p.poly([(x - 34, y + 13), (x - 12, y + 16), (x + 8, y + 12), (x + 6, y + 8), (x - 12, y + 11)], body_t["shadow"])
    p.line([(x - 32, y + 7), (x - 10, y + 1)], body_t["light"])
    p.line([(x - 36, y + 12), (x - 16, y + 12)], body_t["line"])
    if jaw:
        for fx in (x - 32, x - 24):
            p.poly([(fx, y + 14), (fx + 3, y + 14), (fx + 1, y + 19)], le.FANG, OUTLINE)
    if eyes == "open":
        le.eye(p, x - 20, y + 3)
        le.eye(p, x - 8, y + 2)
    else:
        for ex in (x - 20, x - 8):
            p.line([(ex, y + 4), (ex + 2, y + 5), (ex + 4, y + 4)], OUTLINE)
    p.px(x - 35, y + 9, OUTLINE)
    if tongue:
        ty = y + 13 + jaw // 2
        tip = x - 38 - 10 * tongue
        p.line([(x - 38, ty), (tip, ty + 3)], RED, 2)
        p.line([(tip, ty + 3), (tip - 5, ty)], RED)
        p.line([(tip, ty + 3), (tip - 5, ty + 7)], RED)
    if crowned:
        crown(p, x - 12, y)


def serpent_draw(q):
    """The Coiled Matriarch on the 240 frame: the coil stays, the neck follows `neck` control points
    and the head sits at `head` (drawn at the 200-pixel M37 coordinates, then moved to the frame)."""
    base = Pen(240)
    p = XPen(base, lambda x, y: (x + 20, y + 30))
    body_t = tones(q.get("body", "3f9b4b"))
    le.body_tube(p, COIL + q["neck"], WIDTHS, body_t, q.get("belly", "bfe3a0"), spines=q.get("spines", "7fe0c0"))
    hx, hy = q["head"]
    serpent_head(p, body_t, hx, hy, q.get("eyes", "open"), q.get("jaw", 0), q.get("tongue", 1.0),
                 not q.get("crown_fallen"), q.get("hood", 1.0), q.get("hood_col", "25613b"),
                 q.get("spines", "7fe0c0"))
    for draw in q.get("extra", []):
        draw(p)
    if q.get("crown_fallen"):
        crown(XPen(base, xf((0, 0), 30, (44, 214))), 0, 0)
    for sx, sy in q.get("sparkles", []):
        la.sparkle(p, sx, sy, r=3)
    return base.finish()


SERPENT_IDLE = dict(neck=[(92, 116), (94, 88), (106, 66), (120, 52), (128, 42)], head=(132, 34))
SERPENT_ATTACK = dict(neck=[(94, 120), (84, 100), (72, 88), (62, 84), (56, 86)], head=(60, 78), jaw=7, tongue=1.6)
SERPENT_SLAIN = dict(neck=[(96, 132), (80, 142), (62, 150), (48, 160), (40, 168)], head=(46, 166), eyes="closed",
                     tongue=0, crown_fallen=True)
SERPENT_VICTORY = dict(neck=[(98, 118), (96, 88), (104, 60), (116, 40), (126, 24), (132, 12)], head=(136, 4),
                       hood=1.3, tongue=1.2, sparkles=[(164, -4), (94, 0), (176, 30)])


def sway(neck, head, dx):
    """Move the neck's control points by a growing share of dx toward the head."""
    n = len(neck)
    return [(x + dx * (i + 1) / n, y) for i, (x, y) in enumerate(neck)], (head[0] + dx, head[1])


def serpent_poses():
    idle = []
    for dx, tg in ((0, 0), (-1, 0.6), (-2, 1.0), (-1, 0)):
        neck, head = sway(SERPENT_IDLE["neck"], SERPENT_IDLE["head"], dx)
        idle.append(serpent_draw(dict(neck=neck, head=head, tongue=tg)))
    attack = []
    for dx in (0, -3, -6, -3):
        neck, head = sway(SERPENT_ATTACK["neck"], SERPENT_ATTACK["head"], dx)
        attack.append(serpent_draw(dict(SERPENT_ATTACK, neck=neck, head=head)))
    slain = [serpent_draw(SERPENT_SLAIN)] * FRAMES
    victory = []
    for dx, tg in ((0, 1.2), (1, 0.6), (2, 1.2), (1, 0)):
        neck, head = sway(SERPENT_VICTORY["neck"], SERPENT_VICTORY["head"], dx)
        victory.append(serpent_draw(dict(SERPENT_VICTORY, neck=neck, head=head, tongue=tg)))
    return idle, attack, slain, victory


# MARK: Items at 64 pixels to a cell

class ScaledDraw:
    """An ImageDraw that scales every coordinate by k, so a drawing made for an 80-pixel canvas
    (lantern_art's Items, which run past their 64-pixel cell) is drawn again, as shapes, at 64."""

    def __init__(self, d, k):
        self.d, self.k = d, k

    def _pts(self, v):
        k = self.k
        if v and isinstance(v[0], (tuple, list)):
            return [(x * k, y * k) for x, y in v]
        return [c * k for c in v]

    def _w(self, kw):
        if "width" in kw:
            kw["width"] = max(1, round(kw["width"] * self.k))
        return kw

    def polygon(self, pts, **kw):
        self.d.polygon(self._pts(pts), **kw)

    def ellipse(self, box, **kw):
        self.d.ellipse(self._pts(box), **self._w(kw))

    def line(self, pts, **kw):
        self.d.line(self._pts(pts), **self._w(kw))

    def point(self, xy, **kw):
        self.d.point(self._pts([xy]), **kw)

    def arc(self, box, a, b, **kw):
        self.d.arc(self._pts(box), a, b, **self._w(kw))

    def chord(self, box, a, b, **kw):
        self.d.chord(self._pts(box), a, b, **self._w(kw))

    def pieslice(self, box, a, b, **kw):
        self.d.pieslice(self._pts(box), a, b, **self._w(kw))

    def rectangle(self, box, **kw):
        self.d.rectangle(self._pts(box), **self._w(kw))


ITEM_SCALE = 0.8  # lantern_art draws Items on 80 pixels to a cell; the game's cell is 64
ITEMS = ["rusty_jian", "fire_pill", "fireball_scroll", "command_flag"]


def item_art(item_id):
    """A Lantern Item at 64 pixels to a cell: lantern_art's drawing redrawn at 0.8 scale."""
    def scaled_pen(w=lc.S, h=None):
        p = Pen(round(w * ITEM_SCALE), round((h or w) * ITEM_SCALE))
        p.d = ScaledDraw(p.d, ITEM_SCALE)
        return p
    saved = la.Pen
    la.Pen = scaled_pen
    try:
        return la.SUBJECTS[item_id]()
    finally:
        la.Pen = saved


# MARK: All subjects

# id, name, frame size, draw-poses function, direction away from the enemy
SUBJECTS = [
    ("cultivator_sword", "Sword Disciple", 160, sword_poses, -1),
    ("cultivator_alchemy", "Alchemy Disciple", 160, alchemy_poses, -1),
    ("cultivator_mage", "Mage Disciple", 160, mage_poses, -1),
    ("cultivator_formation", "Formation Disciple", 160, formation_poses, -1),
    ("fang_wolf", "Fang Wolf", 160, wolf_poses, 1),
    ("boss_jade_serpent", "Jade Serpent Matriarch", 240, serpent_poses, 1),
]


def poses(fn, back):
    """{Pose: 4 frames} for one subject, facing as in the arena."""
    idle, attack, slain, victory = fn()
    hit, afflicted = reactions(idle[0], back)
    out = dict(idle=idle, attack=attack, hit=hit, afflicted=afflicted, slain=slain, victory=victory)
    assert all(len(v) == FRAMES for v in out.values())
    return out


# MARK: Contact sheets

BG, PANEL, TEXT, DIM = (34, 30, 48), (48, 42, 66), (236, 230, 214), (150, 140, 170)


def label(d, xy, s, col=TEXT, scale=2):
    """Default bitmap font, drawn at `scale` by drawing small and pasting up is overkill here; the
    default font is 1x and readable on a 1x sheet, so text is drawn on the sheet before scaling."""
    d.text(xy, s, fill=col)


def subject_sheet(name, size, frames):
    """One subject: a row per Pose, a column per frame, at 1x, then doubled."""
    lw, gap, top = 64, 6, 18
    w = lw + FRAMES * (size + gap) + gap
    h = top + len(POSES) * (size + gap) + gap
    img = Image.new("RGBA", (w, h), BG + (255,))
    d = ImageDraw.Draw(img)
    d.text((6, 4), f"{name}  ({size} px frame, 4 frames per Pose)", fill=TEXT)
    for r, pose in enumerate(POSES):
        y = top + r * (size + gap)
        d.text((6, y + size // 2 - 5), pose, fill=TEXT if pose in ("idle", "attack", "slain", "victory") else DIM)
        for c, fr in enumerate(frames[pose]):
            x = lw + c * (size + gap)
            d.rectangle((x, y, x + size - 1, y + size - 1), fill=PANEL + (255,))
            img.alpha_composite(fr, (x, y))
    return img.resize((w * 2, h * 2), Image.NEAREST)


def key_sheet(all_frames):
    """Every subject's six Poses (frame 1) side by side at 1x, Bosses at their bigger frame."""
    lw, gap = 120, 6
    rows = [(name, size, fr) for (_, name, size, _, _), fr in all_frames]
    w = lw + len(POSES) * (240 + gap) + gap
    h = 18 + sum(s + gap for _, s, _ in rows) + gap
    img = Image.new("RGBA", (w, h), BG + (255,))
    d = ImageDraw.Draw(img)
    for c, pose in enumerate(POSES):
        d.text((lw + c * (240 + gap) + 4, 4), pose, fill=TEXT)
    y = 18
    for name, size, fr in rows:
        d.text((6, y + size // 2 - 5), name, fill=TEXT)
        for c, pose in enumerate(POSES):
            x = lw + c * (240 + gap) + (240 - size) // 2
            d.rectangle((x, y, x + size - 1, y + size - 1), fill=PANEL + (255,))
            img.alpha_composite(fr[pose][0], (x, y))
        y += size + gap
    return img


def animation(all_frames, out):
    """An animated GIF at 6 frames a second: a row per subject, a column per Pose."""
    gap, size = 6, 240
    rows = [(size_, fr) for (_, _, size_, _, _), fr in all_frames]
    w = len(POSES) * (size + gap) + gap
    h = sum(s + gap for s, _ in rows) + gap + 16
    shots = []
    for k in range(FRAMES):
        img = Image.new("RGBA", (w, h), BG + (255,))
        d = ImageDraw.Draw(img)
        for c, pose in enumerate(POSES):
            d.text((gap + c * (size + gap) + 4, 3), pose, fill=TEXT)
        y = 16
        for s, fr in rows:
            for c, pose in enumerate(POSES):
                x = gap + c * (size + gap) + (size - s) // 2
                d.rectangle((x, y, x + s - 1, y + s - 1), fill=PANEL + (255,))
                img.alpha_composite(fr[pose][k], (x, y))
            y += s + gap
        shots.append(img.convert("RGB").convert("P", palette=Image.ADAPTIVE, colors=255))
    shots[0].save(out, save_all=True, append_images=shots[1:], duration=1000 // 6, loop=0)


def main(out_dir):
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    all_frames = []
    for sid, name, size, fn, back in SUBJECTS:
        fr = poses(fn, back)
        all_frames.append(((sid, name, size, fn, back), fr))
        subject_sheet(name, size, fr).save(out / f"poses-{sid}.png")
    key_sheet(all_frames).save(out / "poses-key.png")
    animation(all_frames, out / "poses.gif")
    print("wrote", len(all_frames), "subject sheets, poses-key.png and poses.gif to", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/m38")
