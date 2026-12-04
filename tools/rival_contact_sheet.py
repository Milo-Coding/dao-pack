"""Contact sheet of the Rival Backpacks in Content/rivals.json (GDD 14z, M43), for the
developer's review: a row per Cultivator, a column per Rival Round, each Backpack drawn with
the game's Item art.

    python3 tools/rival_contact_sheet.py docs/concept-art/m43/rival-backpacks.png
"""
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
CONTENT = ROOT / "Content"
CELL = 30
BG, PANEL, LOCKED, OPEN, TEXT, DIM = (34, 30, 48), (48, 42, 66), (40, 36, 54), (70, 64, 92), (236, 230, 214), (150, 140, 170)


def load(name):
    return json.loads((CONTENT / name).read_text())


def item_art(sheets, item_id, rotation):
    path = sheets["items"].get(item_id)
    if not path:
        return None
    img = Image.open(CONTENT / path).convert("RGBA")
    scale = CELL / sheets["itemCell"]
    img = img.resize((round(img.width * scale), round(img.height * scale)), Image.NEAREST)
    return img.rotate(-90 * rotation, expand=True)


def backpack(pack, sheets):
    w, h = pack["columns"] * CELL, pack["rows"] * CELL
    img = Image.new("RGBA", (w, h), PANEL + (255,))
    d = ImageDraw.Draw(img)
    unlocked = {(c, r) for c, r in pack["unlocked"]}
    for r in range(pack["rows"]):
        for c in range(pack["columns"]):
            col = OPEN if (c, r) in unlocked else LOCKED
            d.rounded_rectangle((c * CELL + 1, r * CELL + 1, (c + 1) * CELL - 2, (r + 1) * CELL - 2), 4, fill=col)
    for p in pack["items"]:
        art = item_art(sheets, p["itemID"], p.get("rotation", 0))
        if art:
            img.alpha_composite(art, (p["origin"][0] * CELL, p["origin"][1] * CELL))
    return img


def main(out):
    rivals, cultivators, sheets = load("rivals.json"), load("cultivators.json"), load("sheets.json")
    names = {c["id"]: c["name"] for c in cultivators}
    rounds = sorted({r["round"] for r in rivals})
    by = {(r["cultivator"], r["round"]): r for r in rivals}
    order = [c["id"] for c in cultivators if any(k[0] == c["id"] for k in by)]
    sample = next(iter(by.values()))["backpack"]
    pw, ph = sample["columns"] * CELL, sample["rows"] * CELL
    lw, gap, top = 170, 12, 26
    img = Image.new("RGBA", (lw + len(rounds) * (pw + gap) + gap, top + len(order) * (ph + gap) + gap), BG + (255,))
    d = ImageDraw.Draw(img)
    for i, rnd in enumerate(rounds):
        d.text((lw + i * (pw + gap) + 4, 8), f"Round {rnd}", fill=TEXT)
    for j, cid in enumerate(order):
        y = top + j * (ph + gap)
        d.text((8, y + ph // 2 - 12), names.get(cid, cid), fill=TEXT)
        for i, rnd in enumerate(rounds):
            r = by.get((cid, rnd))
            if not r:
                continue
            x = lw + i * (pw + gap)
            img.alpha_composite(backpack(r["backpack"], sheets), (x, y))
            d.text((8, y + ph // 2 + 2 + 12 * i), f"R{rnd}: {len(r['backpack']['items'])} Items", fill=DIM)
    Path(out).parent.mkdir(parents=True, exist_ok=True)
    img.convert("RGB").save(out)
    print("wrote", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/m43/rival-backpacks.png")
