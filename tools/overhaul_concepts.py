#!/usr/bin/env python3
"""Art overhaul concept art (GDD 14y, M37). Nothing here goes into the game.

Usage: python3 tools/overhaul_concepts.py .     (needs Pillow and numpy)

For the sign-off on the art overhaul's style: one Cultivator, four Items and two enemies, each
drawn once as shapes in the 64-unit art box (as in tools/concept_art.py) and rendered in every
candidate style, beside how it looks in the game today:

- Now: the current sheet, idle frame (characters) or the Item drawing.
- Pixel 64: a native redraw in the current pixel style and shared palette.
- Pixel 128: high-detail pixel with dithered shading.
- Cel, Vector, Ink: the M27c alternate styles.
- Bold pixel: chunky pixels, a thick outline and saturated colors, inspired by bold mobile pixel
  auto-battlers such as Overgeared Hero (the developer's reference), with dao touches. Also drawn
  in play as bold-in-play.png. G and H are the same style at 2x and 3x the resolution.

Writes docs/concept-art/m37/<subject>-<style>.png, overview.png (every subject and style on one
sheet) and index.html. Everything is seeded, so a rerun gives the same images.
"""
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_sheets  # noqa: E402,F401  (first: it imports concept_art through skin_characters)
from concept_art import E, L, NIGHT, P, bezier, render  # noqa: E402

CELL = 200   # each image on the overview sheet
LABEL = 28   # the label strip under each row's name and above each column


# MARK: Subjects

def sword_disciple():
    """The Sword Path's Disciple: brown hair in a topknot, a blue robe, a jian held low."""
    colors = dict(skin="f1c9a2", hair="6b4a2e", robe="2f6fb5", inner="eef1f5", sash="243a63", boot="3b3f4c",
                  metal="c3c8d2", hilt="5c3b21", gold="e0b04a", accent="d9473d", eye="1b1626", mouth="8c2533",
                  blush="f28db3")
    s = [
        L("boot", (24, 56), (24, 63), 6), L("boot", (36, 56), (36, 63), 6),
        P("robe", [(19, 28), (41, 28), (46, 58), (14, 58)]),
        P("inner", [(28, 30), (32, 30), (33, 58), (27, 58)]),
        P("inner", [(25, 28), (35, 28), (30, 37)]),
        P("sash", [(16, 42), (44, 42), (45, 46), (15, 46)]),
        L("robe", (21, 31), (16, 45), 7),
        E("skin", 13, 43, 19, 49),
        L("metal", (46, 47), (55, 62), 3),
        L("hilt", (43, 41), (46, 47), 3),
        L("gold", (42, 47), (49, 43), 2),
        P("accent", [(43, 41), (45, 41), (41, 49), (39, 48)]),
        L("robe", (39, 31), (44, 42), 7),
        E("skin", 41, 40, 47, 46),
        E("skin", 21, 8, 39, 28),
        E("hair", 26, 0, 34, 8),
        L("accent", (26, 7), (34, 7), 1.5, flat=True),
        P("hair", bezier((20, 18), (19, 5), (41, 5), (40, 18)) + [(38, 15), (34, 13), (30, 16), (25, 13), (22, 17)]),
        P("hair", [(20, 16), (23, 16), (22, 26), (19, 24)]),
        P("hair", [(37, 16), (40, 16), (41, 24), (38, 26)]),
        E("eye", 25, 18, 27.5, 21.5, flat=True), E("eye", 32.5, 18, 35, 21.5, flat=True),
        E("blush", 23, 22, 26, 24, flat=True, detail=True), E("blush", 34, 22, 37, 24, flat=True, detail=True),
        L("mouth", (29, 24.5), (31, 24.5), 1, flat=True),
    ]
    return dict(colors=colors, shapes=s, accent={"accent", "blush"})


