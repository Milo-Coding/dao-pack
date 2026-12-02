"""Lantern pixel Skins (GDD 14y, "Skins"): one new outfit for each Cultivator, on that Cultivator's
own rig, so every Pose and the face stay theirs. M38j is the Sword Sect.

A Skin is a set of overrides for the colors and hooks the rigs read when they draw (robe colors,
hair ties, hats, the jian's tassel, a hair ornament through `lantern_cultivators.HEADWEAR`). They
are set only while that Skin's frames are drawn, so each Cultivator's own look is unchanged.

- Maple Duelist (Sword Disciple): a maple-red robe with a gold hem, a dark sash, grey trousers, a
  gold tassel on the jian and a maple-leaf clip in the hair.
- Night Rain Wanderer (Wandering Swordswoman): an indigo robe with a violet panel, a black lacquered
  hat with gauze curtains at the sides and back, and a silver hair tie, and a violet tassel on the jian.
- Ink-Wash Elder (Blind Sword Elder): an ink-black robe with a white hem and a red sash, a red
  blindfold, a red pin through the topknot, and a black cane with silver bands.
- Jade Lotus Prodigy (Flying-Sword Prodigy): a pale robe with jade trim, pink ribbons, a lotus on
  her bun, and a jade glow and a pink tassel on her flying jian.

Contact sheets:  python3 tools/lantern_skins.py docs/concept-art/m38 [sword alchemy mage formation]
"""
import sys
from contextlib import contextmanager
from pathlib import Path

import lantern_alchemy as lal
import lantern_cultivators as lc
import lantern_formation as lf
import lantern_mage as lm
import lantern_poses as lp
import lantern_sword as ls
from lantern_art import sparkle
from lantern_cultivators import tones


@contextmanager
def wearing(overrides):
    """Set each (module, name) to the Skin's value while drawing, then put the old ones back."""
    old = [(m, k, getattr(m, k)) for m, values in overrides for k in values]
    try:
        for m, values in overrides:
            for k, v in values.items():
                setattr(m, k, v)
        yield
    finally:
        for m, k, v in old:
            setattr(m, k, v)


def skin(poses, overrides):
    def fn():
        with wearing(overrides):
            return poses()
    return fn


# MARK: Hair ornaments (drawn on the head layer: face centered on 80, 30)

def maple_clip(p):
    leaf = tones("e8742c")
    cx, cy = 64, 14
    pts = [(cx, cy - 6), (cx + 2, cy - 2), (cx + 6, cy - 3), (cx + 3, cy + 1), (cx + 5, cy + 5), (cx, cy + 3),
           (cx - 5, cy + 5), (cx - 3, cy + 1), (cx - 6, cy - 3), (cx - 2, cy - 2)]
    p.poly(pts, leaf["base"], leaf["line"])
    p.line([(cx, cy - 3), (cx, cy + 6)], leaf["shadow"])
    p.px(cx - 2, cy - 1, leaf["light"])


def topknot_pin(p):
    pin, gold = tones("c0392b"), tones("f7d14e")
    p.line([(67, 6), (93, 2)], pin["line"], 3)
    p.line([(68, 5), (92, 2)], pin["base"])
    p.ell((90, -1, 96, 5), gold["base"], gold["line"])


def lotus(p):
    pink, leaf = tones("f29bb8"), tones("3fa86b")
    cx, cy = 98, 4
    p.poly([(cx - 7, cy + 3), (cx - 3, cy + 5), (cx + 3, cy + 5), (cx + 7, cy + 3), (cx + 3, cy + 7), (cx - 3, cy + 7)],
           leaf["base"], leaf["line"])
    for dx, h in ((-4, 5), (4, 5), (0, 8)):
        p.poly([(cx + dx - 3, cy + 4), (cx + dx, cy + 4 - h), (cx + dx + 3, cy + 4)], pink["base"], pink["line"])
    p.line([(cx, cy - 2), (cx, cy + 2)], pink["light"])


# MARK: The Sword Sect

