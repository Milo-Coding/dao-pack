# M31 draft: Alchemy, Mage and Formation Items and Recipes (for review)

Applies M30's rules (GDD 14v, ADR 0008) to the other three Paths, as M30 did for Sword (`docs/m30-sword-draft.md`). This is for the developer to review before any JSON is written.
- **Numbers:** every number is **(tune)** and Simulator-checked after. Qi = 10, Defense = 10, maximum health = 100.
- **Shapes:** footprints stay within today's shapes.
- **Conditions:**
  - **On hit:** this firing's damage landed.
  - **Every Nth:** every Nth firing.
  - **Below half:** the Cultivator is under 50% health.

Each Path gets the same shape as Sword:
- About 14 Recipes.
- Tiers 2 to 6, with one Tier 6 at the end of the Path's main chain and one Tier 5.
- One or two structural Recipes.
- 5 new Evolved Items, each needing a new sprite.

Kept Items keep their ids and sprites. Items that change are in **bold**.

## Alchemy (14 Recipes, 9 kept, 5 new)

| # | Vessel | Reagent | Result | Tier | Note |
|---|---|---|---|---|---|
| 1 | Fire Pill T1 | Thunder Pellet T1 | Thunderfire Pill | T2 | |
| 2 | Thunderfire Pill T2 | Cinnabar Pill T2 | Nine Heavens Thunder Pill | **T4 (+2)** | was T3 |
| 3 | Nine Heavens Thunder Pill T4 | Alchemy Furnace T3 | Heaven Fire Cauldron | **T6 (+2)**, last | was T4 |
| 4 | Qi Condensing Pill T1 | Herb Basket T1 | Spirit Spring Pill | T2 | |
| 5 | Nine-Turn Elixir T3 | Spirit Spring Pill T2 | Rebirth Elixir | **T5 (+2)**, last | was T4 |
| 6 | Qi Condensing Pill T1 | Qi Condensing Pill T1 | Foundation Pill | T2, last | two copies |
| 7 | Cauldron Toad T2 | Venom Pill T1 | Toad Venom Pill | T3 | now leads on to #10 |
| 8 | Iron Bone Pill T1 | Whetstone T1 | Bone Forging Pill | T2, last | |
| 9 | Golden Core Pill T1 | Iron Bone Pill T1 | Golden Body Pill | T2 | now leads on to #12 |
| 10 | Toad Venom Pill T3 | Nightshade Pill T2 | **Hundred Venom Gu** (new) | T4, last | |
| 11 | Green Bamboo Viper T1 | Nightshade Pill T2 | **Jade Viper** (new) | T3 (+2), last | the Reagent outranks the Vessel |
| 12 | Golden Body Pill T2 | Nine-Turn Elixir T3 | **Diamond Body Pill** (new) | T4 (+2), last | |
| 13 | Thousand Herbs Manual T2 | Herb Basket T1 | **Pill Refining Codex** (new) | T3, last | structural: two auras in one, frees 2 cells |
| 14 | Cinnabar Pill T2 | Fire Pill T1 | **Vermilion Cinnabar Pill** (new) | T3, last | |

- **Tiers:** T2 ×5, T3 ×4, T4 ×3, T5 ×1, T6 ×1.
- **Chains:** the longest is 3 steps (Recipes 1→2→3).

| Item | Tier, size | Cooldown | Now | New effects |
|---|---|---|---|---|
| Nine Heavens Thunder Pill | T4, 1x1 | 2.4s | 0.5x to all, burn 2, +0.1x per adjacent Pill | **0.7x Qi to all**, burn 2; +0.1x per adjacent Pill; **Every 3rd**: burn 4 to the target |
| Heaven Fire Cauldron | T6, 2x2 | 3.7s | 2.4x to all; aura: adjacent Pills +30% speed | **2.0x Qi to all**; aura: adjacent Pills +30% speed; **Every 2nd**: fires adjacent Pills; **On hit**: burn 3 |
| Rebirth Elixir | T5, 1x2 | 4.7s | heal 0.175, shield 2 | heal 0.15x max health, shield 2.0x Defense; **Below half**: heal 0.1x more |
| Toad Venom Pill | T3, 1x1 | 1.8s | 0.4x, poison 9 | 0.4x Qi, poison 7; **Every 3rd**: poison 6 |
| Hundred Venom Gu (new) | T4, 1x1 water beast | 2.0s | | 0.5x Qi, poison 6; +12% speed per adjacent Pill; **Every 3rd**: poison 12 |
| Jade Viper (new) | T3, 1x1 wood beast | 1.9s | | 0.5x Qi, poison 3; **Every 2nd**: poison 5 |
| Diamond Body Pill (new) | T4, 1x1 earth pill | 3.4s | | shield 1.6x Defense; +10 maximum health; **Below half**: shield 1.6x more |
| Pill Refining Codex (new) | T3, 1x2 earth scroll | passive | | aura: Pills in its row +35% power; aura: adjacent Wood Items +25% power |
| Vermilion Cinnabar Pill (new) | T3, 1x1 fire pill | 3.0s | | 1.1x Qi, burn 2; +0.2x per adjacent Pill; **On hit**: burn 2 |

