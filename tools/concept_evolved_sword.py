"""Concept sheet for the M47 step 4 Evolved Item redesign, Sword Sect (GDD 14ab).

Usage: python3 tools/concept_evolved_sword.py out.png   (needs Pillow)
Draws each Sword Evolved Item as one new object at 32 pixels per cell, next to today's sprite.
These are concepts for sign-off, not game art: the final sprites go through the Lantern pipeline.
"""
import json, math, sys
from PIL import Image, ImageDraw, ImageFont

P = 32
HEX = {
    "k": "1b1626", "w": "f6f1e6", "g": "bcc1cc", "G": "7c8291", "d": "4b4f5c",
    "r": "d9473d", "R": "8c2533", "o": "f28c33", "y": "f7d14e", "Y": "c4932c",
    "b": "4f8ce0", "B": "2b4f9c", "c": "93e2f2", "l": "93d566", "n": "3f9b4b",
    "N": "25613b", "p": "a46be2", "P": "5b3a8c", "t": "e3c493", "u": "9c6b3b",
    "U": "5c3b21", "s": "f1c9a2", "m": "f28db3",
}
def col(c, a=255):
    h = HEX[c]
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


class Art:
    def __init__(self, cells):
        self.cells = cells
        w = (max(c for c, _ in cells) + 1) * P
        h = (max(r for _, r in cells) + 1) * P
        self.im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def poly(self, pts, c, a=255): self.d.polygon(pts, fill=col(c, a))
    def rect(self, x0, y0, x1, y1, c, a=255): self.d.rectangle((x0, y0, x1, y1), fill=col(c, a))
    def line(self, pts, c, w=1, a=255): self.d.line(pts, fill=col(c, a), width=w)
    def circ(self, x, y, r, c, a=255): self.d.ellipse((x - r, y - r, x + r, y + r), fill=col(c, a))
    def ell(self, x, y, rx, ry, c, a=255): self.d.ellipse((x - rx, y - ry, x + rx, y + ry), fill=col(c, a))
    def px(self, x, y, c, a=255): self.d.point((x, y), fill=col(c, a))

    def done(self):
        im = self.im
        w, h = im.size
        src = im.load()
        out = im.copy()
        o = out.load()
        keep = {tuple(c) for c in self.cells}
        for y in range(h):
            for x in range(w):
                if (x // P, y // P) not in keep:
                    o[x, y] = (0, 0, 0, 0)
                    continue
                if src[x, y][3] == 0:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 120:
                            o[x, y] = col("k")
                            break
        return out


def jian(a, x, top, guard, bottom, blade="g", edge="w", wide=3):
    """An upright jian, centred on x: tip at top, guard at `guard`, pommel at `bottom`."""
    a.poly([(x - wide, top + 6), (x, top), (x + wide, top + 6), (x + wide, guard), (x - wide, guard)], blade)
    a.rect(x - wide, top + 5, x - 1, guard, edge)
    a.rect(x - 7, guard, x + 7, guard + 2, "Y")
    a.rect(x - 1, guard + 3, x + 1, bottom - 2, "U")
    for y in range(guard + 4, bottom - 2, 3):
        a.rect(x - 1, y, x + 1, y, "u")


# ---------------- the fifteen concepts ----------------

def honed_jian():
    a = Art([[0, 0], [0, 1], [0, 2]])
    jian(a, 16, 2, 70, 86)
    for x, y in ((14, 58), (17, 62), (15, 66), (18, 54)):  # the last of the rust, by the guard
        a.rect(x, y, x + 1, y + 1, "u")
    a.line([(15, 8), (15, 50)], "w")  # mirror edge
    a.poly([(9, 86), (23, 86), (25, 93), (7, 93)], "t")  # whetstone pommel
    a.rect(9, 88, 23, 89, "G")
    a.line([(26, 20), (30, 16)], "y"); a.line([(26, 34), (30, 32)], "y")  # glint
    return a


def twin_dragon_jian():
    a = Art([[0, 0], [1, 0], [0, 1], [1, 1]])
    for sx in (1, -1):  # two blades crossed in an X, hilts at the bottom
        x0 = 32 - 26 * sx
        a.line([(x0, 58), (32 + 24 * sx, 6)], "g", 5)
        a.line([(x0 - sx, 57), (32 + 23 * sx, 5)], "w", 2)
        hx, hy = 32 - 18 * sx, 46  # guard: a hook curled into a dragon's head
        a.d.arc((hx - 9, hy - 9, hx + 9, hy + 9), 200 if sx > 0 else -20, 520 if sx > 0 else 160, fill=col("Y"), width=3)
        a.circ(hx + 7 * sx, hy - 6, 3, "y")
        a.px(hx + 8 * sx, hy - 7, "r")
        a.line([(x0 + 2 * sx, 58), (x0 - 4 * sx, 63)], "U", 4)
    a.circ(32, 30, 3, "y")
    return a


def heaven_splitting_sword():
    a = Art([[0, 0], [1, 0], [0, 1], [1, 1], [0, 2], [1, 2]])
    a.poly([(16, 14), (32, 1), (48, 14), (46, 64), (18, 64)], "g")
    a.poly([(16, 14), (32, 1), (32, 64), (18, 64)], "w")
    bolt = [(32, 2), (29, 14), (35, 22), (28, 34), (36, 44), (30, 54), (33, 64)]
    a.line(bolt, "p", 4); a.line(bolt, "y", 2)  # the Heaven split down the middle
    for sx in (1, -1):  # the two dragons, now one guard
        a.poly([(32, 64), (32 + 28 * sx, 60), (32 + 30 * sx, 70), (32 + 12 * sx, 72)], "Y")
        a.circ(32 + 27 * sx, 63, 3, "y"); a.px(32 + 28 * sx, 62, "r")
    a.rect(29, 72, 35, 90, "U")
    for y in (74, 78, 82, 86):  # the Sword Intent scroll wound round the grip
        a.line([(26, y), (38, y + 3)], "t", 2)
        a.px(31, y + 1, "P")
    a.poly([(38, 86), (52, 84), (54, 94), (40, 93)], "t"); a.line([(42, 88), (50, 87)], "P")
    a.circ(32, 92, 3, "y")
    return a


def phoenix_edge():
    a = Art([[0, 0], [0, 1], [1, 1]])
    a.poly([(12, 8), (16, 1), (20, 8), (20, 40), (12, 40)], "r")
    a.poly([(14, 10), (16, 5), (18, 10), (18, 38), (14, 38)], "o")
    a.line([(16, 12), (16, 36)], "y")
    feathers = [((20, 42), (62, 34), (58, 42)), ((20, 44), (60, 46), (52, 52)), ((20, 46), (52, 58), (42, 60))]
    for i, f in enumerate(feathers):  # the crow's wing, swept back from the guard
        a.poly(list(f) + [(22, 48)], "roy"[i])
    a.rect(9, 40, 23, 43, "R")
    a.rect(14, 44, 18, 56, "U")
    a.circ(16, 59, 4, "R"); a.poly([(19, 58), (24, 60), (19, 61)], "y"); a.px(15, 58, "y")  # crow head
    return a


def vermilion_bird_blade():
    a = Art([[0, 0], [1, 0], [2, 0], [1, 1]])
    for y in range(0, 32):
        for x in range(96):
            outer = ((x - 48) / 47) ** 2 + ((y + 2) / 32) ** 2 <= 1
            inner = ((x - 48) / 40) ** 2 + ((y + 8) / 24) ** 2 <= 1
            if outer and not inner:
                a.px(x, y, "r" if (x // 6) % 2 else "o")  # wing feathers
    for sx in (1, -1):
        for i in range(4):
            a.line([(48 + sx * (10 + i * 9), 18 + i), (48 + sx * (14 + i * 9), 26 + i // 2)], "y")
    a.circ(48, 22, 6, "r"); a.poly([(52, 20), (58, 22), (52, 24)], "y"); a.px(49, 20, "k")  # the bird's head
    a.rect(46, 28, 50, 52, "U")
    for i, (dx, c) in enumerate(((-10, "o"), (0, "r"), (10, "o"))):  # fox tails as the tassel
        a.poly([(48, 50), (48 + dx - 4, 56), (48 + dx, 63), (48 + dx + 4, 56)], c)
        a.circ(48 + dx, 61, 2, "w")
    return a


def saber(a, x0=0):
    a.poly([(x0 + 18, 2), (x0 + 22, 10), (x0 + 20, 40), (x0 + 16, 64), (x0 + 11, 64), (x0 + 14, 38)], "p")
    a.line([(x0 + 20, 8), (x0 + 18, 40), (x0 + 15, 62)], "w")
    a.rect(x0 + 7, 64, x0 + 21, 67, "Y")
    a.rect(x0 + 12, 68, x0 + 16, 90, "P")
    for y in range(70, 90, 4):
        a.line([(x0 + 12, y), (x0 + 16, y + 2)], "p")


def storm_saber():
    a = Art([[0, 0], [0, 1], [0, 2]])
    saber(a)
    a.poly([(13, 30), (22, 28), (30, 42), (24, 48), (14, 46)], "t")  # the talisman, tied to the spine
    a.line([(18, 34), (20, 42)], "r", 2); a.line([(16, 38), (23, 37)], "r")
    for y in (14, 52, 58):  # wind
        a.line([(2, y), (9, y - 3)], "c"); a.line([(24, y + 4), (30, y)], "c")
    a.circ(14, 93, 3, "y")
    return a


def thunderclap_saber():
    a = Art([[0, 0], [0, 1], [0, 2], [1, 2]])
    saber(a)
    a.poly([(22, 66), (42, 64), (62, 70), (58, 78), (44, 74), (26, 74)], "P")  # wing on the guard
    for i in range(3):
        a.line([(36 + i * 8, 66), (40 + i * 8, 76)], "y")
    a.ell(26, 60, 6, 8, "P"); a.circ(28, 52, 5, "p")  # the hawk, perched
    a.poly([(32, 51), (38, 54), (32, 55)], "y"); a.px(29, 51, "y")
    a.line([(22, 66), (24, 70)], "Y", 2); a.line([(28, 66), (30, 70)], "Y", 2)  # talons
    a.line([(46, 80), (50, 86), (46, 88), (52, 95)], "y", 2)  # lightning
    return a


def living_staff():
    a = Art([[0, 0], [0, 1], [1, 1]])
    a.rect(13, 2, 18, 62, "n")
    a.rect(13, 2, 14, 62, "l")
    for y in (14, 30, 46):
        a.rect(12, y, 19, y + 1, "N")
    for y in range(4, 60, 8):  # the vine climbing the staff
        a.line([(11, y), (20, y + 4)], "l", 2)
    a.line([(19, 40), (30, 44), (44, 42), (56, 48)], "n", 3)  # the new shoot
    for x, y, r in ((30, 38, 4), (40, 50, 5), (50, 40, 4), (58, 52, 4)):
        a.ell(x, y, r + 2, r - 1, "l")
        a.line([(x - r, y), (x + r, y)], "n")
    a.circ(56, 46, 3, "m"); a.px(56, 46, "y")
    return a


def phantom_dagger():
    a = Art([[0, 0], [0, 1]])
    for oy, alpha in ((-28, 90), (-14, 150)):  # the after-images
        a.poly([(12, 44 + oy), (16, 36 + oy), (20, 44 + oy), (19, 52 + oy), (13, 52 + oy)], "c", alpha)
    a.poly([(12, 44), (16, 34), (20, 44), (19, 52), (13, 52)], "g")
    a.line([(14, 40), (14, 51)], "w")
    a.rect(9, 52, 23, 54, "B")
    a.rect(14, 55, 18, 61, "U")
    a.line([(16, 2), (16, 30)], "b")  # the needle's thread
    return a


def thousand_phantom_blades():
    a = Art([[0, 0], [1, 0], [2, 0]])
    for i, (y, x, alpha) in enumerate(((8, 10, 70), (24, 14, 70), (11, 34, 120), (22, 38, 120), (16, 52, 170))):
        a.poly([(x, y - 3), (x + 14, y - 3), (x + 20, y), (x + 14, y + 3), (x, y + 3)], "c", alpha)
        a.line([(x - 8, y), (x - 1, y)], "c", 1, alpha)
    a.poly([(66, 12), (84, 12), (94, 16), (84, 20), (66, 20)], "g")  # the real dagger leads
    a.line([(68, 14), (88, 14)], "w")
    a.rect(62, 9, 64, 23, "B")
    a.rect(54, 14, 61, 18, "U")
    return a


def thousand_cuts_canon():
    a = Art([[0, 0], [0, 1], [0, 2]])
    a.rect(6, 8, 25, 88, "t")
    a.rect(6, 8, 8, 88, "w")
    for y in (6, 88):
        a.rect(3, y - 2, 28, y + 2, "U"); a.rect(1, y - 2, 3, y + 2, "Y"); a.rect(28, y - 2, 30, y + 2, "Y")
    a.line([(16, 14), (16, 50)], "G", 3); a.rect(11, 50, 21, 51, "Y")  # sword diagram
    for i in range(14):  # a thousand cuts, tallied
        x, y = 9 + (i % 5) * 3, 56 + (i // 5) * 6
        a.line([(x, y), (x + 2, y + 4)], "R")
    a.rect(10, 74, 22, 84, "N"); a.rect(10, 74, 11, 84, "n")  # the Manual, bound in
    a.line([(4, 79), (27, 79)], "r", 2)
    a.rect(20, 14, 24, 18, "r")  # seal
    return a


def tribulation_saber():
    a = Art([[0, 0], [1, 0], [0, 1], [1, 1], [0, 2]])
    blade = [(14, 4), (19, 14), (15, 24), (20, 36), (16, 48), (20, 60), (17, 70), (11, 70), (13, 58), (9, 46), (13, 34), (8, 22), (12, 12)]
    a.poly(blade, "p")
    a.line([(14, 8), (12, 22), (16, 34), (12, 46), (15, 58), (14, 68)], "y", 2)
    for x, y, r in ((40, 14, 12), (54, 22, 10), (34, 28, 11), (50, 38, 11), (36, 44, 8)):  # tribulation cloud
        a.circ(x, y, r, "d")
    for x, y, r in ((40, 12, 7), (54, 20, 5), (48, 36, 6)):
        a.circ(x, y, r, "G")
    a.line([(30, 20), (24, 26), (28, 28), (20, 34)], "y", 2)
    a.line([(36, 46), (28, 52), (31, 54), (21, 60)], "y", 2)
    a.rect(6, 70, 22, 73, "Y")
    a.rect(12, 74, 16, 88, "P")
    a.poly([(12, 88), (16, 88), (14, 96)], "c")  # the paralysis needle as the pommel spike
    return a


def mountain_cleaver():
    a = Art([[0, 0], [1, 0], [0, 1], [1, 1], [0, 2]])
    a.poly([(6, 14), (58, 10), (60, 58), (8, 62)], "g")
    a.poly([(6, 50), (60, 46), (60, 58), (8, 62)], "w")  # the honed edge
    ridge = [(6, 16), (12, 4), (18, 12), (26, 1), (34, 11), (42, 3), (50, 12), (58, 6), (58, 14), (6, 18)]
    a.poly(ridge, "u")  # the whetstone grown into a mountain spine
    a.line([(12, 6), (16, 12)], "t"); a.line([(26, 3), (30, 10)], "t"); a.line([(42, 5), (46, 11)], "t")
    a.circ(48, 30, 5, "G"); a.circ(48, 30, 3, "d")  # ring hole
    a.rect(11, 62, 21, 66, "Y")
    a.rect(13, 66, 19, 92, "U")
    for y in range(68, 92, 4):
        a.line([(13, y), (19, y + 2)], "u")
    return a


def frost_iron_halberd():
    a = Art([[0, 0], [1, 0], [2, 0]])
    a.rect(2, 15, 70, 18, "U")
    for x in range(6, 66, 9):  # frost creeping up the shaft
        a.rect(x, 14, x + 2, 15, "c")
    a.poly([(70, 12), (86, 12), (95, 16), (86, 20), (70, 20)], "g")
    a.line([(72, 14), (88, 14)], "w")
    a.poly([(60, 15), (64, 2), (72, 0), (80, 4), (74, 10), (68, 15)], "c")  # ice crescent
    a.poly([(60, 18), (66, 30), (74, 31), (70, 22), (68, 18)], "c")
    a.line([(64, 4), (66, 13)], "w"); a.line([(66, 29), (65, 20)], "w")
    a.poly([(62, 12), (68, 12), (68, 22), (62, 22)], "B")
    return a


def jade_ward_blade():
    a = Art([[0, 0], [0, 1], [1, 1]])
    a.poly([(12, 8), (16, 1), (20, 8), (20, 40), (12, 40)], "n")
    a.poly([(13, 8), (16, 3), (16, 40), (13, 40)], "l")
    a.rect(8, 40, 24, 43, "Y")
    a.rect(14, 44, 18, 56, "U")
    a.circ(16, 58, 3, "Y")
    a.line([(18, 58), (26, 56), (32, 48)], "r", 2)  # the pendant's cord
    a.circ(46, 46, 15, "n"); a.circ(46, 46, 12, "l"); a.circ(46, 46, 5, "n")  # jade bi disc
    a.d.ellipse((41, 41, 51, 51), fill=(0, 0, 0, 0))
    for ang in range(0, 360, 45):
        r = math.radians(ang)
        a.px(46 + round(9 * math.cos(r)), 46 + round(9 * math.sin(r)), "N")
    return a


CONCEPTS = [
    ("honed_jian", honed_jian, "1x3, as now",
     "The jian with its rust ground off to a mirror edge, the last flecks by the guard. The Whetstone is the pommel.", "line: a straight sword"),
    ("twin_dragon_jian", twin_dragon_jian, "2x2, as now",
     "Two jian crossed in an X. Each guard is a Twin Hook curled into a dragon's head.", "block: the X fills a square"),
    ("heaven_splitting_sword", heaven_splitting_sword, "2x3, as now",
     "A two-hand greatsword split down the middle by Sword Intent lightning. The dragons join as one guard; the scroll winds the grip.", "block: a blade twice as wide"),
    ("phoenix_edge", phoenix_edge, "L3, as now",
     "The flaming blade, its guard a crow's wing swept back over the hand. The crow's head is the pommel.", "L: the wing reaches out from the guard"),
    ("vermilion_bird_blade", vermilion_bird_blade, "T4, as now",
     "A crescent glaive: the Vermilion Bird's spread wings are the blade, its head at the centre; fox tails hang as the tassel.", "T: wings across, haft down"),
    ("storm_saber", storm_saber, "1x3, as now",
     "The lightning saber with the Wind Slash Talisman tied to its spine, snapping in its own wind.", "line: a saber"),
    ("thunderclap_saber", thunderclap_saber, "L4, as now",
     "The Thunder Hawk perched on the guard, talons on the hilt, one wing spread out to the side.", "L: the hawk sits beside the blade"),
    ("living_staff", living_staff, "L3, as now",
     "The bamboo has taken root: the Vine Charm climbs it, and a flowering shoot grows out to the side.", "L: the shoot grows sideways"),
    ("phantom_dagger", phantom_dagger, "1x2, as now",
     "The flying dagger trailed by its ghostly after-images, pulled along by the Ghost Needle's thread.", "line: blade and after-image"),
    ("thousand_phantom_blades", thousand_phantom_blades, "3x1, as now",
     "One real dagger leading a volley of phantom copies, fanning out behind it.", "line: the volley's flight path"),
    ("thousand_cuts_canon", thousand_cuts_canon, "1x3, as now",
     "The Sword Scripture unrolled, ruled with a thousand tally-cuts, the Hundred Cuts Manual bound in at its foot.", "line: an unrolled scroll"),
    ("tribulation_saber", tribulation_saber, "P5, as now",
     "A jagged bolt of a blade under a heavenly tribulation cloud that keeps striking it. The Paralysis Needle is the pommel spike.", "P: blade plus the cloud beside it"),
    ("mountain_cleaver", mountain_cleaver, "P5, as now",
     "A cleaver as wide as a door, the Whetstone grown into a mountain-ridge spine along its back.", "P: a square blade plus the handle"),
    ("frost_iron_halberd", frost_iron_halberd, "3x1, as now",
     "The iron spear with a glacier-ice crescent frozen onto its head, frost creeping down the shaft.", "line: a polearm"),
    ("jade_ward_blade", jade_ward_blade, "L3, as now",
     "The jade blade with the Pendant grown into a jade bi disc that hangs from the pommel as a hand shield.", "L: the disc hangs beside the hilt"),
]


def font(size, bold=False):
    for path in ("/System/Library/Fonts/Supplemental/Arial Bold.ttf" if bold else "/System/Library/Fonts/Supplemental/Arial.ttf",
                 "/System/Library/Fonts/Helvetica.ttc"):
        try:
            return ImageFont.truetype(path, size)
        except OSError:
            pass
    return ImageFont.load_default()


def wrap(d, text, f, width):
    words, lines, cur = text.split(), [], ""
    for w in words:
        t = (cur + " " + w).strip()
        if d.textlength(t, font=f) > width:
            lines.append(cur); cur = w
        else:
            cur = t
    return lines + [cur]


def grid(im, cells, cell):
    """Draws the footprint's cells behind a sprite."""
    bg = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(bg)
    for c, r in cells:
        d.rounded_rectangle((c * cell + 2, r * cell + 2, (c + 1) * cell - 3, (r + 1) * cell - 3), 8, fill=(124, 130, 145, 255))
    bg.alpha_composite(im)
    return bg


def main(out):
    items = {i["id"]: i for i in json.load(open("Content/items.json"))}
    recipes = {r["result"]: r for r in json.load(open("Content/recipes.json"))}
    CW, CH, COLS = 560, 380, 3
    rows = math.ceil(len(CONCEPTS) / COLS)
    sheet = Image.new("RGBA", (CW * COLS + 40, CH * rows + 110), (24, 22, 36, 255))
    d = ImageDraw.Draw(sheet)
    d.text((24, 22), "M47 step 4 concepts: Sword Evolved Items, one new object each", font=font(30, True), fill=(247, 209, 78))
    d.text((24, 62), "Left: today (Lantern). Right: concept, 32 px per cell shown at 64. Same footprints and cell counts.", font=font(18), fill=(200, 200, 210))
    for n, (iid, make, shape, text, why) in enumerate(CONCEPTS):
        x0, y0 = 20 + (n % COLS) * CW, 100 + (n // COLS) * CH
        d.rounded_rectangle((x0 + 4, y0 + 4, x0 + CW - 8, y0 + CH - 8), 14, fill=(38, 35, 54, 255))
        it, rec = items[iid], recipes[iid]
        d.text((x0 + 20, y0 + 14), it["name"], font=font(22, True), fill=(246, 241, 230))
        sub = f"{items[rec['vessel']]['name']} + {items[rec['reagent']]['name']}  ·  T{it['tier']} {it['element']}"
        d.text((x0 + 20, y0 + 42), sub, font=font(15), fill=(170, 170, 185))
        cells = it["footprint"]
        now = grid(Image.open(f"Content/sheets/items/{iid}.png").convert("RGBA"), cells, 64)
        art = make().done()
        art = grid(art.resize((art.width * 2, art.height * 2), Image.NEAREST), cells, 64)
        box_y = y0 + 70
        sheet.alpha_composite(now, (x0 + 20, box_y))
        cx = x0 + 20 + now.width + 50
        d.text((x0 + 20 + now.width + 12, box_y + 80), "→", font=font(30, True), fill=(242, 140, 51))
        sheet.alpha_composite(art, (cx, box_y))
        tx = cx + art.width + 16
        tw = x0 + CW - 22 - tx
        ty = box_y
        if tw < 200:  # wide Items: text under the art
            tx, tw, ty = x0 + 20, CW - 50, box_y + max(now.height, art.height) + 14
        d.text((tx, ty), shape, font=font(15, True), fill=(147, 226, 242)); ty += 22
        for line in wrap(d, why, font(14), tw):
            d.text((tx, ty), line, font=font(14), fill=(147, 213, 102)); ty += 18
        ty += 6
        for line in wrap(d, text, font(15), tw):
            d.text((tx, ty), line, font=font(15), fill=(230, 228, 236)); ty += 20
    sheet.convert("RGB").save(out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "concept-sword.png")
