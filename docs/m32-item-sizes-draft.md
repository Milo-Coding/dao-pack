# M32 draft: Evolved Item sizes (for review)

Decided with the developer on 2026-11-29: **merging makes an Item bigger**, as in the reference game. This draft gives every Evolved Item a new shape for review before any JSON, sprite or code changes.

## Rules (agreed)

- Every Recipe result covers **more cells than its Vessel**, and never fewer than its Reagent.
- **Tier guide** for Evolved Items: T2 2 cells, T3 2–3, T4 3–4, T5 4–5, T6 6. Where the Vessel is already big, "bigger than the Vessel" wins and the result goes over its Tier's range (marked **over** below).
- Shapes can be lines, L, T, P or blocks, chosen to fit the Item's look. Base Items keep their sizes.
- Flags grow too. Patterns already count a multi-cell Flag from every cell it covers, and count it once in a Diagonal.
- Numbers are re-tuned afterwards so value per cell stays near each Tier's budget (Simulator).
- The result lands as today: on the Vessel's cells, growing into free cells (the Reagent's count), trying all rotations; else any free spot, else the Storage Ring, else the Recipe waits.

## Shapes

Drawn as placed with no rotation (■ = cell). Every shape can be rotated in the Backpack.

| 1×2 | 2×1 | 1×3 | 3×1 | L3 | 2×2 | L4 | T4 | P5 | 2×3 |
|---|---|---|---|---|---|---|---|---|---|
| `■`<br>`■` | `■■` | `■`<br>`■`<br>`■` | `■■■` | `■·`<br>`■■` | `■■`<br>`■■` | `■·`<br>`■·`<br>`■■` | `■■■`<br>`·■·` | `■■`<br>`■■`<br>`■·` | `■■`<br>`■■`<br>`■■` |
| 2 cells | 2 cells | 3 cells | 3 cells | 3 cells | 4 cells | 4 cells | 4 cells | 5 cells | 6 cells |

## Backpack: 6 columns × 7 rows (agreed)

```
row 0   $ $ $ $ $ $
row 1   1 $ $ $ $ 2
row 2   1 S S S S 2
row 3   1 S S S S 2
row 4   1 S S S S 2
row 5   1 $ $ $ $ 2
row 6   $ $ $ $ $ $
```
- **S**: 12 cells at the start of a Run (4 wide, 3 tall).
- **1 / 2**: Breakthrough 1 unlocks the left column, Breakthrough 2 the right (5 cells each).
- **$**: 20 cells bought in the shop, each touching an unlocked cell, at 4, 6, 8, … Spirit Stones **(tune)**. A **corner** can be bought only once its side's Breakthrough column is unlocked.
- Runs saved before M32 keep their 5×6 grid and old shapes until they end. No schema bump. Endless is unchanged.

## Sword

| Result | Tier | Now | New | Vessel → Reagent (new sizes) | Note |
|---|---|---|---|---|---|
| Honed Jian | T2 | 1×2 (2) | **1×3** (3) | Rusty Jian (2) → Whetstone (1) | **over** the T2 range; a longer blade |
| Twin Dragon Jian | T4 | L3 (3) | **2×2** (4) | Honed Jian (3) → Twin Hooks (3) | two blades side by side |
| Heaven-Splitting Sword | T6 | 2×2 (4) | **2×3** (6) | Twin Dragon Jian (4) → Sword Intent Scroll (2) | Tier 6 great sword |
| Phoenix Edge | T2 | 1×2 (2) | **L3** (3) | Flame Edge (2) → Fire Crow (1) | **over** the T2 range; blade with a wing |
| Vermilion Bird Blade | T4 | 1×2 (2) | **T4** (4) | Phoenix Edge (3) → Spirit Fox (2) | spread wings |
| Storm Saber | T2 | 1×2 (2) | **1×3** (3) | Thunder Saber (2) → Wind Slash Talisman (1) | **over** the T2 range; a longer blade |
| Thunderclap Saber | T3 | 1×2 (2) | **L4** (4) | Storm Saber (3) → Thunder Hawk (1) | **over** the T3 range; saber with a guard |
| Living Staff | T2 | L3 (3) | L3 (3) | Bamboo Staff (2) → Vine Charm (3) | **over** the T2 range; unchanged |
| Phantom Dagger | T2 | 1×1 (1) | **1×2** (2) | Flying Dagger (1) → Ghost Needle (1) | dagger pair |
| Thousand Phantom Blades | T3 | 1×2 (2) | **3×1** (3) | Phantom Dagger (2) → Phantom Dagger (2) | a fan of blades |
| Thousand Cuts Canon | T2 | 1×2 (2) | **1×3** (3) | Sword Scripture (2) → Hundred Cuts Manual (1) | **over** the T2 range; a thicker book |
| Tribulation Saber | T5 | 2×2 (4) | **P5** (5) | Thunderclap Saber (4) → Paralysis Needle (1) | heavy Tier 5 blade |
| Mountain Cleaver | T3 | 2×2 (4) | **P5** (5) | Heavy Broadsword (4) → Whetstone (1) | **over** the T3 range; bigger than its 2×2 Vessel |
| Frost-Iron Halberd | T3 | 2×1 (2) | **3×1** (3) | Iron Spear (2) → Glacier Spear (2) | a long pole arm |
| Jade Ward Blade | T2 | 1×2 (2) | **L3** (3) | Jade Guard Blade (2) → Jade Pendant (1) | **over** the T2 range; blade with a jade guard |

