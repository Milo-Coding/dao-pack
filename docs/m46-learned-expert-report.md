# M46 step 4: Item Worth and picks, Learned Expert against the heuristic Expert

400 Runs per Sect's Disciple, seeds 1 to 400, every Item unlocked. Learned Expert is the 8-hour `best.pt`
(`Sources/Simulator/learned-expert.json`). Worth is `--ablate`: the battle value lost without the Item, per
cell, as a multiple of its Tier's budget (x1.00 is on budget). The Simulator flags outside 0.6x to 1.6x;
GDD 14z's M44 band is ±25% (0.75x to 1.25x). `n` is battles fielded. Picks are `--picks`: the share of Runs
that fielded the Item, and the win rate with it and without it. Picks are confounded (strong players field
strong Items), so they are never a flag on their own.
## Summary

| Sect | Learned won | Expert won | HIGH (learned / expert) | LOW (learned / expert) | In ±25% (learned / expert) |
|---|---|---|---|---|---|
| Sword | 72.2% | 70.8% | 3 / 1 | 8 / 15 | 8 / 13 |
| Alchemy | 89.0% | 59.8% | 3 / 3 | 14 / 15 | 7 / 8 |
| Mage | 80.8% | 65.0% | 5 / 6 | 13 / 12 | 7 / 10 |
| Formation | 83.8% | 60.5% | 1 / 1 | 10 / 20 | 13 / 9 |

Consumables (C) and Income Items ($) are not counted.

- **Sword**: LOW under the Expert but not under Learned Expert: Jade Ward Blade (x0.59 to x1.27), Phantom Dagger (x0.56 to x1.03), Thousand Phantom Blade (x0.47 to x1.01), Honed Jian (x0.46 to x0.95), Whetstone (x0.57 to x0.73), Storm Saber (x0.44 to x0.64). Newly LOW under Learned Expert: Fire Crow (x1.13 to x0.41), Flame Edge (x1.11 to x0.35), Thunder Saber (x1.00 to x0.24), Thunder Hawk (x0.95 to x0.14).
- **Alchemy**: LOW under the Expert but not under Learned Expert: Golden Body Pill (x0.43 to x1.31), Bone-Forging Pill (x0.42 to x1.14), Diamond Body Pill (x0.14 to x1.01), Rebirth Elixir (x0.18 to x0.61). Newly LOW under Learned Expert: Wind Slash Talisman (x1.00 to x0.44), Vine Charm (x0.87 to x0.37), Nightshade Pill (x0.87 to x0.21).
- **Mage**: LOW under the Expert but not under Learned Expert: Mirror Ward Scroll (x0.55 to x1.15), Sanctum Scroll (x0.50 to x0.87). Newly LOW under Learned Expert: Fire Crow (x1.72 to x0.40), Thunderclap Bell (x0.89 to x0.38), Frost Lotus (x1.00 to x0.24), Heaven Thunder Bell (x0.76 to x0.10).
- **Formation**: LOW under the Expert but not under Learned Expert: Mudslide Talisman (x0.28 to x1.32), Sanctuary Flag (x0.45 to x1.16), Mountain Ward Flag (x0.18 to x1.04), Wildfire Beacon (x0.34 to x0.96), Marshal's Standard (x0.26 to x0.87), Earthshaker Gong (x0.11 to x0.86), Five Element Array (x0.34 to x0.77), Gale Banner (x0.57 to x0.76), Landslide Talisman (x0.06 to x0.72), Lightning Array Core (x0.16 to x0.70). Newly LOW under Learned Expert: Wind Pennant (x1.19 to x0.45), War Banner (x0.67 to x0.27).


## Sword: Learned Expert wins 72.2%, heuristic Expert 70.8%

