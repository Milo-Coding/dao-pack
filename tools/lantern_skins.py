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

Contact sheet:  python3 tools/lantern_skins.py docs/concept-art/m38
"""
import sys
from contextlib import contextmanager
from pathlib import Path

import lantern_cultivators as lc
import lantern_poses as lp
import lantern_sword as ls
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


def main(out_dir):
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    originals = {"skin_sword_disciple_maple": ("cultivator_sword", "Sword Disciple", lp.sword_poses),
                 "skin_sword_wanderer_night_rain": ("skin_sword_wanderer", "Wandering Swordswoman", ls.wanderer_poses),
                 "skin_sword_blind_elder_ink": ("skin_sword_blind_elder", "Blind Sword Elder", ls.elder_poses),
                 "skin_sword_flying_prodigy_jade": ("skin_sword_flying_prodigy", "Flying-Sword Prodigy",
                                                    ls.prodigy_poses)}
    all_frames = []
    for sid, name, size, fn, back in SUBJECTS:
        oid, oname, ofn = originals[sid]
        all_frames.append(((oid, oname, size, ofn, back), lp.poses(ofn, back)))
        fr = lp.poses(fn, back)
        all_frames.append(((sid, name, size, fn, back), fr))
        lp.subject_sheet(name, size, fr).save(out / f"skins-sword-{sid}.png")
    lp.key_sheet(all_frames).save(out / "skins-sword-key.png")
    lp.animation(all_frames, out / "skins-sword.gif")
    print("wrote the Sword Sect Skins' contact sheets to", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/m38")
