"""Lantern pixel Items and enemies (GDD 14y, M37 concept art). Nothing here goes into the game.

The other M37 subjects in the style the developer approved for the Disciples
(tools/lantern_cultivators.py): each keeps the design it has in the game today and gains detail,
three hand-placed tones per color (light, base, a shadow shifted toward purple), colored line art
inside and the game's navy outline round the silhouette.

- Items are drawn at today's Item resolution, 64 pixels to a Backpack cell (an 80 x 80 canvas, or
  80 x 160 for the 1x2 Rusty Jian), so in play an Item has less detail than a character, as in the
  reference's battle screen.
- The Fang Wolf uses the characters' 160 x 160 canvas and faces left, toward the Cultivator.
- The Jade Serpent, a Boss, gets a 240 x 240 canvas, as Bosses get a bigger frame in the game.
"""
import math

from lantern_cultivators import OUTLINE, Pen, hexrgb, mix, tones

GLINT = (255, 252, 236)


def sparkle(p, x, y, col=GLINT, r=2):
    p.line([(x - r, y), (x + r, y)], col)
    p.line([(x, y - r), (x, y + r)], col)


# MARK: Items (art box 8 to 72)

def rusty_jian():
    """The 1x2 Weapon: an old straight jian, steel blade spotted with rust, a bronze guard, a
    wrapped grip and a red tassel."""
    p = Pen(80, 160)
    steel, rust, bronze, grip = tones("aeb4c0"), tones("b0652e"), tones("c4932c"), tones("5c3b21")
    # Blade with a point, a light left edge, a shaded right edge and a fuller down the middle.
    p.poly([(40, 6), (45, 16), (45, 112), (35, 112), (35, 16)], steel["base"], steel["line"])
    p.poly([(41, 10), (45, 16), (45, 112), (41, 112)], steel["shadow"])
    p.line([(36, 18), (36, 110)], steel["light"])
    p.line([(40, 18), (40, 108)], steel["line"])
    for y, h in ((30, 5), (52, 3), (66, 6), (90, 4), (102, 3)):
        x = 37 if y % 4 else 41
        p.poly([(x, y), (x + 3, y), (x + 3, y + h), (x, y + h)], rust["base"])
        p.px(x, y + h, rust["shadow"])
    p.px(38, 44, rust["base"])
    p.px(43, 78, rust["base"])
    # Bronze guard with curled ends.
    p.poly([(22, 112), (58, 112), (62, 116), (58, 120), (22, 120), (18, 116)], bronze["base"], bronze["line"])
    p.line([(22, 113), (58, 113)], bronze["light"])
    p.poly([(40, 116), (58, 116), (62, 116), (58, 120), (40, 120)], bronze["shadow"])
    p.ell((15, 113, 21, 119), bronze["base"], bronze["line"])
    p.ell((59, 113, 65, 119), bronze["shadow"], bronze["line"])
    # Wrapped grip and a ring pommel.
    p.poly([(36, 120), (44, 120), (44, 140), (36, 140)], grip["base"], grip["line"])
    p.poly([(41, 120), (44, 120), (44, 140), (41, 140)], grip["shadow"])
    for y in range(122, 140, 4):
        p.line([(36, y + 2), (44, y)], grip["light"])
    p.ell((34, 140, 46, 150), bronze["base"], bronze["line"])
    p.ell((37, 143, 43, 147), OUTLINE)
    # Tassel swinging right.
    red = tones("d9473d")
    p.line([(44, 148), (50, 152)], red["line"])
    p.poly([(48, 150), (54, 150), (58, 158), (50, 158)], red["base"], red["line"])
    p.line([(52, 152), (54, 157)], red["shadow"])
    sparkle(p, 33, 12)
    return p.finish()


