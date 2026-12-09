"""Second round of concepts for two Sword Evolved Items (GDD 14ab step 4): Thunderclap Saber and Mountain Cleaver.

Usage: python3 tools/concept_evolved_sword_redo.py out.png   (needs Pillow)
Draws two new options for each, beside today's sprite and the first concept.
"""
import json, sys
from PIL import Image, ImageDraw
from concept_evolved_sword import Art, P, col, font, wrap, grid, thunderclap_saber, mountain_cleaver, tribulation_saber

L4 = [[0, 0], [0, 1], [0, 2], [1, 2]]
P5 = [[0, 0], [1, 0], [0, 1], [1, 1], [0, 2]]


def thunderclap_beak():
    """Option A: the blade's tip is the Thunder Hawk's hooked beak; the hilt is its head."""
    a = Art(L4)
    a.ell(16, 8, 8, 7, "P"); a.circ(16, 6, 5, "p")  # the hawk's head as the pommel
    a.circ(18, 6, 2, "y"); a.px(18, 6, "k")
    a.poly([(8, 8), (2, 12), (8, 12)], "Y")
    a.rect(13, 14, 19, 28, "P")
    for y in range(15, 28, 3):
        a.line([(13, y), (19, y + 1)], "p")
    for i, x in enumerate((4, 9, 14, 19, 24)):  # a guard of thunder feathers
        a.poly([(x, 28), (x + 5, 28), (x + 2 + (i - 2), 35)], "y" if i % 2 else "Y")
    blade = [(11, 34), (22, 34), (24, 60), (30, 74), (42, 80), (58, 78), (62, 84), (50, 92), (34, 92), (20, 84), (12, 70)]
    a.poly(blade, "p")  # the saber hooks into the beak
    a.line([(20, 36), (22, 60), (28, 76), (42, 84), (58, 82)], "w", 2)
    for y in range(40, 70, 7):  # feather notches along the spine
        a.poly([(11, y), (7, y + 3), (12, y + 5)], "y")
    a.line([(62, 84), (56, 72), (61, 70), (54, 64)], "y", 2)  # the thunderclap
    a.line([(48, 76), (46, 68)], "y")
    return a


def thunderclap_wingguard():
    """Option B: the hawk's wing wraps the hand as a knuckle guard; its talons grip a storm orb."""
    a = Art(L4)
    a.poly([(16, 2), (21, 10), (20, 36), (17, 62), (11, 62), (14, 34)], "p")
    a.line([(19, 8), (18, 36), (15, 60)], "w")
    for y in (16, 30, 46):
        a.line([(8, y), (13, y - 2)], "y"); a.line([(22, y + 2), (27, y)], "y")
    a.rect(6, 62, 26, 65, "Y")
    a.rect(13, 66, 17, 86, "P")
    import math
    for i in range(0, 13):  # the wing, one feathered D-guard round the hand
        t = math.radians(-80 + i * 14)
        x, y = 22 + 36 * math.cos(t), 77 + 14 * math.sin(t)
        ox, oy = 22 + 44 * math.cos(t + 0.12), 77 + 19 * math.sin(t + 0.12)
        a.poly([(x - 3 * math.sin(t), y), (ox, oy), (x + 3, y + 3 * math.cos(t))], "P")
        a.circ(x, y, 4, "p")
        if i % 3 == 1:
            a.line([(x, y), (ox, oy)], "y")
    a.line([(46, 70), (50, 78), (46, 80), (50, 86)], "y", 2)
    a.circ(15, 90, 5, "c"); a.circ(15, 90, 2, "w")  # storm orb pommel
    for dx in (-5, 0, 5):
        a.line([(15 + dx, 84), (15 + dx * 1.3, 88)], "Y", 2)  # talons
    return a


