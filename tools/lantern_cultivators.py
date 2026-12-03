"""Lantern pixel Cultivators (GDD 14y, M37 concept art). Nothing here goes into the game.

The four Sect Disciples as they look today (a brown bob, rosy cheeks, soft colors, a navy outline,
one prop each), redrawn with the expressiveness, detail and body proportions of the developer's
reference (Overgeared Hero's character art): about 4.5 heads tall, with a long torso, legs in
trousers and boots, arms with elbows and small hands, and a robe that flares with the movement.
Every Disciple has their own pose (a `Pose` of joint positions and a head tilt) and their own head
(face shape, hair and expression), so the four read as different people: the Sword Disciple
lunges, the Alchemy Disciple balances on one leg, the Mage Disciple stands still and casts, and the
Formation Disciple plants their feet and points out an order. Shading is placed by hand in three tones per color (light, base, a
shadow shifted toward purple), with colored line art inside and the game's navy outline round the
silhouette. Nothing is copied from that game.

Each drawing is 160 x 160 pixels: the game's 80-unit frame at 2 pixels to the unit.
"""
import math

from PIL import Image, ImageDraw, ImageFilter

S = 160
OUTLINE = (27, 22, 38)        # the shared palette's outline color
SHADOW_HUE = (70, 32, 110)    # shadows shift toward purple
SKIN = "f1c9a2"
MOUTH = (140, 37, 51)
BLUSH = (242, 141, 179)


def hexrgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def tones(h):
    """light, base, shadow and line colors for one base color."""
    c = hexrgb(h) if isinstance(h, str) else h
    return dict(light=mix(c, (255, 250, 232), 0.38), base=c,
                shadow=mix(mix(c, SHADOW_HUE, 0.32), (0, 0, 0), 0.12), line=mix(c, OUTLINE, 0.72))


class Pen:
    plain = False  # True: shapes are filled without their line, for a merged group (see lantern_art.group)

    def __init__(self, w=S, h=None):
        self.img = Image.new("RGBA", (w, h or w), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)

    def poly(self, pts, col, line=None):
        self.d.polygon(pts, fill=col + (255,), outline=(line + (255,)) if line and not self.plain else None)

    def ell(self, box, col, line=None):
        self.d.ellipse(box, fill=col + (255,), outline=(line + (255,)) if line and not self.plain else None)

    def line(self, pts, col, w=1):
        self.d.line(pts, fill=col + (255,), width=w)

    def px(self, x, y, col):
        self.d.point((x, y), fill=col + (255,))

    def limb(self, a, b, wa, wb, t, shade_side=1):
        """A tapered limb from a (width wa) to b (width wb), with a shadow along one side."""
        (ax, ay), (bx, by) = a, b
        l = math.hypot(bx - ax, by - ay) or 1
        nx, ny = -(by - ay) / l, (bx - ax) / l
        pts = [(ax + nx * wa / 2, ay + ny * wa / 2), (bx + nx * wb / 2, by + ny * wb / 2),
               (bx - nx * wb / 2, by - ny * wb / 2), (ax - nx * wa / 2, ay - ny * wa / 2)]
        self.poly(pts, t["base"], t["line"])
        s = shade_side
        self.poly([(ax + s * nx * wa / 2, ay + s * ny * wa / 2), (bx + s * nx * wb / 2, by + s * ny * wb / 2),
                   (bx + s * nx * wb / 6, by + s * ny * wb / 6), (ax + s * nx * wa / 6, ay + s * ny * wa / 6)],
                  t["shadow"])

    def finish(self):
        """The navy outline round the whole silhouette."""
        a = self.img.getchannel("A").point(lambda v: 255 if v else 0)
        out = Image.new("RGBA", self.img.size, OUTLINE + (0,))
        out.putalpha(a.filter(ImageFilter.MaxFilter(3)))
        out.alpha_composite(self.img)
        return out


# MARK: Poses

