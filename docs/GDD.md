# Dao Pack: Game Design Document

Working title. Version 0.1. Terminology follows [`CONTEXT.md`](../CONTEXT.md); use those terms exactly.

Numbers marked **(tune)** are starting values chosen to get a first playable running. The battle simulator (see section 13) is the tool for replacing them with real ones.

---

## 1. Overview

**Dao Pack** is a solo, offline, iOS-only roguelike auto-battler. Between fights the player shops for Items and arranges them in a Backpack grid. Then the Cultivator fights automatically, and the quality of the arrangement decides the result.

- **Platform:** iPhone, portrait, one-handed play. Native Swift.
- **Audience:** the developer, for personal enjoyment. No store release, no monetization, no accounts.
- **Run length:** about 10 minutes, with an optional Endless continuation.
- **Play pattern:** several short sessions a day, roughly two hours apart.
- **Tone:** lighthearted anime adventure with cultivation (xianxia) flavor. The theme applies where it fits (Paths, Breakthroughs, Tribulation Bosses) and standard fantasy and anime tropes fill the rest.

### Core fantasy

"I'm the genius who assembled an absurdly powerful build out of junk."

### Design pillars

1. **Arrangement is the skill.** Where an Item sits matters as much as which Item it is. The player cannot act mid-battle, so all skill is expressed in the Backpack.
2. **Every Run produces a distinct build.** Random shops, Path choice, Recipes and Boons push each Run in a different direction.
3. **Losses teach, not frustrate.** Every defeat shows why it happened (damage breakdown), progress persists through unlocks, and there are no timer-only or resource-wall losses.

### Out of scope for the first version

Online features, PvP, monetization, accounts, achievements, localization, a narrative campaign, Android.

---

## 2. Run structure

A **Run** is 12 **Rounds**. Each Round has three phases:

1. **Shop:** the shop offers Items. The player buys, sells and rerolls.
2. **Arrange:** the player places, moves and rotates Items in the Backpack.
3. **Battle:** the Cultivator fights an enemy automatically.

### Beats

| Rounds | Content |
|---|---|
| 1 to 3 | Warm-up fights against single weak enemies |
| 4 | **Boss 1**, then **Breakthrough 1** |
| 5 to 7 | Small groups; a **Rival** may appear at Round 6 |
| 8 | **Boss 2**, then **Breakthrough 2** |
| 9 to 11 | Tougher groups; a Rival may appear at Round 10 |
| 12 | **Boss 3** (final) |

### Ending a Run

- **Defeat:** the Cultivator reaches 0 health. The Run ends and pays partial rewards (see section 10).
- **Victory:** beat Boss 3. The player chooses **Cash Out** (keep full rewards) or **Endless**.
- **Endless:** Round 13 onward, uncapped scaling, a Boss every 4 Rounds. The player may Cash Out after any Round. Dying in Endless pays rewards based on the deepest Round reached.
- **Quit mid-Run:** the Run is saved and can be resumed. A Run can also be abandoned from the menu (pays partial rewards).

### Cultivator health

- One health pool carries across Rounds. Base maximum **100** (tune).
- Heals: a flat **10%** of maximum health after every won Round, a **full heal** at each Breakthrough, and healing Items (potions are single-use; some Items have passive regeneration during battle).
- At 0 health the Run ends. Bosses do not give a second chance.

---

## 3. Backpack and Items

### The Backpack

- Full size **5 columns by 6 rows** (portrait). The Run starts with a **3 by 4** unlocked region. Each Breakthrough unlocks about **4 additional cells** (see section 7).
- Cells are either unlocked (usable) or locked (visible but unusable).

### Items

- An Item occupies a footprint of 1 to 4 cells: **1x1, 1x2, 2x2**, or a small **L-shape** (3 cells). Footprint is fixed per Item.
- Items can be **rotated** with a single tap (90 degrees).
- **Adjacency is orthogonal only.** Two Items are adjacent if any of their cells share an edge. Diagonals do not count.
- Items cannot overlap. Dragging an Item onto another Item swaps them if both fit, otherwise the move is rejected.

### Item anatomy

Every Item is data (JSON) and has:

- **Name** and a one-line flavor text (humor is welcome).
- **Element** tag: Fire, Water, Wood, Metal, Earth or Lightning.
- **Type** tag: Weapon, Charm, Pill, Beast, Flag or Scroll.
- **Footprint** (cells).
- **Tier** (1 to 3).
- **Cooldown** in seconds, and an **effect** that fires when the cooldown completes (damage, heal, shield, buff, debuff, and so on).
- Optional **synergy rule**: a modifier that references one tag and one relationship (adjacent, same row, same column, in range).

### Tags and synergies

- Synergy text always references exactly **one tag and one relationship**. Example: "+20% damage while adjacent to a Fire Item."
- **Element interaction** is deliberately simple: an Item "countered" by an adjacent opposing element receives a reduced bonus, with no hidden multipliers. The counter wheel is Wood > Earth > Water > Fire > Metal > Wood, with Lightning neutral (tune).
- Each Path boosts its own Type: Sword boosts Weapon, Alchemy boosts Pill, Formation boosts Flag, Mage boosts Scroll. Charm and Beast are cross-Path Types.

### Tiers