| Item | Tier | Learned Worth | Expert Worth | Learned fielded | Expert fielded | Learned won with / without |
|---|---|---|---|---|---|---|
| Iron Skin Pill | T1 C | x5.39 (n 869) | x2.13 (n 1070) | 84% | 90% | 75.4% / 56.1% |
| Minor Healing Pill | T1 C | x2.66 (n 1048) | x1.69 (n 1498) | 90% | 96% | 75.4% / 42.1% |
| Jade Pendant | T1 P | x2.61 HIGH (n 1774) | x1.97 HIGH (n 2814) | 54% | 70% | 81.1% / 61.7% |
| Living Staff | T2 | x1.81 HIGH (n 3613) | x1.53 (n 2567) | 58% | 44% | 82.6% / 58.2% |
| Greater Healing Pill | T2 C | x1.77 (n 71) | x0.88 (n 165) | 17% | 32% | 66.7% / 73.4% |
| Bamboo Staff | T1 | x1.68 HIGH (n 10380) | x1.00 (n 7835) | 97% | 92% | 73.6% / 30.8% |
| Paralysis Needle | T1 | x1.59 (n 2349) | x1.18 (n 2008) | 66% | 82% | 77.1% / 62.7% |
| Rusty Jian | T1 | x1.37 (n 1898) | x0.76 (n 1195) | 70% | 57% | 72.0% / 72.7% |
| Ghost Needle | T1 | x1.30 (n 6568) | x1.21 (n 3621) | 92% | 84% | 73.5% / 56.7% |
| Jade Ward Blade | T2 | x1.27 (n 2555) | x0.59 LOW (n 2719) | 52% | 57% | 72.3% / 72.2% |
| Flying Dagger | T1 | x1.25 (n 3674) | x1.04 (n 2366) | 80% | 83% | 73.3% / 68.3% |
| Jade Guard Blade | T1 | x1.17 (n 2379) | x0.82 (n 2304) | 78% | 80% | 74.2% / 65.1% |
| Phantom Dagger | T2 | x1.03 (n 4404) | x0.56 LOW (n 2742) | 90% | 70% | 73.8% / 57.9% |
| Thousand Phantom Blade | T3 | x1.01 (n 939) | x0.47 LOW (n 659) | 0% | 0% | - / - |
| Vine Charm | T1 | x1.00 (n 184) | x1.08 (n 863) | 14% | 33% | 82.5% / 70.6% |
| Honed Jian | T2 | x0.95 (n 5159) | x0.46 LOW (n 3012) | 82% | 63% | 74.9% / 60.3% |
| Hundred Cuts Manual | T1 P | x0.83 (n 901) | x0.72 (n 962) | 44% | 57% | 74.9% / 70.2% |
| Iron Spear | T1 | x0.80 (n 44) | x0.85 (n 871) | 5% | 54% | 73.7% / 72.2% |
| Jade Fortune Charm | T3 $ | x0.75 (n 259) | x0.63 (n 1174) | 11% | 41% | 88.9% / 70.1% |
| Whetstone | T1 P | x0.73 (n 726) | x0.57 LOW (n 1025) | 38% | 62% | 80.1% / 67.5% |
| Wind Slash Talisman | T1 | x0.68 (n 1316) | x0.70 (n 3078) | 44% | 87% | 78.5% / 67.3% |
| Storm Saber | T2 | x0.64 (n 631) | x0.44 LOW (n 1945) | 24% | 56% | 80.0% / 69.8% |
| Frost-Iron Halberd | T3 | x0.60 LOW (n 20) | x0.53 LOW (n 157) | 1% | 5% | 100.0% / 71.9% |
| Glacier Spear | T2 | x0.43 LOW (n 1262) | x0.25 LOW (n 298) | 54% | 30% | 79.6% / 63.6% |
| Fire Crow | T1 | x0.41 LOW (n 28) | x1.13 (n 1216) | 4% | 50% | 92.9% / 71.5% |
| Flame Edge | T1 | x0.35 LOW (n 42) | x1.11 (n 608) | 4% | 45% | 76.5% / 72.1% |
| Thunder Saber | T1 | x0.24 LOW (n 81) | x1.00 (n 381) | 8% | 36% | 82.4% / 71.3% |
| Thousand Cuts Canon | T2 P | x0.21 LOW (n 21) | x0.43 LOW (n 94) | 1% | 3% | 50.0% / 72.5% |
| Sword Intent Scroll | T3 | x0.18 LOW (n 324) | x0.14 LOW (n 525) | 23% | 42% | 87.9% / 67.6% |
| Thunder Hawk | T1 | x0.14 LOW (n 117) | x0.95 (n 972) | 10% | 64% | 74.4% / 72.0% |
| Lucky Coin | T2 $ | x0.06 (n 81) | x0.21 (n 244) | 7% | 30% | 100.0% / 70.2% |
| Sword Scripture | T1 P | - | x0.12 LOW (n 62) | 1% | 8% | 66.7% / 72.3% |
| Turtle Shell | T | - | - | 0% | 0% | 100.0% / 72.2% |
| Spirit Fox | T2 | - | x0.64 (n 120) | 0% | 10% | 100.0% / 72.1% |
| Thousand Phantom Blades | T | - | - | 30% | 24% | 72.1% / 72.3% |
| Qi Gourd | T1 | - | x0.75 (n 790) | 0% | 44% | 100.0% / 72.1% |
| Mountain Cleaver | T | - | - | 0% | 0% | - / 72.2% |
| Twin Dragon Jian | T | - | - | 0% | 0% | 100.0% / 72.2% |
| Black Tortoise Shell | T | - | - | 0% | 0% | - / 72.2% |
| Heavy Broadsword | T | - | - | 0% | 0% | 100.0% / 72.2% |
| Phoenix Edge | T2 | - | x0.68 (n 1234) | 0% | 28% | - / 72.2% |
| Vermilion Bird Blade | T4 | - | x0.59 LOW (n 261) | 0% | 12% | - / 72.2% |
| Twin Hooks | T2 | - | x0.13 LOW (n 38) | 1% | 2% | 66.7% / 72.3% |
| Thunderclap Saber | T3 | - | x0.35 LOW (n 858) | 1% | 30% | 66.7% / 72.3% |
| Heaven-Splitting Sword | T | - | - | 0% | 0% | - / 72.2% |
| Tribulation Saber | T5 | - | x0.11 LOW (n 35) | 0% | 1% | - / 72.2% |