## Alchemy

| Result | Tier | Now | New | Vessel → Reagent (new sizes) | Note |
|---|---|---|---|---|---|
| Thunderfire Pill | T2 | 1×1 (1) | **2×1** (2) | Fire Pill (1) → Thunder Pellet (1) | two pills fused |
| Nine Heavens Thunder Pill | T4 | 1×1 (1) | **L3** (3) | Thunderfire Pill (2) → Cinnabar Pill (1) |  |
| Heaven-Fire Cauldron | T6 | 2×2 (4) | **2×3** (6) | Nine Heavens Thunder Pill (3) → Alchemy Furnace (4) | Tier 6 cauldron |
| Spirit Spring Pill | T2 | 1×2 (2) | 1×2 (2) | Qi Condensing Pill (1) → Herb Basket (2) | unchanged |
| Rebirth Elixir | T5 | 1×2 (2) | **2×2** (4) | Nine Turn Elixir (2) → Spirit Spring Pill (2) |  |
| Foundation Pill | T2 | 1×1 (1) | **1×2** (2) | Qi Condensing Pill (1) → Qi Condensing Pill (1) |  |
| Toad Venom Pill | T3 | 1×1 (1) | **2×1** (2) | Cauldron Toad (1) → Venom Pill (1) |  |
| Bone-Forging Pill | T2 | 1×1 (1) | **1×2** (2) | Iron Bone Pill (1) → Whetstone (1) |  |
| Golden Body Pill | T2 | 1×1 (1) | **1×2** (2) | Golden Core Pill (1) → Iron Bone Pill (1) |  |
| Hundred Venom Gu | T4 | 1×1 (1) | **L3** (3) | Toad Venom Pill (2) → Nightshade Pill (1) | a coiled beast |
| Jade Viper | T3 | 1×1 (1) | **3×1** (3) | Green Bamboo Viper (1) → Nightshade Pill (1) | a snake |
| Diamond Body Pill | T4 | 1×1 (1) | **L3** (3) | Golden Body Pill (2) → Nine Turn Elixir (2) | no longer smaller than its Reagent |
| Pill Refining Codex | T3 | 1×2 (2) | **1×3** (3) | Thousand Herbs Manual (2) → Herb Basket (2) | now frees 1 cell instead of 2 |
| Vermilion Cinnabar Pill | T3 | 1×1 (1) | **2×1** (2) | Cinnabar Pill (1) → Fire Pill (1) |  |

## Mage

| Result | Tier | Now | New | Vessel → Reagent (new sizes) | Note |
|---|---|---|---|---|---|
| Steam Burst Scroll | T2 | 1×1 (1) | **1×2** (2) | Fireball Scroll (1) → Ice Lance Scroll (1) |  |
| Tempest Scroll | T4 | 1×2 (2) | **1×3** (3) | Steam Burst Scroll (2) → Chain Lightning Scroll (2) |  |
| Starfall Scripture | T6 | 2×2 (4) | **2×3** (6) | Tempest Scroll (3) → Meteor Scroll (4) | Tier 6 scripture |
| Twin Flame Scroll | T2 | 1×1 (1) | **2×1** (2) | Fireball Scroll (1) → Fireball Scroll (1) | two scrolls side by side |
| Mirror Ward Scroll | T2 | 1×2 (2) | 1×2 (2) | Barrier Scroll (1) → Mana Spring (2) | unchanged |
| Lotus Sutra | T2 | 1×2 (2) | 1×2 (2) | Healing Sutra (1) → Spirit Ink Scroll (2) | unchanged |
| Steel Crane | T3 | 1×1 (1) | **2×1** (2) | Paper Crane (1) → Whetstone (1) | wings |
| Resonance Focus | T2 | 1×1 (1) | **1×2** (2) | Echo Scroll (1) → Arcane Focus (1) |  |
| Celestial Orrery | T3 | 1×2 (2) | **L3** (3) | Star Chart (2) → Resonance Focus (2) |  |
| Frostfire Scroll | T3 | 1×1 (1) | **L3** (3) | Twin Flame Scroll (2) → Frost Lotus (1) |  |
| Sanctum Scroll | T4 | 1×2 (2) | **T4** (4) | Mirror Ward Scroll (2) → Lotus Sutra (2) | a shrine |
| Heaven Thunder Bell | T3 | 1×1 (1) | **L3** (3) | Thunderclap Bell (1) → Chain Lightning Scroll (2) | no longer smaller than its Reagent |
| Thunder Crane | T4 | 1×1 (1) | **3×1** (3) | Steel Crane (2) → Thunder Hawk (1) | wider wings |
| Falling Star Scroll | T5 | 2×2 (4) | **P5** (5) | Meteor Scroll (4) → Arcane Focus (1) |  |

