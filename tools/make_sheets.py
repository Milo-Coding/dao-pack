#!/usr/bin/env python3
"""Authoring tool for the higher resolution sprite sheets (GDD 14p, M24, ADR 0007).

Usage: python3 tools/make_sheets.py .     (needs Pillow)

Reads the 16-pixel art in Content/sprites.json (drawn by tools/make_sprites.py) and writes PNG
sheets into Content/sheets/ with an index in Content/sheets.json:

- Items and effect sprites at 64 pixels per cell, one frame: drawn at 32 and doubled with hard
  pixel edges, so they look as before (M38a), unless a Lantern tool draws the Item (from M38o every Item
  is; only the effect sprites are still doubled).
- Cultivators and enemies drawn at 64x64, Bosses at 96x96, in frames with a margin of 1/8 on
  each side, one row per Pose and 4 frames per row.

Upscaling uses Scale2x/Scale3x on the palette symbols, so edges come out smooth rather than
blocky, then a shading pass lights the top edges and darkens the bottom ones. Each Pose's four
frames move the drawing a little (a breath, a lunge, a flinch, a hop), so a Pose loops.
Characters in tools/native_art.py are drawn there at full size instead (the Sword Cultivator from
M27b). Characters and Items in tools/lantern_poses.py (M38a) and tools/lantern_sword.py (M38b) and tools/lantern_evolved_sword.py, tools/lantern_evolved_alchemy.py, tools/lantern_evolved_mage.py and tools/lantern_evolved_formation.py (M47, the Evolved Items) and tools/lantern_alchemy.py (M38c) and tools/lantern_mage.py (M38d) and tools/lantern_formation.py (M38e, GDD 14y "M37 sign-off") and tools/lantern_shared.py (the shared Items) and tools/lantern_m48.py (M48, each Sect's Recipes for the shared Items), and the Skins in tools/lantern_skins.py (M38j), and the Satchel Scholar in tools/lantern_satchel_scholar.py, and the Sect Disciples in tools/lantern_sect_disciples.py (M43), are the
Lantern pixel art: characters on a 160-pixel frame (Bosses 240) with the drawing 4/5 of it, as
before, so they show at the same size with twice the detail. Run tools/make_sprites.py first after changing any drawing, then this. Make lasting
changes in the drawings, not in the PNGs.
"""
import json
import sys
from pathlib import Path

from PIL import Image

import lantern_poses
import lantern_alchemy
import lantern_formation
import lantern_mage
import lantern_region1
import lantern_region2
import lantern_region3
import lantern_alternate
import lantern_skins
import lantern_satchel_scholar
import lantern_shared
import lantern_sect_disciples
import lantern_sword
import lantern_evolved_sword
import lantern_evolved_alchemy
import lantern_evolved_mage
import lantern_evolved_formation
import lantern_m48
import native_art
import skin_art

ITEM_CELL = 64
OLD_ITEM_CELL = 32
CHARACTER = 64
BOSS = 96
FRAMES = 4
OUTLINE = "k"
CLEAR = "."

LIGHTER = {"R": "r", "r": "m", "o": "y", "Y": "y", "y": "w", "U": "u", "u": "t", "t": "w", "B": "b", "b": "c",
           "c": "w", "N": "n", "n": "l", "l": "w", "P": "p", "p": "m", "G": "g", "g": "w", "d": "G", "s": "w", "m": "w"}
DARKER = {"r": "R", "m": "r", "o": "r", "y": "Y", "Y": "U", "t": "u", "u": "U", "w": "g", "g": "G", "G": "d", "c": "b",
          "b": "B", "l": "n", "n": "N", "p": "P", "s": "t"}


def at(grid, x, y):
    return grid[y][x] if 0 <= y < len(grid) and 0 <= x < len(grid[0]) else CLEAR