def fire_pill():
    """A red Pill with a flame swirl, a glossy crescent of light, and a faint heat glow."""
    p = Pen(80)
    red, flame, sun = tones("d9473d"), tones("f28c33"), tones("f7d14e")
    for r, a in ((32, 40), (30, 60)):
        p.d.ellipse((40 - r, 40 - r, 40 + r, 40 + r), fill=(255, 140, 60, a))
    p.ell((14, 14, 66, 66), red["base"], red["line"])
    p.d.chord((14, 14, 66, 66), -30, 150, fill=red["shadow"] + (255,))
    p.ell((18, 16, 62, 60), red["base"])
    p.d.arc((19, 18, 55, 54), 190, 260, fill=red["light"] + (255,), width=3)
    # Flame swirl.
    p.poly([(40, 22), (48, 34), (52, 46), (44, 56), (34, 54), (28, 44), (34, 36), (36, 44), (42, 46), (44, 38)],
           flame["base"], flame["line"])
    p.poly([(40, 34), (44, 42), (40, 50), (34, 48), (36, 42)], sun["base"])
    p.px(38, 44, GLINT)
    p.ell((22, 22, 28, 28), GLINT)
    sparkle(p, 64, 14)
    sparkle(p, 12, 60, (255, 210, 150), 1)
    return p.finish()


def fireball_scroll():
    """A hanging Scroll: wooden rods with gold caps, cream paper with a fire glyph between two ink
    lines, and a red seal tag hanging below."""
    p = Pen(80)
    wood, gold, paper, flame, sun = (tones("9c6b3b"), tones("f7d14e"), tones("f3e8cf"), tones("f28c33"),
                                     tones("f7d14e"))
    p.poly([(14, 12), (66, 12), (66, 62), (14, 62)], paper["base"], paper["line"])
    p.poly([(56, 12), (66, 12), (66, 62), (56, 62)], paper["shadow"])
    p.line([(15, 14), (15, 60)], paper["light"])
    for y in (24, 50):
        p.line([(20, y), (30, y)], (90, 84, 104), 2)
        p.line([(50, y), (60, y)], (90, 84, 104), 2)
    p.poly([(40, 18), (46, 28), (50, 38), (46, 48), (34, 48), (30, 38), (34, 28)], flame["base"], flame["line"])
    p.poly([(40, 30), (44, 38), (42, 46), (38, 46), (36, 38)], sun["base"])
    p.px(39, 40, GLINT)
    for y0 in (6, 60):
        p.poly([(10, y0), (70, y0), (70, y0 + 7), (10, y0 + 7)], wood["base"], wood["line"])
        p.line([(11, y0 + 1), (69, y0 + 1)], wood["light"])
        p.line([(11, y0 + 6), (69, y0 + 6)], wood["shadow"])
        p.ell((4, y0 - 1, 12, y0 + 8), gold["base"], gold["line"])
        p.ell((68, y0 - 1, 76, y0 + 8), gold["shadow"], gold["line"])
    red = tones("d9473d")
    p.line([(40, 67), (40, 70)], red["line"])
    p.poly([(35, 70), (45, 70), (45, 78), (40, 76), (35, 78)], red["base"], red["line"])
    p.line([(37, 72), (43, 72)], red["light"])
    return p.finish()