- Every Item has **3 Tiers**, shown by a star count and frame color. Higher Tiers are stronger and keep the same footprint.
- Any Item can reach Tier 3 through Refinement. There is no rarity gating.

---

## 4. Combat

Combat is deterministic, automatic and real-time-simulated on a fixed tick.

- **Tick:** 0.1 seconds of battle time per simulation step.
- **Item triggers:** each Item in the Backpack runs its own cooldown. When the cooldown completes, the effect fires and the cooldown restarts. If several Items fire on the same tick, they resolve in reading order (left to right, top to bottom). Mage Path rules may change that order (section 6).
- **The Cultivator and the enemy** each have health, and may have armor or shield. Enemies also run cooldown-based attacks or abilities.
- **Victory** comes when the enemy health reaches 0. **Defeat** comes when the Cultivator reaches 0.
- **Stalemate protection ("Tribulation Pressure"):** after **40 seconds** of battle time, both sides take escalating damage each second, so no fight lasts longer than about 60 seconds (tune).
- **Player control:** none mid-battle. The player chooses a speed of 1x, 2x or 4x, or **Skip** to jump to the result.
- **Debrief:** after every fight, the player sees a damage breakdown with one bar per Item (damage dealt, healing done, damage prevented) and a short note on what ended the fight.

---

## 5. Refinement and Recipes

### Tier Refinement

- **Three identical Items of the same Tier** (same Item, wherever they are) combine into one Item of the next Tier. Tier 3 is the maximum.
- Refinement can be done in the Arrange phase. The refined Item is placed where the player chooses, within the Backpack, subject to its footprint.
- Shop Tier odds shift by Round: mostly Tier 1 early, with a chance of Tier 2 from about Round 5. **Tier 3 never appears in the shop**; it is earned.

### Recipes

- A **Recipe** combines **two specific, different Items** into one **evolved Item**.
- Recipes are **hidden** until first crafted, then recorded in the Collection Log. When the player first owns both ingredients of an undiscovered Recipe, a subtle glow and "?" marker hints that something is possible.
- Evolved Items **start at Tier 2** and can still be Refined to Tier 3.
- **No Recipe chaining at launch.** An evolved Item is never an ingredient. This keeps the combinatorics testable.
- Target: about **10 Recipes** in the full game.

---

## 6. Paths

At the start of each Run the player chooses a **Path**. A Path does two things: it boosts its own Item Type, and it changes **one grid rule** that is stated in one sentence.

| Path | Boosted Type | Grid rule | Unlock |
|---|---|---|---|
| **Sword** | Weapon | **Lines:** Items in the same row or column that share a Type or Element chain bonuses along the line | Start |
| **Alchemy** | Pill | **Clusters:** connected groups of Items sharing a tag grow stronger, and chain reactions trigger when a Pill fires | 5 Bosses defeated |
| **Mage** | Scroll | **Range and order:** Scroll effects can target a distant Item, and the cooldown trigger order runs from the top-left corner, so placement controls timing | 15 Bosses defeated |
| **Formation** | Flag | **Patterns:** specific Flag arrangements (symmetry, rings, diagonals-of-Flags) grant fixed bonuses | 30 Bosses defeated |

Design rules for Paths:

- A Path rule must change **how the player arranges Items**, not only which Items appear.
- Each Path's rule must be learnable in one Run.
- Each Path has about 15 Items at full launch, plus shared neutral Items.
- Further Paths (for example beast tamer, body cultivation) are post-launch ideas.

---

## 7. Breakthroughs and Boons

A **Breakthrough** happens after Rounds 4 and 8 (after the Boss is beaten).

1. The Backpack **unlocks about 4 more cells**.
2. The Cultivator is **fully healed**.
3. The player picks **1 of 3 random Boons**.

**Boons** are Path-flavored upgrades, a mix of grid-rule changes and flat bonuses. Examples:

- Sword: "Line bonuses also apply along the perpendicular line."
- Alchemy: "Pills in a cluster of 4 or more fire 20% faster."
- Mage: "Scroll range increases by 1."
- Formation: "One Flag pattern bonus is doubled."
- Any Path: "+15 maximum health," "reroll is free this Round," and similar flat bonuses.

---

## 8. Enemies, Bosses and Rivals

### Enemy families

Five families, about **4 enemies per family** at launch (20 total):

| Family | Flavor |
|---|---|
| Beasts | Fast, straightforward attackers |
| Spirits | Evasive, with debuffs |
| Demons | High damage, self-damaging abilities |
| Constructs | Armored, slow, with shields |
| Rival Disciples | Mixed, mirror simple player builds |

Early Rounds use a single enemy. Later Rounds use small groups (2 to 3).

### Bosses

Each Boss has **one named mechanic** that checks a different part of the build. Launch concepts:

- **Boss 1:** a Tribulation that punishes slow damage (rising damage over time).
- **Boss 2:** an enemy that heals on a timer (needs burst damage or anti-heal).
- **Boss 3:** a reflecting enemy (punishes a single giant hit and rewards spread damage).

Endless bosses reuse and combine these mechanics.

### Rivals

A **Rival** is a scripted opposing Cultivator, fought at milestone Rounds (6 and 10). A Rival's Backpack is a real build the player could have made, shown to the player after the fight. Rivals double as teaching: they demonstrate a synergy.

### Scaling