class Pose:
    """Joint positions on the 160 x 160 canvas (the ground is y 152) and the head's tilt in degrees
    (positive leans the head to its left, toward the viewer's left)."""

    def __init__(self, **kw):
        self.__dict__.update(kw)


def boot(p, ankle, toe, col):
    """A boot at the ankle; `toe` is the direction the toe points (+1 right, -1 left)."""
    t = tones(col)
    ax, ay = ankle
    pts = [(ax - 5, ay - 6), (ax + 5, ay - 6), (ax + 5, ay + 4), (ax + 5 + 7 * toe, ay + 8), (ax - 5 + 4 * toe, ay + 10)]
    if toe < 0:
        pts = [(ax + 5, ay - 6), (ax - 5, ay - 6), (ax - 5, ay + 4), (ax - 12, ay + 8), (ax + 1, ay + 10)]
    p.poly(pts, t["base"], t["line"])
    p.line([(ax - 5, ay - 4), (ax + 4, ay - 4)], t["light"], 2)
    p.line([pts[3], pts[4]], t["shadow"])


def leg(p, hip, knee, ankle, toe, trousers, boots, shade=1):
    t = tones(trousers)
    p.limb(hip, knee, 12, 9, t, shade)
    p.limb(knee, ankle, 9, 8, t, shade)
    boot(p, ankle, toe, boots)


def arm(p, shoulder, elbow, hand, col, shade=1, cuff=12, open_hand=False):
    """Upper arm, a sleeved forearm that flares at the cuff, and a small hand."""
    t, k = tones(col), tones(SKIN)
    p.limb(shoulder, elbow, 10, 9, t, shade)
    (ex, ey), (hx, hy) = elbow, hand
    p.limb(elbow, (hx + (ex - hx) * 0.25, hy + (ey - hy) * 0.25), 9, cuff, t, shade)
    if open_hand:
        p.ell((hx - 4, hy - 4, hx + 4, hy + 4), k["base"], k["line"])
        dx, dy = hx - ex, hy - ey
        l = math.hypot(dx, dy) or 1
        p.line([(hx, hy), (hx + dx / l * 6, hy + dy / l * 6)], k["base"], 2)
    else:
        p.ell((hx - 3, hy - 3, hx + 4, hy + 4), k["base"], k["line"])


def torso(p, pose, col, hem, inner, sash):
    """The upper robe between shoulders and waist, a crossed collar, a sash with ribbons, and front
    panels that split over the legs and swing with the pose."""
    t, h, i, s = tones(col), tones(hem), tones(inner), tones(sash)
    (slx, sly), (srx, sry) = pose.shoulders
    (wlx, wly), (wrx, wry) = pose.waist
    # Front panels first, so the sash sits over their tops.
    for (a, b, c, d), light in ((pose.panel_l, True), (pose.panel_r, False)):
        p.poly([a, b, c, d], t["base"] if light else t["shadow"], t["line"])
        p.line([c, d], h["base"], 3)
    p.poly([(slx, sly), (srx, sry), (srx + 3, sry + 8), (wrx, wry), (wlx, wly), (slx - 3, sly + 8)], t["base"], t["line"])
    mx = (slx + srx) / 2
    p.poly([(mx + 4, (sly + sry) / 2), (srx, sry), (srx + 3, sry + 8), (wrx, wry), (mx + 5, wry)], t["shadow"])
    p.line([(slx - 2, sly + 8), (wlx + 1, wly - 4)], t["light"])
    ny = (sly + sry) / 2
    p.poly([(mx - 8, ny), (mx + 8, ny), (mx, ny + 15)], i["base"], i["line"])
    p.line([(mx - 8, ny), (mx + 6, ny + 20)], t["line"], 2)
    p.line([(mx - 7, ny), (mx + 2, ny + 12)], h["base"])
    # Sash and ribbons, blowing the way the pose says.
    rx = pose.ribbon
    p.poly([(wlx - 1, wly - 6), (wrx + 1, wry - 6), (wrx + 2, wry + 1), (wlx - 2, wly + 1)], s["base"], s["line"])
    p.line([(wlx, wly - 5), (wrx, wry - 5)], s["light"])
    kx, ky = wlx + 3, wly - 3
    p.poly([(kx, ky), (kx + rx * 10, ky + 4), (kx + rx * 20, ky + 1), (kx + rx * 24, ky + 7), (kx + rx * 14, ky + 8),
            (kx + 2, ky + 4)], s["base"], s["line"])
    p.poly([(kx, ky + 3), (kx + rx * 8, ky + 12), (kx + rx * 18, ky + 14), (kx + rx * 20, ky + 20),
            (kx + rx * 10, ky + 18), (kx + 2, ky + 8)], s["shadow"], s["line"])
    p.ell((kx - 4, ky - 4, kx + 4, ky + 4), s["light"], s["line"])


