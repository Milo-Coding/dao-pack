# M48 draft: per-Sect Recipes for the shared Items (approved 2026-12-11)

GDD 14k says shared Items reach every Sect, "but each Sect has its own Recipes for them". Today only the Whetstone does that on all four Sects. This draft gives every shared Item **one Recipe on every Sect** that lacks one, so a shared Item bought on any Sect can grow into an Item that Sect builds on.

Decided with the developer on 2026-12-11:
- **New Evolved Items:** each Recipe makes a new Evolved Item, each needing a new sprite.
- **One per Sect each:** one Recipe per shared Item per Sect.
- **Draft first:** no JSON until this table is approved.

Approved by the developer on 2026-12-11, with temporary sprites and one PR per Sect. As-built changes are in GDD 14ac and marked **(changed)** below.

## Rules applied

- **Tier:** the result is above both ingredients, and is the Vessel's Tier plus 1 or plus 2 (GDD 14v).
- **Size:** the result covers more cells than its Vessel and no fewer than its Reagent (GDD 14w). The Tier guide is T2 2 cells, T3 2 to 3, T4 3 to 4. Where the Vessel is already big, "bigger than the Vessel" wins.
- **Pairs:** every pair is new; no pair makes two results. Chains stay within 3 steps. Only one Vessel here is an Evolved Item.
- **Vessel:** the Sect's own Item is the Vessel and the shared Item is the Reagent, so the result lands where the Sect's Item was. M30 already calls Reagents "tools, stones or creatures".
- **Type:** most results take the Sect's boosted Type: Weapon (Sword), Pill (Alchemy), Scroll (Mage) or Flag (Formation). That way the shared Item ends up feeding the Sect's grid rule (Lines, Clusters and echoes, Range, Patterns). Formation also gets two Beasts, because its Banners boost Beasts.
- **Mechanics:** only effects, conditions and relations that exist today (`every`, `onHit`, `belowHalf`, `oncePerBattle`, `battleStart`, the `corner` relation). **No code change.**
- **Numbers:** every number is **(tune)** and gets a Simulator pass afterwards. The x-multiples are of Qi (damage), Defense (shield) or max health (heal). Heals start at the shared-Item factor of 0.8.
- **Weak Items:** Items the Simulator flags as LOW are used as Vessels or Reagents where they fit. These are marked *(LOW)*.

## Count

| Sect | Shared Items with a Recipe today | New Recipes |
|---|---|---|
| Sword | Whetstone, Fire Crow, Spirit Fox, Wind Slash Talisman, Thunder Hawk, Vine Charm, Jade Pendant | 5 |
| Alchemy | Whetstone | 11 |
| Mage | Whetstone, Thunder Hawk | 10 |
| Formation | Whetstone | 11 |
| **Total** | | **37 Recipes, 37 new Evolved Items** |

This takes the game from 60 to 97 Recipes and from 60 to 97 Evolved Items.

## Sword (5 new)

| # | Vessel | Reagent | Result | Tier, shape | Type, Element | Cooldown | Effects | Idea |
|---|---|---|---|---|---|---|---|---|
| S1 | Ghost Needle T1 | Minor Healing Pill T1 | **Mending Needle** | T2, 1x2 | Weapon, Water | 1.2s | 0.4x Qi; **On hit**: heal 0.01x | an acupuncture needle: fast hits that heal |
| S2 | Iron Spear T1 | Iron Skin Pill T1 | **Ironhide Pike** | T3 (+2), 1x3 | Weapon, Metal | 2.4s | **(changed)** 1.3x Qi; **Below half**: shield 1.0x; +15% power per Weapon in its column | the spear's column bonus, with an opening shield |
| S3 | Glacier Spear T2 | Qi Gourd T1 | **Tidal Glaive** | T3, 1x3 | Weapon, Water | 2.6s | 1.2x Qi, chill 3, shield 0.5x; +0.2x shield per adjacent Water Item | the Gourd's Water synergy on a Weapon |
| S4 | Heavy Broadsword T2 | Turtle Shell T2 | **Shellback Greatsword** | T4 (+2), P5 | Weapon, Water | 4.4s | 3.0x Qi; **at battle start**: shield 3.0x; **Below half**: shield 1.5x | a slow, heavy blade that is also a wall |
| S5 | Flying Dagger T1 | Lucky Coin T2 | **Coin Sword** | T3 (+2), 1x3 | Weapon, Metal | 2.0s | 1.0x Qi; **in a corner**: +1 Spirit Stone income | the folk coin sword, coins tied into a blade |

