#!/usr/bin/env python3
"""Art overhaul concept art (GDD 14y, M37). Nothing here goes into the game.

Usage: python3 tools/overhaul_concepts.py .     (needs Pillow and numpy)

For the sign-off on the art overhaul's style: one Cultivator, four Items and two enemies, each
drawn once as shapes in the 64-unit art box (as in tools/concept_art.py) and rendered in every
candidate style, beside how it looks in the game today:

- Now: the current sheet, idle frame (characters) or the Item drawing.
- Pixel 256: high-detail pixel with dithered shading, 256 pixels to the art box.
- Bold pixel: chunky pixels, a thick outline and saturated colors, inspired by bold mobile pixel
  auto-battlers such as Overgeared Hero (the developer's reference), with dao touches. Also drawn
  in play as bold-in-play.png.
- Four combinations of those three (developer's request, 2026-12-01): the current drawings made
  bold; the current drawings remastered at 4x with Pixel 256's dithered shading; Pixel 256 made
  bold; and all three together.
- 5. Lantern pixel (developer's request, 2026-12-01): every subject drawn by hand after the
  developer's Overgeared Hero references (tools/lantern_cultivators.py for the Disciples,
  tools/lantern_art.py for the Items and enemies). Also lantern.png (Now, Bold pixel, Lantern),
  lantern-cast.png (the four Sect Disciples beside today's sprites), lantern-in-play.png (the Round
  screen), lantern-select.png (Cultivator Select under a spotlight) and lantern-enemies.png (three
  design options for each enemy, tools/lantern_enemies.py).

The renderers for the other M27c styles (Pixel 64, cel, vector, ink) stay in concept_art.py.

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

CELL = 320   # each image on the overview sheet: the full 80-unit frame at Pixel 256's size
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
    ("pixel256", "Pixel 256"),
    ("bold", "Bold pixel"),
    ("now_bold", "1. Now + Bold"),
    ("now_256", "2. Now + 256"),
    ("bold256", "3. 256 + Bold"),
    ("now_256_bold", "4. All three"),
    ("lantern", "5. Lantern pixel"),
]


# MARK: Rendering

def scale2x(img):
    """Scale2x (EPX): doubles a pixel drawing, rounding its stair-step edges into smoother
    diagonals and curves while keeping hard pixels and the same colors."""
    import numpy as np
    a = np.array(img.convert("RGBA")).astype(np.uint32)
    c = (a[..., 0] << 24) | (a[..., 1] << 16) | (a[..., 2] << 8) | a[..., 3]
    p = np.pad(c, 1, mode="edge")
    P, A, B, C, D = p[1:-1, 1:-1], p[:-2, 1:-1], p[1:-1, 2:], p[1:-1, :-2], p[2:, 1:-1]
    e0 = np.where((C == A) & (C != D) & (A != B), A, P)
    e1 = np.where((A == B) & (A != C) & (B != D), B, P)
    e2 = np.where((D == C) & (D != B) & (C != A), C, P)
    e3 = np.where((B == D) & (B != A) & (D != C), D, P)
    h, w = c.shape
    out = np.zeros((2 * h, 2 * w), np.uint32)
    out[0::2, 0::2], out[0::2, 1::2], out[1::2, 0::2], out[1::2, 1::2] = e0, e1, e2, e3
    rgba = np.dstack([(out >> 24) & 255, (out >> 16) & 255, (out >> 8) & 255, out & 255]).astype(np.uint8)
    return Image.fromarray(rgba)


def region_shade(img, k):
    """Pixel 256's shading on a remastered drawing: inside every area of one color, a thin
    highlight on its upper left edge and a shadow on its lower right, solid then dithered."""
    import numpy as np
    a = np.array(img).astype(float)
    c = np.array(img).astype(np.uint32)
    key = (c[..., 0] << 24) | (c[..., 1] << 16) | (c[..., 2] << 8) | c[..., 3]
    filled = c[..., 3] > 0
    dark = a[..., :3].mean(axis=2) < 45   # outlines stay as they are
    yy, xx = np.mgrid[0:key.shape[0], 0:key.shape[1]]
    def differs(dx, dy):
        return np.roll(np.roll(key, -dy, axis=0), -dx, axis=1) != key
    lit = np.zeros_like(filled)
    for t in range(1, max(1, k // 2) + 1):
        lit |= differs(-t, -t)
    solid = np.zeros_like(filled)
    for t in range(1, max(1, k // 2) + 1):
        solid |= differs(t, t)
    soft = np.zeros_like(filled)
    for t in range(1, 2 * k + 1):
        soft |= differs(t, t)
    shade = (solid | (soft & ((xx + yy) % 2 == 0))) & ~lit
    ok = filled & ~dark
    rgb = a[..., :3]
    rgb[lit & ok] = rgb[lit & ok] + (255 - rgb[lit & ok]) * 0.22
    rgb[shade & ok] = rgb[shade & ok] * 0.72 + np.array([20, 12, 40]) * 0.28
    return Image.fromarray(np.dstack([rgb, a[..., 3]]).astype("uint8"))


def remaster(img, k=1, bold=False, dither=False):
    """The game's own drawing with the other styles' treatment: enlarged k times, then (bold)
    saturated with a hard highlight and shadow and a thicker black outline. With dither (the 256
    remaster) the enlarging is Scale2x, so edges and curves get finer pixels, and every color area
    gets Pixel 256's highlight and dithered shadow."""
    import numpy as np
    from PIL import ImageFilter
    if dither:
        m = 1
        while m < k:
            img, m = scale2x(img), m * 2
        img = region_shade(img, k)
    else:
        img = img.resize((img.size[0] * k, img.size[1] * k), Image.NEAREST)
    pad = 2 * k + 2
    canvas = Image.new("RGBA", (img.size[0] + 2 * pad, img.size[1] + 2 * pad), (0, 0, 0, 0))
    canvas.alpha_composite(img, (pad, pad))
    a = np.array(canvas).astype(float)
    inside = a[..., 3] > 0
    rgb = a[..., :3]
    if bold:
        grey = rgb.mean(axis=2, keepdims=True)
        rgb[:] = np.clip((grey + (rgb - grey) * 1.3) * 1.06, 0, 255)
    def outside_at(dx, dy):
        return ~np.roll(np.roll(inside, -dy, axis=0), -dx, axis=1)
    h, w = inside.shape
    yy, xx = np.mgrid[0:h, 0:w]
    lit = np.zeros_like(inside)
    for t in range(1, k + 1):
        lit |= outside_at(-t, 0) | outside_at(0, -t)
    lit &= inside
    shade = np.zeros_like(inside)
    if bold:
        for t in range(1, k + 1):
            shade |= outside_at(t, 0) | outside_at(0, t) | outside_at(t, t)
    shade &= inside & ~lit
    if bold:
        rgb[lit] = rgb[lit] + (255 - rgb[lit]) * 0.3
    else:
        lit[:] = False
    rgb[shade] = rgb[shade] * 0.68 + np.array([20, 12, 40]) * 0.32
    out = Image.fromarray(np.dstack([rgb, a[..., 3]]).astype("uint8"))
    if bold:
        alpha = out.getchannel("A").point(lambda v: 255 if v else 0)
        ring = alpha.filter(ImageFilter.MaxFilter(2 * k + 1))
        back = Image.new("RGBA", out.size, (10, 8, 16, 0))
        back.putalpha(ring)
        out = Image.alpha_composite(back, out)
    return out


