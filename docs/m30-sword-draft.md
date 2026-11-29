# M30 draft: Sword Path Items and Recipes (for review)

This is a draft for the developer to review before any JSON is written (GDD 14v). All numbers are **(tune)**. Qi = 10, Defense = 10 and maximum health = 100, so "0.6x Qi" is 6 damage. Footprints stay within today's shapes (1x1, 1x2, 2x1, L, 2x2), because the Backpack is unchanged.

Conditions: **On hit** (when this Item deals damage), **Every Nth** (every Nth firing), **Below half** (while the Cultivator is under 50% health).

## Recipes (15)

Read each row as "Vessel ⊕ Reagent → Result". Tier jumps are measured from the Vessel. "Last" marks a chain's last step: the Treasure Pavilion never offers those.

| # | Vessel | Reagent | Result | Tier | Note |
|---|---|---|---|---|---|
| 1 | Rusty Jian T1 | Whetstone T1 | Honed Jian | T2 (+1) | |
| 2 | Honed Jian T2 | Twin Hooks T2 | Twin Dragon Jian | **T4 (+2)** | was T3 |
| 3 | Twin Dragon Jian T4 | Sword Intent Scroll T3 | Heaven-Splitting Sword | **T6 (+2)**, last | was T4 |
| 4 | Flame Edge T1 | Fire Crow T1 | Phoenix Edge | T2 (+1) | |
| 5 | Phoenix Edge T2 | Spirit Fox T2 | Vermilion Bird Blade | **T4 (+2)**, last | was T3 |
| 6 | Thunder Saber T1 | Wind Slash Talisman T1 | Storm Saber | T2 (+1) | |
| 7 | Storm Saber T2 | Thunder Hawk T1 | Thunderclap Saber | T3 (+1) | now a middle step |
| 8 | Thunderclap Saber T3 | Paralysis Needle T1 | **Tribulation Saber** (new) | **T5 (+2)**, last | a cheap needle, a big jump |
| 9 | Flying Dagger T1 | Ghost Needle T1 | Phantom Dagger | T2 (+1) | |
| 10 | Phantom Dagger T2 | Phantom Dagger T2 | Thousand Phantom Blades | T3 (+1), last | two copies; the first placed is the Vessel |
| 11 | Bamboo Staff T1 | Vine Charm T1 | Living Staff | T2 (+1), last | |
| 12 | Sword Scripture T1 | Hundred Cuts Manual T1 | Thousand Cuts Canon | T2 (+1), last | structural: two auras in one, frees a cell |
| 13 | Heavy Broadsword T2 | Whetstone T1 | **Mountain Cleaver** (new) | T3 (+1), last | |
| 14 | Iron Spear T1 | Glacier Spear T2 | **Frost-Iron Halberd** (new) | **T3 (+2)**, last | the Reagent outranks the Vessel |
| 15 | Jade Guard Blade T1 | Jade Pendant T1 | **Jade Ward Blade** (new) | T2 (+1), last | defensive Sword option |

- **Tiers:** T2 ×7, T3 ×4, T4 ×2, T5 ×1, T6 ×1.
- **Chains:** the longest is 3 steps (Recipes 1→2→3 and 6→7→8).
- **Treasure Pavilion can offer:** Honed Jian, Twin Dragon Jian, Phoenix Edge, Storm Saber, Thunderclap Saber and Phantom Dagger. So the Pavilion and the Ancient Tomb open for the first time.
- **Removed from the Sword Path's Recipes:** none. Recipes 13 to 15 and Recipe 8 are new.

## Evolved Items

Each row gives the old numbers and then the new ones. Tier → footprint, cooldown, effects.