SUBJECTS = [
    ("skin_sword_disciple_maple", "Maple Duelist", 160, skin(lp.sword_poses, [
        (lp, dict(SWORD=("c8452f", "f7d14e", "f6f1e6", "3a2a2a", "6b6f7c", "3a2a2a"), TASSEL="f7d14e")),
        (lc, dict(HEADWEAR=maple_clip)),
    ]), -1),
    ("skin_sword_wanderer_night_rain", "Night Rain Wanderer", 160, skin(ls.wanderer_poses, [
        (ls, dict(WANDERER=("3a3d5c", "8a6fd0", "8a6fd0", "c8ccd6", "2e3044", "2a2230"),
                  HAT="3a3550", HAT_BAND="8a6fd0", HAT_VEIL="b8bcd6", TIE="c8ccd6")),
        (lp, dict(TASSEL="8a6fd0")),
    ]), -1),
    ("skin_sword_blind_elder_ink", "Ink-Wash Elder", 160, skin(ls.elder_poses, [
        (ls, dict(ELDER=("33333d", "e8e4dc", "f6f1e6", "b0302a", "2a2a32", "2a2a32"),
                  BLINDFOLD="c0392b", CANE_WOOD="2e2e38", CANE_BAND="c8ccd6")),
        (lc, dict(HEADWEAR=topknot_pin)),
    ]), -1),
    ("skin_sword_flying_prodigy_jade", "Jade Lotus Prodigy", 160, skin(ls.prodigy_poses, [
        (ls, dict(PRODIGY=("eef6ee", "3fa86b", "3fa86b", "2f7d52", "e6e1d6", "4a3a2a"),
                  RIBBON="f29bb8", SPIRIT=(176, 242, 206), FLYING_BLADE="c8f5dc")),
        (lp, dict(TASSEL="f29bb8")),
        (lc, dict(HEADWEAR=lotus)),
    ]), -1),
]


# MARK: The Alchemy Sect

def peach_blossoms(p):
    pink, leaf = tones("f4a7bf"), tones("5fae5a")
    p.poly([(86, 10), (96, 4), (94, 10)], leaf["base"], leaf["line"])
    for cx, cy in ((91, 6), (86, 1)):
        for dx, dy in ((0, -3), (3, -1), (2, 3), (-2, 3), (-3, -1)):
            p.ell((cx + dx - 2, cy + dy - 2, cx + dx + 2, cy + dy + 2), pink["base"], pink["line"])
        p.px(cx, cy, tones("f2c94c")["base"])


def crown_plate(p):
    gold, gem = tones("f2c94c"), tones("c0392b")
    p.poly([(73, 9), (87, 9), (86, 1), (83, 4), (80, 0), (77, 4), (74, 1)], gold["base"], gold["line"])
    p.ell((78, 4, 82, 8), gem["base"], gem["line"])


def berries(p):
    leaf, berry = tones("b8742c"), tones("c0392b")
    p.poly([(54, 18), (62, 14), (66, 20), (58, 24)], leaf["base"], leaf["line"])
    p.poly([(56, 28), (60, 20), (66, 26)], tones("8a5a2b")["base"], tones("8a5a2b")["line"])
    for cx, cy in ((60, 23), (64, 26), (58, 28), (63, 21)):
        p.ell((cx - 3, cy - 3, cx + 3, cy + 3), berry["base"], berry["line"])
        p.px(cx - 1, cy - 1, berry["light"])


def goggles(p):
    brass, glass = tones("c4932c"), tones("3a5a6a")
    # Pushed up on the hair, above the headband.
    p.line([(64, 12), (96, 12)], tones("5c3b21")["base"], 3)
    for cx in (73, 87):
        p.ell((cx - 6, 6, cx + 6, 18), brass["base"], brass["line"])
        p.ell((cx - 4, 8, cx + 4, 16), glass["base"], glass["line"])
        p.px(cx - 2, 10, (230, 240, 250))


# MARK: The Mage Sect

def hat_stars(p):
    for cx, cy, r in ((70, 16, 2), (93, 8, 2), (76, 6, 1)):
        sparkle(p, cx, cy, (255, 244, 190), r)


def cap_knob(p):
    """A red knob on a gold seat atop the cap, as an examiner's cap has."""
    red, gold = tones("c0392b"), tones("f2c94c")
    p.ell((76, 8, 84, 13), gold["base"], gold["line"])
    p.ell((77, 3, 83, 9), red["base"], red["line"])
    p.px(79, 5, red["light"])


def bolt_pin(p):
    y = tones("f2e14c")
    p.poly([(94, -2), (99, -2), (95, 5), (99, 5), (91, 15), (93, 7), (89, 7)], y["base"], y["line"])


def red_jewel(p):
    gem = tones("c0392b")
    p.poly([(80, 11), (84, 16), (80, 21), (76, 16)], gem["base"], gem["line"])
    p.px(79, 14, gem["light"])