def rusty_jian():
    """A Weapon: a straight jian, laid corner to corner, spotted with rust."""
    colors = dict(metal="a9aeb8", metal2="7d838f", rust="a0522d", gold="c4932c", hilt="5c3b21", accent="d9473d")
    s = [
        P("metal", [(17.9, 41.9), (49.9, 9.9), (57, 7), (54.1, 14.1), (22.1, 46.1)]),
        L("metal2", (24, 40), (50, 14), 1, flat=True),
        E("rust", 30, 28, 35, 32), E("rust", 41, 19, 44, 22, detail=True), E("rust", 24, 37, 27, 40),
        L("hilt", (18, 46), (9, 55), 4),
        L("gold", (13, 38), (26, 51), 4),
        E("gold", 5, 54, 11, 60),
        P("accent", [(8, 58), (10, 59), (6, 64), (3, 63)]),
    ]
    return dict(colors=colors, shapes=s, accent={"accent"})


def fire_pill():
    """A Pill: a red pill with a flame swirl, glowing."""
    colors = dict(glow="ff8a3d", pill="d9473d", swirl="f59a3a", hi="ffd9a0")
    s = [
        E("glow", 6, 6, 58, 58, soft=True),
        E("pill", 14, 14, 50, 50),
        P("swirl", bezier((22, 38), (20, 20), (42, 16), (43, 30)) + bezier((38, 29), (36, 23), (27, 24), (28, 38))),
        E("hi", 21, 19, 28, 25, flat=True),
    ]
    return dict(colors=colors, shapes=s, accent={"pill", "swirl", "hi"})


def fireball_scroll():
    """A Scroll: unrolled, with a flame sigil and a red ribbon."""
    colors = dict(wood="7a4a26", gold="e0b04a", paper="efe3c4", ink="3a3030", fire="e8622f", fire2="f7d14e",
                  accent="c8383a")
    s = [
        P("paper", [(12, 16), (52, 16), (52, 48), (12, 48)]),
        L("ink", (18, 22), (28, 22), 1.5, flat=True), L("ink", (36, 22), (46, 22), 1.5, flat=True),
        L("ink", (18, 43), (46, 43), 1.5, flat=True),
        P("fire", [(32, 25), (39, 33), (37, 40), (27, 40), (25, 33)]),
        P("fire2", [(32, 31), (35, 37), (29, 37)]),
        L("wood", (10, 13), (10, 51), 6), L("wood", (54, 13), (54, 51), 6),
        E("gold", 7, 9, 13, 14), E("gold", 51, 9, 57, 14), E("gold", 7, 50, 13, 55), E("gold", 51, 50, 57, 55),
        P("accent", [(30, 48), (34, 48), (35, 59), (32, 56), (29, 59)]),
    ]
    return dict(colors=colors, shapes=s, accent={"fire", "fire2", "accent"})


def command_flag():
    """A Flag: a red command flag on a wooden pole, with a gold emblem."""
    colors = dict(wood="8a5a2b", gold="f2c14e", cloth="c8383a", mark="8c2533")
    s = [
        L("wood", (14, 6), (14, 62), 4),
        P("gold", [(11, 7), (14, 0), (17, 7)]),
        P("cloth", [(16, 8), (55, 10), (50, 21), (55, 33), (16, 31)]),
        E("gold", 26, 13, 39, 26),
        E("mark", 30, 17, 35, 22, flat=True),
        P("gold", [(16, 31), (20, 31), (18, 38)], detail=True),
    ]
    return dict(colors=colors, shapes=s, accent={"cloth", "mark"})


