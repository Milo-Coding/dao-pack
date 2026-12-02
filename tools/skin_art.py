#!/usr/bin/env python3
"""Sprite sheets for the Skins chosen from the M27c concept art (GDD 14s).

tools/make_sheets.py writes these alongside the other character sheets. Each Skin is the
concept character from tools/concept_art.py in the current pixel style (64x64 art, the shared
palette, an outline and the sheets' shading), with every Cultivator Pose:

- idle and idle_shop breathe, attack lunges, hit flinches and victory hops, with the same moves
  as every other character sheet (make_sheets.pose_frames);
- hit and afflicted close the eyes, and afflicted darkens and sags;
- slain lies on its back and fades.

Preview one Skin:  python3 tools/skin_art.py skin_sword_wanderer out.png
"""
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import concept_art as ca  # noqa: E402
import skin_characters  # noqa: E402
import make_sheets as ms  # noqa: E402

FRAME = ca.FRAME


def eyes_shut(char):
    """The same character with each eye drawn as a short closed line."""
    shapes = []
    for sh in char["shapes"]:
        if sh["role"] == "eye" and sh["kind"] == "poly":
            xs = [p[0] for p in sh["pts"]]
            ys = [p[1] for p in sh["pts"]]
            y = (min(ys) + max(ys)) / 2 + 0.5
            shapes.append(ca.L("eye", (min(xs) - 0.5, y), (max(xs) + 0.5, y), 1, flat=True))
        else:
            shapes.append(sh)
    return dict(char, shapes=shapes)


def skin_frames(make):
    def draw(palette):
        char = make()
        idle = ca.render_pixel(char, palette, 1)
        shut = ca.render_pixel(eyes_shut(char), palette, 1)
        u = 2
        fallen = ms.shifted(shut.rotate(90, resample=Image.NEAREST), 0, 10)
        return {
            "idle": ms.pose_frames("idle", idle, 64),
            "idle_shop": ms.pose_frames("idle_shop", idle, 64),
            "attack": ms.pose_frames("attack", idle, 64),
            "hit": [ms.shifted(shut, dx * u, 0) for dx in (0, -2, 1, -1)],
            "afflicted": ms.pose_frames("afflicted", shut, 64),
            "slain": [ms.faded(fallen, a) for a in (1, 0.9, 0.8, 0.8)],
            "victory": ms.pose_frames("victory", idle, 64),
        }
    return draw


# Skin sprite id -> frames by Pose. The ids match `sprite` in Content/cultivators.json (the M28 and M29b Skins became Cultivators in M34).
SKINS = {
    "skin_sword_wanderer": skin_frames(ca.swordswoman),
    "skin_alchemy_refiner": skin_frames(ca.pill_refiner),
    "skin_mage_scholar": skin_frames(ca.scholar),
    "skin_formation_array_master": skin_frames(ca.array_master),
    # M29b (GDD 14u), drawn in tools/skin_characters.py.
    **{sid: skin_frames(make) for sid, make in skin_characters.CHARACTERS.items()},
}


if __name__ == "__main__":
    import json
    sid, out = sys.argv[1], sys.argv[2]
    root = Path(__file__).resolve().parent.parent
    palette = json.loads((root / "Content" / "sprites.json").read_text())["palette"]
    poses = SKINS[sid](palette)
    names = sorted(poses)
    sheet = Image.new("RGBA", (FRAME * 4, FRAME * len(names)), (40, 36, 58, 255))
    for row, pose in enumerate(names):
        for col, frame in enumerate(poses[pose]):
            sheet.paste(frame, (col * FRAME, row * FRAME), frame)
    sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST).save(out)
