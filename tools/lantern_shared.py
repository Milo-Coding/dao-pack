"""Lantern pixel art for the 12 shared Items, the base Items no Sect owns (GDD 14y, "M37 sign-off").

They were the last Items still drawn as the old 32-pixel sprite doubled. Each keeps the design it has
in the game today with the Lantern treatment, like the Sect batches (tools/lantern_sword.py and the
other lantern_<sect>.py): bright and hard-lit, three tones per color, a dark outline, filling its
cells. Footprints are unchanged. Items are drawn on 80 pixels to a cell and redrawn at 64 for the game,
cleared outside the footprint (lantern_evolved.item_art).

Contact sheet:  python3 tools/lantern_shared.py docs/concept-art/m38
"""
import math
import sys

import lantern_enemies as le
from lantern_art import sparkle
from lantern_cultivators import OUTLINE, Pen, tones
from lantern_evolved import GLINT, INK, bolt, contact_sheet, flame, glossy, item_art as _item_art, leaf

RED, GREEN, GOLD, PURPLE = "d9473d", "4fae6a", "f7d14e", "9c60d8"
WIND = (220, 236, 246)


def wind_slash_talisman():
    """A yellow paper talisman cut at a slant, with a red wind glyph, gold ends and wind slashes
    flying off it."""
    p = Pen(80)
    paper, red, gold = tones("f2d46a"), tones(RED), tones("c4932c")
    pts = [(26, 6), (54, 10), (50, 74), (22, 70)]
    p.poly(pts, paper["base"], paper["line"])
    p.poly([(46, 9), (54, 10), (50, 74), (42, 73)], paper["shadow"])
    p.line([(27, 9), (23, 67)], paper["light"], 2)
    p.poly([(26, 6), (54, 10), (53, 17), (25, 13)], gold["base"], gold["line"])
    p.poly([(23, 63), (51, 67), (50, 74), (22, 70)], gold["base"], gold["line"])
    p.line([(30, 22), (44, 24), (34, 34), (46, 36), (32, 48), (42, 50)], red["line"], 5)
    p.line([(30, 22), (44, 24), (34, 34), (46, 36), (32, 48), (42, 50)], red["base"], 3)
    p.ell((32, 52, 42, 60), red["base"], red["line"])
    for y, x0, l in ((20, 56, 18), (36, 58, 16), (52, 54, 20)):
        p.d.arc((x0 - 4, y - 6, x0 + l, y + 8), 200, 340, fill=WIND + (255,), width=3)
    for y, x0 in ((30, 4), (46, 6)):
        p.line([(x0, y), (x0 + 14, y - 3)], WIND, 2)
    return p.finish()


def jade_pendant():
    """A round jade pendant in a gold rim, a pale jade heart, on a gold cord tied in a V."""
    p = Pen(80)
    j, gold = tones(GREEN), tones(GOLD)
    for pts in ([(20, 4), (30, 20), (34, 30)], [(60, 4), (50, 20), (46, 30)]):
        p.line(pts, gold["line"], 5)
        p.line(pts, gold["base"], 3)
    p.ell((34, 24, 46, 34), gold["base"], gold["line"])
    p.ell((16, 30, 64, 76), gold["base"], gold["line"])
    p.d.arc((18, 32, 62, 74), 20, 160, fill=gold["shadow"] + (255,), width=3)
    p.ell((22, 36, 58, 70), j["base"], j["line"])
    p.d.chord((22, 36, 58, 70), -30, 150, fill=j["shadow"] + (255,))
    p.ell((25, 38, 55, 64), j["base"])
    p.ell((32, 44, 48, 60), tones("c9e8a0")["base"], j["line"])
    p.d.arc((26, 40, 50, 62), 190, 260, fill=(220, 255, 220, 255), width=2)
    p.ell((28, 42, 32, 46), GLINT)
    sparkle(p, 64, 30, GLINT, 3)
    return p.finish()


def minor_healing_pill():
    """A glossy green Pill with a small white cross (the Greater Healing Pill's mark)."""
    p = Pen(80)
    glossy(p, GREEN, 26, (40, 42))
    sparkle(p, 66, 16, GLINT, 3)
    w = tones("f6f1e6")
    p.poly([(37, 38), (45, 38), (45, 44), (51, 44), (51, 52), (45, 52), (45, 58), (37, 58), (37, 52), (31, 52),
            (31, 44), (37, 44)], w["base"], w["line"])
    return p.finish()