def figure(p, pose, robe, hem, inner, sash, trousers, boots, skirt=False):
    """Everything below the head, back to front: robe tails, legs (or a long skirt), the torso."""
    t, h = tones(robe), tones(hem)
    if pose.tails:
        p.poly(pose.tails, t["shadow"], t["line"])
    if skirt:
        (wlx, wly), (wrx, wry) = pose.waist
        boot(p, (70, 144), -1, boots)
        boot(p, (90, 144), 1, boots)
        p.poly([(wlx - 1, wly - 2), (wrx + 1, wry - 2), (wrx + 10, 128), (wrx + 16, 146), (80, 148), (wlx - 16, 146),
                (wlx - 10, 128)], t["base"], t["line"])
        p.poly([(84, wry), (wrx + 1, wry - 2), (wrx + 10, 128), (wrx + 16, 146), (88, 147)], t["shadow"])
        for x0, x1 in ((72, 66), (80, 80), (88, 94)):
            p.line([(x0, wly + 6), (x1, 146)], t["line"])
        p.line([(wlx - 16, 145), (80, 147), (wrx + 16, 145)], h["base"], 3)
    else:
        leg(p, *pose.back_leg, trousers, boots)
        leg(p, *pose.front_leg, trousers, boots, -1)
    torso(p, pose, robe, hem, inner, sash)


# A Skin's hair ornament, drawn on the head after the head itself so it tilts with it (see
# tools/lantern_skins.py). None for a Cultivator's own look.
HEADWEAR = None


def place_head(p, pose, draw_head):
    """Draw the head on its own layer at the standard spot (neck at 80, 46), tilt it, and set it
    on the pose's neck."""
    k = tones(SKIN)
    nx, ny = pose.neck
    p.poly([(nx - 4, ny - 6), (nx + 4, ny - 6), (nx + 4, ny + 6), (nx - 4, ny + 6)], k["shadow"], k["line"])
    layer = Pen()
    draw_head(layer)
    if HEADWEAR:
        HEADWEAR(layer)
    img = layer.img.rotate(pose.tilt, Image.NEAREST, center=(80, 46))
    p.img.alpha_composite(img, (round(nx - 80), round(ny - 46)))


# MARK: Heads (face centered on 80, 30; neck at 80, 46)

def blush(p, y=35):
    """A faint blush: one short row on each cheek, halfway between skin and pink."""
    c = mix(hexrgb(SKIN), BLUSH, 0.55)
    p.line([(69, y + 1), (72, y + 1)], c)
    p.line([(88, y + 1), (91, y + 1)], c)


def small_eye(p, x, y, iris=(60, 44, 40)):
    """The reference's quiet eye: a small dark shape with one highlight and a lash line."""
    p.poly([(x - 1, y - 2), (x + 1, y - 2), (x + 1, y + 1), (x - 1, y + 1)], iris)
    p.line([(x - 2, y - 3), (x + 2, y - 3)], OUTLINE)
    p.px(x - 1, y - 2, (255, 255, 255))