# MARK: The Formation Sect

def brow_plate(p):
    steel = tones("aab4c4")
    p.poly([(73, 20), (89, 20), (89, 28), (73, 28)], steel["base"], steel["line"])
    p.line([(74, 21), (88, 21)], steel["light"])
    for x in (75, 87):
        p.px(x, 24, steel["line"])


def silver_pin(p):
    silver, bead = tones("d8dce8"), tones("5aa9e6")
    p.line([(57, 5), (98, 4)], silver["line"], 3)
    p.line([(58, 4), (97, 3)], silver["base"])
    p.ell((97, 0, 105, 8), bead["base"], bead["line"])
    p.px(99, 2, bead["light"])


def earring(p):
    gold = tones("f2c94c")
    p.d.ellipse((93, 36, 99, 44), outline=gold["base"] + (255,), width=2)
    p.px(96, 44, gold["line"])


def pink_bows(p):
    pink = tones("f29bb8")
    for cx in (58, 101):
        p.poly([(cx, 15), (cx - 7, 10), (cx - 7, 20)], pink["base"], pink["line"])
        p.poly([(cx, 15), (cx + 7, 10), (cx + 7, 20)], pink["base"], pink["line"])
        p.ell((cx - 2, 13, cx + 2, 17), pink["shadow"], pink["line"])


SECTS = {
    "sword": [(sid, name, size, fn, back) for sid, name, size, fn, back in SUBJECTS],
    "alchemy": [
        ("skin_alchemy_disciple_peach", "Peach Blossom Brewer", 160, skin(lp.alchemy_poses, [
            (lp, dict(ALCHEMY=("ec8fa8", "f6f1e6", "fbe3ea", "8c2b4b", "4b4f5c", "5c3b21"))),
            (lc, dict(HEADWEAR=peach_blossoms)),
        ]), -1),
        ("skin_alchemy_refiner_cinnabar", "Cinnabar Refiner", 160, skin(lal.refiner_poses, [
            (lal, dict(REFINER=("b8322a", "f2c94c", "f6f1e6", "2a2a32", "4b4f5c", "4b4f5c"))),
            (lc, dict(HEADWEAR=crown_plate)),
        ]), -1),
        ("skin_alchemy_herb_gatherer_autumn", "Autumn Forager", 160, skin(lal.gatherer_poses, [
            (lal, dict(GATHERER=("c8742c", "f0dcae", "f0dcae", "7a3b22", "6b5a40", "4a3220"))),
            (lc, dict(HEADWEAR=berries)),
        ]), -1),
        ("skin_alchemy_furnace_apprentice_ash", "Ash-Black Apprentice", 160, skin(lal.apprentice_poses, [
            (lal, dict(APPRENTICE=("3a3a44", "e8742c", "f6f1e6", "e8742c", "2a2a32", "2a2420"))),
            (lc, dict(HEADWEAR=goggles)),
        ]), -1),
    ],
    "mage": [
        ("skin_mage_disciple_starlit", "Starlit Mage", 160, skin(lp.mage_poses, [
            (lp, dict(MAGE=("2c3a7a", "c8ccd6", "f6f1e6", "c8ccd6", "4b4f5c", "4b4f5c"))),
            (lc, dict(HEADWEAR=hat_stars)),
        ]), -1),
        ("skin_mage_scholar_examiner", "Imperial Examiner", 160, skin(lm.scholar_poses, [
            (lm, dict(SCHOLAR=("a8323a", "f2c94c", "f6f1e6", "f2c94c", "4b4f5c", "2b2a33"))),
            (lc, dict(HEADWEAR=cap_knob)),
        ]), -1),
        ("skin_mage_thunder_sage_storm", "Storm-Cloud Sage", 160, skin(lm.sage_poses, [
            (lm, dict(SAGE=("44445e", "f2e14c", "d8dce8", "8a6fd0", "4b4f5c", "2b2a33"))),
            (lc, dict(HEADWEAR=bolt_pin)),
        ]), -1),
        ("skin_mage_moon_priestess_eclipse", "Eclipse Priestess", 160, skin(lm.priestess_poses, [
            (lm, dict(PRIESTESS=("2e2a40", "b89be8", "b89be8", "8a6fd0", "4b4f5c", "3a3450"))),
            (lc, dict(HEADWEAR=red_jewel)),
        ]), -1),
    ],
    "formation": [
        ("skin_formation_disciple_iron", "Iron Banner Disciple", 160, skin(lp.formation_poses, [
            (lp, dict(FORMATION=("5a7a9a", "2e3a4a", "f6f1e6", "2e3a4a", "4b4f5c", "2a2a32"))),
            (lc, dict(HEADWEAR=brow_plate)),
        ]), -1),
        ("skin_formation_array_master_moonlit", "Moonlit Array Master", 160, skin(lf.master_poses, [
            (lf, dict(MASTER=("33406e", "c8ccd6", "f6f1e6", "c8ccd6", "4b4f5c", "2b2a33"))),
            (lc, dict(HEADWEAR=silver_pin)),
        ]), -1),
        ("skin_formation_talisman_monk_saffron", "Saffron Monk", 160, skin(lf.monk_poses, [
            (lf, dict(MONK=("e8a23a", "b0302f", "f6f1e6", "8c2533", "4b4f5c", "3a2a20"))),
            (lc, dict(HEADWEAR=earring)),
        ]), -1),
        ("skin_formation_jade_disc_girl_willow", "Spring Willow Girl", 160, skin(lf.jade_poses, [
            (lf, dict(JADE_GIRL=("7fd1c0", "f6f1e6", "f6f1e6", "f28db3", "4b4f5c", "5c3b21"))),
            (lc, dict(HEADWEAR=pink_bows)),
        ]), -1),
    ],
}
SUBJECTS = [s for subjects in SECTS.values() for s in subjects]

