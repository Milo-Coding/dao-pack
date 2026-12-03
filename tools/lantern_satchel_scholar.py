"""The Satchel Scholar, the fifth Mage Cultivator (GDD 14y), in the Lantern pixel style of
tools/lantern_mage.py. tools/make_sheets.py draws the game's sheet from SUBJECTS here.

The look: short dark hair with curtain bangs parted in the middle, clear six-sided glasses, a
gold earring, a sage-green short robe over a white collar, dark maroon trousers and green cloth
shoes with three white stripes. A tan satchel hangs across the body on a brown strap, with a snail
patch and a red mushroom patch, a cream charm on the clip and scrolls poking out of the top. A
little snail familiar rides on the satchel, and glowing mushroom spores float near.

In battle the Scholar pulls a Scroll out of the satchel and throws it open, with paper talismans
and spores flying.

Contact sheets and the game-format sheet (satchel-scholar-sheet.png):  python3 tools/lantern_satchel_scholar.py docs/concept-art/satchel-scholar
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

import lantern_poses as lp
from lantern_art import sparkle
from lantern_cultivators import OUTLINE, SKIN, Pen, blush, small_eye, tones
from lantern_mage import GLINT, INK, paper_tag
from lantern_poses import RED, XPen, arm_of, body, closed_eyes, figure, hop, place_head, shift, with_, xf

# robe, hem, inner (the white collar), sash (a thin brown belt), trousers, shoes
SATCHEL = ("9db56e", "c9d9a6", "f6f1e6", "86a05a", "4a2228", "8cc37f")
HAIR = "2e2422"


# MARK: Head (face centered on 80, 30; neck at 80, 46)

def glasses(p):
    """Clear six-sided frames with a pale lens tint and a thin bridge."""
    frame = (196, 198, 206)
    for cx in (74, 86):
        pts = [(cx - 5, 30), (cx - 3, 28), (cx + 3, 28), (cx + 5, 30), (cx + 5, 35), (cx + 3, 37), (cx - 3, 37), (cx - 5, 35)]
        p.line(pts + [pts[0]], frame)
    p.line([(79, 30), (81, 30)], frame)
    p.line([(69, 30), (66, 29)], frame)
    p.line([(91, 30), (94, 29)], frame)
    p.line([(70, 30), (71, 29)], GLINT)
    p.line([(82, 30), (83, 29)], GLINT)


def satchel_head(p, smile=True):
    """Short dark hair just past the ears with curtain bangs that part in the middle and flip out at the ends, a
    gold earring, glasses and an open, friendly smile."""
    k, h, gold = tones(SKIN), tones(HAIR), tones("f2c94c")
    # Back of the hair, falling past the jaw and flicking out.
    p.poly([(62, 20), (98, 20), (99, 34), (102, 40), (95, 39), (93, 32), (67, 32), (65, 39), (58, 40), (61, 34)],
           h["shadow"], h["line"])
    p.ell((66, 14, 94, 46), k["base"], k["line"])
    p.poly([(91, 34), (93, 37), (91, 42), (87, 44)], k["shadow"])
    # Crown of the head.
    p.poly([(64, 22), (68, 13), (80, 9), (92, 13), (96, 22), (88, 16), (80, 15), (72, 16)], h["base"], h["line"])
    # Curtain bangs: two sweeps from a middle part, down over the temples.
    p.poly([(80, 12), (70, 13), (63, 22), (62, 31), (64, 37), (68, 31), (70, 26), (76, 20), (80, 17)],
           h["base"], h["line"])
    p.poly([(80, 12), (90, 13), (97, 22), (98, 31), (96, 37), (92, 31), (90, 26), (84, 20), (80, 17)],
           h["base"], h["line"])
    p.line([(80, 12), (80, 17)], h["line"])
    for pts in (((76, 14), (69, 20), (66, 30)), ((84, 14), (91, 20), (94, 30)), ((72, 12), (78, 11))):
        p.line(list(pts), h["light"])
    # A gold hoop at the ear, peeking past the hair.
    p.d.ellipse((64, 40, 68, 44), outline=gold["base"] + (255,))
    p.px(65, 41, gold["light"])
    # Eyebrows: short, slightly arched, above the frames.
    p.line([(71, 26), (73, 25), (77, 25)], h["line"], 2)
    p.line([(83, 25), (87, 25), (89, 26)], h["line"], 2)
    small_eye(p, 74, 33, (60, 40, 30))
    small_eye(p, 86, 33, (60, 40, 30))
    glasses(p)
    if smile:
        p.poly([(77, 39), (83, 39), (82, 42), (78, 42)], (120, 50, 50), OUTLINE)
        p.line([(78, 39), (82, 39)], (250, 246, 240))
    else:
        p.line([(78, 40), (80, 41), (82, 40)], (150, 70, 70))
    blush(p, 36)


def satchel_head_plain(p):
    satchel_head(p, smile=False)


def satchel_eyes_closed(happy=False):
    """closed_eyes paints over the eyes, so the glasses go back on top."""
    base = closed_eyes(satchel_head if happy else satchel_head_plain, happy)

    def draw(p):
        base(p)
        glasses(p)
    return draw


# MARK: Satchel, snail and spores

def strap(p, q):
    """The satchel's brown strap, from the far shoulder across the chest to the near hip."""
    (slx, sly), _ = q["shoulders"]
    _, (wrx, wry) = q["waist"]
    t = tones("6b4226")
    p.line([(slx + 2, sly + 1), (wrx + 2, wry - 2)], t["line"], 5)
    p.line([(slx + 2, sly + 1), (wrx + 2, wry - 2)], t["base"], 3)
    p.line([(slx + 3, sly + 2), (slx + 10, sly + 12)], t["light"])