def cleaver_grindstone():
    """Option A: the Whetstone is a grinding wheel set in the blade's corner, honing the edge as it swings."""
    a = Art(P5)
    a.poly([(8, 6), (54, 6), (58, 60), (10, 62)], "g")
    a.poly([(50, 6), (54, 6), (58, 60), (52, 60)], "w")  # the honed edge
    a.line([(12, 10), (12, 58)], "G", 2)  # spine
    a.circ(46, 16, 13, "u"); a.circ(46, 16, 10, "t"); a.circ(46, 16, 3, "U")  # the whetstone wheel
    for ang in range(0, 360, 60):
        import math
        r = math.radians(ang)
        a.line([(46, 16), (46 + round(9 * math.cos(r)), 16 + round(9 * math.sin(r)))], "u")
    for x, y, c in ((60, 26, "y"), (62, 32, "o"), (56, 34, "y"), (62, 40, "o"), (59, 44, "y")):  # sparks
        a.line([(x - 3, y - 3), (x, y)], c)
    a.circ(22, 40, 4, "G"); a.circ(22, 40, 2, "d")
    a.rect(10, 62, 22, 66, "Y")
    a.rect(13, 67, 19, 90, "U")
    for y in range(69, 90, 4):
        a.line([(13, y), (19, y + 2)], "u")
    a.circ(16, 92, 4, "Y"); a.circ(16, 92, 2, "U")
    return a


def cleaver_mountain():
    """Option B: a mountain hewn into a blade: stone body in strata, only the edge honed to steel, a pine on the peak."""
    a = Art(P5)
    body = [(8, 62), (6, 20), (14, 10), (22, 16), (32, 4), (40, 12), (48, 8), (56, 18), (56, 62)]
    a.poly(body, "u")
    for y, c in ((24, "t"), (34, "U"), (44, "t"), (54, "U")):  # strata
        a.line([(8, y), (50, y - 2)], c, 2)
    a.poly([(50, 18), (56, 18), (60, 62), (52, 62)], "g")
    a.line([(57, 22), (59, 60)], "w", 2)  # the honed edge
    a.poly([(32, 0), (27, 10), (37, 10)], "n"); a.poly([(32, 4), (26, 14), (38, 14)], "N"); a.rect(31, 14, 32, 16, "U")  # pine
    a.line([(40, 6), (50, 4)], "w"); a.line([(42, 9), (48, 8)], "c")  # a wisp of cloud
    a.rect(8, 62, 24, 66, "G")
    a.rect(12, 67, 20, 88, "U")
    for y in range(68, 88, 3):  # rope grip
        a.line([(12, y), (20, y + 2)], "t")
    a.rect(10, 88, 22, 94, "G"); a.rect(10, 88, 22, 89, "g")  # stone-block pommel
    return a


ROWS = [
    ("thunderclap_saber", "Storm Saber + Thunder Hawk · T3 lightning · L4", thunderclap_saber, [
        ("A: Hawk-beak saber", thunderclap_beak,
         "Held point down, the saber hooks at its tip into the Thunder Hawk's beak, and thunder cracks off the hook. The hilt is the hawk's head; the guard is thunder feathers.",
         "L: the blade hooks round at the tip"),
        ("B: Wing-guard saber", thunderclap_wingguard,
         "The hawk's wing wraps the hand as a knuckle guard, feather by feather. Its talons grip a storm orb as the pommel.",
         "L: the wing guard sweeps out beside the hilt"),
    ]),
    ("mountain_cleaver", "Heavy Broadsword + Whetstone · T3 metal · P5", mountain_cleaver, [
        ("A: Grindstone cleaver", cleaver_grindstone,
         "The Whetstone is a grinding wheel set into the blade's corner, honing the edge with every swing in a spray of sparks.",
         "P: a square blade plus the handle"),
        ("B: Hewn mountain", cleaver_mountain,
         "A mountain cut into a blade: stone in strata, a pine on the peak, and only the edge ground down to steel. A rope grip and a stone pommel.",
         "P: the mountain slab plus the handle"),
    ]),
]