def sheen(p, h, box=(68, 9, 94, 30)):
    p.d.arc(box, 205, 300, fill=h["light"] + (255,), width=2)


def sword_head(p):
    """A messy bob with spiky bangs swept by the lunge; small eyes and a confident smile."""
    k, h = tones(SKIN), tones("8a5a2b")
    p.poly([(62, 22), (70, 8), (82, 4), (94, 8), (100, 20), (102, 40), (98, 50), (94, 44), (66, 44), (60, 52),
            (56, 42), (54, 30)], h["shadow"], h["line"])
    p.ell((66, 14, 94, 46), k["base"], k["line"])
    p.poly([(91, 34), (93, 37), (91, 42), (87, 44)], k["shadow"])
    p.poly([(62, 30), (64, 16), (72, 9), (82, 6), (92, 9), (98, 18), (98, 30), (94, 22), (92, 30), (86, 20),
            (84, 28), (78, 18), (74, 27), (70, 19), (66, 31)], h["base"], h["line"])
    p.poly([(56, 24), (66, 16), (64, 26)], h["base"], h["line"])           # a lock blown back
    for a, b in (((72, 12), (70, 21)), ((80, 9), (78, 19)), ((88, 11), (86, 21))):
        p.line([a, b], h["line"])
    sheen(p, h)
    p.poly([(96, 30), (92, 32), (92, 44), (96, 48), (99, 40)], h["shadow"], h["line"])
    small_eye(p, 74, 32, (70, 60, 120))
    small_eye(p, 86, 32, (70, 60, 120))
    p.line([(78, 39), (81, 40), (83, 38)], MOUTH)
    blush(p)


def alchemy_head(p):
    """A round face, a high bun with a red cord, a wink, a small smirk, faint freckles."""
    k, h = tones(SKIN), tones("8a5a2b")
    p.poly([(64, 22), (70, 10), (80, 7), (90, 10), (96, 22), (97, 38), (93, 44), (67, 44), (63, 38)],
           h["shadow"], h["line"])
    p.ell((64, 15, 96, 47), k["base"], k["line"])
    p.poly([(92, 32), (94, 36), (92, 43), (88, 45)], k["shadow"])
    p.poly([(64, 28), (66, 17), (74, 11), (86, 11), (94, 17), (96, 28), (90, 21), (86, 25), (80, 19), (74, 25),
            (70, 21)], h["base"], h["line"])
    sheen(p, h, (68, 10, 92, 28))
    p.ell((72, -2, 88, 13), h["base"], h["line"])
    p.d.arc((74, 0, 86, 11), 200, 290, fill=h["light"] + (255,), width=2)
    p.line([(72, 11), (88, 11)], (217, 71, 61), 2)
    p.line([(86, 8), (94, 4)], (217, 71, 61))
    small_eye(p, 74, 32, (150, 90, 40))
    p.line([(84, 32), (86, 31), (88, 32)], OUTLINE)
    p.line([(78, 40), (81, 40), (83, 39)], MOUTH)
    for x, y in ((70, 36), (90, 36)):
        p.px(x, y, mix(hexrgb(SKIN), (196, 120, 90), 0.6))
    blush(p, 35)