def command_flag():
    """A Flag: a square red banner with a gold emblem, a pink top band and a grey bottom band, on a
    wooden pole with a gold finial, the cloth rippling."""
    p = Pen(80)
    pole, gold, cloth, pink, grey = (tones("9c6b3b"), tones("f7d14e"), tones("d9473d"), tones("f28db3"),
                                     tones("7c8291"))
    p.poly([(10, 6), (14, 6), (14, 76), (10, 76)], pole["base"], pole["line"])
    p.line([(11, 8), (11, 74)], pole["light"])
    p.poly([(12, 0), (16, 6), (12, 8), (8, 6)], gold["base"], gold["line"])
    cloth_pts = [(14, 10), (40, 12), (70, 9), (72, 46), (56, 48), (40, 45), (24, 49), (14, 47)]
    p.poly(cloth_pts, cloth["base"], cloth["line"])
    p.poly([(56, 10), (70, 9), (72, 46), (56, 48), (58, 30)], cloth["shadow"])
    p.poly([(28, 12), (34, 12), (32, 46), (26, 48)], cloth["shadow"])
    p.poly([(14, 10), (40, 12), (70, 9), (70, 14), (40, 17), (14, 15)], pink["base"], pink["line"])
    p.poly([(14, 43), (24, 45), (40, 41), (56, 44), (72, 42), (72, 46), (56, 48), (40, 45), (24, 49), (14, 47)],
           grey["base"], grey["line"])
    p.ell((32, 20, 54, 40), gold["base"], gold["line"])
    p.ell((37, 25, 49, 35), cloth["base"], gold["line"])
    p.line([(43, 26), (43, 34)], gold["base"], 2)
    p.line([(39, 30), (47, 30)], gold["base"], 2)
    p.d.arc((33, 21, 53, 39), 200, 260, fill=gold["light"] + (255,), width=1)
    return p.finish()


# MARK: Enemies

def group(p, draw, line, cut=None):
    """Draw several shapes as one: `draw` paints them without their own lines on a fresh layer, and
    a single line goes round the outside of the result, so joints inside (a knee, where the head
    meets the neck) show no break. With `cut`, the line is left off above that height, so a near leg
    tucks into the body with no edge across its top."""
    from PIL import ImageChops, ImageFilter
    sub = Pen(*p.img.size)
    sub.plain = True
    draw(sub)
    a = sub.img.getchannel("A").point(lambda v: 255 if v else 0)
    ring = ImageChops.subtract(a.filter(ImageFilter.MaxFilter(3)), a)
    if cut is not None:
        ring.paste(0, (0, 0, ring.size[0], cut))
    edge = Pen(*p.img.size).img
    edge.paste(line + (255,), (0, 0), ring)
    p.img.alpha_composite(edge)
    p.img.alpha_composite(sub.img)


def leg(q, hip, knee, paw, w_hip, w_knee, w_paw, t, shade):
    """A whole leg on a group layer: a rounded knee, thigh and shin, and a paw."""
    kx, ky = knee
    q.ell((kx - w_knee / 2, ky - w_knee / 2, kx + w_knee / 2, ky + w_knee / 2), t["base"])
    q.limb(hip, knee, w_hip, w_knee, t, shade)
    q.limb(knee, paw, w_knee, w_paw, t, shade)
    q.ell((kx - w_knee / 2 + 1, ky - w_knee / 2 + 1, kx + w_knee / 2 - 1, ky + w_knee / 2 - 1), t["base"])