- Enemy strength scales on a smooth curve tuned so that a **"decent" build clears Round 12 about 50% of the time** (tune with the simulator).
- **Endless** continues the curve at a steeper rate, with a Boss every 4 Rounds after Round 12.

---

## 9. In-run economy

- **Spirit Stones** are the only in-run currency, earned after each fight. Starting amount about **10** (tune); income per Round grows with the Round number.
- The **shop** shows **5 Items** per Round. Items are bought by dragging or tapping.
- **Reroll:** one free reroll per Round. Extra rerolls cost **1 Spirit Stone, increasing by 1 each time within a Round** (tune).
- **Sell:** Items sell back for **half** their cost (rounded down).
- **Prices** scale with Tier. Starting values: Tier 1 about 3, Tier 2 about 6 (tune).
- **No hero XP.** All power comes from Items. The Backpack is the whole build.
- Healing Items (potions) are sold in the shop alongside other Items.

---

## 10. Meta-progression

**Unlocks only. No permanent power.** This preserves fairness and keeps the loop skill-based.

- **Insight** is the meta currency, earned from Runs (more for deeper Rounds and victories) and from discoveries (a first-time Recipe, a first-time Item). It is spent on unlocks.
- **Unlockables:** Items (bought with Insight, a few at a time over the first 20 Runs), Paths (at 5, 15 and 30 **Bosses defeated** in total across all Runs), and cosmetics.
- **Collection Log:** a persistent record of every Item and Recipe discovered, with flavor text and stats.
- **Partial rewards:** a Run that ends in defeat still pays Insight scaled by the deepest Round reached.

### Daily Check-In

- **7-day cycle** that resets after day 7. Missing a day does **not** break progress or reset the cycle.
- Days 1 to 6 give Insight. Day 7 gives a **cosmetic** (a Backpack skin or Cultivator outfit).
- Uses the device clock. Cheating it is accepted, since this is a single-player personal game.

---

## 11. UX and screen flow

Screens: **Home, Path Select, Round (shop and Backpack), Battle, Breakthrough, Run Summary, Collection Log, Settings.**

### Round screen (portrait)

- **Top:** Cultivator stats (health, Spirit Stones, Round number).
- **Middle:** the Backpack grid.
- **Bottom (thumb reach):** the shop strip, with buy, reroll and sell controls.
- **Interactions:** drag to place, tap to rotate, long-press for Item details. Info screens exist for every Item, Path and Breakthrough Boon.

### Battle screen

- The Cultivator and enemy sprites face each other, with the Backpack visible so Items flash when they fire.
- Controls: speed toggle (1x, 2x, 4x) and Skip.
- After the fight: the damage breakdown.

### Run Summary

Shows the result, rewards, the Backpack at the end of the Run, and the **Run seed**.

### Tutorial

A minimal guided first Run with 3 to 4 tooltips (drag an Item, rotate, start battle, Refinement). Everything else is reachable through in-game info screens.

### Settings

Haptics toggle, sound toggle, reset save, and basic accessibility (Dynamic Type; element icons use shape as well as color so they are color-blind safe).

---

## 12. Art, audio and haptics

- **Art:** pixel-art style. The first playable uses **placeholder art** (colored tiles, text labels, SF Symbols). M7 replaced it with original pixel sprites stored as data (see 14h). Art is data-driven so swapping does not require code changes.
- **Audio:** silent in the first playable. M7 added synthesized sound effects and one music loop, with sound and music toggles (see 14h).
- **Haptics:** included from the first playable (placement, Refinement, big hits).
- **Language:** English only.

---

## 13. Technical design

### Platform and install

- Native **Swift**, SwiftUI for menus, the Backpack grid and the shop. A small SpriteKit view may be used for the battle scene.
- Installed on the developer's own iPhone via Xcode with a free Apple ID (7-day expiry, reinstall weekly). The paid developer program is optional later.

### Architecture

- **`GameCore`**: a pure Swift package with **no UIKit, SwiftUI or SpriteKit imports**. It holds the grid, adjacency, cooldowns, Refinement, Recipes, shop, economy, battle simulation and Run state.
- **App target:** a thin SwiftUI layer that renders `GameCore` state and sends player actions to it.
- **`Simulator`**: a command-line target that depends only on `GameCore`. It runs thousands of Runs headlessly with a build heuristic.
- See ADR 0001 and 0002.

### Determinism

- Each Run has a **single seed**. Shop rolls, enemy picks, Boon offers and tie-breaks all use a seeded random number generator.
- Battles are deterministic: the same Backpack, enemy and seed produce the same result.
- The seed is shown on the Run Summary. A "daily seed" Run is a post-launch idea.

### Content pipeline

- All content (Items, Recipes, enemies, Bosses, Boons, Paths, shop tables) is **JSON** in `Content/`, loaded at startup. Adding an Item should never require a code change.
- Content is validated by tests (every Recipe references real Items, every Item has a valid footprint and tags, and so on).

### Persistence

- **Versioned JSON files** in the app's documents folder: `run.json` (mid-Run save), `meta.json` (unlocks, Insight, Collection Log, Daily Check-In state), `settings.json`.
- Every file carries a **schema version** from day one so renamed or changed content can migrate.
- No network, no accounts. iCloud device backup covers the documents folder automatically.

### Testing and balance