## Alchemy: Learned Expert wins 89.0%, heuristic Expert 59.8%

| Item | Tier | Learned Worth | Expert Worth | Learned fielded | Expert fielded | Learned won with / without |
|---|---|---|---|---|---|---|
| Iron Skin Pill | T1 C | x5.59 (n 441) | x1.21 (n 1205) | 64% | 88% | 92.9% / 82.1% |
| Minor Healing Pill | T1 C | x5.23 (n 305) | x1.16 (n 1232) | 46% | 88% | 92.5% / 86.0% |
| Jade Pendant | T1 P | x2.51 HIGH (n 289) | x1.69 HIGH (n 3473) | 17% | 80% | 95.6% / 87.7% |
| Greater Healing Pill | T2 C | x2.36 (n 22) | x0.51 (n 185) | 6% | 36% | 86.4% / 89.2% |
| Venom Pill | T1 | x2.05 HIGH (n 13734) | x2.17 HIGH (n 3414) | 95% | 80% | 92.4% / 21.1% |
| Golden Core Pill | T1 C | x1.79 (n 278) | x0.78 (n 517) | 48% | 68% | 93.8% / 84.5% |
| Foundation Pill | T2 | x1.69 HIGH (n 4008) | x0.79 (n 3151) | 73% | 66% | 92.4% / 79.8% |
| Green Bamboo Viper | T1 | x1.50 (n 2872) | x2.77 HIGH (n 2524) | 57% | 70% | 88.6% / 89.5% |
| Golden Body Pill | T2 | x1.31 (n 6522) | x0.43 LOW (n 4654) | 90% | 69% | 93.9% / 46.3% |
| Iron Bone Pill | T1 | x1.19 (n 4051) | x0.68 (n 1412) | 90% | 69% | 92.0% / 61.5% |
| Qi Condensing Pill | T1 | x1.15 (n 2678) | x0.97 (n 1714) | 90% | 79% | 90.8% / 72.5% |
| Bone-Forging Pill | T2 | x1.14 (n 5096) | x0.42 LOW (n 1743) | 76% | 38% | 90.8% / 83.0% |
| Diamond Body Pill | T4 | x1.01 (n 395) | x0.14 LOW (n 95) | 24% | 7% | 98.9% / 85.9% |
| Fire Pill | T1 | x1.00 (n 2078) | x1.13 (n 1972) | 63% | 71% | 91.6% / 84.6% |
| Thunder Hawk | T1 | x0.95 (n 1022) | x1.36 (n 1434) | 24% | 67% | 84.2% / 90.5% |
| Jade Fortune Charm | T3 $ | x0.86 (n 38) | x0.48 (n 1334) | 2% | 48% | 100.0% / 88.8% |
| Thunder Pellet | T1 | x0.80 (n 1874) | x0.90 (n 1253) | 55% | 63% | 95.5% / 81.0% |
| Thunderfire Pill | T2 | x0.69 (n 1675) | x0.63 (n 780) | 42% | 30% | 90.4% / 88.0% |
| Spirit Spring Pill | T2 | x0.63 (n 1069) | x0.63 (n 3373) | 37% | 67% | 94.0% / 86.1% |
| Rebirth Elixir | T5 | x0.61 (n 73) | x0.18 LOW (n 207) | 5% | 16% | 100.0% / 88.4% |
| Vermilion Cinnabar Pil | T3 | x0.57 LOW (n 961) | x0.40 LOW (n 805) | 0% | 0% | - / - |
| Cinnabar Pill | T2 | x0.51 LOW (n 3279) | x0.41 LOW (n 1512) | 78% | 57% | 96.2% / 63.2% |
| Nine Heavens Thunder P | T4 | x0.50 LOW (n 553) | x0.30 LOW (n 584) | 0% | 0% | - / - |
| Toad Venom Pill | T3 | x0.45 LOW (n 1860) | x0.51 LOW (n 1119) | 54% | 35% | 94.5% / 82.5% |
| Wind Slash Talisman | T1 | x0.44 LOW (n 357) | x1.00 (n 1013) | 13% | 61% | 92.2% / 88.5% |
| Nine Turn Elixir | T3 | x0.38 LOW (n 446) | x0.17 LOW (n 181) | 34% | 14% | 100.0% / 83.5% |
| Vine Charm | T1 | x0.37 LOW (n 25) | x0.87 (n 3381) | 2% | 68% | 80.0% / 89.2% |
| Nightshade Pill | T2 | x0.21 LOW (n 973) | x0.87 (n 1117) | 46% | 50% | 97.3% / 82.0% |
| Jade Viper | T3 | x0.15 LOW (n 87) | - | 5% | 0% | 85.0% / 89.2% |
| Pill Refining Codex | T3 P | x0.12 LOW (n 55) | - | 4% | 1% | 93.3% / 88.8% |
| Cauldron Toad | T2 | x0.11 LOW (n 390) | x0.40 LOW (n 199) | 25% | 25% | 98.0% / 86.0% |
| Thousand Herbs Manual | T2 P | x0.09 LOW (n 719) | x0.12 LOW (n 646) | 40% | 29% | 98.1% / 82.8% |
| Hundred Venom Gu | T4 | x0.06 LOW (n 97) | - | 8% | 0% | 93.3% / 88.6% |
| Herb Basket | T1 P | x0.02 LOW (n 98) | x0.59 LOW (n 794) | 12% | 39% | 95.7% / 88.1% |
| Heaven-Fire Cauldron | T | - | - | 0% | 0% | - / 89.0% |
| Spirit Fox | T2 | - | x0.34 LOW (n 38) | 1% | 7% | 60.0% / 89.4% |
| Whetstone | T1 P | - | x0.15 LOW (n 27) | 16% | 5% | 100.0% / 86.8% |
| Nine Heavens Thunder Pill | T | - | - | 21% | 22% | 95.2% / 87.3% |
| Qi Gourd | T1 | - | x0.68 (n 1281) | 2% | 59% | 100.0% / 88.8% |
| Fire Crow | T1 | - | x1.17 (n 774) | 1% | 44% | 100.0% / 88.9% |
| Black Tortoise Shell | T3 | - | x0.23 LOW (n 39) | 0% | 1% | - / 89.0% |
| Vermilion Cinnabar Pill | T | - | - | 32% | 25% | 96.2% / 85.6% |
| Lucky Coin | T2 $ | - | x0.07 (n 22) | 1% | 4% | 100.0% / 88.9% |
| Alchemy Furnace | T | - | - | 0% | 0% | - / 89.0% |
| Turtle Shell | T | - | - | 1% | 2% | 100.0% / 88.9% |