def iron_skin_pill():
    """A glossy bronze-brown Pill bound by a riveted iron band."""
    p = Pen(80)
    glossy(p, "9a6a3e", 26, (40, 42))
    iron = tones("8f98a6")
    p.poly([(15, 36), (65, 36), (65, 48), (15, 48)], iron["base"], iron["line"])
    p.d.chord((14, 16, 66, 68), 0, 0, fill=None)
    p.line([(17, 38), (63, 38)], iron["light"], 2)
    p.line([(17, 46), (63, 46)], iron["shadow"], 2)
    for x in (24, 40, 56):
        p.ell((x - 3, 39, x + 3, 45), iron["light"], iron["line"])
    # trim the band to the ball's round edge
    p.d.polygon([(10, 30), (16, 30), (14, 54), (10, 54)], fill=(0, 0, 0, 0))
    p.d.polygon([(64, 30), (70, 30), (70, 54), (66, 54)], fill=(0, 0, 0, 0))
    sparkle(p, 64, 18, GLINT, 3)
    return p.finish()


def qi_gourd():
    """The 1x2 gourd: a tan double gourd with a brown stem, a blue cloth tied at the waist, and a
    wisp of qi rising from the stopper."""
    p = Pen(80, 160)
    g, stem, blue = tones("e3c493"), tones("8a5a2b"), tones("5aa0d8")
    p.poly([(34, 6), (46, 6), (48, 22), (32, 22)], stem["base"], stem["line"])
    p.line([(36, 8), (35, 20)], stem["light"])
    p.ell((20, 18, 60, 70), g["base"], g["line"])
    p.d.chord((20, 18, 60, 70), -30, 150, fill=g["shadow"] + (255,))
    p.ell((23, 20, 57, 62), g["base"])
    p.ell((6, 66, 74, 154), g["base"], g["line"])
    p.d.chord((6, 66, 74, 154), -30, 150, fill=g["shadow"] + (255,))
    p.ell((10, 68, 70, 142), g["base"])
    p.d.arc((26, 24, 50, 54), 190, 260, fill=g["light"] + (255,), width=3)
    p.d.arc((14, 76, 56, 124), 190, 260, fill=g["light"] + (255,), width=4)
    p.ell((28, 28, 33, 33), GLINT)
    p.ell((18, 84, 25, 91), GLINT)
    p.poly([(22, 62), (58, 62), (60, 74), (20, 74)], blue["base"], blue["line"])
    p.line([(23, 64), (57, 64)], blue["light"], 2)
    p.poly([(52, 70), (64, 74), (66, 96), (58, 94), (56, 80)], blue["base"], blue["line"])
    p.poly([(58, 78), (64, 74), (66, 96), (60, 94)], blue["shadow"])
    p.ell((48, 132, 58, 142), g["shadow"])
    for x, y in ((56, 4), (62, 0)):
        p.d.arc((x - 6, y, x + 6, y + 10), 180, 360, fill=(200, 240, 255, 255), width=2)
    return p.finish()


def turtle_shell():
    """The 2x2 shell seen from above: a domed green shell of jade scutes in a dark rim, with a head,
    four flippers and a stub of tail."""
    p = Pen(160)
    sk, sh, lit = tones("6fae48"), tones("3f8f4a"), tones("7cc46a")
    for box in ((64, 4, 96, 36), (14, 124, 44, 152), (116, 124, 146, 152), (10, 38, 40, 64), (120, 38, 150, 64)):
        p.ell(box, sk["base"], sk["line"])
    p.ell((66, 8, 94, 34), sk["base"])
    for x in (73, 87):
        p.ell((x - 3, 16, x + 3, 22), OUTLINE)
        p.px(x - 1, 17, GLINT)
    p.poly([(74, 148), (86, 148), (80, 158)], sk["base"], sk["line"])
    p.ell((16, 24, 144, 150), sh["line"])
    p.ell((18, 26, 142, 148), sh["base"])
    p.d.chord((18, 26, 142, 148), -20, 160, fill=sh["shadow"] + (255,))
    p.ell((24, 28, 136, 136), sh["base"])
    for x, y, r in ((80, 86, 20), (46, 70, 15), (114, 70, 15), (50, 112, 15), (110, 112, 15), (80, 46, 13)):
        pts = [(x + r * math.cos(math.radians(a)), y + r * 0.85 * math.sin(math.radians(a))) for a in range(0, 360, 60)]
        p.poly(pts, lit["base"], sh["line"])
        p.line(pts[3:5], lit["light"], 2)
    p.d.arc((30, 34, 110, 100), 200, 260, fill=lit["light"] + (255,), width=4)
    p.ell((42, 50, 50, 58), GLINT)
    return p.finish()