def fang_wolf():
    """An enemy: a grey fang wolf, facing left toward the Cultivator."""
    colors = dict(fur="8a8fa0", fur2="5d6274", belly="c9ccd6", nose="1b1626", eye="f7d14e", fang="f4f1e8")
    s = [
        P("fur", bezier((50, 40), (60, 34), (63, 24), (58, 18)) + bezier((56, 24), (57, 32), (52, 38), (46, 43))),
        L("fur2", (45, 46), (47, 62), 5), L("fur2", (51, 44), (54, 62), 5),
        E("fur", 18, 30, 55, 50),
        P("belly", [(24, 45), (46, 45), (42, 50), (26, 50)]),
        L("fur2", (21, 44), (19, 62), 5), L("fur", (27, 44), (27, 62), 5),
        P("fur", [(13, 22), (28, 24), (31, 42), (15, 44)]),
        P("fur2", [(19, 19), (24, 8), (27, 20)]),
        E("fur", 6, 17, 26, 34),
        P("fur", [(1, 27), (10, 23), (12, 34), (2, 33)]),
        P("fur", [(13, 19), (16, 7), (21, 18)]),
        E("nose", 0, 26, 4, 30, flat=True),
        E("eye", 10, 21, 14, 25, flat=True),
        P("fang", [(5, 33), (7, 33), (6, 37)], flat=True),
        L("nose", (3, 32), (11, 31), 1, flat=True),
    ]
    return dict(colors=colors, shapes=s, accent={"eye"})


def jade_serpent():
    """A Boss: the Jade Serpent Matriarch, coiled, crowned, head raised."""
    colors = dict(body="3f9a5c", belly="8fcf8a", eye="f7d14e", gold="f2c14e", accent="d9473d", jade="7fe0c0")
    s = [
        E("body", 8, 36, 56, 56),
        E("body", 4, 44, 60, 63),
        P("belly", [(9, 53), (55, 53), (53, 57), (11, 57)]),
        L("body", (40, 47), (33, 22), 10),
        L("belly", (37, 45), (31, 22), 4),
        E("body", 21, 10, 44, 26),
        P("body", [(23, 13), (13, 18), (15, 24), (25, 25)]),
        E("eye", 26, 14, 30, 18, flat=True),
        L("accent", (14, 22), (8, 24), 1, flat=True), L("accent", (8, 24), (5, 22), 1, flat=True),
        L("accent", (8, 24), (5, 26), 1, flat=True),
        P("gold", [(25, 12), (27, 3), (31, 9), (34, 1), (37, 9), (41, 3), (42, 12)]),
        E("jade", 32, 6, 36, 10, flat=True),
    ]
    return dict(colors=colors, shapes=s, accent={"accent", "gold", "jade"})


# id, name, drawing, the current sheet (path, frame size) or Item drawing
SUBJECTS = [
    ("sword_disciple", "Sword Disciple", sword_disciple, ("characters/cultivator_sword.png", 80)),
    ("rusty_jian", "Rusty Jian (Weapon)", rusty_jian, ("items/rusty_jian.png", None)),
    ("fire_pill", "Fire Pill (Pill)", fire_pill, ("items/fire_pill.png", None)),
    ("fireball_scroll", "Fireball Scroll (Scroll)", fireball_scroll, ("items/fireball_scroll.png", None)),
    ("command_flag", "Command Flag (Flag)", command_flag, ("items/command_flag.png", None)),
    ("fang_wolf", "Fang Wolf (enemy)", fang_wolf, ("characters/fang_wolf.png", 80)),
    ("jade_serpent", "Jade Serpent (Boss)", jade_serpent, ("characters/boss_jade_serpent.png", 120)),
]

STYLES = [
    ("now", "Now in the game"),
    ("pixel64", "A. Pixel 64, redrawn"),
    ("pixel128", "B. Pixel 128"),
    ("cel", "C. Soft cel"),
    ("vector", "D. Flat vector"),
    ("ink", "E. Ink-wash"),
    ("bold", "F. Bold pixel"),
    ("bold2x", "G. Bold pixel, 2x"),
    ("bold3x", "H. Bold pixel, 3x"),
]


# MARK: Rendering