## Formation

| Result | Tier | Now | New | Vessel → Reagent (new sizes) | Note |
|---|---|---|---|---|---|
| General's Standard | T2 | 1×1 (1) | **1×2** (2) | Command Flag (1) → Ward Flag (1) | a tall pole |
| Marshal's Standard | T4 | 1×1 (1) | **1×3** (3) | General's Standard (2) → Tiger Banner (1) | a taller pole |
| Heavenly Gate Banner | T6 | 1×1 (1) | **2×3** (6) | Marshal's Standard (3) → Five Element Array (1) | Tier 6 gate |
| Gale Banner | T2 | 1×1 (1) | **1×2** (2) | Wind Pennant (1) → Wind Pennant (1) |  |
| Beacon Banner | T2 | 1×1 (1) | **1×2** (2) | Signal Fire Flag (1) → War Banner (1) |  |
| Sanctuary Flag | T2 | 1×1 (1) | **1×2** (2) | Healing Flag (1) → Ward Flag (1) |  |
| Bronze Lion | T3 | 1×2 (2) | **L3** (3) | Guardian Lion (2) → Bronze Gong (2) |  |
| Steel Command Flag | T2 | 1×1 (1) | **1×2** (2) | Command Flag (1) → Whetstone (1) |  |
| Lightning Array Core | T3 | 1×1 (1) | **2×1** (2) | Thunder Flag (1) → Array Core (1) |  |
| Storm Banner | T3 | 1×1 (1) | **L3** (3) | Gale Banner (2) → Thunder Flag (1) | flag with a streamer |
| Guardian Qilin | T5 | 1×2 (2) | **L4** (4) | Bronze Lion (3) → War Banner (1) |  |
| Mountain Ward Flag | T3 | 1×1 (1) | **L3** (3) | Sanctuary Flag (2) → Earthshaker Gong (1) |  |
| Landslide Talisman | T3 | 1×1 (1) | **1×2** (2) | Mudslide Talisman (1) → Earthshaker Gong (1) |  |
| Wildfire Beacon | T4 | 1×1 (1) | **T4** (4) | Beacon Banner (2) → Signal Fire Flag (1) | spreading fire |

## Neutral

| Result | Tier | Now | New | Vessel → Reagent (new sizes) | Note |
|---|---|---|---|---|---|
| Greater Healing Pill | T2 | 1×1 (1) | **1×2** (2) | Minor Healing Pill (1) → Minor Healing Pill (1) |  |
| Black Tortoise Shell | T3 | 2×2 (4) | **P5** (5) | Turtle Shell (4) → Qi Gourd (2) | **over** the T3 range; bigger than its 2×2 Vessel |
| Jade Fortune Charm | T3 | 1×1 (1) | **2×1** (2) | Lucky Coin (1) → Jade Pendant (1) |  |

## Totals

| Tier | Items | Cells (count) |
|---|---|---|
| T2 | 23 | 2 cells ×17, 3 cells ×6 |
| T3 | 19 | 2 cells ×6, 3 cells ×10, 4 cells ×1, 5 cells ×2 |
| T4 | 10 | 3 cells ×6, 4 cells ×4 |
| T5 | 4 | 4 cells ×2, 5 cells ×2 |
| T6 | 4 | 6 cells ×4 |

- **56 of 60** Evolved Items change shape and need a new sprite (`tools/make_sprites.py`); 4 keep theirs.
- No Evolved Item is 1 cell any more. Today 32 are.
- A full late Backpack, for example a Tier 6 (6), a Tier 5 (5), two Tier 4s (4 + 3) and Base Items, still leaves room in 42 cells. The Simulator checks this.

## For review

1. **Sword Tier 2 blades are 3 cells.** Honed Jian, Storm Saber, Phoenix Edge, Jade Ward Blade, Thousand Cuts Canon and Living Staff grow from 2-cell Base Items, so they cannot be 2. The alternative is to make those Base blades 1 cell, but that changes Base Items, which we agreed not to do.
2. **Pill Refining Codex** was the "structural" Recipe that freed 2 cells (2 + 2 → 2). It now frees 1 (2 + 2 → 3).
3. **Mountain Cleaver and Black Tortoise Shell** are Tier 3 at 5 cells, because their Vessels are 2×2 Base Items.
4. **Tall Flags** (1×2 and 1×3 poles) make a Ring easier, since one Flag can wall two sides, and a Mirror harder. The Simulator checks Formation after the change.
5. **Two Tier 5s are 4 cells** (Rebirth Elixir 2×2, Guardian Qilin L4) and two are 5 (Tribulation Saber, Falling Star Scroll). Should every Tier 5 be 5?

