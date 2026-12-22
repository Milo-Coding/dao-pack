# Sprite manager

The rules for every sprite in Dao Pack: which ones must exist, what size they are, and what the app shows when one is missing. Terms follow [`CONTEXT.md`](../CONTEXT.md); design decisions are in [GDD 12 and 14i](GDD.md).

**From M24 (ADR 0007), the app draws the higher resolution sheets in `Content/sheets/`**, made from these sprites by `tools/make_sheets.py` (Items and effects at 32 pixels per cell, characters at 64x64, Bosses at 96x96, 4 frames per Pose). It also measures where each character stands in its frame, for the arena. Run it after `tools/make_sprites.py`; the 16-pixel sprites below stay the drawings and the fallback. From M27b, a character listed in `tools/native_art.py` (from M29a, all four Cultivators) is drawn there at full size instead, and its 16-pixel sprite is only the fallback.

**From M38a (ADR 0011), the art overhaul replaces sheets one subject at a time with Lantern pixel art from `tools/lantern_poses.py`:** characters on a 160x160 frame (Bosses 240x240), drawn at 4/5 of the frame like every sheet, and Items at 64 pixels per cell. Every Item sheet is now 64 pixels per cell, and from M38o every Item is a Lantern drawing (the shared Items are in `tools/lantern_shared.py`). The effect, status, badge and Seal sprites are still the 32-pixel drawing doubled. Lantern enemies are drawn facing left and mirrored into the sheet, so the data still faces right.

Sprites are data in `Content/sprites.json`: rows of characters keyed into one shared palette (`.` is transparent), drawn by `tools/make_sprites.py`. Adding or redrawing a sprite never needs a code change. The file has a `version` (2): `sprites` holds Items, and `characters` holds each Cultivator's and enemy's Poses as Pose name, then a list of frames.

> Status: built in **M10** (GDD 14i). `cast` is not drawn for any character yet and falls back to `attack`.

## 1. Characters and their Poses

A character is a **Cultivator** (one per Path), an **enemy** or a **Boss**. Each needs at least one valid sprite for every Pose below. A content test fails if any is missing.

| Pose | When it shows | Cultivator | Enemy and Boss | Fallback if missing |
|---|---|---|---|---|
| `idle_shop` | Round screen, shop and arranging | required | not used | `idle` |
| `idle` | Battle, nothing happening | required | required | none (must exist) |
| `attack` | An Item fires a damaging effect, or the enemy attacks | required | required | `idle` with the lunge motion |
| `cast` | A heal, shield or other non-damage effect | optional | optional | `attack` |
| `hit` | Took damage this moment | required | required | `idle` with shake and tint |
| `afflicted` | Has a harmful Status (for example burn) | required | required | `idle` |
| `slain` | Reached 0 health | required | required | `idle` turned on its side |
| `victory` | The other side was beaten | required | required (shown when the player loses) | `idle` |

- Fallbacks exist so the app never crashes or shows a blank, but the **content test treats a required Pose as missing even if a fallback would cover it**.
- A Pose may have more than one frame (for a short loop). One frame is enough to pass.
- **Afflicted is generic.** There is one `afflicted` Pose per character. Which Status it is comes from a shared **Status overlay** drawn on top (section 3), so a new Status needs one overlay, not a new sprite for every character.
- Enemies face right in the data. The battle arena mirrors them to face the Cultivator.

### Body Types

Each character has a **Body Type** (`figure`, `beast`, `brute`, `demon`, `spirit`, `cloud`, `serpent`, `mirror`; the full list is in GDD 14i). Characters of one Body Type get their Poses from the same transforms of their `idle` sprite, so adding a character of an existing Body Type means drawing only its `idle`. A character may **override** one Pose with its own drawing when the shared transform does not suit it. The Body Type is set in `tools/make_sprites.py` and shown in `docs/sprite-status.md`.

### Size

Characters are **16x16** pixels. Bosses may be **32x32** later; in M10 they stay 16x16 and are drawn larger in the arena. Every frame of one character has the same size.

### Precedence

When several Poses apply at once: `slain` > `victory` > `hit` > `attack`/`cast` > `afflicted` > `idle`. `hit` and `attack` last a moment (about 0.25 s at 1x) and then fall back to `afflicted` or `idle`.

## 2. Item sprites

- One sprite per Item, sized to its **footprint at 16 pixels per cell**:

| Footprint | Sprite size | Notes |
|---|---|---|
| 1x1 | 16x16 | |
| 1x2 | 16x32 | for example Rusty Jian, drawn vertically |
| 2x1 | 32x16 | |
| 2x2 | 32x32 | |
| L (3 cells) | 32x32 | the missing corner is fully transparent |

- The sprite is drawn in the Item's **unrotated** footprint. A rotated Item shows the same art turned 90 degrees; there is no art per rotation.
- Pixels outside the footprint's cells must be transparent (checked by a content test).
- Tier is shown by the frame and stars, not by separate art.
- Every Item, evolved Items included, needs a sprite. Missing one falls back to the Element and Type symbols.

## 3. Shared effect sprites

Drawn over a character or an Item, never owned by one. All 16x16.

| Group | Sprites | Used for |
|---|---|---|
| Status overlay | `status_burn` (and one per future Status) | Drawn over a character in the `afflicted` Pose |
| Status badge | `badge_burn`, `badge_shield`, `badge_armor` | The Status row under a health bar, with the stack count |
| Effect | `fx_damage` (slash), `fx_burn` (flame), `fx_heal` (sparkle), `fx_shield`, `fx_damage_all`, `fx_trigger` | Played over an Item when it fires, one per effect kind |
| Seal | `ui_seal` (a paper talisman) | Drawn on a Sealed shop offer (GDD 14j) |

Adding a Status means adding its `status_` overlay and `badge_` sprite. Adding an effect kind means adding its `fx_` sprite. The content test checks both.

## 4. App icon

- Drawn as data like every other sprite, at **32x32** with the shared palette, and scaled up with hard pixel edges to a **1024x1024 PNG** by `tools/make_sprites.py`.
- **Fully opaque:** iOS fills transparent icon pixels with black, so the icon has its own background color.
- Must still read at the smallest home-screen size (about 60 pixels), so keep it to one bold silhouette.
- **Subject:** a spirit pouch with a jian (handle up) and a staff (crystal up) sticking out of it and Spirit Stones spilling from its mouth (GDD 14k; replaced the M10 Backpack-and-jian icon).
- Keep anything important out of the corners: iOS rounds them off (about 7 pixels at 32x32).
- The icon is not in `sprites.json`, since the app never draws it. `tools/make_sprites.py` writes it straight to `App/Assets.xcassets/AppIcon.appiconset/icon-1024.png`.

## 5. Checklist

`tools/make_sprites.py` writes `docs/sprite-status.md`: a table with one row per character and one column per Pose, plus the Item and effect sprites, marking each present, fallback or missing. It is generated; do not edit it by hand.

## 6. Adding a character

1. Add the enemy, Boss or Path to its content file.
2. Draw its sprite for every required Pose in `tools/make_sprites.py` and run it.
3. Check `docs/sprite-status.md`, then run the tests. The content test names any missing Pose.