The other kept results (Thunderfire, Spirit Spring, Foundation, Bone Forging and Golden Body Pills) keep their numbers.

## Mage (14 Recipes, 9 kept, 5 new)

| # | Vessel | Reagent | Result | Tier | Note |
|---|---|---|---|---|---|
| 1 | Fireball Scroll T1 | Ice Lance Scroll T1 | Steam Burst Scroll | T2 | |
| 2 | Steam Burst Scroll T2 | Chain Lightning Scroll T2 | Tempest Scroll | **T4 (+2)** | was T3 |
| 3 | Tempest Scroll T4 | Meteor Scroll T3 | Starfall Scripture | **T6 (+2)**, last | was T4 |
| 4 | Fireball Scroll T1 | Fireball Scroll T1 | Twin Flame Scroll | T2 | two copies; now leads on to #10 |
| 5 | Barrier Scroll T1 | Mana Spring T1 | Mirror Ward Scroll | T2 | now leads on to #11 |
| 6 | Healing Sutra T1 | Spirit Ink Scroll T1 | Lotus Sutra | T2 | |
| 7 | Paper Crane T2 | Whetstone T1 | Steel Crane | T3 | now leads on to #13 |
| 8 | Echo Scroll T1 | Arcane Focus T1 | Resonance Focus | T2 | |
| 9 | Star Chart T2 | Resonance Focus T2 | Celestial Orrery | T3, last | structural (two auras), unchanged |
| 10 | Twin Flame Scroll T2 | Frost Lotus T1 | **Frostfire Scroll** (new) | T3, last | |
| 11 | Mirror Ward Scroll T2 | Lotus Sutra T2 | **Sanctum Scroll** (new) | T4 (+2), last | |
| 12 | Thunderclap Bell T2 | Chain Lightning Scroll T2 | **Heaven Thunder Bell** (new) | T3, last | |
| 13 | Steel Crane T3 | Thunder Hawk T1 | **Thunder Crane** (new) | T4, last | |
| 14 | Meteor Scroll T3 | Arcane Focus T1 | **Falling Star Scroll** (new) | T5 (+2), last | the second big-spell line |

- **Tiers:** T2 ×5, T3 ×4, T4 ×3, T5 ×1, T6 ×1.

| Item | Tier, size | Cooldown | Now | New effects |
|---|---|---|---|---|
| Tempest Scroll | T4, 1x2 | 2.9s | 1.1x to all, burn 3 | **1.2x Qi to all**, burn 3; **Every 3rd**: stun 4 |
| Starfall Scripture | T6, 2x2 | 5.7s | 4.0x, plus 2.5x to all | **3.0x Qi, plus 2.0x Qi to all**; **On hit**: burn 4; **Every 3rd**: fires adjacent Scrolls |
| Frostfire Scroll (new) | T3, 1x1 water scroll | 2.2s | | 0.9x Qi, chill 2; **On hit**: burn 2 |
| Sanctum Scroll (new) | T4, 1x2 earth scroll | 3.6s | | shield 1.2x Defense, heal 0.03x max health; +0.3x shield per adjacent Scroll; **Below half**: shield 1.5x more |
| Heaven Thunder Bell (new) | T3, 1x1 lightning charm | 4.8s | | 0.8x Qi to all, stun 12; **Every 2nd**: fires adjacent Scrolls |
| Thunder Crane (new) | T4, 1x1 lightning beast | 1.4s | | 1.2x Qi; +15% speed per adjacent Scroll; **Every 4th**: stun 5 |
| Falling Star Scroll (new) | T5, 2x2 fire scroll | 6.5s | | 5.5x Qi, burn 4; **Every 2nd**: burn 6; **Below half**: 2.5x Qi to all |

The other kept results keep their numbers.