- **Unit tests** for grid placement, adjacency, cooldown order, Refinement, Recipes and economy.
- **Determinism tests:** the same seed gives the same Run.
- **Simulator:** runs batches of Runs, reports win rate by Path, Round-by-Round death rates and per-Item contribution, to find overpowered or useless Items.

---

## 14. Scope and roadmap

### First playable (milestone 1)

- **Sword Path only**
- Rounds 1 to 12 (no Endless yet)
- **25 Items**
- Tier Refinement (no Recipes yet)
- Placeholder art, haptics, no audio
- Save and resume
- The battle simulator

### Build order after the first playable

1. Daily Check-In and Collection Log
2. Recipes
3. Remaining Paths, one at a time (Alchemy, then Mage, then Formation)
4. Endless
5. Real art, audio, polish

### Suggested milestones

| Milestone | Deliverable |
|---|---|
| M0 | Project scaffold: Swift package `GameCore`, app target, `Simulator` target, CI-free local test run, empty content folder |
| M1 | Grid and Items: placement, rotation, adjacency, JSON loading, unit tests |
| M2 | Combat engine: cooldowns, effects, deterministic battle, damage breakdown, Simulator runs a battle |
| M3 | Run loop: shop, economy, Rounds 1 to 12, enemies, Bosses, health, Breakthroughs (headless first) |
| M4 | SwiftUI shell: Round screen, battle view, Run Summary, save and resume. **First playable.** |
| M5 | Meta: Insight, unlocks, Collection Log, Daily Check-In |
| M6 | Recipes, then Alchemy, Mage and Formation Paths |
| M7 | Endless, real art, audio, polish (done, see 14g and 14h) |

---

## 14a. Provisional decisions for the first build

The first build needed answers the GDD did not give. These are **provisional**: each is a starting choice to review, not a settled decision. Numbers live in `Content/balance.json`.

**Rules**

- **Sword Lines:** Items that touch side by side along a row (or column) and share a Type or Element with the Item they touch form a Line. Each Item gains **+8% power** (tune) per other Item in its row Line and column Line.
- **Path boost:** the Path's Type gets **+15% power** (tune). "Power" multiplies every effect amount (damage, shield, heal, burn).
- **Countering:** an Item next to an Item whose Element counters it gets **half** its earned bonuses (synergies, auras, Lines). Path and Boon bonuses are not reduced.
- **Tiers:** Tier 2 and 3 multiply effects and bonuses by **2.2** and **4.5** (tune). Prices double per Tier (3, 6, 12).
- **Refinement is automatic:** the moment three identical Items of the same Tier are owned, they Refine into the oldest copy's spot. Buying the third copy works even with no room.
- **No holding area:** a bought Item goes to the first spot it fits; if none fits (and it does not complete a set), the purchase is refused.
- **Breakthrough cells:** fixed, not chosen. Breakthrough 1 unlocks the left column (rows 1 to 4), Breakthrough 2 the right column.
- **Burn:** each second, every burn stack deals 1 damage (ignores armor), then one stack fades.
- **Armor:** flat reduction per hit, minimum 1. **Reflect** (Boss 3): hits of 45 or more reflect 25% back (raised from 40 in M6, see 14c).
- **Single-use Items** (pills) fire at battle start and are removed after that battle. (M6: most Alchemy Pills fire on a cooldown and stay; see 14d.)
- **Groups:** single-target effects hit the first living enemy; "all enemies" effects hit every one.
- **Tribulation Pressure:** from second 41, both sides take 2 damage per second past 40 (2, 4, 6...), ignoring shield. Hard stop at 120s counts as a defeat.
- **Winning heals 15%** of maximum health (raised from 10% by the Simulator).
- **Rivals** are not in the first build; Rival Disciples appear as ordinary enemies.

**Balance (Simulator, 100+ Runs with the AutoPlayer heuristic):** **38%** win rate over 200 Runs (target 40 to 60%). Most Runs that fail die to Boss 3 or the Round 11 groups. Battle time is about 60s per Run at 1x, so Run length is dominated by shopping time; it has not been timed by a person yet.

## 14b. M5 decisions (meta-progression)

Decided with the developer on 2026-11-21. Numbers live in `Content/balance.json`, `Content/items.json` and `Content/cosmetics.json` and are **(tune)**.

- **Item unlocks are bought with Insight.** 13 Items are available from the start; the other 12 cost 10 to 35 Insight each and are unlocked from the Collection Log. An unlocked Item can appear in the shop from the next Run (each Run fixes its shop pool when it starts).
- **Path unlocks count Bosses defeated** in total across all Runs (5, 15, 30), not completed Runs. Alchemy, Mage and Formation show "Unlocked, coming in a later update" until M6 builds them.
- **Insight per Run:** 2 per Round cleared, 5 per Boss defeated, 15 for victory. Defeats and abandoned Runs still pay for Rounds cleared and Bosses beaten (partial rewards). **Discovery:** 2 Insight the first time each Item is bought. Starting a new Run while one is saved abandons the saved one.
- **Daily Check-In:** days 1 to 6 give 5, 5, 8, 8, 10 and 12 Insight; day 7 gives the next Backpack theme not yet owned (20 Insight once all are owned). One claim per calendar day on the device clock.
- **Cosmetics are Backpack color themes** until real art (M7): background, panel, cell and accent colors, chosen on the Themes screen. 1 starting theme, 4 to earn.
- **Collection Log** shows every Item: undiscovered locked ones as "???" with their cost, discovered ones with times bought and best Tier. Recipes are listed below the Items (see 14c).
- **Balance note:** a new player (13 starting Items) wins about **25%** of simulated Runs against 38% with all 25 Items, so unlocking Items currently adds some power through variety. Worth revisiting against the "no permanent power" pillar.