def main(out):
    items = {i["id"]: i for i in json.load(open("Content/items.json"))}
    CW, CH = 1200, 340
    sheet = Image.new("RGBA", (CW + 40, CH * len(ROWS) + 100), (24, 22, 36, 255))
    d = ImageDraw.Draw(sheet)
    d.text((24, 22), "M47 step 4, round 2: Thunderclap Saber and Mountain Cleaver", font=font(30, True), fill=(247, 209, 78))
    d.text((24, 62), "Today, the first concept, then two new options. 32 px per cell shown at 64. Footprints unchanged.", font=font(18), fill=(200, 200, 210))
    for n, (iid, sub, first, options) in enumerate(ROWS):
        x0, y0 = 20, 100 + n * CH
        d.rounded_rectangle((x0 + 4, y0 + 4, x0 + CW - 8, y0 + CH - 8), 14, fill=(38, 35, 54, 255))
        it = items[iid]
        cells = it["footprint"]
        d.text((x0 + 20, y0 + 14), it["name"], font=font(24, True), fill=(246, 241, 230))
        d.text((x0 + 20, y0 + 46), sub, font=font(16), fill=(170, 170, 185))
        def big(a):
            im = a.done()
            return grid(im.resize((im.width * 2, im.height * 2), Image.NEAREST), cells, 64)
        now = grid(Image.open(f"Content/sheets/items/{iid}.png").convert("RGBA"), cells, 64)
        y = y0 + 84
        x = x0 + 20
        for label, im in (("today", now), ("first concept", big(first()))):
            d.text((x, y - 4), label, font=font(14, True), fill=(140, 140, 160))
            sheet.alpha_composite(im, (x, y + 16))
            x += im.width + 30
        x += 10
        d.line((x - 20, y, x - 20, y + 240), fill=(80, 76, 100), width=2)
        for title, make, text, why in options:
            im = big(make())
            d.text((x, y - 4), title, font=font(16, True), fill=(242, 140, 51))
            sheet.alpha_composite(im, (x, y + 16))
            tx, tw = x + im.width + 16, 240
            ty = y + 16
            d.text((tx, ty), why, font=font(14), fill=(147, 213, 102)); ty += 22
            for line in wrap(d, text, font(15), tw):
                d.text((tx, ty), line, font=font(15), fill=(230, 228, 236)); ty += 20
            x = tx + tw + 30
    sheet.convert("RGB").save(out)




def cleaver_spine_left():
    """The first concept turned 90 degrees: the mountain-ridge spine runs down the left, over the handle; the edge is on the right."""
    a = Art(P5)
    a.poly([(12, 4), (56, 6), (60, 60), (12, 62)], "g")
    a.poly([(50, 6), (56, 6), (60, 60), (52, 60)], "w")  # the honed edge
    ridge = [(16, 2), (6, 8), (12, 16), (1, 24), (12, 32), (4, 40), (12, 48), (3, 56), (16, 62)]
    a.poly(ridge, "u")  # the Whetstone grown into a mountain spine
    a.rect(13, 2, 18, 62, "u")
    for x, y in ((6, 9), (2, 25), (5, 41), (4, 57)):
        a.line([(x + 1, y), (x + 7, y + 3)], "t")
    a.circ(36, 14, 5, "G"); a.circ(36, 14, 3, "d")  # ring hole
    a.rect(9, 62, 23, 66, "Y")
    a.rect(13, 66, 19, 92, "U")
    for y in range(68, 92, 4):
        a.line([(13, y), (19, y + 2)], "u")
    return a


def main3(out):
    items = {i["id"]: i for i in json.load(open("Content/items.json"))}
    picks = [
        ("thunderclap_saber", [("today", None), ("picked: A, Hawk-beak saber", thunderclap_beak)]),
        ("mountain_cleaver", [("today", None), ("first concept", mountain_cleaver), ("spine on the left", cleaver_spine_left)]),
    ]
    sheet = Image.new("RGBA", (1000, 760), (24, 22, 36, 255))
    d = ImageDraw.Draw(sheet)
    d.text((24, 22), "M47 step 4, round 3", font=font(30, True), fill=(247, 209, 78))
    for n, (iid, cols) in enumerate(picks):
        x0, y0 = 20, 80 + n * 330
        cells = items[iid]["footprint"]
        d.rounded_rectangle((x0 + 4, y0 + 4, 980, y0 + 320), 14, fill=(38, 35, 54, 255))
        d.text((x0 + 20, y0 + 12), items[iid]["name"], font=font(22, True), fill=(246, 241, 230))
        x = x0 + 20
        for label, make in cols:
            if make is None:
                im = grid(Image.open(f"Content/sheets/items/{iid}.png").convert("RGBA"), cells, 64)
            else:
                im = make().done()
                im = grid(im.resize((im.width * 2, im.height * 2), Image.NEAREST), cells, 64)
            d.text((x, y0 + 44), label, font=font(15, True), fill=(242, 140, 51) if make else (140, 140, 160))
            sheet.alpha_composite(im, (x, y0 + 66 - (0 if im.height <= 160 else 0)))
            x += max(im.width, d.textlength(label, font=font(15, True))) + 50
    sheet.convert("RGB").save(out)