def snail(p, x, y, s=1):
    """A small snail familiar sitting at (x, y), facing `s` (+1 right)."""
    shell, flesh = tones("a0703e"), tones("e8d3a8")
    p.poly([(x - 8 * s, y + 5), (x + 9 * s, y + 5), (x + 11 * s, y + 1), (x + 9 * s, y - 1), (x - 6 * s, y + 1)],
           flesh["base"], flesh["line"])
    p.line([(x + 9 * s, y - 1), (x + 11 * s, y - 6)], flesh["line"])
    p.line([(x + 10 * s, y), (x + 14 * s, y - 5)], flesh["line"])
    p.px(x + 11 * s, y - 7, OUTLINE)
    p.px(x + 14 * s, y - 6, OUTLINE)
    p.ell((x - 7, y - 9, x + 5, y + 3), shell["base"], shell["line"])
    p.d.arc((x - 5, y - 7, x + 3, y + 1), 0, 300, fill=shell["shadow"] + (255,), width=1)
    p.ell((x - 3, y - 5, x + 1, y - 1), shell["light"])


def satchel(p, x, y, scrolls=True, with_snail=True):
    """A tan satchel with its top-left corner at (x, y): a pocket flap, a snail patch, a red
    mushroom patch, a cream charm on the clip and two Scroll ends poking out."""
    bag, flap, paper, wood = tones("c98a4e"), tones("d9a066"), tones("f3e8cf"), tones("9c6b3b")
    if scrolls:
        for dx, h in ((5, 9), (12, 6)):
            p.poly([(x + dx, y - h), (x + dx + 5, y - h), (x + dx + 5, y + 2), (x + dx, y + 2)], paper["base"], paper["line"])
            p.poly([(x + dx - 1, y - h - 2), (x + dx + 6, y - h - 2), (x + dx + 6, y - h + 1), (x + dx - 1, y - h + 1)],
                   wood["base"], wood["line"])
    p.poly([(x, y), (x + 24, y), (x + 25, y + 22), (x - 1, y + 22)], bag["base"], bag["line"])
    p.poly([(x + 18, y), (x + 24, y), (x + 25, y + 22), (x + 19, y + 22)], bag["shadow"])
    p.poly([(x + 2, y + 3), (x + 18, y + 3), (x + 18, y + 12), (x + 2, y + 12)], flap["base"], bag["line"])
    p.line([(x + 3, y + 4), (x + 17, y + 4)], flap["light"])
    # Snail patch on the flap.
    p.ell((x + 9, y + 5, x + 15, y + 11), tones("a0703e")["base"], tones("6b4226")["line"])
    p.px(x + 12, y + 8, tones("e8d3a8")["base"])
    p.line([(x + 5, y + 10), (x + 9, y + 10)], tones("e8d3a8")["base"])
    # Red mushroom patch below.
    cap = tones("d9473d")
    p.poly([(x + 3, y + 17), (x + 6, y + 14), (x + 10, y + 17)], cap["base"], cap["line"])
    p.px(x + 6, y + 15, (255, 255, 255))
    p.line([(x + 6, y + 18), (x + 6, y + 20)], (240, 232, 214))
    # The charm on the clip.
    p.ell((x - 4, y - 2, x + 1, y + 4), tones("f1ead2")["base"], tones("f1ead2")["line"])
    p.ell((x - 3, y + 4, x + 1, y + 8), tones("f1ead2")["base"], tones("f1ead2")["line"])
    if with_snail:
        snail(p, x + 18, y - 4)


def spore(p, x, y, r=2):
    """A glowing mushroom spore: a soft halo and a bright core."""
    t = tones("cdeeaa")
    p.ell((x - r - 1, y - r - 1, x + r + 1, y + r + 1), t["shadow"])
    p.ell((x - r, y - r, x + r, y + r), t["light"])
    p.px(x - 1, y - 1, GLINT)