## Alchemy (11 new)

| # | Vessel | Reagent | Result | Tier, shape | Type, Element | Cooldown | Effects | Idea |
|---|---|---|---|---|---|---|---|---|
| A1 | Alchemy Furnace T3 | Wind Slash Talisman T1 *(LOW)* | **Bellows Furnace** | T4, P5 | Charm, Fire | 4.2s | 1.6x Qi to all; aura: adjacent Pills +25% speed; **Every 3rd**: fires adjacent Pills | wind fans the fire. The Talisman's "fires adjacent Weapons" turns into Pills |
| A2 | Golden Core Pill T1 | Jade Pendant T1 | **Jade Marrow Pill** | T2, 1x2 | Pill, Earth | 3.2s | shield 0.9x; **in a corner**: +8 max health | the Pendant's corner health on a Pill |
| A3 | Qi Condensing Pill T1 | Minor Healing Pill T1 | **Blood Qi Pill** | T2, 1x2 | Pill, Wood | 2.6s | heal 0.025x; **Below half**: heal 0.025x more | turns a one-off heal into a repeating, echoing one |
| A4 | Iron Bone Pill T1 | Iron Skin Pill T1 | **Copper Skin Pill** | T2, 1x2 | Pill, Metal | 3.4s | shield 0.6x; aura: adjacent Pills +0.15x shield | "copper skin, iron bones": shields the whole Cluster |
| A5 | Venom Pill T1 | Qi Gourd T1 | **Spirit Dew Pill** | T2, 1x2 | Pill, Water | 2.6s | **(changed)** shield 0.5x, poison 1; +0.2x shield per adjacent Water Item | a defensive Water Pill for the Venom line |
| A6 | Nine Turn Elixir T3 | Turtle Shell T2 | **Tortoise Longevity Elixir** | T4, 2x2 | Pill, Water | 5.0s | heal 0.06x, shield 2.0x; **at battle start**: shield 2.0x; **Below half**: heal 0.04x | the tortoise as a symbol of long life |
| A7 | Herb Basket T1 *(LOW)* | Lucky Coin T2 | **Spirit Herb Chest** | T3 (+2), 1x3 | Charm, Wood | passive | aura: adjacent Pills +20% power; **in a corner**: +1 Spirit Stone income | an economy Item for Alchemy |
| A8 | Nightshade Pill T2 *(LOW)* | Vine Charm T1 | **Withering Vine Pill** | T3, L3 | Pill, Wood | 3.2s | **(changed)** poison 4, heal 0.02x; +0.016x heal per adjacent Wood Item | poison and sustain, echoed by the Cluster |
| A9 | Fire Pill T1 | Fire Crow T1 | **Golden Crow Pill** | T2, 1x2 | Pill, Fire | 2.4s | **(changed)** 0.6x Qi, burn 2; +1 burn per adjacent Fire Item | the sun crow: the Crow's burn synergy on an echoing Pill |
| A10 | Cinnabar Pill T2 | Spirit Fox T2 *(LOW)* | **Fox Pearl Pill** | T3, 1x2 | Pill, Fire | 2.2s | 1.2x Qi, burn 3; +12% speed per adjacent Pill | the fox spirit's inner pearl |
| A11 | Thunder Pellet T1 | Thunder Hawk T1 *(LOW)* | **Thunderbird Pellet** | T2, 1x2 | Pill, Lightning | 1.7s | 0.35x Qi to all; +25% speed next to a Lightning Item | a fast Pill for a Lightning Cluster |

## Mage (10 new)