def current(root, sheet, frame):
    """The game's own drawing today, scaled by a whole number to fill most of a cell."""
    img = Image.open(root / "Content" / "sheets" / sheet).convert("RGBA")
    if frame:
        img = img.crop((0, 0, frame, frame))
    k = max(1, int(CELL * 0.85 // max(img.size)))
    img = img.resize((img.size[0] * k, img.size[1] * k), Image.NEAREST)
    card = Image.new("RGBA", (CELL, CELL), NIGHT + (255,))
    card.alpha_composite(img, ((CELL - img.size[0]) // 2, (CELL - img.size[1]) // 2))
    return card


# MARK: F. Bold pixel

# Style-level inspiration from bold mobile pixel auto-battlers (the developer pointed to Overgeared
# Hero): chunky low-resolution pixels, a thick black outline, saturated colors with a hard
# highlight and shadow, and art that fills its cell. Nothing is copied from that game; the dao
# touches (Tier tiles in jade and gold, talisman price tags, cloud corners) are our own.

def saturate(rgb, amount=1.3, lift=1.06):
    grey = sum(rgb) / 3
    return tuple(max(0, min(255, int((grey + (c - grey) * amount) * lift))) for c in rgb)


def render_bold(char, res, scale=1):
    """The shapes on a res x res pixel grid (the 80-unit frame), with per-part highlight and
    shadow and a black outline, which reads as thick once enlarged. `scale` is the detail level:
    at 2 and 3 the grid is that much finer, the small detail shapes are drawn, and the outline,
    highlight and shadow bands grow by the same factor so the look stays as bold."""
    from PIL import ImageFilter
    from concept_art import draw_mask, hexrgb, mix
    parts = Image.new("L", (res, res), 0)
    d = ImageDraw.Draw(parts)
    colors = [None]
    for sh in char["shapes"]:
        if sh.get("soft") or (sh.get("detail") and scale == 1):
            continue
        if sh.get("cut"):
            draw_mask(d, sh, res / 80, 0)
            continue
        colors.append(saturate(hexrgb(char["colors"][sh["role"]])))
        draw_mask(d, sh, res / 80, len(colors) - 1)
    px = parts.load()
    filled = parts.point(lambda v: 255 if v else 0)
    ring = filled.filter(ImageFilter.MaxFilter(2 * scale + 1)).load()
    out = Image.new("RGBA", (res, res), (0, 0, 0, 0))
    o = out.load()
    get = lambda x, y: px[x, y] if 0 <= x < res and 0 <= y < res else 0
    for y in range(res):
        for x in range(res):
            i = px[x, y]
            if not i:
                if ring[x, y]:
                    o[x, y] = (10, 8, 16, 255)
                continue
            c = colors[i]
            lit = any(get(x - k, y) != i or get(x, y - k) != i for k in range(1, scale + 1))
            dark = next((k for k in range(1, 2 * scale + 1)
                         if get(x + k, y) != i or get(x, y + k) != i or get(x + k, y + k) != i), None)
            if lit:
                c = mix(c, (255, 255, 255), 0.35)
            elif dark is not None and (dark <= scale or (scale > 1 and (x + y) % 2 == 0)):
                c = mix(c, (20, 12, 40), 0.35)
            o[x, y] = c + (255,)
    return out


def bold_res(sid):
    return 48 if sid in ("sword_disciple", "fang_wolf", "jade_serpent") else 36


def styled(char, style, palette, sid=""):
    if style.startswith("bold"):
        scale = {"bold": 1, "bold2x": 2, "bold3x": 3}[style]
        art = render_bold(char, bold_res(sid) * scale, scale).resize((CELL, CELL), Image.NEAREST)
        return Image.alpha_composite(Image.new("RGBA", (CELL, CELL), NIGHT + (255,)), art)
    pixelated = style.startswith("pixel")
    art = render(char, style, palette, 0 if pixelated else CELL * 2)
    art = art.resize((CELL, CELL), Image.NEAREST if pixelated else Image.LANCZOS)
    card = Image.new("RGBA", (CELL, CELL), NIGHT + (255,))
    return Image.alpha_composite(card, art)


def font(size):
    try:
        return ImageFont.load_default(size=size)
    except TypeError:
        return ImageFont.load_default()


def main(repo):
    root = Path(repo)
    out = root / "docs" / "concept-art" / "m37"
    out.mkdir(parents=True, exist_ok=True)
    palette = json.loads((root / "Content" / "sprites.json").read_text())["palette"]
    gap, name_w = 12, 230
    sheet = Image.new("RGBA", (name_w + len(STYLES) * (CELL + gap) + gap,
                               LABEL + gap + len(SUBJECTS) * (CELL + gap) + gap), (12, 10, 18, 255))
    d = ImageDraw.Draw(sheet)
    f = font(18)
    for c, (_, title) in enumerate(STYLES):
        d.text((name_w + c * (CELL + gap) + 4, gap), title, fill=(230, 226, 240), font=f)
    for r, (sid, title, make, (path, frame)) in enumerate(SUBJECTS):
        y = LABEL + gap * 2 + r * (CELL + gap)
        d.text((gap, y + CELL // 2 - 10), title, fill=(230, 226, 240), font=f)
        char = make()
        for c, (style, _) in enumerate(STYLES):
            img = current(root, path, frame) if style == "now" else styled(char, style, palette, sid)
            img.save(out / f"{sid}-{style}.png")
            sheet.paste(img, (name_w + c * (CELL + gap), y))
    sheet.save(out / "overview.png")
    write_mock(out, {sid: make() for sid, _, make, _ in SUBJECTS})
    write_page(out)
    print("Wrote", len(SUBJECTS) * len(STYLES), "images to", out)


# MARK: F in play

TIER = {1: (120, 128, 150), 2: (70, 170, 110), 3: (70, 130, 220), 4: (170, 90, 210), 5: (235, 180, 60)}


def pixel_text(draw, xy, text, fill, outline=(10, 8, 16)):
    f = ImageFont.load_default()
    draw.fontmode = "1"  # no smoothing: crisp pixel letters
    x, y = xy
    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1)):
        draw.text((x + dx, y + dy), text, fill=outline, font=f)
    draw.text((x, y), text, fill=fill, font=f)


def tier_tile(img, x, y, w, h, tier):
    """A Backpack cell: a dark slot tinted by Tier, a bevel, and a small cloud curl in one corner."""
    d = ImageDraw.Draw(img)
    from concept_art import mix
    c = TIER[tier]
    d.rectangle((x, y, x + w - 1, y + h - 1), fill=mix(c, (16, 13, 26), 0.62), outline=(10, 8, 16))
    d.line((x + 1, y + 1, x + w - 2, y + 1), fill=mix(c, (255, 255, 255), 0.15))
    d.line((x + 1, y + 1, x + 1, y + h - 2), fill=mix(c, (255, 255, 255), 0.15))
    d.line((x + 1, y + h - 2, x + w - 2, y + h - 2), fill=mix(c, (0, 0, 0), 0.5))
    d.arc((x + w - 8, y + h - 8, x + w - 3, y + h - 3), 180, 450, fill=mix(c, (255, 255, 255), 0.25))


def write_mock(out, chars):
    """The bold style in play, at its real pixel size, then enlarged 4x: an arena strip and a
    Backpack, with a shop offer on a talisman tag."""
    W, H = 176, 230
    img = Image.new("RGBA", (W, H), NIGHT + (255,))
    d = ImageDraw.Draw(img)
    # Arena: a floor line, the Disciple facing the wolf, a slash and a damage number.
    d.rectangle((0, 70, W, 74), fill=(40, 34, 58))
    hero = render_bold(chars["sword_disciple"], 56)
    wolf = render_bold(chars["fang_wolf"], 56)
    img.alpha_composite(hero, (4, 22))
    img.alpha_composite(wolf, (100, 22))
    d.arc((86, 18, 130, 66), 200, 300, fill=(255, 255, 255), width=3)
    d.arc((88, 20, 128, 64), 205, 290, fill=(255, 240, 160), width=1)
    pixel_text(d, (116, 4), "-12", (255, 214, 64))
    # Health bars.
    for x, frac, col in ((6, 0.9, (90, 210, 110)), (118, 0.55, (220, 70, 70))):
        d.rectangle((x, 80, x + 50, 85), fill=(10, 8, 16))
        d.rectangle((x + 1, 81, x + 1 + int(48 * frac), 84), fill=col)
    # Backpack: 5 x 3 cells of 26 pixels, Items on Tier tiles.
    ox, oy, cs = 23, 100, 26
    layout = {(0, 0): ("rusty_jian", 1, 2), (1, 0): ("fire_pill", 2, 1), (2, 0): ("fireball_scroll", 3, 1),
              (3, 0): ("command_flag", 4, 1), (2, 1): ("fire_pill", 2, 1), (4, 2): ("fireball_scroll", 5, 1)}
    covered = {(0, 1)}
    for r in range(3):
        for c in range(5):
            if (c, r) in covered:
                continue
            item = layout.get((c, r))
            h = item[2] if item else 1
            tier_tile(img, ox + c * cs, oy + r * cs, cs, cs * h, item[1] if item else 1)
            if not item:
                d.rectangle((ox + c * cs + 2, oy + r * cs + 2, ox + c * cs + cs - 3, oy + r * cs + cs - 3),
                            fill=(20, 17, 30))
                continue
            art = render_bold(chars[item[0]], 30)
            if h == 2:
                # The jian is drawn corner to corner; stand it upright to fill its 1x2 footprint.
                art = render_bold(chars[item[0]], 44).rotate(45, Image.NEAREST, expand=True)
                art = art.crop(art.getbbox())
                k = (2 * cs - 4) / art.size[1]
                art = art.resize((max(1, int(art.size[0] * k)), 2 * cs - 4), Image.NEAREST)
                img.alpha_composite(art, (ox + c * cs + (cs - art.size[0]) // 2, oy + r * cs + 2))
            else:
                img.alpha_composite(art, (ox + c * cs - 2, oy + r * cs - 2))
    # A shop offer: the Item on a talisman tag with its price in Spirit Stones.
    tx, ty = 23, 186
    d.polygon([(tx, ty), (tx + 40, ty), (tx + 40, ty + 34), (tx + 20, ty + 40), (tx, ty + 34)],
              fill=(214, 196, 150), outline=(10, 8, 16))
    d.rectangle((tx + 3, ty + 3, tx + 37, ty + 6), fill=(200, 56, 58))
    img.alpha_composite(render_bold(chars["command_flag"], 30), (tx + 5, ty + 5))
    d.polygon([(tx + 46, ty + 9), (tx + 50, ty + 5), (tx + 54, ty + 9), (tx + 50, ty + 13)], fill=(127, 224, 192),
              outline=(10, 8, 16))
    pixel_text(d, (tx + 58, ty + 3), "6", (255, 255, 255))
    pixel_text(d, (tx + 46, ty + 24), "Command Flag", (242, 193, 78))
    img.resize((W * 4, H * 4), Image.NEAREST).save(out / "bold-in-play.png")


def write_page(out):
    head = "".join(f"<th>{t}</th>" for _, t in STYLES)
    rows = "".join(
        f"<tr><th>{title}</th>" + "".join(f'<td><img src="{sid}-{s}.png" alt="{title}, {t}"></td>' for s, t in STYLES)
        + "</tr>" for sid, title, _, _ in SUBJECTS)
    (out / "index.html").write_text(f"""<!doctype html>
<meta charset="utf-8"><title>Dao Pack: art overhaul concepts (M37)</title>
<style>
body {{ background: #0c0a12; color: #e6e2f0; font: 15px -apple-system, system-ui, sans-serif; margin: 24px; }}
table {{ border-spacing: 10px; }} th {{ text-align: left; font-weight: 600; }}
td img {{ width: 200px; height: 200px; image-rendering: pixelated; border-radius: 8px; display: block; }}
</style>
<h1>Art overhaul concepts (GDD 14y, M37)</h1>
<p>Pick one style for the overhaul. Columns B to E are redraws of the same shapes, so they differ only in style.</p>
<table><tr><th></th>{head}</tr>{rows}</table>
<h2>F in play</h2>
<p>The bold style at its real pixel size, enlarged 4x: an arena, a Backpack on Tier tiles, and a shop offer on a talisman tag.</p>
<img src="bold-in-play.png" alt="Bold pixel style in play" style="width:600px;image-rendering:pixelated">
""")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else ".")