def current(root, sheet, frame, k=1, bold=False, dither=False):
    """The game's own drawing today (or remastered), scaled by a whole number to fill most of a cell."""
    img = Image.open(root / "Content" / "sheets" / sheet).convert("RGBA")
    if frame:
        img = img.crop((0, 0, frame, frame))
    img = img.crop(img.getbbox())
    # One even scale for every version of a drawing, so the remastered ones line up with Now.
    shown = max(1, int(CELL * 0.85 // max(img.size)))
    # The remaster can't be finer than the screen shows it: a big drawing (the Boss) gets 2x.
    while k > 1 and shown % k:
        k //= 2
    if k > 1 or bold or dither:
        img = remaster(img, k, bold, dither)
    step = shown // k
    img = img.resize((img.size[0] * step, img.size[1] * step), Image.NEAREST)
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


def render_bold(char, res, scale=1, sat=1.3, lift=1.06, palette=None, hl=0.35, shadow=0.35,
                outline=(10, 8, 16), detail=None):
    """The shapes on a res x res pixel grid (the 80-unit frame), with per-part highlight and
    shadow and a black outline, which reads as thick once enlarged. `scale` is the detail level:
    at 2 and 3 the grid is that much finer, the small detail shapes are drawn, and the outline,
    highlight and shadow bands grow by the same factor so the look stays as bold.

    The keywords mix in the current game's look (the variants): `palette` snaps every color to
    the game's shared palette, `sat` and `lift` set how much colors are pushed, `hl` and `shadow` how
    strong the highlight and shadow are, `outline` its color, and `detail` whether the small
    detail shapes are drawn (by default only above scale 1)."""
    from PIL import ImageFilter
    from concept_art import draw_mask, hexrgb, mix, nearest_symbol
    show_detail = scale > 1 if detail is None else detail
    parts = Image.new("L", (res, res), 0)
    d = ImageDraw.Draw(parts)
    colors = [None]
    for sh in char["shapes"]:
        if sh.get("soft") or (sh.get("detail") and not show_detail):
            continue
        if sh.get("cut"):
            draw_mask(d, sh, res / 80, 0)
            continue
        rgb = hexrgb(char["colors"][sh["role"]])
        if palette:
            rgb = hexrgb(palette[nearest_symbol(rgb, palette)])
        colors.append(saturate(rgb, sat, lift))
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
                    o[x, y] = tuple(outline) + (255,)
                continue
            c = colors[i]
            lit = any(get(x - k, y) != i or get(x, y - k) != i for k in range(1, scale + 1))
            dark = next((k for k in range(1, 2 * scale + 1)
                         if get(x + k, y) != i or get(x, y + k) != i or get(x + k, y + k) != i), None)
            if lit:
                c = mix(c, (255, 255, 255), hl)
            elif dark is not None and (dark <= scale or (scale > 1 and (x + y) % 2 == 0)):
                c = mix(c, (20, 12, 40), shadow)
            o[x, y] = c + (255,)
    return out


def bold_res(sid):
    return 48 if sid in ("sword_disciple", "fang_wolf", "jade_serpent") else 36


def styled(char, style, palette, sid=""):
    if style == "lantern":
        return lantern_card(lantern_art(sid))
    if style == "bold256":
        # Pixel 256's grid (320 pixels to the 80-unit frame) with the bold treatment.
        art = render_bold(char, 320, 6).resize((CELL, CELL), Image.NEAREST)
        return Image.alpha_composite(Image.new("RGBA", (CELL, CELL), NIGHT + (255,)), art)
    if style == "bold":
        art = render_bold(char, bold_res(sid)).resize((CELL, CELL), Image.NEAREST)
        return Image.alpha_composite(Image.new("RGBA", (CELL, CELL), NIGHT + (255,)), art)
    if style == "pixel256":
        from concept_art import render_pixel
        art = render_pixel(char, palette, 4).resize((CELL, CELL), Image.NEAREST)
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
    for old in out.glob("*-*.png"):
        if old.name != "bold-in-play.png":
            old.unlink()
    palette = json.loads((root / "Content" / "sprites.json").read_text())["palette"]
    gap, name_w = 12, 300
    sheet = Image.new("RGBA", (name_w + len(STYLES) * (CELL + gap) + gap,
                               LABEL + gap + len(SUBJECTS) * (CELL + gap) + gap), (12, 10, 18, 255))
    d = ImageDraw.Draw(sheet)
    f = font(26)
    for c, (_, title) in enumerate(STYLES):
        d.text((name_w + c * (CELL + gap) + 4, gap), title, fill=(230, 226, 240), font=f)
    for r, (sid, title, make, (path, frame)) in enumerate(SUBJECTS):
        y = LABEL + gap * 2 + r * (CELL + gap)
        d.text((gap, y + CELL // 2 - 10), title, fill=(230, 226, 240), font=f)
        char = make()
        for c, (style, _) in enumerate(STYLES):
            if style.startswith("now"):
                img = current(root, path, frame, k=4 if "256" in style else 1,
                              bold="bold" in style, dither="256" in style)
            else:
                img = styled(char, style, palette, sid)
            img.save(out / f"{sid}-{style}.png")
            sheet.paste(img, (name_w + c * (CELL + gap), y))
    sheet.save(out / "overview.png")
    write_mock(out, {sid: make() for sid, _, make, _ in SUBJECTS})
    write_bold_compare(out)
    write_variants(out, root, palette)
    write_lantern(out, root)
    write_lantern_cast(out, root)
    import lantern_art as la
    import lantern_enemies as le
    le.write_sheet(out, la.fang_wolf, la.picked_serpent)
    write_lantern_mock(out)
    write_lantern_select(out, {})
    write_page(out)
    print("Wrote", len(SUBJECTS) * len(STYLES), "images to", out)


# MARK: All three on the bold designs

BASE = 40  # the bold drawing's grid: 40 pixels to the 80-unit frame, so 4x is 128 art and 8x is 256


def bold_remaster(char, k):
    """The bold design, enlarged k times with Scale2x and given Pixel 256's per-area highlight and
    dithered shadow: "All three" on the new drawings instead of today's."""
    img = remaster(render_bold(char, BASE), k, bold=False, dither=True)
    pad = 2 * k + 2
    return img.crop((pad, pad, pad + BASE * k, pad + BASE * k))


def write_bold_compare(out):
    """bold-all-three.png: each subject's bold design as drawn, then All three at 128 and 256, and
    the bold treatment drawn natively at 256 for reference."""
    cols = [("Bold pixel (the design)", lambda c: render_bold(c, BASE)),
            ("All three, 128", lambda c: bold_remaster(c, 4)),
            ("All three, 256", lambda c: bold_remaster(c, 8)),
            ("256 + Bold, redrawn", lambda c: render_bold(c, 320, 6))]
    gap, name_w = 12, 300
    sheet = Image.new("RGBA", (name_w + len(cols) * (CELL + gap) + gap,
                               LABEL + gap * 2 + len(SUBJECTS) * (CELL + gap) + gap), (12, 10, 18, 255))
    d = ImageDraw.Draw(sheet)
    f = font(26)
    for c, (title, _) in enumerate(cols):
        d.text((name_w + c * (CELL + gap) + 4, gap), title, fill=(230, 226, 240), font=f)
    for r, (sid, title, make, _) in enumerate(SUBJECTS):
        y = LABEL + gap * 3 + r * (CELL + gap)
        d.text((gap, y + CELL // 2 - 14), title, fill=(230, 226, 240), font=f)
        char = make()
        for c, (_, draw) in enumerate(cols):
            art = draw(char).resize((CELL, CELL), Image.NEAREST)
            sheet.paste(Image.alpha_composite(Image.new("RGBA", (CELL, CELL), NIGHT + (255,)), art),
                        (name_w + c * (CELL + gap), y))
    sheet.save(out / "bold-all-three.png")


# MARK: Today's proportions

# The same seven subjects redrawn as shapes after the game's current drawings: a big head with a
# bob and closed eyes, a boxy wolf facing right, the Boss coiled in a ring, an upright jian, a
# hanging scroll and a square flag. Used by the variant that keeps today's proportions.

def today_disciple():
    colors = dict(skin="f1c9a2", hair="8a5a2b", robe="4f8ce0", inner="f6f1e6", boot="4b4f5c", wood="9c6b3b",
                  metal="bcc1cc", accent="d9473d", gold="f7d14e", eye="1b1626", blush="f28db3", mouth="8c2533")
    s = [
        L("boot", (27, 55), (27, 60), 5), L("boot", (37, 55), (37, 60), 5),
        P("inner", [(22, 48), (42, 48), (42, 56), (22, 56)]),
        P("robe", [(22, 29), (42, 29), (44, 50), (20, 50)]),
        P("inner", [(27, 29), (37, 29), (32, 37)]),
        L("inner", (27, 31), (39, 43), 3),
        L("wood", (19, 46), (11, 62), 3),
        L("robe", (22, 32), (18, 45), 7), E("skin", 15, 43, 21, 49),
        L("metal", (46, 47), (47, 62), 3), L("accent", (45, 39), (46, 47), 3), L("gold", (42, 47), (50, 47), 2),
        L("robe", (42, 32), (45, 43), 7), E("skin", 42, 41, 48, 47),
        E("skin", 20, 6, 44, 30),
        P("hair", [(19, 22), (19, 10), (23, 5), (32, 3), (41, 5), (45, 10), (45, 22), (43, 22), (43, 14), (21, 14), (21, 22)]),
        L("eye", (25, 20), (28, 20), 1.2, flat=True), L("eye", (36, 20), (39, 20), 1.2, flat=True),
        E("blush", 22, 22, 25, 24.5, flat=True, detail=True), E("blush", 39, 22, 42, 24.5, flat=True, detail=True),
        L("mouth", (31, 25), (33, 25), 1, flat=True),
    ]
    return dict(colors=colors, shapes=s, accent={"accent", "blush"})


def today_jian():
    colors = dict(blade="b07a45", edge="e3c493", guard="bcc1cc", grip="5c3b21", grip2="9c6b3b", accent="d9473d")
    s = [
        P("blade", [(29, 6), (32, 0), (35, 6), (35, 42), (29, 42)]),
        L("edge", (33, 4), (33, 42), 1.5, flat=True),
        L("guard", (20, 44), (44, 44), 3),
        L("grip", (32, 46), (32, 58), 4),
        L("grip2", (30, 50), (34, 50), 1, flat=True), L("grip2", (30, 54), (34, 54), 1, flat=True),
        L("guard", (28, 60), (36, 60), 2),
        L("accent", (36, 60), (41, 64), 1.5),
    ]
    return dict(colors=colors, shapes=s, accent={"accent"})


def today_pill():
    colors = dict(rim="f28db3", pill="d9473d", spot="f28c33")
    s = [E("rim", 8, 8, 56, 56), E("pill", 8, 10.5, 56, 56), E("spot", 14, 15, 28, 29)]
    return dict(colors=colors, shapes=s, accent={"rim", "pill", "spot"})


def today_scroll():
    colors = dict(wood="9c6b3b", tan="e3c493", paper="f6f1e6", grey="7c8291", fire="f28c33", sun="f7d14e",
                  accent="d9473d")
    s = [
        P("tan", [(8, 8), (56, 8), (56, 52), (8, 52)]),
        P("paper", [(12, 10), (52, 10), (52, 50), (12, 50)]),
        L("grey", (18, 25), (26, 25), 3, flat=True), L("grey", (18, 33), (26, 33), 3, flat=True),
        L("grey", (38, 25), (46, 25), 3, flat=True), L("grey", (38, 33), (46, 33), 3, flat=True),
        P("fire", [(32, 12), (35, 22), (42, 33), (22, 33), (29, 22)]),
        E("sun", 27, 22, 37, 32),
        L("wood", (5, 6), (59, 6), 7), L("wood", (5, 54), (59, 54), 7),
        P("accent", [(28, 56), (36, 56), (36, 64), (28, 64)]),
    ]
    return dict(colors=colors, shapes=s, accent={"fire", "sun", "accent"})


def today_flag():
    colors = dict(wood="9c6b3b", tip="f6f1e6", cloth="d9473d", pink="f28db3", grey="7c8291", gold="f7d14e")
    s = [
        L("wood", (8, 2), (8, 64), 4), E("tip", 6, 0, 10, 4),
        P("cloth", [(10, 8), (62, 8), (62, 40), (10, 40)]),
        P("pink", [(10, 8), (62, 8), (62, 11), (10, 11)]),
        P("grey", [(10, 36), (62, 36), (62, 40), (10, 40)]),
        E("gold", 26, 17, 44, 31),
    ]
    return dict(colors=colors, shapes=s, accent={"cloth", "pink"})


def today_wolf():
    colors = dict(fur="6b7080", eye="f7d14e")
    s = [
        L("fur", (8, 27), (1, 22), 5),
        L("fur", (12, 42), (12, 58), 7), L("fur", (24, 44), (24, 58), 6),
        L("fur", (38, 42), (38, 58), 7), L("fur", (46, 42), (46, 56), 6),
        E("fur", 4, 20, 52, 48),
        P("fur", [(44, 14), (46, 0), (50, 12)]), P("fur", [(54, 12), (58, 0), (60, 14)]),
        E("fur", 40, 11, 62, 33),
        P("fur", [(56, 19), (64, 23), (64, 30), (56, 30)]),
        E("eye", 51, 18, 55, 22, flat=True),
    ]
    return dict(colors=colors, shapes=s, accent={"eye"})


def today_serpent():
    colors = dict(body="3f9b4b", light="5fbf5a", dark="25613b", eye="f7d14e", tongue="d9473d")
    s = [
        E("body", 14, 14, 62, 60),
        E("light", 21, 21, 55, 53),
        E("light", 28, 28, 48, 46, cut=True),
        P("dark", [(12, 18), (28, 10), (34, 24), (20, 30)]),
        E("dark", 1, 1, 30, 26),
        E("eye", 8, 8, 13, 13, flat=True), E("eye", 17, 8, 22, 13, flat=True),
        L("tongue", (4, 22), (1, 26), 1, flat=True), L("tongue", (1, 26), (0, 24), 1, flat=True),
    ]
    return dict(colors=colors, shapes=s, accent={"tongue", "eye"})


TODAY = {"sword_disciple": today_disciple, "rusty_jian": today_jian, "fire_pill": today_pill,
         "fireball_scroll": today_scroll, "command_flag": today_flag, "fang_wolf": today_wolf,
         "jade_serpent": today_serpent}


# MARK: Bold pixel mixed with the current look

GAME_OUTLINE = (27, 22, 38)  # the shared palette's outline color, k


def variants(palette):
    """Five mixes of Bold pixel and the current art, each drawn from the same shapes."""
    big = lambda sid: sid in ("sword_disciple", "fang_wolf", "jade_serpent")
    return [
        ("a. Bold, game colors",
         "Bold's chunky grid and hard shading, in the game's own palette",
         lambda c, sid: render_bold(c, bold_res(sid), sat=1.0, lift=1.0, palette=palette)),
        ("b. Bold at game size",
         "Bold's colors and outline at the game's sprite size (64 px art)",
         lambda c, sid: render_bold(c, 80, 2, detail=True)),
        ("c. Game look, bold outline",
         "The game's palette and soft shading at its size, with a thick black outline",
         lambda c, sid: render_bold(c, 80, 2, sat=1.0, lift=1.0, palette=palette, hl=0.18, shadow=0.25, detail=True)),
        ("d. Soft bold",
         "Halfway: a little chunkier than the game, colors pushed a little, the game's navy outline",
         lambda c, sid: render_bold(c, 64 if big(sid) else 52, sat=1.15, lift=1.03, hl=0.25, shadow=0.3,
                                    outline=GAME_OUTLINE, detail=True)),
        ("e. Chunky game",
         "Bold's chunky grid with the game's palette, soft shading and navy outline",
         lambda c, sid: render_bold(c, bold_res(sid), sat=1.0, lift=1.0, palette=palette, hl=0.2, shadow=0.25,
                                    outline=GAME_OUTLINE)),
        ("f. b with today's shapes",
         "Bold at the game's size, drawn with today's proportions (big head, closed eyes, upright jian)",
         lambda c, sid: render_bold(TODAY[sid](), 80, 2, detail=True)),
    ]


def write_variants(out, root, palette):
    """bold-variants.png: today's art, Bold pixel, then the five mixes."""
    cols = [("Now in the game", None), ("Bold pixel", lambda c, sid: render_bold(c, bold_res(sid)))]
    cols += [(t, f) for t, _, f in variants(palette)]
    gap, name_w = 12, 300
    sheet = Image.new("RGBA", (name_w + len(cols) * (CELL + gap) + gap,
                               LABEL + gap * 3 + len(SUBJECTS) * (CELL + gap) + gap), (12, 10, 18, 255))
    d = ImageDraw.Draw(sheet)
    f = font(26)
    for c, (title, _) in enumerate(cols):
        d.text((name_w + c * (CELL + gap) + 4, gap), title, fill=(230, 226, 240), font=f)
    for r, (sid, title, make, (path, frame)) in enumerate(SUBJECTS):
        y = LABEL + gap * 3 + r * (CELL + gap)
        d.text((gap, y + CELL // 2 - 14), title, fill=(230, 226, 240), font=f)
        char = make()
        for c, (_, draw) in enumerate(cols):
            if draw is None:
                card = current(root, path, frame)
            else:
                art = draw(char, sid).resize((CELL, CELL), Image.NEAREST)
                card = Image.alpha_composite(Image.new("RGBA", (CELL, CELL), NIGHT + (255,)), art)
            sheet.paste(card, (name_w + c * (CELL + gap), y))
    sheet.save(out / "bold-variants.png")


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
td img {{ width: 320px; height: 320px; image-rendering: pixelated; border-radius: 8px; display: block; }}
</style>
<h1>Art overhaul concepts (GDD 14y, M37)</h1>
<p>Pick one style for the overhaul. Pixel 256, Bold pixel and 3 are new drawings of the same shapes; 1, 2 and 4 keep the current drawings and change only their treatment.</p>
<table><tr><th></th>{head}</tr>{rows}</table>
<h2>F in play</h2>
<p>The bold style at its real pixel size, enlarged 4x: an arena, a Backpack on Tier tiles, and a shop offer on a talisman tag.</p>
<img src="bold-in-play.png" alt="Bold pixel style in play" style="width:600px;image-rendering:pixelated">
<h2>5. Lantern pixel</h2>
<p>From a gameplay frame of the reference: thin navy outline, muted cool colors, indigo shadows, a rim light on the silhouette, a few glowing accents.</p>
<img src="lantern.png" alt="Lantern pixel beside Bold pixel" style="width:100%;max-width:1736px">
<img src="lantern-in-play.png" alt="Lantern pixel style in play" style="width:600px;image-rendering:pixelated">
<h3>Today's Disciples, twice the detail</h3>
<img src="lantern-cast.png" alt="The four Sect Disciples today and redrawn" style="width:100%;max-width:1360px">
<img src="lantern-select.png" alt="Cultivator Select in Lantern pixel" style="width:480px;image-rendering:pixelated">
<h3>Enemy design options</h3>
<img src="lantern-enemies.png" alt="Three design options for each enemy" style="width:100%;max-width:1940px">
""")


# MARK: Lantern pixel

# Style-level direction from three frames of Overgeared Hero the developer gave on 2026-12-01 (a
# trailer thumbnail, a battle screenshot and the character collection). Every subject is drawn by
# hand (tools/lantern_cultivators.py, tools/lantern_art.py): full-color pixel art about 4.5 heads
# tall with quiet faces, three hand-placed tones per color with purple-shifted shadows, and dark
# line art round and inside the figure. Items are bright and hard-lit and fill their cells. The UI is chunky: a beveled purple slab for the arena, a
# checkerboard Backpack in a pale border, rounded stat pills, and a spotlight on the featured
# character with the rest dimmed in the dark. Nothing is copied from that game: the shapes are ours,
# and the dao touches (jade Spirit Stones, Tier-colored frames, Seal tags) are our own.

LANTERN_INK = (10, 9, 22)      # the outline: near-black navy
LANTERN_BG = (13, 12, 22)      # the card behind each drawing
def lantern_card(art):
    """A drawing on the dark card, cropped to its outline and enlarged by the largest whole number
    that fits."""
    if art.size[0] > CELL // 2:
        art = art.crop(art.getbbox())
    k = max(1, min(CELL // art.size[0], CELL // art.size[1]))
    art = art.resize((art.size[0] * k, art.size[1] * k), Image.NEAREST)
    card = Image.new("RGBA", (CELL, CELL), LANTERN_BG + (255,))
    card.alpha_composite(art, ((CELL - art.size[0]) // 2, (CELL - art.size[1]) // 2))
    return card


def lantern_art(sid):
    """The hand-drawn Lantern pixel version of a subject (tools/lantern_cultivators.py and
    tools/lantern_art.py)."""
    import lantern_art as la
    import lantern_cultivators as lc
    return lc.sword_disciple() if sid == "sword_disciple" else la.SUBJECTS[sid]()


def write_lantern(out, root):
    """lantern.png: today's art, Bold pixel (the first take on the reference), then Lantern pixel."""
    cols = [("Now in the game", None), ("Bold pixel (F)", lambda c, sid: lantern_card(render_bold(c, bold_res(sid)))),
            ("Lantern pixel", lambda c, sid: lantern_card(lantern_art(sid)))]
    gap, name_w = 12, 300
    sheet = Image.new("RGBA", (name_w + len(cols) * (CELL + gap) + gap,
                               LABEL + gap * 3 + len(SUBJECTS) * (CELL + gap) + gap), (8, 7, 14, 255))
    d = ImageDraw.Draw(sheet)
    f = font(26)
    for c, (title, _) in enumerate(cols):
        d.text((name_w + c * (CELL + gap) + 4, gap), title, fill=(230, 226, 240), font=f)
    for r, (sid, title, make, (path, frame)) in enumerate(SUBJECTS):
        y = LABEL + gap * 3 + r * (CELL + gap)
        d.text((gap, y + CELL // 2 - 14), title, fill=(230, 226, 240), font=f)
        char = make()
        for c, (_, draw) in enumerate(cols):
            card = current(root, path, frame) if draw is None else draw(char, sid)
            sheet.paste(card, (name_w + c * (CELL + gap), y))
    sheet.save(out / "lantern.png")


PURPLE = (60, 52, 150)        # panels and the arena slab
PURPLE_RIM = (104, 96, 214)   # their lit bevel
PURPLE_DARK = (34, 28, 92)    # their front faces and pill backs


def pill(d, box, fill=PURPLE_DARK, rim=PURPLE_RIM):
    x0, y0, x1, y1 = box
    d.rounded_rectangle(box, radius=(y1 - y0) // 2, fill=fill, outline=LANTERN_INK)
    d.line((x0 + 4, y0 + 1, x1 - 4, y0 + 1), fill=rim, width=2)


def write_lantern_mock(out, chars=None):
    """The Round screen in Lantern pixel at its real pixel size, enlarged 2x: the Sword Disciple and
    a Fang Wolf on a beveled purple slab with health and stat pills, a checkerboard Backpack with the
    hand-drawn Items in their footprints (64 pixels to a cell), and three shop offers priced in
    Spirit Stones, one Sealed."""
    import lantern_art as la
    import lantern_cultivators as lc
    from concept_art import mix
    W, H = 480, 800
    img = Image.new("RGBA", (W, H), (14, 12, 24, 255))
    d = ImageDraw.Draw(img)
    gold, jade, red, white = (242, 193, 78), (110, 214, 170), (222, 56, 72), (246, 244, 255)
    # Header pill: Round and Region.
    pill(d, (8, 8, 330, 36))
    blocky_text(img, (169, 12), "Round 7  Bamboo Sea", 2, white)
    d = ImageDraw.Draw(img)
    # Arena slab: a lit top face with an inset line, a darker front face.
    d.polygon([(30, 150), (450, 150), (468, 200), (12, 200)], fill=PURPLE, outline=LANTERN_INK)
    d.line((31, 151, 449, 151), fill=PURPLE_RIM, width=2)
    d.rectangle((44, 158, 436, 192), outline=mix(PURPLE, PURPLE_RIM, 0.5), width=2)
    d.polygon([(12, 200), (468, 200), (468, 216), (12, 216)], fill=PURPLE_DARK, outline=LANTERN_INK)
    img.alpha_composite(lc.sword_disciple(), (24, 36))
    img.alpha_composite(la.fang_wolf(), (296, 44))
    d.arc((256, 70, 336, 170), 200, 300, fill=white, width=4)
    blocky_text(img, (330, 62), "-12", 3, gold)
    d = ImageDraw.Draw(img)
    # Health bars with a heart, and two stat pills.
    for x, frac, num in ((20, 0.9, "77"), (262, 0.55, "33")):
        d.rectangle((x + 20, 224, x + 160, 238), fill=LANTERN_INK)
        d.rectangle((x + 22, 226, x + 22 + int(136 * frac), 236), fill=red)
        d.polygon([(x, 228), (x + 4, 223), (x + 8, 227), (x + 12, 223), (x + 16, 228), (x + 8, 238)], fill=red,
                  outline=LANTERN_INK)
        blocky_text(img, (x + 184, 222), num, 2, white)
        d = ImageDraw.Draw(img)
    pill(d, (20, 248, 130, 274))
    blocky_text(img, (75, 252), "Qi 12", 2, (150, 210, 255))
    pill(d, (140, 248, 250, 274))
    blocky_text(img, (195, 252), "Def 3", 2, (200, 200, 220))
    d = ImageDraw.Draw(img)
    # Backpack: a purple panel with a Spirit Stones tab, a pale border and a checkerboard grid.
    ox, oy, cs = 40, 330, 80
    d.rectangle((ox - 16, oy - 40, ox + 5 * cs + 16, oy + 3 * cs + 14), fill=PURPLE_DARK, outline=LANTERN_INK)
    d.line((ox - 15, oy - 39, ox + 5 * cs + 15, oy - 39), fill=PURPLE, width=2)
    d.polygon([(ox + 8, oy - 20), (ox + 16, oy - 28), (ox + 24, oy - 20), (ox + 16, oy - 12)], fill=jade,
              outline=LANTERN_INK)
    blocky_text(img, (ox + 50, oy - 32), "14", 2, white)
    d = ImageDraw.Draw(img)
    d.rectangle((ox - 2, oy - 2, ox + 5 * cs + 1, oy + 3 * cs + 1), outline=(226, 222, 240), width=2)
    for r in range(3):
        for c in range(5):
            shade = (8, 8, 14) if (r + c) % 2 == 0 else (40, 40, 50)
            d.rectangle((ox + c * cs, oy + r * cs, ox + c * cs + cs - 1, oy + r * cs + cs - 1), fill=shade)
    art = {sid: f() for sid, f in la.SUBJECTS.items()}
    layout = [("rusty_jian", 1, 0, 0, 2), ("fire_pill", 2, 1, 0, 1), ("fireball_scroll", 3, 2, 0, 1),
              ("command_flag", 4, 3, 0, 1), ("fire_pill", 2, 2, 1, 1), ("fireball_scroll", 5, 4, 2, 1)]
    for sid, tier, c, r, h in layout:
        x, y = ox + c * cs, oy + r * cs
        d.rectangle((x + 2, y + 2, x + cs - 3, y + cs * h - 3), outline=TIER[tier], width=2)
        img.alpha_composite(art[sid], (x, y))
    # Shop: three offers on purple cards with a Tier-colored top edge and a Spirit Stone price.
    for n, (sid, tier, price, sealed) in enumerate((("command_flag", 4, 6, False), ("fire_pill", 2, 3, True),
                                                    ("fireball_scroll", 3, 5, False))):
        x, y = 24 + n * 148, 610
        d.rectangle((x, y, x + 136, y + 160), fill=PURPLE_DARK, outline=LANTERN_INK)
        d.rectangle((x + 2, y + 2, x + 134, y + 7), fill=TIER[tier])
        d.rectangle((x + 24, y + 16, x + 112, y + 104), fill=(14, 12, 24))
        img.alpha_composite(art[sid], (x + 28, y + 20))
        d = ImageDraw.Draw(img)
        if sealed:
            d.rectangle((x + 100, y - 8, x + 130, y + 34), fill=(214, 196, 150), outline=LANTERN_INK, width=2)
            for yy in (y + 4, y + 14, y + 24):
                d.line((x + 106, yy, x + 124, yy), fill=red, width=2)
        pill(d, (x + 20, y + 116, x + 116, y + 148), fill=(20, 18, 40))
        d.polygon([(x + 36, y + 132), (x + 44, y + 124), (x + 52, y + 132), (x + 44, y + 140)], fill=jade,
                  outline=LANTERN_INK)
        blocky_text(img, (x + 80, y + 120), str(price), 2, white)
        d = ImageDraw.Draw(img)
    img.resize((W * 2, H * 2), Image.NEAREST).save(out / "lantern-in-play.png")


def blocky_text(img, xy, text, scale, fill, outline=LANTERN_INK):
    """Big blocky letters: the bitmap font drawn without smoothing, then enlarged whole pixels."""
    f = ImageFont.load_default()
    w = int(ImageDraw.Draw(img).textlength(text, font=f)) * 2 + 16
    t = Image.new("RGBA", (w, 14), (0, 0, 0, 0))
    td = ImageDraw.Draw(t)
    td.fontmode = "1"
    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1), (1, 1)):
        td.text((2 + dx, 1 + dy), text, fill=outline, font=f)
    td.text((2, 1), text, fill=fill, font=f)
    t = t.crop(t.getbbox())
    t = t.resize((t.size[0] * scale, t.size[1] * scale), Image.NEAREST)
    img.alpha_composite(t, (xy[0] - t.size[0] // 2, xy[1]))


def write_lantern_select(out, chars):
    """Cultivator Select in Lantern pixel at its real pixel size, enlarged 2x: the picked Disciple
    under a stepped spotlight, the other Disciples dimmed in the dark, a locked Cultivator as a
    silhouette with its price, their name and Innate, and a chunky Begin Run button."""
    import lantern_cultivators as lc
    W, H = 320, 560
    img = Image.new("RGBA", (W, H), (10, 9, 18, 255))
    # A stepped spotlight cone from the top and a pool of light on the floor.
    light = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(light)
    for step in range(0, 330, 10):
        half = 26 + step * 0.26
        ld.rectangle((160 - half, step, 160 + half, step + 10), fill=(255, 244, 196, 54))
    ld.ellipse((80, 316, 240, 350), fill=(255, 246, 210, 140))
    ld.ellipse((98, 322, 222, 344), fill=(255, 250, 228, 190))
    img.alpha_composite(light)
    d = ImageDraw.Draw(img)
    # The cast in the dark: drawn full color, then dimmed.
    art = {sid: draw() for sid, _, _, draw in lc.DISCIPLES}

    def dimmed(im, amount):
        veil = Image.new("RGBA", im.size, (10, 9, 18, 0))
        veil.putalpha(im.getchannel("A").point(lambda v: int(v * amount)))
        return Image.alpha_composite(im, veil)

    img.alpha_composite(dimmed(art["alchemy_disciple"], 0.5), (-34, 0))
    img.alpha_composite(dimmed(art["mage_disciple"], 0.5), (194, 0))
    img.alpha_composite(dimmed(art["formation_disciple"], 0.55), (-44, 168))
    # A locked Cultivator: the same drawing as a flat silhouette, with its Insight price.
    locked = art["sword_disciple"].transpose(Image.FLIP_LEFT_RIGHT)
    sil = Image.new("RGBA", locked.size, (30, 26, 52, 0))
    sil.putalpha(locked.getchannel("A"))
    img.alpha_composite(sil, (204, 168))
    blocky_text(img, (282, 226), "?", 4, (150, 140, 200))
    pixel_text(d, (250, 300), "80 Insight", (180, 170, 230), LANTERN_INK)
    # The picked Cultivator in full light.
    img.alpha_composite(art["sword_disciple"], (80, 180))
    # Name and Innate.
    blocky_text(img, (160, 356), "Sword Disciple", 3, (246, 244, 255))
    d.rounded_rectangle((40, 404, 280, 422), radius=9, fill=PURPLE_DARK, outline=LANTERN_INK)
    d.line((48, 405, 272, 405), fill=PURPLE_RIM)
    pixel_text(d, (58, 407), "Sword Heart Seed: Weapons fire 5% faster", (242, 193, 78), LANTERN_INK)
    # Begin Run: a blue panel with a white frame, a diamond pattern and blocky white letters.
    bx0, by0, bx1, by1 = 16, 460, 304, 536
    d.rectangle((bx0, by0, bx1, by1), fill=(240, 240, 250), outline=LANTERN_INK)
    d.rectangle((bx0 + 5, by0 + 5, bx1 - 5, by1 - 5), fill=(36, 70, 170), outline=LANTERN_INK)
    for y in range(by0 + 10, by1 - 6, 10):
        for x in range(bx0 + 12 + (y // 10 % 2) * 5, bx1 - 8, 10):
            d.polygon([(x, y - 3), (x + 3, y), (x, y + 3), (x - 3, y)], fill=(48, 88, 196))
    d.line((bx0 + 6, by0 + 6, bx1 - 6, by0 + 6), fill=(90, 140, 240), width=2)
    blocky_text(img, (160, by0 + 14), "BEGIN RUN", 4, (250, 250, 255))
    pixel_text(d, (8, 546), "Stand-ins: other Sects' Disciples",
               (120, 116, 150), LANTERN_INK)
    img.resize((W * 2, H * 2), Image.NEAREST).save(out / "lantern-select.png")


def write_lantern_cast(out, root):
    """lantern-cast.png: each Sect Disciple as drawn today (enlarged 4x), then redrawn at twice the
    detail with the reference's expressiveness (tools/lantern_cultivators.py, enlarged 2x)."""
    import lantern_cultivators as lc
    gap, top = 16, 44
    W = gap + len(lc.DISCIPLES) * (CELL + gap)
    sheet = Image.new("RGBA", (W, top + 2 * (CELL + gap) + 30), (8, 7, 14, 255))
    d = ImageDraw.Draw(sheet)
    f = font(24)
    for c, (sid, title, sprite, draw) in enumerate(lc.DISCIPLES):
        x = gap + c * (CELL + gap)
        d.text((x + 4, 10), title, fill=(230, 226, 240), font=f)
        sheet.paste(current(root, "characters/" + sprite, 80), (x, top))
        art = draw()
        art.save(out / f"lantern-{sid}.png")
        card = Image.new("RGBA", (CELL, CELL), LANTERN_BG + (255,))
        card.alpha_composite(art.resize((CELL, CELL), Image.NEAREST))
        sheet.paste(card, (x, top + CELL + gap))
    d.text((gap, top + 2 * (CELL + gap)), "Top: in the game today.  Bottom: Lantern pixel, twice the detail.",
           fill=(160, 156, 180), font=font(20))
    sheet.save(out / "lantern-cast.png")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else ".")
