#!/usr/bin/env python3
"""The M29b Skins (GDD 14u): two more characters per Path, as shapes in the 64-unit art box.

They use the shape helpers and the current pixel style of tools/concept_art.py, and
tools/skin_art.py turns each into a full sheet. Draw order is back to front.

Preview all eight in idle:  python3 tools/skin_characters.py out.png
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_sheets  # noqa: E402,F401  (loads the tools in the order their imports expect)
from concept_art import E, L, P, bezier  # noqa: E402

FACE = dict(skin="f1c9a2", eye="1b1626", mouth="8c2533", blush="f28db3", boot="4b4f5c")


def boots():
    return [L("boot", (21, 58), (21, 63), 6), L("boot", (38, 58), (38, 63), 6)]


def eyes(y=17, h=3.5):
    return [E("eye", 25, y, 27.5, y + h, flat=True), E("eye", 33, y, 35.5, y + h, flat=True)]


def mouth():
    return [L("mouth", (29.5, 23.5), (31.5, 23.5), 1, flat=True)]


def blush():
    return [E("blush", 23, 21, 26, 23, flat=True, detail=True), E("blush", 35, 21, 38, 23, flat=True, detail=True)]


def robe(color="robe", inner="inner", sash="sash"):
    return [
        P(color, [(20, 27), (40, 27), (47, 60), (13, 60)]),
        P(inner, [(26, 27), (34, 27), (30, 35)]),
        P(sash, [(16, 41), (44, 41), (45, 45), (15, 45)]),
    ]


def back_arm(sleeve="robe"):
    return [L(sleeve, (22, 31), (18, 45), 6), E("skin", 15, 43, 21, 49)]


# MARK: Sword

def blind_elder():
    """Sword: an old man with a cloth blindfold and a cane-sword."""
    colors = dict(FACE, skin="e8b98f", hair="f6f1e6", robe="7c8291", inner="bcc1cc", sash="5c3b21",
                  cloth="2b4f9c", cane="9c6b3b", metal="bcc1cc", gold="c4932c")
    s = boots() + robe() + [
        P("inner", [(29, 35), (31, 35), (33, 60), (27, 60)]),
        L("cloth", (20, 17), (12, 27), 2, flat=True), L("cloth", (20, 18), (14, 30), 2, flat=True),
    ] + back_arm() + [
        E("skin", 21, 7, 39, 27),
        # White hair swept back into a small knot, and a long beard.
        P("hair", bezier((20, 18), (19, 5), (41, 5), (40, 18)) + [(38, 12), (30, 10), (22, 12)]),
        E("hair", 26, 0, 34, 7),
        P("hair", [(19, 12), (22, 12), (22, 22), (19, 20)]), P("hair", [(38, 12), (41, 12), (41, 20), (38, 22)]),
        P("hair", [(23, 22), (37, 22), (35, 34), (31, 44), (29, 44), (25, 34)]),
        L("hair", (24, 22), (36, 22), 2, flat=True),
        # The blindfold.
        P("cloth", [(20, 15), (40, 15), (40, 20), (20, 20)]),
        # The cane-sword, a sliver of blade showing at the joint.
        L("cane", (47, 12), (47, 63), 3),
        L("metal", (47, 22), (47, 26), 3),
        L("gold", (47, 21), (47, 21.5), 3), L("gold", (47, 26.5), (47, 27), 3),
        E("cane", 44.5, 9, 49.5, 14),
        L("robe", (39, 31), (45, 40), 6),
        E("skin", 43, 37, 49, 43),
    ]
    return dict(colors=colors, shapes=s, accent={"cloth"})


def flying_prodigy():
    """Sword: a young girl in red ribbons with a jian floating behind her shoulder."""
    colors = dict(FACE, hair="5c3b21", robe="f6f1e6", inner="d9473d", sash="d9473d", ribbon="d9473d",
                  trim="d9473d", aura="93e2f2", metal="bcc1cc", hilt="5c3b21", gold="f7d14e")
    s = [
        # The floating jian, rising up and forward behind her, in a pale aura.
        L("aura", (44, 19), (62, -5), 6),
        L("metal", (46, 16), (61, -4), 3),
        L("hilt", (41, 23), (45, 18), 3),
        L("gold", (42, 15), (48, 20), 2),
    ] + boots() + robe() + [
        P("trim", [(14, 56), (46, 56), (47, 60), (13, 60)]),
        L("ribbon", (37, 44), (41, 53), 2, flat=True),
    ] + back_arm() + [
        E("skin", 21, 7, 39, 27),
        P("hair", bezier((20, 19), (19, 6), (41, 6), (40, 19)) + [(38, 13), (34, 15), (30, 13), (26, 15), (22, 13)]),
        P("hair", [(19, 12), (22, 12), (22, 24), (19, 22)]), P("hair", [(38, 12), (41, 12), (41, 20), (38, 21)]),
        # Twin buns tied with red ribbons that trail down.
        E("hair", 15, 3, 24, 12), E("hair", 36, 3, 45, 12),
        L("ribbon", (17, 11), (12, 21), 2, flat=True), L("ribbon", (43, 11), (48, 19), 2, flat=True),
        E("ribbon", 18, 9, 22, 12, flat=True), E("ribbon", 38, 9, 42, 12, flat=True),
    ] + eyes() + blush() + mouth() + [
        # The front hand reaches toward the sword.
        L("robe", (39, 31), (46, 36), 6),
        E("skin", 44, 33, 50, 39),
    ]
    return dict(colors=colors, shapes=s, accent={"ribbon", "blush", "aura"})


# MARK: Alchemy

def herb_gatherer():
    """Alchemy: a young woman with a basket of spirit herbs on her back and a sickle."""
    colors = dict(FACE, hair="5c3b21", robe="3f9b4b", inner="e3c493", sash="e3c493", basket="c4932c",
                  weave="9c6b3b", leaf="93d566", leaf2="25613b", flower="f28db3", handle="9c6b3b", metal="bcc1cc")
    s = [
        # The basket behind her left shoulder, herbs spilling over the rim.
        L("leaf", (10, 12), (6, 2), 3), L("leaf2", (14, 12), (14, 0), 3), L("leaf", (18, 12), (22, 3), 3),
        E("flower", 3, 0, 8, 5),
        P("basket", [(6, 12), (22, 12), (20, 34), (8, 34)]),
        L("weave", (7, 18), (21, 18), 1, flat=True), L("weave", (7.5, 24), (20.5, 24), 1, flat=True),
        L("weave", (8, 30), (20, 30), 1, flat=True),
        P("weave", [(5, 11), (23, 11), (23, 13), (5, 13)]),
    ] + boots() + robe() + [
        P("inner", [(29, 35), (31, 35), (34, 60), (28, 60)]),
        L("weave", (23, 28), (34, 42), 2, flat=True),
    ] + back_arm() + [
        E("skin", 21, 7, 39, 27),
        P("hair", bezier((20, 19), (19, 6), (41, 6), (40, 19)) + [(36, 13), (28, 12), (22, 15)]),
        P("hair", [(19, 12), (22, 12), (22, 24), (19, 22)]),
        # A long braid over the front shoulder.
        P("hair", [(38, 12), (41, 12), (42, 22), (40, 34), (37, 34), (38, 22)]),
        E("leaf", 37, 32, 41, 36, flat=True),
        E("flower", 20, 8, 25, 13, flat=True),
    ] + eyes() + blush() + mouth() + [
        # The sickle, blade forward.
        L("handle", (46, 32), (46, 46), 2.5),
        P("metal", bezier((46, 32), (46, 22), (56, 20), (59, 27)) + bezier((56, 28), (53, 24), (48, 26), (47, 33))),
        L("robe", (39, 31), (45, 39), 6),
        E("skin", 43, 36, 49, 42),
    ]
    return dict(colors=colors, shapes=s, accent={"flower", "leaf"})


def furnace_apprentice():
    """Alchemy: a soot-smudged boy with a big bellows fan and little flame wisps."""
    colors = dict(FACE, hair="1b1626", robe="8c2533", inner="f6f1e6", sash="5c3b21", band="f6f1e6",
                  soot="4b4f5c", apron="9c6b3b", fan="f7d14e", rib="c4932c", fanhandle="5c3b21",
                  flame="f28c33", core="f7d14e")

    def wisp(x, y, r=2.5):
        return [P("flame", [(x - r, y), (x, y - r * 2.6), (x + r, y), (x, y + r)]), E("core", x - 1, y - 1.5, x + 1, y + 1, flat=True)]

    s = wisp(8, 10) + wisp(56, 52, 2) + boots() + robe() + [
        # A work apron over the tunic.
        P("apron", [(22, 44), (38, 44), (40, 58), (20, 58)]),
        L("apron", (24, 30), (23, 44), 1.5, flat=True), L("apron", (36, 30), (37, 44), 1.5, flat=True),
    ] + back_arm() + [
        E("skin", 21, 7, 39, 27),
        # Spiky short hair under a white sweatband.
        P("hair", [(20, 15), (19, 6), (23, 8), (25, 2), (29, 6), (32, 1), (34, 6), (38, 3), (39, 8), (42, 7), (40, 15)]),
        P("band", [(20, 12), (40, 12), (40, 15), (20, 15)]),
        L("band", (20, 13), (15, 17), 2, flat=True),
    ] + eyes() + mouth() + [
        E("soot", 22, 21, 26, 24, flat=True), E("soot", 35, 23, 37, 25, flat=True),
        # The big round fan, held up in front.
        L("fanhandle", (46, 38), (46, 46), 2.5),
        E("fan", 37, 18, 57, 38),
        L("rib", (47, 37), (40, 23), 1, flat=True), L("rib", (47, 37), (47, 19), 1, flat=True),
        L("rib", (47, 37), (54, 23), 1, flat=True),
        L("robe", (39, 31), (45, 41), 6),
        E("skin", 43, 38, 49, 44),
    ] + wisp(58, 14)
    return dict(colors=colors, shapes=s, accent={"flame", "core", "fan"})


# MARK: Mage

def thunder_sage():
    """Mage: a bearded middle-aged man with a feather fan, lightning at his hand."""
    colors = dict(FACE, skin="e8b98f", hair="1b1626", robe="2b4f9c", inner="f6f1e6", sash="f7d14e",
                  trim="f7d14e", crown="f7d14e", feather="f6f1e6", quill="bcc1cc", bolt="f7d14e", spark="93e2f2")
    s = boots() + robe() + [
        P("trim", [(14, 56), (46, 56), (47, 60), (13, 60)]),
        # The feather fan in the back hand.
        P("feather", [(9, 30), (17, 28), (19, 40), (13, 43), (7, 38)]),
        L("quill", (13, 31), (15, 43), 1, flat=True), L("quill", (10, 33), (14, 42), 1, flat=True),
        L("quill", (16, 30), (16, 43), 1, flat=True),
    ] + back_arm() + [
        E("skin", 21, 7, 39, 27),
        P("hair", bezier((20, 17), (19, 5), (41, 5), (40, 17)) + [(36, 12), (24, 12)]),
        P("hair", [(19, 11), (22, 11), (22, 21), (19, 19)]), P("hair", [(38, 11), (41, 11), (41, 19), (38, 21)]),
        # A topknot in a gold crown.
        E("hair", 26, -1, 34, 6), P("crown", [(26, 3), (34, 3), (33, 7), (27, 7)]),
    ] + eyes(17, 3) + [
        L("eye", (24, 15), (28, 14.5), 1, flat=True), L("eye", (32, 14.5), (36, 15), 1, flat=True),
        # Mustache and a pointed beard.
        P("hair", [(25, 23), (35, 23), (33, 25), (30, 24), (27, 25)]),
        P("hair", [(27, 25), (33, 25), (31, 33), (29, 33)]),
        # Lightning crackles at the raised front hand.
        L("robe", (39, 31), (46, 26), 6),
        E("skin", 44, 22, 50, 28),
        L("bolt", (49, 22), (53, 14), 2, flat=True), L("bolt", (53, 14), (51, 12), 2, flat=True),
        L("bolt", (51, 12), (56, 3), 2, flat=True),
        L("bolt", (51, 25), (58, 23), 2, flat=True), L("bolt", (58, 23), (57, 27), 2, flat=True),
        L("bolt", (57, 27), (63, 25), 2, flat=True),
        E("spark", 53, 18, 56, 21, flat=True), E("spark", 58, 9, 60, 11, flat=True),
    ]
    return dict(colors=colors, shapes=s, accent={"bolt", "spark", "crown"})


def moon_priestess():
    """Mage: a woman in white and pale blue with a crescent halo and floating water orbs."""
    colors = dict(FACE, hair="bcc1cc", robe="f6f1e6", inner="93e2f2", sash="93e2f2", layer="93e2f2",
                  halo="f7d14e", night="1b1626", orb="4f8ce0", shine="93e2f2", gem="4f8ce0")

    def orb(x, y, r):
        return [E("orb", x - r, y - r, x + r, y + r), E("shine", x - r / 2, y - r / 2, x, y, flat=True)]

    s = [
        # The crescent halo behind her head: a disk with a bite taken out.
        E("halo", 12, -8, 48, 24),
    ] + [E("night", 21, -12, 55, 18, flat=True, cut=True)] + orb(7, 26, 3.5) + boots() + robe() + [
        P("layer", [(15, 50), (45, 50), (47, 60), (13, 60)]),
        P("robe", [(16, 53), (44, 53), (45, 56), (15, 56)]),
    ] + back_arm() + [
        E("skin", 21, 7, 39, 27),
        # Long silver hair falling behind the shoulders.
        P("hair", bezier((20, 19), (19, 5), (41, 5), (40, 19)) + [(37, 13), (30, 11), (23, 13)]),
        P("hair", [(18, 12), (22, 12), (22, 36), (17, 38)]), P("hair", [(38, 12), (42, 12), (43, 36), (38, 34)]),
        E("gem", 28.5, 9, 31.5, 12, flat=True),
    ] + eyes() + blush() + mouth() + [
        L("robe", (39, 31), (46, 38), 6),
        E("skin", 44, 35, 50, 41),
    ] + orb(54, 30, 4) + orb(57, 46, 3)
    return dict(colors=colors, shapes=s, accent={"halo", "orb", "gem"})


# MARK: Formation

def talisman_monk():
    """Formation: a bald monk with prayer beads and yellow seal talismans circling him."""
    colors = dict(FACE, skin="e8b98f", robe="9c6b3b", inner="e3c493", sash="8c2533", kasaya="8c2533",
                  bead="c4932c", tassel="d9473d", paper="f7d14e", glyph="d9473d", dot="d9473d")

    def talisman(x, y, tilt):
        return [P("paper", [(x, y), (x + 5, y + tilt), (x + 5 - tilt, y + 11 + tilt), (x - tilt, y + 11)]),
                L("glyph", (x + 2.5 - tilt / 2, y + 2), (x + 2.5 - tilt / 2, y + 9), 1, flat=True)]

    s = talisman(2, 4, -1) + talisman(54, 0, 1) + boots() + robe() + [
        # The kasaya over one shoulder.
        P("kasaya", [(20, 27), (27, 27), (44, 50), (45, 58), (38, 58)]),
    ] + back_arm() + [
        E("skin", 21, 7, 39, 27),
        E("dot", 29, 9, 31, 11, flat=True),
        L("eye", (24, 15.5), (28, 15.5), 1, flat=True), L("eye", (32, 15.5), (36, 15.5), 1, flat=True),
    ] + eyes(17, 3) + mouth() + [
        # Prayer beads around the neck.
    ] + [E("bead", x - 1.5, y - 1.5, x + 1.5, y + 1.5) for x, y in
         ((23, 28), (25, 31), (27.5, 33), (30, 34), (32.5, 33), (35, 31), (37, 28))] + [
        L("tassel", (30, 35), (30, 40), 2, flat=True),
        L("robe", (39, 31), (45, 40), 6),
        E("skin", 43, 37, 49, 43),
    ] + talisman(53, 38, 1) + talisman(4, 46, -1)
    return dict(colors=colors, shapes=s, accent={"paper", "glyph", "tassel", "dot"})


def jade_disc_girl():
    """Formation: a child with a ring of floating jade rune discs."""
    colors = dict(FACE, hair="5c3b21", robe="f28db3", inner="f6f1e6", sash="3f9b4b", tie="3f9b4b",
                  jade="93d566", jade2="25613b", rune="f6f1e6")

    def disc(x, y, r):
        return [E("jade", x - r, y - r, x + r, y + r), E("jade2", x - r / 3, y - r / 3, x + r / 3, y + r / 3, flat=True),
                L("rune", (x - r * 0.6, y - r * 0.6), (x - r * 0.3, y - r * 0.8), 1, flat=True)]

    s = disc(8, 14, 4) + disc(30, -3, 3.5) + disc(52, 14, 4) + boots() + robe() + [
        P("inner", [(14, 56), (46, 56), (47, 60), (13, 60)]),
    ] + back_arm() + [
        E("skin", 20, 6, 40, 27),
        P("hair", bezier((19, 19), (18, 4), (42, 4), (41, 19)) + [(38, 12), (34, 14), (30, 11), (26, 14), (22, 12)]),
        # Two pigtails tied with green.
        P("hair", [(15, 14), (20, 12), (19, 28), (14, 30)]), P("hair", [(40, 12), (45, 14), (46, 30), (41, 28)]),
        E("tie", 16, 12, 21, 16, flat=True), E("tie", 39, 12, 44, 16, flat=True),
    ] + eyes(16, 4) + blush() + mouth() + [
        L("robe", (39, 31), (45, 38), 6),
        E("skin", 43, 35, 49, 41),
    ] + disc(6, 44, 3.5) + disc(56, 44, 4)
    return dict(colors=colors, shapes=s, accent={"jade", "tie", "blush"})


# Skin sprite id -> character. The ids match `sprite` in Content/cultivators.json (the M28 and M29b Skins became Cultivators in M34).
CHARACTERS = {
    "skin_sword_blind_elder": blind_elder,
    "skin_sword_flying_prodigy": flying_prodigy,
    "skin_alchemy_herb_gatherer": herb_gatherer,
    "skin_alchemy_furnace_apprentice": furnace_apprentice,
    "skin_mage_thunder_sage": thunder_sage,
    "skin_mage_moon_priestess": moon_priestess,
    "skin_formation_talisman_monk": talisman_monk,
    "skin_formation_jade_disc_girl": jade_disc_girl,
}


if __name__ == "__main__":
    import json

    from PIL import Image

    import concept_art as ca

    root = Path(__file__).resolve().parent.parent
    palette = json.loads((root / "Content" / "sprites.json").read_text())["palette"]
    scale, f = 4, ca.FRAME
    sheet = Image.new("RGBA", (f * scale * 4, f * scale * 2), ca.NIGHT + (255,))
    for i, make in enumerate(CHARACTERS.values()):
        art = ca.render_pixel(make(), palette, 1).resize((f * scale, f * scale), Image.NEAREST)
        sheet.paste(art, ((i % 4) * f * scale, (i // 4) * f * scale), art)
    sheet.save(sys.argv[1])