def mage_head(p):
    """A narrower face, long straight hair falling past the shoulders under the hat, half-lidded
    eyes with lashes and a gentle smile."""
    k, h = tones(SKIN), tones("6b4a2e")
    p.poly([(64, 16), (96, 16), (100, 40), (102, 64), (94, 70), (92, 46), (68, 46), (66, 70), (58, 64), (60, 40)],
           h["shadow"], h["line"])
    p.line([(62, 44), (62, 62)], h["line"])
    p.line([(98, 44), (98, 62)], h["line"])
    p.ell((67, 13, 93, 47), k["base"], k["line"])
    p.poly([(90, 34), (92, 38), (90, 43), (86, 45)], k["shadow"])
    p.poly([(66, 30), (67, 18), (80, 14), (93, 18), (94, 30), (90, 22), (82, 26), (80, 18), (76, 24), (70, 22)],
           h["base"], h["line"])
    # Half-lidded eyes: a heavy lid line, a sliver of iris, a lash.
    for x in (74, 86):
        p.line([(x - 2, 31), (x + 2, 31)], OUTLINE)
        p.line([(x - 1, 32), (x + 1, 32)], (120, 90, 200))
    p.line([(78, 39), (82, 39)], MOUTH)
    blush(p, 35)
    hat, gold = tones("4b4f5c"), tones("f7d14e")
    p.poly([(62, 16), (98, 14), (100, 21), (60, 23)], hat["base"], hat["line"])
    p.poly([(67, 2), (93, 1), (96, 15), (64, 16)], hat["base"], hat["line"])
    p.poly([(87, 2), (93, 1), (96, 15), (89, 15)], hat["shadow"])
    p.line([(64, 15), (96, 13)], hat["light"])
    p.poly([(76, 5), (83, 5), (83, 11), (76, 11)], gold["base"], gold["line"])


def formation_head(p):
    """A squarer jaw, short messy hair under a red headband with tails, low brows, a firm set mouth,
    and a bandage on the cheek."""
    k, h, band = tones(SKIN), tones("8a5a2b"), tones("d9473d")
    p.poly([(64, 20), (70, 8), (80, 5), (92, 8), (98, 20), (98, 36), (94, 40), (66, 40), (62, 36)],
           h["shadow"], h["line"])
    p.poly([(66, 18), (94, 18), (95, 36), (90, 44), (80, 47), (70, 44), (65, 36)], k["base"], k["line"])
    p.poly([(91, 30), (95, 34), (90, 44), (86, 45)], k["shadow"])
    p.poly([(62, 20), (64, 10), (70, 4), (76, 8), (80, 2), (86, 7), (92, 3), (96, 10), (98, 20), (92, 17),
            (88, 22), (84, 16), (78, 21), (72, 16), (68, 21)], h["base"], h["line"])
    sheen(p, h, (66, 4, 94, 24))
    p.poly([(63, 18), (97, 16), (98, 22), (63, 24)], band["base"], band["line"])
    p.line([(64, 19), (96, 17)], band["light"])
    p.poly([(63, 20), (50, 14), (42, 18), (52, 22), (44, 28), (63, 24)], band["base"], band["line"])
    # Thick angled brows, fierce eyes.
    p.line([(71, 27), (76, 28)], OUTLINE)
    p.line([(84, 28), (89, 27)], OUTLINE)
    small_eye(p, 74, 32, (60, 120, 80))
    small_eye(p, 86, 32, (60, 120, 80))
    p.line([(78, 40), (82, 40)], MOUTH)
    # Bandage on the cheek.
    p.poly([(67, 38), (73, 39), (72, 42), (66, 41)], (246, 241, 230), (160, 150, 140))
    p.line([(69, 38), (69, 41)], (200, 190, 180))
    p.line([(71, 39), (71, 42)], (200, 190, 180))


# MARK: The four Disciples