| Item | Tier, size | Cooldown | Old | New effects |
|---|---|---|---|---|
| Honed Jian | T2, 1x2 | 1.9s | 11 | **0.9x Qi**; Weapons in the same row +20% speed each |
| Twin Dragon Jian | T4, L | 1.6s | 16 (T3) | **1.4x Qi**; synergy: +15% speed per Weapon in its row and column; **Every 3rd**: strikes twice |
| Heaven-Splitting Sword | T6, 2x2 | 2.8s | 30 all (T4) | **2.0x Qi to all**; **On hit**: fires adjacent Weapons; aura: Weapons in its Line +0.2x Qi |
| Phoenix Edge | T2, 1x2 | 2.1s | 9, burn 3 | **0.7x Qi**, burn 3; +2 burn per adjacent Fire Item |
| Vermilion Bird Blade | T4, 1x2 | 2.1s | 11, burn 4 (T3) | **1.2x Qi**, burn 4; +2 burn per adjacent Fire or Beast; **Every 3rd**: +6 burn |
| Storm Saber | T2, 1x2 | 2.7s | 12 all | **0.9x Qi to all**; once per battle: fires adjacent Weapons |
| Thunderclap Saber | T3, 1x2 | 2.9s | 18 all | **1.2x Qi to all**; once per battle: fires adjacent Weapons; **On hit**: stun 1 |
| Tribulation Saber (new) | T5, 2x2 | 3.2s | | **1.6x Qi to all**, stun 2; fires adjacent Weapons; **Below half**: cooldown 40% faster |
| Phantom Dagger | T2, 1x1 | 1.3s | 6 | **0.6x Qi**; +40% speed while adjacent to a Metal Item |
| Thousand Phantom Blades | T3, 1x2 | 0.7s | 8 | **0.5x Qi**; +30% speed while adjacent to a Metal Item; **Every 5th**: fires adjacent Weapons |
| Living Staff | T2, L | 2.1s | 8, heal 4 | **0.8x Qi**, heal **0.04x max health**; +0.04x heal per adjacent Wood Item |
| Thousand Cuts Canon | T2, 1x2 | passive | | aura: Weapons in its column and adjacent Weapons +16% speed (unchanged) |
| Mountain Cleaver (new) | T3, 2x2 | 4.0s | | **3.6x Qi**, weaken 2; **On hit**: shield 0.5x Defense |
| Frost-Iron Halberd (new) | T3, 2x1 | 2.5s | | **1.1x Qi**, chill 3; +15% power per Weapon in its column; **Below half**: shield 0.8x Defense |
| Jade Ward Blade (new) | T2, 1x2 | 3.0s | | **0.7x Qi**, shield **0.6x Defense**; **Below half**: shield doubled |

## Base Items

Sword Base Items convert one for one and keep their numbers. Only Heavy Broadsword is re-graded.

| Item | Tier | Change |
|---|---|---|
| Rusty Jian | T1 | 0.6x Qi; same row +0.2x Qi per Weapon |
| Flying Dagger | T1 | 0.3x Qi; +20% speed next to Metal |
| Iron Spear | T1 | 0.8x Qi; +15% power per Weapon in its column |
| Flame Edge | T1 | 0.4x Qi, burn 2 |
| Thunder Saber | T1 | 0.7x Qi to all; +30% power with Lightning in its row |
| Jade Guard Blade | T1 | 0.6x Qi, shield 0.5x Defense |
| Ghost Needle | T1 | 0.2x Qi; +0.2x Qi next to Water |
| Bamboo Staff | T1 | 0.4x Qi, heal 0.02x max health |
| Paralysis Needle | T1 | 0.2x Qi, stun 4 |
| Sword Scripture / Hundred Cuts Manual | T1 | unchanged (speed auras) |
| Twin Hooks | T2 | 0.8x Qi; +12% speed per adjacent Weapon |
| Glacier Spear | T2 | 0.7x Qi, chill 3 |
| **Heavy Broadsword** | T2 | 46 → **3.0x Qi** at 4.2s, the slow big hitter (above the curve per hit, about the same damage per second as a Line of Jians) |
| Sword Intent Scroll | T3 | fires adjacent Weapons (unchanged) |

Shared Items (Whetstone, Fire Crow, Wind Slash Talisman, Thunder Hawk, Spirit Fox, Jade Pendant, Vine Charm and the healing and shield pills) are converted to stat multiples at their exact current values. Flat health bonuses (Jade Pendant +10 maximum health) stay flat.

## Raw power compared with today

- The Jian chain was 6 → 11 → 16 → 30 (all). It becomes 6 → 9 → 14 → 20 (all), with Every 3rd and On hit firing added.
- Sword is at a 76% win rate (M14), above its target, so the lower raw numbers should help. The Simulator decides.

## Open points for review

1. **Four new Items** (Tribulation Saber, Mountain Cleaver, Frost-Iron Halberd, Jade Ward Blade) need new sprites.
2. **Heavy Broadsword** is the one Item above the power curve per hit. It's kept as the slow big hitter.
3. **Should a Sword Tier 6 exist only at the end of the Jian chain?** A second Tier 6 (for example from Vermilion Bird Blade) could come later.