def open_scroll(p, x, y, angle=0, glow=False):
    """A short Scroll thrown open in the air, its top rod at (x, y)."""
    paper, wood, gold = tones("f3e8cf"), tones("9c6b3b"), tones("f7d14e")
    if glow:
        for sx, sy in ((x - 6, y - 4), (x + 26, y + 30)):
            sparkle(p, sx, sy, (230, 250, 210), 2)
    t = XPen(p, xf((0, 0), angle, (x, y)))
    t.poly([(0, 0), (20, 0), (20, 26), (0, 26)], paper["base"], paper["line"])
    t.poly([(15, 0), (20, 0), (20, 26), (15, 26)], paper["shadow"])
    t.line([(7, 5), (7, 13)], RED, 2)
    t.line([(4, 8), (11, 7)], RED)
    t.line([(13, 6), (13, 18)], INK)
    for y0 in (-3, 24):
        t.poly([(-4, y0), (24, y0), (24, y0 + 5), (-4, y0 + 5)], wood["base"], wood["line"])
        t.ell((-7, y0 - 1, -2, y0 + 6), gold["base"], gold["line"])


def shoe_stripes(p, leg):
    """Three white stripes on the side of a green shoe."""
    _, _, (ax, ay), toe = leg
    for i in range(3):
        x = ax - 2 + i * 3 if toe > 0 else ax + 2 - i * 3
        p.line([(x, ay + 1), (x + toe, ay + 4)], (246, 242, 232))


# MARK: Drawing

def satchel_draw(q):
    p = Pen()
    if "ground_satchel" in q:
        satchel(p, *q["ground_satchel"], with_snail=False)
    figure(p, body(q), *SATCHEL)
    for k in ("back_leg", "front_leg"):
        if q.get(k):
            shoe_stripes(p, q[k])
    arm_of(p, q["back"], SATCHEL[0], -1, cuff=11)
    place_head(p, body(q), q.get("head", satchel_head))
    if "satchel" in q:
        strap(p, q)
        satchel(p, *q["satchel"], with_snail=q.get("snail_on_bag", True))
    if "snail" in q:
        snail(p, *q["snail"])
    arm_of(p, q["front"], SATCHEL[0], 1, cuff=11)
    if "scroll" in q:
        open_scroll(p, *q["scroll"], glow=q.get("glow", False))
    for x, y, a in q.get("tags", []):
        paper_tag(p, x, y, a)
    for x, y, r in q.get("spores", []):
        spore(p, x, y, r)
    for sx, sy in q.get("sparkles", []):
        sparkle(p, sx, sy, (230, 250, 210), 2)
    return p.finish()


LEGS = dict(back_leg=((75, 92), (70, 118), (68, 142), -1), front_leg=((87, 92), (92, 118), (94, 142), 1),
            panel_l=((70, 90), (80, 90), (72, 104), (64, 106)), panel_r=((82, 90), (92, 90), (98, 102), (90, 106)),
            tails=None, ribbon=-1)
SPORES = [(34, 50, 2), (128, 30, 2), (40, 84, 1), (136, 70, 1)]
IDLE = dict(LEGS, shoulders=((66, 54), (94, 54)), waist=((68, 90), (92, 90)), neck=(80, 50), tilt=-2,
            back=((66, 58), (62, 76), (68, 90), False), front=((94, 58), (100, 76), (96, 88), False),
            satchel=(84, 82), spores=SPORES)
ATTACK = with_(IDLE, tilt=-6, shoulders=((68, 54), (96, 54)), neck=(83, 50),
               back_leg=((75, 92), (66, 118), (60, 142), -1), front_leg=((87, 92), (98, 118), (106, 142), 1),
               back=((68, 58), (62, 74), (72, 84), False), front=((96, 58), (110, 56), (122, 50), True),
               scroll=(120, 30, -10), glow=True, snail_on_bag=False, snail=(110, 76),
               tags=[(136, 22, -60), (134, 64, -80)], spores=[(136, 46, 2), (146, 36, 1), (130, 72, 2)])
SLAIN = dict(lp.SWORD_SLAIN, head=satchel_eyes_closed(), ground_satchel=(124, 124),
             back=((76, 86), (72, 102), (80, 116), False), front=((98, 88), (108, 100), (112, 112), False),
             snail=(24, 140), spores=[(40, 120, 1), (140, 100, 1)])
for k in ("blade", "glint", "tails"):
    SLAIN.pop(k, None)