## Mage: Learned Expert wins 80.8%, heuristic Expert 65.0%

| Item | Tier | Learned Worth | Expert Worth | Learned fielded | Expert fielded | Learned won with / without |
|---|---|---|---|---|---|---|
| Ice Lance Scroll | T1 | x3.78 HIGH (n 1119) | x2.40 HIGH (n 2463) | 42% | 80% | 77.8% / 82.8% |
| Jade Pendant | T1 P | x2.60 HIGH (n 1290) | x2.29 HIGH (n 4105) | 39% | 84% | 89.8% / 74.9% |
| Thunder Hawk | T1 | x2.25 HIGH (n 982) | x2.22 HIGH (n 1540) | 27% | 69% | 77.1% / 82.1% |
| Fireball Scroll | T1 | x1.82 HIGH (n 4651) | x3.33 HIGH (n 2502) | 94% | 79% | 83.8% / 33.3% |
| Wind Slash Talisman | T1 | x1.63 HIGH (n 412) | x1.69 HIGH (n 955) | 15% | 62% | 79.7% / 80.9% |
| Steam Burst Scroll | T2 | x1.48 (n 2634) | x1.37 (n 3011) | 54% | 57% | 82.6% / 78.6% |
| Frostfire Scroll | T3 | x1.46 (n 3246) | x0.83 (n 681) | 71% | 20% | 85.9% / 68.1% |
| Iron Skin Pill | T1 C | x1.26 (n 158) | x0.67 (n 743) | 28% | 81% | 82.1% / 80.2% |
| Twin Flame Scroll | T2 | x1.22 (n 2020) | x1.08 (n 791) | 68% | 31% | 83.5% / 74.8% |
| Barrier Scroll | T1 | x1.17 (n 3712) | x0.73 (n 3578) | 82% | 82% | 82.4% / 73.2% |
| Mirror Ward Scroll | T2 | x1.15 (n 3130) | x0.55 LOW (n 2426) | 72% | 60% | 87.2% / 64.3% |
| Echo Scroll | T1 | x1.00 (n 2619) | x0.64 (n 6199) | 54% | 82% | 89.8% / 70.1% |
| Sanctum Scroll | T4 | x0.87 (n 2517) | x0.50 LOW (n 1698) | 62% | 41% | 87.1% / 70.4% |
| Jade Fortune Charm | T3 $ | x0.87 (n 100) | x0.67 (n 1954) | 5% | 59% | 100.0% / 79.7% |
| Healing Sutra | T1 | x0.78 (n 10500) | x0.91 (n 7275) | 98% | 88% | 81.2% / 50.0% |
| Lotus Sutra | T2 | x0.77 (n 7484) | x0.79 (n 4366) | 93% | 76% | 81.9% / 65.5% |
| Mana Spring | T1 | x0.70 (n 486) | x1.00 (n 592) | 30% | 44% | 85.6% / 78.7% |
| Minor Healing Pill | T1 C | x0.45 (n 183) | x0.42 (n 915) | 32% | 87% | 80.5% / 80.9% |
| Fire Crow | T1 | x0.40 LOW (n 37) | x1.72 HIGH (n 847) | 2% | 52% | 90.0% / 80.5% |
| Thunderclap Bell | T2 | x0.38 LOW (n 2539) | x0.89 (n 74) | 74% | 13% | 87.8% / 60.6% |
| Chain Lightning Scroll | T2 | x0.37 LOW (n 644) | x0.36 LOW (n 304) | 36% | 26% | 92.3% / 74.4% |
| Spirit Ink Scroll | T1 P | x0.32 LOW (n 2749) | x0.51 LOW (n 799) | 71% | 44% | 84.5% / 71.6% |
| Resonance Focus | T2 | x0.30 LOW (n 163) | x0.40 LOW (n 2266) | 7% | 59% | 96.3% / 79.6% |
| Tempest Scroll | T4 | x0.25 LOW (n 272) | x0.52 LOW (n 116) | 13% | 4% | 84.6% / 80.2% |
| Frost Lotus | T1 | x0.24 LOW (n 875) | x1.00 (n 453) | 40% | 43% | 83.0% / 79.3% |
| Heaven Thunder Bell | T3 | x0.10 LOW (n 139) | x0.76 (n 54) | 12% | 5% | 91.3% / 79.4% |
| Star Chart | T2 P | x0.10 LOW (n 435) | x0.09 LOW (n 109) | 26% | 14% | 94.2% / 76.0% |
| Paper Crane | T2 | x0.09 LOW (n 25) | x0.26 LOW (n 319) | 2% | 35% | 100.0% / 80.4% |
| Steel Crane | T3 | x0.07 LOW (n 51) | x0.46 LOW (n 128) | 3% | 7% | 91.7% / 80.4% |
| Arcane Focus | T1 P | x0.02 LOW (n 87) | x0.23 LOW (n 1208) | 5% | 52% | 90.5% / 80.2% |
| Whetstone | T1 P | x0.00 LOW (n 20) | - | 1% | 0% | 100.0% / 80.6% |
| Lucky Coin | T2 $ | x0.00 (n 21) | x0.00 (n 32) | 3% | 7% | 100.0% / 80.2% |
| Spirit Fox | T2 | - | x0.57 LOW (n 41) | 0% | 6% | - / 80.8% |
| Qi Gourd | T1 | - | x0.93 (n 916) | 0% | 46% | 100.0% / 80.7% |
| Vine Charm | T1 | - | x0.83 (n 1786) | 0% | 60% | 100.0% / 80.7% |
| Falling Star Scroll | T | - | - | 0% | 0% | - / 80.8% |
| Black Tortoise Shell | T | - | - | 0% | 1% | - / 80.8% |
| Starfall Scripture | T | - | - | 0% | 0% | - / 80.8% |
| Celestial Orrery | T | - | - | 0% | 0% | - / 80.8% |
| Greater Healing Pill | T2 C | - | x0.30 (n 153) | 2% | 31% | 100.0% / 80.4% |
| Meteor Scroll | T | - | - | 0% | 0% | 100.0% / 80.7% |
| Thunder Crane | T4 | - | x0.54 LOW (n 75) | 0% | 3% | - / 80.8% |
| Turtle Shell | T | - | - | 0% | 1% | - / 80.8% |