def fang_wolf():
    """The Fang Wolf, crouched to spring at the Cultivator on its left: grey fur in tufts, a pale
    belly and muzzle, raised hackles, ears back, a bushy tail up, bared fangs and one yellow eye.
    Each leg, the tail, and the body with the head are each drawn as one merged shape, so no line
    breaks a joint."""
    p = Pen(160)
    fur, dark, pale = tones("7d8394"), tones("5d6274"), tones("c9ccd6")
    # Far legs behind the body.
    group(p, lambda q: leg(q, (104, 98), (112, 128), (118, 145), 14, 10, 8, dark, 1), dark["line"], cut=108)
    group(p, lambda q: leg(q, (58, 98), (48, 128), (44, 145), 14, 10, 8, dark, -1), dark["line"], cut=108)
    p.poly([(112, 142), (124, 142), (126, 148), (110, 148)], dark["shadow"], dark["line"])
    p.poly([(38, 142), (50, 142), (50, 148), (36, 148)], dark["shadow"], dark["line"])

    def tail(q):
        q.poly([(108, 88), (130, 66), (144, 44), (150, 52), (146, 70), (134, 90), (116, 104)], fur["base"])
        q.poly([(140, 48), (150, 52), (146, 70), (138, 62)], fur["shadow"])
        q.poly([(144, 44), (148, 40), (151, 52)], pale["base"])
    group(p, tail, fur["line"])

    def body(q):
        # Body with hackles, the neck and head in one piece.
        q.poly([(46, 80), (56, 68), (62, 72), (66, 62), (72, 70), (78, 60), (84, 70), (100, 70), (118, 78), (124, 94),
                (116, 112), (92, 116), (64, 114), (48, 104)], fur["base"])
        q.poly([(40, 62), (58, 56), (68, 64), (66, 80), (54, 88), (40, 84)], fur["base"])
        q.poly([(42, 62), (30, 64), (20, 68), (16, 71), (18, 74), (30, 74), (42, 76)], fur["base"])
        q.poly([(92, 104), (116, 98), (124, 94), (116, 112), (92, 116), (64, 114), (60, 108)], fur["shadow"])
        q.poly([(56, 104), (80, 108), (92, 104), (80, 116), (64, 114)], pale["base"])
        q.poly([(30, 70), (18, 72), (18, 74), (30, 74), (42, 76), (42, 70)], pale["base"])
    group(p, body, fur["line"])
    for a, b in (((70, 80), (74, 88)), ((84, 78), (88, 86)), ((100, 82), (104, 90))):
        p.line([a, b], fur["line"])
    p.line([(56, 74), (64, 66), (72, 64)], fur["light"])
    p.line([(22, 67), (33, 65)], fur["light"])
    p.line([(46, 74), (60, 70)], fur["light"])
    # Near legs, tucked into the body: the front leg reaching forward.
    group(p, lambda q: leg(q, (66, 96), (52, 122), (40, 141), 15, 11, 9, fur, -1), fur["line"], cut=106)
    group(p, lambda q: leg(q, (106, 94), (100, 124), (104, 143), 16, 11, 9, fur, 1), fur["line"], cut=106)
    p.poly([(32, 138), (44, 138), (46, 146), (30, 146)], pale["base"], pale["line"])
    p.poly([(98, 142), (110, 142), (112, 148), (96, 148)], pale["base"], pale["line"])
    # Ears, jaw, mouth, nose, eye.
    p.poly([(58, 56), (64, 44), (70, 60)], fur["shadow"], fur["line"])
    p.poly([(50, 58), (54, 46), (60, 58)], fur["base"], fur["line"])
    p.poly([(54, 50), (56, 54), (58, 57), (54, 57)], (217, 140, 150))
    p.poly([(14, 69), (18, 69), (18, 73), (14, 73)], OUTLINE)
    p.poly([(42, 78), (30, 79), (22, 81), (26, 84), (42, 86)], pale["shadow"], pale["line"])
    p.poly([(20, 75), (42, 76), (42, 78), (22, 80)], (140, 37, 51))
    for x in (24, 32):
        p.poly([(x, 75), (x + 3, 75), (x + 1, 79)], (246, 241, 232), OUTLINE)
    p.poly([(30, 80), (33, 80), (31, 77)], (246, 241, 232), OUTLINE)
    p.poly([(42, 66), (48, 64), (48, 68), (43, 69)], (247, 209, 78), OUTLINE)
    p.px(45, 66, OUTLINE)
    p.line([(40, 63), (50, 62)], OUTLINE)
    return p.finish()