def whetstone():
    """A grey sharpening stone, wet on top with a glint, sitting in a wooden holder."""
    p = Pen(80)
    stone, wood = tones("8f98a6"), tones("9c6b3b")
    p.poly([(6, 50), (74, 50), (72, 66), (8, 66)], wood["base"], wood["line"])
    p.poly([(58, 50), (74, 50), (72, 66), (56, 66)], wood["shadow"])
    p.line([(8, 52), (72, 52)], wood["light"], 2)
    p.poly([(12, 50), (14, 34), (62, 24), (70, 26), (68, 50)], stone["base"], stone["line"])
    p.poly([(14, 34), (62, 24), (70, 26), (24, 36)], stone["light"], stone["line"])
    p.poly([(56, 30), (70, 26), (68, 50), (56, 50)], stone["shadow"])
    for x, y in ((24, 42), (38, 46), (46, 40)):
        p.px(x, y, stone["line"])
    p.line([(28, 33), (50, 28)], (220, 240, 255), 2)
    sparkle(p, 64, 14, (255, 250, 220), 4)
    sparkle(p, 50, 10, (255, 250, 220), 2)
    return p.finish()


def lucky_coin():
    """A gold cash coin with a square hole, a raised rim and four marks round the hole."""
    p = Pen(80)
    gold = tones("f2c64a")
    p.ell((8, 8, 72, 72), gold["base"], gold["line"])
    p.d.chord((8, 8, 72, 72), -30, 150, fill=gold["shadow"] + (255,))
    p.ell((11, 10, 69, 66), gold["base"])
    p.d.ellipse((16, 16, 64, 64), outline=gold["line"] + (255,), width=2)
    p.d.arc((18, 18, 54, 54), 190, 260, fill=gold["light"] + (255,), width=3)
    for dx, dy in ((0, -16), (0, 16), (-16, 0), (16, 0)):
        x, y = 40 + dx, 40 + dy
        p.poly([(x - 3, y - 2), (x + 3, y - 2), (x + 3, y + 2), (x - 3, y + 2)], gold["line"])
    p.poly([(31, 31), (49, 31), (49, 49), (31, 49)], gold["line"])
    p.d.rectangle((33, 33, 47, 47), fill=(0, 0, 0, 0))
    p.ell((20, 20, 25, 25), GLINT)
    sparkle(p, 68, 10, GLINT, 4)
    return p.finish()


def vine_charm():
    """The L-shaped charm: a green vine from a pink bud at the top, curling down and along to a gold
    ring set with a pink gem, with leaves along it."""
    p = Pen(160)
    v, pink, gold = tones("3f9b4b"), tones("f28db3"), tones(GOLD)
    path = [(38, 22), (44, 44), (34, 68), (44, 92), (40, 112), (54, 130), (80, 136), (104, 128), (118, 134)]
    p.line(path, v["line"], 7)
    p.line(path, v["base"], 4)
    p.line(path[1:6], v["light"], 1)
    for k, (x, y, a) in enumerate(((50, 40, -30), (26, 60, 200), (52, 84, -20), (30, 108, 190), (66, 146, 60),
                                   (92, 124, -60))):
        leaf(p, x, y, 9, "4fae6a" if k % 2 else "6fbe5a", a)
    for x, y in ((24, 30), (58, 58), (22, 90), (78, 146)):
        p.d.arc((x - 6, y - 6, x + 6, y + 6), 0, 270, fill=v["base"] + (255,), width=2)
    p.ell((28, 4, 48, 24), pink["base"], pink["line"])
    p.poly([(30, 18), (38, 26), (46, 18), (38, 22)], v["base"], v["line"])
    p.d.arc((30, 6, 44, 20), 190, 260, fill=pink["light"] + (255,), width=2)
    p.ell((112, 114, 148, 150), gold["base"], gold["line"])
    p.d.arc((112, 114, 148, 150), 20, 160, fill=gold["shadow"] + (255,), width=3)
    p.ell((119, 121, 141, 143), (0, 0, 0), None)
    p.d.ellipse((119, 121, 141, 143), fill=(0, 0, 0, 0), outline=gold["line"] + (255,))
    p.ell((122, 104, 138, 120), pink["base"], pink["line"])
    p.ell((125, 107, 130, 112), GLINT)
    sparkle(p, 150, 106, GLINT, 3)
    return p.finish()


def bird(p, col, crest, talon, tail_fn=None):
    """A small bird in flight facing right, wings up, as the shared Beasts are drawn today."""
    b, c, t = tones(col), tones(crest), tones(talon)
    if tail_fn:
        tail_fn(p)
    else:
        p.poly([(22, 46), (4, 50), (8, 62), (26, 54)], b["shadow"], b["line"])
    for x in (36, 46):
        p.line([(x, 58), (x - 2, 70)], t["line"], 4)
        p.line([(x, 58), (x - 2, 70)], t["base"], 2)
        p.line([(x - 6, 72), (x + 2, 70)], t["base"], 2)
    p.ell((20, 34, 60, 62), b["base"], b["line"])
    p.d.chord((20, 34, 60, 62), 10, 170, fill=b["shadow"] + (255,))
    p.ell((48, 18, 72, 42), b["base"], b["line"])
    p.d.chord((48, 18, 72, 42), 30, 150, fill=b["shadow"] + (255,))
    p.poly([(70, 26), (79, 31), (70, 35)], t["base"], t["line"])
    p.ell((60, 24, 66, 30), (250, 245, 230), OUTLINE)
    p.ell((62, 26, 65, 29), OUTLINE)
    p.poly([(28, 42), (14, 10), (26, 16), (34, 6), (40, 22), (46, 40)], b["base"], b["line"])
    p.poly([(28, 42), (14, 10), (24, 24), (40, 40)], b["light"])
    p.poly([(36, 40), (52, 12), (56, 22), (50, 42)], b["shadow"], b["line"])
    return b, c