def tribulation_beak():
    """Thunderclap's hawk-beak saber grown up: held point up, the blade curls over into a great hooked beak,
    a tribulation cloud caught in its crook. The hawk-head pommel holds the Paralysis Needle as its spike."""
    a = Art(P5)
    outer = [(9, 64), (8, 30), (13, 12), (26, 3), (44, 2), (58, 10), (62, 26), (60, 44), (54, 54)]
    inner = [(52, 42), (52, 28), (47, 18), (37, 13), (28, 17), (24, 28), (24, 64)]
    a.poly(outer + inner, "p")  # the blade, curled into a beak
    a.line([(24, 62), (24, 28), (28, 18), (37, 14), (47, 19), (52, 29), (53, 44)], "w", 2)  # honed inner edge
    for y in range(22, 60, 8):  # thunder feathers along the spine
        a.poly([(9, y), (3, y + 3), (9, y + 6)], "y")
    a.poly([(26, 4), (30, 1), (34, 4)], "y"); a.poly([(46, 3), (51, 2), (52, 7)], "y")
    for x, y, r in ((37, 30, 8), (45, 38, 6), (31, 40, 6)):  # the tribulation cloud in the crook
        a.circ(x, y, r, "d")
    a.circ(36, 28, 4, "G")
    a.line([(36, 38), (32, 46), (36, 48), (28, 58)], "y", 2)  # it strikes the blade
    a.line([(54, 52), (50, 60)], "y"); a.line([(56, 50), (60, 60)], "y")  # and arcs off the beak's tip
    for i, x in enumerate((4, 9, 14, 19, 24)):  # guard of thunder feathers
        a.poly([(x, 68), (x + 5, 68), (x + 2 + (i - 2), 62)], "y" if i % 2 else "Y")
    a.rect(13, 68, 19, 80, "P")
    for y in range(69, 80, 3):
        a.line([(13, y), (19, y + 1)], "p")
    a.ell(16, 86, 8, 6, "P"); a.circ(16, 88, 5, "p")  # hawk-head pommel
    a.circ(18, 86, 2, "y"); a.px(18, 86, "k")
    a.poly([(14, 91), (18, 91), (16, 96)], "c")  # the Paralysis Needle
    return a


def main4(out):
    items = {i["id"]: i for i in json.load(open("Content/items.json"))}
    sheet = Image.new("RGBA", (900, 400), (24, 22, 36, 255))
    d = ImageDraw.Draw(sheet)
    d.text((24, 22), "Tribulation Saber: the hawk-beak carried on", font=font(28, True), fill=(247, 209, 78))
    d.text((24, 58), "Thunderclap Saber + Paralysis Needle  ·  T5 lightning  ·  P5, as now", font=font(16), fill=(170, 170, 185))
    x, y = 30, 110
    for label, iid, make in (("Thunderclap Saber (picked)", "thunderclap_saber", thunderclap_beak),
                             ("Tribulation Saber: today", "tribulation_saber", None),
                             ("first concept", "tribulation_saber", tribulation_saber),
                             ("hawk-beak version", "tribulation_saber", tribulation_beak)):
        cells = items[iid]["footprint"]
        if make is None:
            im = grid(Image.open(f"Content/sheets/items/{iid}.png").convert("RGBA"), cells, 64)
        else:
            im = make().done()
            im = grid(im.resize((im.width * 2, im.height * 2), Image.NEAREST), cells, 64)
        d.text((x, y - 24), label, font=font(14, True), fill=(242, 140, 51) if make is tribulation_beak else (150, 150, 170))
        sheet.alpha_composite(im, (x, y))
        x += int(max(im.width, d.textlength(label, font=font(14, True)))) + 40
    sheet.convert("RGB").save(out)