## Formation (14 Recipes, 9 kept, 5 new)

| # | Vessel | Reagent | Result | Tier | Note |
|---|---|---|---|---|---|
| 1 | Command Flag T1 | Ward Flag T1 | General's Standard | T2 | |
| 2 | General's Standard T2 | Tiger Banner T2 | Marshal's Standard | **T4 (+2)** | was T3 |
| 3 | Marshal's Standard T4 | Five Element Array T3 | Heavenly Gate Banner | **T6 (+2)**, last | was T4 |
| 4 | Wind Pennant T1 | Wind Pennant T1 | Gale Banner | T2 | two copies; now leads on to #10 |
| 5 | Signal Fire Flag T1 | War Banner T1 | Beacon Banner | T2 | now leads on to #14 |
| 6 | Healing Flag T1 | Ward Flag T1 | Sanctuary Flag | T2 | now leads on to #12 |
| 7 | Guardian Lion T2 | Bronze Gong T1 | Bronze Lion | T3 | now leads on to #11 |
| 8 | Command Flag T1 | Whetstone T1 | Steel Command Flag | T2, last | |
| 9 | Thunder Flag T2 | Array Core T1 | Lightning Array Core | T3, last | |
| 10 | Gale Banner T2 | Thunder Flag T2 | **Storm Banner** (new) | T3, last | |
| 11 | Bronze Lion T3 | War Banner T1 | **Guardian Qilin** (new) | T5 (+2), last | |
| 12 | Sanctuary Flag T2 | Earthshaker Gong T2 | **Mountain Ward Flag** (new) | T3, last | |
| 13 | Mudslide Talisman T1 | Earthshaker Gong T2 | **Landslide Talisman** (new) | T3 (+2), last | the Reagent outranks the Vessel |
| 14 | Beacon Banner T2 | Signal Fire Flag T1 | **Wildfire Beacon** (new) | T4 (+2), last | |

- **Tiers:** T2 ×5, T3 ×5, T4 ×2, T5 ×1, T6 ×1.
- **Flags stay 1x1,** even at Tier 6, so they still form Patterns.

| Item | Tier, size | Cooldown | Now | New effects |
|---|---|---|---|---|
| Marshal's Standard | T4, 1x1 | 2.0s | 0.9x, shield 0.6, aura: adjacent Beasts +15% speed | **1.1x Qi**, shield 0.6x Defense; same aura; **Below half**: shield 0.8x more |
| Heavenly Gate Banner | T6, 1x1 | 2.0s | 1.5x, burn 3, shield 0.9 | **1.6x Qi**, burn 3, shield 0.9x Defense; aura: adjacent Flags +0.2x Qi; **Every 3rd**: fires adjacent Flags |
| Storm Banner (new) | T3, 1x1 lightning flag | 2.4s | | 0.9x Qi to all; **Every 3rd**: stun 4 |
| Guardian Qilin (new) | T5, 1x2 earth beast | 2.4s | | 1.6x Qi; +15% speed per adjacent Flag; **On hit**: shield 0.5x Defense; **Below half**: 1.0x Qi to all |
| Mountain Ward Flag (new) | T3, 1x1 earth flag | 3.5s | | shield 0.8x Defense, heal 0.03x max health, weaken 1; **Below half**: shield 0.8x more |
| Landslide Talisman (new) | T3, 1x1 earth charm | 3.3s | | 0.6x Qi to all, weaken 4; **Every 2nd**: weaken 2 more |
| Wildfire Beacon (new) | T4, 1x1 fire flag | 2.2s | | burn 6; aura: adjacent Beasts +15% power; **Every 3rd**: burn 8 |

The other kept results keep their numbers.

## Open points for review

1. **15 new Items need sprites** (5 per Path). I'd draw them with `tools/make_sprites.py`, as for Sword.
2. **The Fire triggers on Pills:** Heaven Fire Cauldron's "fires adjacent Pills" uses the existing trigger effect. Triggered firings don't start an echo (GDD 14d), so this adds to Alchemy's chain rule without replacing it.
3. **Tier 6 Flag is 1x1.** Flags must stay 1x1 for Patterns, so Formation's Tier 6 shows its Tier only through effects. Bigger footprints come with the bigger-grid feature (GDD 14v).
4. **Tuning:** after building, the Simulator pass aims for each Path's averages over the Play Styles to stay within 10 points of each other, and for no Path to beat its Expert rate from before M31 by more than about 5 points. Heal multiples may need another pass for the new heal Items.
