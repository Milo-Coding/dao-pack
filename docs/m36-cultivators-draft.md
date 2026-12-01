# M36 draft: the 16 Cultivators (for review)

> **Superseded.** The developer answered on 2026-11-30 and M36 tuned the numbers. The final table and results are in GDD 14y, "M36 as built". This draft stays as the record of the first pass.

GDD 14y decided that every Cultivator is a sidegrade with stat differences and one Innate. This draft gives each of the 16 their numbers, fitted to their look and flavor, for the developer to approve before anything goes into `Content/cultivators.json`.

- **Every number is (tune).** M36 tunes them with the Simulator after approval: every Cultivator must land inside 40 to 60% on their own, and each Path's Disciple near the middle.
- **Starting numbers today:** Qi 10, Defense 10, maximum health 100, 10 Spirit Stones, 3 Storage Ring slots, 1 free reroll per Round. Stat differences are written against these.
- **Shape of each Cultivator:**
  - Each one trades something away for what they gain, so no stat line is all upside.
  - A Disciple has no stat differences and a plain Innate: +5% for the Path's own Type.
  - Across each Path, the three bought Cultivators use different Innate kinds where they can: an Element boost, a chance on hit, an opening Status, or a Boon-style bonus.
- **Kinds used:**
  - **Element power:** +X% power for Items of one Element.
  - **Chance on hit:** an X% chance, on each hit, to put a Status on the enemy.
  - **Opening Status:** each battle starts with stacks on the front enemy, or with a shield on the Cultivator.
  - **Type power or speed:** the same as a Boon.

## Sword

| Cultivator | Stat differences | Innate | Why |
|---|---|---|---|
| Sword Disciple | none | **Sword Heart Seed:** Weapons fire 5% faster. | The plain baseline. |
| Wandering Swordswoman | Spirit Stones +3, health −10 | **Rain-Walker:** Water Items gain +25% power. | Her hat keeps off the rain. She travels light and has saved a little. |
| Blind Sword Elder | Qi +2, health −20 | **Unseen Strike:** each Weapon hit has a 20% chance to put 2 weaken on the enemy. | "Has not missed one since": he hits harder and reads the enemy, but is frail. |
| Flying-Sword Prodigy | Defense −3, Spirit Stones +2 | **First Glint:** every battle starts with the front enemy stunned for 1.5 s. | Her floating jian strikes before anyone moves. Young, so she guards poorly. |

## Alchemy

| Cultivator | Stat differences | Innate | Why |
|---|---|---|---|
| Alchemy Disciple | none | **Pill Sense:** Pills gain +5% power. | The plain baseline. |
| Old Pill-Refiner | health +20, Spirit Stones −2 | **Cauldron Patience:** Pills fire 10% faster. | 300 years at the cauldron: sturdy and practised, and tastes his profits. |
| Herb-Gatherer | income +1, Qi −1 | **Bitter Root:** each Wood Item hit has a 30% chance to put 2 poison on the enemy. | Knows which herbs only pretend to heal, and sells the rest. |
| Furnace Apprentice | Qi +1, health −10 | **Flame Wisps:** every battle starts with 4 burn on the front enemy. | Little flame wisps, and no eyebrows. |

## Mage

| Cultivator | Stat differences | Innate | Why |
|---|---|---|---|
| Mage Disciple | none | **Scroll Sense:** Scrolls gain +5% power. | The plain baseline. |
| Young Scholar | free rerolls +1, health −15 | **Annotated Margins:** Scrolls gain +12% power. | Reads everything twice, so they look harder in the shop, and never trained the body. |
| Thunder Sage | Qi +2, Defense −3 | **Storm Fan:** Lightning Items gain +25% power. | Lightning at his hand; all offense. |
| Moon Priestess | Defense +2, Qi −1 | **Moon Tide:** every battle starts with 4 chill on the front enemy. | Draws water from the moon's reflection: calm, slow and protective. |

## Formation