def tribulation_birdhilt():
    """The first concept (a jagged bolt of a blade under a tribulation cloud) with Thunderclap's hawk hilt:
    thunder-feather guard and hawk-head pommel, the Paralysis Needle as the pommel spike."""
    a = Art(P5)
    blade = [(14, 4), (19, 14), (15, 24), (20, 36), (16, 48), (20, 60), (17, 68), (11, 68), (13, 58), (9, 46), (13, 34), (8, 22), (12, 12)]
    a.poly(blade, "p")
    a.line([(14, 8), (12, 22), (16, 34), (12, 46), (15, 58), (14, 66)], "y", 2)
    for x, y, r in ((40, 14, 12), (54, 22, 10), (34, 28, 11), (50, 38, 11), (36, 44, 8)):  # tribulation cloud
        a.circ(x, y, r, "d")
    for x, y, r in ((40, 12, 7), (54, 20, 5), (48, 36, 6)):
        a.circ(x, y, r, "G")
    a.line([(30, 20), (24, 26), (28, 28), (20, 34)], "y", 2)
    a.line([(36, 46), (28, 52), (31, 54), (21, 60)], "y", 2)
    for i, x in enumerate((4, 9, 14, 19, 24)):  # Thunderclap's guard of thunder feathers
        a.poly([(x, 67), (x + 5, 67), (x + 2 + (i - 2), 74)], "y" if i % 2 else "Y")
    a.rect(13, 74, 19, 82, "P")
    for y in range(75, 82, 3):
        a.line([(13, y), (19, y + 1)], "p")
    a.ell(16, 87, 8, 6, "P"); a.circ(16, 88, 5, "p")  # hawk-head pommel
    a.circ(18, 87, 2, "y"); a.px(18, 87, "k")
    a.poly([(24, 87), (29, 89), (24, 91)], "Y")  # beak
    a.poly([(14, 92), (18, 92), (16, 96)], "c")  # the Paralysis Needle
    return a


def main5(out):
    items = {i["id"]: i for i in json.load(open("Content/items.json"))}
    sheet = Image.new("RGBA", (760, 400), (24, 22, 36, 255))
    d = ImageDraw.Draw(sheet)
    d.text((24, 22), "Tribulation Saber: first concept with the hawk hilt", font=font(28, True), fill=(247, 209, 78))
    d.text((24, 58), "Thunderclap Saber + Paralysis Needle  ·  T5 lightning  ·  P5, as now", font=font(16), fill=(170, 170, 185))
    x, y = 30, 110
    for label, iid, make in (("Thunderclap Saber (picked)", "thunderclap_saber", thunderclap_beak),
                             ("first concept", "tribulation_saber", tribulation_saber),
                             ("with the hawk hilt", "tribulation_saber", tribulation_birdhilt)):
        cells = items[iid]["footprint"]
        im = make().done()
        im = grid(im.resize((im.width * 2, im.height * 2), Image.NEAREST), cells, 64)
        d.text((x, y - 24), label, font=font(14, True), fill=(242, 140, 51) if make is tribulation_birdhilt else (150, 150, 170))
        sheet.alpha_composite(im, (x, y))
        x += int(max(im.width, d.textlength(label, font=font(14, True)))) + 50
    sheet.convert("RGB").save(out)


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[2] == "birdhilt":
        main5(sys.argv[1])
    elif len(sys.argv) > 2 and sys.argv[2] == "tribulation":
        main4(sys.argv[1])
    elif len(sys.argv) > 2 and sys.argv[2] == "round3":
        main3(sys.argv[1])
    else:
        main(sys.argv[1] if len(sys.argv) > 1 else "concept-redo.png")
