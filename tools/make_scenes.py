"""Writes every Scene (GDD 14af) to Content/scenes/ as a 640 x 400 PNG of at most 128 colors.

    python3 tools/make_scenes.py            all of them
    python3 tools/make_scenes.py ember      those whose name contains "ember"

`Content/scenes.json` lists the Scenes, and Regions and Encounters name theirs there by id.
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

from PIL import Image

import lantern_encounters
import lantern_places
import lantern_scenes

OUT = Path(__file__).resolve().parent.parent / "Content" / "scenes"
SCENES = {**lantern_scenes.SCENES, **lantern_places.PLACES, **lantern_encounters.ENCOUNTERS}


def write(name):
    file = OUT / f"{name}.png"
    SCENES[name]().quantize(128, dither=Image.Dither.NONE).save(file, optimize=True)
    return f"{name}: {file.stat().st_size // 1024} KB"


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    names = [n for n in SCENES if len(sys.argv) < 2 or sys.argv[1] in n]
    with ProcessPoolExecutor(max_workers=4) as pool:
        for line in pool.map(write, names):
            print(line)


if __name__ == "__main__":
    main()