def sword_disciple():
    """A forward lunge: the jian thrust out to the right, the other arm swept back for balance."""
    pose = Pose(
        shoulders=((74, 56), (100, 56)), waist=((72, 90), (94, 90)), neck=(88, 52), tilt=-10,
        back_leg=((76, 92), (60, 114), (42, 140), -1), front_leg=((90, 92), (110, 112), (112, 140), 1),
        panel_l=((72, 90), (82, 90), (62, 118), (48, 124)), panel_r=((86, 90), (95, 90), (114, 110), (104, 118)),
        tails=[(74, 86), (92, 86), (84, 108), (56, 124), (28, 128), (44, 112), (62, 96)], ribbon=-1)
    p = Pen()
    figure(p, pose, "4f8ce0", "f6f1e6", "f6f1e6", "243a63", "e6e1d6", "5c3b21")
    arm(p, (74, 60), (60, 66), (46, 58), "4f8ce0", -1, open_hand=True)
    place_head(p, pose, sword_head)
    blade, gold, hilt = tones("cfd5e0"), tones("f7d14e"), tones("5c3b21")
    p.poly([(124, 60), (153, 20), (157, 17), (156, 22), (128, 63)], blade["base"], blade["line"])
    p.line([(125, 60), (153, 22)], blade["light"])
    for a, b in (((156, 8), (156, 14)), ((153, 11), (159, 11))):
        p.line([a, b], (255, 255, 240))
    for y in (44, 50):
        p.line([(134, y + 8), (146, y - 6)], (200, 210, 240))
    arm(p, (98, 60), (112, 66), (124, 64), "4f8ce0")
    p.poly([(116, 58), (120, 55), (132, 66), (129, 69)], gold["base"], gold["line"])
    p.line([(122, 66), (116, 72)], hilt["base"], 3)
    p.poly([(115, 71), (118, 73), (112, 84), (109, 82)], (217, 71, 61), (120, 30, 30))
    return p.finish()


def alchemy_disciple():
    """Balanced on one leg, the other kicked up behind, a hand on the hip, the gourd held up."""
    pose = Pose(
        shoulders=((66, 54), (94, 54)), waist=((68, 90), (92, 90)), neck=(80, 50), tilt=10,
        back_leg=((86, 92), (98, 116), (114, 110), 1), front_leg=((74, 92), (74, 120), (72, 142), -1),
        panel_l=((68, 90), (78, 90), (70, 112), (58, 114)), panel_r=((84, 90), (92, 90), (102, 108), (92, 114)),
        tails=[(70, 86), (90, 86), (110, 102), (118, 118), (100, 112), (80, 112)], ribbon=1)
    p = Pen()
    figure(p, pose, "f28c33", "f7d14e", "f6e3c0", "9c2b2b", "4b4f5c", "5c3b21")
    arm(p, (66, 58), (54, 74), (66, 86), "f28c33", -1)
    place_head(p, pose, alchemy_head)
    arm(p, (94, 58), (108, 66), (110, 44), "f28c33")
    g = tones("f6f1e6")
    p.ell((102, 22, 118, 38), g["base"], g["line"])
    p.ell((106, 14, 114, 23), g["base"], g["line"])
    p.line([(108, 13), (112, 13)], (156, 107, 59), 2)
    p.poly([(112, 26), (118, 30), (116, 36), (110, 37)], g["shadow"])
    p.poly([(106, 28), (113, 28), (109, 34)], (217, 71, 61), (120, 30, 30))
    p.ell((118, 2, 126, 10), (217, 71, 61), (120, 30, 30))
    p.px(120, 4, (255, 200, 180))
    for x, y in ((130, 2), (126, 14), (132, 10), (98, 12)):
        p.px(x, y, (255, 230, 150))
    p.ell((106, 40, 113, 47), tones(SKIN)["base"], tones(SKIN)["line"])
    return p.finish()