## 14c. M6 decisions: Recipes

Decided with the developer on 2026-11-21. Recipes are in `Content/recipes.json`; evolved Items are in `Content/items.json` with `"evolved": true`. Numbers are **(tune)**.

- **Crafting is by placement.** A Recipe Refines the moment its two ingredients sit **adjacent** in the Backpack (after a buy, move or rotate). It is automatic, like Tier Refinement, so a player who does not want it keeps the ingredients apart.
- **Tiers:** ingredients can be any Tier. The evolved Item is one Tier above the higher ingredient, at least Tier 2 and at most Tier 3.
- **Placement:** the evolved Item covers the older ingredient's cell if it fits, else the other ingredient's, else the first free spot. If it fits nowhere, nothing happens.
- **Order:** Tier sets Refine first, then Recipes, repeating until nothing changes. Three identical evolved Items Refine by Tier as usual.
- **Evolved Items** never appear in the shop, are never unlocked with Insight, and are never ingredients (no chaining). Recipe ingredients may be locked Items.
- **Hints:** when both ingredients are owned but apart, both glow with a "?" (undiscovered) or a sparkle (discovered). The Item details say "something resonates" for undiscovered Recipes and name the partner for discovered ones.
- **Discovery:** **5 Insight** the first time each Recipe is crafted. The Collection Log lists every Recipe, as "??? + ???" until crafted.
- **Count:** 6 Recipes now, built from Sword Path and neutral Items. About 4 more arrive with the Alchemy, Mage and Formation Items, for about 10 in total.

| Recipe | Ingredients | Evolved Item |
|---|---|---|
| Honed Jian | Rusty Jian + Whetstone | Metal Weapon: fast hits, faster per Weapon in the same row |
| Phoenix Edge | Flame Edge + Fire Crow | Fire Weapon: damage and burn, more burn per adjacent Fire Item |
| Storm Saber | Thunder Saber + Wind Slash Talisman | Lightning Weapon: damage to all enemies, fires adjacent Weapons once per battle |
| Living Staff | Bamboo Staff + Vine Charm | Wood Weapon: damage and healing, more healing per adjacent Wood Item |
| Phantom Dagger | Flying Dagger + Ghost Needle | Metal Weapon: fast hits, faster next to Metal |
| Thousand Cuts Canon | Sword Scripture + Hundred Cuts Manual | Metal Scroll: speeds Weapons in its column and adjacent to it |

**Balance (Simulator, 300 Runs on the same seeds):**

| | All Items | Starting Items |
|---|---|---|
| Before Recipes | 38% | 27% |
| Recipes as first drafted | 31% | 19% |
| **Tuned (shipped)** | **49%** | **32%** |

- Recipes made the middle of a Run stronger (more Runs reach Round 12) but doubled the number of Items hitting for 40 or more, so Boss 3's reflect killed almost every Run. At Round 12, about 92 of 98 damage taken was reflected.
- **Honed Jian** was the main cause: its per-Weapon damage bonus and damage aura pushed it and its neighbors past the threshold. It now gains **speed** per Weapon in the same row and has no aura. It is still the strongest evolved Item by damage.
- **Boss 3's reflect threshold** rose from **40 to 45**. At 40 it punished nearly every late build, not "a single giant hit"; 45 keeps it the main Round 12 threat. 50 gave 60% (top of the target) and 60 gave 72%.
- Starting-Items Runs are still below the 40 to 60% target (see the 14b note on unlocks adding power through variety).
- Living Staff and Thousand Cuts Canon are rarely crafted or used; worth a look when the other Paths add Recipes.

## 14d. M6 decisions: Alchemy Path

Decided with the developer on 2026-11-22. Numbers are **(tune)**.

- **Clusters:** a Cluster is an orthogonally connected group of Items that **all share one tag** (the same Element or the same Type), in any shape. Each Item gains **+4% power** per other Item in its largest Cluster. Unlike Sword Lines, the tag cannot change along the group, so Clusters reward tight one-tag blobs. Cluster power is an earned bonus, so it is halved on a countered Item.
- **Chain reactions:** when a Pill fires on its own (its cooldown or battle start), every cooldown Pill connected to it through adjacent Pills **echoes**: it fires at **35% power**. A Pill echoes **at most once per its own cooldown**, an echo does not reset its cooldown, and an echo starts no chain of its own. Battle-start Pills never echo; they fire once, at full power, and set off the chain. So a Pill's chain bonus is capped at +35% of its output however big its group grows.
  - *Why:* the first version made chained Pills fire and restart their cooldowns, so a group fired together at the pace of its fastest Pill (96% simulated win rate). Echoes without a limit grow with the square of the group size (95%+ at any echo power). The developer chose the once-per-cooldown limit on 2026-11-22.