| # | Vessel | Reagent | Result | Tier, shape | Type, Element | Cooldown | Effects | Idea |
|---|---|---|---|---|---|---|---|---|
| M1 | Chain Lightning Scroll T2 | Wind Slash Talisman T1 *(LOW)* | **Wind and Thunder Scroll** | T3, 1x3 | Scroll, Lightning | 3.0s | 1.1x Qi to all; **once per battle**: fires adjacent Scrolls | the Talisman's fire-adjacent turns into Scrolls, with Mage's Range of 3 |
| M2 | Barrier Scroll T1 | Jade Pendant T1 | **Jade Slip** | T2, 1x2 | Scroll, Earth | 3.8s | shield 1.0x; **in a corner**: +8 max health | the cultivator's jade record slip |
| M3 | Frost Lotus T1 | Minor Healing Pill T1 | **Snow Lotus** | T2, 1x2 | Charm, Water | 3.2s | heal 0.025x, chill 2 | the famous healing snow lotus |
| M4 | Arcane Focus T1 | Iron Skin Pill T1 | **Iron Skin Sutra** | T2, 1x2 | Scroll, Metal | 3.6s | **at battle start**: shield 1.8x; aura: adjacent Scrolls +0.15x shield | its aura reaches 3 cells on Mage, so it shields the whole Backpack |
| M5 | Ice Lance Scroll T1 | Qi Gourd T1 | **Frozen Dew Scroll** | T2, 1x2 | Scroll, Water | 2.6s | **(changed)** 0.7x Qi, chill 2, shield 0.4x | a Scroll that attacks and defends |
| M6 | Star Chart T2 | Turtle Shell T2 | **Luo Shu Shell** | T4 (+2), 2x2 | Scroll, Water | 4.5s | shield 1.0x; **at battle start**: shield 3.0x; aura: adjacent Scrolls +20% power | the magic square on the tortoise's back |
| M7 | Spirit Ink Scroll T1 | Lucky Coin T2 | **Divination Scroll** | T3 (+2), 1x3 | Scroll, Metal | passive | aura: adjacent Scrolls +20% speed; **in a corner**: +1 Spirit Stone income | three coins thrown for the I Ching |
| M8 | Healing Sutra T1 | Vine Charm T1 | **Evergreen Sutra** | T3 (+2), 1x3 | Scroll, Wood | 3.4s | heal 0.03x; +0.016x heal per adjacent Wood Item | the Vine's Wood synergy with Mage's Range |
| M9 | Fireball Scroll T1 | Fire Crow T1 | **Firebird Scroll** | T2, 1x2 | Scroll, Fire | 2.6s | **(changed)** 0.9x Qi, burn 1; +1 burn per adjacent Fire Item | the Crow's burn synergy, reaching 3 cells on Mage |
| M10 | Paper Crane T2 *(LOW)* | Spirit Fox T2 *(LOW)* | **Paper Fox** | T3, 1x2 | Beast, Fire | 1.8s | 0.9x Qi, burn 2; +12% speed per adjacent Scroll | an origami fox, a second way out of the Paper Crane |

## Formation (11 new)