def fire_crow():
    """A red crow in flight, an orange flame crest and a burning tail."""
    p = Pen(80)

    def tail(p):
        flame(p, 14, 58, 26, "f28c33")
        p.poly([(24, 44), (2, 44), (8, 58), (26, 54)], tones(RED)["shadow"], tones(RED)["line"])
    bird(p, RED, "f28c33", "f2c94c", tail)
    flame(p, 60, 22, 14, "f28c33")
    flame(p, 66, 22, 10, "f2c94c")
    return p.finish()


def thunder_hawk():
    """A purple hawk in flight, a hooked yellow beak, yellow talons and a lightning crest."""
    p = Pen(80)
    bird(p, PURPLE, GOLD, "f2c94c")
    bolt(p, [(60, 18), (64, 10), (60, 10), (66, 2)], 2)
    sparkle(p, 12, 66, (255, 240, 150), 3)
    sparkle(p, 74, 50, (255, 240, 150), 2)
    return p.finish()


def spirit_fox():
    """The 1x2-wide Beast: an orange fox trotting left, a white muzzle and chest, dark legs and a
    big bushy tail with a cream tip, a jade spirit wisp at the tail."""
    p = Pen(160, 80)
    f, w, dk = tones("f28c33"), tones("f6f1e6"), tones("6a2f2a")
    for x, top in ((56, 52), (68, 54), (104, 52), (116, 54)):
        p.poly([(x - 4, top), (x + 4, top), (x + 3, 74), (x - 5, 74)], dk["base"], dk["line"])
    tail = [(106, 50), (112, 32), (124, 18), (142, 8), (158, 8), (158, 22), (150, 36), (136, 48), (118, 56)]
    p.poly(tail, f["base"], f["line"])
    p.poly([(118, 50), (140, 40), (156, 22), (158, 22), (150, 36), (136, 48), (118, 56)], f["shadow"])
    p.line([(116, 32), (128, 20), (140, 13)], f["light"], 2)
    p.poly([(144, 8), (158, 8), (158, 22), (150, 18)], w["base"], w["line"])
    p.ell((44, 34, 126, 62), f["base"], f["line"])
    p.d.chord((44, 34, 126, 62), 10, 170, fill=f["shadow"] + (255,))
    p.poly([(58, 52), (110, 52), (104, 60), (62, 60)], w["base"])
    p.ell((14, 18, 54, 52), f["base"], f["line"])
    for x0 in (20, 38):
        p.poly([(x0, 24), (x0 + 4, 2), (x0 + 14, 20)], f["base"], f["line"])
        p.poly([(x0 + 3, 20), (x0 + 5, 8), (x0 + 10, 19)], dk["base"])
    p.poly([(18, 32), (2, 40), (4, 46), (24, 50), (40, 46)], w["base"], w["line"])
    p.ell((0, 38, 6, 44), OUTLINE)
    p.line([(22, 32), (30, 30)], OUTLINE, 2)
    p.ell((24, 26, 29, 31), OUTLINE)
    p.px(25, 27, GLINT)
    for x, y in ((128, 8), (116, 18)):
        p.ell((x - 3, y - 3, x + 3, y + 3), (160, 230, 190))
    return p.finish()


ITEMS = {
    "wind_slash_talisman": wind_slash_talisman, "jade_pendant": jade_pendant,
    "minor_healing_pill": minor_healing_pill, "iron_skin_pill": iron_skin_pill, "qi_gourd": qi_gourd,
    "turtle_shell": turtle_shell, "whetstone": whetstone, "lucky_coin": lucky_coin, "vine_charm": vine_charm,
    "fire_crow": fire_crow, "spirit_fox": spirit_fox, "thunder_hawk": thunder_hawk,
}


def item_art(item_id):
    """A shared Item at 64 pixels to a cell, cleared outside its footprint."""
    return _item_art(sys.modules[__name__], item_id)


def main(out_dir):
    contact_sheet(sys.modules[__name__], "Shared Items", f"{out_dir}/shared-items.png", right="Lantern")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/m38")