- **Pills:** most Alchemy Pills fire on a cooldown and stay in the Backpack. Golden Core Pill is a single-use battle-start Pill that sets off its chain at the start of the fight.
- **Simulator:** `--path alchemy` runs Alchemy; the AutoPlayer values Clusters and echoes.
- **Items:** 12 Alchemy Items. 6 come with the Path (Qi Condensing Pill, Fire Pill, Thunder Pellet, Iron Bone Pill, Alchemy Furnace, Herb Basket); 6 cost 15 to 25 Insight (Venom Pill, Golden Core Pill, Cauldron Toad, Thousand Herbs Manual, Nine Turn Elixir, Cinnabar Pill). Path Items can only be unlocked once their Path is unlocked.
- **Recipes:** Fire Pill + Thunder Pellet make **Thunderfire Pill**; Qi Condensing Pill + Herb Basket make **Spirit Spring Pill**. That brings the total to 8.
- **Boons:** Dense Clusters (Cluster bonuses +50%), Quickened Pills (Pills fire 15% faster), Furnace Mastery (Pills +20% power), Volatile Mixtures (Pills +2 damage). The four neutral Boons are offered too.
- **Paths in content:** each Path names its grid rule (`lines`, `clusters`, `range`, `patterns`) in `paths.json`, so the rules no longer depend on a Path's id.

**Balance (Simulator, 300 Runs, AutoPlayer):**

| Alchemy version | All Items | Starting Items |
|---|---|---|
| First draft (chain restarts cooldowns, Cluster +8%) | 96% | 95% |
| Alchemy Items with no grid rule | 22% | |
| **Tuned (shipped)** | **40.7%** | **52.3%** |
| Sword, for comparison | 48.7% | 32.0% |

- Tuning, in order of effect: the echo rule above (35% power, once per cooldown); **halved healing and shields** on every Alchemy Item, since sustain let Alchemy outlast Tribulation Pressure and arrive at Boss 3 near full health; Cluster bonus **8% to 4%**, since every Pill shares the Pill tag and a Backpack of 1x1 Pills formed one huge Cluster; **Thunderfire Pill** damage to all 3 to 2 and cooldown 2.0s to 3.0s.
- Alchemy is within 10 points of Sword with all Items, which meets the "Paths within 10%" goal so far.
- Starting-Items Alchemy is stronger than all-Items Alchemy: a smaller shop pool repeats Fire Pill and Thunder Pellet, so Tier Refinement and Thunderfire Pill come more often. The opposite of Sword's pattern; worth watching as more Items unlock.
- Alchemy's many small hits never trigger Boss 3's reflect, which is by design (Boss 3 rewards spread damage). Its Runs die earlier instead, mostly at Rounds 8, 10 and 11.
- **Run length:** Alchemy battles total about 100 to 125 seconds per Run at 1x, about twice Sword's 50 seconds, because echoes and healing stretch fights. Check that a real Run still fits the 10 +/- 2 minute target.

## 14e. M6 decisions: Mage Path

Decided with the developer on 2026-11-22. Numbers are **(tune)**.