## Formation: Learned Expert wins 83.8%, heuristic Expert 60.5%

| Item | Tier | Learned Worth | Expert Worth | Learned fielded | Expert fielded | Learned won with / without |
|---|---|---|---|---|---|---|
| Jade Pendant | T1 P | x4.92 HIGH (n 2200) | x1.51 (n 5139) | 54% | 85% | 83.5% / 84.1% |
| Iron Skin Pill | T1 C | x3.29 (n 311) | x0.95 (n 1030) | 50% | 88% | 85.1% / 82.4% |
| Minor Healing Pill | T1 C | x1.63 (n 276) | x0.53 (n 1135) | 44% | 94% | 85.1% / 82.7% |
| Jade Fortune Charm | T3 $ | x1.54 (n 250) | x0.46 (n 2360) | 9% | 64% | 86.5% / 83.5% |
| Thunder Hawk | T1 | x1.53 (n 758) | x1.03 (n 1915) | 22% | 77% | 79.3% / 85.0% |
| Beacon Banner | T2 | x1.42 (n 2284) | x0.88 (n 2005) | 66% | 50% | 85.3% / 80.7% |
| Signal Fire Flag | T1 | x1.38 (n 3832) | x1.73 HIGH (n 950) | 92% | 64% | 84.0% / 80.6% |
| Fire Crow | T1 | x1.34 (n 27) | x1.00 (n 811) | 3% | 52% | 83.3% / 83.8% |
| Mudslide Talisman | T1 | x1.32 (n 519) | x0.28 LOW (n 1965) | 26% | 80% | 83.3% / 83.9% |
| General's Standard | T2 | x1.25 (n 2952) | x0.62 (n 2503) | 64% | 58% | 87.5% / 77.2% |
| Array Core | T1 | x1.22 (n 973) | x1.09 (n 1360) | 35% | 72% | 82.7% / 84.3% |
| Sanctuary Flag | T2 | x1.16 (n 10322) | x0.45 LOW (n 8393) | 98% | 86% | 84.2% / 62.5% |
| Mountain Ward Flag | T3 | x1.04 (n 956) | x0.18 LOW (n 173) | 40% | 8% | 85.6% / 82.5% |
| Wind Slash Talisman | T1 | x1.02 (n 249) | x1.02 (n 882) | 13% | 59% | 81.1% / 84.1% |
| Healing Flag | T1 | x1.00 (n 9502) | x0.79 (n 6582) | 96% | 87% | 83.9% / 80.0% |
| Wildfire Beacon | T4 | x0.96 (n 2740) | x0.34 LOW (n 741) | 60% | 19% | 85.3% / 81.5% |
| Steel Command Flag | T2 | x0.91 (n 2348) | x0.60 (n 1260) | 44% | 26% | 85.1% / 82.7% |
| Marshal's Standard | T4 | x0.87 (n 3958) | x0.26 LOW (n 1524) | 84% | 47% | 89.9% / 50.0% |
| Earthshaker Gong | T2 | x0.86 (n 1153) | x0.11 LOW (n 1153) | 54% | 58% | 88.0% / 78.7% |
| Five Element Array | T3 | x0.77 (n 551) | x0.34 LOW (n 502) | 34% | 38% | 91.2% / 79.8% |
| Gale Banner | T2 | x0.76 (n 126) | x0.57 LOW (n 1492) | 4% | 35% | 88.2% / 83.6% |
| Command Flag | T1 | x0.76 (n 1544) | x1.05 (n 844) | 64% | 62% | 87.2% / 77.5% |
| Ward Flag | T1 | x0.72 (n 872) | x0.95 (n 838) | 48% | 51% | 85.4% / 82.2% |
| Landslide Talisman | T3 | x0.72 (n 89) | x0.06 LOW (n 90) | 5% | 4% | 90.5% / 83.4% |
| Lightning Array Core | T3 | x0.70 (n 130) | x0.16 LOW (n 133) | 8% | 5% | 90.6% / 83.2% |
| Heavenly Gate Banner | T6 | x0.57 LOW (n 145) | - | 10% | 0% | 97.4% / 82.3% |
| Bronze Lion | T3 | x0.45 LOW (n 54) | x0.07 LOW (n 72) | 3% | 2% | 100.0% / 83.3% |
| Wind Pennant | T1 | x0.45 LOW (n 410) | x1.19 (n 725) | 28% | 66% | 89.4% / 81.5% |
| Vine Charm | T1 | x0.38 LOW (n 31) | x0.46 LOW (n 2809) | 2% | 61% | 75.0% / 83.9% |
| Thunder Flag | T2 | x0.37 LOW (n 2381) | x0.45 LOW (n 816) | 75% | 51% | 87.6% / 72.3% |
| Guardian Lion | T2 | x0.29 LOW (n 1762) | x0.30 LOW (n 303) | 62% | 22% | 88.3% / 76.5% |
| War Banner | T1 P | x0.27 LOW (n 64) | x0.67 (n 168) | 6% | 20% | 84.0% / 83.7% |
| Qi Gourd | T1 | x0.19 LOW (n 55) | x0.31 LOW (n 1560) | 4% | 61% | 88.2% / 83.6% |
| Bronze Gong | T1 | x0.03 LOW (n 27) | x0.52 LOW (n 307) | 3% | 25% | 100.0% / 83.3% |
| Whetstone | T1 P | x0.00 LOW (n 150) | - | 10% | 0% | 81.0% / 84.1% |
| Lucky Coin | T2 $ | x0.00 (n 22) | x0.00 (n 26) | 4% | 5% | 87.5% / 83.6% |
| Tiger Banner | T | - | - | 19% | 2% | 88.0% / 82.8% |
| Spirit Fox | T2 | - | x0.45 LOW (n 76) | 2% | 8% | 85.7% / 83.7% |
| Black Tortoise Shell | T3 | - | x0.11 LOW (n 21) | 0% | 0% | 100.0% / 83.7% |
| Greater Healing Pill | T2 C | - | x0.33 (n 222) | 4% | 42% | 76.5% / 84.1% |
| Guardian Qilin | T5 | - | x0.06 LOW (n 27) | 0% | 1% | - / 83.8% |
| Storm Banner | T3 | - | x0.33 LOW (n 116) | 1% | 6% | 100.0% / 83.5% |
| Turtle Shell | T | - | - | 0% | 1% | - / 83.8% |