| Cultivator | Stat differences | Innate | Why |
|---|---|---|---|
| Formation Disciple | none | **Flag Sense:** Flags gain +5% power. | The plain baseline. |
| Array Master | Spirit Stones +2, health −10 | **Weak Spot:** every battle starts with 3 weaken on the front enemy. | Her compass points to the weak spot. |
| Talisman Monk | Defense +3, Qi −2 | **Prayer Wall:** every battle starts with 15 shield. | "Every prayer a wall." |
| Jade-Disc Girl | Storage Ring +1, Qi −1 | **Rune Stones:** Earth Items gain +25% power. | Rune stones from a ruined array, and a spare place to keep things. |

## First Simulator pass

Run on 2026-11-30 from a scratch copy of the content with this draft in it: `--cultivator all --path all --style all --runs 100`, seed 1. Each cell is 100 Runs, so a single cell can be off by about 10 points. The averages over 6 Play Styles are steadier.

| Cultivator | Expert | Tempo | Greedy | Committed | Novice | Favorites | Average |
|---|---|---|---|---|---|---|---|
| Sword Disciple | 71 | 44 | 3 | 50 | 21 | 71 | 43.3 |
| Wandering Swordswoman | 57 | 44 | 2 | 35 | 7 | 59 | **34.0** low |
| Blind Sword Elder | 52 | 39 | 2 | 48 | 14 | 55 | **35.0** low |
| Flying-Sword Prodigy | 79 | 54 | 7 | 79 | 29 | 81 | 54.8 high side |
| Alchemy Disciple | 61 | 36 | 10 | 89 | 20 | 70 | 47.7 |
| Old Pill-Refiner | 79 | 55 | 15 | 87 | 34 | 81 | 58.5 high side |
| Herb-Gatherer | 67 | 28 | 11 | 92 | 19 | 70 | 47.8 |
| Furnace Apprentice | 57 | 32 | 8 | 82 | 15 | 63 | 42.8 |
| Mage Disciple | 70 | 49 | 4 | 89 | 23 | 75 | 51.7 |
| Young Scholar | 64 | 22 | 8 | 82 | 21 | 65 | 43.7 |
| Thunder Sage | 78 | 51 | 5 | 86 | 26 | 76 | 53.7 |
| Moon Priestess | 66 | 39 | 6 | 84 | 20 | 58 | 45.5 |
| Formation Disciple | 69 | 46 | 22 | 72 | 22 | 71 | 50.3 |
| Array Master | 69 | 34 | 13 | 73 | 15 | 70 | 45.7 |
| Talisman Monk | 72 | 52 | 22 | 91 | 28 | 75 | 56.7 |
| Jade-Disc Girl | 65 | 40 | 20 | 82 | 26 | 73 | 51.0 |

**What it says:**

- **14 of 16 are already inside 40 to 60%.** The two outside it are both on Sword: the Wandering Swordswoman (34.0) and the Blind Sword Elder (35.0). Their averages are 24.5 points from the Old Pill-Refiner's, and section 15 asks for a gap of 10 or less.
- **Too weak:**
  - **The Swordswoman** gives up 10 health for a Water boost the AutoPlayer seldom uses, since Sword's Items are mostly Metal (see question 2).
  - **The Blind Elder's** −20 health costs more than his Qi +2 and weaken chance give back.
- **Strongest:**
  - **Opening Statuses and starting shields** are the strongest Innates: the Prodigy's stun, the Talisman Monk's shield and the Old Pill-Refiner's faster Pills. They work whatever the Backpack holds.
- **Likely M36 fixes:**
  - The Swordswoman's Water boost becomes Metal or another Element Sword Items use, or her health cost goes.
  - The Blind Elder's health cost drops to −10.
  - The Prodigy's stun drops to 1 s.
  - The Old Pill-Refiner's health drops to +10.
  - Then a second pass.

## Questions for the developer

1. **Approve, or change, any row.** Names and Innate ideas matter more than the numbers, which M36 tunes.
2. **Should the AutoPlayer chase an Innate?** Today it shops the same way whoever it plays, so a +25% Water boost only helps when Water Items happen to come up. Real players will lean into their Innate, so the Simulator probably undervalues the Element and Type boosts. One option is for M36 to teach the AutoPlayer to favor the Innate's Element or Type a little, as the Favorites Play Style does for Items.
3. **Opening Statuses hit the front enemy only** (M35, provisional). Should they hit every enemy instead? In group fights that would make them stronger.