def jade_serpent():
    """The Jade Serpent Matriarch (Boss): today's coiled serpent, now a tall coil of jade scales with
    pale belly plates, rearing to look down at the Cultivator, a hood frill, a jade-and-gold crown,
    two yellow eyes and a forked tongue."""
    p = Pen(240)
    body, belly, dark = tones("3f9b4b"), tones("bfe3a0"), tones("25613b")
    gold, jade = tones("f7d14e"), tones("7fe0c0")
    # The coil: three stacked rings, back to front.
    for box in ((52, 168, 212, 230), (40, 140, 200, 204), (60, 114, 184, 172)):
        x0, y0, x1, y1 = box
        # A shadow crescent on the lower right: the shadow ellipse, the base set up and left over it.
        p.ell(box, body["shadow"], body["line"])
        p.ell((x0 + 2, y0 + 1, x1 - 12, y1 - 9), body["base"])
        p.d.arc((x0 + 3, y0 + 2, x1 - 3, y1 - 2), 20, 150, fill=dark["base"] + (255,), width=2)
        p.d.arc((x0 + 8, y0 + 5, x1 - 16, y1 - 12), 200, 320, fill=body["light"] + (255,), width=3)
        for k in range(8):
            a = math.radians(200 + k * 18)
            cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
            sx, sy = cx + math.cos(a) * (x1 - x0) * 0.38, cy + math.sin(a) * (y1 - y0) * 0.3
            p.d.arc((sx - 4, sy - 3, sx + 4, sy + 3), 0, 180, fill=body["line"] + (255,))
    # Neck rising in an S to the head, belly plates down its front.
    neck = [(110, 124), (96, 100), (92, 76), (102, 54), (112, 44), (126, 50), (118, 64), (110, 82), (114, 102),
            (132, 122)]
    p.poly(neck, body["base"], body["line"])
    p.poly([(118, 64), (110, 82), (114, 102), (132, 122), (122, 124), (106, 104), (102, 82)], body["shadow"])
    for y in range(64, 122, 7):
        t = (y - 64) / 58
        x = 100 + 6 * math.sin(t * 3.0) - 2
        p.line([(x - 4, y), (x + 4, y + 2)], belly["base"], 3)
        p.line([(x - 4, y + 2), (x + 4, y + 4)], belly["line"])
    # Hood frill behind the head.
    p.poly([(92, 40), (80, 24), (96, 30), (104, 14), (112, 30), (128, 22), (122, 44), (110, 52)], dark["base"],
           dark["line"])
    p.poly([(96, 30), (104, 14), (112, 30), (106, 34)], jade["shadow"])
    # Head facing left, looking down.
    p.poly([(112, 36), (96, 34), (78, 40), (66, 48), (70, 56), (86, 58), (104, 56), (118, 50)], body["base"],
           body["line"])
    p.poly([(104, 56), (118, 50), (112, 44), (100, 50)], body["shadow"])
    p.line([(70, 50), (88, 46), (104, 44)], body["light"])
    p.line([(68, 54), (90, 54)], body["line"])
    p.poly([(84, 40), (92, 38), (92, 43), (85, 44)], (247, 209, 78), OUTLINE)
    p.px(88, 41, OUTLINE)
    p.poly([(98, 38), (105, 37), (105, 42), (99, 42)], (247, 209, 78), OUTLINE)
    p.px(101, 39, OUTLINE)
    p.px(70, 50, OUTLINE)
    red = (217, 71, 61)
    p.line([(66, 54), (54, 58)], red, 2)
    p.line([(54, 58), (48, 55)], red)
    p.line([(54, 58), (48, 62)], red)
    # Crown: a gold band with three points and a jade gem.
    p.poly([(92, 32), (94, 18), (99, 26), (104, 14), (109, 26), (114, 18), (116, 32)], gold["base"], gold["line"])
    p.line([(93, 30), (115, 30)], gold["light"])
    p.ell((100, 22, 108, 30), jade["base"], jade["line"])
    p.px(102, 24, GLINT)
    sparkle(p, 120, 12)
    return p.finish()


def picked_serpent():
    """The Jade Serpent the developer picked on 2026-12-02: option A, the Coiled Matriarch."""
    import lantern_enemies
    return lantern_enemies.coiled_matriarch()


SUBJECTS = {"rusty_jian": rusty_jian, "fire_pill": fire_pill, "fireball_scroll": fireball_scroll,
            "command_flag": command_flag, "fang_wolf": fang_wolf, "jade_serpent": picked_serpent}