- **Range:** on the Mage Path, every "adjacent" rule on a **Scroll** (its auras, its synergies, and "fire adjacent Items") reaches any Item within **3 steps**, counted cell to cell without diagonals (first drafted as 2). Plain adjacency is a Range of 1. Other Types keep plain adjacency, and countering and Recipes always use plain adjacency.
- **Head Start:** at battle start, each cooldown Item begins with part of its cooldown charged: **55%** in the top-left corner, **10% less per step** away, never below 0. The corner is the top-left of the **unlocked** region (the Backpack's real corner starts locked), so it moves when a Breakthrough unlocks the left column. Slow, heavy Items want the corner; Scrolls can sit further out because Range lets them still reach.
- **Items:** 12 Mage Items, mostly Scrolls. 6 come with the Path (Fireball Scroll, Ice Lance Scroll, Spirit Ink Scroll, Echo Scroll, Arcane Focus, Mana Spring); 6 cost 15 to 25 Insight (Chain Lightning Scroll, Barrier Scroll, Meteor Scroll, Healing Sutra, Star Chart, Paper Crane).
- **Recipe:** Fireball Scroll + Ice Lance Scroll make **Steam Burst Scroll**, for 9 in total. Formation adds the 10th.
- **Boons:** Far Sight (Range +1), First Strike (every Head Start +20%), Arcane Power (Scrolls +20% power), Quick Casting (Scrolls fire 15% faster).

**Balance (Simulator, 300 Runs on the same seeds, AutoPlayer):**

| Path | All Items | Starting Items | Battle time per Run |
|---|---|---|---|
| Sword | 48.7% | 32.3% | 50s |
| Alchemy | 40.7% | 52.3% | 101s |
| **Mage (shipped)** | **40.3%** | **56.7%** | 91s |
| Mage first draft (Range 2, Head Start 50%) | 30.7% | 45.3% | 89s (150 Runs) |

- **Range 2 to 3** was the lever that helped with all Items: Scrolls could not reach enough to matter in a full Backpack. More Scroll damage alone barely moved the win rate.
- **Head Start 50% to 55%:** Head Start is a strong lever with starting Items (70% gave 78%), so it moved only a little.
- All three Paths are within 8.4 points of each other with all Items, which meets the "within 10%" goal so far. Sword with starting Items (32%) is still below the target, as at M5.
- **Steam Burst Scroll** (the Mage Recipe) deals about 3 times the damage of any other Mage Item and is held in most winning Backpacks. Worth a look if Mage depends on it too much.

## 14f. M6 decisions: Formation Path

Decided with the developer on 2026-11-22. Patterns are in `Content/patterns.json`; numbers are **(tune)**.

- **Patterns** (each counts at most once, however many copies the Backpack forms):
  - **Diagonal:** 3 or more Flags corner to corner in a diagonal line (either direction). Every Item fires **10% faster**.
  - **Ring:** Flags on every side of one non-Flag Item (every orthogonal neighbor cell of the Item holds a Flag). Backpack edges and locked cells do not close a Ring. That Item gains **+60% power**; if several Items are ringed, the first in reading order gets it.
  - **Mirror:** 2 or more Flags, and every Flag cell has a Flag at its mirror image across the center of the unlocked region (left to right). Start every battle with **15 shield**. The center moves when a Breakthrough unlocks a column.
- Pattern bonuses are fixed: they are not earned bonuses, so countering does not halve them.
- **Flags** are small and mostly cheap (2 to 3 Spirit Stones), 1x1, some passive with an aura and some with a weak cooldown effect. Their main value is completing Patterns. Non-Flag Formation Items (Array Core, Five Element Array, Bronze Gong, Guardian Lion) are what a Ring is for.
- **Items:** 12 Formation Items. 6 come with the Path (Command Flag, War Banner, Ward Flag, Wind Pennant, Array Core, Bronze Gong); 6 cost 15 to 25 Insight (Healing Flag, Thunder Flag, Signal Fire Flag, Tiger Banner, Guardian Lion, Five Element Array).
- **Recipe:** Command Flag + Ward Flag make **General's Standard**, the 10th Recipe and the GDD's target.
- **Boons:** True Diagonal, Iron Ring and Still Lake (each doubles one Pattern), Battle Standard (Flags +20% power).
- The Round screen shows which Patterns are active, and Help lists them.

**Balance (Simulator, 300 Runs on the same seeds, AutoPlayer). All four Paths, end of M6:**

| Path | All Items | Starting Items | Battle time per Run |
|---|---|---|---|
| Sword | 48.7% | 32.3% | 50s |
| Alchemy | 41.3% | 52.0% | 102s |
| Mage | 41.0% | 56.7% | 91s |
| **Formation (shipped)** | **40.7%** | **55.3%** | 85s |
| Formation first draft | 26.7% | 58.0% | 95s (150 Runs) |

- All four Paths are within **8 points** of each other with all Items, which meets the GDD's "within 10%" goal in simulation. Sword with starting Items (32%) is still below the target, as at M5.
- **Why the first draft was weak with all Items:** Formation depends on owning several Flags, and the full shop pool adds 12 Items that compete with Flags, so Patterns formed less often (Ring in 21% of battles against 40% with starting Items). Raising Pattern bonuses or every Flag pushed starting-Items Runs to about 77%.
- **Tuning:** the six Insight-unlock Formation Items (which only appear once unlocked) are **1.5x** stronger, auras and synergies included, and the six Formation Items that come with the Path are **0.9x**. Pattern bonuses are unchanged.
- The AutoPlayer forms Patterns by moving one Item at a time; it found a Diagonal in 57% of battles, a Ring in 21% and a Mirror in 24% (all Items). A person may form them more often, so Formation may play stronger than simulated.
- The AutoPlayer now also values start-of-battle shield (Mirror, and the Golden Bell Boon); that moved Alchemy and Mage by under 1 point.

## 14g. M7 decisions: Endless

Decided with the developer on 2026-11-22. Numbers live in `Content/balance.json` (`endless`) and `Content/enemies.json` and are **(tune)**.

- **The choice:** beating Boss 3 no longer ends the Run. The player picks **Cash Out** or **Enter Endless**. Once in Endless, Cash Out is offered in every shop and after every Endless Boss.
- **Rewards:** Cash Out keeps everything. Falling in Endless (or abandoning) keeps the victory bonus and all Insight from Rounds 1 to 12, but only **50%** (rounded down) of the Insight earned in Endless. Endless pays the usual 2 per Round cleared and 5 per Boss. The Run Summary shows what was lost.
- **Ordinary Endless Rounds** draw a group from the Round 9 to 11 encounters.
- **Scaling:** past Round 12, enemy health and damage scaling grows **2x** faster per Round (each Endless Round counts as 2 Rounds of scaling). Bosses still ignore scaling up to Round 12; after it they grow at the same relative rate as other enemies.
- **Endless Bosses** every 4 Rounds (16, 20, 24...) cycle through three Bosses, each one an original Boss with the next one's mechanic added: **Greater Heavenly Tribulation** (Rising Thunder + Shedding Skin), **Jade Serpent Empress** (Shedding Skin + Mirror Skin), **Mirror Sovereign Ascendant** (Mirror Skin + Rising Thunder). The cycle repeats, stronger each time.
- **After an Endless Boss:** a full heal and a choice of 1 of 3 Boons, with no new cells. Once no Boons are left, only the full heal.
- **Saves:** Endless adds optional fields to `run.json`, so older saves still load (schema version unchanged).
- **Simulator:** `--endless` carries winning Runs on into Endless until they fall.

**Balance (Simulator, 300 Runs on the same seeds, all Items, `--endless`):** win rates are unchanged from 14f. Where the winning Runs fall:

| Path | Winners | Fall at 13 | 14 to 15 | 16 to 19 | 20 | 21+ | Deepest |
|---|---|---|---|---|---|---|---|
| Sword | 146 | 54 | 49 | 12 | 30 | 1 | 23 |
| Alchemy | 124 | 28 | 56 | 35 | 0 | 5 | 26 |
| Mage | 123 | 23 | 41 | 32 | 3 | 24 | 39 |
| Formation | 122 | 35 | 53 | 30 | 1 | 3 | 22 |

- About **two thirds** of winning Runs fall by Round 15, in their first 3 Endless Rounds (about half for Mage). Round 13 is the steepest step, since it adds two Rounds of scaling at once.
- The first Endless Boss (Round 16) almost never ends a Run, so it is weaker than the ordinary Rounds around it. Worth tuning up.
- **Jade Serpent Empress** (Round 20) ends almost every Sword Run that reaches it, through Mirror Skin, as Boss 3 does. The other Paths spread damage and pass it.
- Mage goes deepest (some Runs reach Round 30 or more).

## 14h. M7 decisions: art, audio and polish

Decided with the developer on 2026-11-22.

- **Art is original pixel art, stored as data.** Instead of a downloaded CC0 pack, every Item, enemy and Path Cultivator has a 16x16 sprite in `Content/sprites.json`: rows of characters keyed into one shared 23-color palette (`.` is transparent), so the set stays consistent. The app draws them with hard pixel edges. `tools/make_sprites.py` draws the sprites from simple shapes with an automatic dark outline and writes the JSON plus a preview sheet. Content tests require a sprite for every Item, enemy and Path; a missing one falls back to the old symbols in the app.
- **Where sprites appear:** Backpack tiles (a rectangular Item gets one sprite across its whole footprint; other shapes get it in the cell nearest the center), shop cards, Item details, the Collection Log, Path Select and the battle arena. Tiles keep a small Element symbol so they stay color-blind safe; the Item's name moves to its details.
- **Battle arena:** the Cultivator faces the enemies, which are mirrored to face back. Sprites shake and tint when hit, lunge when they act, and fall over when beaten.
- **Audio is synthesized at runtime** from `Content/sounds.json`: 15 short effects (buy, sell, reroll, place, rotate, Refinement, Recipe, refused, fight, hit, hurt, victory, defeat, Boon, Cash Out) described as tones (wave, pitch slide, length, delay, volume), and one 8-bar music loop in D minor pentatonic with a melody and a bass voice. The app uses the ambient audio session, so it mixes with other audio and respects the silent switch. Battle hits are rate-limited so fast builds do not turn into noise.
- **Settings** (Home, gear icon): haptics, sound effects and music toggles, replay the tutorial tips, and reset all progress (with a confirmation). Saved as versioned `settings.json`; missing keys take defaults.
- **Tutorial:** four tips in a banner above the Backpack, in order: buy and drag, rotate, fight, Refinement (from Round 2). Each goes away when the player does what it says or taps "Got it". Players who had already finished a Run before M7 start with the tips done.

## 15. Success criteria

**First playable**

- A full Run takes **10 +/- 2 minutes**.
- The simulator shows the Sword Path winning **about 40 to 60%** of Runs with a reasonable build heuristic.
- **No crashes** across 1,000 simulated Runs.
- The developer can finish a Run **without reading documentation**.

**Full game**

- All four Paths within **10% win rate** of each other in simulation.
- The developer **voluntarily opens the game several times a day for two weeks**.

---

## 16. Post-launch ideas (not committed)

Daily seed Run, achievements, additional Paths (beast tamer, body cultivation), Recipe chaining, more cosmetics, a light story layer beyond flavor text, Android port.

---

## Appendix A: Draft sample Items (Sword Path first playable)

These are placeholders to bootstrap the content files. Numbers are **(tune)**.

| Item | Element | Type | Footprint | Cooldown | Effect | Synergy |
|---|---|---|---|---|---|---|
| Rusty Jian | Metal | Weapon | 1x2 | 2.0s | 6 damage | +2 damage per Weapon in the same row |
| Flying Dagger | Metal | Weapon | 1x1 | 1.5s | 3 damage | +20% speed when adjacent to a Metal Item |
| Heavy Broadsword | Metal | Weapon | 2x2 | 4.0s | 22 damage | None (raw power) |
| Wind Slash Talisman | Lightning | Charm | 1x1 | 3.0s | 5 damage to all enemies | Triggers an adjacent Weapon's cooldown early (once per battle) |
| Jade Pendant | Earth | Charm | 1x1 | none | Passive: +10 max health | +5 more if in a corner |
| Minor Healing Pill | Wood | Pill | 1x1 | single-use | Heal 15 once at battle start | None |
| Qi Gourd | Water | Charm | 1x2 | 5.0s | Gain 8 shield | +4 shield per adjacent Water Item |
| Fire Crow | Fire | Beast | 1x1 | 2.5s | 4 fire damage, applies burn | +1 burn per adjacent Fire Item |
| Whetstone | Earth | Charm | 1x1 | none | Passive: adjacent Weapons +2 damage | Stacks per Whetstone |
| Sword Scripture | Metal | Scroll | 1x2 | none | Passive: Weapons in the same column attack 10% faster | None |

Target for the first playable: 25 Items, with about 8 to 10 neutral Items that work in any Path.