SLAIN["tails"] = None
SLAIN["panel_l"] = ((74, 114), (84, 114), (76, 128), (68, 130))
SLAIN["panel_r"] = ((86, 114), (95, 114), (102, 126), (94, 130))
VICTORY = with_(IDLE, tilt=4, back=((66, 58), (56, 42), (54, 28), False), front=((94, 58), (106, 42), (110, 26), True),
                head=satchel_eyes_closed(happy=True), scroll=(100, 12, 0), glow=True,
                tags=[(28, 30, -20), (142, 40, 20)], sparkles=[(30, 70), (140, 88)], spores=SPORES)


def satchel_poses():
    idle = [satchel_draw(with_(shift(IDLE, lp.UPPER, 0, d), satchel=(84, 82 + d),
                                spores=[(x, y + (b if i % 2 else -b), r) for i, (x, y, r) in enumerate(SPORES)]))
            for d, b in ((0, 0), (1, 2), (2, 3), (1, 2))]
    attack = [satchel_draw(with_(lp.reach(ATTACK, "front", dx, -dx // 2), scroll=(120 + dx, 30 - dx // 2, -10),
                                  tags=[(x + dx * 2, y, a) for x, y, a in ATTACK["tags"]],
                                  spores=[(x + dx * 2, y - dx, r) for x, y, r in ATTACK["spores"]]))
              for dx in (0, 2, 4, 2)]
    slain = [satchel_draw(shift(SLAIN, ["shoulders", "neck", "back", "front"], 0, d)) for d in (0, 0, 1, 1)]
    victory = [hop(satchel_draw(with_(VICTORY, scroll=(100, 12 - (k % 2) * 2, 0),
                                       tags=[(x, y - (k % 2) * 3, a + k * 8) for x, y, a in VICTORY["tags"]])), -d)
               for k, d in enumerate((0, 2, 3, 2))]
    return idle, attack, slain, victory


def hero_card(frames, out):
    """A large single card: the idle frame at 4x beside attack and victory at 2x, with notes."""
    bg, panel, text, dim = lp.BG, lp.PANEL, lp.TEXT, lp.DIM
    W, H = 1240, 760
    img = Image.new("RGBA", (W, H), bg + (255,))
    d = ImageDraw.Draw(img)
    d.rectangle((20, 50, 20 + 660, 50 + 660), fill=panel + (255,))
    big = frames["idle"][0].resize((640, 640), Image.NEAREST)
    img.alpha_composite(big, (30, 60))
    for i, pose in enumerate(("attack", "victory")):
        x, y = 700, 50 + i * 340
        d.rectangle((x, y, x + 330, y + 330), fill=panel + (255,))
        img.alpha_composite(frames[pose][2].resize((320, 320), Image.NEAREST), (x + 5, y + 5))
        d.text((x + 8, y + 8), pose, fill=dim)
    d.text((20, 16), "Satchel Scholar: the fifth Mage Cultivator, Lantern pixel", fill=text)
    notes = [
        "Look", "- short dark curtain-bang hair", "- clear six-sided glasses", "- gold earring",
        "- sage-green short robe,", "  white collar", "- maroon trousers", "- green shoes, white stripes",
        "", "Props", "- tan satchel on a brown strap", "- snail and red mushroom patches", "- cream charm on the clip",
        "- Scrolls poking out the top", "- snail familiar on the satchel", "- glowing mushroom spores",
        "", "Battle", "- pulls a Scroll from the satchel", "  and throws it open",
    ]
    for i, line in enumerate(notes):
        d.text((1046, 56 + i * 16), line, fill=text if line in ("Look", "Props", "Battle") else dim)
    img.save(out)


def game_sheet(fr, out):
    """The sheet in the game's format (tools/make_sheets.py): a 160-pixel frame, 4 frames to a row,
    one row per Pose in name order, with idle_shop the same as idle."""
    frames = dict(fr, idle_shop=fr["idle"])
    names = sorted(frames)
    sheet = Image.new("RGBA", (160 * lp.FRAMES, 160 * len(names)), (0, 0, 0, 0))
    for row, pose in enumerate(names):
        for col, frame in enumerate(frames[pose]):
            sheet.paste(frame, (col * 160, row * 160))
    sheet.save(out)
    return names


SUBJECTS = [("skin_mage_satchel_scholar", "Satchel Scholar", 160, satchel_poses, -1)]


def main(out_dir):
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    fr = lp.poses(satchel_poses, -1)
    subject = (("skin_mage_satchel_scholar", "Satchel Scholar", 160, satchel_poses, -1), fr)
    lp.subject_sheet("Satchel Scholar", 160, fr).save(out / "satchel-scholar-poses.png")
    lp.animation([subject], out / "satchel-scholar-poses.gif")
    hero_card(fr, out / "satchel-scholar-card.png")
    names = game_sheet(fr, out / "satchel-scholar-sheet.png")
    print("game sheet rows:", ", ".join(names))
    print("wrote the Satchel Scholar concept to", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/concept-art/satchel-scholar")