| # | Vessel | Reagent | Result | Tier, shape | Type, Element | Cooldown | Effects | Idea |
|---|---|---|---|---|---|---|---|---|
| F1 | Wind Pennant T1 | Wind Slash Talisman T1 *(LOW)* | **Cutting Wind Pennant** | T2, 1x2 | Flag, Lightning | 2.6s | **(changed)** 0.5x Qi to all; **once per battle**: fires adjacent Flags | the Talisman's fire-adjacent turns into Flags |
| F2 | Array Core T1 | Jade Pendant T1 | **Jade Array Disc** | T2, 1x2 | Charm, Earth | 3.0s | 1.0x Qi; aura: adjacent Flags +15% power; **in a corner**: +8 max health | a formation plate |
| F3 | Ward Flag T1 | Minor Healing Pill T1 | **Physician's Flag** | T2, 1x2 | Flag, Wood | 3.5s | heal 0.04x, shield 0.4x | a field-hospital Flag for Patterns |
| F4 | Guardian Lion T2 | Iron Skin Pill T1 | **Iron Mane Lion** | T3, L3 | Beast, Metal | 2.7s | 1.5x Qi; **at battle start**: shield 1.5x; +15% speed per adjacent Flag | a guardian lion with an iron hide |
| F5 | Mudslide Talisman T1 | Qi Gourd T1 | **Flood Banner** | T2, 1x2 | Flag, Water | 3.2s | weaken 3, chill 2, shield 0.4x | water and earth make mud: a debuff Flag |
| F6 | Earthshaker Gong T2 | Turtle Shell T2 | **Bixi Stone Tortoise** | T4 (+2), 2x2 | Beast, Earth | 3.0s | 1.4x Qi, weaken 2; **at battle start**: shield 2.0x; +15% speed per adjacent Flag | the stone tortoise that carries steles |
| F7 | Command Flag T1 | Lucky Coin T2 | **Treasury Flag** | T3 (+2), 1x2 | Flag, Metal | 2.4s | 0.9x Qi; **in a corner**: +1 Spirit Stone income | an economy Flag |
| F8 | Healing Flag T1 | Vine Charm T1 | **Creeping Vine Banner** | T3 (+2), L3 | Flag, Wood | 3.4s | **(changed)** heal 0.03x; +0.016x heal per adjacent Wood Item | an L-shaped Flag for closing Rings |
| F9 | Signal Fire Flag T1 | Fire Crow T1 | **Ember Crow Banner** | T2, 1x2 | Flag, Fire | 2.5s | **(changed)** 0.5x Qi, burn 3; +1 burn per adjacent Fire Item | |
| F10 | War Banner T1 | Spirit Fox T2 *(LOW)* | **Fox Fire Banner** | T3 (+2), 1x2 | Flag, Fire | 2.2s | 0.8x Qi, burn 3; aura: adjacent Beasts +15% power | |
| F11 | Tiger Banner T2 | Thunder Hawk T1 *(LOW)* | **Storm Hawk Banner** | T3, 1x2 | Flag, Lightning | 1.8s | 0.9x Qi; aura: adjacent Beasts +25% speed; +25% speed next to a Lightning Item | |

- **Tiers:** T2 ×16, T3 ×15, T4 ×6. There are no T5 or T6 results: these are side Recipes, and the Sects' main chains keep the top Tiers.
- **Chains:** every new Recipe is one step from Base Items, so none is a dead end of a longer chain. All 37 results are the end of their chain ("last").

## Effects on play to check

- **Accidental crafting:** crafting is automatic on adjacency. With 37 new pairs, a shared Item set next to a Sect Item will often craft. A player who wants to keep the Base Item has to keep them apart, as with the Whetstone today.
- **Competing Vessels:** some Vessels already start a chain: Heavy Broadsword, Glacier Spear, Alchemy Furnace, Nine Turn Elixir, Cinnabar Pill, Paper Crane, Guardian Lion, War Banner and Tiger Banner. The new Recipe is a choice against that chain, for example Paper Crane to Paper Fox or to Steel Crane.
- **Economy:** four results carry the Lucky Coin's corner income (S5, A7, M7, F7). Those are the ones to watch in the Simulator.
- **Recipe hints and the Sect Library** get much more to show on every Sect. The Library's "learn one undiscovered Recipe" becomes less likely to fall back to Spirit Stones.
- **Insight:** 37 more first-craft rewards, at 5 Insight each.

## Open questions

1. **Shared results.** You allowed two Sects to share one result where it fits. I kept all 37 results separate because `GameCore` assumes each Evolved Item has one Recipe (`recipe(making:)`, the Recipe strip and the chain depth). Possible pairings are the three corner-health Jade results (A2, M2, F2), the four Coin results (S5, A7, M7, F7) and the Fire Crow results (A9, M9, F9). Sharing would cut up to 7 sprites, at the cost of that code change.
2. **The GDD target.** "About 40 Recipes, 8 to 10 per Sect" becomes about 97, with 19 to 26 per Sect. Should the GDD target change to match?
3. **Art.** 37 new sprites. Earlier Items went concept sheet, then approval, then Lantern pixel. Content validation refuses an Item without a sheet. There are two options:
   - Ship each Sect's Recipes with a temporary repaint of the Vessel's sprite, as M16 did, and do the art afterwards.
   - Hold each Sect until its art is approved.
4. **Order.** One PR per Sect (Sword, Alchemy, Mage, Formation), each with JSON, content tests and a Simulator pass. Same as M47.