# Each Skin's Cultivator in their own look, for the contact sheets.
ORIGINALS = {
    "skin_sword_disciple_maple": ("cultivator_sword", "Sword Disciple", lp.sword_poses),
    "skin_sword_wanderer_night_rain": ("skin_sword_wanderer", "Wandering Swordswoman", ls.wanderer_poses),
    "skin_sword_blind_elder_ink": ("skin_sword_blind_elder", "Blind Sword Elder", ls.elder_poses),
    "skin_sword_flying_prodigy_jade": ("skin_sword_flying_prodigy", "Flying-Sword Prodigy", ls.prodigy_poses),
    "skin_alchemy_disciple_peach": ("cultivator_alchemy", "Alchemy Disciple", lp.alchemy_poses),
    "skin_alchemy_refiner_cinnabar": ("skin_alchemy_refiner", "Old Pill-Refiner", lal.refiner_poses),
    "skin_alchemy_herb_gatherer_autumn": ("skin_alchemy_herb_gatherer", "Herb-Gatherer", lal.gatherer_poses),
    "skin_alchemy_furnace_apprentice_ash": ("skin_alchemy_furnace_apprentice", "Furnace Apprentice", lal.apprentice_poses),
    "skin_mage_disciple_starlit": ("cultivator_mage", "Mage Disciple", lp.mage_poses),
    "skin_mage_scholar_examiner": ("skin_mage_scholar", "Young Scholar", lm.scholar_poses),
    "skin_mage_thunder_sage_storm": ("skin_mage_thunder_sage", "Thunder Sage", lm.sage_poses),
    "skin_mage_moon_priestess_eclipse": ("skin_mage_moon_priestess", "Moon Priestess", lm.priestess_poses),
    "skin_formation_disciple_iron": ("cultivator_formation", "Formation Disciple", lp.formation_poses),
    "skin_formation_array_master_moonlit": ("skin_formation_array_master", "Array Master", lf.master_poses),
    "skin_formation_talisman_monk_saffron": ("skin_formation_talisman_monk", "Talisman Monk", lf.monk_poses),
    "skin_formation_jade_disc_girl_willow": ("skin_formation_jade_disc_girl", "Jade-Disc Girl", lf.jade_poses),
}


def main(out_dir, sects=None):
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    for sect in sects or SECTS:
        all_frames = []
        for sid, name, size, fn, back in SECTS[sect]:
            oid, oname, ofn = ORIGINALS[sid]
            all_frames.append(((oid, oname, size, ofn, back), lp.poses(ofn, back)))
            fr = lp.poses(fn, back)
            all_frames.append(((sid, name, size, fn, back), fr))
            lp.subject_sheet(name, size, fr).save(out / f"skins-{sect}-{sid}.png")
        lp.key_sheet(all_frames).save(out / f"skins-{sect}-key.png")
        lp.animation(all_frames, out / f"skins-{sect}.gif")
        print(f"wrote the {sect.capitalize()} Sect Skins' contact sheets to", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/m38", sys.argv[2:] or None)
