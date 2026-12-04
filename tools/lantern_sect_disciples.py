"""Lantern pixel Sect Disciples for M43 (GDD 14z): the Outer, Inner and Core Disciples as
disciples of each of the four Sects. In a Run each appears as a disciple of a Sect other than
the player's, so 12 sheets: 3 ranks, 4 Sects.

Each keeps its rank's head (Outer: a brown bowl cut; Inner: a black topknot; Core: a topknot with
a gold hair crown) on the figure rig it has today, and takes its Sect's robe colors and prop:
- Sword: the flying jian (the Core's glows);
- Alchemy: the gourd;
- Mage: the staff with its orb;
- Formation: the command flag.
The sash shows the rank: grey for an Outer Disciple, the Sect's own for an Inner, gold for a Core.

Enemies are drawn facing right on a 160 frame and mirrored into the sheets.

Contact sheet:  python3 tools/lantern_sect_disciples.py docs/concept-art/m43
Game sheets:    python3 tools/make_sheets.py .  (signed off 2026-12-04)
"""
import sys
from pathlib import Path

from PIL import ImageOps

import lantern_poses as lp
import lantern_sword as ls
from lantern_cultivators import Pen
from lantern_poses import arm_of, body, figure, place_head, shift
from lantern_region1 import outer_head, transforms
from lantern_region3 import GOLD, core_head, inner_head

SECTS = {
    "sword": ("Sword", lp.SWORD),
    "alchemy": ("Alchemy", lp.ALCHEMY),
    "mage": ("Mage", lp.MAGE),
    "formation": ("Formation", lp.FORMATION),
}
RANKS = {
    "outer_disciple": ("Outer Disciple", outer_head, "5d6274"),
    "inner_disciple": ("Inner Disciple", inner_head, None),
    "core_disciple": ("Core Disciple", core_head, GOLD),
}


def robe_for(sect, rank):
    robe = list(SECTS[sect][1])
    sash = RANKS[rank][2]
    if sash:
        robe[3] = sash
    return tuple(robe)


def prop_behind(p, sect, hand):
    """The long props stand behind the figure, gripped in the front hand."""
    if sect == "mage":
        lp.staff(p, lp.xf(lp.STAFF_GRIP, 0, hand), glow=1.0)
    elif sect == "formation":
        lp.flag(p, lp.xf(lp.POLE_GRIP, 0, hand), wave=0)


def prop_front(p, sect, rank, hand):
    if sect == "sword":
        ls.flying_jian(p, hand, 40, glow=1.0 if rank == "core_disciple" else 0)
    elif sect == "alchemy":
        lp.gourd(p, hand)


def disciple(sect, rank, d=0):
    q = shift(dict(lp.SWORD_IDLE), lp.UPPER, 0, d)
    robe = robe_for(sect, rank)
    hand = q["front"][2]
    p = Pen()
    prop_behind(p, sect, hand)
    figure(p, body(q), *robe, skirt=sect == "mage")
    arm_of(p, q["back"], robe[0], -1)
    place_head(p, body(q), RANKS[rank][1])
    prop_front(p, sect, rank, hand)
    arm_of(p, q["front"], robe[0], 1)
    return ImageOps.mirror(p.finish())


def poses_for(sect, rank):
    def fn():
        idle = [disciple(sect, rank, d) for d in (0, 1, 2, 1)]
        return (idle, *transforms("figure", idle))
    return fn


SUBJECTS = [
    (f"{rank}_{sect}", f"{RANKS[rank][0]} of the {SECTS[sect][0]} Sect", 160, poses_for(sect, rank), 1)
    for rank in RANKS for sect in SECTS
]


def main(out_dir):
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    all_frames = []
    for sid, name, size, fn, back in SUBJECTS:
        fr = lp.poses(fn, back)
        all_frames.append(((sid, name, size, fn, back), fr))
        lp.subject_sheet(name, size, fr).save(out / f"sect-disciples-poses-{sid}.png")
    lp.key_sheet(all_frames).save(out / "sect-disciples-poses-key.png")
    lp.animation(all_frames, out / "sect-disciples-poses.gif")
    print("wrote the Sect Disciples contact sheets to", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/m43")
