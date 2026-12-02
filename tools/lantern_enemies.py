"""Lantern pixel enemy designs (GDD 14y, M37 concept art). Nothing here goes into the game.

Three design options for each M37 enemy, in the style approved for the Disciples and Items
(tools/lantern_cultivators.py, tools/lantern_art.py): hand-placed light, base and purple-shifted
shadow tones, colored line art inside and the game's navy outline round the silhouette, quiet
faces. Enemies face left, toward the Cultivator.

- Fang Wolf (160 x 160): A. Spirit Wolf, B. Dire Wolf, C. Howling Wolf.
- Jade Serpent Matriarch, a Boss (200 x 200): A. Coiled Matriarch, B. Serpent Empress, C. Jade
  Dragon-Serpent.

Bodies, necks and tails are tubes along smooth curves (`tube`), so the forms read as organic.
"""
import math

from lantern_cultivators import OUTLINE, Pen, hexrgb, mix, tones

GLINT = (255, 252, 236)
EYE_GOLD = (247, 209, 78)
JADE_GLOW = (127, 224, 192)
RED = (217, 71, 61)
MOUTH = (140, 37, 51)
FANG = (246, 241, 232)


# MARK: Curves

def spline(ctrl, n=48):
    """A Catmull-Rom curve through the control points, as n + 1 samples with a parameter 0..1."""
    pts = [ctrl[0]] + list(ctrl) + [ctrl[-1]]
    segs = len(ctrl) - 1
    out = []
    for k in range(n + 1):
        u = k / n * segs
        i = min(int(u), segs - 1)
        t = u - i
        p0, p1, p2, p3 = pts[i], pts[i + 1], pts[i + 2], pts[i + 3]
        out.append(tuple(0.5 * ((2 * b) + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t * t
                                + (-a + 3 * b - 3 * c + d) * t ** 3) for a, b, c, d in zip(p0, p1, p2, p3)))
    return out


def widths_at(widths, n):
    segs = len(widths) - 1
    return [widths[min(int(k / n * segs), segs - 1)] + (widths[min(int(k / n * segs), segs - 1) + 1]
            - widths[min(int(k / n * segs), segs - 1)]) * (k / n * segs - min(int(k / n * segs), segs - 1))
            for k in range(n + 1)]


