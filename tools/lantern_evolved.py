"""Shared parts for the Lantern pixel Evolved Items of M47 step 4 (GDD 14ab): the Alchemy, Mage and
Formation Sects' and the three no Sect owns. (The Sword Sect's came first, in lantern_evolved_sword.py.)

Items are drawn on 80 pixels to a cell, like the Sect batches, and redrawn at 64 for the game
(item_art). Pixels outside the footprint's cells are cleared.
"""
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw

import lantern_poses as lp
from lantern_cultivators import OUTLINE, tones

ROOT = Path(__file__).resolve().parent.parent
GOLD, WOOD = "c4932c", "5c3b21"
GLINT = (255, 252, 236)
INK = (90, 84, 104)
BOLT = (255, 240, 150)


def footprint(item_id):
    items = {i["id"]: i for i in json.loads((ROOT / "Content" / "items.json").read_text())}
    return {tuple(c) for c in items[item_id]["footprint"]}


def item_art(module, item_id):
    """`module`'s drawing of an Item at 64 pixels to a cell, cleared outside its footprint."""
    import lantern_cultivators

    def scaled_pen(w=160, h=None):
        p = lantern_cultivators.Pen(round(w * lp.ITEM_SCALE), round((h or w) * lp.ITEM_SCALE))
        p.d = lp.ScaledDraw(p.d, lp.ITEM_SCALE)
        return p
    saved = module.Pen
    module.Pen = scaled_pen
    try:
        img = module.ITEMS[item_id]()
    finally:
        module.Pen = saved
    cells = footprint(item_id)
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            if (x // 64, y // 64) not in cells:
                px[x, y] = (0, 0, 0, 0)
    return img


def contact_sheet(module, title, out, right="M47"):
    """Each Item today (left) and in Lantern (right), at 64 pixels to a cell, drawn at 2x."""
    sheets = json.loads((ROOT / "Content" / "sheets.json").read_text())
    ids = list(module.ITEMS)
    cols, cell, gap = 5, 64, 12
    tile = 3 * cell + gap
    w = cols * (2 * tile + gap) + gap
    rows = -(-len(ids) // cols)
    h = 24 + rows * (tile + 22) + gap
    img = Image.new("RGBA", (w, h), lp.BG + (255,))
    d = ImageDraw.Draw(img)
    d.text((6, 6), f"{title} at 64 px to a cell: today (left), {right} (right)", fill=lp.TEXT)
    for k, iid in enumerate(ids):
        r, c = divmod(k, cols)
        x0, y0 = gap + c * (2 * tile + gap), 24 + r * (tile + 22)
        cells = footprint(iid)
        today = Image.open(ROOT / "Content" / sheets["items"][iid]).convert("RGBA")
        for j, im in enumerate((today, item_art(module, iid))):
            x = x0 + j * tile
            for cx, cy in (cells if j else {(a // cell, b // cell) for a in range(0, today.width, cell)
                                             for b in range(0, today.height, cell)}):
                d.rectangle((x + cx * cell + 1, y0 + cy * cell + 1, x + cx * cell + cell - 2, y0 + cy * cell + cell - 2),
                            fill=lp.PANEL + (255,), outline=(70, 62, 92))
            img.alpha_composite(im, (x, y0))
        d.text((x0, y0 + tile - gap + 2), iid, fill=lp.TEXT)
    out = Path(out)
    out.parent.mkdir(parents=True, exist_ok=True)
    img.resize((w * 2, h * 2), Image.NEAREST).save(out)
    print("wrote", out)


# MARK: shared motifs

def glossy(p, col, r, c, glow=None):
    """A glossy pill: a ball with a shadow crescent, a highlight arc and a glint (lantern_alchemy's)."""
    t = tones(col)
    cx, cy = c
    if glow:
        for rr, a in ((r + 8, 40), (r + 5, 60)):
            p.d.ellipse((cx - rr, cy - rr, cx + rr, cy + rr), fill=glow + (a,))
    p.ell((cx - r, cy - r, cx + r, cy + r), t["base"], t["line"])
    p.d.chord((cx - r, cy - r, cx + r, cy + r), -30, 150, fill=t["shadow"] + (255,))
    p.ell((cx - r + r / 6, cy - r + r / 12, cx + r - r / 6, cy + r - r / 4), t["base"])
    p.d.arc((cx - r + r / 5, cy - r + r / 6, cx + r - r / 2.2, cy + r - r / 2), 190, 260, fill=t["light"] + (255,),
            width=max(2, round(r / 8)))
    g = max(2, r / 4)
    p.ell((cx - r * 0.6, cy - r * 0.6, cx - r * 0.6 + g, cy - r * 0.6 + g), GLINT)
    return t


def bolt(p, pts, w=3):
    """A thunder bolt: a purple rim round a pale yellow core."""
    p.line(pts, (120, 70, 170), w + 2)
    p.line(pts, BOLT, w)


def flame(p, x, y, h, col="f28c33"):
    """A fire tongue rising from (x, y), h pixels tall, with a yellow heart."""
    t = tones(col)
    p.poly([(x - h * 0.32, y), (x - h * 0.24, y - h * 0.45), (x + h * 0.04, y - h), (x + h * 0.14, y - h * 0.55),
            (x + h * 0.32, y)], t["base"], t["line"])
    p.poly([(x - h * 0.14, y), (x, y - h * 0.5), (x + h * 0.14, y)], (255, 230, 150))


def leaf(p, x, y, s, col="4fae6a", angle=0):
    """A leaf centered on (x, y), s pixels long, turned `angle` degrees."""
    t = tones(col)
    a = math.radians(angle)
    c, sn = math.cos(a), math.sin(a)

    def at(u, v):
        return (x + u * c - v * sn, y + u * sn + v * c)
    p.poly([at(-s, 0), at(-s / 3, -s / 2.4), at(s, 0), at(-s / 3, s / 2.4)], t["base"], t["line"])
    p.line([at(-s + 2, 0), at(s - 2, 0)], t["shadow"])


def rod(p, x0, x1, y, h=8):
    """A scroll's wooden rod with gold caps, across from x0 to x1 at the top y."""
    wood, gold = tones("9c6b3b"), tones("f7d14e")
    p.poly([(x0, y), (x1, y), (x1, y + h), (x0, y + h)], wood["base"], wood["line"])
    p.line([(x0 + 1, y + 1), (x1 - 1, y + 1)], wood["light"])
    p.ell((x0 - 6, y - 1, x0 + 2, y + h + 1), gold["base"], gold["line"])
    p.ell((x1 - 2, y - 1, x1 + 6, y + h + 1), gold["shadow"], gold["line"])


def paper(p, box, col="f3e8cf"):
    """A scroll's paper: cream, shadowed down its right edge, lit down its left."""
    t = tones(col)
    x0, y0, x1, y1 = box
    p.poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], t["base"], t["line"])
    p.poly([(x1 - (x1 - x0) // 6, y0), (x1, y0), (x1, y1), (x1 - (x1 - x0) // 6, y1)], t["shadow"])
    p.line([(x0 + 1, y0 + 2), (x0 + 1, y1 - 2)], t["light"])
    return t


def text_lines(p, x0, x1, y0, y1, step=10):
    for y in range(y0, y1, step):
        p.line([(x0, y), (x1, y)], INK, 2)


def pole(p, x, y0, y1, tip="f7d14e"):
    """A flag pole from y0 to y1 with a gold spear finial."""
    wood, g = tones("8a5a2b"), tones(tip)
    p.poly([(x - 3, y0), (x + 3, y0), (x + 3, y1), (x - 3, y1)], wood["base"], wood["line"])
    p.line([(x - 2, y0 + 2), (x - 2, y1 - 2)], wood["light"])
    p.poly([(x - 6, y0), (x, y0 - 14), (x + 6, y0)], g["base"], g["line"])


def cloth(p, x, y0, y1, w, col, tails=True):
    """A banner hanging from a pole at x and flying to the right, with a swallowtail."""
    t = tones(col)
    pts = [(x + 3, y0), (x + 3 + w, y0 + 4), (x + 3 + w, y1)]
    if tails:
        pts += [(x + 3 + w * 2 // 3, y1 - 10), (x + 3 + w // 3, y1)]
    pts += [(x + 3, y1 - 4)]
    p.poly(pts, t["base"], t["line"])
    p.poly([(x + 3 + w * 4 // 5, y0 + 3), (x + 3 + w, y0 + 4), (x + 3 + w, y1), (x + 3 + w * 4 // 5, y1 - 7)], t["shadow"])
    p.line([(x + 5, y0 + 3), (x + 2 + w, y0 + 7)], t["light"], 2)
    return t


def cloud(p, puffs, col="5d6274"):
    """A storm cloud of round puffs, lit on top."""
    t = tones(col)
    for x, y, r in puffs:
        p.ell((x - r, y - r + r * 0.2, x + r, y + r), t["shadow"])
    for x, y, r in puffs:
        p.ell((x - r, y - r, x + r, y + r * 0.7), t["base"])
    for x, y, r in puffs:
        p.ell((x - r * 0.6, y - r * 0.8, x + r * 0.3, y - r * 0.1), t["light"])