def scale2x(grid):
    """EPX/Scale2x: each pixel becomes 2x2, rounding corners where neighbours agree."""
    h, w = len(grid), len(grid[0])
    out = [[CLEAR] * (w * 2) for _ in range(h * 2)]
    for y in range(h):
        for x in range(w):
            p = grid[y][x]
            a, b, c, d = at(grid, x, y - 1), at(grid, x + 1, y), at(grid, x - 1, y), at(grid, x, y + 1)
            e0 = e1 = e2 = e3 = p
            if c == a and c != d and a != b: e0 = a
            if a == b and a != c and b != d: e1 = b
            if d == c and d != b and c != a: e2 = c
            if b == d and b != a and d != c: e3 = d
            out[y * 2][x * 2], out[y * 2][x * 2 + 1] = e0, e1
            out[y * 2 + 1][x * 2], out[y * 2 + 1][x * 2 + 1] = e2, e3
    return out


def scale3x(grid):
    """Scale3x: each pixel becomes 3x3 with the same corner rule."""
    h, w = len(grid), len(grid[0])
    out = [[CLEAR] * (w * 3) for _ in range(h * 3)]
    for y in range(h):
        for x in range(w):
            A, B, C = at(grid, x - 1, y - 1), at(grid, x, y - 1), at(grid, x + 1, y - 1)
            D, E, F = at(grid, x - 1, y), grid[y][x], at(grid, x + 1, y)
            G, H, I = at(grid, x - 1, y + 1), at(grid, x, y + 1), at(grid, x + 1, y + 1)
            e = [E] * 9
            if B != H and D != F:
                e[0] = D if D == B else E
                e[1] = B if (D == B and E != C) or (B == F and E != A) else E
                e[2] = F if B == F else E
                e[3] = D if (D == B and E != G) or (D == H and E != A) else E
                e[5] = F if (B == F and E != I) or (H == F and E != C) else E
                e[6] = D if D == H else E
                e[7] = H if (D == H and E != I) or (H == F and E != G) else E
                e[8] = F if H == F else E
            for i in range(9):
                out[y * 3 + i // 3][x * 3 + i % 3] = e[i]
    return out


def upscale(rows, factor):
    grid = [list(r) for r in rows]
    if factor == 2:
        return scale2x(grid)
    if factor == 3:
        return scale3x(grid)
    if factor == 4:
        return scale2x(scale2x(grid))
    if factor == 6:
        return scale3x(scale2x(grid))
    raise ValueError(factor)


def shade(grid):
    """Light the top edge and darken the bottom edge of every coloured area."""
    h, w = len(grid), len(grid[0])
    out = [row[:] for row in grid]
    for y in range(h):
        for x in range(w):
            p = grid[y][x]
            if p in (CLEAR, OUTLINE):
                continue
            above, below = at(grid, x, y - 1), at(grid, x, y + 1)
            if above in (CLEAR, OUTLINE) and p in LIGHTER:
                out[y][x] = LIGHTER[p]
            elif below in (CLEAR, OUTLINE) and p in DARKER:
                out[y][x] = DARKER[p]
    return out


def to_image(grid, palette):
    h, w = len(grid), len(grid[0])
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    for y in range(h):
        for x in range(w):
            ch = grid[y][x]
            if ch != CLEAR and ch in palette:
                hexv = palette[ch]
                px[x, y] = (int(hexv[0:2], 16), int(hexv[2:4], 16), int(hexv[4:6], 16), 255)
    return img


def shifted(img, dx, dy):
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste(img, (dx, dy), img)
    return out


def brightened(img, amount):
    r, g, b, a = img.split()
    lift = lambda v: min(255, int(v + (255 - v) * amount))
    return Image.merge("RGBA", (r.point(lift), g.point(lift), b.point(lift), a))


def darkened(img, amount):
    r, g, b, a = img.split()
    drop = lambda v: int(v * (1 - amount))
    return Image.merge("RGBA", (r.point(drop), g.point(drop), b.point(drop), a))


def faded(img, alpha):
    r, g, b, a = img.split()
    return Image.merge("RGBA", (r, g, b, a.point(lambda v: int(v * alpha))))


def pose_frames(pose, base, size):
    """Four frames for a Pose, moved in steps of 1/32 of the frame."""
    u = max(1, size // 32)
    if pose in ("idle", "idle_shop"):
        return [shifted(base, 0, dy * u) for dy in (0, 1, 2, 1)]
    if pose == "attack":
        return [shifted(base, dx * u, 0) for dx in (0, 2, 4, 2)]
    if pose == "cast":
        return [brightened(base, k) for k in (0, 0.18, 0.32, 0.18)]
    if pose == "hit":
        return [shifted(base, dx * u, 0) for dx in (0, -2, 1, -1)]
    if pose == "afflicted":
        return [darkened(shifted(base, 0, dy * u), k) for dy, k in ((0, 0), (1, 0.1), (1, 0.15), (0, 0.1))]
    if pose == "slain":
        return [faded(base, a) for a in (1, 0.9, 0.8, 0.8)]
    if pose == "victory":
        return [shifted(base, 0, -dy * u) for dy in (0, 2, 3, 2)]
    return [base] * FRAMES


def measure(root, entry):
    """Where the drawing sits in its frame, as [left, top, right, bottom], so the arena can stand it
    on the ground: `body` standing (first idle frame) and `fallen` beaten (last slain frame). Rows
    and columns with under 4 pixels are sparks and tips, not body."""
    size, sheet = entry["frameSize"], Image.open(root / "Content" / entry["file"]).convert("RGBA")

    def box(pose, frame):
        row = entry["poses"].index(pose if pose in entry["poses"] else "idle")
        alpha = sheet.crop((frame * size, row * size, (frame + 1) * size, (row + 1) * size)).getchannel("A").load()
        rows = [y for y in range(size) if sum(alpha[x, y] > 0 for x in range(size)) >= 4]
        columns = [x for x in range(size) if sum(alpha[x, y] > 0 for y in range(size)) >= 4]
        return [columns[0], rows[0], columns[-1] + 1, rows[-1] + 1]

    entry["body"], entry["fallen"] = box("idle", 0), box("slain", entry["frames"] - 1)


def main(repo):
    root = Path(repo)
    data = json.loads((root / "Content" / "sprites.json").read_text())
    palette = data["palette"]
    out_dir = root / "Content" / "sheets"
    for sub in ("items", "effects", "characters"):
        (out_dir / sub).mkdir(parents=True, exist_ok=True)
    enemies = {e["id"]: e for e in json.loads((root / "Content" / "enemies.json").read_text())}
    items = {i["id"] for i in json.loads((root / "Content" / "items.json").read_text())}

    index = {"version": 1, "itemCell": ITEM_CELL, "items": {}, "effects": {}, "characters": {}}
    for sid, rows in sorted(data["sprites"].items()):
        kind = "items" if sid in items else "effects"
        if sid in lantern_poses.ITEMS:
            img = lantern_poses.item_art(sid)
        elif sid in lantern_evolved_sword.ITEMS:
            img = lantern_evolved_sword.item_art(sid)
        elif sid in lantern_evolved_alchemy.ITEMS:
            img = lantern_evolved_alchemy.item_art(sid)
        elif sid in lantern_evolved_mage.ITEMS:
            img = lantern_evolved_mage.item_art(sid)
        elif sid in lantern_evolved_formation.ITEMS:
            img = lantern_evolved_formation.item_art(sid)
        elif sid in lantern_m48.ITEMS:
            img = lantern_m48.item_art(sid)
        elif sid in lantern_sword.ITEMS:
            img = lantern_sword.item_art(sid)
        elif sid in lantern_alchemy.ITEMS:
            img = lantern_alchemy.item_art(sid)
        elif sid in lantern_mage.ITEMS:
            img = lantern_mage.item_art(sid)
        elif sid in lantern_formation.ITEMS:
            img = lantern_formation.item_art(sid)
        elif sid in lantern_shared.ITEMS:
            img = lantern_shared.item_art(sid)
        else:
            img = to_image(shade(upscale(rows, OLD_ITEM_CELL // 16)), palette)
            img = img.resize((img.width * 2, img.height * 2), Image.NEAREST)
        path = f"sheets/{kind}/{sid}.png"
        img.save(root / "Content" / path)
        index[kind][sid] = path

    # Skins (GDD 14s) have no 16-pixel drawing: they exist only as native drawings.
    native_table = dict(native_art.NATIVE, **skin_art.SKINS)
    characters = dict(data["characters"], **{sid: {} for sid in skin_art.SKINS})
    # Per-Cultivator Skins (GDD 14y, M38j) are Lantern drawings only.
    characters.update({sid: {} for sid, *_ in lantern_skins.SUBJECTS})
    # The Satchel Scholar (GDD 14y) is a Lantern drawing only.
    characters.update({sid: {} for sid, *_ in lantern_satchel_scholar.SUBJECTS})
    # The Sect Disciples (GDD 14z, M43) are Lantern drawings only.
    characters.update({sid: {} for sid, *_ in lantern_sect_disciples.SUBJECTS})
    lantern = {sid: (size, fn, back) for sid, _, size, fn, back in lantern_poses.SUBJECTS + lantern_sword.SUBJECTS
               + lantern_alchemy.SUBJECTS + lantern_mage.SUBJECTS
               + lantern_formation.SUBJECTS + lantern_region1.SUBJECTS + lantern_region2.SUBJECTS
               + lantern_region3.SUBJECTS + lantern_alternate.SUBJECTS + lantern_skins.SUBJECTS
               + lantern_satchel_scholar.SUBJECTS + lantern_sect_disciples.SUBJECTS}
    for cid, poses in sorted(characters.items()):
        if cid in lantern:
            frame_size, fn, back = lantern[cid]
            frames = lantern_poses.poses(fn, back)
            if back < 0:  # a Cultivator (they face right, away from -1): the shop Pose is idle
                frames["idle_shop"] = frames["idle"]
            if back > 0:  # enemies are drawn facing left, as in the arena; the data faces right
                frames = {k: [f.transpose(Image.FLIP_LEFT_RIGHT) for f in v] for k, v in frames.items()}
            names = sorted(frames)
            sheet = Image.new("RGBA", (frame_size * FRAMES, frame_size * len(names)), (0, 0, 0, 0))
            for row, pose in enumerate(names):
                for col, frame in enumerate(frames[pose]):
                    sheet.paste(frame, (col * frame_size, row * frame_size))
            path = f"sheets/characters/{cid}.png"
            sheet.save(root / "Content" / path)
            index["characters"][cid] = {"file": path, "frameSize": frame_size, "artSize": frame_size * 4 // 5,
                                        "frames": FRAMES, "poses": names}
            continue
        size = BOSS if enemies.get(cid, {}).get("boss") else CHARACTER
        # A margin of 1/8 on every side, so a lunge or a hop never cuts the drawing off.
        pad = size // 8
        frame_size = size + pad * 2
        # A character drawn natively at its sheet size (tools/native_art.py, GDD 14s) replaces
        # the upscaled 16-pixel drawing, which stays in sprites.json as the fallback.
        native = native_table[cid](palette) if cid in native_table else None
        if native:
            assert size == CHARACTER and frame_size == native_art.FRAME, cid
        names = sorted(native or poses)
        sheet = Image.new("RGBA", (frame_size * FRAMES, frame_size * len(names)), (0, 0, 0, 0))
        for row, pose in enumerate(names):
            if native:
                frames = native[pose]
            else:
                art = to_image(shade(upscale(poses[pose][0], size // 16)), palette)
                base = Image.new("RGBA", (frame_size, frame_size), (0, 0, 0, 0))
                base.paste(art, (pad, pad), art)
                frames = pose_frames(pose, base, size)
            assert len(frames) == FRAMES, (cid, pose)
            for col, frame in enumerate(frames):
                sheet.paste(frame, (col * frame_size, row * frame_size))
        path = f"sheets/characters/{cid}.png"
        sheet.save(root / "Content" / path)
        index["characters"][cid] = {"file": path, "frameSize": frame_size, "artSize": size, "frames": FRAMES,
                                    "poses": names}

    for entry in index["characters"].values():
        measure(root, entry)

    (root / "Content" / "sheets.json").write_text(json.dumps(index, indent=1, sort_keys=True) + "\n")
    print(len(index["items"]), "Item sheets,", len(index["effects"]), "effect sheets,",
          len(index["characters"]), "character sheets")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else ".")