def tube(p, ctrl, widths, t, light=1, belly=None, bands=0, n=48, spines=None):
    """A tube along a smooth curve: base color with a line, a shadow along one side, a highlight
    along the other (`light` +1 or -1 picks the side), and optionally a belly band with cross plates
    on the shadow side and spines along the lit side. Returns the samples and the normals."""
    s = spline(ctrl, n)
    w = widths_at(widths, n)
    norms = []
    for k in range(n + 1):
        a, b = s[max(0, k - 1)], s[min(n, k + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        l = math.hypot(dx, dy) or 1
        norms.append((-dy / l, dx / l))
    side = lambda k, f: (s[k][0] + norms[k][0] * w[k] / 2 * f, s[k][1] + norms[k][1] * w[k] / 2 * f)
    if spines:
        sc = tones(spines)
        for k in range(4, n - 2, 5):
            base_a, base_b = side(k - 2, light * 0.9), side(k + 2, light * 0.9)
            tip = side(k, light * 1.9)  # the lit side is the back; the belly is on the other
            p.poly([base_a, tip, base_b], sc["base"], sc["line"])
    p.poly([side(k, 1) for k in range(n + 1)] + [side(k, -1) for k in range(n, -1, -1)], t["base"], t["line"])
    p.poly([side(k, -light) for k in range(n + 1)] + [side(k, -light * 0.35) for k in range(n, -1, -1)],
           t["shadow"])
    if belly:
        bt = tones(belly)
        p.poly([side(k, -light * 0.95) for k in range(n + 1)] + [side(k, -light * 0.3) for k in range(n, -1, -1)],
               bt["base"])
        for k in range(2, n, max(2, n // max(1, bands))) if bands else ():
            p.line([side(k, -light * 0.95), side(k, -light * 0.3)], bt["line"])
    p.line([side(k, light * 0.55) for k in range(2, n - 1)], t["light"], 2)
    p.line([side(k, 1) for k in range(n + 1)], t["line"])
    p.line([side(k, -1) for k in range(n + 1)], t["line"])
    return s, norms


def body_tube(p, ctrl, widths, t, belly, spines=None, bands=24, n=160):
    """One continuous body painted from the first control point to the last, one short segment at a
    time, so later parts of the body pass in front of earlier ones with no seam anywhere along it.
    Lighting follows the curve: the shadow falls on the side facing down and right, the highlight on
    the side facing up and left, and the belly band slides round to whichever side faces down and
    toward the viewer's left (the ground on a coil, the front on a rising neck), so it never jumps
    sides at a turn. Spines run along the back only where the body rises (the neck)."""
    s = spline(ctrl, n)
    w = widths_at(widths, n)
    norms = []
    for k in range(n + 1):
        a, b = s[max(0, k - 1)], s[min(n, k + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        l = math.hypot(dx, dy) or 1
        norms.append((-dy / l, dx / l))
    side = lambda k, f: (s[k][0] + norms[k][0] * w[k] / 2 * f, s[k][1] + norms[k][1] * w[k] / 2 * f)
    bt, sc = tones(belly), tones(spines) if spines else None
    clamp = lambda v: max(-1.0, min(1.0, v))
    for k in range(n):
        j = k + 1
        nx, ny = norms[k]
        down_right = nx * 0.6 + ny * 0.8          # > 0: the +1 side faces the shadow
        to_belly = clamp((nx * -0.7 + ny * 0.7) * 1.6)  # where the belly sits, -1..1 across the body
        sh = 1 if down_right > 0 else -1
        quad = lambda f0, f1: [side(k, f0), side(j, f0), side(j, f1), side(k, f1)]
        if sc and abs(nx) > 0.75 and k % 6 == 0 and n * 0.65 < k < n - 6:  # spines only on the rising neck
            back = -1 if to_belly > 0 else 1
            p.poly([side(k, back * 0.8), side(k + 3, back * 1.9), side(k + 6, back * 0.8)], sc["base"], sc["line"])
        p.poly(quad(1.0, -1.0), t["base"])
        p.poly(quad(sh * 1.0, sh * 0.4), t["shadow"])
        c0, c1 = 0.6 * to_belly - 0.3, 0.6 * to_belly + 0.3
        if w[k] > 8:
            p.poly(quad(max(-0.92, c0), min(0.92, c1)), bt["base"])
            if k % max(2, n // bands) == 0:
                p.line([side(k, max(-0.92, c0)), side(k, min(0.92, c1))], bt["line"])
        p.line([side(k, -sh * 0.6), side(j, -sh * 0.6)], t["light"])
        p.line([side(k, 1), side(j, 1)], t["line"])
        p.line([side(k, -1), side(j, -1)], t["line"])
    p.ell((s[-1][0] - 1, s[-1][1] - 1, s[-1][0] + 1, s[-1][1] + 1), t["line"])


def wisp(p, x, y, h, col=JADE_GLOW):
    """A small spirit flame rising from (x, y), h pixels tall."""
    c = tones(col)
    p.poly([(x - h * 0.3, y), (x - h * 0.2, y - h * 0.5), (x + h * 0.05, y - h), (x + h * 0.15, y - h * 0.55),
            (x + h * 0.3, y)], c["base"], c["line"])
    p.poly([(x - h * 0.1, y), (x, y - h * 0.55), (x + h * 0.12, y)], c["light"])


def eye(p, x, y, col=EYE_GOLD, w=4):
    p.poly([(x, y), (x + w, y - 1), (x + w, y + 2), (x + 1, y + 2)], col, OUTLINE)
    p.px(x + w - 2, y, OUTLINE)


# MARK: Fang Wolf options (160 x 160, ground at 150)
#
# Wolves are drawn as hand-placed parts like the Items: far legs in the dark tone, then the body,
# then the near legs over it, each with its own shading.

def part(p, pts, t, shade=None, light=None):
    p.poly(pts, t["base"], t["line"])
    if shade:
        p.poly(shade, t["shadow"])
    if light:
        p.line(light, t["light"], 2)


def claws(p, x, y, n=3):
    for c in range(n):
        p.poly([(x + c * 4, y), (x + c * 4 + 2, y), (x + c * 4 - 1, y + 4)], FANG, OUTLINE)


def spirit_wolf():
    """A. Spirit Wolf: lean and pale, low in a prowl, jade spirit wisps along its back and tail and a
    jade eye."""
    p = Pen(160)
    fur, pale, dark = tones("aab3c8"), tones("e4e8f0"), tones("7a8299")
    part(p, [(66, 102), (74, 102), (74, 130), (76, 146), (66, 148), (66, 130)], dark)
    part(p, [(112, 104), (122, 106), (120, 120), (126, 132), (126, 146), (116, 147), (116, 132), (110, 118)], dark)
    part(p, [(132, 84), (140, 70), (146, 56), (150, 46), (155, 50), (153, 64), (146, 80), (138, 92)], fur,
         shade=[(150, 52), (155, 50), (153, 64), (146, 80), (140, 84)], light=[(138, 76), (146, 58)])
    part(p, [(14, 76), (24, 72), (36, 68), (44, 62), (72, 66), (90, 70), (110, 72), (124, 76), (134, 84), (136, 96),
             (120, 104), (100, 106), (84, 106), (66, 104), (48, 104), (40, 96), (36, 88), (26, 84), (16, 80)], fur,
         shade=[(136, 92), (120, 104), (100, 106), (84, 106), (66, 104), (70, 98), (92, 100), (118, 96)],
         light=[(46, 64), (72, 68), (110, 74)])
    part(p, [(36, 88), (46, 84), (54, 94), (48, 104), (42, 98)], pale)
    p.poly([(14, 76), (24, 75), (34, 78), (26, 84), (16, 80)], pale["base"])
    for x, y in ((44, 104), (50, 106), (56, 104)):
        p.poly([(x, y), (x + 4, y), (x + 2, y + 5)], pale["base"], pale["line"])
    part(p, [(54, 100), (64, 100), (62, 130), (62, 146), (52, 148), (54, 130)], fur,
         shade=[(60, 104), (64, 100), (62, 130), (62, 146), (58, 146)])
    part(p, [(110, 84), (130, 86), (136, 98), (126, 110), (124, 120), (130, 132), (130, 146), (120, 148), (120, 134),
             (114, 120), (106, 102)], fur, shade=[(128, 92), (136, 98), (126, 110), (124, 120), (130, 132),
                                               (130, 146), (126, 146)], light=[(112, 88), (124, 88)])
    for x in (52, 120):
        p.ell((x - 2, 143, x + 10, 150), pale["base"], pale["line"])
    # Ears, eye, nose, mouth.
    part(p, [(46, 62), (52, 46), (58, 60)], fur)
    p.poly([(51, 52), (52, 50), (55, 58)], (217, 150, 160))
    part(p, [(58, 62), (64, 48), (68, 64)], fur, shade=[(64, 52), (68, 64), (64, 64)])
    p.poly([(11, 74), (16, 74), (16, 78), (11, 78)], OUTLINE)
    p.line([(18, 81), (30, 83)], OUTLINE)
    eye(p, 36, 72, JADE_GLOW)
    p.line([(34, 70), (42, 68)], OUTLINE)
    for x, y, h in ((76, 68, 12), (92, 70, 16), (108, 72, 12), (150, 46, 18), (155, 56, 10)):
        wisp(p, x, y, h)
    return p.finish()


def dire_wolf():
    """B. Dire Wolf: heavy and dark, a spiky mane over its shoulders, head low in a snarl, a red eye
    with a scar across it, claws out, a short tail held low."""
    p = Pen(160)
    fur, pale, dark, mane = tones("5d6274"), tones("b9bdc9"), tones("40445a"), tones("4c5064")
    part(p, [(64, 108), (76, 108), (76, 130), (80, 146), (66, 148), (66, 130)], dark)
    part(p, [(120, 106), (134, 108), (132, 122), (138, 146), (124, 148), (124, 126)], dark)
    part(p, [(136, 88), (146, 98), (152, 114), (146, 118), (140, 104), (132, 96)], fur,
         shade=[(146, 98), (152, 114), (146, 118), (144, 104)])
    part(p, [(12, 96), (22, 90), (34, 86), (42, 80), (60, 72), (96, 68), (114, 72), (128, 78), (138, 88), (140, 100),
             (124, 112), (100, 114), (78, 112), (56, 110), (44, 106), (38, 100), (30, 104), (18, 102)], fur,
         shade=[(140, 96), (124, 112), (100, 114), (78, 112), (56, 110), (62, 104), (100, 106), (130, 100)],
         light=[(100, 72), (126, 80)])
    # Mane in spiky tufts over the neck and shoulders.
    part(p, [(40, 84), (46, 76), (52, 80), (58, 70), (64, 78), (70, 66), (76, 76), (84, 68), (90, 78), (98, 72),
             (100, 88), (84, 98), (64, 100), (48, 96)], mane,
         shade=[(84, 98), (100, 88), (98, 72), (92, 80)], light=[(58, 72), (60, 80)])
    p.line([(70, 68), (72, 78)], mane["light"], 2)
    part(p, [(44, 104), (62, 104), (60, 128), (64, 146), (46, 148), (48, 128)], fur,
         shade=[(56, 106), (62, 104), (60, 128), (64, 146), (58, 146)])
    part(p, [(108, 84), (138, 88), (142, 102), (132, 116), (134, 146), (118, 148), (120, 130), (112, 116), (104, 100)],
         fur, shade=[(134, 92), (142, 102), (132, 116), (134, 146), (128, 146)], light=[(110, 88), (130, 88)])
    for x in (46, 118):
        p.ell((x - 2, 142, x + 16, 150), dark["base"], dark["line"])
        claws(p, x - 1, 147, 4)
    # Snarl: the jaw dropped, the mouth red, fangs top and bottom.
    p.poly([(14, 100), (36, 100), (40, 104), (34, 110), (20, 108)], pale["shadow"], pale["line"])
    p.poly([(16, 99), (38, 100), (34, 105), (20, 104)], MOUTH)
    for x in (20, 28):
        p.poly([(x, 98), (x + 3, 98), (x + 1, 103)], FANG, OUTLINE)
    p.poly([(24, 106), (27, 106), (25, 102)], FANG, OUTLINE)
    p.poly([(9, 93), (14, 93), (14, 97), (9, 97)], OUTLINE)
    p.line([(16, 92), (32, 88)], fur["light"])
    part(p, [(42, 82), (56, 72), (52, 84)], fur)
    eye(p, 32, 89, (232, 80, 70))
    p.line([(30, 86), (38, 84)], OUTLINE)
    p.line([(32, 82), (38, 96)], (200, 120, 130), 2)
    return p.finish()


def howling_wolf():
    """C. Howling Wolf: sat back on its haunches, head thrown up to howl with its eyes shut, a pale
    ruff on its chest, front legs straight, tail curled round on the ground."""
    p = Pen(160)
    fur, pale, dark = tones("7d8394"), tones("d6d9e2"), tones("5d6274")
    part(p, [(110, 138), (132, 140), (148, 132), (150, 120), (144, 116), (142, 126), (130, 132), (112, 132)], fur,
         shade=[(132, 140), (148, 132), (150, 124), (140, 132)])
    part(p, [(76, 104), (86, 104), (86, 146), (76, 146)], dark)
    part(p, [(66, 60), (86, 60), (94, 80), (106, 96), (122, 106), (130, 124), (128, 144), (102, 148), (78, 146),
             (66, 128), (62, 108), (62, 88), (64, 72)], fur,
         shade=[(106, 104), (122, 106), (130, 124), (128, 144), (106, 146), (114, 126)],
         light=[(88, 70), (100, 90), (116, 102)])
    p.d.arc((92, 104, 132, 150), 150, 250, fill=fur["line"] + (255,), width=1)
    part(p, [(62, 72), (70, 68), (76, 84), (72, 96), (68, 90), (64, 100), (60, 88)], pale,
         shade=[(70, 84), (76, 84), (72, 96)])
    part(p, [(64, 102), (76, 102), (76, 140), (78, 148), (62, 148), (64, 136)], fur,
         shade=[(72, 104), (76, 102), (76, 140), (78, 148), (74, 148)])
    p.ell((60, 143, 80, 150), pale["base"], pale["line"])
    # Head up: skull, ear back, upper and lower jaw open to the sky.
    part(p, [(84, 40), (98, 34), (94, 50)], fur, shade=[(92, 38), (98, 34), (94, 50)])
    part(p, [(64, 42), (76, 36), (90, 40), (94, 54), (86, 64), (70, 64), (64, 54)], fur,
         shade=[(86, 48), (94, 54), (86, 64), (80, 62)])
    part(p, [(66, 44), (58, 30), (52, 20), (56, 17), (64, 24), (78, 38)], fur, light=[(58, 22), (70, 38)])
    part(p, [(64, 52), (56, 42), (50, 34), (54, 32), (62, 40), (72, 50)], pale, shade=[(56, 42), (50, 34), (54, 40)])
    p.poly([(56, 30), (52, 26), (52, 33), (60, 42), (66, 46), (64, 40)], MOUTH)
    p.poly([(50, 15), (55, 15), (55, 20), (50, 20)], OUTLINE)
    p.line([(76, 44), (82, 46)], OUTLINE, 2)
    for k, (x, y) in enumerate(((36, 12), (30, 22), (38, 30))):
        p.d.arc((x - 6 - k * 2, y - 6 - k * 2, x + 6 + k * 2, y + 6 + k * 2), 120, 240,
                fill=(200, 210, 240, 255), width=1)
    return p.finish()


# MARK: Jade Serpent options (200 x 200, ground at 192)

def serpent_head(p, body, x, y, crown=True, hood=True):
    """A serpent's head facing left with the back of the skull at (x, y): a hood frill, a wedge
    head, two gold eyes, a forked tongue and a jade-and-gold crown."""
    dark, gold, jade = tones("25613b"), tones("f7d14e"), tones("7fe0c0")
    if hood:
        p.poly([(x - 4, y + 6), (x - 8, y - 14), (x + 2, y - 4), (x + 8, y - 22), (x + 12, y - 2), (x + 22, y - 12),
                (x + 18, y + 12), (x + 6, y + 18)], dark["base"], dark["line"])
        p.poly([(x + 2, y - 4), (x + 8, y - 22), (x + 12, y - 2)], jade["shadow"])
    p.poly([(x + 8, y), (x - 10, y - 2), (x - 30, y + 4), (x - 38, y + 10), (x - 34, y + 15), (x - 12, y + 16),
            (x + 8, y + 12)], body["base"], body["line"])
    p.poly([(x - 34, y + 13), (x - 12, y + 16), (x + 8, y + 12), (x + 6, y + 8), (x - 12, y + 11)], body["shadow"])
    p.line([(x - 32, y + 7), (x - 10, y + 1)], body["light"])
    p.line([(x - 36, y + 12), (x - 16, y + 12)], body["line"])
    eye(p, x - 20, y + 3)
    eye(p, x - 8, y + 2)
    p.px(x - 35, y + 9, OUTLINE)
    p.line([(x - 38, y + 13), (x - 48, y + 16)], RED, 2)
    p.line([(x - 48, y + 16), (x - 53, y + 13)], RED)
    p.line([(x - 48, y + 16), (x - 53, y + 20)], RED)
    if crown:
        cx = x - 12
        p.poly([(cx - 10, y - 1), (cx - 9, y - 12), (cx - 4, y - 6), (cx, y - 16), (cx + 4, y - 6), (cx + 9, y - 12),
                (cx + 10, y - 1)], gold["base"], gold["line"])
        p.line([(cx - 9, y - 3), (cx + 9, y - 3)], gold["light"])
        p.ell((cx - 3, y - 10, cx + 3, y - 4), jade["base"], jade["line"])
        p.px(cx - 1, y - 9, GLINT)


def coiled_matriarch():
    """A. Coiled Matriarch: today's coil made of one tapering body, wound on the ground and rearing up
    in an S to look down at the Cultivator, with belly plates up the neck and jade spines down its
    neck. The whole body is one continuous tube (`body_tube`) painted from the tail tip to the head:
    the back of the coil first, then the front loop over it, then the top of the coil and the neck
    rising from it, so it has no seams."""
    p = Pen(200)
    body = tones("3f9b4b")
    body_tube(p, [(156, 150), (120, 142), (70, 144), (40, 160), (52, 182), (104, 190), (160, 186), (184, 168),
                  (170, 152), (134, 150), (106, 140), (92, 116), (94, 88), (106, 66), (120, 52), (128, 42)],
              [4, 14, 22, 28, 30, 30, 30, 30, 30, 30, 28, 26, 24, 20, 18, 16], body, "bfe3a0", spines="7fe0c0")
    serpent_head(p, body, 132, 34)
    return p.finish()


def serpent_empress():
    """B. Serpent Empress: a crowned serpent woman in jade robes, rising from a coiled serpent tail,
    holding a jade pearl. Long dark-green hair, a quiet face with slit pupils."""
    p = Pen(200)
    tail, robe, trim = tones("3f9b4b"), tones("2f7f63"), tones("f7d14e")
    skin, hair, jade, gold = tones("cfe8d0"), tones("1f4a3a"), tones("7fe0c0"), tones("f7d14e")
    # The tail: from the waist down into a coil on the ground, the tip curling up behind.
    tube(p, [(150, 180), (108, 190), (58, 188), (34, 174), (48, 158), (82, 162), (114, 168)],
         [28, 28, 28, 26, 24, 22, 20], tail, light=1, belly="9fd08a", bands=10)
    tube(p, [(100, 120), (104, 148), (124, 170), (156, 178), (180, 160), (184, 136), (174, 124)],
         [34, 34, 32, 26, 18, 10, 4], tail, light=-1, belly="bfe3a0", bands=12)
    # Hair falling behind the shoulders.
    p.poly([(84, 40), (96, 26), (112, 26), (122, 42), (126, 80), (132, 104), (118, 96), (104, 70), (90, 70),
            (80, 96), (70, 100), (78, 70)], hair["shadow"], hair["line"])
    # Robe: a fitted upper body with long hanging sleeves, flaring into the tail at the waist.
    p.poly([(88, 56), (114, 56), (120, 74), (116, 108), (122, 124), (80, 124), (86, 108), (82, 74)],
           robe["base"], robe["line"])
    p.poly([(104, 58), (114, 56), (120, 74), (116, 108), (122, 124), (104, 124)], robe["shadow"])
    p.poly([(94, 56), (108, 56), (101, 72)], skin["base"], skin["line"])
    p.line([(94, 56), (106, 78)], trim["base"], 2)
    p.poly([(82, 104), (122, 104), (122, 112), (82, 112)], trim["base"], trim["line"])
    p.line([(83, 105), (121, 105)], trim["light"])
    # Far arm raised, holding a jade pearl; near arm's long sleeve hanging.
    p.poly([(112, 60), (128, 62), (138, 48), (146, 52), (134, 72), (118, 74)], robe["base"], robe["line"])
    p.ell((138, 30, 156, 48), jade["base"], jade["line"])
    p.ell((141, 33, 147, 39), jade["light"])
    p.px(150, 44, jade["shadow"])
    for x, y in ((134, 26), (160, 34), (158, 52)):
        p.line([(x - 2, y), (x + 2, y)], (220, 250, 240))
        p.line([(x, y - 2), (x, y + 2)], (220, 250, 240))
    p.ell((136, 44, 143, 51), skin["base"], skin["line"])
    p.poly([(88, 60), (78, 74), (70, 98), (66, 116), (84, 112), (90, 86)], robe["base"], robe["line"])
    p.poly([(66, 116), (84, 112), (82, 106), (68, 110)], trim["base"], trim["line"])
    p.ell((72, 108, 80, 116), skin["base"], skin["line"])
    # Head: a quiet face, slit pupils, bangs, a tall crown.
    p.poly([(96, 46), (106, 46), (106, 56), (96, 56)], skin["shadow"], skin["line"])
    p.ell((88, 24, 114, 52), skin["base"], skin["line"])
    p.poly([(108, 34), (112, 40), (110, 48), (104, 50)], skin["shadow"])
    p.poly([(86, 36), (88, 26), (98, 20), (110, 22), (116, 30), (116, 40), (110, 32), (104, 36), (98, 30), (92, 36)],
           hair["base"], hair["line"])
    for ex in (95, 106):
        p.poly([(ex - 2, 39), (ex + 2, 39), (ex + 2, 42), (ex - 2, 42)], EYE_GOLD, OUTLINE)
        p.line([(ex, 39), (ex, 42)], OUTLINE)
    p.line([(98, 47), (103, 47)], MOUTH)
    p.poly([(90, 22), (92, 8), (97, 16), (101, 2), (105, 16), (110, 8), (112, 22)], gold["base"], gold["line"])
    p.line([(91, 20), (111, 20)], gold["light"])
    p.ell((98, 10, 104, 16), jade["base"], jade["line"])
    p.px(100, 11, GLINT)
    return p.finish()


def dragon_serpent():
    """C. Jade Dragon-Serpent: a long serpent swimming through the air in an S over clouds, jade
    spines down its back, whiskers, small horns and a crown."""
    p = Pen(200)
    body, cloud = tones("3f9b4b"), tones("e8ecf4")
    for box in ((20, 168, 70, 192), (54, 160, 110, 190), (100, 170, 150, 196), (136, 162, 190, 192)):
        p.ell(box, cloud["base"], cloud["line"])
        x0, y0, x1, y1 = box
        p.d.chord(box, 20, 160, fill=cloud["shadow"] + (255,))
    tube(p, [(190, 120), (176, 150), (146, 164), (112, 150), (100, 116), (108, 84), (90, 62), (66, 60)],
         [6, 14, 22, 26, 26, 24, 20, 18], body, light=-1, belly="bfe3a0", bands=18, spines="7fe0c0", n=64)
    # A tail fin and two small claws.
    jade = tones("7fe0c0")
    p.poly([(190, 120), (198, 104), (194, 122), (200, 128), (188, 126)], jade["base"], jade["line"])
    for x, y in ((128, 168), (100, 92)):
        p.line([(x, y), (x - 8, y + 8)], body["base"], 4)
        for c in range(3):
            p.line([(x - 8, y + 8), (x - 12 + c * 3, y + 13)], FANG)
    serpent_head(p, body, 70, 50, crown=True, hood=False)
    # Whiskers and horns.
    p.line([(40, 62), (24, 70), (14, 66)], (232, 220, 170), 1)
    p.line([(46, 64), (34, 78), (22, 80)], (232, 220, 170), 1)
    p.poly([(64, 46), (74, 30), (70, 46)], (232, 220, 170), OUTLINE)
    return p.finish()


WOLVES = [("A. Spirit Wolf", "Lean and pale, prowling; jade spirit wisps", spirit_wolf),
          ("B. Dire Wolf", "Heavy and dark; mane, scar, claws, a snarl", dire_wolf),
          ("C. Howling Wolf", "Sat back, howling; a pale ruff, tail curled", howling_wolf)]
SERPENTS = [("A. Coiled Matriarch", "One tapering body, coiled twice, rearing in an S", coiled_matriarch),
            ("B. Serpent Empress", "A crowned serpent woman in jade robes", serpent_empress),
            ("C. Jade Dragon-Serpent", "Long, airborne over clouds; spines", dragon_serpent)]


def write_sheet(out, current_wolf, current_serpent):
    """lantern-enemies.png: for each enemy, the design the developer picked (2026-12-02: the current
    Lantern wolf and the Coiled Matriarch) and the three options, each with a name and a line."""
    from PIL import Image, ImageDraw, ImageFont
    card, gap, name_w, label = 400, 16, 260, 64
    try:
        f, small = ImageFont.load_default(size=26), ImageFont.load_default(size=18)
    except TypeError:
        f = small = ImageFont.load_default()
    rows = [("Fang Wolf (enemy)", [("Picked", "Today's design, merged limbs", current_wolf)] + WOLVES),
            ("Jade Serpent (Boss)", [("Picked", "A, one seamless body", current_serpent)] + SERPENTS)]
    W = name_w + 4 * (card + gap) + gap
    H = len(rows) * (card + label + gap) + gap
    sheet = Image.new("RGBA", (W, H), (8, 7, 14, 255))
    d = ImageDraw.Draw(sheet)
    for r, (title, cols) in enumerate(rows):
        y = gap + r * (card + label + gap)
        d.text((gap, y + card // 2 - 14), title, fill=(230, 226, 240), font=f)
        for c, (name, line, draw) in enumerate(cols):
            x = name_w + c * (card + gap)
            art = draw()
            art = art.crop(art.getbbox())
            k = max(1, min(card // art.size[0], card // art.size[1]))
            art = art.resize((art.size[0] * k, art.size[1] * k), Image.NEAREST)
            bg = Image.new("RGBA", (card, card), (13, 12, 22, 255))
            bg.alpha_composite(art, ((card - art.size[0]) // 2, card - art.size[1] - 12))
            sheet.paste(bg, (x, y))
            d.text((x + 4, y + card + 8), name, fill=(242, 193, 78), font=f)
            d.text((x + 4, y + card + 38), line, fill=(170, 166, 190), font=small)
    sheet.save(out / "lantern-enemies.png")
    # The two picked designs side by side at 3x, for a closer look.
    close = Image.new("RGBA", (1100, 600), (13, 12, 22, 255))
    close.alpha_composite(current_wolf().resize((480, 480), Image.NEAREST), (0, 100))
    close.alpha_composite(current_serpent().resize((600, 600), Image.NEAREST), (500, 0))
    close.save(out / "lantern-enemies-picked.png")