def mage_disciple():
    """Still and upright in a long robe to the floor: one hand on the staff, the other raised in a
    casting gesture with a talisman glowing above it."""
    pose = Pose(
        shoulders=((66, 54), (94, 54)), waist=((68, 90), (92, 90)), neck=(80, 50), tilt=0,
        back_leg=None, front_leg=None, panel_l=((68, 90), (68, 90), (68, 90), (68, 90)),
        panel_r=((92, 90), (92, 90), (92, 90), (92, 90)), tails=None, ribbon=-1)
    p = Pen()
    staff, orb = tones("9c6b3b"), tones("8fd8f0")
    p.line([(114, 22), (114, 152)], staff["base"], 3)
    p.line([(113, 24), (113, 148)], staff["light"])
    figure(p, pose, "a660d8", "f7d14e", "f6f1e6", "f7d14e", "4b4f5c", "4b4f5c", skirt=True)
    place_head(p, pose, mage_head)
    # Casting hand raised, a wide sleeve hanging from it, a talisman glowing above.
    arm(p, (66, 58), (54, 50), (50, 34), "a660d8", -1, cuff=16, open_hand=True)
    paper = tones("f6f1e6")
    p.poly([(40, 6), (52, 4), (54, 24), (42, 26)], paper["base"], paper["line"])
    p.line([(47, 9), (48, 21)], (217, 71, 61), 2)
    p.line([(44, 13), (51, 12)], (217, 71, 61))
    for x, y in ((36, 18), (58, 10), (56, 28), (38, 4)):
        p.line([(x - 2, y), (x + 2, y)], (220, 250, 255))
        p.line([(x, y - 2), (x, y + 2)], (220, 250, 255))
    p.ell((105, 8, 123, 26), orb["base"], orb["line"])
    p.ell((108, 11, 115, 18), orb["light"])
    p.poly([(115, 20), (121, 14), (121, 22), (115, 25)], orb["shadow"])
    arm(p, (94, 58), (104, 74), (112, 84), "a660d8")
    return p.finish()


def formation_disciple():
    """A wide planted stance: one hand gripping the planted flag, the other pointing out an order."""
    pose = Pose(
        shoulders=((64, 56), (94, 56)), waist=((66, 92), (92, 92)), neck=(78, 52), tilt=6,
        back_leg=((72, 94), (58, 118), (50, 142), -1), front_leg=((88, 94), (100, 118), (106, 142), 1),
        panel_l=((66, 92), (76, 92), (62, 116), (50, 120)), panel_r=((84, 92), (92, 92), (104, 112), (94, 118)),
        tails=[(66, 88), (92, 88), (108, 112), (114, 128), (98, 120), (64, 120), (46, 128), (52, 110)], ribbon=-1)
    p = Pen()
    pole, cloth, gold = tones("9c6b3b"), tones("d9473d"), tones("f7d14e")
    p.line([(124, 6), (122, 152)], pole["base"], 3)
    p.line([(123, 8), (121, 148)], pole["light"])
    p.poly([(125, 10), (140, 6), (158, 12), (150, 20), (158, 30), (140, 26), (125, 32)], cloth["base"], cloth["line"])
    p.poly([(140, 24), (158, 30), (150, 20), (142, 16)], cloth["shadow"])
    p.line([(126, 12), (140, 8)], cloth["light"])
    p.poly([(131, 14), (137, 14), (137, 24), (131, 24)], gold["base"], gold["line"])
    p.line([(134, 16), (134, 22)], cloth["line"])
    p.ell((121, 1, 127, 7), gold["base"], gold["line"])
    figure(p, pose, "d8b98a", "8c2533", "f6f1e6", "8c2533", "4b4f5c", "5c3b21")
    rope = tones("d9473d")
    p.line([(67, 54), (92, 84)], rope["base"], 2)
    arm(p, (64, 60), (46, 62), (30, 58), "d8b98a", -1, open_hand=True)
    for y in (50, 56):
        p.line([(10, y), (22, y + 1)], (200, 200, 220))
    place_head(p, pose, formation_head)
    arm(p, (94, 60), (108, 72), (121, 64), "d8b98a")
    return p.finish()


DISCIPLES = [
    ("sword_disciple", "Sword Disciple", "cultivator_sword.png", sword_disciple),
    ("alchemy_disciple", "Alchemy Disciple", "cultivator_alchemy.png", alchemy_disciple),
    ("mage_disciple", "Mage Disciple", "cultivator_mage.png", mage_disciple),
    ("formation_disciple", "Formation Disciple", "cultivator_formation.png", formation_disciple),
]
