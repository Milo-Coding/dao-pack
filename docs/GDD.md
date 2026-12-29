# Dao Pack: Game Design Document

Working title. Version 0.2. Terminology follows [`CONTEXT.md`](../CONTEXT.md); use those terms exactly.

Numbers marked **(tune)** are starting values chosen to get a first playable running. The battle simulator (see section 13) is the tool for replacing them with real ones.

---

## 1. Overview

**Dao Pack** is a solo, offline roguelike auto-battler for iOS, also playable in a web browser (14ae). Between fights the player shops for Items and arranges them in a Backpack grid. Then the Cultivator fights automatically, and the quality of the arrangement decides the result.

- **Platform:** iPhone, portrait, one-handed play. Native Swift.
- **Audience:** the developer, for personal enjoyment. No store release, no monetization, no accounts.
- **Run length:** about 10 minutes, with an optional Endless continuation.
- **Play pattern:** several short sessions a day, roughly two hours apart.
- **Tone:** lighthearted anime adventure with cultivation (xianxia) flavor. The theme applies where it fits (Sects, Breakthroughs, Tribulation Bosses) and standard fantasy and anime tropes fill the rest.

### Core fantasy

"I'm the genius who assembled an absurdly powerful build out of junk."

### Design pillars

1. **Arrangement is the skill.** Where an Item sits matters as much as which Item it is. The player cannot act mid-battle, so all skill is expressed in the Backpack.
2. **Every Run produces a distinct build.** Random shops, Sect choice, Recipes and Boons push each Run in a different direction.
3. **Losses teach, not frustrate.** Every defeat shows why it happened (damage breakdown), progress persists through unlocks, and there are no timer-only or resource-wall losses.

### Out of scope for the first version

Online features, PvP, monetization, accounts, achievements, localization, a narrative campaign, Android.

---

## 2. Run structure

A **Run** is 18 **Rounds** (from M14, see 14k). Each Round has three phases:

1. **Shop:** the shop offers Items. The player buys, sells, rerolls, stores Items in the Storage Ring and buys Backpack cells.
2. **Arrange:** the player places, moves and rotates Items freely. The battle can only start from a **Legal Arrangement** (section 3).
3. **Battle:** the Cultivator fights an enemy automatically, or, once per Region, faces a **Fortuitous Encounter** instead.

### Regions

Every 6 Rounds form a **Region**: a themed place with its own enemies, its own Boss and a shop that favors one Element (section 9). A Region has **4 fights**, **1 Fortuitous Encounter** on a seeded Round from its 2nd to its 5th, and its **Boss**. From M43 (14z), one of the 4 fights is a **Rival** at a fixed Round, and the Encounter is planned on the other Rounds. The Run crosses three Regions; each Boss but the last is followed by the Breakthrough, and the next Region's first shop opens as the **Treasure Pavilion** (see 14n). Endless cycles through the Regions again, harder each time (see 14i and 14k).

### Beats

| Rounds | Region | Content |
|---|---|---|
| 1 to 5 | Region 1 | Warm-up fights (single enemies, a pair in the last), a Fortuitous Encounter, and from M43 a **Rival** at Round 2 (14z) |
| 6 | Region 1 | **Boss 1**, then **Breakthrough 1** (Round 7's shop opens as the **Treasure Pavilion**) |
| 7 to 11 | Region 2 | Fights against small groups, a Fortuitous Encounter, and from M43 a **Rival** at Round 9 |
| 12 | Region 2 | **Boss 2**, then **Breakthrough 2** (Round 13's shop opens as the Treasure Pavilion) |
| 13 to 17 | Region 3 | Fights against tougher groups, a Fortuitous Encounter, and from M43 a Rival at Round 15 |
| 18 | Region 3 | **Boss 3** (final) |

### Ending a Run

- **Defeat:** the Cultivator reaches 0 health. The Run ends and pays partial rewards (see section 10).
- **Victory:** beat Boss 3. The player chooses **Cash Out** (keep full rewards) or **Endless**.
- **Endless:** Round 19 onward, uncapped scaling, in 6-Round passes, each with a Fortuitous Encounter, an Endless Boss and a Treasure Pavilion. The player may Cash Out after any Round. Dying in Endless pays rewards based on the deepest Round reached.
- **Quit mid-Run:** the Run is saved and can be resumed. A Run can also be abandoned from the menu (pays partial rewards). A fight pauses when the app leaves the foreground, and reopening the app asks whether to continue the Run (section 14o).

### Cultivator health

- One health pool carries across Rounds. Base maximum **100** (tune).
- Heals: a flat **10%** of maximum health after every won Round, a **full heal** at each Breakthrough, and healing Items (potions are single-use; some Items have passive regeneration during battle).
- At 0 health the Run ends. Bosses do not give a second chance.

---

## 3. Backpack and Items

### The Backpack

- Full size **6 columns by 7 rows** (portrait, from M32; 5 by 6 before). The Run starts with a **4 by 3** unlocked block in the middle (columns 1 to 4, rows 2 to 4). Each Breakthrough unlocks a 5-cell side column (section 7).
- The other **20 cells** (rows 1 and 5 beside the start, then rows 0 and 6) are unlocked one at a time by **buying cells** in the shop with Spirit Stones (section 9). A bought cell must touch an unlocked cell, and a **corner** goes on sale only once its side's Breakthrough column is unlocked (see 14w).
- Cells are either unlocked (usable) or locked (visible but unusable).

### Storage Ring

- The **Storage Ring** holds up to **3** Items (tune) of any footprint, one per slot, beside the Backpack.
- Items in it take no Backpack space and **do nothing in battle**.
- They take part in **no Recipe**, since Recipes need adjacency. A Recipe's result goes to the ring when the Backpack has no room for it (section 5).
- They can be sold from the ring, stay across Rounds and are saved with the Run.
- A bought Item that does not fit where it is dropped, or is dropped on the ring, goes to the ring if a slot is free.

### Items

- An Item occupies a footprint of 1 to 6 orthogonally connected cells: lines, L, T and P shapes, and blocks up to 2 by 3 (from M32, see 14w). Footprint is fixed per Item. **Merging makes an Item bigger:** an Evolved Item covers more cells than its Vessel.
- Items are **rotated** 90 degrees with a **double tap**, in the Backpack or in the shop before buying.
- **Adjacency is orthogonal only.** Two Items are adjacent if any of their cells share an edge. Diagonals do not count.

### Free arrangement and the Legal Arrangement

- While arranging, an Item can be dropped **anywhere on the grid**, even over another Item or on locked cells. Dragging it off the grid sends it to the Storage Ring.
- A **Legal Arrangement** has no overlapping Items and every Item wholly on unlocked cells. The **Fight button is disabled** until the Backpack is legal, and every Item breaking the rule is tinted red.
- Refinement only looks at legally placed Items: an Item that overlaps another or touches a locked cell takes part in no Recipe. (See ADR 0005.)

### Item anatomy

Every Item is data (JSON) and has:

- **Name** and a one-line flavor text (humor is welcome).
- **Element** tag: Fire, Water, Wood, Metal, Earth or Lightning.
- **Type** tag: Weapon, Charm, Pill, Beast, Flag or Scroll.
- **Footprint** (cells).
- **Tier** (1 to 6), fixed per Item (section 3, Tiers).
- **Cooldown** in seconds, and an **effect** that fires when the cooldown completes (damage, heal, shield, buff, debuff, and so on).
- Optional **synergy rule**: a modifier that references one tag and one relationship (adjacent, same row, same column, in range).
- A **sprite** sized to its footprint (section 12).

### Tags and synergies

- Synergy text always references exactly **one tag and one relationship**. Example: "+20% damage while adjacent to a Fire Item."
- **Element interaction** is deliberately simple: an Item "countered" by an adjacent opposing element receives a reduced bonus, with no hidden multipliers. The counter wheel is Wood > Earth > Water > Fire > Metal > Wood, with Lightning neutral (tune).
- Each Sect boosts its own Type: Sword boosts Weapon, Alchemy boosts Pill, Formation boosts Flag, Mage boosts Scroll. Charm and Beast are cross-Sect Types.

### Tiers

- Every Item has one **fixed Tier** from 1 to 6, shown by a star count and frame color, with grade names **Mortal, Spirit, Earth, Heaven, Saint, Immortal** (ADR 0006).
- **Base Items** (sold in the shop) are Tier 1 to 3. **Evolved Items** (made by a Recipe) are Tier 2 to 6.
- Tier does not multiply anything: every Item's numbers are written by hand, as multiples of the Cultivator's **Qi** (damage), **Defense** (shields) or maximum health (heals) (14v, ADR 0008). Tier sets the price (section 9), and a higher Tier shows mostly through added and conditional effects, following 14v's power curve.

---

## 4. Combat

Combat is deterministic, automatic and real-time-simulated on a fixed tick.

- **Tick:** 0.1 seconds of battle time per simulation step.
- **Item triggers:** each Item in the Backpack runs its own cooldown. When the cooldown completes, the effect fires and the cooldown restarts. If several Items fire on the same tick, they resolve in reading order (left to right, top to bottom). Mage Sect rules may change that order (section 6).
- **The Cultivator and the enemy** each have health, and may have armor or shield. Enemies also run cooldown-based attacks or abilities.
- **Victory** comes when the enemy health reaches 0. **Defeat** comes when the Cultivator reaches 0.
- **Stalemate protection ("Tribulation Pressure"):** after **40 seconds** of battle time, both sides take escalating damage each second, so no fight lasts longer than about 60 seconds (tune).
- **Player control:** none mid-battle. The player chooses a speed of 1x, 2x or 4x, or **Skip** to jump to the result.
- **Debrief:** after every fight, the player sees a damage breakdown with one bar per Item (damage dealt, healing done, damage prevented) and a short note on what ended the fight.
  - When one Item fires another (Echo Scroll, Resonance Focus, or a Sword Item that fires adjacent Weapons), everything that firing does is credited to the Item that set it off, not to the Item it fired. Decided by the developer on 2026-11-28.

---

## 5. Refinement and Recipes

Refinement is **by Recipe only** (from M13, ADR 0006). Three identical Items no longer combine.

### Recipes

- A **Recipe** is a **Vessel** and a **Reagent**, **two different Items or two copies of one**, that Refine into one **Evolved Item**. It is crafted automatically the moment the two sit **adjacent** in the Backpack (14c). For two copies, the one placed first is the Vessel.
- The result is **above both ingredients** and **one or two Tiers above the Vessel**, at most Tier 6, and covers **at least as many cells** as the Vessel. Content validation enforces both (14v, ADR 0008).
- **Chains:** an Evolved Item can be an ingredient of a further Recipe, up to **3 steps** from Base Items. A chain crafts in one go when its pieces already sit together. The same pair of Items never makes two different results.
- **Where the result goes:** on the Vessel's cells, growing into free cells (the Reagent's among them) if it is bigger, else any free legal spot, else the **Storage Ring**; with no room anywhere the Recipe **waits**, and both ingredients show a "no room" mark until something is moved, stored or sold.
- Recipes are **hidden** until first crafted, then recorded in the Collection Log. When the player owns both ingredients of a Recipe, both glow, with a "?" while it is undiscovered; a shop offer that would complete a pair is marked too.
- Target: about **40 Recipes**, 8 to 10 per Sect (M16). From M48 every shared Item also has a Recipe on every Sect, which brings the target to about **97** (14ac).

---

## 6. Sects

At the start of each Run the player chooses a **Sect**, then one of that Sect's **Cultivators** (14y). A Sect does two things: it boosts its own Item Type, and it changes **one grid rule** that is stated in one sentence.

| Sect | Boosted Type | Grid rule | Unlock |
|---|---|---|---|
| **Sword** | Weapon | **Lines:** Items in the same row or column that share a Type or Element chain bonuses along the line | Start |
| **Alchemy** | Pill | **Clusters:** connected groups of Items sharing a tag grow stronger, and chain reactions trigger when a Pill fires | 5 Bosses defeated |
| **Mage** | Scroll | **Range and order:** Scroll effects can target a distant Item, and the cooldown trigger order runs from the top-left corner, so placement controls timing | 15 Bosses defeated |
| **Formation** | Flag | **Patterns:** specific Flag arrangements (symmetry, rings, diagonals-of-Flags) grant fixed bonuses | 30 Bosses defeated |

Design rules for Sects:

- A Sect rule must change **how the player arranges Items**, not only which Items appear.
- Each Sect's rule must be learnable in one Run.
- Each Sect has about 15 Items at full launch, plus shared neutral Items.
- Each Sect has 4 Cultivators, sidegrades with their own stats and Innate (14y). The Mage Sect has a fifth, the Satchel Scholar (14y, M38n).
- Further Sects (for example beast tamer, body cultivation) are post-launch ideas.

---

## 7. Breakthroughs and Boons

A **Breakthrough** happens after Rounds 6 and 12 (after the Boss is beaten; the Treasure Pavilion follows in the next Round's shop).

1. The Backpack **unlocks a side column** (5 cells since M32): the left one at Breakthrough 1, the right one at Breakthrough 2. Each also puts its side's two corners on sale.
2. The Cultivator is **fully healed**.
3. The player picks **1 of 3 random Boons**.

**Boons** are Sect-flavored upgrades, a mix of grid-rule changes and flat bonuses. Examples:

- Sword: "Line bonuses also apply along the perpendicular line."
- Alchemy: "Pills in a cluster of 4 or more fire 20% faster."
- Mage: "Scroll range increases by 1."
- Formation: "One Flag pattern bonus is doubled."
- Any Sect: "+15 maximum health," "reroll is free this Round," and similar flat bonuses.

---

## 8. Enemies, Bosses and Rivals

### Enemy families

Five families, **4 enemies per family** (20 total, from M9). Each Region draws its encounters from the families it features plus one **signature enemy** of its own (see 14i):

| Family | Flavor |
|---|---|
| Beasts | Fast, straightforward attackers |
| Spirits | Evasive, with debuffs |
| Demons | High damage, self-damaging abilities |
| Constructs | Armored, slow, with shields |
| Sect Disciples (Rival Disciples before M43) | Mixed; disciples of the Sects other than the player's (14z) |

Early Rounds use a single enemy. Later Rounds use small groups (2 to 3).

### Bosses belong to Regions

Each Region owns its Boss, and the Boss tests one part of the build. If a later version offers more than one Region per slot, every Region for a slot brings a Boss that tests the same thing (for example, the early slot's Boss always punishes slow damage).

### Bosses

Each Boss has **one named mechanic** that checks a different part of the build. Launch concepts:

- **Boss 1:** a Tribulation that punishes slow damage (rising damage over time).
- **Boss 2:** an enemy that heals on a timer (needs burst damage or anti-heal).
- **Boss 3:** a reflecting enemy. From 14n, Mirror Skin has a seeded 50% chance (tune) to bounce each burn applied to it onto the Cultivator, so it punishes builds that lean on burn and rewards direct damage. (Before 14n it reflected hits of 45 or more.)

Endless bosses reuse and combine these mechanics.

### Rivals

A **Rival** is a scripted opposing Cultivator, fought at milestone Rounds (9 and 15, from M14). A Rival's Backpack is a real build the player could have made, shown to the player after the fight. Rivals double as teaching: they demonstrate a synergy.

From M43 (14z): Rivals are fought at **Rounds 2, 9 and 15** in place of a fight, never in Endless. Each is a different Cultivator of the **player's own Sect**, fighting alone with a real Backpack under the player's rules, with no Round scaling.

### Scaling

- Enemy strength scales on a smooth curve tuned so that a **"decent" build clears Round 18 about 50% of the time** (tune with the simulator).
- **Endless** continues the curve at a steeper rate, with a Boss every 6 Rounds after Round 18.

---

## 9. In-run economy

- **Spirit Stones** are the only in-run currency, earned after each fight. Starting amount about **10** (tune); income per Round grows with the Round number.
- The **shop** shows **5 Items** per Round. Items are bought by **dragging** a shop card onto the Backpack or the Storage Ring. Tapping a card selects it and shows its info card, holding it opens the full Item overlay, and double-tapping rotates it. There is no tap-to-buy.
- **Region weighting:** the current Region's favored Element has **1.5x** shop weight (tune; planned at 2x, lowered in M9's Simulator pass, see 14i).
- **Shop cards preview the footprint** as a small grid, and the dragged Item is drawn at real Backpack cell size, tinted red where it would break the Legal Arrangement.
- **Buying cells:** a locked cell in the top or bottom row that touches an unlocked cell can be bought. Prices rise with each cell bought in the Run: **4, 6, 8, ...** (tune).
- **Seal:** each shop offer can be Sealed for free, with no limit. A Sealed offer stays in its slot through rerolls, new Rounds, Breakthroughs and new Regions, keeping its Tier and price, until it is bought or unsealed. Rerolls and new Rounds redraw only the unsealed slots; with all 5 Sealed, reroll is disabled (see 14j).
- **Reroll:** one free reroll per Round. Extra rerolls cost **1 Spirit Stone, increasing by 1 each time within a Round** (tune).
- **Sell:** Items sell back for **half** their cost (rounded down).
- **Prices** come from Tier: **3, 6, 10, 15, 21, 28** for Tiers 1 to 6 (tune), with an optional override per Item (`tierPrices` in `balance.json`). The shop offers only **Base Items**, weighted by a Tier odds table by Round (14k).
- **No hero XP.** All power comes from Items. The Backpack is the whole build. The Cultivator's Qi and Defense (14v) are fixed for now; a later milestone may let them grow between Runs.
- Healing Items (potions) are sold in the shop alongside other Items.

---

## 10. Meta-progression

**Unlocks, not stats.** Meta-progression never gives flat power: no extra health, damage, Spirit Stones or starting Items that work without being found in a Run. Unlocking Items and Sects **may** make Runs somewhat stronger, since more Items and Recipes become reachable, and that is accepted (decided with the developer on 2026-11-23, loosening the earlier "no permanent power" rule). Two bounds keep the loop skill-based **(tune)**:

- A **new player** (starting Items only, as the Sword Disciple) still wins at least **about 25%** of simulated Sword Runs, so the game is winnable from the first Run. (From M44, 14z: at least **15%** as Novice.)
- With **every Item unlocked**, each Sect stays inside the **40 to 60%** target (section 15), so unlocks never make Runs trivial. (From M44, 14z: each Disciple about 25% as Novice and 60 to 70% as Expert.)

The Simulator checks both: `--starting-items` for the first, a normal run for the second.

- **Insight** is the meta currency, earned from Runs (more for deeper Rounds and victories) and from discoveries (a first-time Recipe, a first-time Item). It is spent on unlocks.
- **Unlockables:** Items (bought with Insight, a few at a time over the first 20 Runs), Sects (at 5, 15 and 30 **Bosses defeated** in total across all Runs), Cultivators (bought with Insight; a bought Cultivator may win up to about 20 points more than the Sect's Disciple, see 14y), and cosmetics.
- **Collection Log:** a persistent record of every Item and Recipe discovered, with flavor text and stats.
- **Partial rewards:** a Run that ends in defeat still pays Insight scaled by the deepest Round reached.

### Daily Check-In

- **7-day cycle** that resets after day 7. Missing a day does **not** break progress or reset the cycle.
- Days 1, 2, 4 and 5 give Insight, days 3 and 6 give Immortal Jade, and day 7 gives a free Fate Lot (from M49, 14ad). Skins and Backpack themes are bought with Immortal Jade in the Wardrobe.
- Uses the device clock. Cheating it is accepted, since this is a single-player personal game.

---

## 11. UX and screen flow

Screens: **Home, Sect Select, Cultivator Select, Round (shop and Backpack), Battle, Breakthrough, Run Summary, Collection Log, Settings.**

### Sect Select

Tapping a Sect opens a sheet on **Cultivator Select**, its Cultivators to pick or buy. Tapping an owned Cultivator shows the **Sect details** for them, with **Begin Run as …** (decided 2026-12-01, flipping 14y's order). Locked Sects open too, showing unlock progress in place of the button. The details have an **Info** tab (the grid rule explained, the boosted Type, tips, and a worked example Backpack) and a **Stats** tab (that Cultivator's starting health, Spirit Stones, Storage Ring and rerolls, and the Backpack's growth). See 14j.

### Round screen (portrait)

- **Top:** Cultivator stats (health, Spirit Stones, Round number).
- **Middle:** the Backpack grid.
- **Bottom (thumb reach):** the shop strip, with buy, reroll and sell controls.
- **Beside the Backpack:** the Storage Ring's slots.
- **Interactions:** drag to move, **tap to select**, **hold to open the Item overlay** (see 14n), **double-tap to rotate**. The same gestures work on shop cards, and dragging a shop card buys it. Info screens exist for every Item, Sect and Breakthrough Boon.
- **Selection:** a selected Item shows its details in a fixed info card (not a modal sheet) and highlights its reach:
  - **Outgoing** (one color): the Items and cells its rules reach (auras, synergies, Lines, Scroll Range, Rings). Empty cells in reach are lit more faintly, to show where a partner could go.
  - **Incoming** (a second color): the Items whose rules boost it right now.
  - **Countering:** a red outline on Items that counter it.
  - The reach is computed in `GameCore`, not in the view.
- **Fight button:** disabled, with a short reason, while the Backpack is not a Legal Arrangement.

### Battle screen

- The Cultivator and enemy sprites face each other, with the Backpack visible.
- **Items while active:** each Item shows a cooldown fill sweeping across its footprint. When it fires, a shared **effect sprite** for its effect kind (slash, flame, sparkle, shield, and so on) plays over it. Passive Items glow faintly while their aura applies.
- **Numbers:** floating numbers above the sprite hit: damage white, burn orange, heal green, shield blue, reflected purple.
- **Statuses:** a row of Status badges (pixel icons with stack counts) under each health bar: burn, shield, armor.
- **Poses:** Cultivators and enemies switch Pose as they act, are hit, are afflicted, fall or win (see `docs/SPRITES.md`).
- Controls: speed toggle (1x, 2x, 4x) and Skip.
- After the fight: the damage breakdown.

### Run Summary

Shows the result, rewards, the Backpack at the end of the Run, and the **Run seed**.

### Tutorial

A guided first Run with its first three Rounds scripted, then a tip the first time each later topic comes up, and one grid-rule tip on each Sect's first Run (see 14ab, which replaces the earlier 3 to 4 tooltips). Everything else is reachable through in-game info screens.

### Settings

Haptics toggle, sound toggle, reset save, and basic accessibility (Dynamic Type; element icons use shape as well as color so they are color-blind safe).

---

## 12. Art, audio and haptics

- **Art:** pixel-art style. The first playable uses **placeholder art** (colored tiles, text labels, SF Symbols). M7 replaced it with original pixel sprites stored as data (see 14h). Art is data-driven so swapping does not require code changes.
- **Item sprites fit their footprint** at 16 pixels per cell: a 1x2 sword is 16x32, an L-shape is 32x32 with its missing corner transparent. A rotated Item shows the same art turned 90 degrees, so there is no art per rotation.
- **Cultivators and enemies** have a sprite for every required **Pose**, checked by a content test. `docs/SPRITES.md` is the sprite manager doc.
- **Audio:** silent in the first playable. M7 added synthesized sound effects and one music loop, with sound and music toggles (see 14h). M11 splits the music into three tracks, Menu, Shop and Battle (see 14j).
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

- All content (Items, Recipes, enemies, Bosses, Boons, Sects, shop tables) is **JSON** in `Content/`, loaded at startup. Adding an Item should never require a code change.
- Content is validated by tests (every Recipe references real Items, every Item has a valid footprint and tags, and so on).

### Persistence

- **Versioned JSON files** in the app's documents folder: `run.json` (mid-Run save), `meta.json` (unlocks, Insight, Collection Log, Daily Check-In state), `settings.json`.
- Every file carries a **schema version** from day one so renamed or changed content can migrate.
- No network, no accounts. iCloud device backup covers the documents folder automatically.

### Testing and balance

- **Unit tests** for grid placement, adjacency, cooldown order, Refinement, Recipes and economy.
- **Determinism tests:** the same seed gives the same Run.
- **Simulator:** runs batches of Runs, reports win rate by Sect, Round-by-Round death rates and per-Item contribution, to find overpowered or useless Items.

---

## 14. Scope and roadmap

### First playable (milestone 1)

- **Sword Sect only**
- Rounds 1 to 12 (no Endless yet)
- **25 Items**
- Tier Refinement (no Recipes yet)
- Placeholder art, haptics, no audio
- Save and resume
- The battle simulator

### Build order after the first playable

1. Daily Check-In and Collection Log
2. Recipes
3. Remaining Sects, one at a time (Alchemy, then Mage, then Formation)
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
| M6 | Recipes, then Alchemy, Mage and Formation Sects |
| M7 | Endless, real art, audio, polish (done, see 14g and 14h) |
| M8 | Backpack feel: Legal Arrangement and free arrangement, Storage Ring, tap to select and double-tap to rotate, selection reach highlight, drag to buy, rotate and preview in the shop, L-shape touch fix (done, see 14i) |
| M9 | Regions: three Regions with their enemies and Bosses, Region shop weighting, buying top and bottom row cells, Simulator pass (done, see 14i) |
| M10 | Living sprites, in four steps: app icon, footprint-sized Item sprites, Poses and Body Types, battle feedback (numbers, Status badges, cooldown fills, effect sprites) (done, see 14i) |
| M11 | Sect details, music and Seal, in three steps: a Sect details sheet on Sect Select, Menu, Shop and Battle music tracks, Sealing shop offers (see 14j) |
| M12 | Quick wins: the new app icon and a Random Sect card on Sect Select (done, see 14k) |
| M13 | Recipe rules: fixed Tiers 1 to 6, no copy Refinement, Recipe chains and copy Recipes, the result-size rule, save migration (done, see 14k, ADR 0006) |
| M14 | Run structure: 6-Round Regions, Fortuitous Encounters, the Treasure Pavilion, Endless every 6 Rounds (done, see 14k) |
| M15 | Item info overlay: stats instead of price, the Recipe strip with silhouettes, tapping through to other Items (done, see 14k) |
| M16 | Content and balance: re-graded Items, about 40 Recipes, sprites, the enemy role table, per-cell Simulator report, tuning pass (done, see 14k and 14l) |
| M17 | Playtest fixes: hold for the Item overlay, the Treasure Pavilion as a shop loadout, Encounters without a shop and with real risk, Mirror Skin bounces burn, Mage power and Endless retune (done, see 14n) |
| M18 | Pause a fight when the app leaves the foreground, and ask to continue the Run on reopening (done, see 14o) |
| M19 | Cooldown spread and tips in the Next panel (done, see 14p) |
| M20 | New Statuses: poison, stun, chill and weaken, their Items, enemy abilities and badges (done, see 14p) |
| M21 | Battle screen puts the arena first, and Items trigger with Motions (done, see 14p) |
| M22 | A second Region in each slot, and Endless picks seeded random Regions with generated Endless Bosses (done, see 14p) |
| M23 | Region Map (done, see 14p) |
| M24 | Higher resolution art as generated sprite sheets (done, see 14p, ADR 0007) |
| M25 | Item worth per cell (`--ablate`), the Sword trim and LOW Item buffs (done, see 14q) |
| M26 | Play Styles and faster simulation: faster tests, parallel and paired Simulator runs, Play Styles, test battles when buying, a Backpack bench, a calibrated score (done, see 14r) |
| M27 | Seal on the info card, the Sword Cultivator redrawn at 64x64, and concept art for Skins (done, see 14s) |
| M28 | Skins: the M27c characters as Skins bought with Insight in the Wardrobe, equipped per Sect (done, see 14t) |
| M29 | The Alchemy, Mage and Formation Cultivators redrawn at 64x64, the Sword hand sign removed, and two more Skins per Sect (done, see 14u) |
| M30 | Crafting scaling and the Sword Sect: stat multiples, Vessel and Reagent Recipes, new effect conditions (done, see 14v) |
| M31 | Alchemy, Mage and Formation Recipes and Evolved Items (done, see 14v) |
| M32 | Merging makes Items bigger: every Evolved Item re-shaped, a 6 by 7 Backpack, new sprites, tuning (see 14w) |
| M33 | Architecture: deepen GameCore modules with no change to play (see 14x) |

---

## 14a. Provisional decisions for the first build

The first build needed answers the GDD did not give. These are **provisional**: each is a starting choice to review, not a settled decision. Numbers live in `Content/balance.json`.

**Rules**

- **Sword Lines:** Items that touch side by side along a row (or column) and share a Type or Element with the Item they touch form a Line. Each Item gains **+8% power** (tune) per other Item in its row Line and column Line.
- **Sect boost:** the Sect's Type gets **+15% power** (tune). "Power" multiplies every effect amount (damage, shield, heal, burn).
- **Countering:** an Item next to an Item whose Element counters it gets **half** its earned bonuses (synergies, auras, Lines). Sect and Boon bonuses are not reduced.
- **Tiers:** Tier 2 and 3 multiply effects and bonuses by **2.2** and **4.5** (tune). Prices double per Tier (3, 6, 12).
- **Refinement is automatic:** the moment three identical Items of the same Tier are owned, they Refine into the oldest copy's spot. Buying the third copy works even with no room.
- **No holding area:** a bought Item goes to the first spot it fits; if none fits (and it does not complete a set), the purchase is refused. *(Superseded in M8 by the Storage Ring and drag to buy, see 14i.)*
- **Breakthrough cells:** fixed, not chosen. Breakthrough 1 unlocks the left column (rows 1 to 4), Breakthrough 2 the right column. The top and bottom rows (rows 0 and 5) are bought in the shop from M9 (see 14i).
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
- **Sect unlocks count Bosses defeated** in total across all Runs (5, 15, 30), not completed Runs. Alchemy, Mage and Formation show "Unlocked, coming in a later update" until M6 builds them.
- **Insight per Run:** 2 per Round cleared, 5 per Boss defeated, 15 for victory. Defeats and abandoned Runs still pay for Rounds cleared and Bosses beaten (partial rewards). **Discovery:** 2 Insight the first time each Item is bought. Starting a new Run while one is saved abandons the saved one.
- **Daily Check-In:** days 1 to 6 give 5, 5, 8, 8, 10 and 12 Insight; day 7 gives the next Backpack theme not yet owned (20 Insight once all are owned). One claim per calendar day on the device clock.
- **Cosmetics are Backpack color themes** until real art (M7): background, panel, cell and accent colors, chosen on the Themes screen. 1 starting theme, 4 to earn.
- **Collection Log** shows every Item: undiscovered locked ones as "???" with their cost, discovered ones with times bought and best Tier. Recipes are listed below the Items (see 14c).
- **Balance note:** a new player (13 starting Items) wins about **25%** of simulated Runs against 38% with all 25 Items, so unlocking Items currently adds some power through variety. *(Accepted in M16: section 10 now allows some power from unlocks, within two bounds.)*

## 14c. M6 decisions: Recipes

Decided with the developer on 2026-11-21. Recipes are in `Content/recipes.json`; evolved Items are in `Content/items.json` with `"evolved": true`. Numbers are **(tune)**.

- **Crafting is by placement.** A Recipe Refines the moment its two ingredients sit **adjacent** in the Backpack (after a buy, move or rotate). It is automatic, like Tier Refinement, so a player who does not want it keeps the ingredients apart.
- **Tiers:** ingredients can be any Tier. The evolved Item is one Tier above the higher ingredient, at least Tier 2 and at most Tier 3.
- **Placement:** the evolved Item covers the older ingredient's cell if it fits, else the other ingredient's, else the first free spot. If it fits nowhere, nothing happens.
- **Order:** Tier sets Refine first, then Recipes, repeating until nothing changes. Three identical evolved Items Refine by Tier as usual.
- **Evolved Items** never appear in the shop, are never unlocked with Insight, and are never ingredients (no chaining). Recipe ingredients may be locked Items.
- **Hints:** when both ingredients are owned but apart, both glow with a "?" (undiscovered) or a sparkle (discovered). The Item details say "something resonates" for undiscovered Recipes and name the partner for discovered ones.
- **Discovery:** **5 Insight** the first time each Recipe is crafted. The Collection Log lists every Recipe, as "??? + ???" until crafted.
- **Count:** 6 Recipes now, built from Sword Sect and neutral Items. About 4 more arrive with the Alchemy, Mage and Formation Items, for about 10 in total.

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
- Living Staff and Thousand Cuts Canon are rarely crafted or used; worth a look when the other Sects add Recipes.

## 14d. M6 decisions: Alchemy Sect

Decided with the developer on 2026-11-22. Numbers are **(tune)**.

- **Clusters:** a Cluster is an orthogonally connected group of Items that **all share one tag** (the same Element or the same Type), in any shape. Each Item gains **+4% power** per other Item in its largest Cluster. Unlike Sword Lines, the tag cannot change along the group, so Clusters reward tight one-tag blobs. Cluster power is an earned bonus, so it is halved on a countered Item.
- **Chain reactions:** when a Pill fires on its own (its cooldown or battle start), every cooldown Pill connected to it through adjacent Pills **echoes**: it fires at **35% power**. A Pill echoes **at most once per its own cooldown**, an echo does not reset its cooldown, and an echo starts no chain of its own. Battle-start Pills never echo; they fire once, at full power, and set off the chain. So a Pill's chain bonus is capped at +35% of its output however big its group grows.
  - *Why:* the first version made chained Pills fire and restart their cooldowns, so a group fired together at the pace of its fastest Pill (96% simulated win rate). Echoes without a limit grow with the square of the group size (95%+ at any echo power). The developer chose the once-per-cooldown limit on 2026-11-22.
- **Pills:** most Alchemy Pills fire on a cooldown and stay in the Backpack. Golden Core Pill is a single-use battle-start Pill that sets off its chain at the start of the fight.
- **Simulator:** `--path alchemy` runs Alchemy; the AutoPlayer values Clusters and echoes.
- **Items:** 12 Alchemy Items. 6 come with the Sect (Qi Condensing Pill, Fire Pill, Thunder Pellet, Iron Bone Pill, Alchemy Furnace, Herb Basket); 6 cost 15 to 25 Insight (Venom Pill, Golden Core Pill, Cauldron Toad, Thousand Herbs Manual, Nine Turn Elixir, Cinnabar Pill). Sect Items can only be unlocked once their Sect is unlocked.
- **Recipes:** Fire Pill + Thunder Pellet make **Thunderfire Pill**; Qi Condensing Pill + Herb Basket make **Spirit Spring Pill**. That brings the total to 8.
- **Boons:** Dense Clusters (Cluster bonuses +50%), Quickened Pills (Pills fire 15% faster), Furnace Mastery (Pills +20% power), Volatile Mixtures (Pills +2 damage). The four neutral Boons are offered too.
- **Sects in content:** each Sect names its grid rule (`lines`, `clusters`, `range`, `patterns`) in `paths.json`, so the rules no longer depend on a Sect's id.

**Balance (Simulator, 300 Runs, AutoPlayer):**

| Alchemy version | All Items | Starting Items |
|---|---|---|
| First draft (chain restarts cooldowns, Cluster +8%) | 96% | 95% |
| Alchemy Items with no grid rule | 22% | |
| **Tuned (shipped)** | **40.7%** | **52.3%** |
| Sword, for comparison | 48.7% | 32.0% |

- Tuning, in order of effect: the echo rule above (35% power, once per cooldown); **halved healing and shields** on every Alchemy Item, since sustain let Alchemy outlast Tribulation Pressure and arrive at Boss 3 near full health; Cluster bonus **8% to 4%**, since every Pill shares the Pill tag and a Backpack of 1x1 Pills formed one huge Cluster; **Thunderfire Pill** damage to all 3 to 2 and cooldown 2.0s to 3.0s.
- Alchemy is within 10 points of Sword with all Items, which meets the "Sects within 10%" goal so far.
- Starting-Items Alchemy is stronger than all-Items Alchemy: a smaller shop pool repeats Fire Pill and Thunder Pellet, so Tier Refinement and Thunderfire Pill come more often. The opposite of Sword's pattern; worth watching as more Items unlock.
- Alchemy's many small hits never trigger Boss 3's reflect, which is by design (Boss 3 rewards spread damage). Its Runs die earlier instead, mostly at Rounds 8, 10 and 11.
- **Run length:** Alchemy battles total about 100 to 125 seconds per Run at 1x, about twice Sword's 50 seconds, because echoes and healing stretch fights. Check that a real Run still fits the 10 +/- 2 minute target.

## 14e. M6 decisions: Mage Sect

Decided with the developer on 2026-11-22. Numbers are **(tune)**.

- **Range:** on the Mage Sect, every "adjacent" rule on a **Scroll** (its auras, its synergies, and "fire adjacent Items") reaches any Item within **3 steps**, counted cell to cell without diagonals (first drafted as 2). Plain adjacency is a Range of 1. Other Types keep plain adjacency, and countering and Recipes always use plain adjacency.
- **Head Start:** at battle start, each cooldown Item begins with part of its cooldown charged: **55%** in the top-left corner, **10% less per step** away, never below 0. The corner is the top-left of the **unlocked** region (the Backpack's real corner starts locked), so it moves when a Breakthrough unlocks the left column. Slow, heavy Items want the corner; Scrolls can sit further out because Range lets them still reach.
- **Items:** 12 Mage Items, mostly Scrolls. 6 come with the Sect (Fireball Scroll, Ice Lance Scroll, Spirit Ink Scroll, Echo Scroll, Arcane Focus, Mana Spring); 6 cost 15 to 25 Insight (Chain Lightning Scroll, Barrier Scroll, Meteor Scroll, Healing Sutra, Star Chart, Paper Crane).
- **Recipe:** Fireball Scroll + Ice Lance Scroll make **Steam Burst Scroll**, for 9 in total. Formation adds the 10th.
- **Boons:** Far Sight (Range +1), First Strike (every Head Start +20%), Arcane Power (Scrolls +20% power), Quick Casting (Scrolls fire 15% faster).

**Balance (Simulator, 300 Runs on the same seeds, AutoPlayer):**

| Sect | All Items | Starting Items | Battle time per Run |
|---|---|---|---|
| Sword | 48.7% | 32.3% | 50s |
| Alchemy | 40.7% | 52.3% | 101s |
| **Mage (shipped)** | **40.3%** | **56.7%** | 91s |
| Mage first draft (Range 2, Head Start 50%) | 30.7% | 45.3% | 89s (150 Runs) |

- **Range 2 to 3** was the lever that helped with all Items: Scrolls could not reach enough to matter in a full Backpack. More Scroll damage alone barely moved the win rate.
- **Head Start 50% to 55%:** Head Start is a strong lever with starting Items (70% gave 78%), so it moved only a little.
- All three Sects are within 8.4 points of each other with all Items, which meets the "within 10%" goal so far. Sword with starting Items (32%) is still below the target, as at M5.
- **Steam Burst Scroll** (the Mage Recipe) deals about 3 times the damage of any other Mage Item and is held in most winning Backpacks. Worth a look if Mage depends on it too much.

## 14f. M6 decisions: Formation Sect

Decided with the developer on 2026-11-22. Patterns are in `Content/patterns.json`; numbers are **(tune)**.

- **Patterns** (each counts at most once, however many copies the Backpack forms):
  - **Diagonal:** 3 or more Flags corner to corner in a diagonal line (either direction). Every Item fires **10% faster**.
  - **Ring:** Flags on every side of one non-Flag Item (every orthogonal neighbor cell of the Item holds a Flag). Backpack edges and locked cells do not close a Ring. That Item gains **+60% power**; if several Items are ringed, the first in reading order gets it.
  - **Mirror:** 2 or more Flags, and every Flag cell has a Flag at its mirror image across the center of the unlocked region (left to right). Start every battle with **15 shield**. The center moves when a Breakthrough unlocks a column.
- Pattern bonuses are fixed: they are not earned bonuses, so countering does not halve them.
- **Flags** are small and mostly cheap (2 to 3 Spirit Stones), 1x1, some passive with an aura and some with a weak cooldown effect. Their main value is completing Patterns. Non-Flag Formation Items (Array Core, Five Element Array, Bronze Gong, Guardian Lion) are what a Ring is for.
- **Items:** 12 Formation Items. 6 come with the Sect (Command Flag, War Banner, Ward Flag, Wind Pennant, Array Core, Bronze Gong); 6 cost 15 to 25 Insight (Healing Flag, Thunder Flag, Signal Fire Flag, Tiger Banner, Guardian Lion, Five Element Array).
- **Recipe:** Command Flag + Ward Flag make **General's Standard**, the 10th Recipe and the GDD's target.
- **Boons:** True Diagonal, Iron Ring and Still Lake (each doubles one Pattern), Battle Standard (Flags +20% power).
- The Round screen shows which Patterns are active, and Help lists them.

**Balance (Simulator, 300 Runs on the same seeds, AutoPlayer). All four Sects, end of M6:**

| Sect | All Items | Starting Items | Battle time per Run |
|---|---|---|---|
| Sword | 48.7% | 32.3% | 50s |
| Alchemy | 41.3% | 52.0% | 102s |
| Mage | 41.0% | 56.7% | 91s |
| **Formation (shipped)** | **40.7%** | **55.3%** | 85s |
| Formation first draft | 26.7% | 58.0% | 95s (150 Runs) |

- All four Sects are within **8 points** of each other with all Items, which meets the GDD's "within 10%" goal in simulation. Sword with starting Items (32%) is still below the target, as at M5.
- **Why the first draft was weak with all Items:** Formation depends on owning several Flags, and the full shop pool adds 12 Items that compete with Flags, so Patterns formed less often (Ring in 21% of battles against 40% with starting Items). Raising Pattern bonuses or every Flag pushed starting-Items Runs to about 77%.
- **Tuning:** the six Insight-unlock Formation Items (which only appear once unlocked) are **1.5x** stronger, auras and synergies included, and the six Formation Items that come with the Sect are **0.9x**. Pattern bonuses are unchanged.
- The AutoPlayer forms Patterns by moving one Item at a time; it found a Diagonal in 57% of battles, a Ring in 21% and a Mirror in 24% (all Items). A person may form them more often, so Formation may play stronger than simulated.
- The AutoPlayer now also values start-of-battle shield (Mirror, and the Golden Bell Boon); that moved Alchemy and Mage by under 1 point.

## 14g. M7 decisions: Endless

Decided with the developer on 2026-11-22. Numbers live in `Content/balance.json` (`endless`) and `Content/enemies.json` and are **(tune)**.

- **The choice:** beating Boss 3 no longer ends the Run. The player picks **Cash Out** or **Enter Endless**. Once in Endless, Cash Out is offered in every shop and after every Endless Boss.
- **Rewards:** Cash Out keeps everything. Falling in Endless (or abandoning) keeps the victory bonus and all Insight from Rounds 1 to 12, but only **50%** (rounded down) of the Insight earned in Endless. Endless pays the usual 2 per Round cleared and 5 per Boss. The Run Summary shows what was lost.
- **Ordinary Endless Rounds** draw a group from the Round 9 to 11 encounters. *(Superseded in M9: they draw from the current Region's Endless groups, see 14i.)*
- **Scaling:** past Round 12, enemy health and damage scaling grows **2x** faster per Round (each Endless Round counts as 2 Rounds of scaling). Bosses still ignore scaling up to Round 12; after it they grow at the same relative rate as other enemies.
- **Endless Bosses** every 4 Rounds (16, 20, 24...) cycle through three Bosses, each one an original Boss with the next one's mechanic added: **Greater Heavenly Tribulation** (Rising Thunder + Shedding Skin), **Jade Serpent Empress** (Shedding Skin + Mirror Skin), **Mirror Sovereign Ascendant** (Mirror Skin + Rising Thunder). The cycle repeats, stronger each time.
- **After an Endless Boss:** a full heal and a choice of 1 of 3 Boons, with no new cells. Once no Boons are left, only the full heal.
- **Saves:** Endless adds optional fields to `run.json`, so older saves still load (schema version unchanged).
- **Simulator:** `--endless` carries winning Runs on into Endless until they fall.

**Balance (Simulator, 300 Runs on the same seeds, all Items, `--endless`):** win rates are unchanged from 14f. Where the winning Runs fall:

| Sect | Winners | Fall at 13 | 14 to 15 | 16 to 19 | 20 | 21+ | Deepest |
|---|---|---|---|---|---|---|---|
| Sword | 146 | 54 | 49 | 12 | 30 | 1 | 23 |
| Alchemy | 124 | 28 | 56 | 35 | 0 | 5 | 26 |
| Mage | 123 | 23 | 41 | 32 | 3 | 24 | 39 |
| Formation | 122 | 35 | 53 | 30 | 1 | 3 | 22 |

- About **two thirds** of winning Runs fall by Round 15, in their first 3 Endless Rounds (about half for Mage). Round 13 is the steepest step, since it adds two Rounds of scaling at once.
- The first Endless Boss (Round 16) almost never ends a Run, so it is weaker than the ordinary Rounds around it. Worth tuning up.
- **Jade Serpent Empress** (Round 20) ends almost every Sword Run that reaches it, through Mirror Skin, as Boss 3 does. The other Sects spread damage and pass it.
- Mage goes deepest (some Runs reach Round 30 or more).

## 14h. M7 decisions: art, audio and polish

Decided with the developer on 2026-11-22.

- **Art is original pixel art, stored as data.** Instead of a downloaded CC0 pack, every Item, enemy and Sect Cultivator has a 16x16 sprite in `Content/sprites.json`: rows of characters keyed into one shared 23-color palette (`.` is transparent), so the set stays consistent. The app draws them with hard pixel edges. `tools/make_sprites.py` draws the sprites from simple shapes with an automatic dark outline and writes the JSON plus a preview sheet. Content tests require a sprite for every Item, enemy and Sect; a missing one falls back to the old symbols in the app.
- **Where sprites appear:** Backpack tiles (a rectangular Item gets one sprite across its whole footprint; other shapes get it in the cell nearest the center), shop cards, Item details, the Collection Log, Sect Select and the battle arena. Tiles keep a small Element symbol so they stay color-blind safe; the Item's name moves to its details.
- **Battle arena:** the Cultivator faces the enemies, which are mirrored to face back. Sprites shake and tint when hit, lunge when they act, and fall over when beaten.
- **Audio is synthesized at runtime** from `Content/sounds.json`: 15 short effects (buy, sell, reroll, place, rotate, Refinement, Recipe, refused, fight, hit, hurt, victory, defeat, Boon, Cash Out) described as tones (wave, pitch slide, length, delay, volume), and one 8-bar music loop in D minor pentatonic with a melody and a bass voice. The app uses the ambient audio session, so it mixes with other audio and respects the silent switch. Battle hits are rate-limited so fast builds do not turn into noise.
- **Settings** (Home, gear icon): haptics, sound effects and music toggles, replay the tutorial tips, and reset all progress (with a confirmation). Saved as versioned `settings.json`; missing keys take defaults.
- **Tutorial:** four tips in a banner above the Backpack, in order: buy and drag, rotate, fight, Refinement (from Round 2). Each goes away when the player does what it says or taps "Got it". Players who had already finished a Run before M7 start with the tips done.

## 14i. M8 to M10 decisions: Backpack feel, Regions and living sprites

Decided with the developer on 2026-11-22. M8 and M9 are built (see "M8 as built" and "M9 as built" below); M10 is planned. Numbers are **(tune)**.

### M8: Backpack feel

- **Legal Arrangement.** Items can be dropped anywhere on the grid while arranging, overlapping or on locked cells. The Fight button is disabled until no Items overlap and every Item is wholly on unlocked cells; breaking Items are tinted red. `GameCore`'s Backpack must hold an illegal arrangement and report whether it is legal and which Items break it (ADR 0005). Today `move` throws on a blocked move and swaps on a single overlap; both go away.
- **Refinement during an illegal arrangement:** Tier sets Refine as usual. Recipes only count legally placed Items, so no Recipe fires through an overlap or from a locked cell.
- **Storage Ring:** 3 slots (tune), any footprint, one Item per slot. No battle effect. Counts toward Tier sets, not Recipes. Items can be sold from it, persist across Rounds and are saved in `run.json` (an optional field, so older saves load). Dragging an Item off the grid stores it; if the ring is full, the Item returns to where it was.
- **Gestures (Backpack and shop alike):** tap selects, double-tap rotates, drag moves. Long-press no longer opens details. A single tap waits about 0.3 seconds to rule out a double tap; this is accepted.
- **Selection** shows a fixed info card and the reach highlight (outgoing, incoming, countering, faint empty cells in reach), computed by `GameCore` (`BuildAnalysis`) for every grid rule: adjacency synergies and auras, same row or column, Sword Lines, Alchemy Clusters, Scroll Range, Formation Patterns.
- **Shop:** drag a card to buy; there is no tap-to-buy. Cards show the footprint as a mini grid and can be rotated before buying, and the rotation carries into the Backpack. The dragged ghost is drawn at Backpack cell size and tinted where it would break the Legal Arrangement. A buy dropped on the grid lands where it was dropped, even if illegal, like any other move; a buy dropped on the Storage Ring goes there. Buying still Refines a completed Tier set at once.
- **Selling:** drag an Item from the Backpack or the Storage Ring onto the shop strip (replaces the sell control).
- **Bug: L-shapes block their neighbors.** An Item's touch area is its whole bounding rectangle (`.contentShape(Rectangle())` in `App/BackpackView.swift`), so the empty corner of an L-shape takes touches meant for the Item in that cell. The touch area must be the union of the Item's own cells.
- **Tutorial** tips change to match: drag from the shop, double-tap to rotate.
- **AutoPlayer:** must only fight from a Legal Arrangement and may use the Storage Ring; the Simulator checks win rates do not move by more than noise.

**M8 as built** (2026-11-22):

- **Rules in `GameCore`:** `Backpack.move` and `rotate` accept any spot on the grid and only refuse cells off the grid; a rotation that would hang off the edge shifts back on. `illegalItemIDs` and `isLegal` report the Legal Arrangement, and `Run.fight` refuses an illegal Backpack. When Items overlap, the one moved last is drawn on top (rules never use that order).
- **Buying:** `buy(slot:at:rotation:)` for a drop on the Backpack, `buyToStorage(slot:rotation:)` for the ring. `buy(slot:)` (first free spot, else the ring) stays for the AutoPlayer and tests.
- **Storage Ring:** `storageRingSlots` in `balance.json` (3). A Tier set Refines into the oldest copy where it is, in the ring or the Backpack. Rotating an Item in the ring is kept for when it comes out.
- **Selection reach:** `SelectionReach` (`Sources/GameCore/Reach.swift`), from `Run.reach(of:)`. Outgoing Items are outlined magenta, incoming green, countering red; empty cells in reach are tinted magenta. Outgoing was first cyan, but that matched the Tier 2 frame.
- **Info card:** below the Storage Ring. It shows the selected Item's current numbers (or price and how to buy for a shop Item); the "i" button opens the full details, which still has a Sell button for players who prefer tapping. When nothing is selected it shows the gesture hint, or a red warning while the Backpack is illegal.
- **Dragging:** every drag (Backpack, ring or shop) draws the Item under the finger at Backpack cell size, lifted a little above the finger, with the cells it would cover tinted white or red. A drop off the grid that is not on the ring or the shop sends a Backpack Item to the ring.
- **L-shape fix:** an Item's touch area is the union of its own cells (`FootprintShape`). Not yet checked by hand in the app, since no L-shape Item was in the test shop.
- **AutoPlayer:** keeps only legal moves, tries swapping two Items (which free moves no longer do), and when a buy would only land in the ring it also tries selling a weak Item to make room.

**Balance (Simulator, 300 Runs, all Items):**

| Sect | Before M8 | After M8 |
|---|---|---|
| Sword | 48.7% | 55.7% |
| Alchemy | 41.3% | 40.0% |
| Mage | 41.0% | 40.0% |
| Formation | 40.7% | 36.3% |
| Sword, starting Items | 32.3% | 31.0% |

- The rules for a fight did not change; the AutoPlayer did. Its new swap search helps Sword most, which pushes the spread between Sects to about 19 points, past the "within 10%" goal. Formation dipped below 40%. Re-tune in M9's Simulator pass rather than now, since Regions change every encounter.
- A first version that let a buy land in the ring without trying to sell first dropped every Sect to 13 to 24%: the AutoPlayer stopped making room and filled the ring instead.
- The swap search makes the AutoPlayer slower: `swift test` now takes about 3 minutes, up from about 1.

### M9: Regions

- **Three fixed Regions**, one per 4 Rounds, each ending with its own Boss. The format allows more than one Region per slot later (the seed picks), with every Region in a slot bringing a Boss that tests the same thing.
- **Enemies:** each Region features one or two existing families plus **one signature enemy** of its own. Encounters move from `encounters.json` per Round into each Region's content.
- **Shop weighting:** each Region favors one Element at **2x** shop weight (tune). This is the only "drop rate" in the game, since the shop is the only source of Items.
- **Endless** cycles through the Regions every 4 Rounds, which lines up with its Boss every 4 Rounds. An Endless pass through a Region uses that Region's enemies and shop weighting and ends with that Region's Endless Boss.
- **Buying cells:** the top and bottom rows (10 cells) are bought one at a time in the shop, each touching an unlocked cell, for **4, 6, 8, ...** Spirit Stones (tune), rising across the Run. Breakthroughs still unlock the side columns. Bought cells stay for the Run and are saved. The AutoPlayer must learn when a cell is worth more than an Item; tune the prices with the Simulator.
- **Endless encounters** in a Region are groups of 2 or 3 of that Region's enemies (listed per Region below), since Region 1's Rounds use single enemies.

### M9 roster: Regions, enemies and groups

Drafted on 2026-11-22 at the developer's request, from Chinese folklore and common cultivation-story figures. Every new enemy uses only the abilities that exist today (attack, heal, shield, self-damage, armor), so M9 needs no new battle code. Stats are in the same style as `Content/enemies.json` before Round scaling, and all are **(tune)**. This brings the families to **4 enemies each (20)**, plus **3 signature enemies**, one per Region.

| Region | Rounds | Families | Favored Element | Signature enemy | Boss |
|---|---|---|---|---|---|
| **Thunder Peak Foothills** | 1 to 4 | Beasts, Rival Disciples | Lightning | Nian | Lesser Heavenly Tribulation |
| **Jade Serpent Marsh** | 5 to 8 | Spirits, Demons | Water | Shui Gui, the Drowned Ghost | Jade Serpent Matriarch |
| **Mirror Palace** | 9 to 12 | Constructs, Demons, Rival Disciples | Metal | Taotie | Mirror Sovereign |

**New enemies** (existing enemies keep their stats and move to the Region shown):

| Enemy | Family | Region | Lore | Health | Armor | Abilities | Flavor (draft) |
|---|---|---|---|---|---|---|---|
| Kui, Thunder Ox | Beasts | 1 | One-legged thunder ox of the *Classic of Mountains and Seas*, whose hide made war drums | 55 | | attack 9 every 3.0s | One leg, one drum, one bad temper. |
| **Nian** (signature) | Beasts | 1 | New Year beast, scared off by red and firecrackers | 90 | 1 | attack 6 every 2.0s | Afraid of red and firecrackers. You brought neither. |
| Fox Spirit (Huli Jing) | Spirits | 2 | Shape-shifting fox spirit | 40 | | attack 4 every 1.2s; heal 6 every 4.0s | Smiles first, bites second. |
| Hungry Ghost (E Gui) | Spirits | 2 | Ghost cursed with endless hunger | 30 | | attack 2 every 0.6s; heal 3 every 3.0s | Has eaten nothing for 300 years. Has opinions about your snacks. |
| **Shui Gui, the Drowned Ghost** (signature) | Spirits | 2 | Drowned spirit that waits for someone to take its place | 60 | | attack 5 every 1.8s; shield 10 every 4.0s | Waiting under the lily pads for a replacement. |
| Yaksha | Demons | 2 | Fierce guardian demon of Buddhist lore | 50 | | attack 10 every 2.0s (self-damage 3) | Guards the marsh. Nobody asked it to. |
| Rakshasa | Demons | 3 | Man-eating demon of Buddhist lore | 70 | | attack 13 every 2.2s (self-damage 4) | Eats cultivators. Prefers them well seasoned. |
| **Taotie** (signature) | Demons | 3 | Gluttonous fiend cast on ancient bronze vessels | 110 | 2 | attack 9 every 2.0s; heal 8 every 3.0s | It ate its own body. It is still hungry. |
| Terracotta Soldier | Constructs | 3 | Clay soldier of an emperor's tomb army | 75 | 2 | attack 6 every 2.2s; shield 6 every 5.0s | One of eight thousand. Took a wrong turn. |
| Jiangshi, Hopping Corpse | Constructs | 3 | Stiff reanimated corpse that hops with its arms out | 90 | 1 | attack 10 every 3.0s | Hops. Will not stop hopping. |
| Core Disciple | Rival Disciples | 3 | The sect's favored genius, a staple of cultivation stories | 85 | | attack 7 every 1.5s; shield 10 every 5.0s; heal 5 every 5.0s | Has trained since birth. Mentions it often. |
| Demonic Cultivator | Rival Disciples | 3 | Cultivator of a forbidden art, another staple | 75 | | attack 11 every 1.8s (self-damage 2); heal 6 every 4.0s | Took the shortcut. Paid for it in blood, mostly yours. |

**Where the existing enemies go:** Wild Boar, Fang Wolf, Iron-Back Ape and Outer Disciple to Region 1; Spirit Wisp, Weeping Ghost and Lesser Imp to Region 2; Stone Golem, Bronze Sentinel, Blood Demon and Inner Disciple to Region 3.

**Encounter groups** (the seed picks one per Round):

| Round | Option A | Option B | Option C |
|---|---|---|---|
| 1 | Wild Boar | Fang Wolf | Outer Disciple |
| 2 | Kui | Outer Disciple | Fang Wolf |
| 3 | Iron-Back Ape | Nian | Kui |
| 4 | Lesser Heavenly Tribulation | | |
| 5 | Spirit Wisp + Hungry Ghost | Lesser Imp + Lesser Imp | Fox Spirit |
| 6 | Weeping Ghost + Lesser Imp | Fox Spirit + Spirit Wisp | Yaksha |
| 7 | Shui Gui + Hungry Ghost | Yaksha + Lesser Imp | Weeping Ghost + Fox Spirit |
| 8 | Jade Serpent Matriarch | | |
| 9 | Terracotta Soldier + Blood Demon | Jiangshi + Inner Disciple | Bronze Sentinel + Core Disciple |
| 10 | Stone Golem + Rakshasa | Demonic Cultivator + Terracotta Soldier | Taotie |
| 11 | Taotie + Bronze Sentinel | Jiangshi + Rakshasa + Inner Disciple | Core Disciple + Demonic Cultivator + Terracotta Soldier |
| 12 | Mirror Sovereign | | |

**Endless groups** (each pass through a Region, scaled as in 14g):

| Region | Option A | Option B | Option C |
|---|---|---|---|
| Thunder Peak Foothills | Kui + Nian | Iron-Back Ape + Outer Disciple + Fang Wolf | Nian + Wild Boar + Wild Boar |
| Jade Serpent Marsh | Shui Gui + Yaksha | Fox Spirit + Hungry Ghost + Weeping Ghost | Yaksha + Yaksha + Spirit Wisp |
| Mirror Palace | Taotie + Rakshasa | Jiangshi + Core Disciple + Demonic Cultivator | Terracotta Soldier + Terracotta Soldier + Blood Demon |

- **Region identity:** Thunder Peak is fast Beasts and slow heavy hitters, ahead of a Boss that punishes slow damage. Jade Serpent Marsh is healing and shielding Spirits, ahead of a Boss that heals, so burst and anti-heal pay off. Mirror Palace is armored Constructs and big-hitting Demons, ahead of a Boss that reflects big hits.
- **Round 3** now includes Nian, the toughest single enemy before Boss 1; check its health with the Simulator.
- Region 1 encounters are a little harder than today's Rounds 1 to 3 (Iron-Back Ape and Kui are new there), and Region 3's groups are tougher overall. Re-tune with the Simulator before shipping M9.

### M9 as built

Built on 2026-11-22.

- **Content:** `Content/regions.json` replaces `encounters.json`. Each Region has a `slot` (1, 2, 3), its featured families, favored Element, signature enemy, Boss, Endless Boss, groups for its 3 ordinary Rounds and its Endless groups. Validation checks every enemy exists, ordinary enemies belong to a featured family, only the last Round has a Boss, each signature enemy appears in its own Region and no other, and Breakthroughs follow every Region Boss but the last.
- **Picking Regions:** a Run picks one Region per slot when it starts, using the seed only when a slot has more than one. `run.json` gains optional `regionIDs` and `cellsBought`; older saves get the first Region of each slot.
- **Endless** cycles through the Run's Regions: Rounds 13 to 16 are Thunder Peak again, ending with Greater Heavenly Tribulation, and so on. `balance.json` no longer lists Endless Bosses or encounter Rounds; the Boss comes every `rounds / Region slots` Rounds.
- **Shop weighting:** `regionFavoredWeight` in `balance.json` (1.5).
- **Buying cells:** `buyableCells` (rows 0 and 5), `cellBasePrice` 4 and `cellPriceStep` 2 in `balance.json`. `Run.buyableCells` lists the locked cells touching an unlocked cell; `Run.buyCell` buys one. In the app, buyable cells show a "+"; tapping one shows its price and a Buy button in the info card.
- **Header:** the Round screen shows the Region's name and favored Element; Help explains Regions and buying cells.
- **Sprites:** 12 new enemy sprites in `tools/make_sprites.py`.
- **AutoPlayer:** when a buy would only land in the Storage Ring, it also tries buying each buyable cell first and counts the cell's price in the cost. It buys about 4 cells per Sword Run and 2 for other Sects. Without cells, Sword wins about 10 points less.
- **Simulator** reports cells bought per Run and defeats per enemy. It is slower than before (about 17 to 25 minutes for 300 Runs of one Sect), mostly from the cell search.

**Tuning (Simulator).** The drafted roster dropped win rates to Sword 28%, Alchemy 10%, Mage 11%, Formation 6%. Region 2 hit 30 to 45% harder per second than the old Rounds 6 and 7, and Region 3 had 20 to 70% more effective health. Changes from the roster table above, all **(tune)**:

| Enemy | Drafted | Now |
|---|---|---|
| Nian | 90 health | 75 health |
| Fox Spirit | attack 4 every 1.2s | attack 3 every 1.2s |
| Hungry Ghost | attack 2 every 0.6s | attack 2 every 1.0s |
| Shui Gui | shield 10 every 4.0s | shield 8 every 4.0s |
| Yaksha | 50 health, attack 10 every 2.0s | 45 health, attack 8 every 2.2s |
| Rakshasa | 70 health, attack 13 | 60 health, attack 8 |
| Taotie | 110 health, attack 9, heal 8 | 75 health, attack 8, heal 6 |
| Terracotta Soldier | 75 health, armor 2, shield 6 | 45 health, armor 1, shield 5 |
| Jiangshi | 90 health, attack 10 | 55 health, attack 8 |
| Core Disciple | 85 health, attack 7, shield 10, heal 5 | 50 health, attack 6, shield 8, heal 4 |
| Demonic Cultivator | 75 health, attack 11, heal 6 | 50 health, attack 7, heal 5 |

The favored Element weight went from 2x to 1.5x: at 2x, Mirror Palace's Metal fed Sword's Metal Weapons and starved the other Sects (about 8 to 11 points each).

**Balance (Simulator, 300 Runs, all Items):**

| Sect | After M8 | After M9 |
|---|---|---|
| Sword | 55.7% | 57.0% |
| Alchemy | 40.0% | 38.3% |
| Mage | 40.0% | 32.3% |
| Formation | 36.3% | 33.3% |
| Sword, starting Items | 31.0% | 33.3% |

- Sword is within the 40 to 60% target. The spread between Sects grew from about 19 to about 25 points, so the other three need help, through their Items rather than the enemies, since Sword already clears Region 3 easily.
- Where Runs end: Sword falls almost only to the Mirror Sovereign. The other Sects fall at Boss 1 (about 9% for Alchemy and Mage), at Round 7 and Boss 2 (Mage about 20% at the Jade Serpent Matriarch), and at Round 11 (23 to 29%), mostly to Rakshasa, Demonic Cultivator and Terracotta Soldier groups.
- **Endless** (Sword, `--endless`): of 171 winners, 52 fall at Round 13, 55 at 14 to 15, 8 at 16 to 19, 55 at Round 20 (Jade Serpent Empress) and 1 later; deepest Round 24. Much as in M7.

### M10: living sprites

- **Poses.** Every Cultivator (one per Sect) and every enemy and Boss has a sprite for each required Pose; `docs/SPRITES.md` lists them, their fallbacks and how to add one. A content test fails if any is missing.
- **Afflicted** is one generic Pose per character with a shared overlay per Status drawn on top, so adding a Status adds one overlay, not one sprite per character.
- **Item sprites fit their footprint** at 16 pixels per cell. A rotated Item shows the same art turned 90 degrees. `tools/make_sprites.py` redraws the existing sprites at their footprint size.
- **Battle feedback:** floating numbers by kind, Status badges with stack counts under each health bar, a cooldown fill on each Item, a shared effect sprite per effect kind when an Item fires (replacing the white flash), and a faint glow on passive Items whose aura applies.
- **Statuses on the Cultivator** (for example enemy poison) are not in scope; the Pose list already covers them.
- **App icon.** The app has none today (no asset catalog). M10 adds one in the same pixel-art style and palette as the sprites, drawn as data by `tools/make_sprites.py` at a small size (32x32) and scaled up with hard pixel edges to the single 1024x1024 PNG iOS needs, in an asset catalog wired up in `project.yml`. No transparency, since iOS fills transparent icon pixels with black. It shows the Sword Cultivator's Backpack with a jian sticking out of it (decided with the developer on 2026-11-22).

### M10 build plan

Decided with the developer on 2026-11-22.

- **Order:** four steps, each its own change: (1) app icon, (2) Item sprites sized to their footprint, (3) Poses and Body Types, (4) battle feedback.
- **Body Types.** Each character has a Body Type, and characters of one Body Type get their Poses from shared transforms of their idle sprite. The Body Types are `figure` (the Cultivators, Disciples, Demonic Cultivator, Terracotta Soldier, Jiangshi), `beast` (Wild Boar, Fang Wolf, Nian, Fox Spirit, Kui, Taotie), `brute` (Iron-Back Ape, Stone Golem, Bronze Sentinel), `demon` (Lesser Imp, Blood Demon, Yaksha, Rakshasa), `spirit` (Spirit Wisp, Weeping Ghost, Hungry Ghost, Shui Gui), `cloud`, `serpent` and `mirror` (the Bosses). The Body Type lives only in `tools/make_sprites.py`; it is how a sprite is drawn, not content.
- **Overrides.** A character may replace one Pose with its own drawing. In M10: each Cultivator's `attack` and `victory`, and Jiangshi's `attack` (a hop).
- Bosses stay **16x16** in M10, drawn larger in the arena. One frame per Pose; the idle bob is done in code.
- Cultivators still need an `afflicted` Pose, though nothing can afflict them yet.
- `sprites.json` gains a `version` and stores each character's Poses nested, each Pose a list of frames.
- **2x1 Items** are drawn 32x16 in their own footprint.
- **Battle data.** `BattleSimulator` adds to each event: burn stacks per enemy, the amounts in the event (target, kind, amount) and each Item's cooldown progress. A test checks outcomes and determinism do not change.
- **Battle feedback.** Floating numbers by kind with pixel glyphs: damage white, burn orange, heal green, shield blue, reflect purple and pressure red on the Cultivator; big hits (about 2x the battle's median, **tune**) drawn larger. Burn and armor badges on enemies (armor shown all fight), a shield badge on the Cultivator. Enemy actions play the same `fx_` sprite over their target. A passive Item glows faintly while its aura has at least one target.

### M10 as built

- **Step 1, app icon:** drawn by `app_icon()` in `tools/make_sprites.py` and written to `App/Assets.xcassets/AppIcon.appiconset/icon-1024.png`.
- **Step 2, Item footprints:** the 31 multi-cell Items are redrawn at their footprint size: 1x2 Items as tall art (blades point up, hanging scrolls, a seated guardian lion), 2x1 Items lying flat, L-shapes using both arms, and 2x2 Items either drawn new (Heavy Broadsword) or redrawn at double size with a finer outline (`scaled()`). Content validation checks each Item sprite's size against its footprint and that pixels outside its cells are transparent. The Backpack draws one sprite across the whole footprint, turned with the Item, and shop cards turn their art with the offer.
- **Step 3, Poses:** `sprites.json` version 2 keeps Items in `sprites` and puts each character's Poses in `characters` (Pose name, then frames). `tools/make_sprites.py` draws each character once, idle, and builds the rest from its Body Type's transforms: `hit` shifts back and lightens, `afflicted` sags and darkens, `victory` rises with sparkles, `slain` lies down in grey (beasts roll onto their backs, spirits and clouds fade, mirrors shatter). The Cultivators' `attack` and `victory` and Jiangshi's `attack` (a hop) are their own drawings. `cast` is not drawn yet and falls back to `attack`. `GameCore` has `Pose` with its fallbacks and precedence, and validation requires every required Pose. In battle the arena picks the Pose by precedence; an Item firing a damaging effect is `attack`, any other is `cast`. The last moment of a fight stays up 1.2 s before the debrief, so `slain` and `victory` show. Enemies are not yet `afflicted` in battle: that needs burn stacks in battle events (step 4).
- **Step 4, battle feedback:** each `BattleEvent` also carries the numbers it produced (`amounts`: target, kind, amount), burn stacks per enemy and each cooldown Item's fill. The report adds each Item's fill rate per tick, so playback draws cooldowns smoothly between events, and the passive Items whose aura has a target. All new fields are optional, so older saves still load, and a Simulator run gives identical results before and after. The arena shows floating numbers by kind (pixel badges for burn and shield, `+` for heal, `↩` for reflect), drawn larger for hits at least twice the battle's median (**tune**); burn and armor badges under enemy health bars and a shield badge for the Cultivator; burning enemies in the `afflicted` Pose with the `status_burn` overlay; the `fx_` sprite of an Item's first effect over it when it fires (replacing the white flash); enemy actions' `fx_` sprite over their target; a cooldown bar along the top of each Item's center cell; and a faint green glow on passive Items whose aura applies. Content validation requires every `status_`, `badge_` and `fx_` sprite.

## 14j. M11 decisions: Sect details, music and Seal

Decided with the developer on 2026-11-22. Three independent steps, one PR each.

### Step 1: Sect details

- **Flow.** Tapping a Sect on Sect Select opens a sheet instead of starting the Run. The sheet shows the Cultivator sprite large at the top, then **Info** and **Stats** tabs, and always opens on Info. A **Begin Run** button is pinned at the bottom.
- **Locked Sects** open the sheet too. Info and Stats are visible; Begin Run is replaced by the unlock progress ("3/5 Bosses").
- **Info** comes from a new `details` field in `paths.json`: how the grid rule works, what the boosted Type gets, and 2 or 3 tips. It also holds an **example Backpack**: real Items on real cells, drawn with their sprites, with the rule highlighted as the Backpack already does it (Line and Cluster glow, Pattern outline, Head Start as cooldown fill) and a one-line caption. The example is static; tapping it does nothing.
- **Example Items** are ones available from the start where possible, so the example is a build a new player can make.
- **Stats** come from `balance.json`, read the same way for every Sect: max health, starting Spirit Stones, Storage Ring slots, free rerolls per Round, and a mini drawing of the starting Backpack against the full grid with the cells each Breakthrough adds. Every Sect shows the same numbers today; per-Sect stats are a section 16 idea.
- **Content tests:** every Sect has `details` and an example; the example uses real Items on legal cells; and running the real `BuildAnalysis` on it forms what the caption claims (a Line for Sword, a Cluster with a Pill echo for Alchemy, Head Start and a long-range Scroll for Mage, at least one Pattern for Formation).
- **No Skins tab** until the first Skin exists. No save changes.
- The `details` text and examples are drafted by Claude and edited by the developer in review.
- **As built:** `PathDetails` and `PathExample` in `GameCore` (`PathDetails.swift`); `ContentLibrary.showcase(pathID:)` builds the example on the starting cells, runs `BuildAnalysis`, and returns the Items the rule acts on, each Item's Head Start and any problems, which content validation reports. `startingStats(pathID:)` feeds the Stats tab. The app draws the example with `BackpackView` (rule Items glow, Head Start as cooldown fill) in `PathDetailsView.swift`. Locked Sect cards are tappable now.
- **Bought Cells on the Stats tab** (decided 2026-12-02): the mini Backpack also colors the cells that can be bought in the shop, corners included, each with a faint fill and a "+", matching the Round screen. Each corner takes the faint color of the Breakthrough that puts it on sale; the other buyable cells are grey (changed by the developer the same day, replacing one Spirit Stones color). The key is a 2 by 2 grid: Start, Breakthrough 1, Breakthrough 2, and "Buy: +20" in grey; the corners have no key entry. `PathStartingStats.buyableCells` and `buyableAfterBreakthrough` come from `balance.json`. The Info tab's example is unchanged.

### Step 2: music

- **Three tracks**, synthesized at runtime like the M7 loop: `sounds.json` `music` becomes a map of named tracks (BPM and voices), with a version bump.
  - **Menu** (about 70 BPM, **tune**): slow and sparse, a melody over a soft drone. Plays on Home, Sect Select, Collection Log, Themes and Settings.
  - **Shop** (the current 84 BPM loop): the Round screen and Breakthrough.
  - **Battle** (about 120 BPM, **tune**): a bass ostinato and a noise percussion voice. The Battle screen.
  - All three are in D minor pentatonic, so they sound like one family and crossfade cleanly.
- **Transitions:** a crossfade of about 0.6 s (**tune**). Battle and Shop restart from the top each time they come in; Menu picks up where it left off.
- **After a fight** the Battle track fades out, so the victory or defeat sound plays alone. The debrief and the Run Summary stay quiet. The Shop track comes in with the next Round's screen.
- The single **Music** toggle in Settings controls all three tracks.
- **As built:** `sounds.json` version 2 has `music` as a map of `menu`, `shop` and `battle` loops plus `crossfadeSeconds`; validation requires all three. `SoundBank.Track.during(_:battle:)` in `GameCore` picks the track during a Run (tested); the app picks Menu outside one. The app keeps one player per track and ramps their volumes; Menu pauses so it can resume, the others stop. The Shop loop keeps its B♭ bass note, so the key test checks D minor for every voice and pentatonic for melodies only.

### Step 3: Seal

- **Rule.** Each shop offer can be **Sealed** for free, with no limit. A Sealed offer keeps its slot, Tier and price through rerolls, new Rounds, Breakthroughs and new Regions, until it is bought or unsealed. Buying it empties the slot as usual. With all 5 offers Sealed, reroll is disabled.
- **Determinism.** Rerolls and new Rounds redraw only the unsealed slots, from the Run's seeded generator. Tests cover a Sealed offer surviving a reroll and a new Round, and the same seed giving the same shop.
- **Save.** `ShopOffer` gets an optional Sealed flag, so older saves still load.
- **Interaction.** A seal icon in the corner of each shop card toggles the Seal with one tap; the Item details sheet also has a Seal / Unseal button. A Sealed card shows a pixel seal overlay (a sprite in `sprites.json`, checked by content tests) and Sealing plays a sound effect.
- **Simulator.** The auto-player does not Seal in this step, so simulated results are identical before and after. Teaching it to Seal, and a balance pass, are a follow-up.
- **As built:** `ShopOffer.sealed` (optional), `Run.toggleSeal(slot:)`, `Run.canReroll` and `RunError.allSealed`; `rollShop` keeps Sealed slots and draws the others in order. A 200-Run Simulator pass for Sword and Alchemy gave identical results before and after. The seal is the `ui_seal` sprite (a paper talisman) with a red card border, plus a `seal` sound effect; an empty slot left by buying a Sealed offer is drawn again on the next reroll or Round.

## 14k. M12 to M16 decisions: Recipes, Tiers and longer Regions

Decided with the developer on 2026-11-23. M12 is built; M13 to M16 are planned. These supersede the parts of sections 2, 3, 5, 8, 9 and 14c they contradict once each milestone lands; those sections are updated as each one is built. Numbers are **(tune)**.

### Tiers and Refinement (M13, ADR 0006)

- **Tier is fixed per Item**, 1 to 6, shown as stars and a frame color, with grade names: **Mortal, Spirit, Earth, Heaven, Saint, Immortal**.
- **Base Items** (not made by a Recipe) are Tier 1 to 3. Evolved Items are Tier 2 to 6.
- **Copy Refinement is removed.** Three identical Items no longer combine. Duplicates matter only where a Recipe takes two copies of one Item.
- **Item numbers are written by hand.** The Tier power multipliers (2.2, 4.5) go away; Tier sets a power budget for the Simulator report only.
- **Prices come from Tier:** 3, 6, 10, 15, 21, (tune) for Tiers 1 to 5, with an optional override per Item. Selling gives back half.

### Recipes (M13)

- A Recipe is a pair of Items: two different Items, or **two copies of one Item**. Crafting stays automatic on adjacency (14c).
- **Result Tier** = the higher ingredient's Tier + 1, at most 6. Content validation enforces it.
- **Chains:** an Evolved Item can be an ingredient of a further Recipe, up to 3 steps deep. The same pair of Items never makes two different results.
- **Result size:** a result covers at least as many cells as its larger ingredient (content validation).
- **Where the result goes:** the larger ingredient's cells if it fits there, else any legal spot, else the Storage Ring, else the Recipe waits and both ingredients show a "no room" hint.
- **Shared Items:** neutral Items reach every Sect, but each Sect has its own Recipes for them (for example, Whetstone + a Sword Weapon and Whetstone + an Alchemy Pill make different results).
- **Count:** about 8 to 10 Recipes per Sect, about 40 in all (M16). *(Raised to about 97 by M48, see 14ac.)*
- **Saves:** `run.json` gets a new schema version. An in-progress old Run is abandoned on load and pays partial rewards. Insight, unlocks, discoveries and cosmetics carry over. The Collection Log's "best Tier" becomes "times crafted" for Evolved Items.

### M13 as built

Built on 2026-11-23.

- **Content:** every Item in `items.json` has a `tier`. Today's Base Items are all Tier 1 and the 10 Evolved Items Tier 2, as the M16 plan expects. Evolved Items had their old Tier 2 multiplier (2.2) written into their numbers, rounded, so they keep their strength; their price overrides were dropped, so they cost the Tier 2 price (6). `balance.json` replaces `basePrice`, `tierPriceMultipliers` and `tierPowerMultipliers` with `tierPrices` (3, 6, 10, 15, 21, 28).
- **Living Staff** became an L-shape (the same footprint as Vine Charm) with a new sprite, since the result-size rule no longer let a 2-cell result come from Vine Charm's 3 cells.
- **Rules in `GameCore`:** `PlacedItem` and `ShopOffer` no longer carry a Tier; `ItemDefinition.tier` does. `Run.refineAll` crafts Recipes only, including copy Recipes and chains. A result with no room in the Backpack goes to the Storage Ring (`RefinementEvent.stored`); with no room there either, `recipeHints` reports the pair as `noRoom`, and selling or storing an Item retries waiting Recipes. Validation checks the result Tier, the result size, chain depth (3) and loops, and that Base Items are Tier 1 to 3.
- **Shop:** Base Items are weighted by `tierOdds` for their Tier times the Region's Element weight. With only Tier 1 Base Items today, the odds change nothing yet.
- **Saves:** `run.json` is schema 2 (`GameCore.runSchemaVersion`); `meta.json` and `settings.json` stay at 1. On launch, a schema 1 Run is read only far enough to pay partial rewards as an abandoned Run, then deleted, with a toast. Old Collection Log entries load with "best Tier" dropped and "times crafted" at 0.
- **App:** Tier stars come from the Item, with frame colors for all six grades; Item details name the grade. Shop cards no longer show "1/3" and "Refine!"; they show "Recipe!" (or "?" when undiscovered) when buying the offer would complete a Recipe pair. A waiting Recipe shows a red "no room" mark on both ingredients. Help, the tutorial tip and the Collection Log ("Crafted N times") were reworded.

**Balance (Simulator, 300 Runs, all Items, still 12 Rounds):**

| Sect | After M9 | After M13 |
|---|---|---|
| Sword | 57.0% | 62.3% |
| Alchemy | 38.3% | 15.0% |
| Mage | 32.3% | 7.7% |
| Formation | 33.3% | 3.7% |

- Without copy Refinement and the shop's Tier 2 offers (2.2x power), the other three Sects lost most of their late power: Mage and Alchemy now fall mostly at Boss 2 (Jade Serpent Matriarch) and Round 11. Sword gained a little, since it now meets fewer of its own big hits reflected by the Mirror Sovereign.
- This is expected to be fixed by M16's re-graded Items (Tier 2 and 3 Base Items) and Recipe chains, which the developer reviews before any JSON is written. No numbers were tuned in M13.

### Run structure (M14)

- **A Region is 6 Rounds:** 4 fights, 1 **Fortuitous Encounter** at a seeded spot in Rounds 2 to 5, and the Boss. A Run is **18 Rounds**: Bosses at 6, 12 and 18, Breakthroughs after 6 and 12. Run target about **14 minutes**.
- Fights are authored per Region as "fight 1 to 4", not by Round number. Each Region gains a 4th group list, built from existing enemies first.
- **Enemy scaling** is stretched so Round 18 is about as hard as today's Round 12.
- **Fortuitous Encounter:** replaces the battle; the shop still happens that Round. Kinds are JSON content; the seed picks one per Region. Every option is a choice with no hidden penalty. Starter set: **Hermit's Gift** (pick 1 of 3 free Items), **Spirit Spring** (full heal or +max health), **Ancient Tomb** (an optional hard fight for an Evolved Item), **Sect Library** (reveal one undiscovered Recipe), **Gambling Den** (stake Spirit Stones).
- **Treasure Pavilion:** after Bosses 1 and 2 and every Endless Boss, before the Breakthrough or Boons: a one-time shop of **3** Evolved Items, priced by Tier, no rerolls. It offers any Evolved Item except the **last step of a Recipe chain**, which must always be crafted. Buying one discovers that Item; its Recipe stays hidden until crafted.
- **Shop Tier odds** (Base Items): Region 1 Tier 1, with a little Tier 2 from Round 4; Region 2 mostly Tier 1 and 2; Region 3 Tier 2 and 3 with some Tier 1 (tune).
- **Endless:** 6-Round passes, each with a Fortuitous Encounter, its Endless Boss and a Treasure Pavilion.
- **Rivals** (still not built) move to Rounds 9 and 15.
- **Backpack growth** is unchanged; the Simulator decides. If cells are too scarce, cheaper cells come before a bigger grid.

### M14 as built

Built on 2026-11-23. Provisional calls the plan above did not settle are marked **(provisional)**; numbers are **(tune)**.

- **Content:** `balance.json` has 18 Rounds, Breakthroughs at 6 and 12 and `pavilionSize` 3. Each Region's `rounds` became `fights` (4 lists). The new 4th fight per Region, from existing enemies: Thunder Peak `Nian + Wild Boar`, `Kui + Fang Wolf`, `Iron-Back Ape + Outer Disciple`; Jade Serpent Marsh `Shui Gui + Fox Spirit`, `Yaksha + Hungry Ghost`, `Weeping Ghost + Spirit Wisp + Lesser Imp`; Mirror Palace `Taotie + Terracotta Soldier`, `Rakshasa + Jiangshi`, `Demonic Cultivator + Stone Golem + Inner Disciple`. It sits last, just before the Boss.
- **Scaling:** `enemyHealthPerRound` 0.45 to 0.29 and `enemyDamagePerRound` 0.2 to 0.13 (both times 11/17), so Round 18 scales like the old Round 12. Endless still counts each Round as 2.
- **Shop Tier odds:** Tier 1 only from Round 1; 90/10 Tier 1/2 from Round 4; 60/40 from Round 7; 20/50/30 Tier 1/2/3 from Round 13. Until M16 adds Tier 2 and 3 Base Items they change nothing.
- **Fortuitous Encounters** are `Content/encounters.json`: an id, name, flavor, `kind` (gift, spring, tomb, library, gamble) and its numbers. The Run plans each Region pass's Encounter when the pass begins: a seeded place (Rounds 2 to 5 of the Region) and a seeded kind that does not repeat until every usable kind has come up.
  - The shop happens first; the Fight button becomes **Go on**, which needs a Legal Arrangement like a fight. The Encounter Round counts as cleared and pays the usual income, but not the win heal **(provisional)**.
  - **Hermit's Gift:** pick 1 of 3 Base Items, drawn like the shop. **Spirit Spring:** heal to full, or +12 maximum health for the Run. **Ancient Tomb:** fight the Region's signature enemy at 160% health and damage for one Evolved Item, drawn from the same pool as the Treasure Pavilion; losing never ends the Run, you flee with at least 1 health **(provisional)**. It is never planned when that pool is empty, which with today's content is always. **Sect Library:** learn one undiscovered Recipe the Sect can craft (it counts as discovered in the Collection Log, and the first craft still pays Insight), or 6 Spirit Stones when none is left. **Gambling Den:** stake 5, 10 or 20 Spirit Stones on a 50% chance to win the same again.
  - Every Encounter can be walked away from, and every option states its cost and odds.
- **Treasure Pavilion:** after each Boss that does not end the Run. The Breakthrough's cells and full heal come first, so bought Items have room, then the Pavilion, then the Boon choice **(provisional)**. Bought Items go to the first free Backpack spot, else the Storage Ring. It is skipped when nothing can be offered; with today's content every Evolved Item is the last step of its chain, so it never opens until M16 adds chains.
- **Saves:** new optional `run.json` fields (`encounterPlans`, `activeEncounter`, `pavilion`, `bonusMaxHealth`); the schema stays 2. A schema 2 Run saved mid-way by M13 carries on with 18 Rounds and its first Encounter in its next Region.
- **AutoPlayer:** takes the Encounter option that leaves the Run best placed (Backpack score, health, Spirit Stones), never gambles, and buys Pavilion Items worth their price. The Simulator lists Encounter choices and Pavilion buys.

**Balance (Simulator, 300 Runs, all Items):**

| Sect | M13 (12 Rounds) | M14 (18 Rounds) |
|---|---|---|
| Sword | 62.3% | 76.0% |
| Alchemy | 15.0% | 22.7% |
| Mage | 7.7% | 21.0% |
| Formation | 3.7% | 10.3% |

- 18 Rounds with the stretched scaling are easier than 12: six more shops, more income and Spirit Stones for cells (Sword buys 8.5 of the 10 per Run, the others 5 to 7), and three Fortuitous Encounters.
- Sword now falls mostly to the Mirror Sovereign. The other Sects fall mostly in Region 3's fights (Inner Disciple, Rakshasa, Demonic Cultivator, Jiangshi, Terracotta Soldier groups) and at Boss 2.
- The AutoPlayer took Absorb over Drink about 3 to 1 at the Spirit Spring, always studied at the Library and never gambled. The Treasure Pavilion never opened and the Ancient Tomb was never planned, since today's Evolved Items are all last steps.
- Not tuned: M16 re-grades Items and adds chains, then tunes against these numbers.

### Item info overlay (M15)

- Selecting an Item (in the shop, Backpack or Storage Ring) opens an **overlay over the Backpack**, closed by tapping outside it. It shows the Item's stats (effects, cooldown, synergies, Tier, tags) instead of its price and how to buy it.
- Below the stats, a **Recipe strip** lists every Recipe the Item belongs to, once the Item is discovered. A partner Item that is undiscovered or locked is a **black silhouette** named "???". A result is a silhouette until that Recipe is crafted. The "something resonates" glow stays.
- **Tapping through:** tapping a shown Item opens its info, with a back trail (as in the reference game). Tapping a silhouetted **result** shows that Item's own Recipe, with its ingredients revealed or silhouetted the same way. Tapping a silhouetted Base Item does nothing.

### M15 as built

Built on 2026-11-23.

- **Rules in `GameCore`:** `ItemCodex` (`Sources/GameCore/Codex.swift`) builds the Recipe strip from the content and the Collection Log, so the view only draws it. An Item is shown once discovered and, if it costs Insight, unlocked; a result once its Recipe is crafted or learned at a Sect Library. A silhouetted Evolved Item opens its own Recipe; a silhouetted Base Item does nothing. An Evolved Item's strip starts with the Recipe that makes it.
- **Overlay:** selecting an Item opens it over the Backpack and the Storage Ring, the full width of the screen, with the rest of the screen dimmed. Tapping outside closes it but keeps the Item selected, so its reach highlight shows; selecting the Item again deselects it, and the info card's "i" reopens the overlay **(provisional)**. The first page has the Item's live numbers and its Sell (owned) or Seal (shop) button, which used to be in the details sheet; the sheet is gone. The back button names the page it returns to.
- The info card for a shop offer now shows its first rule instead of its price and how to buy it. The "something resonates" line shows under any undiscovered Recipe whose ingredients are both in the Backpack.

### Quick wins (M12)

- **App icon:** a bag with a jian (handle up) and a staff (crystal up) sticking out and Spirit Stones spilling from it, drawn in `tools/make_sprites.py` in the sprite palette at 32x32, scaled up. It replaces the M10 icon.
- **Random Sect:** a "Random" card on Sect Select picks among unlocked Sects with the new Run's seed, shows the pick with a short flourish, then opens that Sect's details sheet with Begin Run. No bonus.
- **As built:** `app_icon()` in `tools/make_sprites.py` draws the pouch, jian, staff and Spirit Stones, keeping clear of the rounded corners. `MetaProgress.startablePaths` and `randomPath(seed:content:)` in `GameCore` pick the Sect from the seed with their own generator, so the Run is the same as one started on that Sect directly (tested). The Random Sect card sits above the Sects, shuffles through the startable Cultivators and lands on the pick, and the details sheet shows "Random pick" and begins the Run with that seed. With only Sword unlocked, it always picks Sword.

### Content and balance (M16)

- **Drafting:** Claude drafts a Tier table for all Items and a Recipe table (chains, shared-Item Recipes, footprints) into this document; the developer edits them in review before any JSON is written. Today's 10 Recipes become Tier 1 + Tier 1 to Tier 2, and each grows into a chain.
- **Item balance** weighs size (cells are scarce), effect (damage, speed, shield, healing, abilities) and cost (Spirit Stones and how hard the Item is to get). The Simulator reports each Item's **contribution per cell and per Spirit Stone**, against a band by Tier; Items outside the band are flagged, not failed.
- **Enemy role table:** for every enemy, its strength, its weakness and which build gap it tests where it sits in the Run. Tuning works against that table.
- **AutoPlayer** plays as an expert who knows every Recipe: it chases chains, buys from the Treasure Pavilion and takes the best expected-value option in Fortuitous Encounters.

## 14l. M16 drafts for review: Tiers, Recipes and enemy roles

Drafted by Claude on 2026-11-23, as 14k's M16 plan asks. The developer approved the drafts as written ("go ahead with writing and tuning"), so the open questions below were settled as drafted: copy Recipes may make last steps, and the three neutral Recipes stay. The tables are now in the JSON; the effect sketches became the numbers listed in "M16 as built" below, which wins where they differ. Every result follows the M13 rules (one Tier above its higher ingredient, at least as many cells as its larger ingredient, chains at most 3 steps), and every effect uses only effect kinds the battle already has (damage, damage to all, heal, shield, burn, firing adjacent Items), so no new battle code is needed. All numbers are **(tune)**.

### Base Item Tiers

Today every Base Item is Tier 1. The draft moves a few up. A Base Item that is an ingredient of one of today's 10 Recipes stays Tier 1, so those Recipes stay Tier 1 + Tier 1 to Tier 2. A re-graded Item is re-numbered to its Tier's power budget (`tierPowerBudget`: 1.0, 1.9, 3.0 per cell for Tiers 1 to 3) with the Simulator's per-cell report, and its price override is dropped so it costs its Tier's price.

| Sect | Tier 2 | Tier 3 |
|---|---|---|
| Sword | Heavy Broadsword, Twin Hooks | Sword Intent Scroll |
| Neutral | Turtle Shell, Lucky Coin, Spirit Fox | |
| Alchemy | Cauldron Toad, Thousand Herbs Manual, Cinnabar Pill | Alchemy Furnace, Nine-Turn Elixir |
| Mage | Chain Lightning Scroll, Star Chart, Paper Crane | Meteor Scroll |
| Formation | Thunder Flag, Tiger Banner, Guardian Lion | Five-Element Array |

Every other Base Item stays Tier 1. Each Sect keeps at least 6 Tier 1 Items that need no unlock, so Region 1's shop (Tier 1 only) still has enough to offer. Tier 3 Base Items only appear from Round 13 (30% weight), which makes the big 2x2 Items late finds.

### Recipes

41 Recipes: 10 today (marked **now**), 31 new. A chain's middle steps can be offered in the Treasure Pavilion and the Ancient Tomb; its last step (marked **last**) is always crafted. Effects are sketches; the JSON numbers come from the Tier budget and the Simulator.

**Sword (11)**

| # | Ingredients (Tier) | Result (Tier, shape) | Effect sketch | Step |
|---|---|---|---|---|
| S1 | Rusty Jian (1) + Whetstone (1) | Honed Jian (2, 1x2) | now | 1 of 3 |
| S2 | Honed Jian (2) + Twin Hooks (2) | Twin Dragon Jian (3, L) | Metal Weapon: fast hits, faster per Weapon in its row and column | 2 of 3 |
| S3 | Twin Dragon Jian (3) + Sword Intent Scroll (3) | Heaven-Splitting Sword (4, 2x2) | Metal Weapon: damage to all, fires adjacent Weapons each time | last |
| S4 | Flame Edge (1) + Fire Crow (1) | Phoenix Edge (2, 1x2) | now | 1 of 2 |
| S5 | Phoenix Edge (2) + Spirit Fox (2) | Vermilion Bird Blade (3, 1x2) | Fire Weapon: damage and heavy burn, more burn per adjacent Fire or Beast | last |
| S6 | Thunder Saber (1) + Wind Slash Talisman (1) | Storm Saber (2, 1x2) | now | 1 of 2 |
| S7 | Storm Saber (2) + Thunder Hawk (1) | Thunderclap Saber (3, 1x2) | Lightning Weapon: damage to all, fires adjacent Weapons twice per battle | last |
| S8 | Bamboo Staff (1) + Vine Charm (1) | Living Staff (2, L) | now | last |
| S9 | Flying Dagger (1) + Ghost Needle (1) | Phantom Dagger (2, 1x1) | now | 1 of 2 |
| S10 | Phantom Dagger (2) + Phantom Dagger (2) | Thousand Phantom Blades (3, 1x2) | Metal Weapon: very fast small hits (two copies) | last |
| S11 | Sword Scripture (1) + Hundred Cuts Manual (1) | Thousand Cuts Canon (2, 1x2) | now | last |

**Alchemy (9)**

| # | Ingredients (Tier) | Result (Tier, shape) | Effect sketch | Step |
|---|---|---|---|---|
| A1 | Fire Pill (1) + Thunder Pellet (1) | Thunderfire Pill (2, 1x1) | now | 1 of 3 |
| A2 | Thunderfire Pill (2) + Cinnabar Pill (2) | Nine Heavens Thunder Pill (3, 1x1) | Lightning Pill: damage to all and burn, more per connected Pill | 2 of 3 |
| A3 | Nine Heavens Thunder Pill (3) + Alchemy Furnace (3) | Heaven-Fire Cauldron (4, 2x2) | Fire Charm: big damage to all; adjacent Pills fire faster | last |
| A4 | Qi Condensing Pill (1) + Herb Basket (1) | Spirit Spring Pill (2, 1x2) | now | 1 of 2 |
| A5 | Spirit Spring Pill (2) + Nine-Turn Elixir (3) | Rebirth Elixir (4, 1x2) | Wood Pill: large heal and shield on a slow cooldown | last |
| A6 | Qi Condensing Pill (1) + Qi Condensing Pill (1) | Foundation Pill (2, 1x1) | Wood Pill: heal, +10 maximum health (two copies) | last |
| A7 | Venom Pill (1) + Cauldron Toad (2) | Toad Venom Pill (3, 1x1) | Water Pill: damage and heavy burn | last |
| A8 | Whetstone (1) + Iron Bone Pill (1) | Bone-Forging Pill (2, 1x1) | Metal Pill: shield; adjacent Pills +damage (shared Whetstone) | last |
| A9 | Golden Core Pill (1) + Iron Bone Pill (1) | Golden Body Pill (2, 1x1) | Earth Pill: big shield at battle start and a small one on a cooldown | last |

**Mage (9)**

| # | Ingredients (Tier) | Result (Tier, shape) | Effect sketch | Step |
|---|---|---|---|---|
| M1 | Fireball Scroll (1) + Ice Lance Scroll (1) | Steam Burst Scroll (2, 1x1) | now | 1 of 3 |
| M2 | Steam Burst Scroll (2) + Chain Lightning Scroll (2) | Tempest Scroll (3, 1x2) | Lightning Scroll: damage to all and burn | 2 of 3 |
| M3 | Tempest Scroll (3) + Meteor Scroll (3) | Starfall Scripture (4, 2x2) | Fire Scroll: one huge hit and damage to all, slow | last |
| M4 | Fireball Scroll (1) + Fireball Scroll (1) | Twin Flame Scroll (2, 1x1) | Fire Scroll: two fast hits' worth of damage (two copies) | last |
| M5 | Barrier Scroll (1) + Mana Spring (1) | Mirror Ward Scroll (2, 1x2) | Earth Scroll: shield, more per adjacent Scroll | last |
| M6 | Healing Sutra (1) + Spirit Ink Scroll (1) | Lotus Sutra (2, 1x2) | Wood Scroll: heal; adjacent Scrolls fire faster | last |
| M7 | Whetstone (1) + Paper Crane (2) | Steel Crane (3, 1x1) | Metal Beast: fast hits, faster next to Scrolls (shared Whetstone) | last |
| M8 | Echo Scroll (1) + Arcane Focus (1) | Resonance Focus (2, 1x1) | Lightning Charm: fires adjacent Scrolls; adjacent Scrolls +power | 1 of 2 |
| M9 | Star Chart (2) + Resonance Focus (2) | Celestial Orrery (3, 1x2) | Metal Scroll: adjacent Scrolls and Lightning Items +power | last |

**Formation (9)**

| # | Ingredients (Tier) | Result (Tier, shape) | Effect sketch | Step |
|---|---|---|---|---|
| F1 | Command Flag (1) + Ward Flag (1) | General's Standard (2, 1x1) | now | 1 of 3 |
| F2 | General's Standard (2) + Tiger Banner (2) | Marshal's Standard (3, 1x1) | Metal Flag: damage and shield; adjacent Beasts faster | 2 of 3 |
| F3 | Marshal's Standard (3) + Five-Element Array (3) | Heavenly Gate Banner (4, 1x1) | Earth Flag: damage, burn and shield; still a 1x1 Flag, so it counts for Patterns | last |
| F4 | Wind Pennant (1) + Wind Pennant (1) | Gale Banner (2, 1x1) | Lightning Flag: damage to all (two copies) | last |
| F5 | Signal Fire Flag (1) + War Banner (1) | Beacon Banner (2, 1x1) | Fire Flag: burn; adjacent Beasts +power | last |
| F6 | Healing Flag (1) + Ward Flag (1) | Sanctuary Flag (2, 1x1) | Wood Flag: heal and shield | last |
| F7 | Guardian Lion (2) + Bronze Gong (1) | Bronze Lion (3, 1x2) | Metal Beast: heavy hits, faster per adjacent Flag | last |
| F8 | Whetstone (1) + Command Flag (1) | Steel Command Flag (2, 1x1) | Metal Flag: damage; adjacent Flags +damage (shared Whetstone) | last |
| F9 | Array Core (1) + Thunder Flag (2) | Lightning Array Core (3, 1x1) | Lightning Charm: damage to all, more per adjacent Flag | last |

**Neutral, every Sect (3)**

| # | Ingredients (Tier) | Result (Tier, shape) | Effect sketch | Step |
|---|---|---|---|---|
| N1 | Minor Healing Pill (1) + Minor Healing Pill (1) | Greater Healing Pill (2, 1x1) | Wood Pill: big heal at battle start, used up (two copies) | last |
| N2 | Qi Gourd (1) + Turtle Shell (2) | Black Tortoise Shell (3, 2x2) | Water Charm: big shield at battle start and on a slow cooldown | last |
| N3 | Jade Pendant (1) + Lucky Coin (2) | Jade Fortune Charm (3, 1x1) | Earth Charm: +maximum health, +1 Spirit Stone per won Round | last |

- **Counts:** Sword 11, Alchemy 9, Mage 9, Formation 9, Neutral 3. Four chains of 3 steps (S1 to S3, A1 to A3, M1 to M3, F1 to F3), seven of 2 steps, and 6 Recipes that take two copies.
- **Shared Whetstone:** S1, A8, M7 and F8 make four different results, one per Sect.
- **Treasure Pavilion pool** (middle steps): Honed Jian, Twin Dragon Jian, Phoenix Edge, Storm Saber, Phantom Dagger, Thunderfire Pill, Nine Heavens Thunder Pill, Spirit Spring Pill, Steam Burst Scroll, Tempest Scroll, Resonance Focus, General's Standard, Marshal's Standard. Sword gets 5, Alchemy 3, Mage 3, Formation 2; a Sect with fewer than 3 shows fewer offers.
- **Sprites:** 31 new Evolved Item sprites, sized to their shapes.
- **Open questions for review:** should a copy Recipe (S10, A6, M4, F4, N1) be allowed to make a last step, or should copies only start chains? Should neutral Recipes (N1 to N3) exist at all, or should every Recipe belong to a Sect?

### Enemy role table

What each enemy is strong at, what beats it, and which gap in a build it tests where it stands in the Run. Tuning works against this table: if an enemy beats builds for a reason not listed here, its numbers are off.

| Enemy | Where | Strength | Weakness | Tests |
|---|---|---|---|---|
| Wild Boar | Region 1, fights 1 and 4 | steady hits | low health | any damage at all |
| Fang Wolf | Region 1, fights 1 to 2 and 4 | very fast small hits | low health | early shield or healing |
| Outer Disciple | Region 1, fights 1 to 2 and 4 | heals | modest damage | damage that outpaces small heals |
| Kui, Thunder Ox | Region 1, fights 2 to 4 | big slow hits | slow | burst before the second hit |
| Iron-Back Ape | Region 1, fights 3 to 4 | armor 1, big hits | slow | damage that gets through armor (each hit loses 1) |
| Nian (signature) | Region 1, fights 3 to 4 | most health in Region 1, armor 1 | average damage | sustained damage, ahead of Boss 1 |
| Lesser Heavenly Tribulation (Boss 1) | Round 6 | damage rises every second | no defenses | killing fast (slow damage loses) |
| Spirit Wisp | Region 2, fights 1, 2 and 4 | shields itself | tiny health | damage over shields (burn ignores them) |
| Hungry Ghost | Region 2, fights 1, 3 and 4 | fast hits, heals | low health | burst over healing |
| Lesser Imp | Region 2, fights 1 to 4 | hits hard, hurts itself | fragile | shield to outlast it |
| Weeping Ghost | Region 2, fights 2 to 4 | heals | slow hits | damage over healing |
| Fox Spirit | Region 2, fights 1 to 4 | heals often | low damage | burst or burn over healing |
| Yaksha | Region 2, fights 2 to 4 | big hits, hurts itself | fragile | shield or healing for one heavy blow |
| Shui Gui (signature) | Region 2, fights 3 to 4 | shields and decent hits | no healing | sustained damage through shields, ahead of Boss 2 |
| Jade Serpent Matriarch (Boss 2) | Round 12 | heals 70 every 5 seconds | no armor | burst: about 70 damage in 5 seconds, or burn |
| Terracotta Soldier | Region 3, fights 1 to 4 | armor 1, shields | modest damage | big hits through armor and shields |
| Jiangshi | Region 3, fights 1, 3 and 4 | armor 1, big hits | slow | a fast kill before the hits stack up |
| Bronze Sentinel | Region 3, fights 1 and 3 | armor 1, shields | low damage | damage through shields over time |
| Stone Golem | Region 3, fights 2 and 4 | armor 2, most health | slow | hits big enough to beat armor 2 |
| Blood Demon | Region 3, fight 1 | big hits, hurts itself | self-damage | shield and healing |
| Rakshasa | Region 3, fights 2 to 4 | big hits, hurts itself | self-damage | shield and healing in a group |
| Inner Disciple | Region 3, fights 1, 3 and 4 | shields, fast hits | modest health | steady damage |
| Core Disciple | Region 3, fights 1 and 3 | shields and heals | modest damage | damage that outpaces shields and heals |
| Demonic Cultivator | Region 3, fights 2 to 4 | hits hard and heals | hurts itself | burst |
| Taotie (signature) | Region 3, fights 2 to 4 | armor 2, heals | average damage | big hits through armor plus burst over healing, ahead of Boss 3 |
| Mirror Sovereign (Boss 3) | Round 18 | may bounce each burn onto the Cultivator (14n; was: reflects hits of 45 or more) | no armor or healing | direct damage, not burn |
| Endless Bosses | every 6 Rounds in Endless | two Boss mechanics each | as their parts | a build with no single weakness |

- **Gaps the table shows:** nothing before Region 3 tests armor hard, so Region 3's armor (Stone Golem, Taotie) can surprise builds made of many small hits, which is also what Boss 3 rewards. That tension is intended, but worth checking with the per-enemy defeat counts. Region 2's healers all test burst, which Alchemy and Formation lack most (14k's M13 numbers): their Tier 2 and 3 Items and chains should add burst.

### What is built in M16 so far

- **Simulator:** after the per-battle table, a **per cell and per Spirit Stone** report against `tierPowerBudget` in `balance.json` (report only). The reference is the median per-cell contribution of Tier 1 Items that fire; Items outside 0.6x to 1.6x of their Tier's budget are flagged LOW or HIGH. Passive Items are left out, since their value shows in the Items they boost. On today's content (Sword, 20 Runs) every Evolved Item and several Tier 1 Sword Weapons (Ghost Needle, Rusty Jian, Flying Dagger) are flagged HIGH, which is what the re-grade should fix.
- **AutoPlayer:** plays as an expert who knows every Recipe. After shopping it moves an ingredient next to its partner when the craft raises the Backpack's score, and always when the result leads on to a further Recipe (a chain). An offer that would complete a Recipe pair is valued after the craft. It already buys from the Treasure Pavilion and takes the best Fortuitous Encounter option (M14).
- **Balance with the new AutoPlayer** (Simulator, 300 Runs, all Items, today's content): Sword 74.3%, Alchemy 24.0%, Mage 20.0%, Formation 10.0%, against 76.0, 22.7, 21.0 and 10.3 in M14, so within noise. It crafts more (Living Staff and Thousand Cuts Canon now show up), but today's Recipes are single steps, so there are no chains to chase yet.
### M16 as built

Built on 2026-11-23, after the developer approved the drafts.

- **Content:** `items.json` has the 21 re-graded Base Items (their price overrides dropped, so they cost their Tier's price) and 31 new Evolved Items, 102 Items in all; `recipes.json` has the 41 Recipes. `ContentTests` checks the count and that the deepest chain is 3 steps.
- **Re-graded numbers** (Tier 2 about 1.6 to 1.7 times, Tier 3 about 2 to 2.6 times their old numbers): Heavy Broadsword 22 to 36 damage; Twin Hooks 5 to 8 damage, +12% speed per Weapon; Sword Intent Scroll cooldown 6 to 4 seconds; Turtle Shell 30 to 50 shield; Lucky Coin +2 income; Spirit Fox 6 damage and 2 burn; Cauldron Toad 7 damage, +12% speed; Thousand Herbs Manual +25% power; Cinnabar Pill 10 damage, +2 per Pill; Alchemy Furnace 14 to all, +20% Pill speed; Nine-Turn Elixir 10 heal and 10 shield; Chain Lightning Scroll 10 to all; Star Chart +32% power; Paper Crane 6 damage, +12% speed; Meteor Scroll 30 to 55 damage; Thunder Flag 7 damage; Tiger Banner +32% Beast speed; Guardian Lion 12 damage; Five-Element Array 26 damage and 4 burn.
- **Where the JSON differs from the sketches:** Thunderclap Saber and Heaven-Splitting Sword fire adjacent Weapons every time they fire (the battle has no "twice per battle"). Golden Body Pill is a shield on a cooldown plus +5 maximum health, and Black Tortoise Shell a large shield on a slow cooldown (an Item has one trigger). Greater Healing Pill is used up after one battle, like Minor Healing Pill.
- **Sprites:** 31 new Item sprites in `tools/make_sprites.py`, most from existing shapes in new colors; `repaint` recolors a finished sprite so Bronze Lion, Black Tortoise Shell and Steel Crane do not look like their ingredients.
- **Speed:** with 41 Recipes the AutoPlayer's trial moves got much slower, since every move rechecked every Recipe. `Run` now finds the legally placed Items once per pass and skips Recipes whose ingredients are not present, and the AutoPlayer prices an offer by trying only the Recipes it completes, on free cells only. `swift test` went from about 22 minutes to about 5.

**Tuning (Simulator, all Items).** With the new content as first written, every Sect overshot (150 to 300 Runs): Sword 71.7%, Alchemy 86.7%, Mage 85.3%, Formation 94.0%. The 10 Evolved Items from before M13 carry M13's 2.2x bake and were 3 to 15 times their Tier 2 budget, and the Treasure Pavilion now sells them for 6 Spirit Stones about twice a Run. Changes, all **(tune)**:

| What | Before | After |
|---|---|---|
| Enemy health per Round | 0.29 | 0.36 |
| Enemy damage per Round | 0.13 | 0.15 |
| Honed Jian | 15 damage | 11 |
| Phoenix Edge | 11 damage, 4 burn | 9, 3 |
| Storm Saber | 15 to all | 12 |
| Phantom Dagger | 7 damage, +55% speed by Metal | 6, +40% |
| Steam Burst Scroll | 11 to all, 4 burn | 8, 2 |
| Thunderfire Pill | 4 to all | 3 |
| General's Standard | 9 damage, 7 shield | 7, 5 |
| Nine Heavens Thunder Pill | 8 to all, 3 burn, +2 per Pill | 5, 2, +1 |
| Toad Venom Pill | 6 damage, 5 burn | 4, 3 |
| Marshal's Standard | 12 damage, 8 shield, +20% Beast speed | 9, 6, +15% |
| Heavenly Gate Banner | 20 damage, 4 burn, 12 shield | 15, 3, 9 |
| Tempest Scroll | 14 to all, 4 burn | 11, 3 |
| Lightning Array Core | 10 to all | 7 |
| Bronze Lion | 18 damage | 14 |
| Vermilion Bird Blade | 14 damage, 6 burn | 12, 5 |
| Twin Flame Scroll | 10 damage | 8 |
| Beacon Banner | +20% Beast power | +10% |
| War Banner | +18% Beast power | +12% |
| Tiger Banner | +40% Beast speed (drafted) | +32% |
| Guardian Lion | 15 damage (drafted) | 12 |

**Balance (Simulator, 300 Runs, all Items):**

| Sect | M14 | M16 untuned | M16 tuned |
|---|---|---|---|
| Sword | 76.0% | 71.7% | 59.7% |
| Alchemy | 22.7% | 86.7% | 55.3% |
| Mage | 21.0% | 85.3% | 52.7% |
| Formation | 10.3% | 94.0% | 58.7% |

- All four Sects are inside the 40 to 60% target and within 7 points of each other, meeting both success criteria in section 15 for the first time.
- Runs now end mostly in Region 3's fights (Inner Disciple, Demonic Cultivator and Stone Golem groups), which the enemy role table expects: armor and healing test builds of small hits. Sword no longer falls mostly to the Mirror Sovereign.
- The Treasure Pavilion opens after nearly every Boss 1 and 2 and the AutoPlayer buys one or two Items there; the Ancient Tomb now comes up, and the AutoPlayer opens it about a fifth of the time.
- **A new player** (Sword, starting Items only) wins **24.0%**, down from 33% after M9: many Recipes need Items that are unlocked with Insight. The developer then loosened the pillar (section 10): unlocks may add some power, as long as a new player stays at about 25% or more and the full collection inside 40 to 60%. Both hold now (24.0%, within noise of 25%, and 52.7 to 59.7%).
- Battle time per Run at 1x is about 55 seconds for Sword and 95 to 125 for the others.

## 14m. What to work on next

See 14n (M17) for the playtest fixes decided on 2026-11-24; they come before this list.

Written on 2026-11-23, after M12 to M16 (PRs #19 to #23, stacked: merge them in order). In rough priority order:

1. **Review the provisional calls** from M14 and M15 (marked **(provisional)** in 14k): an Encounter Round pays income but not the win heal; losing the Ancient Tomb leaves at least 1 health; after a Boss the Breakthrough's cells and heal come before the Treasure Pavilion, then the Boons; a Sect Library Recipe counts as discovered but its first craft still pays Insight; tapping outside the Item overlay keeps the Item selected.
2. **Play full Runs on the device.** Nothing in M13 to M16 was played start to finish by hand, only in the Simulator and short iOS Simulator checks. Time a Run against the 14-minute target (14k); the Simulator only counts battle time (about 1 to 2 minutes per Run at 1x).
3. **Rivals** (section 8), the one roadmap feature still unbuilt, now planned for Rounds 9 and 15.
4. **Battle features the M16 drafts wanted:** "fires twice per battle" (Thunderclap Saber) and a second trigger on one Item (Golden Body Pill, Black Tortoise Shell, a shield at battle start plus one on a cooldown). Each was simplified in the JSON (14l, M16 as built).
5. **Re-grade the 10 older Evolved Items to the Tier budget** instead of the flat cuts of M16's tuning: before M16's cuts they were 3 to 15 times over their Tier 2 budget in the per-cell report (not re-measured after the cuts), and the tuning leans on steeper enemy scaling to hold them.
6. **Watch the unlock bounds** (section 10): a new player wins 24.0%, at the edge of the about-25% floor. Rerun `--starting-items` after any content change.
7. **Endless** has not been retuned since M7. Run `--endless` with the M16 content.
8. **Post-launch ideas** (section 16): Skins, per-Sect starting stats, a Boss music track, teaching the AutoPlayer to Seal.

## 14n. M17 decisions: playtest fixes

Decided on 2026-11-24 from the developer's first device playtest, in a grilling session. Numbers are **(tune)**. Where this section differs from 14i to 14m, this section wins.

### Gestures

- **Tap** selects an Item (Backpack, Storage Ring or shop): reach highlight and the compact info card. It no longer opens the full overlay.
- **Hold** about **0.4 seconds** without moving opens the full Item overlay (14k, M15). Moving before then starts a drag as today. The info card's "i" still opens the overlay too. This reverses M8's "long-press no longer opens details."
- **Reroll clears a stale selection:** if the selected shop offer's slot is redrawn by a reroll, the selection and the overlay close. A selected Sealed offer is not redrawn, so it stays selected.

- **As built (M17a):** a `LongPressGesture` (0.4 seconds, 8 points of movement) runs alongside the tap, double-tap and drag on Backpack Items, Storage Ring Items and shop cards. The tap that ends a hold is ignored for 0.6 seconds, so a hold does not also toggle the selection. The reroll button drops the selection when it points at an unsealed offer. Checked in the iOS Simulator on an iPhone 15 Pro Max.

### Treasure Pavilion as a shop loadout

- The separate Pavilion window is gone. After a Boss that does not end the Run the order is: Boss, Breakthrough (cells and full heal), Boon, then the next Round's shop opens **as the Pavilion**: 3 Evolved Item offers from the same pool as today, priced by Tier.
- **One purchase:** buying any Pavilion offer ends the Pavilion, and a standard set of shop offers is drawn into the strip at once.
- **Pass:** while the Pavilion is open, the reroll button becomes **Pass**, which ends the Pavilion and draws the standard shop. Passing is free, the standard draw is not a reroll, and the Round's free reroll is still available afterward. (The button is not called Skip, which already means jumping to a battle's result.)
- Sealed offers are untouched while the Pavilion fills the strip and come back with the standard shop. Pavilion offers cannot be Sealed.
- Endless passes work the same way: the first shop after each Endless Boss opens as the Pavilion.
- **AutoPlayer:** buys at most one Pavilion offer, when it is worth its price, otherwise Passes.

- **As built (M17b):** `Run.offers` is the Pavilion's offers while it is open, else the shop, so every buy (drag to the Backpack, to the Storage Ring, or the AutoPlayer's first fit) works on it, and paying for a Pavilion offer closes it and draws the shop. `passPavilion()` does the same for free. The offers are still drawn right after the Boss (before the Boons), so the generator is used in the same order; the new Round keeps only Sealed offers until the Pavilion closes. `RunPhase.pavilion` stays only for old saves: loading one moves on to the Boons, and its offers open in the next shop. The separate `PavilionView` is gone; the shop strip shows the offers with a gold border and a "Treasure Pavilion" line, with no seal icons. Checked in the iOS Simulator with an edited save: Pass in place of Reroll, a drag buys one, the shop is drawn and a Sealed offer stays in its slot. Balance is re-measured in M17e.

### Fortuitous Encounters

- **No shop on an Encounter Round:** the Round opens straight into the Encounter, then the Run moves on to the next Round's shop. The Round still pays its usual income (spent in the next shop) and still gives no win heal.
- Item rewards (Hermit's Gift, Ancient Tomb) go to the first free Backpack spot, else the Storage Ring, as Pavilion buys did.
- **Encounters can kill:** losing the Ancient Tomb ends the Run like any lost battle (in Endless, rewards by deepest Round). This replaces M14's "flee with at least 1 health." An option that costs health can also end the Run. Every option shows its exact cost, and an option that would bring health to 0 carries a clear "this will kill you" warning, but stays selectable.
- **Drawback options** (health costs come from current health, so they carry into the next fight):
  - **Hermit's Gift:** take 1 of 3 Items free, **or** pay **20% of maximum health** to choose from 3 Items one Tier higher.
  - **Sect Library:** learn one Recipe, **or** lose **15 health** to learn two.
  - **Spirit Spring**, **Gambling Den** (Spirit Stones only) and **Ancient Tomb** are unchanged.
- M14's rule "every option is a choice with no hidden penalty" becomes **"every option states its cost and odds."** No pillar changes: a stated cost is not a hidden penalty, and a death from one teaches (pillar 3).
- 3 fewer shops per Run (and their free rerolls) will move balance; retune with the Simulator after the change.

- **As built (M17c):** `startRound` enters the Encounter at once on an Encounter Round, without drawing the shop or an enemy group; `enterEncounter()` stays public for a save taken in an Encounter Round's shop before M17. `encounters.json` gains `healthCostPercent` (Hermit's Gift, 20) and `healthCost` (Sect Library, 15). The costlier Hermit's Gift Items are drawn when the Encounter opens, from the Run's Base Items one Tier above the best free one, weighted by the Region's Element; the option is left out when no such Tier exists (Tier 3 is the highest Base Tier). Sect Library's second option needs two Recipes left to learn. `EncounterOption` carries `healthCost` and `lethal`; the app shows the cost, a red border and "This will kill you" on a lethal option. `EncounterOutcome.revealedRecipeIDs` replaces the single id. Checked in the iOS Simulator with an edited save at 15 health.

### Mirror Skin bounces burn

- Mirror Skin (Mirror Sovereign, Jade Serpent Empress, Mirror Sovereign Ascendant) **no longer reflects big hits**. Instead, each burn application on the Boss has a **50%** chance (tune) to **bounce**: the whole application lands on the Cultivator instead of the Boss.
- The chance is the first randomness inside a battle. It draws from a generator seeded from the Run's seed and the Round, so the same Backpack, enemy and seed still give the same result. Each bounce is shown in the battle log and the floating numbers.
- **The Cultivator can now burn**, with the same rules as an enemy: it deals its stacks once per second and loses 1 stack per tick, ignores armor, and shield absorbs it. A burn badge shows on the Cultivator.
- The enemy role table changes: Boss 3 now tests "don't lean on burn"; Region 3's armor keeps testing builds of many small hits.

- **As built (M17d):** `Reflect` in `enemies.json` is now `{"burnPercent": 50}` on all three Mirror Skin Bosses, with their mechanic text rewritten. `BattleSimulator.run` takes a `seed`; `Run` passes `battleSeed` (the Run's seed mixed with the Round), so the Run's own generator is untouched and battles without Mirror Skin never draw. A bounce is a `.reflect` event (the log reads "Mirror Skin bounces N burn onto you") and the burn ticks on the Cultivator as orange numbers, with a burn badge from the new `BattleEvent.cultivatorBurn`. The AutoPlayer devalues burn Items against Mirror Skin instead of big hits. Checked in the iOS Simulator with an edited save: twelve Fire Crows against the Mirror Sovereign.

### Mage power and Endless

Playtest: a Mage build frozen at Round 6 (about five Steam Burst Scrolls and some Echo Scrolls) reached Round 26. The Simulator (40 Mage Runs into Endless) agrees it is the game, not the AutoPlayer: 62.5% wins, Runs reaching Rounds 40 to 62, average health rising through Endless, and Steam Burst Scroll at **15x** its Tier budget (Fireball 4.5x, Mirror Ward 3.5x, Tempest 3.2x, Ice Lance 2.6x). The engine is Echo Scroll firing adjacent Scrolls with Mage's Range, each firing a Steam Burst that hits every enemy.

- **Echo Scroll ignores Range:** it still fires every adjacent Scroll, but only at plain adjacency.
- **Re-grade** Steam Burst Scroll and the other HIGH Mage Items (Fireball, Mirror Ward, Tempest, Ice Lance Scroll) to the Tier budget with the per-cell report, then the other HIGH Evolved Items (14m item 5).
- **Frozen-build target:** a Backpack frozen after Round 6 should die in Region 2 or 3 (Rounds 10 to 17). Add a Simulator mode that freezes the AutoPlayer's Backpack after a given Round to measure it.
- **Endless target:** a strong build should usually end within about 2 Endless passes (around Round 30). Retune Endless scaling with `--endless` after the re-grade.

### M17e as built

Built on 2026-11-24.

- **Echo Scroll ignores Range:** on the Mage Sect a Scroll with a "fire adjacent Items" effect keeps plain adjacency (`BuildAnalysis.usesRange`). This alone cut Steam Burst Scroll from 15x to about 6x its Tier budget in the per-cell report.
- **Steam Burst Scroll is not re-graded (differs from the plan above).** After the Echo change, Mage won 43.5% (200 Runs); lowering Steam Burst's damage to all from 8 to 7 gave 38.5% and to 6 gave 35.0%, both below the target. Its per-cell number (about 5.7x) is inflated by Mage's Range and Head Start, as Fireball and Ice Lance Scrolls' are; the win rate is the better guide. Fireball, Ice Lance, Mirror Ward and Tempest Scrolls are unchanged for the same reason.
- **Simulator:** `--freeze-after R` stops changing the Backpack after Round R (no shopping, arranging, Pavilion buys or Encounter options; it still fights and picks Boons). `PlaytestBuildTests` rebuilds a Steam Burst and Echo Scroll stack frozen at Round 6 and checks it falls by Round 18; it first loses at Round 10 (12 without the Echo change), so it does not reproduce the playtest's Round 26, which likely had Boons and more health.
- **Formation** fell to 33.5% after M17a to M17d, dying in Region 3's fights (fewer shop Rounds to build Patterns). Diagonal **10% to 15%** speed and Mirror **15 to 25** shield (tune).
- **Endless** `scalingMultiplier` **2 to 4** (tune).

**Balance (Simulator, 300 Runs, all Items):**

| Sect | M16 tuned | After M17a to M17d | M17e |
|---|---|---|---|
| Sword | 59.7% | 60.5% (200 Runs) | 59.0% |
| Alchemy | 55.3% | 48.5% (200 Runs) | 46.0% |
| Mage | 52.7% | 43.5% (200 Runs) | 40.0% |
| Formation | 58.7% | 33.5% (200 Runs) | 47.0% |

- All four Sects are inside 40 to 60%, but the spread is 19 points, past the "within 10%" goal; Mage sits at the floor. M17f tunes it.
- **New player** (Sword, starting Items): **41.0%**, above the about-25% floor.
- **Frozen at Round 6** (40 Runs): Sword's Runs end at median Round 14 (latest 17), Mage's at Round 11 (latest 18, one win). Inside the Region 2 to 3 target.
- **Endless** (40 Runs, `--endless`): with multiplier 2, the Runs that reached Endless ended by Round 29 (Sword) and 40 (Mage) at the 75th percentile, the deepest at 33 and 66. With 4: Sword 22 (deepest 27), Mage 33 (deepest 48). Mage's long tail is still a little past the about-Round-30 target.

### M17f: Sect spread tuning

Built on 2026-11-24, after M17e left the Sects 19 points apart. All **(tune)**, from Simulator sweeps (200 Runs each, then 300 to confirm):

| What | Before | After | Swept |
|---|---|---|---|
| Sword Line bonus (`linePercent`) | 8% | **7%** | 7%: 53.5%, 6%: 49.5% |
| Mage Head Start (`headStartPercent`) | 55% | **75%** | 65%: 46.0%, 70%: 44.3% (300), 75%: 46.7% (300); Range 4: 49.0% |
| Endless `scalingMultiplier` | 4 | **6** | Head Start 75% made Mage's Endless tail longer (75th percentile Round 45) |

**Balance (Simulator, 300 Runs, all Items):** Sword **54.7%**, Alchemy **46.7%**, Mage **46.7%**, Formation **47.3%**. All inside 40 to 60% and **8 points** apart, meeting both section 15 criteria again.

- **New player** (Sword, starting Items): **40.3%**.
- **Frozen at Round 6** (40 Runs, Head Start 70%): Sword's Runs end at median Round 14, Mage's at 11; none past 18.
- **Endless** (40 Runs): Runs that reach Endless end by Round 21 (Sword) and 31 (Mage) at the 75th percentile; the deepest are 27 and 45.
- Head Start only touches Mage, and the Endless multiplier only Endless, so the other Sects' numbers are from the Head Start 70% pass.

---

## 14o. M18 decisions: pause and resume

- **A fight pauses when the app leaves the foreground.** The battle is already decided when it starts, so only the playback stops. Coming back shows a **Paused** panel with **Resume**.
- **A closed app keeps the fight.** Where the playback stood is saved beside the Run. If the app is closed during a fight, the fight comes back paused at the same moment, even when it ended the Run.
- **Reopening asks to continue.** On launch with a saved Run, the Home screen asks "Continue your Run?" with **Continue** and **Not now**. Not now leaves the Continue Run button on the Home screen.
- **As built:** `battle.json` holds a `BattlePlayback` (`GameCore`, tested): the Run's seed and Round, the tick, the report, the Backpack at the start of the fight, and any Insight already paid. It is only resumed for the Run and Round it came from, and is removed when the fight is watched or the Run is left.

## 14p. M19 to M24 decisions: Statuses, arena, Regions and art

Decided with the developer on 2026-11-25 in a grilling session. Numbers are **(tune)**. Where this section differs from earlier ones, this section wins. Rosters and tables marked "draft" are written by Claude and reviewed by the developer before they are built, as in M9.

### M19: cooldown spread and tips

- **Cooldown spread.** Many Items share a round cooldown (2.0, 3.0), so they fire on the same tick. A one-time script moves each Item's cooldown by 0.1 to 0.3 s up or down (multiples of the 0.1 s tick), chosen from its ID, and writes the result into `items.json` so the numbers stay visible and tunable. A Recipe's result keeps its edge over its ingredients. No content test enforces the spread; a Simulator run checks win rates move by no more than noise. Battles stay deterministic, since nothing random is added.
- **Tips in the Next panel.** `GameCore` generates a short tip for each enemy from its abilities and Statuses (for example "Heals every 3 s: bring burst"). An enemy may have a hand-written `tip` in the content that takes over. Every Boss has a hand-written tip that names its mechanic ("Mirror Skin bounces burn: lean on direct damage").

### M20: new Statuses

- **New Statuses,** each tied to an Element:
  - **Poison** (Wood): stacks and deals damage each second like burn, but does not decay and deals less per stack.
  - **Stun** (Lightning): pauses cooldowns for a moment.
  - **Chill** (Water): slows cooldowns by a percentage.
  - **Weaken** (Earth or Metal, decided in the draft): lowers outgoing damage.
  - Burn stays with Fire.
- **Both sides** apply them. Enemies can now afflict the Cultivator, which uses the Cultivator's `afflicted` Pose for the first time (replacing 14i's "Statuses on the Cultivator are not in scope").
- **Stun on the Cultivator** pauses **one seeded random Item** for 1 to 2 s, never the whole Backpack. That Item is then briefly immune to stun, so stun can never lock the player out (pillar 3).
- **Carriers (draft first):** 2 new Base Items per new Status (8 in total), and poison on a few existing Wood Items. Among enemies, Spirits get chill and weaken (the "debuffs" the family table always promised), Demons poison and Constructs stun.
- Each new Status needs a `status_` overlay, a badge and a floating number color. The debrief counts Status damage under the Item that applied it.

### M19 as built

- **Cooldown spread:** `tools/spread_cooldowns.py` moved all 82 cooldowns by 0.1 to 0.3 s (at most about 8% of the cooldown, so short ones move 0.1 s), chosen from a hash of the Item id. A Recipe result that was at least as fast as an ingredient still is. The most Items sharing one cooldown went from 18 to 7.
- **Tips:** `Tips` (`Sources/GameCore/Tips.swift`) builds up to two tips per fight, Bosses first, from an enemy's hand-written `tip` or its abilities (heals, armor, shields, self-damage, fast or heavy attacks, Rising Thunder, Mirror Skin), plus a group tip for 2 or more enemies. Every Boss has a hand-written tip in `enemies.json`. The Next panel shows them under the enemy names, in place of the Boss mechanic line. A test requires a tip for every enemy and a hand-written one for every Boss.
- **Balance (Simulator, 300 Runs, all Items):** Sword 54.7% to **56.0%**, Alchemy 46.7% to **48.7%**, Mage 46.7% to **49.0%**, Formation 47.3% to **51.7%**. Within noise of M17f, though the spread between Sects eased from 8 to 7 points.

### M20 as built

- **Rules (`Battle.swift`):** each side keeps its Statuses in `Afflictions`. Poison stacks never fade and deal `poisonPercent` (50%) of their stacks each second, carrying the remainder, through armor and shields. Chill slows cooldowns by 5% a stack (at most 40%), weaken lowers direct damage by 5% a stack (at most 40%, burn and poison ignore it); both lose a stack each second. Stun pauses all of an enemy's cooldowns, or one seeded random Item of the Cultivator's; a stun cannot land on a target that is already stunned or in its 2 s of immunity after one, so stuns never chain, and the Cultivator has at most one Item stunned at a time. Item effects `poison`, `stun` (in tenths of a second), `chill` and `weaken`; enemy abilities of the same names. Weaken credits the damage it prevents to the Item that applied the most recent stacks. All numbers are in `balance.json` (`statuses`) and **(tune)**; the rule tests use fixed values.
- **Battle events** carry every Status on each side (`enemyStatuses`, `cultivatorStatuses`) and the stunned Items, all optional, so older saves load. The arena shows a badge per Status on both sides, the afflicted Pose with the top Status's overlay on enemies and now the Cultivator, green poison numbers, stars over a stunned Item in the Backpack, and log lines for enemy Statuses.
- **Items** (all available from the start, each in its Sect's shop, since 8 neutral Items crowded the other Sects' shops and cost them about 20 points of win rate): Paralysis Needle and Glacier Spear (Sword), Green Bamboo Viper and Nightshade Pill (Alchemy), Frost Lotus and Thunderclap Bell (Mage), Mudslide Talisman and Earthshaker Gong (Formation). Venom Pill (poison 4) and Toad Venom Pill (poison 7) poison instead of burn; Nightshade Pill has poison 6.
- **Enemies:** Spirits chill or weaken (Spirit Wisp, Shui Gui chill; Weeping Ghost, Fox Spirit weaken), Demons poison (Lesser Imp, Blood Demon, Yaksha, Rakshasa), Constructs stun (Stone Golem, Bronze Sentinel, Jiangshi). Removing every enemy Status moved Mage's win rate by under 1 point, so they shape fights more than they raise difficulty.
- **Tips** cover each enemy Status.
- **AutoPlayer** values poison at half its stacks for about 5 seconds, stun at its seconds times 4, chill and weaken like burn at 0.3. Swept 3, 5 and 7 for poison: 5 played best. A Recipe move search walked a `Set` of cells, so ties could break differently between two plays of the same seed; it now sorts them (a determinism test caught it).
- **Balance (Simulator, 300 Runs, all Items):** Sword **56.3%**, Mage **50.0%**, Formation **53.3%**, Alchemy **42.3%**, from Sword 56.0%, Alchemy 48.7%, Mage 49.0%, Formation 51.7% after M19. Changes found with sweeps: the Status Items moved into Sect shops (with all 8 neutral, Alchemy, Mage and Formation fell to 28 to 32%), Alchemy's poison Pills raised (Alchemy 37.7% before), Glacier Spear 7 to 5 damage and Paralysis Needle 3 to 2, and Sword's `linePercent` 7% to **6%** (Sword 63.3% at 7%). All four Sects are inside 40 to 60%, but **14 points apart**, past the 10-point goal: Alchemy is the one to lift next.

### M21: arena-first battle screen and Motions

- **Layout:** the arena takes about 70% of the screen. The Backpack shrinks to a small strip at the bottom that still shows cooldown fills. When an Item fires, its tile pulses and its animation plays out **in the arena**, so the player can still see which Item acted (pillar 3).
- **Motions.** Every Item has a trigger animation that uses its own sprite: a sword swings itself at the enemy, a dagger is thrown, a pill is swallowed. Items share these animations through **Motions** (Swing, Thrust, Throw, Pounce, Quaff, Unfurl, and so on), the way characters share Body Types. An Item names its Motion in `items.json`, and its Type gives a default Motion (Weapon to Swing), so a new Item needs no code. The Element tints the impact effect. An Item may have its own drawn animation instead of a Motion.

### M21 as built

- **Motions in `GameCore`:** `Motion` (`swing`, `thrust`, `throw`, `pounce`, `quaff`, `unfurl`, `wave`, `ring`, `glow`), `Motion.standard(for:)` by Type, and `ItemDefinition.motion` with `resolvedMotion`. Content names its own Motion for 10 Items: the daggers, needles and Wind Slash Talisman throw, the spears thrust, and the gongs and Thunderclap Bell ring.
- **Arena (`App/BattleView.swift`, `App/ArenaMotion.swift`):** the arena fills the space above a 140-point Backpack strip, which keeps cooldown fills, effect sprites and stunned stars. `ArenaLayout` places the Cultivator on the left and up to three enemies on the right, sized to the arena. Each Item that fires plays its Motion for 0.7 s of battle time (it follows the speed): the Item's own sprite swings in front of the enemy, thrusts out and back, is thrown spinning in an arc, pounces, is swallowed, or plays out above the Cultivator (unfurl, wave, ring with spreading rings, glow) and sends a bolt of its effect to the target. The impact is its first attacking effect's `fx_` sprite tinted with its Element, on the front enemy, or on the Cultivator for an Item that only heals or shields. At most the 4 newest Motions show at once.
- **Not yet:** an Item's own drawn animation in place of a Motion. Nothing needs one today.

### M22: more Regions and random Endless

- **A second Region in each slot** (6 in total). The seed already picks one Region per slot. Each new Region has its own enemies, favored Element, signature enemy and Boss. Its Boss tests the same weakness as its slot: slot 1 punishes slow damage, slot 2 punishes a lack of burst, slot 3 punishes builds that lean on one thing.
- A slot's second Region favors a **different Element** and features at least one different family. Its signature enemy uses the new Statuses.
- **Endless picks Regions at random.** Each 6-Round Endless pass picks a seeded random Region from the whole pool, never the one just finished, with the same Endless scaling as today (14g, 14n). Its Endless Boss is generated: that Region's Boss with a second Boss mechanic from another Region, picked by the seed. This replaces the fixed list of three Endless Bosses. Runs saved in Endless keep their order.
- The Region roster is drafted for review first, as in M9.

### M22 as built

- **Regions (draft, all numbers (tune)):**

| Slot | Region | Families | Favored | Signature enemy | Boss and mechanic |
|---|---|---|---|---|---|
| 1 | **Bamboo Sea** | Beasts, Spirits | Wood | Qing She, the Green Snake (attack 4 every 1.6 s, poison 1 every 3 s, 60 health) | **Withering Bamboo Elder**, Creeping Rot: poisons you every 2 s (320 health) |
| 2 | **Ember Wastes** | Demons, Constructs | Fire | Bi Fang, the Fire Crane (attack 6 every 1.8 s, weaken 2 every 4 s, 55 health) | **Molten Tortoise**, Molten Shell: a 45 shield every 4 s (600 health) |
| 3 | **Frost Peak Monastery** | Spirits, Rival Disciples, Constructs | Water | Xue Seng, the Frost Monk (attack 6 every 1.6 s, chill 3 every 4 s, 60 health) | **Bronze Colossus**, Iron Hide: armor and stuns (armor 9, attack 16 every 2 s, stun 1 s every 4 s, 660 health; first drafted at armor 6, which no build noticed) |

  Their fights reuse the families' enemies at the difficulty of the slot's first Region. Each Boss tests its slot's weakness: poison that never fades punishes slow damage, a thick shield every 4 s punishes a lack of burst, and heavy armor punishes builds of many small hits.
- **Picking:** the seed picks one Region per slot as before. Within a slot, Regions keep the file's order, so the first is still the default for saves from before M9.
- **Endless:** `RunState.endlessRegionIDs` and `endlessBossIDs` record each pass's Region and Endless Boss, planned when the pass begins (the first on entering Endless). The Region is a seeded pick from all 6, never the one just left. Its Endless Boss is an **Ascendant Boss**, built on demand from an id `ascendant:<boss>:<other>`: the Region's Boss at 1.6x health and 1.5x attack damage, plus the other Boss's mechanic (its Rising Thunder, Mirror Skin, armor and every ability but its attacks), named "Ascendant <Boss>" and drawn with the Boss's sprite. The other Boss is a seeded pick from the other 5. Runs that entered Endless before M22 have no plan, so they keep cycling with the old fixed Endless Bosses, which stay in the content for them.
- **Sprites:** six new characters in `tools/make_sprites.py` (Qing She a serpent, Bi Fang a beast, Xue Seng and the Bamboo Elder figures, the Tortoise a beast, the Colossus a brute).
- **Balance (Simulator, 300 Runs, all Items):** Sword **59.7%**, Formation **55.7%**, Mage **50.0%**, Alchemy **42.0%**. With the new Regions in half of all Runs, Sword rose from 56.3% to 62.0% (it met the Mirror Sovereign, its main wall, half as often), so `linePercent` went from 6% to **5%**. The Sects are now about **18 points apart**, past the 10-point goal: lifting Alchemy is the open balance task. Endless (Mage, 60 Runs): the deepest Run reached Round 39, much as before M22.

### M23: Region Map

- The **Region Map** shows the current Region's 6 Rounds as nodes by kind (fight, Fortuitous Encounter, Boss, and Rival when Rivals exist), with a Breakthrough marker after the Boss. Cleared nodes are ticked off; it keeps no health history.
- It appears after each debrief, with the Cultivator walking to the next node in about 1.5 s (a tap skips it), and it can be opened from the Round header.
- Nodes show their kind, not their enemies; the Next panel covers those.
- **Branching paths** are a post-launch idea (section 16). The node data is built so a branch can be added later.

### M23 as built

- **`RegionMap` (`Sources/GameCore/RegionMap.swift`):** `Run.regionMap` lists the current Region's Rounds as nodes (fight, Fortuitous Encounter, Boss), each cleared or current, and whether a Breakthrough (or an Endless Boon) follows the Boss. Each node lists the Rounds after it (`next`), one today, so branches can be added without changing the shape of the data. A Rival node kind waits for Rivals to exist.
- **App (`App/RegionMapView.swift`):** the nodes sit on a dotted, winding road across the screen; cleared nodes are ticked, the current one ringed, the Boss larger, with a Breakthrough marker above it. After the debrief of a won fight, after a Fortuitous Encounter with no battle, after choosing a Boon, and on entering Endless, the map comes up and the Cultivator walks from the last node to the next in 1.5 s (from the edge on entering a new Region), then it closes by itself after about 2 s; a tap anywhere closes it sooner, with "Tap anywhere to continue" in place of the old Skip button (2026-11-26). Opened from the map button it has a Close button. The map button in the Round header opens it at any time.

### M24: higher resolution art

- **Sprite sheets replace sprites as data** (ADR 0007). Items are drawn at **32 px per cell**, characters at **64x64** and Bosses at **96x96**, with **4 frames per Pose**.
- **Claude generates the art** with the tools in `tools/`, writing PNG sheets into `Content/`. The JSON names each sheet and its frames, so adding or replacing art needs no code change.
- The current 16 px data sprites stay as the **fallback** until each sheet lands, so the art can arrive bit by bit. The content tests keep checking that every Item, character and Pose has art.
- M24 comes last so the art can target the Motions and the arena from M21.

### M24 as built

- **`tools/make_sheets.py`** writes `Content/sheets/` and its index `Content/sheets.json` from the 16-pixel drawings in `sprites.json`: Items and effect sprites at 32 pixels per cell, characters drawn at 64x64 and Bosses at 96x96 inside frames with a 1/8 margin, one row per Pose and 4 frames per row. It upscales with Scale2x/Scale3x on the palette symbols (smooth diagonals instead of big blocks) and shades the top and bottom edges of every coloured area, so the larger art has more detail than a plain enlargement. Each Pose's frames loop a small movement: a breath for idle, a lunge for attack, a glow for cast, a flinch for hit, a sag for afflicted, a fade for slain, a hop for victory. Run `tools/make_sprites.py`, then `tools/make_sheets.py`, after changing a drawing.
- **`SheetIndex` (`Sources/GameCore/Sheets.swift`)** reads the index, finds a Pose's row through the Pose fallbacks, and validates it: every Item, effect sprite, character and required Pose has a sheet of the right size, read from each PNG's header. A content test runs it.
- **App:** `PixelSprite` draws the sheet when there is one, Items turned by image orientation, characters looping their Pose's frames at 6 a second (`SheetAnimation`), and falls back to the 16-pixel data otherwise. Frames are cut once and cached.
- **What this is not:** the drawings are still the M10 shapes, enlarged and shaded, not redrawn at the higher size. Redrawing them in `tools/make_sprites.py` at 32 pixels per cell is the next step if the developer wants more detail; the sheets, index, tests and app already take any size.

## 14q. M25: Item worth per cell and the Sword trim

Built on 2026-11-25, at the developer's request to lower Sword and check every Item's usefulness against its size.

### Measuring worth

- The per-cell report from M16 counts only damage, healing and shield. It credits nothing for stun or chill, and it leaves passive Items out, so it misjudged Status Items (Paralysis Needle read LOW) and could not judge passive Items at all.
- **`--ablate`** (Simulator) fights every battle again once without each Item in turn (`Run.trialFight`, which changes nothing). An Item's **worth** is what the battle loses without it: enemy health taken off plus the Cultivator's health left. It covers synergy, Status, passive and Line, Cluster or Pattern value.
- The report gives worth per cell against the Tier budget, with the same 0.6x to 1.6x band, the median Tier 1 Item as reference, and 20 or more battles needed. **Consumables** (marked C, one battle each) and **Income** Items (marked $, paid in Spirit Stones) are listed but never flagged.
- **Reading it:** a HIGH Item is not always a mistake. An Item a Sect's build leans on reads high, because removing it breaks the build: Mage's Mirror Ward Scroll and Resonance Focus (its defense and its engine), and on Formation every Flag (removing one breaks a Pattern). Cutting them dropped Mage to 23% and Formation to 29% (200 Runs), so they stay. A LOW buff can also lower a Sect, because a buffed but still weak Item draws picks from better ones: buffing Thunder Hawk, Wind Slash Talisman and Qi Gourd cost Mage 8 points, so those were dropped.

### Changes, all (tune)

| Sect | Item | Change |
|---|---|---|
| Sword (trim) | Flying Dagger | cooldown 1.4 to 1.7 s |
| | Phantom Dagger | cooldown 1.1 to 1.3 s |
| | Vermilion Bird Blade | damage 12 to 11, burn 5 to 4, cooldown 1.9 to 2.1 s |
| | Thousand Cuts Canon | speed auras 22% to 16% |
| | Living Staff | damage 9 to 8, heal 7 to 4 |
| | Paralysis Needle | stun 0.5 to 0.4 s |
| Sword (LOW) | Heavy Broadsword | damage 36 to 46 |
| | Glacier Spear | damage 5 to 7, chill 2 to 3 |
| | Whetstone | +2 to +3 damage |
| | Sword Intent Scroll | cooldown 3.7 to 2.4 s |
| Alchemy (LOW) | Toad Venom Pill | poison 7 to 9 |
| | Nightshade Pill | poison 6 to 8, cooldown 3.9 to 3.4 s |
| | Green Bamboo Viper | poison 2 to 3 |
| | Cauldron Toad | damage 7 to 9 |
| | Herb Basket, Thousand Herbs Manual | power 15% to 25%, 25% to 35% |
| | Nine Turn Elixir | heal and shield 10 to 14, cooldown 6.1 to 5.3 s |
| Mage (LOW) | Steel Crane | damage 8 to 11 |
| | Chain Lightning Scroll | damage to all 10 to 13 |
| | Spirit Ink Scroll, Arcane Focus, Star Chart | speed 15% to 20%, power 15% to 20%, power 32% to 40% |
| Formation (LOW, not Flags) | Array Core, Bronze Gong | damage 6 to 8, damage to all 4 to 5 |
| | Guardian Lion, Bronze Lion | damage 12 to 14, 14 to 17 |
| | Lightning Array Core, Five Element Array | damage to all 7 to 8, damage 26 to 30 |
| | Mudslide Talisman | weaken 3 to 4 |

**Balance (Simulator, 400 Runs per Sect, all Items):**

| Sect | Before | After |
|---|---|---|
| Sword | 61.0% | **51.2%** |
| Alchemy | 42.5% | **47.0%** |
| Mage | 51.8% | **51.5%** |
| Formation | 57.5% | **55.2%** |

The Sects are **8 points** apart (18.5 before), inside 40 to 60%, meeting both section 15 criteria. Earlier figures at 200 and 300 Runs moved by up to 6 points between seeds, so the Sect spread is judged at 400 Runs from now on.

**Still flagged after the pass (worth, 400 Runs):**

- **Sword:** Ghost Needle HIGH (1.8x). Sword Intent Scroll LOW (0.25x) even after a faster cooldown: the AutoPlayer seldom places Weapons beside it, so its worth may be the AutoPlayer's and not the Item's.
- **Alchemy:** the Evolved Pills with a max health bonus (Foundation, Bone-Forging, Golden Body) are HIGH at 2.4x to 3.2x. They were kept while Alchemy is the lowest Sect. Herb Basket, Thousand Herbs Manual, Nightshade Pill and Green Bamboo Viper are still LOW after their buffs.
- **Mage:** Paper Crane LOW (0.2x); buffing it drew picks without adding wins, so it was left.
- **Neutral:** Spirit Fox is LOW on every Sect. Wind Slash Talisman and Thunder Hawk are LOW outside Sword. Buffing them lowered Mage (see above), so a fix needs a different shape, not bigger numbers.
- **Formation:** every Flag is HIGH because Patterns are counted in it. Its non-Flag Items stay LOW.

## 14r. M26 plan: Play Styles and faster simulation

Planned on 2026-11-26 at the developer's request: check a variety of strategies and Play Styles without long Simulator runs. Numbers are **(tune)**. The Play Style roster is a **draft** for the developer to review before it is built, as in M9. Each step ships on its own, with tests, and leaves the game unchanged.

### Why

- **One way to play.** The AutoPlayer buys whatever raises its rough `score()` most per Spirit Stone. Every balance figure so far is that one player's. M25 showed what that costs: buffing Thunder Hawk, Wind Slash Talisman and Qi Gourd lowered Mage by 8 points, because `score()` overrated them and they took picks from Mage's core Items. The Simulator cannot tell whether the Items are weak or the AutoPlayer is.
- **Slow.** A release Simulator Run takes about 0.7 s on one core. 400 Runs per Sect is about 5 minutes, 19 minutes for all four Sects, and `--ablate` takes far longer. Nothing runs in parallel.
- **Noisy.** Separate 200-Run samples moved by up to 6 points between seeds (14q), so every comparison needs 400 Runs.
- **Slow tests.** `swift test` takes about 266 s. Four tests take about 220 s of it, because they play whole AutoPlayer Runs: the two Encounter planning tests (90 s and 54 s) and the Alchemy, Mage and Formation determinism tests (56, 20 and 18 s).

### M26a: faster tests and parallel Runs

- **Tests:** the Encounter planning tests read the planned Rounds from a new `Run` instead of playing it. Each Sect's determinism test plays one short Run, cut off after the first Region, instead of a full one. One full-Run determinism test stays.
- **Simulator:** Runs are played in parallel across the cores. Results are gathered in seed order, so a report is identical to a single-core report for the same seeds.
- **Done when:** the Simulator reports match the M25 figures for the same seeds, `swift test` takes under 60 s and a 400-Run sweep takes under 90 s per Sect.

### M26a as built

- **Tests:** the two Encounter planning tests play a **rushed** Run instead of an AutoPlayer Run: the 100,000-damage test blade wins every fight, Encounters are walked past and the first Boon is taken. Encounter planning does not depend on how well a Run is played. `AutoPlayer.play` takes `throughRound`, and the Alchemy, Mage and Formation determinism tests stop after Round 6. The full-Run determinism test stays in `ContentTests`.
- **Simulator:** `--jobs N` plays N Runs at once. Each Run fills its own tally, and the tallies are merged in seed order. Reports for every Sect, `--ablate` and `--endless` were compared line by line with the M25 build on the same seeds, and with `--jobs` 1, 3, 4 and 8: all are identical apart from the time taken.
- **Measured on the developer's M2** (4 performance and 4 efficiency cores):
  - `swift test`: 279 tests in **29 s** (266 s before).
  - 400 Sword Runs: **108 s** on 4 workers. One worker takes about 0.69 s a Run, so about 280 s for 400.
  - Four workers are 2.7x faster than one, not 4x: total CPU time rises 44% when all performance cores are busy, which is the chip's clock and shared cache, not the code. Giving each worker its own copy of the content made no difference. Adding the efficiency cores made a sweep slower (163 s on 8 workers), so `--jobs` defaults to the number of performance cores.
- **Missed:** the 90 s target for 400 Runs per Sect. The rest of the saving is planned for M26b, where paired seeds need fewer Runs, and M26d, which caches battles.

### M26b: paired comparison

- **`--compare <content folder>`** plays the same seeds with the current content and with the other folder, so seed luck cancels out. The report counts only the Runs whose result changed. It gives the win rate change with a 95% interval, for each Sect and each Item flagged in `--ablate`.
- **`--until-sure`** stops a sweep once the interval no longer crosses zero, or crosses the whole 2-point band around zero, capped at 400 Runs.
- **Done when:** a change that moved a Sect 5 points or more in M25 shows up in under 150 paired Runs.

### M26c: Play Styles

- A **Play Style** is a set of weights for the AutoPlayer's choices: what it values in an Item, how much it saves, when it buys cells, when it rerolls, how it picks Boons and Encounter options, and how hard it chases Recipes. The current AutoPlayer becomes the **Expert** Play Style, unchanged, so earlier figures still compare.
- Play Styles are values in `GameCore`, next to the AutoPlayer, and not content. `--style <id>` picks one, and `--style all` plays each.
- **Draft roster:**

| Play Style | Plays like |
|---|---|
| Expert | The current AutoPlayer: best score per Spirit Stone, knows every Recipe |
| Tempo | Spends everything every Round, never saves, buys cells late |
| Greedy | Saves Spirit Stones and buys cells early, buys fewer but bigger Items |
| Committed | Buys only its Sect's core Items and Recipe ingredients once it has one, rerolls to find them |
| Novice | Buys the cheapest Item that helps at all, never rerolls, crafts only Recipes it stumbles into |
| Favorites | The developer's own way of playing: finds 3 or 4 powerful Items and buys as many copies of them as it can. Sect Lines, Clusters and Patterns come second |
| Attuned | Expert, leaning toward the Items its Cultivator's Innate boosts (added in M36, see 14y) |

- **Favorites in detail (draft):**
  - **It knows its favorites before the Run starts,** as a player does who has learned what is strong. For each Sect it brings a short list of Items that are disproportionately strong together, for example on Mage today Echo Scroll with Meteor Scroll and shield Scrolls such as Mirror Ward Scroll.
  - **The list is measured, not hand-written.** `--favorites` reads Expert's `--ablate` Runs for each Sect and takes the 8 **(tune)** Items with the highest Worth per cell. It then takes pairs of them out together: a pair whose battle loses more than the two Items do apart is a combo. The 4 **(tune)** Items with the most Worth, counting their combos, are the favorites. They are written to a versioned JSON file next to the Simulator, not to `Content/`, since they describe play and not the game. The list is rebuilt with each balance pass, so Favorites always chases whatever is strongest at the time. If the Mage list does not find the Echo and Meteor combo, the measuring is wrong.
  - Until it owns a favorite, it buys like Expert, but buys a favorite over any other offer.
  - **It can swap.** At each Boss it measures the Worth of what it holds. An Item that is not a favorite but has 1.5x **(tune)** the Worth per cell of its weakest favorite takes that place, for example an Evolved Item a Recipe made.
  - It buys every copy of a favorite it can afford, before any other offer. It rerolls while a favorite might still show up, up to 3 rerolls **(tune)** a Round, and sells the weakest other Item to make room, never a favorite.
  - It arranges for the battle score but never moves a favorite away to complete a Sect Line, Cluster or Pattern.
  - Copies of one Item do not Refine (14k) unless a copy Recipe takes them, so this Play Style tests whether a Backpack full of copies is a real way to win. It also tests the Items flagged HIGH in 14q: Ghost Needle, or the Alchemy Evolved Pills with their max health bonus, held in many copies, show whether one strong Item breaks a Sect.
  - Because it chases the strongest combos on purpose, Favorites is the Play Style most likely to find an outlier. Because it is how the developer plays, the report flags a Sect where Favorites wins less than 40% of Runs, as it does for Expert.

- **Report:** a table of win rate by Sect and Play Style, with each Sect's average over the Play Styles. It flags Sects more than 10 points apart on that average (the section 15 test), Expert's widest Sect gap, a Play Style that beats every other by 10 points or more on every Sect, and with `--compare` a change that helps one Play Style and hurts the rest.
- **Done when:** the Play Styles end up with different Backpacks and win rates, since a Play Style that plays like Expert adds nothing.

### M26d: test battles when buying

- Buying runs in two stages. `score()` keeps the best 3 offers **(tune)**. Then `Run.trialFight` fights the next enemy once with each, and the AutoPlayer buys the one that does best in the test battle.
- Battles are deterministic, so their results are cached by Backpack, enemy and seed, and no battle is fought twice in a sweep.
- **Done when:** a Run takes no more than 2x as long as Expert does now. This step changes how the AutoPlayer plays, so the Sect win rates are measured again and become the new baseline. They are not retuned until M26 is done (see below).

### M26e: Backpack bench

- **`--snapshot`** saves a few hundred Backpacks from real Runs at Rounds 4, 10 and 16, with the enemy each one met next, as versioned JSON.
- **`--bench`** fights only those battles with the current content. An Item change can then be checked in seconds, and full Runs are kept for the final Sect check. The bench is rebuilt after any change that moves a Sect's win rate by more than 3 points.

### M26f: calibrate `score()`

- Fit the weights inside `score()` (damage, burn, poison, stun, chill, weaken, shield, healing) to the worth that `--ablate` measures. The cheap score then stops overrating raw damage.
- The weights are written to `Content/balance.json` so they stay visible and tunable. Any refit is checked with `--compare`.

### Order and questions for the developer

- The order is a, b, c, d, e, f. Steps a and b speed up everything after them, and c answers the M25 question once d makes buying accurate enough to trust.
- **Decided with the developer on 2026-11-26:**
  1. The developer finds 3 or 4 powerful Items, buys as many copies as possible, and treats Sect arrangement as secondary. Added as **Favorites**. It knows its favorites in advance from what is disproportionately strong, and can swap one later.
  2. The section 15 Sect balance goal holds for **the average over all Play Styles**. Expert's gaps between Sects are kept as small as possible but are not the test.
  3. **Retune once, after the balance work of a milestone or batch of milestones is done,** not after each step. Retune partway through only when it is necessary, for example when a Sect falls so far that the next step cannot be measured. This holds for later milestones too.
- **Still open:** the Novice, Tempo, Greedy and Committed Play Styles are drafts. Each is kept only if it ends up playing differently from Expert.

### M26b to M26f as built

- **The Simulator** is split into files: `main.swift` reads the options, `Play.swift` plays one Run into a tally and runs Runs in parallel, `Report.swift` prints the M16 to M25 report, `Compare.swift` holds the paired comparison and the Sect and Play Style table, `Favorites.swift`, `Bench.swift` and `Calibrate.swift` hold the new modes.
- **Unchanged reports.** With the Expert Play Style, its old weights and no test battles, every report matched the M25 build line by line on the same seeds. Test battles (M26d) and the fitted weights (M26f) then changed how the AutoPlayer plays, on purpose.
- **A determinism bug fixed in passing.** When two Items tied for most damage, the battle's end note named whichever came first in a Dictionary, which differs between runs, so two Runs from one seed could end with different states. Ties now go to the lower instance id. Found by the new per-Play Style determinism test.

**M26b, paired comparison.** `--compare <folder>` and `--until-sure` work as planned, in batches of 25 seeds, at least 50 and at most 400.
- **Missed:** the target of a 5-point change in under 150 paired Runs. Comparing M25's content with M24's (GDD 14q): Sword's change (−9.5 points) was clear after **200** paired Runs, and Alchemy's (+4.5) was still not clear after **400** (95% interval −0.7 to +9.7).
- **Why:** pairing saves only about 30% of the Runs. A change to many Items changes most of the AutoPlayer's choices, and its rerolls draw from the Run's one generator, so the two versions soon see different shops: 71 of 200 Sword Runs and 112 of 400 Alchemy Runs changed result. Pairing would work far better if each Round's shop and each reroll had its own seeded stream. That changes the Run's generator, so it needs an ADR (it touches ADR 0004) and is left as an open question.
- For a change to one or a few Items, use the bench (M26e) instead.

**M26c, Play Styles.** `PlayStyle` in `GameCore` holds the AutoPlayer's choices as numbers, all **(tune)**:

| Play Style | Built as |
|---|---|
| Expert | Buys when the score rises by more than 0.05 per Spirit Stone, up to 3 rerolls while a Tier 1 Item stays affordable, test battles |
| Tempo | Buys anything that helps (above 0), up to 6 rerolls with nothing kept back, cells only from Round 13 |
| Greedy | Buys above 0.12 per Spirit Stone, 1 reroll keeping two Tier 1 prices, cell buys count 1.5x, no Tier 1 Items after Round 3 |
| Committed | Only its Sect's Items and Recipe partners of Items it holds, up to 5 rerolls |
| Novice | The cheapest offer that helps, no rerolls, no cells, no Recipe moves, no test battles, one arranging pass |
| Favorites | Expert, but a favorite that reaches the Backpack is bought before any other offer; favorites are never sold, never moved by arranging or Recipe moves; one swap at the first shop after each Boss |
| Attuned | Expert, with the gain of a buy the Innate boosts multiplied by `innateGainFactor` 1.5 (M36) |

- `--style <id>` and `--style all`, `--path all`. The table prints win rate by Sect and Play Style, each Sect's average, and the 14r flags.
- **Favorites lists** (`--favorites`, written to `Sources/Simulator/favorites.json`, measured from 100 Expert Runs per Sect with the M26f weights):

| Sect | Favorites | Strongest combo found |
|---|---|---|
| Sword | Living Staff, Vermilion Bird Blade, Phantom Dagger, Qi Gourd | Living Staff + Vermilion Bird Blade |
| Alchemy | Green Bamboo Viper, Foundation Pill, Venom Pill, Fire Crow | Green Bamboo Viper + Venom Pill |
| Mage | Tempest Scroll, Steam Burst Scroll, Fireball Scroll, Twin Flame Scroll | Steam Burst Scroll + Tempest Scroll |
| Formation | Beacon Banner, Marshal's Standard, Steel Command Flag, General's Standard | Beacon Banner + Marshal's Standard |

- **The Mage list does not find Echo Scroll with Meteor Scroll.** 14r said that would mean the measuring is wrong. The cause is narrower: the list can only find combos that Expert builds, and Expert fielded Meteor Scroll in 1 battle in 100 Runs. Echo Scroll and Mirror Ward Scroll are fielded often but are not in the top 8 per cell (Echo Scroll 3.5, Mirror Ward Scroll 8.8, against 13 to 23 for the list). Open: either the developer's combo is weaker than it feels, or Expert undervalues Meteor Scroll. The list file can be edited by hand until this is settled.

**M26d, test battles when buying.** The best 3 buys by score each fight the next battle, the best there is bought, and ties go to the higher score. Test battle values are cached by Backpack for the current shop. 48 Sword Runs took **14.6 s** against 12.3 s before (**1.2x**, inside 2x). Expert got stronger: 60% Sword and 71% Alchemy in 48-Run samples.

**M26e, Backpack bench.** `--snapshot FILE` (versioned JSON with the save schema) and `--bench FILE`, with `--compare`. 100 Sword Runs gave 220 battles at Rounds 4, 10 and 16, and the bench fights them in **0.2 s**. Against M24's content it shows the Sword trim's lower battle value at every Round with intervals clear of zero, a change full Runs needed 200 paired Runs to see.

**M26f, calibrated weights.** `score()` takes its effect weights from `balance.json` (`autoPlayerWeights`), and the old constants are the defaults. `--calibrate` fits them, without negative weights, to what each Item's removal cost in 60 Expert Runs per Sect (45,777 samples), scaled so damage stays 1. It also prints a fit on hard battles only (lost, or won below half health).

| Kind | Before | Fitted (all battles, adopted) | Hard battles only |
|---|---|---|---|
| damage | 1 | 1 | 1 |
| damage to all | 1.4 | 1.13 | 0.65 |
| burn | 1 | 0.49 | 0.17 |
| shield | 0.6 | 3.75 | 17.0 |
| heal | 0.6 | 13.4 | 28.7 |
| poison | 2.5 | 0.42 | 3.72 |
| stun | 4 | 0 | 0 |
| chill | 0.3 | 0.58 | 0 |
| weaken | 0.3 | 1.6 | 0.3 (18 samples) |

- **Healing and shield were badly undervalued.** Health carries over between Rounds, so health kept in one battle is worth far more than damage beyond what kills. Checked with `--compare`, 100 Runs per Sect, the fitted weights raised Expert to **98% Sword (+43), 96% Alchemy (+25), 87% Formation (+17), 59% Mage (−6, not clear)**. The hard-battles fit uses fewer samples and was not adopted.
- Stun fits to 0 in both. Stun's value may sit in the Items it keeps alive rather than in the battle it is used in, or the measure may miss it. Open.

**The Sect and Play Style table** (100 Runs each, seeds 1 to 100, all Items, M26f weights, 839 s):

| Sect | Expert | Tempo | Greedy | Committed | Novice | Favorites | Average |
|---|---|---|---|---|---|---|---|
| Sword | 98 | 92 | 13 | 97 | 65 | 87 | **75.3** |
| Alchemy | 96 | 76 | 39 | 100 | 72 | 85 | **78.0** |
| Mage | 59 | 14 | 4 | 69 | 9 | 68 | **37.2** |
| Formation | 87 | 70 | 37 | 98 | 49 | 86 | **71.2** |

- Every Play Style plays differently, so all six are kept (M26c's done-when).
- **The section 15 goal is missed:** the Sect averages are **40.8 points apart** (10 allowed), and Sword's average is 75%, above 40 to 60%. Expert's widest gap is 39 points. Mage is far behind on every Play Style.
- Greedy loses on every Sect (4 to 39%). Saving pays no interest, and skipping Tier 1 Items after Round 3 leaves its Backpack thin. It may stand for a real way to play badly, or its numbers may need another look.
- Committed is as strong as Expert or stronger, so sticking to a Sect's Items costs nothing.
- The developer chose on 2026-11-26 to make the game harder and close the gap, rather than only close the gap.

### M26 retune

Decided with the developer on 2026-11-26: **make the game harder and close the gap** between Sects. All numbers **(tune)**.

| Setting | Before | After | Why |
|---|---|---|---|
| `winHealPercent` (`balance.json`) | 15 | **8** | Health carried between Rounds is what the fitted weights showed a strong player relies on |
| `enemyDamagePerRound` (`balance.json`) | 0.15 | **0.22** | Harder ordinary fights in later Rounds. Endless scales by it too, and Endless was not measured |
| Mage `typePowerPercent` (`paths.json`, new) | 15 | **45** | Mage was far behind under every Play Style |
| Alchemy `typePowerPercent` (`paths.json`, new) | 15 | **5** | Alchemy was ahead |

- **New rule data:** a Sect may set its own `typePowerPercent` in `paths.json`. Missing means the shared `pathTypePowerPercent` (15), so Sword and Formation are unchanged. The app's Sect text reads the Sect's own value.
- Probed at 40 Runs per Sect and Play Style: the two `balance.json` changes alone gave averages of 54, 64, 32.5 and 54. Adding the Sect powers closed them to 3.3 points apart. The Favorites lists were then rebuilt (Mage's now includes Mirror Ward Scroll, still not Echo or Meteor Scroll).
- **Result** (100 Runs each, rebuilt Favorites lists, 737 s):

| Sect | Expert | Tempo | Greedy | Committed | Novice | Favorites | Average |
|---|---|---|---|---|---|---|---|
| Sword | 81 | 67 | 4 | 74 | 30 | 74 | **55.0** |
| Alchemy | 74 | 56 | 24 | 97 | 46 | 74 | **61.8** |
| Mage | 77 | 32 | 9 | 87 | 31 | 87 | **53.8** |
| Formation | 80 | 58 | 11 | 94 | 31 | 82 | **59.3** |

- The averages are **8.0 points apart** (40.8 before), inside section 15's 10. Sword averages 55%, inside 40 to 60%. Alchemy is 1.8 points over 60, within the noise of 100 Runs. Expert's widest gap is **7 points** (39 before).
- Favorites, the developer's way of playing, wins 74 to 87%. Novice wins 30 to 46%.
- **Second pass, to the lower end of 40 to 60%** (the developer asked on 2026-11-26 for averages on the lower end). This pass wins over the one above:

| Setting | First pass | Second pass |
|---|---|---|
| `winHealPercent` | 8 | **5** |
| `enemyDamagePerRound` | 0.22 | **0.29** |
| Sword `typePowerPercent` | 15 (shared) | **32** |
| Alchemy `typePowerPercent` | 5 | **0** |
| Mage `typePowerPercent` | 45 | **35** |
| Formation `typePowerPercent` | 15 (shared) | **19** |

  - Probed at 40 Runs per cell, then checked three times at 100 Runs (each with rebuilt Favorites lists). Weapon power moves Sword less than Scroll power moves Mage: Sword at 22% still averaged 38.0, so it went to 32%.
  - **Result** (100 Runs each, 669 s):

| Sect | Expert | Tempo | Greedy | Committed | Novice | Favorites | Average |
|---|---|---|---|---|---|---|---|
| Sword | 67 | 57 | 4 | 47 | 20 | 63 | **43.0** |
| Alchemy | 61 | 44 | 7 | 87 | 19 | 63 | **46.8** |
| Mage | 66 | 31 | 3 | 81 | 16 | 63 | **43.3** |
| Formation | 64 | 56 | 4 | 77 | 16 | 59 | **46.0** |

  - The averages are **43.0 to 46.8, 3.8 points apart**. Expert's widest gap is 6 points. Favorites, the developer's way of playing, wins 59 to 63%. Novice wins 16 to 20%.
  - With Alchemy's power at 0, Pills get no flat bonus, and the Alchemy Sect's text no longer says Pills are stronger: it says the Sect builds on Pills, whose Clusters and echoes still reward them. The app hides the "+0% power" line.
  - Endless also scales enemy damage by `enemyDamagePerRound` and was not measured after either pass.
  - The test blade in the Encounter and Endless tests fires every 0.1 s instead of every second: with 5% healing, the hits it took before its first strike added up to a defeat.

- **Simulator speed for Alchemy.** Alchemy Runs took about 3.6x as long as Sword Runs. The Pill Cluster checks (`pillGroups`, `clusterSizes`) checked every pair of Pills and recomputed cells on every step, thousands of times per shop. They now look neighbors up by cell. Reports are identical, and Alchemy is about 1.5x Sword, close to Formation. The rest is real: Sects that win more play longer Runs.


## 14s. M27 decisions: Seal on the info card, Sword redesign and Skin concept art

Decided with the developer on 2026-11-27. Three steps, one PR each, in this order.

### M27a: Seal on the info card

- The **info card** (the strip under the Backpack with the selected Item's name, stars, summary and "i") gets a **Seal / Unseal** button next to "i" when the selection is a shop offer.
- The **seal icon in the corner of each shop card is removed.** A Sealed card still shows the red border and the `ui_seal` overlay. The Seal / Unseal button on the Item info overlay's first page stays.
- For a Backpack or Storage Ring Item, nothing is added next to "i": Sell stays on drag and in the overlay.
- No rule or save change; 14j's Seal rules are unchanged.

### M27b: Sword Cultivator redesign

- The Sword Cultivator is **drawn natively at 64x64** (no longer a 16-pixel drawing upscaled), with new drawing code in `tools/`, and written into its sheet as before: every required Pose, 4 frames each (ADR 0007, SPRITES.md).
- **Looks:** brown hair and blue robe stay. They now **hold a jian at the side with a red tassel**, and the other hand makes the **sword-fingers hand sign** (two fingers raised) instead of crossed arms. `attack` slashes with the jian.
- It becomes the Sword Sect's default look. The other three Cultivators stay as they are until their concept art is chosen (M27c), so for now they are upscaled 16-pixel drawings beside a native 64x64 Sword.

### M27c: Skin concept art

- **Concept art only: nothing goes into the game.** It is for choosing future Skins and the art direction.
- For each Sect, **one new character**, drawn twice in the `idle` Pose (no animation): once in the **current pixel style** (64x64, the shared palette) and once in an **alternate style**, so the developer can compare art that matches the pixel look against art that breaks from it.
- **Characters:** Sword, a wandering swordswoman in a wide bamboo hat with a jian on her back; Alchemy, an old pill-refiner with a gourd at the hip and a small floating cauldron; Mage, a young scholar in layered robes with an unrolled talisman scroll; Formation, an array master with a compass disk (luopan) and small orbiting flags. Gender and age are varied on purpose.
- **Alternate styles, one per Sect:** Sword ink-wash (brush strokes, mostly black with one accent color), Alchemy soft cel-shaded, Mage flat vector, Formation high-detail pixel at 128 px. All are generated by scripts in `tools/`.
- **Delivery:** PNGs in `docs/concept-art/`, each at in-game size on the Night Sect background and enlarged, plus one comparison page with all eight, each alternate style beside its current-style twin.

### M27 as built

Built on 2026-11-27.

- **M27a:** the info card (`RoundView`) shows a Seal / Unseal button left of "i" when the selection is a shop offer outside the Treasure Pavilion: an outline seal in the app's tint, or the `ui_seal` talisman once Sealed. The shop card's corner button is gone; a Sealed card shows the talisman in that corner, not tappable, beside the red border. Checked in the iOS Simulator: Seal and Unseal from the card, the talisman on the card.
- **M27b:** `tools/native_art.py` draws the Sword Cultivator at full size on an 80x80 frame grid with the shared palette: PIL shapes with no smoothing, a 2-pixel outline and the sheets' shading pass. `make_sheets.py` uses a character from its `NATIVE` table in place of the upscaled drawing; every other sheet is unchanged byte for byte. Poses: `idle` and `idle_shop` breathe; `attack` is four drawn frames (raise, cut, follow through with a pale arc, recover); `hit` and `afflicted` close the eyes, and `afflicted` lowers the hand sign; `victory` holds the jian overhead; `slain` lies on the back and fades. The tassel always hangs down from the pommel. The 16-pixel drawing in `sprites.json` stays as the fallback. Checked on Sect Select, Sect details and the arena.
- **M27c:** `tools/concept_art.py` defines each new character once as shapes in the 64-unit art box and renders it in the current pixel style and in its alternate style (Sword ink-wash on a torn rice-paper ground; Alchemy soft cel-shaded; Mage flat vector; Formation pixel at 128 px with dithered shading). Output is in `docs/concept-art/`: `<path>-<style>.png` (in-game size on the Night Sect background), `-large.png`, `-asset.png` (the bare art), `overview.png` and `index.html`. The current pixel style keeps the shared palette, so a few colors shift (the swordswoman's black hair draws brown, since black is the outline color).

## 14t. M28: Skins and the Wardrobe

Decided with the developer on 2026-11-27: the M27c concept characters in the current pixel style become the first Skins.

- **Skins** are content in `Content/skins.json`: an id, its Sect, a name, flavor, the character sheet it is drawn with, and its Insight price. Each Sect has one **default Skin**, owned from the start and drawn with its Cultivator sprite. The first four bought Skins are the M27c characters: Wandering Swordswoman, Old Pill-Refiner, Young Scholar and Array Master.
- **Price:** 80 Insight each **(tune)**, about one winning Run.
- **Locked Sects:** any Skin can be bought; a locked Sect's Skin equips once that Sect unlocks.
- **Daily Check-In:** unchanged. Day 7 still gives Backpack themes; Skins are Insight only for now.
- **Wardrobe:** a full-width button under Collection Log on the main menu. It lists every Sect's Skins, with Buy (its price), Equip or Equipped. Buying a Skin for an unlocked Sect equips it at once.
- **Sect details:** a third **Skins** tab lists the Sect's owned Skins to change before Begin Run, and how many more are in the Wardrobe.
- The equipped Skin shows everywhere that Sect's Cultivator appears: Sect Select, the Random Sect card, Sect details, the arena and the Region Map.

### M28 as built

- **Art:** `tools/skin_art.py` turns each concept character (shapes in `tools/concept_art.py`) into a full sheet in the current pixel style: `idle`, `idle_shop`, `attack`, `hit`, `afflicted`, `slain` and `victory`, 4 frames each, moving like every other character sheet; `hit` and `afflicted` close the eyes and `slain` lies on its back. `make_sheets.py` writes them as `skin_<path>_<name>` character sheets; Skins have no 16-pixel drawing.
- **Rules in `GameCore`:** `SkinDefinition`, `ContentLibrary.skins` and `skins(path:)`; `MetaProgress.ownedSkins` and `equippedSkins` (optional, so older `meta.json` files load with no schema change), `buy(skin:)`, `equip(skin:)`, `activeSkin(path:)` and `cultivatorSprite(path:)`. An equipped Skin that is no longer owned, or belongs to another Sect, falls back to the default. Content validation: unique ids, known Sects, positive prices, exactly one default per Sect drawn with the Cultivator sprite; the sheet index checks each bought Skin has every Cultivator Pose at 64x64. `SkinTests` covers buying, prices, equipping, locked Sects, fallbacks and saves.
- **App:** `WardrobeView.swift` (the Wardrobe, `SkinCard` and the Sect details `PathSkinsTab`); every Cultivator sprite now comes from `AppModel.cultivatorSprite(path:)`. Checked in the iOS Simulator: buying two Skins (300 to 140 Insight), the Swordswoman equipped at once, the Pill-Refiner waiting for Alchemy to unlock, and the Swordswoman in the arena.

## 14u. M29 decisions: default Cultivators and more Skins

Decided with the developer on 2026-11-27. Two steps, one PR each, in this order.

### M29a: default Cultivators at 64x64

- The **Alchemy, Mage and Formation Cultivators** (their default Skins) are **drawn natively at 64x64** in `tools/native_art.py`, like the Sword Cultivator in M27b, with every required Pose, 4 frames each. They keep their robe colors and props, with faces, hair and shading at the Sword's level of detail:
  - **Alchemy:** orange robe with a red sash, holding up a **pill bottle**. (Not a gourd, which the Old Pill-Refiner has, and not a fan, which the Furnace Apprentice has.)
  - **Mage:** purple robe with gold trim, grey cap, a staff with a pale blue gem.
  - **Formation:** tan robe with a red line and brown sash, a pole with a red flag.
- **Sword Cultivator:** the **sword-fingers hand sign is removed**. The back hand **holds the scabbard at the hip**. Its flavor text changes from "two fingers raised" to new words.

### M29b: two more Skins per Sect

- **8 new Skins**, 2 per Sect, so each Sect has 4 looks. Current pixel style (shared palette, through `tools/concept_art.py` and `tools/skin_art.py`), **80 Insight** each **(tune)**.
- **Sword:** *Blind Sword Elder*, an old man with a cloth blindfold and a cane-sword. *Flying-Sword Prodigy*, a young girl in red ribbons with a jian floating behind her shoulder.
- **Alchemy:** *Herb-Gatherer*, a young woman with a basket of spirit herbs on her back and a sickle. *Furnace Apprentice*, a soot-smudged boy with a big bellows fan and little flame wisps.
- **Mage:** *Thunder Sage*, a bearded middle-aged man with a feather fan and lightning at his hand. *Moon Priestess*, a woman in white and pale blue with a crescent halo and floating water orbs.
- **Formation:** *Talisman Monk*, a bald monk with prayer beads and yellow seal talismans circling him. *Jade-Disc Girl*, a child with a ring of floating rune stones.
- **Sign-off first:** the 8 are rendered in `idle` only for the developer to approve before their full sheets are built.

### M29a as built

- `tools/native_art.py` draws the three on the Sword Cultivator's build: a `Look` (robe, back panel, trim, collar, sash, hair and hairdo) and a prop function, drawn by `robed` and turned into every Pose by `standard_poses`. Alchemy has a topknot bun and holds up the pill bottle; `attack` throws a pill that bursts in a green puff. Mage wears a flat scholar's cap; `attack` swings the staff forward, the gem glowing, and fires a pale blue bolt; `victory` glows the gem. Formation wears a red headband; `attack` lifts the flag and plants it, and a gold array ring lights at the feet.
- The Sword's back hand holds a brown scabbard with gold fittings at the hip. Flavor text: Sword "Jian at the side, eyes on the next opponent."; Mage "Never without a staff."
- The 16-pixel drawings stay in `sprites.json` as the fallback. Checked in the iOS Simulator in the Wardrobe.

### M29b as built

- The developer approved the idle preview (`docs/concept-art/m29b-idle.png`) on 2026-11-27.
- `tools/skin_characters.py` holds the 8 characters as shapes, using `concept_art.py`'s helpers; `skin_art.py` turns each into a full sheet with the same Poses and moves as the M28 Skins. A shape can be a `cut`, which clears what is under it (the Moon Priestess's crescent).
- `Content/skins.json` lists each Sect's Skins together: the default, the M28 Skin, then the two new ones, each 80 Insight **(tune)**. No rule or save change.
- Checked in the iOS Simulator: all twelve Skins in the Wardrobe, and buying the Blind Sword Elder (142 to 62 Insight) equips it at once.

## 14v. M30 decisions: crafting scaling

Decided with the developer on 2026-11-28, after studying the reference game's (Overgeared Hero) Item and Recipe data (ADR 0008). These supersede the parts of sections 3, 4, 5 and 9 they contradict once each Sect is converted; those sections are updated as each one is built. Numbers are **(tune)**.

### The feel

- A Recipe changes **what an Item does** more than it inflates its numbers. In the reference game, weapon damage only goes from about 1.2x to 2.1x attack from the lowest to the highest grade. What grows is effect count and conditions, the Item's cost, and a little size.
- Some Recipes exist for their **structure**: they mostly free Backpack cells or link to the next step of a chain, with numbers that barely beat the Vessel.

### Cultivator stats

- The Cultivator has **Qi** (10), **Defense** (10) and **maximum health** (100). (Superseded by 14y: each Cultivator may differ from these.) Qi and Defense are the same for every Sect and do not change during a Run. A later milestone may let them grow between Runs, moving away from section 9's "no hero XP" rule.
- **damage** and **damageAll** are multiples of Qi; **heal** is a multiple of maximum health; **shield** is a multiple of Defense.
- Defense only scales shields. It **never reduces incoming damage**.
- **Statuses** (burn, poison, chill, weaken, stun) keep flat stack counts. **Enemies** keep flat numbers and their per-Round scaling.
- **Synergy and aura bonuses** that are flat today become stat multiples ("+0.2x Qi per Weapon in the same row"). Bonuses that are already percentages, the Sect's Type boost and Line bonuses stay as they are.
- **Item text** shows the worked number and the multiple: "12 damage (1.2x Qi)". The battle debrief keeps plain numbers.

### Tiers

- Still 6 grades, fixed per Item, with Base Items at Tier 1 to 3. Prices still come from Tier.
- **Power curve** (a guideline for writing Items, checked by the Simulator's Worth report, not enforced by validation):

| Tier | Damage per hit (median) | Effects |
|---|---|---|
| 1 Mortal | 0.6 to 1.0x Qi | 1 plain effect |
| 2 Spirit | 0.8 to 1.2x | 1 effect, maybe a synergy |
| 3 Earth | 1.0 to 1.4x | 1 effect plus 1 condition or synergy |
| 4 Heaven | 1.2 to 1.6x | 2 effects, at least 1 conditional |
| 5 Saint | 1.4 to 1.8x | 2 to 3 conditional effects |
| 6 Immortal | 1.6 to 2.2x | 3 effects, a build-defining rule |

- **Cooldowns are not tied to Tier.** Big hitters pay with a slow cooldown.
- A Recipe step adds about **+0.2x**, or trades numbers for a new effect.

### Recipes: Vessel and Reagent

- A Recipe is a **Vessel** and a **Reagent**: two different Items, or two copies of one. For two copies, the copy placed first is the Vessel. Crafting stays automatic on adjacency.
- The result **lands on the Vessel's cells** and covers **more cells than the Vessel, and no fewer than the Reagent** (M32, see 14w; M30 asked only for at least the Vessel's footprint). It may grow into free neighbouring cells; otherwise the existing "no room" rules apply. The Reagent's cells are freed. A Reagent may be any size, even bigger than its Vessel.
- **Result Tier**: above both the Vessel and the Reagent, and the Vessel's Tier plus 1 or plus 2, at most 6. Content validation enforces this, replacing "one above the higher ingredient" and "at least as many cells as the larger ingredient".
- Reagents are often tools, stones or creatures rather than Weapons.
- Unchanged: chains up to 3 steps, Recipes hidden until crafted, the same pair never makes two results, and per-Sect Recipes for shared Items.

### New effect conditions

- **On hit**: when this Item deals damage, also do something.
- **Below half health**: while the Cultivator is under 50% health.
- **Every Nth firing**: every Nth time this Item fires.
- Added in M30 only as Sword Recipes need them, each with unit tests and plain Item text. **Cost effects** (lose health to gain something) come later.

### Backpack

- Unchanged for now. Bigger footprints at Tiers 5 and 6, and a bigger grid to hold them, come as a balance feature once every Sect is converted. *(Done in M32 for every Evolved Item, see 14w.)*

### M30 plan: Sword Sect

- Re-grade the Sword Sect: about **14 to 16 Recipes** with authored Vessels and Reagents, Tiers 1 to 6, and the shared Items they touch. Ids and sprites are kept where an Item survives.
- The developer reviews a table of every Sword Item and Recipe (Tier, footprint, cooldown, stat multiples, effects) **before any JSON is written**.
- Then a Simulator pass. Only Sword is expected to stay in its win-rate target; the other Sects are flagged and converted one per milestone.
- `run.json` gets a new schema version; an old Run is dropped on load.

### M30 as built

Built on 2026-11-28 from the reviewed draft (`docs/m30-sword-draft.md`). Changes from the draft are marked **(changed)**.

- **Stats:** `balance.json` has `qi` 10 and `defense` 10 beside `baseMaxHealth`. In content, a damage, damageAll, shield or heal `amount` (and a damage, shield or heal bonus, and the `typeDamage` Boon) is a multiple of its stat; `BuildAnalysis` works out maximum health first, then turns every multiple into a number. Validation refuses a multiple above 8, which catches flat numbers left unconverted.
- **Every Item** in every Sect was converted at its exact old value (6 damage is 0.6x Qi), so only the Sword re-grade changes balance. Heals now follow maximum health, so they grow a little with Spirit Spring and health bonuses.
- **Recipes:** `recipes.json` names a `vessel` and a `reagent`. For the other Sects' Recipes the Vessel is the higher-Tier ingredient, or the first-listed one on a tie, except that the Whetstone is always the Reagent. The result keeps the Vessel's instance and lands on a spot covering all the Vessel's cells, else one covering its top-left cell, else any free spot, else the Storage Ring.
- **Conditions:** an effect may have `every` (2 or more) and a `condition` (`onHit`, `belowHalf`). On hit means this firing's damage landed earlier in the same firing; every Nth counts all of the Item's firings, including ones set off by other Items. The AutoPlayer counts an every-Nth effect at 1/N and a below-half one at 0.35 (tune).
- **Sword content:** 15 Recipes and 4 new Evolved Items with new sprites (Tribulation Saber, Mountain Cleaver, Frost-Iron Halberd, Jade Ward Blade), as in the draft, except:
  - Tribulation Saber's below-half effect is **+0.6x Qi to all** instead of a faster cooldown, so every condition stays an effect **(changed)**.
  - Stun counts tenths of a second, so Thunderclap Saber's on-hit stun is **5** (0.5 s) and Tribulation Saber's **6** **(changed)**.
  - Heaven-Splitting Sword's aura gives Weapons **in its row** +0.2x Qi, since auras have no Line relation **(changed)**.
  - Thunderclap Saber's fire-adjacent is now **once per battle**, as the draft table says.
- **Saves:** no new `run.json` schema. A save holds Item ids and positions, never numbers, so a Run in progress carries on with the new numbers **(changed)**.
- **App:** Item text reads "9 damage (0.9x Qi)", with each conditional effect on its own line ("Every 3rd firing: ...", "On hit: ...", "Below half health: ..."). The Recipe strip labels its two slots Vessel and Reagent. Help explains Qi and Defense and the new Recipe rule. Checked in the iOS Simulator on an iPhone 15 Pro Max.
- **Balance (Simulator, 300 Runs per Sect and Play Style, seeds from 1):** every Sect rose, not only Sword, so the conversion is **not** neutral **(changed)**.

  | Sect | Expert (main) | Expert (M30) | Average (main) | Average (M30) |
  |---|---|---|---|---|
  | Sword | 64.3 | 80.3 | 44.1 | 55.0 |
  | Alchemy | 60.3 | 75.3 | 46.8 | 55.4 |
  | Mage | 59.7 | 70.3 | 40.3 | 47.4 |
  | Formation | 64.3 | 74.3 | 45.3 | 54.8 |

  - Sect averages are 8.0 points apart (6.5 before); Expert's widest gap is 10.0 points (4.7 before).
  - **Cause: heals that follow maximum health.** With heals worked out from base health instead, Mage Expert gives exactly `main`'s 60.0% (150 Runs), against 68.7% with M30's rule. Maximum health grows through the Run (about 116 to 125 from Round 7), so every heal grows with it. The developer chose to keep the rule and lower heal multiples (2026-11-28).
  - **Heal tuning (Simulator, Expert, 300 Runs):** heal multiples (effects and heal bonuses) times **0.8** for shared Items, **0.7** for the Alchemy Pills (Qi Condensing, Nine-Turn Elixir, Spirit Spring, Rebirth Elixir, Foundation), **0.72** for the Healing and Lotus Sutras, **0.9** for the Healing and Sanctuary Flags (all tune). One factor for all could not fit: at 0.8 Formation fell to 58.3 while Mage stayed at 66.3. Expert after tuning: Sword 67.7, Alchemy 59.7, Mage 61.7, Formation 62.7, each within 2 points of `main` except Sword (+3.4 from its re-grade).
  - **After tuning, all Play Styles (300 Runs each):**

    | Sect | Expert | Tempo | Greedy | Committed | Novice | Favorites | Average (main) | Average (now) |
    |---|---|---|---|---|---|---|---|---|
    | Sword | 67.7 | 54.0 | 4.0 | 52.7 | 21.0 | 67.0 | 44.1 | 44.4 |
    | Alchemy | 59.7 | 38.3 | 4.0 | 85.3 | 14.0 | 63.3 | 46.8 | 44.1 |
    | Mage | 61.7 | 20.3 | 2.7 | 75.3 | 14.0 | 63.3 | 40.3 | 39.6 |
    | Formation | 62.7 | 58.0 | 4.3 | 79.0 | 20.7 | 63.7 | 45.3 | 48.1 |

    Sect averages are 8.5 points apart (section 15 asks for 10 or fewer); Expert's widest gap is 8.0 points.

### M31 as built

Built on 2026-11-29 from the reviewed draft (`docs/m31-path-drafts.md`). The developer asked for Alchemy, Mage and Formation together, instead of one per milestone. Changes from the draft are marked **(changed)**.

- **Recipes:** 60 in all (Sword 15, Alchemy 14, Mage 14, Formation 14, neutral 3). Each of the three Sects has its main chain end in a Tier 6 (Heaven-Fire Cauldron, Starfall Scripture, Heavenly Gate Banner) and has one Tier 5 (Rebirth Elixir, Falling Star Scroll, Guardian Qilin).
- **15 new Evolved Items with new sprites:**
  - Alchemy: Hundred Venom Gu, Jade Viper, Diamond Body Pill, Pill Refining Codex, Vermilion Cinnabar Pill.
  - Mage: Frostfire Scroll, Sanctum Scroll, Heaven Thunder Bell, Thunder Crane, Falling Star Scroll.
  - Formation: Storm Banner, Guardian Qilin, Mountain Ward Flag, Landslide Talisman, Wildfire Beacon.
- **Simulator tuning (Expert, 300 Runs), all (tune):**
  - **Sanctum Scroll** gains Lotus Sutra's aura (adjacent Scrolls +15% speed) and heals 0.05x instead of 0.03x **(changed)**. Its Recipe used up the Lotus Sutra, and with it the Sutra's heal and aura, so Mage fell from 61.7 to 56.3.
  - **Formation** rose from 62.7 to 69.0. The main cause is that Sanctuary Flag now leads on to a Recipe, so the Treasure Pavilion offers it (bought 134 times in 150 Runs). Changes:
    - Healing Flag heal 0.048 and Sanctuary Flag heal 0.064 (the shared 0.8 factor instead of 0.9) **(changed)**.
    - Marshal's Standard keeps 0.9x Qi **(changed)**.
    - Heavenly Gate Banner 1.4x Qi, aura +0.1x **(changed)**.
    - Guardian Qilin's below-half hit 0.6x to all **(changed)**.
    - Wildfire Beacon burn 5, and 6 every 3rd **(changed)**.
  - Expert after tuning: Sword 67.7, Alchemy 59.7, Mage 63.3, Formation 61.7.
  - **All Play Styles after tuning (300 Runs each):**

    | Sect | Expert | Tempo | Greedy | Committed | Novice | Favorites | Average (M30) | Average (now) |
    |---|---|---|---|---|---|---|---|---|
    | Sword | 67.7 | 54.0 | 4.0 | 52.7 | 21.0 | 67.0 | 44.4 | 44.4 |
    | Alchemy | 59.7 | 42.7 | 3.0 | 83.7 | 14.3 | 61.7 | 44.1 | 44.2 |
    | Mage | 63.3 | 30.0 | 5.7 | 82.0 | 17.3 | 61.7 | 39.6 | 43.3 |
    | Formation | 61.7 | 57.3 | 9.0 | 76.3 | 27.0 | 61.3 | 48.1 | 48.8 |

    Sect averages are 5.4 points apart (8.5 after M30); Expert's widest gap is 8.0 points.
- **Tests:** the Recipe count is 60, and a test checks the Item text of the new Tier 5 and 6 Items. Checked in the iOS Simulator on an iPhone 15 Pro Max: the app loads the new content, and a Run saved before M31 carries on.
- **Rarely reached:** the AutoPlayer seldom reaches the Tier 6 ends of the Alchemy and Mage chains (Heaven-Fire Cauldron was never crafted in 100 Alchemy Runs), so their numbers are barely tested by the Simulator.

## 14w. M32: merging makes Items bigger

Decided with the developer on 2026-11-29, as in the reference game (ADR 0008): an Item grows as it is crafted. The reviewed shape table is `docs/m32-item-sizes-draft.md`.

**Rules**
- Every Recipe result covers **more cells than its Vessel** and **no fewer than its Reagent**. Content validation enforces both.
- **Tier guide** for Evolved Items: T2 2 cells, T3 2 to 3, T4 3 to 4, T5 4 to 5, T6 6. Where the Vessel is already big, "bigger than the Vessel" wins and the result goes over its Tier's range (9 Items, all Sword blades or 2 by 2 Vessels).
- **Footprints** may be 1 to 6 connected cells: lines (1x2, 1x3), L3, 2x2, L4, T4, P5 and 2x3. Every Tier 6 is a 2 by 3 block.
- **Base Items keep their sizes.** No Evolved Item is 1 cell any more (32 were).
- **Flags grow too.** Patterns already map every cell a Flag covers and count each Flag once in a Diagonal; new tests cover a pole in a Diagonal, an L walling two sides of a Ring, and poles mirrored cell by cell.
- **Placement** is unchanged: the result covers the Vessel's cells and grows into free cells (the Reagent's count), trying all rotations; else any free spot, else the Storage Ring, else the Recipe waits.
- **Power per cell:** a grown Item's damage, healing, shield, burn and poison are raised with its size, tuned with the Simulator (below). Auras and synergies are unchanged: a bigger Item already touches more neighbours.

**Backpack: 6 columns by 7 rows**

```
row 0   $ $ $ $ $ $
row 1   1 $ $ $ $ 2
row 2   1 S S S S 2
row 3   1 S S S S 2
row 4   1 S S S S 2
row 5   1 $ $ $ $ 2
row 6   $ $ $ $ $ $
```
- **S:** 12 cells at the start (4 wide, 3 tall). **1 / 2:** Breakthrough 1 and 2 unlock the left and right columns, 5 cells each. **$:** 20 cells bought in the shop at 4, 6, 8, ... **(tune)**.
- A bought cell must touch an unlocked cell, and a **corner** goes on sale only once its side's Breakthrough column is unlocked (`buyableAfterBreakthrough` in `balance.json`).
- **Older saves:** a Run saved before M32 keeps its own grid size and Item shapes (both are in the save), with no schema bump. Breakthroughs and bought cells outside its 5 by 6 grid are skipped, so its Breakthrough 2 unlocks nothing. Endless is unchanged.

**As built**
- **Content:** 56 of the 60 Evolved Items changed shape in `items.json`; `balance.json` has the new grid. The four Sect examples moved onto the 4 by 3 start. Formation's now shows a Mirror and a Ring around a Bronze Gong: on a 4-column start a Ring around a 1-cell Item always breaks the Mirror.
- **Rules:** `Footprint.isValid` allows up to 6 cells, `Run.buyableCells` holds back gated corners and cells outside an older save's grid, and validation checks the new result-size rule.
- **Sprites:** the 56 Items are redrawn in `tools/make_sprites.py` (M32 section), mostly from their ingredients' drawings, one per cell or block (Phoenix Edge is its blade and a Fire Crow), with new pieces for flag poles, plinths, flames, falling stars and a gate. 1x3 blades use `jian_v(h: 48)`.
- **App:** the grid already sizes itself from the save; the cell-buying help text now explains the corner rule.

**Simulator tuning (300 Runs each), all (tune)**
- **Shapes alone** dropped every Sect (Expert): Sword 60.3, Alchemy 49.0, Mage 53.7, Formation 39.0. Items took more room without getting stronger.
- **The raise:** each grown Item's damage, healing, shield, burn and poison are multiplied by **1 + a x (new cells / old cells - 1)**, at most **2x**, then rounded (to 0.05, or 0.005 below 0.2; burn and poison to whole numbers). The Sect an Item belongs to comes from its Recipe's ingredients.
- One **a** for every Sect did not work: a = 0.5 gave Sword 60.3 but Formation 76.0, and a = 1 broke the 8x Qi limit on Heavenly Gate Banner (1 cell to 6). Formation's Flags grew most, from 1 cell, so they gain most from the multiplier. So **a** is set per Sect: **Sword 0.8, Alchemy 0.5, Mage 0.3, Formation 0.3**, neutral 0.5.
- **All Play Styles after tuning:**

  | Sect | Expert | Tempo | Greedy | Committed | Novice | Favorites | Average (M31) | Average (now) |
  |---|---|---|---|---|---|---|---|---|
  | Sword | 67.7 | 45.0 | 3.7 | 52.3 | 15.0 | 66.3 | 44.4 | 41.7 |
  | Alchemy | 60.3 | 33.3 | 8.0 | 87.3 | 16.7 | 65.7 | 44.2 | 45.2 |
  | Mage | 63.0 | 41.3 | 5.3 | 83.3 | 20.3 | 64.3 | 43.3 | 46.3 |
  | Formation | 64.0 | 43.0 | 16.3 | 75.7 | 20.7 | 61.3 | 48.8 | 46.8 |

  Sect averages are 5.2 points apart (5.4 after M31); Expert's widest gap is 7.3 points (8.0 after M31).
- **Not yet measured:** the per-cell report for the new shapes, and whether 20 buyable cells at +2 Spirit Stones each are priced right (the AutoPlayer buys cells, but no Play Style was tuned for the bigger grid).
- **Tests:** 320 pass. Checked in the iOS Simulator on an iPhone 15 Pro Max: the 6 by 7 grid with the left column open shows only the left corners for sale; Rusty Jian and Whetstone crafted a 3-cell Honed Jian over the Whetstone's cell; the 2 by 3 Heaven-Splitting Sword and the L-shaped Guardian Qilin draw across their shapes; a battle ran.

## 14x. M33 decisions: architecture

M33 changes how the code is organized, not how the game plays. It ships as seven PRs, each one runnable on its own, in this order:

1. **Saves and test scenarios.** `runSchemaVersion` goes to 3 and every `RunState` field becomes non-optional, so rules stop falling back for old saves. Version 2 Runs load as outdated and are abandoned with partial rewards, as older schemas already are. `RunState` setters become internal. Tests build Runs through one shared scenario builder.
2. **Refinement.** A `Refinement` module owns settling Refinements (Backpack and Storage Ring in, Refinements out), Recipe hints, and what buying an Item would complete. Run still settles on its own after every action, in one place. The shop keeps "Evolved Items for sale" and "reachable". The `AutoPlayer`'s Recipe crafting was left alone: it searches for player moves, built on the hints and `Run.move`, and does not repeat the Refinement rules.
3. **Fortuitous Encounters.** Encounter choices are a typed `EncounterChoice` (take an Item, stake an amount, Walk on, and so on), not strings parsed back. `Describe` writes their text, so Run's rules hold no English. The rules move to their own file, `FortuitousEncounter.swift`, but stay on Run: resolving a choice touches health, Spirit Stones, the Backpack, the generator and the next Round, so a separate type would only have reached back into Run. The Ancient Tomb and ordinary battles share one battle step.
4. **Sect rules.** `BuildAnalysis` works out every Sect-derived relation: Lines, Clusters, Pill chains (`pillChains`), Range, Patterns and the Ring, and each Item's grid partners for the selection highlight (`gridPartners(of:)`). `Battle`, `AutoPlayer`, `Reach` and `PathDetails` read those relations, and no longer check an Item's Type for a Sect rule. Where a grid rule singles out a Type, it is the Sect's boosted Type (`ruleType`, ADR 0010). Echo Scroll keeping plain adjacency (14n) stays a rule derived from its effects. Views still use the grid rule to pick which panel to show, such as the Pattern strip, which is display, not a rule.
5. **AutoPlayer.** `AutoPlayer.play` takes an `AutoPlayObserver` (before and after each battle, each Encounter choice, each Treasure Pavilion visit), plus the Simulator's `--starting-items` and `--freeze-after` options. The Simulator only counts what it is told, instead of copying the play loop, and reads the Encounter choice taken instead of replaying every option to guess it. `AutoPlayer.worthLost` is the one "battle value without these Items" step that `worthPerCell` and `--ablate` share. `score()` keeps its own arithmetic: worked out from `scoreParts` it differs only in rounding (about 3e-16), but the AutoPlayer breaks near-ties with a strict comparison, so even that changed its buys. A test holds `score()` equal to the weighted parts instead.
6. **Views ask Run.** Views ask Run whether an offer (`canAfford(slot:)`) or a cell (`canAffordCell`) can be bought, and when Tribulation Pressure starts (`isUnderPressure(atSeconds:)`, shared with the battle). `Describe` writes the rule text from the real numbers: the cell price rise, the shape of a Region and the Endless offer (ADR 0009). Reading whether the Backpack is a Legal Arrangement stays as it is, since that is the rule's own answer, not a copy of it.
7. **Run events.** Run gathers events as actions happen (an Item bought, an Item found, a Recipe crafted, a Recipe learned), and `MetaProgress.apply` turns them into Insight and Collection Log entries. The app takes the events in the one place every action passes through and uses what was gained only for its messages, so tests (and later the Simulator) can check the Insight rules. One fix comes with it: Recipes crafted as a side effect of selling an Item or buying a cell now reach the Collection Log too. Before, the app only recorded the Refinements of buying, moving, rotating and storing.

**No change to play.** Each PR must pass the tests and give a byte-identical fixed-seed Simulator report before and after. The win-rate report is too coarse for this, so the Simulator gains **`--fingerprint`**. It plays every Sect and Play Style from a seed, and every fifth Run carries on into Endless to Round 30. It prints one line per Run with where the Run ended: Round, phase, health, Spirit Stones, total battle seconds, Boons, Regions, and every owned Item with its cell and rotation. The baseline is `--fingerprint --path all --style all --runs 10 --seed 1` from `main` before M33, together with the `--ablate --endless` report for each Sect. PRs 3, 6 and 7 are also checked in the iOS Simulator on an iPhone 15 Pro Max. A changed report is a bug, not a retune.

Not done: splitting the battle engine into steps and a single `Build` value. Revisit if Status bugs pile up.

---

## 14y. M34 to M38 decisions: Cultivators, Innates and the art overhaul

Decided with the developer on 2026-11-30. These supersede the parts of sections 6, 10, 11, 14t, 14u and 14v they contradict. Numbers are **(tune)**.

### Cultivators

- **Cultivator** now means one named hero the player can play. Each belongs to one Sect, which stays the class: the grid rule and the boosted Type. "Character" stays an avoided word.
- The **16 current looks become the 16 Cultivators**, 4 per Sect: the Disciple, the M28 character and the two M29b characters. Each Sect's **Disciple** is owned from the start and is its starting Cultivator.
- **Bought Cultivators may be a little stronger** (changed on 2026-11-30, see Balance below): a bought Cultivator wins 0 to 20 points more than their Sect's Disciple. This is a further loosening of section 10's "unlocks, not stats", like the one for Items.
- **Unlock:** each non-Disciple Cultivator costs **80 Insight**, bought only on Cultivator Select, so a locked Sect's Cultivators wait until the Sect unlocks. Skins already owned become owned Cultivators; the ids stay the same.

### Cultivator stats

- A Cultivator may differ from `balance.json` in **Qi, Defense, maximum health, starting Spirit Stones, income, Storage Ring slots and free rerolls**. The Backpack's shape stays the Sect's job, with one exception: the **start cells** Innate (M38n) unlocks some buyable cells at the start of the Run.
- Content lists only the **differences** from `balance.json` (for example Qi +2, maximum health -15). This replaces 14v's "Qi and Defense are the same for every Sect".
- **Balance:** there is no point budget. Each Sect's **Disciple** has no stat differences and must land inside **40 to 60%** in the Simulator (section 15), with the Disciples within 10 points of each other as the Sects were. Each Sect's `typePowerPercent` (its Sect bonus) is retuned first if a Disciple falls outside. Every **bought Cultivator** lands **0 to 20 points above** their Sect's Disciple (or close to it), so buying one is never a step down (decided by the developer on 2026-11-30, replacing "every Cultivator inside 40 to 60%"). Win rates are averages over all Play Styles, **Attuned** included (see Innates).
- The new-player bound (section 10) becomes: a new player as the **Sword Disciple** wins about 25%.

### Innates

- Every Cultivator, the Disciple included, has exactly **one Innate**, stated in one sentence like a Boon and written as Boon-style `modifiers` in JSON. A Disciple's Innate is plain, such as a small bonus to the Sect's Type.
- **New modifier kinds**, on top of every kind Boons already have:
  1. **Element power:** +X% power for Items of one Element.
  2. **Chance on hit:** whenever one of the Cultivator's Items deals damage (any Item, not only Weapons), an X% chance to apply N stacks of a Status, optionally only for one Element or Type. Rolled on the battle's seeded generator.
  3. **Opening Status:** start every battle with N stacks of a Status on the Cultivator (shield, armor) or on the enemy (burn, poison, chill, weaken).
- **Sign-off first:** a draft table of all 16 Cultivators (stat differences and Innate, fitted to each one's look and flavor) goes to the developer before any numbers go into content. Signed off on 2026-11-30 with the developer leaving the numbers to the Simulator.
- **Opening Statuses hit the front enemy only** (confirmed by the developer on 2026-11-30).
- **The Attuned Play Style** (decided 2026-11-30): Expert that plays to its Cultivator's Innate. It values a buy of an Item the Innate boosts (its Element or Type, or the hits a chance on hit rolls for) at **1.5 times (tune)** its gain. Innates that work on any Backpack, such as opening Statuses, change nothing for it. It is one of the Play Styles in every `--style all` table (14r).

### Screens

- **Changed on 2026-12-01:** the developer renamed **Path** to **Sect** to fit the theme, and flipped the order: Sect Select, then Cultivator Select, then the Sect details for the picked Cultivator with Begin Run (section 11). The Stats tab now shows the picked Cultivator's numbers. Code identifiers (`pathID`, `PathDefinition`, `paths.json`) keep the old name for now; renaming them changes the save format and is its own change.
- **Sect Select, then Sect details, then Cultivator Select** (as first decided). The Sect details sheet keeps the **Info** and **Stats** tabs. Its Skins tab is removed (brought back for Cultivator Skins on 2026-12-02, see M38j), and **Begin Run** becomes **Choose Cultivator**. A locked Sect still shows unlock progress and no button.
- **Cultivator Select** shows the Sect's Cultivators (4, or 5 for Mage) as cards: sprite, name, flavor, stat differences ("Qi 12 (+2) · Health 85 (-15)") and Innate sentence, with **Buy (80 Insight)** or **Begin Run**.
- Each Sect **remembers its last-played Cultivator** (replacing `equippedSkins`): preselected on Cultivator Select and drawn on the Sect Select card and the Sect details sheet.
- **Random Sect** picks a random Sect and a random owned Cultivator of it, and starts the Run at once.
- The Sect details **Stats** tab keeps the Sect's base numbers. In a Run, the Cultivator's name shows where the Sect name does today (Round screen header, Run Summary). The Simulator reports win rates per Cultivator.

### Skins

- A **Skin** is now a look for **one Cultivator**, bought with Insight in the Wardrobe and equipped one per Cultivator. Cosmetic only.
- No Skins exist once the 16 looks become Cultivators. The **Wardrobe is hidden** until the first per-Cultivator Skins arrive with the art overhaul, so nothing is drawn twice.
- **Decided with the developer on 2026-12-02 (M38j to M38m):**
  - **One Skin for each of the 16 Cultivators.** Four batches of one Sect each, in the order Sword, Alchemy, Mage, Formation. Each batch shows a contact sheet first, as in M38.
  - **A Skin is a new outfit on the same rig:** new clothes, hair accessories and colors, and sometimes a recolored prop. It keeps the Cultivator's face and every Pose. It is not a palette swap and not a new character.
  - **Price: 60 Insight (tune)** each, below a Cultivator's 80.
  - **Where:** the **Wardrobe** returns on the main menu and lists every Skin, with Buy, Equip or Equipped. **Cultivator Select** also lets the player switch between a Cultivator's owned looks before a Run. A Skin can only be bought once its Cultivator is owned (changed 2026-12-21, see 14af; before that any Skin could be bought).
  - **Milestones:** M38j brings the rules (Skins in the content, owned and equipped Skins in `meta.json` as optional fields, with no schema bump), the Wardrobe, the picker on Cultivator Select and the Sword Sect's four Skins. M38k, M38l and M38m add the Alchemy, Mage and Formation Skins.

### Art overhaul

- A separate milestone after the Cultivator work. It starts with a **concept-art sign-off** (style, with sample Items, enemies and one Cultivator), as in M27c and M29b. The style is the developer's call at that sign-off: redraw natively in the current pixel style, or move to one of the M27c alternate styles.

### Milestones

One PR each, in this order:

- **M34:** Cultivators replace Skins: content, rules, the `meta.json` conversion, Cultivator Select, stat differences (all zero at first), the hidden Wardrobe, and glossary and GDD updates.
- **M35:** the Innate modifier kinds in `GameCore`, and Simulator support for one Cultivator (`--cultivator`). Then the 16-Cultivator draft table for sign-off.
- **M36:** the approved table goes into content, then a Simulator balance pass on Sect bonuses and Cultivators.
- **M37:** art overhaul concept-art sign-off.
- **M38 and later:** the art overhaul in batches (see "M37 sign-off" below). Per-Cultivator Skins come after all 16 Cultivators are redrawn.

### M34 as built

Built on 2026-11-30.

- **Content:** `Content/cultivators.json` replaces `skins.json`. Each entry has an id, its Sect, name, flavor, sprite, `unlockCost` (none for a Disciple) and optional `stats`: differences in `qi`, `defense`, `maxHealth`, `spiritStones`, `income`, `storageSlots` and `freeRerolls`. All are empty for now; M36 fills them. Disciples have the ids `<path>_disciple`. The other twelve keep their old Skin ids and sheets (`skin_<path>_<name>`), so bought Skins carry over.
- **Rules in `GameCore`:** `CultivatorDefinition` and `CultivatorStats`. `ContentLibrary.forCultivator(_:)` returns the content with `balance` holding that Cultivator's numbers, so every rule and every line of Item text reads their Qi, Defense and the rest. It returns itself unchanged for a Cultivator with no differences. `Run` takes a `cultivatorID` (nil plays the Disciple) and keeps it in `RunState`. A `run.json` without one reads as the Sect's Disciple, with no schema bump. `MetaProgress` has `ownedCultivators`, `lastCultivators`, `buy(cultivator:)` (unlocked Sects only), `choose(cultivator:)`, `lastCultivator(path:)` and `randomCultivator(path:seed:)`. `MetaSave.decode` moves a pre-M34 `ownedSkins` and `equippedSkins` into them. Content validation: one Disciple per Sect with the Sect's id and sprite, known Sects, positive prices, no starting number at or below zero. `Describe.cultivatorStats` writes the stat line. `CultivatorTests` covers all of it.
- **App:** `CultivatorSelectView.swift` holds Cultivator Select, shown in the Sect details sheet after **Choose Cultivator**. A Random Sect pick shows its seeded Cultivator and begins with **Begin Run as …**. The Wardrobe and its Home button are removed until per-Cultivator Skins exist. In a Run, the Cultivator's sprite and name show in the arena, the Round header, Help and the Run Summary.
- **Unchanged play:** the fixed-seed `--fingerprint --path all --style all --runs 10 --seed 1` report matches the pre-M34 one line for line. Checked in the iOS Simulator on an iPhone 15 Pro Max: an old save continued as the Sword Disciple, the equipped Skin became the preselected Cultivator, buying the Flying-Sword Prodigy (96 to 16 Insight), and a Run as her (header, arena).

### M35 as built

Built on 2026-11-30.

- **Content:** a Cultivator may have an `innate`: a name, one sentence of `text`, and Boon-style `modifiers`. It stays optional until M36 gives every Cultivator one.
- **New modifier kinds** (usable by Boons too): `elementPower` (`element`, `amount` percent), `hitStatus` (`amount` percent chance, `status`, `stacks`, optionally only for one `element` or `type`), and `openingStatus` (`status`, `amount` stacks). Validation checks each one's fields.
- **Rules in `GameCore`:** `RunModifiers` takes the Innate after the Sect and Boons. Element power adds to an Item's power like the Sect's Type boost, and is not halved when countered. A chance on hit is rolled on the battle's seeded generator once for each enemy an Item hits for damage (echoes and `damageAll` included), and what it does is credited to that Item. **Opening Statuses go on the front enemy only**, like an Item's Status (provisional: GDD 14y said "the enemy"). They are credited to no Item. A Cultivator can't start with armor, because armor is not a Cultivator Status; an opening shield uses the existing `startShield` kind. `InnateTests` covers each kind, seeding, filters and validation.
- **Simulator:** `--cultivator ID` plays one Cultivator on their Sect. `--cultivator all` prints the win-rate table with a row per Cultivator of the `--path` Sects. Without it, each Sect plays its Disciple, so earlier reports are unchanged.
- **App:** each Cultivator Select card shows the Innate's name and text under the stat line.
- **Unchanged play:** no content has an Innate yet, and the fingerprint matches the pre-M34 one.

### M36 as built

Built on 2026-11-30, from the draft in `docs/m36-cultivators-draft.md` after the developer's answers: numbers left to the Simulator, Opening Statuses on the front enemy only, and an AutoPlayer that plays to the Innate.

- **Content:** every Cultivator in `Content/cultivators.json` has an Innate, and content validation now requires one. Disciples have no stat differences, also checked by validation.
- **Attuned Play Style** (`PlayStyle.attuned`, `AutoPlayer.innateBoosts`): Expert with `innateGainFactor` 1.5 on buys the Innate boosts. It joins `--style all`.
- **Simulator:** with `--cultivator all` the flags check each Disciple against 40 to 60%, the Disciples against each other (10 points), and each bought Cultivator against their Disciple (0 to +20). Fixed in passing: `--cultivator ID --style all` played the Disciple.
- **No Sect bonus changed:** every Disciple already landed inside 40 to 60%.

**The 16 Cultivators** (all numbers **(tune)**):

| Cultivator | Stat differences | Innate |
|---|---|---|
| Sword Disciple | none | Sword Heart Seed: Weapons fire 5% faster |
| Wandering Swordswoman | Spirit Stones +3, Qi +1, health +10 | Rain-Walker: Water Items +30% power |
| Blind Sword Elder | Qi +2 | Unseen Strike: each Weapon hit, 20% chance of 2 weaken |
| Flying-Sword Prodigy | Defense −3, Spirit Stones +2 | First Glint: front enemy starts stunned 1.5 s |
| Alchemy Disciple | none | Pill Sense: Pills +5% power |
| Old Pill-Refiner | health +20, Spirit Stones −2 | Cauldron Patience: Pills fire 10% faster |
| Herb-Gatherer | income +1 | Bitter Root: each Wood hit, 30% chance of 2 poison |
| Furnace Apprentice | Qi +1 | Flame Wisps: front enemy starts with 5 burn |
| Mage Disciple | none | Scroll Sense: Scrolls +5% power |
| Young Scholar | free rerolls +1 | Annotated Margins: Scrolls +15% power |
| Thunder Sage | Qi +2, Defense −3 | Storm Fan: Lightning Items +25% power |
| Moon Priestess | Defense +3 | Moon Tide: front enemy starts with 6 chill |
| Formation Disciple | none | Flag Sense: Flags +5% power |
| Array Master | Spirit Stones +2 | Weak Spot: front enemy starts with 4 weaken |
| Talisman Monk | Defense +3, Qi −2 | Prayer Wall: every battle starts with 15 shield |
| Jade-Disc Girl | Storage Ring +1 | Rune Stones: Earth Items +30% power |

**Balance (Simulator, 100 Runs per Cultivator and Play Style, seed 1, 7 Play Styles):**

| Sect | Disciple | Bought Cultivators (points above the Disciple) |
|---|---|---|
| Sword | 48.1 | Swordswoman 56.0 (+7.9), Blind Elder 54.6 (+6.5), Prodigy 58.3 (+10.2) |
| Alchemy | 50.4 | Pill-Refiner 61.6 (+11.2), Herb-Gatherer 52.6 (+2.2), Furnace Apprentice 55.4 (+5.0) |
| Mage | 54.7 | Scholar 56.1 (+1.4), Thunder Sage 57.1 (+2.4), Moon Priestess 56.0 (+1.3) |
| Formation | 52.3 | Array Master 55.9 (+3.6), Talisman Monk 58.9 (+6.6), Jade-Disc Girl 54.9 (+2.6) |

- The Disciples are inside 40 to 60% and **6.6 points** apart. Every bought Cultivator is 1 to 11 points above their Disciple. An average over 700 Runs moves by about 2 points between seeds, so the three Mage Cultivators at +1 to +2 are level with their Disciple within noise.
- **New player:** the Sword Disciple with starting Items only (Expert, 200 Runs) wins **36%**, above the "about 25%" bound (24% when last measured, in 14l, before later Item and Innate changes).
- **Attuned against Expert:** within about 6 points either way for every Cultivator, from the Sword Disciple (77 against 71) to the Formation Disciple (64 against 69). It does little for the Element Cultivators, because few Items of their Element reach their Sect's shop.

### M37 concept art (for sign-off)

Made on 2026-11-30. `tools/overhaul_concepts.py` draws seven subjects once as shapes (the Sword Disciple; the Rusty Jian, Fire Pill, Fireball Scroll and Command Flag; the Fang Wolf; the Jade Serpent Matriarch) and renders each in five candidate styles beside the game's current drawing: **A** pixel 64 redrawn natively in the shared palette, **B** pixel 128 with dithered shading, **C** soft cel, **D** flat vector, **E** ink-wash, and **F** bold pixel. Output is in `docs/concept-art/m37/`: one PNG per subject and style, `overview.png`, `bold-in-play.png` and `index.html`.
- **F, bold pixel** (added at the developer's request on 2026-11-30): takes its style-level direction from the mobile game Overgeared Hero, which the developer gave as the baseline for inspiration. That means chunky low-resolution pixels, a thick black outline, saturated colors with hard highlights and shadows, Items that fill their cells, and big slash and damage-number effects. No characters or assets are copied. The dao theme stays: Backpack cells are tinted by Tier (jade, blue, purple, gold) with a cloud curl in one corner, a shop offer sits on a talisman tag, and Spirit Stones are a jade gem. `bold-in-play.png` shows it in an arena, a Backpack and a shop offer at its real pixel size. **G** and **H** are the same style at 2x and 3x the resolution (added 2026-12-01). The outline and the highlight and shadow bands grow with it, so it stays as bold, and the small details (blush, rust spots) appear. Nothing goes into the game. Not picked; **5. Lantern pixel** was signed off instead (see below).
- **Narrowed on 2026-12-01** at the developer's request. The chart now shows only the current art, Pixel 128 and Bold pixel, plus four combinations of them:
  1. **Now + Bold:** the current drawings, saturated, with a hard highlight and shadow and a thicker black outline.
  2. **Now + 128:** the current drawings remastered at 2x with Pixel 128's dithered shadow.
  3. **128 + Bold:** new drawings on Pixel 128's grid with the bold treatment.
  4. **All three:** the current drawings at 2x with the bold treatment and the dithered shadow.
  - Combinations 1, 2 and 4 keep today's drawings, so the overhaul would only redraw the treatment. Pixel 128, Bold pixel and 3 redraw everything.
- **Pixel 128 became Pixel 256** (developer's request, 2026-12-01): 256 pixels to the art box, so the chart's cells grew to 320 pixels. The mixes follow: **Now + 256** remasters today's drawings at 4x (2x where that is the most that fits). It enlarges them with Scale2x, a pixel-art upscaler that smooths stair-step edges into finer diagonals and curves, then shades every color area with a highlight and a dithered shadow (a plain 4x enlargement looked the same as Now). `bold-all-three.png` (developer's request, 2026-12-01) applies All three to the bold designs instead of today's: the Bold pixel drawing at 40 pixels to the frame, enlarged with Scale2x and shaded per area at 4x (128 art) and 8x (256 art), beside the bold treatment drawn natively at 256. `bold-variants.png` (developer's request, 2026-12-01) draws five mixes of Bold pixel with the current look from the same shapes: **a** Bold in the game's shared palette; **b** Bold at the game's sprite size (64-pixel art); **c** the game's palette and soft shading at its size with a thick black outline; **d** soft bold (a little chunkier than the game, colors pushed a little, the game's navy outline); **e** chunky game (Bold's grid with the game's palette, soft shading and navy outline); and **f** (added the same day) variant b drawn with today's proportions: shapes redrawn after the current art (`TODAY` in the tool), with a big head, a bob and closed eyes, a boxy wolf facing right, the Boss coiled in a ring, an upright jian, a hanging scroll and a square flag, and **256 + Bold** draws the bold treatment on the 256 grid. A bug that drew the old "128 + Bold" column as plain Bold pixel is fixed.
- **5. Lantern pixel** (developer's request, 2026-12-01): a second take on Overgeared Hero, from three references the developer gave: the thumbnail of a YouTube trailer (it would not play without a sign-in), a battle screenshot and the character collection screen. **Characters** are full-color, expressive pixel art: faces that show a mood, hair in strands, flowing cloth, cel shading in two or three hard tones per color with purple-shifted shadows, and dark line art round and inside the figure. (A first pass drew every figure as a dark silhouette after one character in the battle screenshot. The developer pointed out that was one design, not the style.) **Items** are bright and hard-lit with a dark outline, filling their cells. The **UI** is chunky: a beveled purple slab for the arena, a black and dark-grey checkerboard Backpack in a pale border, rounded stat pills, and a spotlight on the featured character with the rest dimmed.
  - **Today's characters, more expressive** (the developer's direction, 2026-12-01): keep the feel of the current Cultivators (brown bob, rosy cheeks, soft colors, navy outline, one prop each) but give them the reference's expressiveness, detail and **body proportions**. A first pass kept today's chibi body; the developer found it too chibi and pointed to two reference characters, so the Disciples are now **about 4.5 heads tall**: a smaller head (about a quarter of the height) with big hair, a long torso, legs in trousers and boots in a wide stance, arms with elbows and small hands, and a long robe that splits at the waist and flares behind the legs. `tools/lantern_cultivators.py` hand-draws the four Sect Disciples at twice the detail (160 pixels to the frame). At the developer's request each has **their own pose and face** so they read as different people: the **Sword Disciple** lunges with the jian thrust up and the other arm swept back, a messy bob with a lock blown back, and a confident smile; the **Alchemy Disciple** balances on one leg with a hand on the hip and a gourd held up, a round face, a bun, a wink and a small smirk; the **Mage Disciple** stands still in a long robe to the floor, one hand on the staff and the other raised under a glowing talisman, with long straight hair and half-lidded eyes; the **Formation Disciple** plants their feet wide, grips the flag and points out an order, with short messy hair under the headband, low brows, a firm mouth and a bandage on the cheek. **Faces stay quiet**, as in the references (the developer's direction, 2026-12-01, after a pass with grins and a shout read as too expressive): small eyes with one highlight, a short mouth and a faint blush, so the pose and hair carry the personality. Each pose is a set of joint positions and a head tilt, and each has hair strands with a sheen band, sash ribbons that blow with the movement, and three hand-placed tones per color. `lantern-cast.png` puts each beside today's sprite.
  - **Items and enemies** (the developer's request, 2026-12-01, after approving the Disciples): `tools/lantern_art.py` hand-draws the other M37 subjects in the same style, each keeping today's design. The **Rusty Jian** is an upright steel jian spotted with rust, with a bronze guard, a wrapped grip and a red tassel. The **Fire Pill** is a glossy red Pill with a flame swirl and a faint glow. The **Fireball Scroll** is a hanging scroll with gold-capped rods, a fire glyph between ink lines and a red seal tag. The **Command Flag** is a rippling red banner with a gold emblem. The **Fang Wolf** crouches facing left, with raised hackles, a bushy tail and bared fangs. The **Jade Serpent** keeps today's coil, now three rings of jade scales, and rears up in a hood and a jade-and-gold crown. **Items are drawn at today's Item resolution** (64 pixels to a Backpack cell), so in play an Item has less detail than a character, as in the reference's battle screen. The Wolf uses the characters' 160-pixel frame, and the Boss a 240-pixel frame (1.5 times, as in the game).
  - **Enemy design options** (the developer's request, 2026-12-01, with no fight scene at this stage): `tools/lantern_enemies.py` draws three new designs for each enemy, and `lantern-enemies.png` shows them beside the current Lantern version. **Fang Wolf:** A. Spirit Wolf (lean and pale, prowling, jade spirit wisps along the back and tail, a jade eye); B. Dire Wolf (heavy and dark, a shaggy mane, head low in a snarl, a scarred red eye, claws); C. Howling Wolf (sitting back with head thrown up to howl, a pale ruff, tail curled). **Jade Serpent:** A. Coiled Matriarch (one tapering body coiled twice, rearing in an S, belly plates and jade spines, hood and crown); B. Serpent Empress (a crowned serpent woman in jade robes holding a jade pearl, on a coiled serpent tail); C. Jade Dragon-Serpent (long and airborne over clouds, spines, whiskers and horns). Bodies, necks and tails are tubes along smooth curves (`tube`). **Picked on 2026-12-02:** the current Lantern Fang Wolf and A, the Coiled Matriarch, with cleaner drawings and no visible breaks. The wolf's legs, tail, and body with head are each one merged shape with a single outline round the outside (`group`), with rounded knees and near legs that tuck into the body with no edge. The Matriarch is one continuous body (`body_tube`) painted from the tail tip to the head, so the back of the coil, the front loop over it and the rising neck have no seams. Its belly band slides round with the curve, and its spines run only along the neck. The Coiled Matriarch is now the Lantern Jade Serpent on every sheet and mock.
  - **Sheets and mocks:** `lantern.png` compares Now, Bold pixel and Lantern pixel for all seven subjects, and the "5. Lantern pixel" column of `overview.png` uses the same drawings. `lantern-in-play.png` is the Round screen: the Sword Disciple lunging at a Fang Wolf on the purple slab, health and stat pills, a checkerboard Backpack holding the Items at 1x, and three shop offers, one Sealed. `lantern-select.png` is Cultivator Select with the Sword Disciple in a stepped spotlight, the others dimmed (other Sects' Disciples stand in for the Sword Cultivators, which are not drawn yet), a locked Cultivator as a silhouette with its 80 Insight price, the Innate on a pill and a chunky Begin Run button. An earlier automatic shader for this style was replaced by the hand-drawn art.
  - Nothing is copied from that game. It is a candidate in the same pick.


### M37 sign-off

Signed off by the developer on 2026-12-02.

- **Style:** **5. Lantern pixel** for characters, Items and enemies. The UI (arena slab, Backpack checkerboard, stat pills, the Cultivator Select spotlight) is **not** decided here: it is a later milestone, and the M38 batches leave the screens as they are.
- **Resolution:** characters on a 160-pixel frame, Bosses on a 240-pixel frame, Items at 64 pixels to a Backpack cell (today: 80, 120 and 32). The app sizes each sprite from its own frame size, so old and Lantern sheets can be in the game together while the batches land. **On screen, sprites stay today's size** (Bosses 1.5 times); the extra pixels are detail.
- **Old and new art together:** fine during M38 and later, as when ADR 0007 landed. A Lantern sheet **replaces** the old sheet at the same path; the 16-pixel data sprite stays the fallback.
- **Designs:** every subject keeps today's design with the Lantern treatment, and Cultivators get the Lantern proportions (about 4.5 heads). The developer flags any subject to redesign.
- **Poses:** Cultivators and Bosses get hand-drawn `idle`, `attack`, `slain` and `victory`, 4 frames each. `hit` (a recoil) and `afflicted` (a slump with a tint) are built from `idle`, and `idle_shop` is `idle`. Regular enemies get a hand-drawn `idle`, and the other Poses from Body Type transforms.
- **Approval:** each batch first shows the developer a contact sheet in `docs/concept-art/m38/`, then goes into the game.
- **Skins:** per-Cultivator Skins wait until all 16 Cultivators are redrawn, so no Skin is drawn twice.

**Batches** (one PR each):

1. **M38a:** the four Disciples, the Rusty Jian, Fire Pill, Fireball Scroll and Command Flag, the Fang Wolf and the Jade Serpent (the Coiled Matriarch), plus the resolution change. The Sword Disciple's and Formation Disciple's approved poses become their `attack`, with a calmer new `idle`. The Mage Disciple's and Alchemy Disciple's approved poses stay their `idle`, with a new `attack`. The Fang Wolf and Jade Serpent get the full hand-drawn Poses.
   - **Pose contact sheet** (2026-12-02, **approved by the developer the same day**): `tools/lantern_poses.py` turns each M37 drawing into a rig (joint positions, a head tilt, props that follow the hand) and draws every Pose. Output in `docs/concept-art/m38/`: `poses-key.png` (all six subjects, all six Poses), one `poses-<id>.png` per subject (all 4 frames, 2x) and `poses.gif` (the loops at the game's 6 frames a second). **One change from the plan:** the Formation Disciple's approved pose points *away* from the enemy, so it stays `idle`, and `attack` is a new lunge that thrusts the flag at the enemy with an array ring at its tip.
   - **As built (2026-12-02):** `tools/make_sheets.py` takes the six subjects from `tools/lantern_poses.py`. The four Disciples and the Fang Wolf are on a 160-pixel frame (128 art), and the Jade Serpent Matriarch on a 240-pixel frame (192 art). `idle_shop` is `idle`, and the enemies are mirrored into the sheet so the data faces right. `itemCell` is **64**. The four Lantern Items are lantern_art's drawings redrawn as shapes at 0.8 scale, because they ran past their cell on the 80-pixel concept canvas. Every other Item and effect is its 32-pixel sheet doubled with hard pixel edges, so it looks as before. Content validation accepts art at 64 or 128 (Bosses 96 or 192), always 4/5 of the frame (ADR 0011). Only those six character sheets changed. Checked in the iOS Simulator on an iPhone 15 Pro Max: Sect Select, Cultivator Select, the Sect details Example Backpack (the Lantern Rusty Jian) and a battle as the Sword Disciple. Each shows at the same size as the old art.
2. **Later batches:** one Sect at a time, Sword first: its three bought Cultivators and its Items. Enemies come in their own batches, one per Region.
3. **M38b, the Sword Sect** (contact sheet 2026-12-02, **approved by the developer the same day** after a fix to the Blind Sword Elder's attack arm): `tools/lantern_sword.py` draws the three bought Sword Cultivators with every Pose, on the M38a rigs, and the Sword Sect's 14 other Items. Output in `docs/concept-art/m38/`: `sword-poses-key.png`, one `sword-poses-<id>.png` per Cultivator, `sword-poses.gif` and `sword-items.png` (each Item beside today's, at 64 pixels to a cell).
   - **Wandering Swordswoman:** idle tips her straw hat with the jian held low; attack is a lunge whose slash leaves a water arc (her Innate is Water); slain kneels with the hat fallen on the ground; victory waves the hat overhead.
   - **Blind Sword Elder:** a grey robe to the floor. Idle rests both hands on his cane. Attack draws the blade hidden in the cane in one slash, with the cane as the sheath. Slain kneels with the cane dropped. Victory strokes his beard among sparkles.
   - **Flying-Sword Prodigy:** her jian floats beside her, glowing. Idle holds a sword seal. Attack points and the jian flies out with speed lines. Slain sits with the jian stuck point-down in the ground. Victory leaps with both arms up and the jian upright beside her.
   - **Items** keep today's designs: Flying Dagger, Heavy Broadsword, Iron Spear, Twin Hooks (an L), Thunder Saber, Flame Edge, Jade-Guard Blade, Ghost Needle, Bamboo Staff, Sword Scripture, Hundred Cuts Manual, Sword Intent Scroll, Paralysis Needle and Glacier Spear.
   - **Attack frames keep the shoulder on the body:** each frame moves the hand and half the elbow (`reach`), not the whole arm. The first pass moved the shoulder too, which the developer caught on the Elder. The Sword and Formation Disciples had the same slide and were fixed in M38a.
   - **As built (2026-12-02):** `tools/make_sheets.py` also takes `tools/lantern_sword.py`. Only the three Cultivators' sheets and the 14 Item sheets changed. The Twin Hooks' empty top-right cell stays fully transparent.
4. **M38c, the Alchemy Sect** (contact sheet 2026-12-02, **approved by the developer the same day**): `tools/lantern_alchemy.py` draws the three bought Alchemy Cultivators with every Pose, on the M38a rigs, and the Alchemy Sect's 13 other Items. Output in `docs/concept-art/m38/`: `alchemy-poses-key.png`, one `alchemy-poses-<id>.png` per Cultivator, `alchemy-poses.gif` and `alchemy-items.png`.
   - **Old Pill-Refiner:** a gold robe to the floor, a white topknot and a long beard, eyes always closed. Idle holds his small green tripod cauldron as it steams. Attack tips the cauldron forward and pills fly out. Slain kneels with the cauldron on its side, spilling. Victory lifts the cauldron high among pills and sparkles.
   - **Herb-Gatherer:** a green robe, a pink flower in her hair and a woven herb basket on her back. Idle holds her sickle low. Attack is a lunging sickle slash with a green arc and scattered leaves (her Innate is Wood poison). Slain kneels with the basket fallen and herbs spilled. Victory hops with a bouquet raised.
   - **Furnace Apprentice:** spiky hair, a white headband, soot and no eyebrows, a maroon robe with a leather apron, a big palm fan and fire wisps. Idle fans, the fan swinging each frame. Attack swings the fan and blows fire at the enemy (his Innate opens with burn). Slain sits in a puff of smoke with the fan dropped. Victory waves the fan among dancing flames.
   - **Items** keep today's designs: Qi-Condensing Pill, Thunder Pellet, Iron Bone Pill (now a small bone-shaped capsule), Alchemy Furnace, Herb Basket, Venom Pill, Golden Core Pill, Cauldron Toad, Thousand Herbs Manual, Nine-Turn Elixir, Cinnabar Pill, Green Bamboo Viper and Nightshade Pill. The pills follow the Lantern Fire Pill: a glossy ball filling the cell with one mark of its own.
   - **As built (2026-12-02):** `tools/make_sheets.py` also takes `tools/lantern_alchemy.py`. Only the three Cultivators' sheets and the 13 Item sheets changed. Checked in the iOS Simulator on an iPhone 15 Pro Max: Alchemy's Cultivator Select and the Collection Log.
5. **M38d, the Mage Sect** (contact sheet 2026-12-02, **approved by the developer the same day**): `tools/lantern_mage.py` draws the three bought Mage Cultivators with every Pose, on the M38a rigs, and the Mage Sect's 13 other Items. Output in `docs/concept-art/m38/`: `mage-poses-key.png`, one `mage-poses-<id>.png` per Cultivator, `mage-poses.gif` and `mage-items.png`.
   - **Young Scholar:** a purple robe over white with a green sash, and a black scholar's cap with side wings. Idle holds his big hanging scroll open while paper talismans float near. Attack thrusts the scroll forward and the talismans fly at the enemy. Slain kneels with the scroll unrolled on the ground. Victory raises the scroll among swirling talismans.
   - **Thunder Sage:** a blue robe trimmed in gold, a gold crown on his topknot and a long beard. Idle holds his feather fan at his chest while lightning crackles at his raised hand. Attack sweeps the fan back and throws a bolt at the enemy (his Innate powers Lightning). Slain kneels in a wisp of smoke with the fan dropped. Victory raises fan and hand among sparks.
   - **Moon Priestess:** a white robe with pale blue bands, long silver hair and a gold crescent moon behind her head. Idle folds her hands while water orbs float around her. Attack sends a wave and the orbs at the enemy (her Innate opens with chill). Slain kneels with the crescent dimmed and the orbs spilled as puddles. Victory raises both arms with the crescent glowing and the orbs circling.
   - **Items** keep today's designs: Ice Lance Scroll, Spirit Ink Scroll, Echo Scroll, Arcane Focus, Mana Spring, Chain Lightning Scroll, Barrier Scroll, Meteor Scroll, Healing Sutra, Star Chart, Paper Crane, Thunderclap Bell and Frost Lotus. The 1x1 Scrolls follow the Lantern Fireball Scroll, and the 1x2 Scrolls the Lantern Sword Scripture.
   - **As built (2026-12-02):** `tools/make_sheets.py` also takes `tools/lantern_mage.py`. Only the three Cultivators' sheets and the 13 Item sheets changed. Checked in the iOS Simulator on an iPhone 15 Pro Max: Mage's Cultivator Select and the Collection Log.
6. **M38e, the Formation Sect** (contact sheet 2026-12-02, **approved by the developer the same day**): `tools/lantern_formation.py` draws the three bought Formation Cultivators with every Pose, on the M38a rigs, and the Formation Sect's 13 other Items. Output in `docs/concept-art/m38/`: `formation-poses-key.png`, one `formation-poses-<id>.png` per Cultivator, `formation-poses.gif` and `formation-items.png`.
   - **Array Master:** a green robe trimmed in gold and grey hair in a bun with a gold hairpin. Idle reads her compass as its needle swings, with three little pennants floating near. Attack thrusts the compass forward and the pennants fly to plant an array ring on the enemy (her Innate opens with weaken). Slain kneels with the compass and pennants on the ground. Victory raises the compass as the pennants circle her.
   - **Talisman Monk:** a brown robe under a red sash, a shaved head with a red mark on the brow, and prayer beads. Idle raises one hand in prayer while gold talismans float around him. Attack thrusts his palm and the talismans fly at the enemy. Slain kneels with the talismans fallen. Victory presses his palms together inside a glowing gold shield (his Innate opens with shield).
   - **Jade-Disc Girl:** a pink robe with a green sash and brown pigtails tied with green ribbons. Idle has the jade discs turning around her. Attack points and the discs spin at the enemy, kicking up dust (her Innate powers Earth). Slain kneels with the discs dropped. Victory raises both arms as the discs circle.
   - **Items** keep today's designs: War Banner, Ward Flag, Wind Pennant, Array Core, Bronze Gong, Healing Flag, Thunder Flag, Signal Fire Flag, Tiger Banner, Guardian Lion, Five Element Array, Mudslide Talisman and Earthshaker Gong. The square Flags follow the Lantern Command Flag.
   - **As built (2026-12-02):** `tools/make_sheets.py` also takes `tools/lantern_formation.py`. Only the three Cultivators' sheets and the 13 Item sheets changed. All 16 Cultivators and all 4 Sects' Items are now Lantern pixel. Checked in the iOS Simulator on an iPhone 15 Pro Max: Formation's Cultivator Select and the Collection Log.
7. **M38f, the Thunder Peak Foothills** (contact sheet 2026-12-02, **approved by the developer the same day**): `tools/lantern_region1.py` draws the first Region's enemies except the Fang Wolf (M38a), and its two Bosses. Output in `docs/concept-art/m38/`: `region1-poses-key.png`, one `region1-poses-<id>.png` per enemy and `region1-poses.gif`. No Items in this batch.
   - **Regular enemies** get a hand-drawn `idle` (4 frames of breathing) and their Body Type's transforms for the other Poses. Beasts (Wild Boar, Kui, Nian) lunge forward for `attack`, roll onto their backs in grey for `slain` and hop with sparkles for `victory`. The brute (Iron-Back Ape) leans into a heavier lunge and rolls onto its back. The figure (Outer Disciple) lunges and falls backward. `hit` and `afflicted` are shared, as for the Cultivators.
   - **Designs kept:** a brown Wild Boar with a bristled back, a red eye and a white tusk. Kui, a purple one-legged thunder ox with silver horns, a drum on its flank and a gold lightning tail. A grey Iron-Back Ape with iron plates down its back, a brown face, red eyes and knuckles on the ground. An Outer Disciple in a grey robe with a dark sash, brown hair and a sword, on the Cultivator rig. Nian, a red beast with a gold mane, a silver horn, white fangs and a gold-tufted tail.
   - **Limbs** (developer note, same day): each leg or arm is one jointed shape (thigh, knee, shin and hoof or paw) with a single outline, tucked into the body, so the segments read as one limb, as on the M38a Fang Wolf. Hind legs bend like a real beast's: the knee forward, the hock back, and the foot straight down from the hock. The Ape's knee bends forward. Near legs grow out of the body: they share its outline, with no line across the hip and no notch at the rump.
   - **Bosses** (240 frame) are drawn Pose by Pose. The Lesser Heavenly Tribulation is a grey storm cloud with glowing gold eyes and a gold bolt hanging below. The Greater is purple, wears a gold crown and throws blue lightning. Idle billows. Attack narrows the eyes, bares a jagged mouth and strikes a bolt down at the Cultivator. Slain closes the eyes and the cloud fades to grey as it drifts apart. Victory swells, grins and crackles with bolts on both sides.
   - **As built (2026-12-02):** `tools/make_sheets.py` also takes `tools/lantern_region1.py`. Only the seven Region 1 sheets changed: five enemies on the 160 frame and the two Tribulation Bosses on the 240 frame. In the iOS Simulator the Wild Boar's lunge cut its snout off at the frame edge, so a lunge now stops at the edge, and every frame of the batch was checked to stay inside its frame. Checked in the iOS Simulator on an iPhone 15 Pro Max: battles against the Wild Boar and Kui.
8. **M38g, the Jade Serpent Marsh** (contact sheet 2026-12-02, **approved by the developer the same day**): `tools/lantern_region2.py` draws the second Region's seven enemies and its Greater Boss, the Jade Serpent Empress. The Matriarch came in M38a. Output in `docs/concept-art/m38/`: `region2-poses-key.png`, one `region2-poses-<id>.png` per enemy and `region2-poses.gif`.
   - **Regular enemies** get a hand-drawn `idle` and their Body Type's transforms for the other Poses, as in M38f. Spirits (Spirit Wisp, Hungry Ghost, Weeping Ghost, Shui Gui) float and bob. They drift forward to attack, fade out grey as they sink when slain, and rise with pale blue sparkles on victory. Demons (Lesser Imp, Yaksha) lunge to attack, fall backward in grey when slain and hop with red sparkles on victory. The Fox Spirit is a beast, like the Wild Boar.
   - **Designs kept:** a pale blue Spirit Wisp with a white face band and motes circling it. A green Hungry Ghost with a huge toothy mouth and thin reaching arms. A red Lesser Imp with white horns, yellow eyes, dark bat wings and an arrow tail. A white Fox Spirit with pink ears and markings, a happy closed eye and a plume of a tail with a pink spirit flame at its tip. A white Weeping Ghost with purple eyes, sad brows and falling blue tears. A blue Yaksha with gold horns, yellow eyes, tusks, dark wings and a red waist cloth; it now carries a studded iron club. A dark blue Shui Gui with long wet green hair, pale eyes and a lotus on a lily pad, standing in rippling water.
   - **Jade Serpent Empress** (240 frame) is the Matriarch's rig in blue, with a gold-lined hood, gold spines and the crown. Her scales shine with glints that move from frame to frame ("Her scales have learned to shine"). Her Poses follow the Matriarch's.
   - The Empress's shared `afflicted` slump reaches the bottom edge of its frame by one pixel in one frame, as the M38a Matriarch's already does.
   - **As built (2026-12-02):** `tools/make_sheets.py` also takes `tools/lantern_region2.py`. Only the eight Region 2 sheets changed: seven enemies on the 160 frame and the Empress on the 240 frame. Checked in the iOS Simulator on an iPhone 15 Pro Max: battles against the Yaksha and the Shui Gui.
9. **M38h, the Mirror Palace** (contact sheet 2026-12-02, **approved by the developer the same day**): `tools/lantern_region3.py` draws the third Region's ten enemies and its two Bosses, the Mirror Sovereign and the Mirror Sovereign Ascendant. Output in `docs/concept-art/m38/`: `region3-poses-key.png`, one `region3-poses-<id>.png` per enemy and `region3-poses.gif`.
   - **Regular enemies** get a hand-drawn `idle` and their Body Type's transforms for the other Poses, as in M38f and M38g. The Rival Disciples (Inner Disciple, Core Disciple, Demonic Cultivator), the Terracotta Soldier and the Jiangshi are figures, drawn on the Cultivator rig: they lunge to attack and fall backward in grey. The Jiangshi hops in place with its arms held out stiff, and its victory is the same hop with sparkles. The Stone Golem and Bronze Sentinel are brutes: they swing like the Iron-Back Ape, but when slain they tip over backward about the back heel and land on their backs, instead of turning upside down (developer's note on the first sheet). The same change reaches the M38f Iron-Back Ape, already in the game: it walks on all fours, so it rears up and tips on over until its iron back is on the ground, at 155 degrees. Its game sheet is regenerated in this batch; nothing else in `Content` changed. The fall angles are a parameter of the shared brute transforms in `tools/lantern_region1.py`. The Blood Demon and Rakshasa are demons, like the Yaksha. The Taotie is a beast; its front legs stand behind its head, so they never cover the teeth.
   - **Designs kept:** a Terracotta Soldier in lamellar clay armour with a side topknot and a spear. An Inner Disciple in white with a blue sash and a topknot, and a Core Disciple in white with a gold sash, a gold hair crown and a glowing sword. A Demonic Cultivator in purple with a red sash, messy dark hair, red eyes and red sparks off the sword. A Jiangshi in a blue robe with a gold sash, pale green skin, a black official's hat with a red knob and a yellow talisman down its face. A grey Stone Golem with cyan eyes, moss, cracks and a glowing rune, and a Bronze Sentinel with red eyes, gold rivets, spiral engravings and green patina. A red Blood Demon with gold horns, fangs, a spined back and claws that drip blood. A green Rakshasa with white horns, tusks, a black mane, small wings and a gold necklace. The Taotie, a gold beast that is mostly mouth, with curled horns, red eyes and spiral engravings.
   - **Mirror Sovereign** (240 frame): a floating gold hand mirror with blue glass that shows snowy peaks. A light glint sweeps across the glass while it floats. It tilts toward the Cultivator to attack, the glass flashes white and throws a beam of light that crosses in front of the mirror. Slain, the glass cracks, goes grey, and its lower half shatters out as the mirror tips over. On victory it rises in a pale glow with sparkles.
   - **Mirror Sovereign Ascendant** (240 frame): the same mirror in purple with a gold crown, and an angry face in pink glass. It shouts as it attacks, and laughs on victory.
   - **As built (2026-12-02):** `tools/make_sheets.py` also takes `tools/lantern_region3.py`. Only the twelve Region 3 sheets changed: ten enemies on the 160 frame and the two Mirror Bosses on the 240 frame. In the iOS Simulator the mirror's handle knob sat on its name label, since it floats rather than stands, so the handle is 16 pixels shorter and the art ends 21 pixels above the frame's bottom. Checked in the iOS Simulator on an iPhone 15 Pro Max: battles against a Stone Golem with a Taotie, the Mirror Sovereign and the Mirror Sovereign Ascendant.
10. **M38i, the alternate Regions** (contact sheet 2026-12-02, **approved by the developer the same day**): `tools/lantern_alternate.py` draws the last six subjects still in the old style. Each alternate Region has one enemy and one Boss of its own: Qing She and the Withering Bamboo Elder (Bamboo Sea), Bi Fang and the Molten Tortoise (Ember Wastes), and Xue Seng and the Bronze Colossus (Frost Peak Monastery). Output in `docs/concept-art/m38/`: `alternate-poses-key.png`, one `alternate-poses-<id>.png` per subject and `alternate-poses.gif`.
   - **Qing She** is drawn on the Coiled Matriarch's serpent rig at seven tenths of the size, in light green with no hood or crown, so each of her Poses is the Matriarch's: sway and flick the tongue, strike with the jaw open, lie flat in grey, rear up with sparkles.
   - **Bi Fang** is a red crane on one yellow leg, as the name says (today's sprite has two), with a yellow beak, blue-flecked wings, a crest of flame and a burning tail. It charges like a beast, tips over backward when slain like the brutes (a flipped bird read badly), and hops with ember sparks on victory.
   - **Xue Seng** is a figure on the Cultivator rig: pale blue robe, blue sash, prayer beads, a bald head with frost on top, long white brows and a beard hung with icicles, and a ringed monk's staff with an ice crystal. Snowflakes drift round him.
   - **Withering Bamboo Elder** (240 frame): a stooped old sage in a long green robe, with white hair, a bun with a bamboo pin, a beard to his waist and a bamboo staff going yellow with rot. His chest is a rotten hollow with a green glow, rot stains spread down the robe, and dead bamboo leaves fall round him. He attacks by leaning the staff toward the Cultivator and puffing out a cloud of rot, his eyes glowing green. Slain, he crumples into a heap with his head bowed and his staff on the ground. On victory he lifts the staff in a green glow.
   - **Molten Tortoise** (240 frame): a red-brown tortoise whose shell is a volcano of dark rock, with glowing lava cracks, a lava crater and smoke rising. It attacks by erupting and throwing a lava bomb at the Cultivator. Slain, the lava cools and goes dark, its head drops to the ground and the shell turns grey. On victory it erupts with ember sparks.
   - **Bronze Colossus** (240 frame): a temple-gate guardian in bronze with dark red lacquered limbs, a green tiled roof for a hat, glowing yellow eyes, a lion face with a gold door ring on its chest, rivets and green patina. It attacks by raising a fist and slamming it down, with a shockwave and stun stars. Slain, it cracks, goes grey and tips over onto its back like the other brutes. On victory it raises both fists.
   - `topple` (the brutes' backward fall in `tools/lantern_region1.py`) now keeps a tall subject whole partway over, lifting it a little off the ground instead of cutting off its top. The sheets already in the game are unchanged.
   - **As built (2026-12-02):** `tools/make_sheets.py` also takes `tools/lantern_alternate.py`. Only the six alternate-Region sheets changed: three enemies on the 160 frame and three Bosses on the 240 frame. Every character is now on the Lantern frame, and `SheetTests` checks that none is left on the old one. Checked in the iOS Simulator on an iPhone 15 Pro Max: battles against the Withering Bamboo Elder, the Molten Tortoise and the Bronze Colossus.
11. **M38j, the Sword Sect's Skins** (contact sheet 2026-12-02, **approved by the developer the same day**): `tools/lantern_skins.py` draws one Skin for each Sword Cultivator on that Cultivator's own rig, so the face and every Pose stay theirs. A Skin sets the colors and hooks the rig reads while its frames are drawn (robe colors, hair ties, the hat, the jian's tassel, a hair ornament); each Cultivator's own sheet is unchanged. Output in `docs/concept-art/m38/`: `skins-sword-key.png` (each Cultivator above their Skin), one `skins-sword-<id>.png` per Skin and `skins-sword.gif`.
   - **Maple Duelist** (Sword Disciple): a maple-red robe with a gold hem, a dark sash, grey trousers, a gold tassel and a maple-leaf clip in the hair.
   - **Night Rain Wanderer** (Wandering Swordswoman): an indigo robe with a violet panel, a black lacquered hat with gauze curtains at the sides and back, a silver hair tie and a violet tassel. The curtains are left off the hat when it falls in `slain`.
   - **Ink-Wash Elder** (Blind Sword Elder): an ink-black robe with a white hem and a red sash, a red blindfold, a red pin through the topknot and a black cane with silver bands.
   - **Jade Lotus Prodigy** (Flying-Sword Prodigy): a pale robe with jade trim, pink ribbons, a lotus on her bun, and a jade glow and a pink tassel on her flying jian.
   - **As built (2026-12-02):**
     - **Content:** `Content/skins.json` holds each Skin's id, its Cultivator, name, flavor, sheet and price (60 Insight, tune). `make_sheets.py` writes the four `skin_sword_*` sheets from `tools/lantern_skins.py`; no other sheet changed.
     - **Rules in `GameCore`:** `SkinDefinition`, `ContentLibrary.skins`, `skin(_:)` and `skins(cultivator:)`. `MetaProgress` has `skinsOwned` and `skinsEquipped` (Cultivator id to Skin id), both optional, so older `meta.json` files load with no schema bump. They are named apart from the pre-M34 `ownedSkins` and `equippedSkins`, which still convert to Cultivators. It also has `buy(skin:)`, `equip(skin:)`, `unequipSkin(cultivator:)`, `activeSkin(cultivator:)` and `sprite(_:)`. A Skin bought for an owned Cultivator is equipped at once; one bought for a Cultivator not owned yet is equipped when that Cultivator is bought. An equipped Skin that is not owned, or belongs to someone else, falls back to the Cultivator's own look. Content validation: unique ids, a real Cultivator, a positive price, and a sheet of its own; the sheet index checks each Skin has every Cultivator Pose. `SkinTests` covers all of it.
     - **App:** the **Wardrobe** button is back on the main menu under Collection Log, shown once any Skin exists. The Wardrobe lists Skins by Sect with Buy, Equip, Equipped, or "Equips once … joins you". The Cultivator's details after Cultivator Select have a **Look** row: their own look and each owned Skin, plus how many more are in the Wardrobe. *(Replaced on 2026-12-02 by a **Skins** tab, decided with the developer: the tabs are Info, Stats and Skins, and the sheet still opens on Info. The tab lists the Cultivator's default look and each of their Skins as cards with sprite, name and flavor. An owned card is equipped with Equip; a Skin not owned is bought right there for its Insight price. The large sprite at the top shows the equipped look at once. A Cultivator with no Skins still gets the tab, showing their default look alone. The Wardrobe stays for browsing every Sect's Skins.)* The equipped Skin shows everywhere the Cultivator does: Sect Select, Cultivator Select, the details, the arena and the Region Map.
     - **Checked in the iOS Simulator on an iPhone 15 Pro Max:** buying the Maple Duelist (300 to 240 Insight, equipped at once) and the Night Rain Wanderer before owning the Swordswoman (waiting). Buying the Swordswoman (to 100), who joined in Night Rain. Switching the Disciple's Look both ways, and the Maple Duelist in a battle against the Fang Wolf.
12. **M38k, M38l and M38m, the Alchemy, Mage and Formation Skins** (contact sheets 2026-12-02, approved by the developer the same day): `tools/lantern_skins.py` draws one Skin for each of the other twelve Cultivators, the same way as M38j: a new outfit on their own rig, through the robe colors and a hair ornament. Output in `docs/concept-art/m38/`: `skins-<sect>-key.png` (each Cultivator above their Skin), one `skins-<sect>-<id>.png` per Skin and `skins-<sect>.gif`, for `alchemy`, `mage` and `formation`.
   - **Alchemy:** **Peach Blossom Brewer** (Alchemy Disciple): a pink robe with a white hem and a plum sash, and peach blossoms in her bun. **Cinnabar Refiner** (Old Pill-Refiner): a vermilion robe with a gold hem and a black sash, and a gold crown with a red jewel on his topknot. **Autumn Forager** (Herb-Gatherer): a rust-orange robe, a dark red sash, brown trousers, and red berries with an autumn leaf in place of her flower. **Ash-Black Apprentice** (Furnace Apprentice): a charcoal robe with an orange hem and sash, and brass goggles pushed up on his hair.
   - **Mage:** **Starlit Mage** (Mage Disciple): a midnight-blue robe with a silver hem and sash, and stars on her hat. **Imperial Examiner** (Young Scholar): a crimson robe with a gold hem and sash, and a red knob on his cap. **Storm-Cloud Sage** (Thunder Sage): a storm-grey robe with a yellow hem and a violet sash, and a lightning-bolt pin in his crown. **Eclipse Priestess** (Moon Priestess): a dark violet-black robe with lilac bands, and a red jewel in place of her blue one.
   - **Formation:** **Iron Banner Disciple** (Formation Disciple): a steel-blue robe with a dark hem and sash, and a steel plate on the headband. **Moonlit Array Master** (Array Master): an indigo robe with a silver hem and sash, and a silver hairpin with a blue bead. **Saffron Monk** (Talisman Monk): a saffron robe with a red hem and a dark red sash, and a gold earring. **Spring Willow Girl** (Jade-Disc Girl): a pale teal robe with a pink sash, and pink ribbons in place of her green ones.
   - Each Skin touches its frame's edge only where its Cultivator's own look already does.
   - **As built (2026-12-02):** the developer approved doing the three Sects together, so M38k, M38l and M38m went in as one change. `Content/skins.json` now has all 16 Skins, one per Cultivator, at 60 Insight (tune). `make_sheets.py` writes the twelve new `skin_alchemy_*`, `skin_mage_*` and `skin_formation_*` sheets; no other sheet changed. No code change was needed: the M38j rules, Wardrobe and Look row take the new Skins as they are. `SkinTests` now checks every Cultivator has exactly one Skin.
     - **Checked in the iOS Simulator on an iPhone 15 Pro Max:** the Wardrobe lists all four Sects. Buying the Eclipse Priestess and the Saffron Monk (500 to 380 Insight). Cultivator Select and the details showed the Moon Priestess in Eclipse, and she fought the Outer Disciple in it.
13. **M38n, the Satchel Scholar** (decided with the developer on 2026-12-02): a **fifth Mage Cultivator**, the only Sect with five. Drawn from a photo the developer gave, in the Lantern style on the Cultivator rig, by `tools/lantern_satchel_scholar.py`: short dark hair with curtain bangs and eyebrows, clear six-sided glasses, a gold earring, a sage-green short robe over a white collar, maroon trousers and green shoes with white stripes. A tan satchel on a brown strap has a snail patch, a red mushroom patch, a cream charm and Scrolls poking out, with a snail familiar riding on it, and glowing mushroom spores float near. To attack, the Scholar pulls a Scroll out of the satchel and throws it open. Output in `docs/concept-art/satchel-scholar/`.
   - **Content:** `mage_satchel_scholar`, 80 Insight like the other bought Cultivators, **no stat differences** (the developer's choice). Innate **Deep Satchel:** "Every Run starts with the 4 cells above the starting block unlocked" (row 1, columns 1 to 4), so the Mage Run starts on a 4 by 4 block. The free cells **do not raise the price** of the next bought cell, which still costs 4 Spirit Stones.
   - **No Skin yet** (the developer's choice): the Satchel Scholar is the one Cultivator without a Skin, and `SkinTests` allows that for this Cultivator only. Their Skin comes later. (From M39, 14z, no Skin count is required of any Cultivator.)
   - **Rules in `GameCore`:** a new Innate modifier kind, `startCells`, with a list of `cells`. `ContentLibrary.forCultivator` adds them to the Run's starting cells, so a Run, a save and the Stats tab all see them, and `startingStats` no longer counts them as cells to buy. Content validation: the cells must be buyable cells, and only an Innate may use the kind (a Boon acts after the Run has begun). `InnateTests` covers the start, the price and the validation; `CultivatorTests` expects 5 Mage Cultivators.
   - **Simulator** (`--cultivator all --path mage --style all --runs 100`, seed 1, 2026-12-02): the Satchel Scholar averages **68.7%** against the Mage Disciple's 54.7%, so **+14 points**, inside the 0 to 20 band for bought Cultivators. It is the strongest Mage Cultivator (the others are 56.0 to 57.1%), and Tempo gains the most (77% against 49%). The Simulator flags that the Mage averages are 14 points apart, over section 15's 10. Kept as built with no stat differences, as the developer chose.
   - **Checked in the iOS Simulator on an iPhone 15 Pro Max:** five Mage cards on Cultivator Select, buying the Satchel Scholar (380 to 300 Insight), the Stats tab (Start: 16 cells, Buy: +16), a Run starting on the 4 by 4 block with the first cell at 4 Spirit Stones, and a battle against the Spirit Wisp.
14. **M38o, the shared Items** (contact sheet 2026-12-10, **approved by the developer the same day**): `tools/lantern_shared.py` draws the 12 base Items no Sect owns, the last Items still drawn as the old 32-pixel sprite doubled. Output: `docs/concept-art/m38/shared-items.png` (each Item beside today's, at 64 pixels to a cell).
   - **Items** keep today's designs and footprints: Wind Slash Talisman (a yellow paper talisman with gold ends, a red wind glyph and wind slashes), Jade Pendant (a round jade in a gold rim on a gold cord), Minor Healing Pill, Iron Skin Pill (a brown Pill in a riveted iron band), Qi Gourd (with a blue cloth at the waist and a wisp of qi), Turtle Shell (seen from above, jade scutes like the Black Tortoise Shell), Whetstone (a wet grey stone in a wooden holder), Lucky Coin, Vine Charm (from a pink bud down to a gold ring with a pink gem), Fire Crow and Thunder Hawk (birds in flight, a flame crest and burning tail, a lightning crest), and Spirit Fox (trotting, a bushy cream-tipped tail and jade wisps).
   - **Two small changes**, approved with the sheet: the Lucky Coin's hole is square, like a cash coin and the Jade Fortune Charm it evolves into, and the Minor Healing Pill carries a small white cross, the Greater Healing Pill's mark.
   - **As built (2026-12-10):** `tools/make_sheets.py` also takes `tools/lantern_shared.py`, using the M47 redraw at 64 that clears pixels outside the footprint (`tools/lantern_evolved.py`). Only the 12 Item sheets changed. Every Item is now Lantern pixel; only the effect, status, badge and Seal sprites are still the old drawing doubled.
   - **Checked in the iOS Simulator on an iPhone 15 Pro Max:** the Collection Log shows the Wind Slash Talisman, Jade Pendant, Minor Healing Pill, Iron Skin Pill, Qi Gourd, Whetstone and Fire Crow in Lantern pixel at the old size. The other five were locked in that save.

## 14z. M39 to M45 decisions: Rivals, battle features, Seals, music, the rebalance and the Simulator on Windows

Decided with the developer on 2026-12-03. These supersede the parts of sections 2, 8, 10, 14l, 14y and 15 they contradict. Numbers are **(tune)**. One PR per milestone, in this order, after M38n is committed. M43 and M44 go in steps. M44 is paused after step 0 and M45 comes first (decided with the developer on 2026-12-04).

### M39: the Skin rule

- A Cultivator may have **zero or more** Skins. `SkinTests` drops the "exactly one per Cultivator" check and the Satchel Scholar's exception.
- Validation is unchanged: every Skin has a real Cultivator, a positive price, a sheet of its own and every Cultivator Pose. The Wardrobe and the Skins tab already handle a Cultivator with none.
- **As built (2026-12-03):** only `SkinTests` changed. Content validation never counted Skins, so no rule in `GameCore` changed. The test now checks that every Skin has a real Cultivator, and that a library with two Skins for one Cultivator, or none, validates.

### M40: battle features

- **Per-effect trigger:** an effect may name its own `trigger`, which overrides its Item's. One Item can then fire on two triggers, for example a shield at battle start and a shield on its cooldown.
- **Limited triggers:** `timesPerBattle: N` caps how often an effect fires in one battle. `oncePerBattle` stays as a shorthand for 1, so existing content loads unchanged.
- **Items back to their M16 drafts (14l):** Thunderclap Saber fires adjacent Weapons **twice per battle** (today: once). Golden Body Pill and Black Tortoise Shell give a big shield at battle start and a smaller one on their cooldown. Their numbers are re-measured in M44. (Heaven-Splitting Sword's draft already fires adjacent Weapons each time, as built, so it is unchanged; corrected 2026-12-03.)
- `Describe` writes the new text ("twice per battle", "at battle start, then every …"). Tests cover both rules and determinism.
- **As built (2026-12-03):**
  - **Content:** `EffectDefinition` has `timesPerBattle` and `trigger`; `limit` reads either `timesPerBattle` or `oncePerBattle`. Thunderclap Saber's trigger is `timesPerBattle: 2`. Golden Body Pill is a **2.0x Defense** shield at battle start and **0.7x** every 3.1 s, and loses its +5 maximum health. Black Tortoise Shell is **3.0x** at battle start and **2.4x** every 5.1 s (all tune).
  - **Rules:** a `ResolvedEffect` carries `limit` and `atBattleStart`. At battle start, Items fire in reading order: battle-start Items as before, and cooldown Items fire only their battle-start effects. That firing does not count toward "every Nth firing" and starts no Alchemy chain. Every other firing skips battle-start effects, so a triggered or echoed Item never repeats them. Validation: `timesPerBattle` at least 1, not with `oncePerBattle`, and an effect's own trigger only `battleStart` on a cooldown Item. The AutoPlayer scores a limited effect at a quarter per allowed firing, up to the full value at 4. A battle-start effect scores a quarter, as `oncePerBattle` did, so existing content scores the same.
  - **Text:** "(twice per battle)", "(N times per battle)", and a "Battle start:" line before the cooldown line.
  - **Simulator** (Expert, 300 Runs per Sect, paired against main): Sword 70.7 (+0.7), Alchemy 66.3 (+0.3), Mage 68.0 (+0.0), Formation 69.3 (+0.0). Barely changed.
  - **Tests:** 376 pass, with new tests for the limit, the battle-start effect on a cooldown Item, validation and the text.

### M41: the AutoPlayer Seals

- Before a reroll and at the end of each shop, the AutoPlayer **Seals** an offer it values but cannot afford yet (a Recipe partner, or high worth per Spirit Stone). It unseals an offer it no longer values, or one that has sat Sealed for a few Rounds (tune).
- **Every Play Style Seals except Novice.** A new player does not know the Seal yet.
- **No limit on Seals.** Expert always plays as well as it can, as a stand-in for a skilled player. If Sealing raises win rates, the content is retuned (M44), not the player's tools or the AutoPlayer's choices.
- The Simulator reports Seals per Run. A paired comparison (14r) measures the change in win rate, for the record.
- **As built (2026-12-03):**
  - **What Expert Seals,** chosen by the Simulator: an offer that **completes a Recipe** with an Item it holds and that it can afford with next Round's income, **one at a time** (`maxSeals` 1, tune). It Seals at the end of the shop, after its rerolls, and unseals an offer that no longer qualifies. A Sealed offer it can afford is weighed like any other.
  - **Why so narrow:** every wider rule lost Expert win rate (Expert, 300 Runs per Sect, seed 1; no Sealing averages 68.6%):

    | Rule | Sword | Alchemy | Mage | Formation | Average |
    |---|---|---|---|---|---|
    | No Sealing | 70.7 | 66.3 | 68.0 | 69.3 | 68.6 |
    | Good offers it cannot afford yet, at most 1 | 68.0 | 66.7 | 65.3 | 65.0 | 66.3 |
    | The same, at most 2 | 65.7 | 64.7 | 67.0 | 63.3 | 65.2 |
    | **Recipe completions only, at most 1** | 69.7 | 67.3 | 69.0 | 69.3 | **68.8** |

    A Sealed slot is one fewer fresh offer in every reroll and Round, and an AutoPlayer that spends what it has rarely saves for the Sealed Item. Sealing a Recipe's missing half pays that back; Sealing a merely good offer does not. Sealing therefore changes Expert's win rate by about +0.2 points, inside the noise, and there is no limit on Seals for the player.
  - **Play Styles:** every style but Novice has `seals` on. `AutoPlayer.seal` runs in `shopAndArrange`.
  - **Simulator:** prints "Sealed offers held at each fight" (about 0.04 for Expert), and `--no-seal` plays every style without Sealing, to measure it.
  - **Tests:** Expert Seals a Recipe partner and not a merely good offer, Novice never Seals, and an offer out of reach is unsealed.

### M42: music

- **New tracks:** one **Boss** track, played for every Boss battle, Endless Bosses included. One **shop** track for each of the 6 Regions (the 3 main and the 3 alternate). Each shop track carries its Region's favored Element in its mode or voices. Endless passes reuse their Region's shop track. Rivals use the normal battle track. The menu and battle tracks are unchanged.
- The tracks are step sequences in `sounds.json`, like today's.
- **Sign-off:** a tool renders each new track to a `.wav` in `docs/audio-previews/`. The developer listens and approves before the tracks go into the game, as with the art contact sheets.
- **As built (2026-12-03), waiting for the developer's listen:**
  - **Key:** GDD 14j keeps every track on one key so crossfades stay clean, so each new track is a **mode on D**, not a new key. Boss: D minor at 144 bpm, the fastest track, with a saw bass and the battle track's drums. Thunder Peak Foothills: D dorian, brisk, with high square sparks (Lightning). Jade Serpent Marsh: slow D minor pentatonic in sine (Water). Mirror Palace: stately D minor with square bells (Metal). Bamboo Sea: D major pentatonic, a triangle flute (Wood). Ember Wastes: D phrygian at a march, with a saw bass (Fire). Frost Peak Monastery: the slowest, D minor with a held drone and a temple bell (Water). Every track is about as loud as the old shop and battle tracks.
  - **Rules in `GameCore`:** `SoundBank.Track` is a string-backed value: `menu`, `shop`, `battle`, `boss` (all required) and `shop(region:)` (`shop_<region id>`). `Track.during` takes the Region and whether the battle is a Boss. `playable` falls back from a Region with no track of its own to the shared shop track. Validation accepts the required tracks and `shop_…` tracks. `Synth` moved from the app into `GameCore`, unchanged, so the app and the Simulator make the same samples.
  - **App:** `Sound` loads every track in the bank. `AppModel` passes the current Region and, from the battle report's enemies, whether the fight is a Boss (the Run has already moved on when the battle plays).
  - **Simulator:** `--render-music DIR [--tracks a,b]` writes each track to `DIR/<track>.wav` (two loops, 16-bit mono, 44.1 kHz). The previews are not committed (`docs/audio-previews/` is in `.gitignore`, 33 MB); regenerate them with that command.
  - **Tests:** the D minor test now covers menu, shop and battle; new tests check each new track's mode on D, that the Boss track is faster than the battle track, that every Region has a shop track, the fallback, and which track plays when.
  - **Checked in the iOS Simulator on an iPhone 15 Pro Max:** a Bamboo Sea shop and a battle against the Fang Wolf ran with the new bank. The sound itself was not checked by ear.

### M43: Rivals

- **Where:** Rivals are fought at **Rounds 2, 9 and 15**, the 2nd Round of Region 1 and the 3rd of Regions 2 and 3. A Rival **takes a fight's place**: it replaces the Region's 2nd authored fight (Region 1) or 3rd (Regions 2 and 3), and that fight list is dropped. Each Region then has 3 fights, 1 Rival, 1 Fortuitous Encounter and its Boss, so a Run stays 18 Rounds. The Encounter is planned on the Region's Rounds 2 to 5 **other than the Rival's**. The pair fight just before each Boss stays. **No Rivals in Endless** in this batch.
- **Who:** a Rival is a **different Cultivator of the player's own Sect**, never the one being played. The seed picks one for each of the three slots, with no repeats in a Run. Every Sect has enough Cultivators (3, or 4 for Mage). Rivals appear in their **default look**; Skins are the player's own.
- **How a Rival fights:** with a **real Backpack** under the same rules as the player's: cooldowns, adjacency, their Sect's grid rule and boosted Type, Statuses and their Innate. The Rival uses their Cultivator's numbers (Qi, Defense, maximum health). They fight alone, with no other enemies, and **no Round scaling**: the Backpack sets the difficulty. The battle engine becomes two-sided for this; an ADR records the change.
- **Rival Backpacks** are content: `Content/rivals.json` holds three per Cultivator, one for each slot (Round 2: 2 or 3 Items; Round 9: a mid build with a Recipe; Round 15: a full build showing the Sect's synergy).
  - They are **generated by the Simulator**, not written by hand. A command plays each Cultivator up to Rounds 2, 9 and 15 with fixed seeds and writes the Backpacks to the file, so each is a build a player could have made. The developer reviews a contact sheet of them, and any Backpack can be hand-edited afterwards. The game reads only the JSON.
  - **Difficulty goal:** the Novice Disciple beats each Rival about **60%** of the time and Expert about **85%** (tune). The generator has a **strength setting**: at 0 it plays as Expert, and above 0 it picks each buy at random among its top few options instead of always the best. The command starts at 0 and raises the setting for any slot that misses the goal. The setting exists only in the generator, never in the Expert Play Style.
- **After the battle,** win or lose, a **reveal screen** shows the Rival's Backpack, with the same Item info as the shop, to teach the synergy it used.
- **Rewards:** a lost Rival battle works like a lost fight. A won one pays the normal income and win heal, plus an **Insight bonus (tune) the first time each Rival is beaten**. No reward gives power.
- **Sect Disciples:** the enemy family "Rival Disciples" is renamed **Sect Disciples**, so it is not confused with Rivals. The **Outer, Inner and Core Disciples** each appear as a disciple of one of the **three Sects other than the player's**, picked by the seed, with that Sect's robe colors and prop (jian, cauldron, Scroll, Flag) and its name ("Inner Disciple of the Mage Sect"). Look and name only: their stats are unchanged. That is 12 Lantern sheets (3 enemies, 4 Sects) on their existing rigs, approved from a contact sheet first. The Demonic Cultivator (a forbidden path, no Sect) and Xue Seng (a temple monk) stay as they are, in the family.
- **Steps:** the two-sided battle and its ADR; Rival content, Round placement and the generator; the Sect Disciples; the reveal screen and rewards.
- **As built (2026-12-03):**
  - **Battle (step 1, ADR 0012):** a Rival is an enemy whose turn fires a Backpack resolved by `BuildAnalysis` with their own Sect, Innate and numbers. Battles without a Rival are unchanged (`--fingerprint`). A test plays the same Backpack on both sides and checks each effect lands the same.
  - **Rounds and picks (step 2):** `balance.json` has `rivalRounds` [2, 9, 15] and `rivalInsight` 10 (tune). The dropped fight lists are gone from `regions.json`, and region validation counts 3 fights where a Region has a Rival. A Run picks its three Rivals when it starts, from its seed but on a generator of their own, so the Run's other draws are unchanged. `RunState` keeps `rivalIDs` and `upcomingRival`; saves from before M43 load with no Rivals, and their Rival Rounds stay ordinary fights. The Encounter is never planned on the Rival's place.
  - **Generator:** `Simulator --make-rivals [--runs N]` plays each Cultivator as Expert up to each Rival Round (seed 9001, or the next seed whose Run lives that long) and keeps the Backpack it would fight with. Each candidate is measured against the Novice and Expert Disciples of its Sect at that Round (100 seeds each, all Items). The strength setting is `PlayStyle.topBuys`: each buy is picked among the top `1 + strength` by gain, by a hash of the shop, so it is the same every time. Strengths 0 to 7 are all tried. The lowest that meets the goal is kept (Novice within 5 points of 60%, Expert from 80%), or else the nearest miss, Novice weighted twice. Rounds are made in order, so the players measured at Round 9 have fought the new Round 2 Rivals.
  - **Round 2 Backpacks** keep their best 3 Items (the weakest by the AutoPlayer's score go first), or 4 where 3 never reaches the goal. With 3 Items most Round 2 Rivals were beaten 80% or more of the time. With all the Items of two shops (5 to 8), the Novice beat them 20 to 50% of the time.
  - **Measured:** see the generator's report in the M43 pull request. Expert beats a Rival only a little more often than the Novice at Round 2, since both hold about the same build by then. The Round 9 and 15 Rivals mostly meet the Novice goal. Several miss the Expert goal of 85% at every setting, since a Rival is an Expert build played under the same rules. The outliers are left for M44, which regenerates every Rival Backpack last.
  - **Sect Disciples:** the family is renamed in `enemies.json` and `regions.json`. The Outer, Inner and Core Disciples carry `sectLooks`. When a Round's enemies are drawn, each is dressed as one of the three other Sects, picked from the seed, the Round and its place, as an on-demand id (`inner_disciple@mage`), like an Ascendant Boss. It keeps the base enemy's numbers, so its battles are unchanged. The name is "Inner Disciple of the Mage Sect" and the sprite `inner_disciple_mage`. The props follow each Sect's Disciple: a jian, the gourd, the staff and the Flag. The sash shows the rank: grey for Outer, the Sect's own color for Inner, gold for Core. The contact sheet is `tools/lantern_sect_disciples.py`, rendered to `docs/concept-art/m43/`. The developer signed it off on 2026-12-04, and `tools/make_sheets.py` writes the 12 game sheets (`Content/sheets/characters/<rank>_<sect>.png`). A dressed Disciple whose sheet is missing falls back to the plain Disciple's sprite.
  - **Reveal and rewards:** the battle report carries the Rival's loadout. The debrief of a Rival battle shows the first-win Insight and opens the reveal, which shows the Rival's Backpack, their Innate, and each Item's rules and live numbers under the Rival's own rules. A won Rival battle emits a `beatRival` Run event. `MetaProgress.beatenRivals` pays `rivalInsight` the first time each Rival Cultivator is beaten.
  - **App:** the Next panel names the Rival, their Innate and the first-win bonus. The Region Map has a Rival node. The arena draws a Rival as their Cultivator in their default look.

### M44: the rebalance

**Paused (decided with the developer on 2026-12-04).** Step 0 is done and pushed. The proper rebalance, step 1 on, is delayed until after M45. Step 1 stopped on two open questions for the developer: Sword Expert goes over 75% with the best lever found (enemy damage growth 0.24), and the Mage Novice stays near 12% because it fills its Backpack with cheap heal and shield Scrolls. The levers measured so far are listed under step 0. The best candidate (enemy damage growth 0.24 and Alchemy's `chainEchoPercent` 28) is not in the content.

Content-only changes: Items, enemies, prices, scaling, Sect bonuses and Cultivator stats. The AutoPlayer's choices are not tuned to hit numbers, and Expert always plays its best. When the targets pull against each other, **Novice comes first**, and a result that cannot meet both goes to the developer with the numbers. All targets are with **every Item unlocked** unless stated otherwise.

- **Disciples:**
  - Novice wins **about 25% (20 to 30%)**.
  - Expert wins **60 to 70%**, stretching to 55 to 75% before it counts as a miss.
  - The four Sects are within **10 points** of each other under Novice and under Expert, judged per style rather than averaged.
- **New player:** the Novice Sword Disciple with **starting Items only** wins at least **15%**.
- **Bought Cultivators** win **2 to 10 points** more than their Sect's Disciple under Expert. This covers the Mage spread (the Satchel Scholar is +14 today).
- **Play Styles:** each draft style (Tempo, Greedy, Committed) within 5 points of another style on every Sect is dropped. Greedy is kept, with no target, as a measure of saving-heavy play; its choices change only to fix a bug. Expert, Novice, Favorites and Attuned stay.
- **Endless:** an Expert Disciple who wins the Run reaches a median of about **Round 30** (2 passes). Fewer than **5%** pass Round 48. The Simulator caps Endless at Round 60, and no Run reaches the cap.
- **Cells:** Expert buys **14 to 18 of the 20** buyable cells by Round 18. Price ramps are compared with paired runs.
- **Items:** every Item's per-cell worth is within **±25% of its Tier's budget**, including the 10 older Evolved Items never re-graded (14m), and the three M40 Items. From M46 (14aa) this band is judged by **Learned Expert's** Worth, not the heuristic Expert's; the win-rate targets above stay on the heuristic Expert.
- **Rivals:** the Rival Backpacks are regenerated last, against the retuned content.
- **Rival goal raised (decided with the developer on 2026-12-03):** a lost battle ends the Run, so M43's goal (the Novice beats each Rival 60%, Expert 85%) held the Novice under 0.6³ ≈ 22% and Expert under 0.85³ ≈ 61% however easy the rest was. The goal is now **90% for the Novice and 97% for Expert** per Rival (tune). The Rivals are regenerated **first**, against today's content, then the Disciples are tuned, then the Rivals are regenerated again last. The generator also cuts a Backpack's weakest Items one at a time (down to 2 at Round 2, 6 at Round 9 and 9 at Round 15) when the strength setting alone cannot reach the goal, and keeps the strongest Backpack that meets it.
- **Steps:** one target per step, in the order listed, each with its Simulator table in this section.
- **As built, step 0 (2026-12-03): the Rival goal.**
  - **Before** (300 Runs each, all Items, M43 Rivals):

    | Sect | Expert | Tempo | Greedy | Committed | Novice | Favorites | Attuned |
    |---|---|---|---|---|---|---|---|
    | Sword | 44.3 | 23.0 | 0.3 | 45.3 | 4.0 | 41.3 | 46.3 |
    | Alchemy | 48.0 | 23.7 | 7.3 | 82.0 | 7.3 | 58.7 | 50.3 |
    | Mage | 41.7 | 26.0 | 3.3 | 58.3 | 4.3 | 39.7 | 41.3 |
    | Formation | 40.7 | 28.3 | 9.3 | 56.0 | 6.7 | 41.7 | 43.0 |

    123 of the Sword Novice's 194 lost Runs ended at a Rival Round.
  - **Generator:** goal 90% and 97%; it also cuts a Backpack's weakest Items (floors 2, 6 and 9) and keeps the strongest Backpack that meets the goal. All 51 Rivals meet it (Novice 85 to 95%, Expert 92 to 100%). Report and contact sheet: `docs/concept-art/m44/rival-report-step0.txt` and `rival-backpacks-step0.png`.
  - **After** (300 Runs each):

    | Sect | Expert | Novice |
    |---|---|---|
    | Sword | 67.3 | 14.0 |
    | Alchemy | 58.3 | 17.7 |
    | Mage | 65.0 | 11.0 |
    | Formation | 60.3 | 19.7 |

    Expert is inside 55 to 75% on every Sect and the Sects are 9 points apart. The Novice is 0.3 to 9 points under 20%. The new player (Novice Sword, starting Items only) wins 2.3%.
  - **Tried for the Novice and not kept** (paired, 300 Runs per Sect):
    - **Win heal** 5% to 10% / 15%: Novice Sword +6.7 / +9, the others +0.3 to +2.6; Expert Sword +7.4 / +12 (to 79%).
    - **Sect bonus** raised (Sword 38/44, Alchemy 5/10, Mage 45/55): Expert gains about three times what the Novice gains (Sword Expert +9.4 for Novice +3).
    - **Disciple stats:** not allowed (14y, and validation): a Disciple has no stat differences.
    - **Tier 1 Items toward budget** (support Items raised, Fireball Scroll, Green Bamboo Viper and Venom Pill lowered): Novice fell on three Sects (Mage 11.0 to 7.7). The Novice buys the best-scoring cheap offer, so stronger support Items crowd out its damage.
    - **Enemy damage growth** `enemyDamagePerRound` 0.29 to 0.24: Novice Sword 24.0, Alchemy 25.0, Mage 12.7, Formation 26.7; Expert 78.0, 73.7, 68.7, 68.3. The best lever so far, but Sword Expert goes over 75 and Mage's Novice barely moves (it dies in Region 1, before the growth matters).
    - **On top of that:** Alchemy's `chainEchoPercent` 35 to 28 brings Alchemy Expert to 65.7 (Novice 21.3). Sword's Sect bonus 32 to 26 does not lower Sword Expert (79.3) and costs its Novice 3.3. Healing Sutra 0.05 heal and Echo Scroll 3.5 s leave Mage's Novice at 12.3.
    - **Refitting `autoPlayerWeights`** (`--calibrate`, all battles: heal 3.85, shield 1.12, poison 4.05, weaken 6.17): Expert plays worse (Sword 54, Alchemy 54, Formation 44, Mage 71), so the M26f weights stay. It lifts Mage's Novice to 21: the Mage Novice loses to Tribulation Pressure, holding cheap heal and shield Scrolls (Healing Sutra, Barrier Scroll) rather than damage.
- **Early Item changes (2026-12-09), from M46's Worth report (14aa).** Applied by the developer's decision ahead of the step order, since they move no win-rate target the wrong way.
  - **How they were found:** 11 single-Item changes were tried, one at a time and paired on seeds 1 to 300 against the content before, for every Sect that can get the Item. Each measured Learned Expert's Worth (`--ablate`) and the win rates of Learned Expert, the heuristic Expert and the Novice. Learned Expert played the changed content with weights trained on the content before.
  - **Applied:**
    - **Cinnabar Pill** damage 1.0 to **1.5**: Worth x0.56 to x0.86, into the band. Alchemy Novice 17.7 to 20.0, Expert flat.
    - **Chain Lightning Scroll** damage to all 1.3 to **2.0**: Worth x0.32 to x0.60, still below the band. Every win rate is flat.
  - **After both** (300 Runs per Sect's Disciple):

    | Sect | Expert | Novice | Learned Expert |
    |---|---|---|---|
    | Sword | 67.3 | 14.0 | 70.7 |
    | Alchemy | 58.0 | 20.0 | 89.3 |
    | Mage | 65.3 | 11.7 | 79.3 |
    | Formation | 60.3 | 19.7 | 83.7 |

  - **Tried and not applied:**
    - **Jade Pendant** health 10 to 5 and corner 5 to 2: Sword x1.13, Alchemy x1.26, Mage x1.41. It stays HIGH on Formation (x7.0 to x3.5), whose corners make the bonus large, and the Formation Expert falls to 54.3. It needs a Formation fix to its corner bonus as well.
    - **Fireball Scroll** damage 0.9 to 0.7: Worth x1.79 to x1.13, but Mage Expert −5.0 and Novice −2.7. This repeats step 0's finding that lowering Fireball hurts the Mage Novice.
    - **Thunder Hawk** damage 0.4 to 0.3: Mage x1.59 and Formation x1.28, but those Novices lose 2 to 3 points.
    - **Worth barely moved:** Ice Lance Scroll damage 0.6 to 0.4 (x4.0 to x4.1), Venom Pill poison 4 to 3 (x2.19 to x2.06), Guardian Lion damage 1.4 to 2.0 (x0.37 to x0.40), Sword Intent Scroll cooldown 2.4 to 1.8 (x0.14 to x0.28), Star Chart aura 40 to 80 (x0.12 to x0.18), and Thousand Herbs Manual aura 35 to 70 (x0.12 to x0.21). Learned Expert wins most battles with damage to spare, so an Item's damage number barely moves its Worth there. These need a ban test (14aa) or a design change rather than a number.
  - **Still to do after this change:**
    - `learned-expert.json` now warns that it was trained on other content. Fine-tune it for 1 to 2 hours, at a budget the developer confirms, before measuring with it again.
    - The fingerprints on file (`fingerprint-mac.txt`, `fingerprint-learned-windows.txt`) were recorded before this change. Compare them only on the commit before it.

### M45: the Simulator on Windows

The `Simulator` command-line target, and the `GameCore` tests, build and run on a Windows PC, so balance runs and later tools (such as a learned AutoPlayer) are not tied to a Mac. The iOS app is unchanged and still needs a Mac.

- **Toolchain:** the official Swift toolchain for Windows, native, or Linux under WSL2. Both are supported. No new package dependencies.
- **Portable code:** `GameCore` and the `Simulator` use only Foundation (`Thread`, `NSLock`, `DispatchGroup`, `FileManager`, JSON). The one Apple-only call is `sysctlbyname` in the `Simulator`, which picks the default `--jobs` from the Mac's performance cores. It moves behind `#if canImport(Darwin)`, and other systems use `ProcessInfo.activeProcessorCount`. Any other Apple-only call the Windows build finds is fixed the same way, never by changing a game rule.
- **Same results on every computer:** the same seed, content and Play Style give the same Run on Windows as on a Mac. The battle code uses only basic arithmetic and `rounded()`, which give the same answer everywhere. The maths library calls (`pow`, `exp`, `sin`) are only in the music code. Checked with `--fingerprint`: the output on Windows matches the Mac's, line by line. A mismatch goes to the developer before anything else changes.
- **Paths:** `--content` and the Favorites file take Windows paths (`C:\...` and `\`), and the defaults work when run from the repository root.
- **Speed:** a 300-Run all-Sect Novice and Expert sweep is timed on the Windows PC and recorded here, next to the Mac's (about 10 minutes on an M2).
- **How to run it:** a short guide in `docs/` covers installing Swift on Windows, building with `swift build -c release`, running the `Simulator` and running `swift test`.
- **Not in M45:** a step-by-step interface for a learned AutoPlayer (state, legal actions, one action at a time). That is its own milestone once the developer has decided its design. Decided on 2026-12-05: it is **M46** (14aa), after M45 steps 2 and 3 and before M44 resumes.
- **Steps:** (1) the portable code and paths, built and tested on the Mac (the Linux check was skipped, decided with the developer on 2026-12-04: the Windows build is the real check); (2) the build, tests and fingerprint on the developer's Windows PC; (3) the guide and the timing.
- **As built, step 1 (2026-12-04):**
  - The default `--jobs` reads the Mac's performance cores only `#if canImport(Darwin)`; elsewhere it is every logical core. `--make-rivals` builds the path of `rivals.json` and writes it through `URL`, not by joining strings with `/`. Nothing else in `GameCore`, the `Simulator` or the tests is Apple-only: they use Foundation, and the tests find `Content/` with `URL(fileURLWithPath: #filePath)`.
  - The 399 tests pass on the Mac.
  - `docs/simulator/fingerprint-mac.txt` holds the Mac's `--fingerprint --path all --style all --runs 20` (560 Runs, 4 Sects by 7 Play Styles, every 5th into Endless to Round 30), without the timing line. `--jobs 1` gives the same lines.
  - `docs/simulator/windows.md` is the guide for step 2: install Swift, build, test, compare the fingerprint, and run a sweep. Step 3 finishes it with the Windows timing.
- **As built, step 2 (2026-12-05), on the developer's PC** (Ryzen 7 9800X3D, 16 logical cores, Windows 11, Swift 6.4.3):
  - **Setup:** Visual Studio 2022's C++ tools alone are not enough. The **Windows 11 SDK** must be installed too, or the build stops at once with `'stdlib.h' file not found`. The installer must run elevated.
  - **One Windows-only crash, fixed:** the Simulator set line-buffered output with `setvbuf(stdout, nil, _IOLBF, 0)`. The Windows C runtime has no line buffering and ends the process on that call (exit code `0xC0000409`, no message), before anything is printed. On Windows it now writes unbuffered (`_IONBF`); other systems are unchanged. The tests never reach that line, so they passed before the fix.
  - `swift build -c release` takes about 52 s from clean. The **399 tests pass** in about 39 s (65 s with the build).
  - **`--fingerprint --path all --style all --runs 20` matches the Mac's line by line** (561 lines), in 21 s.
- **As built, step 3 (2026-12-05):** the 300-Run all-Sect sweep on the same PC (16 workers): **Expert 63 s, Novice 10 s, about 73 s in all**, against about 10 minutes on the M2, so about 8x faster. The win rates are the M44 step 0 figures exactly (Expert 67.3, 58.3, 65.0, 60.3; Novice 14.0, 17.7, 11.0, 19.7). `docs/simulator/windows.md` now covers the Windows SDK, the elevated installer and the timing. **M45 is done.**

---

## 14aa. M46 decisions: the Learned Play Style

Decided with the developer on 2026-12-05 in a grilling session. Numbers are **(tune)**. Where this section differs from earlier ones, this section wins.

### Order

M45 steps 2 and 3 are finished on the developer's Windows PC first (build, tests, `--fingerprint` match, timing): a build that does not play the Mac's game is not worth training on. Then **M46**. Then M44 resumes from step 1, measured with Learned Expert as well, so the content is retuned once (14r, decision 3).

### Why

Every Worth and win-rate figure so far comes from the AutoPlayer's hand-set `score()`. The GDD records where that player, not the Item, may be the cause: Sword Intent Scroll LOW because Weapons are seldom placed beside it (14q), Meteor Scroll fielded in 1 battle in 100 Runs (M26c), and the M25 Mage buffs that lowered Mage because `score()` overrated them. A **Learned Play Style** (`CONTEXT.md`) learns its choices by playing many Runs, so it is a better stand-in for a player who plays as well as possible.

### What it measures

- **First, the ceiling:** each Item's Worth (`--ablate`) and win rate, measured from **Learned Expert's** Backpacks. A LOW flag can then no longer be blamed on the player.
- **Side report:** how often each Item is bought, and the win rate when it is held. It is cheap, but confounded (strong players buy strong Items), so it is never a flag on its own.
- **Later:** ban tests (win rate with an Item removed from the shop pool, played by a fine-tuned Learned Expert that adapts), only for Items the Worth report flags.
- **Novice stays the heuristic Novice.** The M44 targets are set against it. A learned Novice (the same network under a Novice's limits: no rerolls, Seals or cells, Recipes hidden until stumbled into) is a later step.

### Learned Expert

- **Decisions:** every decision of a Run: buy, sell, reroll, Seal, buy a cell, move and rotate on the grid, Recipe moves, Encounter options, Boons, the Treasure Pavilion and Fight.
- **Actions in two steps:** first an owned Item, a shop offer or a non-move action (reroll, Seal, cell, pass, Fight, an Encounter or Boon option); then, for an Item or offer, its cell and rotation on the 6 by 7 grid. A buy drops the offer straight onto the chosen cell and rotation, or into the Storage Ring, as the player does. Illegal choices are masked. **Fight is masked until the arrangement is legal** (ADR 0005).
- **Move cap:** at most **30** moves per shop (tune), after which only Fight stays open.
- **What it sees:** only what the player sees: the Backpack, the Storage Ring, the shop and Sealed offers, Spirit Stones, health, the Round and Region, the Next panel (next enemy or Rival), owned Boons, and every Recipe (it is an Expert). Never the seed, upcoming shops or the Encounter plan.
- **Items** are seen both by id (a learned code per Item) and by their rules from `items.json` (Tier, footprint, Type, Element, effects, cooldown, tags, Recipe partners) with their live numbers, so it carries over to a changed or new Item.
- **Reward:** **+1** for winning the Run, plus **0.02** per Round survived (tune), small enough never to outweigh a win. Health and Spirit Stones kept are not rewarded. A Run ends at the Round 18 Boss: **no Endless**.
- **One network** for every Sect and Cultivator, with the Sect, Cultivator and Innate as inputs, trained with **every Item unlocked**. A lagging Sect may be fine-tuned on its own later.

### Training and playback (ADR 0013)

- **Step mode:** `Simulator --env` plays one Run step by step over JSON lines on stdin and stdout: the observation, the masked actions for each step, and the reward. It depends only on `GameCore`, as the Simulator does.
- **Training:** Python and PyTorch in `ml/` at the repository root, a small masked PPO (CleanRL style; an off-the-shelf library cannot mask the second step against the first), on the developer's RTX 5080, against about **14** step-mode processes. `ml/requirements.txt` pins PyTorch for CUDA. Checkpoints and logs go to `ml/runs/` (gitignored). The Swift package gains no dependency.
- **Weights:** exported to a versioned file next to the Simulator, like `favorites.json`, never in `Content/`: they describe play, not the game. The file records a hash of `Content/`, and the Simulator warns when they differ.
- **Playback in Swift:** `--style learned-expert` runs the network in plain Swift and always takes the **highest-scoring legal action** (argmax). The network uses only ReLU and multiply-add in a fixed loop order, with no `exp`, `pow` or softmax, so the same seed gives the same Run on a Mac and on Windows. Today `exp`, `pow` and `sin` are called only by the music code (`Audio.swift`, checked 2026-12-05), and this keeps them out of play. Python still samples while training, as PPO needs.
- **Budget:** the first full training gets **2, 4, 6 or 8 hours** on the developer's PC (tune). The 24 hours first planned assumed a Mac's pace, and the RTX 5080 PC runs a sweep about 8x faster than the M2 (M45 step 3), so 24 hours is likely more than needed. **The developer confirms which budget to use before each training starts**, the first full training and every fine-tune alike. After each content change, fine-tune from the last weights for about **1 to 2 hours** (tune) before measuring, so `--compare` sets each content against a player adapted to it. Retrain from scratch at the start of each balance milestone.

### Trust gate

On **held-out seeds** never used in training, at **400 Runs per Sect**, Learned Expert wins **at least as often as the heuristic Expert on every Sect**, within noise. If it does not, its Worth is not a ceiling: the numbers go to the developer before it is used for balance.

### Effect on M44

The **Item Worth band** (±25% of each Tier's budget) is judged by Learned Expert. The win-rate targets (Novice about 25%, Expert 60 to 70%, Sects within 10 points) stay on the heuristic Expert and Novice. Whether to move the Expert targets to Learned Expert is decided once its numbers exist.

### Steps

One PR each, in order:

1. **Step mode** (`--env`): the observation, the masked two-step actions and the reward. A test replays a scripted action sequence and checks it reaches the same Run as the existing play loop.
2. **The `ml/` trainer** against the parallel step-mode processes. A smoke run learns to get past Round 6.
3. **Weight export and Swift playback** (`--style learned-expert`): a determinism test with a tiny fixed weights file, and a `--fingerprint` match on the Mac and on Windows.
4. **The first full training**, at a budget the developer confirms first, the trust gate, `--ablate` and the pick and win-rate report, written into this section.

### As built, step 1 (2026-12-05): the step mode

- **`RunAction`** (`Sources/GameCore/RunAction.swift`) names every action a Run takes through its methods. `Run.apply` takes one. A Run records the actions it takes after `startRecording()` in `actionLog`, which is off by default and not saved, so the AutoPlayer's trial copies pay nothing. `AutoPlayer.play(recordActions:)` returns its Run with the log. An Encounter Round opening into its Encounter is not the player's action, so `startRound` now calls an inner `beginEncounter()`, and only `enterEncounter()` is recorded.
- **`LearnedEnvironment`** (`Sources/GameCore/LearnedEnvironment.swift`) is one Run as the Learned Play Style plays it, in `GameCore` so the Swift playback in step 3 reads the same masks and numbers.
  - **Picks (72 with today's content):** 5 offers, 46 owned Items (42 cells plus the largest Storage Ring, the Backpack in reading order and then the Ring), 5 Seals, reroll, buy a cell, Fight, Pass the Pavilion, enter the Encounter, 8 Encounter options and 3 Boons. **Targets (170):** each of the 42 cells with each of 4 rotations, the Storage Ring, and sell. An offer may go on any spot on the grid or into the Ring. An owned Item may move anywhere on the grid except where it already sits, go into the Ring, or be sold. A cell to buy uses its cell with rotation 0.
  - **Shop action cap:** every shop action counts toward the 30 (buys, sells, moves, Seals, rerolls, cells, Pass). After that, only Fight stays open from a Legal Arrangement. From an illegal one, only selling or storing the illegal Items stays open, so a Fight can always be reached. **(provisional)**
  - **Gambling:** the Gambling Den's stakes are open to it, as to a player. The heuristic AutoPlayer never gambles. **(provisional)**
  - **Reward:** 0.02 per Round cleared, plus 1 when Boss 3 falls. The Run ends there, or at a defeat.
- **Observation, version 1** (`Sources/GameCore/LearnedObservation.swift`), all named fields:
  - **Global (149):** Round, phase, health, Spirit Stones, income, reroll and cell prices, the Ring, the Pavilion, the Encounter and Boss and Rival flags, the cap, the Sect, Cultivator, Region and Encounter, owned Boons, offered Boons, and each Encounter option's kind, health cost and stake.
  - **Tokens (59 × 61):** each offer, owned Item and Encounter Item, with its rules (Tier, footprint, Type, Element, trigger, cooldown, effect amounts), its place and price, Sealed, illegal, Recipe-ready, and for Items in the Backpack their live numbers (resolved effects, cooldown, power, speed).
  - **Enemies (4 × 15):** each enemy's numbers and abilities per second, then the Rival, of whom only the Cultivator is shown.
  - **Grid (42 × 4):** unlocked, buyable, how many Items cover the cell, and which owned token covers it.
  - Vocabulary fields hold an index into the content's list, plus 1.
- **`Simulator --env`** (`Sources/Simulator/Env.swift`) serves one Run per process over JSON lines: `spec` (sizes, field names, vocabularies, pick layout, and an FNV-1a hash of `Content/*.json`, line endings ignored), `reset`, `targets`, `step` and `quit`. The answer to `reset` and `step` is written by hand: Foundation's `JSONSerialization` took about 3.5 of the 4 ms a step cost on Windows.
- **Speed on the developer's PC:** about **2,800 steps a second per process** with random play (0.04 ms a Seal toggle, 0.8 ms a new Run, about 9 KB an answer).
- **The Expert's shop actions per Round** (4 Sects × 6 seeds, 298 shop Rounds): median 7, 90th percentile 15, at most 25. The cap of 30 never binds an Expert-like player.
- **Tests (409 pass):** the AutoPlayer's recorded actions replay to the same Run, both through `Run.apply` and through the environment's picks and targets, every one open in the masks, with the rewards adding up. A random masked player is never refused and always has a pick open. Every open action tried along a whole Expert Run (shops, Encounters, Breakthroughs) is accepted. The cap leaves only Fight, or clearing an illegal arrangement. A masked action is refused and changes nothing. The observation keeps its sizes in every phase, and owned token k is owned pick k. The same seed gives the same rollout.
- **No change to play:** the `--fingerprint` output still matches `docs/simulator/fingerprint-mac.txt` line by line.

### As built, step 2 (2026-12-05): the trainer

- **`ml/`** holds Python only. `dao/env.py` runs the `Simulator --env` processes with the standard library and auto-resets each Run as a random Cultivator of a random Sect, on seeds from 10,000,000 up. `dao/model.py` is the network. `train.py` is masked two-step PPO with GAE. `ml/README.md` shows how to set up and train. `ml/.venv/` and `ml/runs/` are gitignored. `spec` now also gives each Cultivator's Sect (`cultivatorPaths`).
- **The network (1.9 million weights)** has no attention, so playback needs no `exp` (ADR 0013). It uses linear layers, ReLU, lookups, max and mean pooling, and two 3x3 convolutions over the Backpack's cells. Each token and cell is width 128. In each of 3 rounds, the Run summary is pooled from the tokens, cells and enemies, the cells read the owned Items that cover them and the Items read their cells back, and every vector reads the Run summary. The pick scores come from the Run summary and each pick's own vector (token, Seal or option). The target scores come from the chosen pick's vector with each cell's vector, for each rotation, plus the Ring and sell.
- **Speed:** about **1,050 steps a second** with 14 processes, against 5,300 with random play. The trainer is the bottleneck, not the Simulators. At this pace, 8 hours is about 30 million steps. Batching the target step better is the first thing to speed up if step 4 needs more.
- **Smoke run (20 minutes, 1.1 million steps, 10,958 training Runs):** the mean Round reached rose from 1.3 to about 9.3. On held-out seeds 1 to 25 for each Sect's Disciple, choosing the highest-scoring action:

  | Sect | Won | Mean Round | Past Round 6 |
  |---|---|---|---|
  | Sword | 0% | 8.6 | 68% |
  | Alchemy | 4% | 9.2 | 60% |
  | Mage | 0% | 11.8 | 96% |
  | Formation | 0% | 9.4 | 84% |

  It learns to get past Round 6, as step 2 asks, and was still climbing when it stopped. It is far from the trust gate. Only the full training in step 4 decides that.

### As built, step 3 (2026-12-05): weight export and Swift playback

- **`ml/export.py`** turns a checkpoint into the weights file: `python ml/export.py ml/runs/NAME/checkpoint.pt Sources/Simulator/learned-expert.json`. The file is JSON, format 1: the observation version, the `Content/` hash, width, rounds, slot counts, the fields each input reads **by name**, the vocabularies each lookup table was trained on, and every weight but the value head as base64 little-endian float32 (about 10 MB for the full network). `--checks N` adds N observations from real Runs with PyTorch's scores for them.
- **Content changes:** the playback reads observation fields by name and looks ids up by id, so after a content change the same weights still load. A field the network never saw is ignored, a field it knew that is gone reads 0, and an Item, enemy, Cultivator or Boon it never saw reads row 0 ("none") and is seen only by its rules. Other slot counts, another grid or another observation version are refused. Fine-tuning a changed vocabulary from `--init` is not handled yet (PyTorch refuses the bigger tables): step 4 handles it if a content change comes before then.
- **`LearnedNetwork`** (`Sources/GameCore/LearnedNetwork.swift`) is `ml/dao/model.py`'s network in plain Swift, Float32, with only multiply, add, divide, max and ReLU in a fixed order, and no fused multiply-add. **`LearnedPlayer`** plays a Run with it through `LearnedEnvironment`, so it has the masks and the shop action cap it was trained with, and tells an `AutoPlayObserver` about fights, Encounter choices and Treasure Pavilion visits as the AutoPlayer does, so the Simulator's reports and `--ablate` work unchanged. Both are in `GameCore`, beside the environment, so the tests can reach them (ADR 0013). Only the Simulator plays them.
- **`Simulator --style learned-expert [--weights FILE]`**, default `Sources/Simulator/learned-expert.json`. It warns when the weights were trained on other content (the `--env` hash) and refuses `--endless`, `--freeze-after` and `--starting-items`. `--style all` stays the heuristic Play Styles. `--compare` plays both contents with the same weights.
- **Speed:** about **1.8 ms a step** with a full-size random network (1.9 million weights) on one M2 performance core, release build (100 Runs of about 31 steps in 5.8 s). A trained Run of about 200 steps would be about 0.4 s, so 400 Runs per Sect should take about a minute on the developer's PC. Step 4 measures it with the trained weights.
- **Tests (415, 1 skipped):** `Tests/GameCoreTests/Fixtures/learned-tiny.json` is a small random network (width 8, 1 round) from `ml/export.py --tiny` with 6 checks. The Swift scores match PyTorch's within 0.1%, and the highest-scoring open pick is the same. Also matched by hand on a full-size random network (`DAO_LEARNED_WEIGHTS=FILE swift test`, skipped without it). The same weights and seed give the same Run, the observer hears every fight, ids are remapped by name, and another observation version is refused.
- **Fingerprint:** each Learned Expert line ends with a digest of the exact bits of every score the network gave, so a last-bit difference on another computer shows even when no choice changes. `docs/simulator/fingerprint-learned-mac.txt` is the Mac's, played with the tiny fixture, and is the same for any `--jobs`. The tiny network buys nothing and every Run ends at Round 1, but each line still covers about 30 full passes of the network. **To do on Windows:** compare it as in `docs/simulator/windows.md` section 3. The heuristic `fingerprint-mac.txt` is unchanged.
  - **Done on Windows (2026-12-05):** all 81 lines match, and the 415 tests pass. Observation version 2 (below) replaced this file.

### Step 4, first attempt (2026-12-05): training, the trust gate, and observation version 2

The developer confirmed each budget before it started.

- **First full training: 2 hours** (`ml/runs/full-2h`), 6.7 million steps, 56,601 training Runs. The training win rate peaked at about 28% and slid to about 21% in the last minutes, and the last weights were the ones saved.
- **Trust gate: failed.** Seeds 1 to 400 per Sect's Disciple, never trained on:

  | Sect | Learned Expert | After the Sword and Mage fine-tune (last / best) | Heuristic Expert |
  |---|---|---|---|
  | Sword | 7.8% | 50.2% / 55.0% | 70.8% |
  | Alchemy | 71.8% | 39.0% / 47.5% | 59.8% |
  | Mage | 0.2% | 3.5% / 4.5% | 65.0% |
  | Formation | 48.8% | 52.2% / 36.8% | 60.5% |

  Playback took 37 s for the 1,600 Runs on the developer's PC.
- **Fine-tune: 2 hours on Sword and Mage only** (`--sects sword,mage --init`, `ml/runs/ft-sword-mage-2h`). Sword gained a lot, Mage barely moved, and Alchemy, left out, lost about 30 points. A Sect fine-tuned alone makes the network forget the others, so later fine-tunes keep every Sect in the mix.
- **Why Mage lost** (200 Mage Runs each): the heuristic Expert fields Echo Scroll in 1,386 battles and Resonance Focus in 873. Learned Expert fielded them in 9 and 1, bought half as many cells (3.3 against 6.5), and timed out against the Rivals of Rounds 9 and 15. For the heuristic Expert, Echo Scroll is worth 8.0x its Tier's budget per cell, the most of any Mage Item. Observation version 1 did not show what Mage depends on: no auras (Arcane Focus was a charm with no effects), no effect targets (Echo Scroll was a scroll with no damage, not "fires adjacent scrolls"), and no Recipe partners. The section above promised tags and Recipe partners.
- **Observation version 2** (`LearnedObservation.version = 2`). Every token adds:
  - the tags its effects name (`effectTag_<tag>`), its conditional, limited and every-Nth effects;
  - its own bonuses (`bonus_<stat>`), and its synergies and auras by relation, stat and tag (`synergy_*`, `auraStat_*`, `auraTag_*` and so on). Percents and flat health are divided by 100, income by 5, burn by 10;
  - Recipes: how many it is the Vessel or Reagent of, the highest Tier it refines into, and whether a partner is owned or on offer, not counting its own copy;
  - for an Item in the Backpack, how many Items its rules boost or fire and how many boost or fire it (`liveReachOut`, `liveReachIn`), as the selection highlight counts them.

  Each token gains 83 fields, to 141. Version 1 weights are refused, so step 4 retrains from scratch. The step mode still runs about 2,800 random steps a second per process.
- **Determinism fix in `BuildAnalysis`:** which Item owns a cell was taken from a dictionary in its iteration order, which changes from process to process. Where two Items overlap (only in an illegal arrangement, so never in a fight), adjacency and the live numbers could differ between two runs of the same seed. Learned Expert sees those numbers while shopping, so its fingerprint changed with the process. The owner now follows reading order. The heuristic `fingerprint-mac.txt` still matches.
- **`ml/train.py`** gains `--sects` and `best.pt` (the best win rate over the last 500 training Runs). With `--sects`, `best.pt` mostly measures the strongest Sect trained.
- **Tests (416, 1 skipped):** Echo Scroll's token names scroll as its effect target and reaches the scroll beside it, Arcane Focus's shows an adjacent +20 power scroll aura that reaches nothing when alone, and both see the other as a Recipe partner. The tiny fixture was rewritten for version 2.
- **Fingerprint:** observation version 2 changes the Learned Expert lines, so `docs/simulator/fingerprint-learned-windows.txt` replaces the Mac's file. It is the same for any `--jobs` and in every process. **To do on the Mac:** play it as in `docs/simulator/windows.md` section 3 and compare with the Windows file. If it matches, save it as `fingerprint-learned-mac.txt`.
- **For the next training (decided 2026-12-05):**
  - **A weighted Sect mix** (`--sect-weights mage=2`: Mage 40%, every other Sect 20%), so the lagging Sect plays more without the others being forgotten. Before this, every Cultivator was equally likely, so Mage, with 5 Cultivators, already got more Runs than a Sect with fewer.
  - **Choosing the weights per Sect:** every 20 minutes the network plays 40 Runs per Sect's Disciple on selection seeds from 1,000,000, which are never trained on and are not in the trust gate's sweep. `best-sects.pt` keeps the weights whose worst Sect trails the heuristic Expert least on those seeds. The check counts against the budget.
- **Next:** a from-scratch training on version 2 with both, at a budget the developer confirms, then the trust gate on `best-sects.pt`. If Mage still lags far behind, the next idea is to start the network by copying the heuristic Expert's recorded choices before PPO. That changes how Learned Expert learns, so it needs the developer's decision first.

### Step 4, second attempt (2026-12-05 and 06): version 2, then copying the Expert

- **Version 2 training: 2 hours** (`ml/runs/v2-mage2`, `--sect-weights mage=2`), confirmed by the developer. 5.0 million steps, about 770 steps a second (version 1: about 930). The larger tokens and the six selection checks cost the difference. The training win rate settled at 12 to 15%.
- **Trust gate: failed again, worse than version 1.** Seeds 1 to 400 per Sect's Disciple:

  | Sect | `best-sects.pt` | Last weights | Heuristic Expert |
  |---|---|---|---|
  | Sword | 1.8% | 2.0% | 70.8% |
  | Alchemy | 59.8% | 64.2% | 59.8% |
  | Mage | 0.8% | 1.8% | 65.0% |
  | Formation | 0.8% | 5.2% | 60.5% |

  The selection checks never moved: the worst Sect trailed by 70 to 72 points at every check. Seeing Mage's rules was not enough. From scratch, the network finds Alchemy's forgiving wins and never samples its way into the builds the other Sects need: the entropy stayed near 4 nats (like choosing evenly among about 55 actions), so an Echo Scroll placed among scrolls with an Arcane Focus beside them is almost never tried, so never rewarded.
- **Decided with the developer (2026-12-06):**
  - **Copy the heuristic Expert, then keep a pull.** The Expert plays Runs on seeds from 20,000,000, its recorded actions are replayed through the step mode as the learner sees them, and the network first learns to copy its pick and target (cross-entropy) and the value of each step (its discounted return). PPO then adds the same copying loss at a weight that fades to nothing over the PPO time.
  - **An exploration bonus for new build pairs.** At each Fight, every two Items that touch along a cell edge in the Backpack are a build pair, named by their two Item ids. Each pair earns `scale / sqrt(n)`, where n counts how often that Sect has fielded it, this time included. The pairs the demonstrations field are counted first, so the bonus pays for builds beyond the Expert's. It is a training reward only, and the playback is unchanged.
- **As built:**
  - **`LearnedDemonstration`** (`GameCore`) plays the heuristic Expert with `recordActions` and replays each action through a `LearnedEnvironment` with the learner's shop action cap, keeping each step's state before the action, its pick, target and reward. `Simulator --env` answers a new `demo` command with the whole Run (protocol 2): one header line, then one state per step.
  - **`ml/dao/demos.py`** plays the demonstrations in parallel, keeps them on the CPU as float16, and caches them in `ml/demos/` (gitignored) by content hash, observation version, seeds and count. **`ml/dao/explore.py`** is the build-pair bonus.
  - **`ml/train.py`:** `--demos` (default **800**), `--pretrain-minutes` (**10**), `--imitate` (**0.2**, the pull's starting weight), `--imitate-fade` (**1.0**, the share of the PPO time it fades over), `--demo-batch` (**256** demonstration steps per PPO minibatch) and `--pair-bonus` (**0.01**), all (tune). All of it counts against `--minutes`, which is now wall-clock time from the start. After copying, a selection check scores the copied network. `log.csv` adds the pull, how often the top pick matches the Expert's, and the bonus per Run.
- **The shop action cap binds the Expert sometimes.** Of 66 Expert Runs (6 seeds per Cultivator), 2 Mage Runs reached 30 shop actions mid-arrangement at Rounds 11 and 13. Their demonstrations stop there. The "never binds" above came from 24 Disciple Runs. Raising the cap is the developer's call; for now those Runs are cut short.
- **Code check (4 minutes, 28 demonstrations, not a training):** copying reached a 99% top-pick match on its 28 Runs in 1 minute. PPO then ran at about 850 steps a second with the pull, and the entropy stayed near 1 to 1.5 instead of 4. The bonus started at about 0.14 per Run.
- **Tests (417, 1 skipped):** a demonstration fits the cap on Mage seed 4 and Formation seed 9, each step's pick and target are open in the state before it, the rewards add up, and it ends where the Expert's own Run ends.
- **The 800 demonstrations:** 103,441 steps in 163 s. The Expert won 66% of them, and 778 were complete (the other 22 met the cap).
- **A 6-hour training** (confirmed by the developer) stopped at minute 121, when the Claude session that started it ended. By then its selection checks had every Sect winning 38 to 57%, with the worst 30 points behind the Expert. Long trainings now run as their own process, so a session ending does not stop them.
- **The 8-hour training** (`ml/runs/imitate-8h`, `--sect-weights mage=2`, confirmed by the developer, 2026-12-08): 20.1 million steps, 158,761 training Runs, ending at a training win rate of about 72%. The worst Sect's gap at the selection checks narrowed from 45 points after copying to +3 points at its best. In the last hour Sword fell to 38% while the others held near 80%, so the last weights are not the ones to keep.
- **Trust gate: passed** (seeds 1 to 400 per Sect's Disciple, never trained on):

  | Sect | `best.pt` | `best-sects.pt` | Last weights | Heuristic Expert |
  |---|---|---|---|---|
  | Sword | **72.2%** | 71.5% | 32.0% | 70.8% |
  | Alchemy | **89.0%** | 87.0% | 85.8% | 59.8% |
  | Mage | **80.8%** | 70.8% | 76.2% | 65.0% |
  | Formation | **83.8%** | 72.8% | 78.2% | 60.5% |

  `best.pt` (the best win rate over 500 training Runs) beats the heuristic Expert on every Sect, Sword within noise. `best-sects.pt` also passes, by less: its 40 Runs per Sect are a noisy choice. **`best.pt` is installed as `Sources/Simulator/learned-expert.json`** (developer's decision, 2026-12-09).
- **What it suggests:** played well, the Sects are 17 points apart (Alchemy 89% against Sword 72%), where section 15 asks for 10 under the heuristic Play Styles. M44 decides what to do with that once the Worth report exists.

### Step 4, the Worth and pick report (2026-12-09)

- **`Simulator --picks`** adds, per Item, the share of Runs that fielded it in a battle after shopping, and the win rate of the Runs with it and without it. It prints only with the flag, so both fingerprints still match.
- **Run:** `--ablate --picks`, 400 Runs per Sect's Disciple (seeds 1 to 400), for Learned Expert (`best.pt`) and the heuristic Expert alike. The full tables are in `docs/m46-learned-expert-report.md`. Worth is per cell, as a multiple of the Tier's budget. Consumables and Income Items are left out of the counts.

  | Sect | HIGH (learned / heuristic) | LOW (learned / heuristic) | In ±25% (learned / heuristic) |
  |---|---|---|---|
  | Sword | 3 / 1 | 8 / 15 | 8 / 13 |
  | Alchemy | 3 / 3 | 14 / 15 | 7 / 8 |
  | Mage | 5 / 6 | 13 / 12 | 7 / 10 |
  | Formation | 1 / 1 | 10 / 20 | 13 / 9 |

- **LOW because of the player, not the Item:** 22 Items flagged LOW under the heuristic Expert reach the band or near it under Learned Expert. That is the case M46 was for:
  - Formation, 10 Items: Mudslide Talisman (x0.28 to x1.32), Mountain Ward Flag (x0.18 to x1.04), Earthshaker Gong (x0.11 to x0.86) and Landslide Talisman (x0.06 to x0.72), among others.
  - Sword, 6: Thousand Phantom Blade (x0.47 to x1.01) and Honed Jian (x0.46 to x0.95), among others.
  - Alchemy, 4: Diamond Body Pill (x0.14 to x1.01) and Golden Body Pill (x0.43 to x1.31), among others.
  - Mage, 2: Mirror Ward Scroll (x0.55 to x1.15) and Sanctum Scroll (x0.50 to x0.87).
- **HIGH under both players:** Jade Pendant on every Sect (x2.5 to x4.9), and Mage's Ice Lance Scroll (x3.78), Thunder Hawk (x2.25), Fireball Scroll (x1.82) and Wind Slash Talisman (x1.63). Played well, these are still too strong.
- **Newly LOW under Learned Expert:** 13 Items, mostly Tier 1 Items it seldom fields (Fire Crow 2 to 4% of Runs, against 44 to 52% for the heuristic Expert; Vine Charm, Thunder Saber, Flame Edge). Few battles (n 25 to 120) and the moments it keeps them make that Worth unreliable. The exceptions are well measured: Mage's Thunderclap Bell (fielded in 74% of Runs, x0.38, n 2,539), Alchemy's Nightshade Pill (46%, x0.21, n 973) and Mage's Frost Lotus (40%, x0.24). Learned Expert fields them for something the battle-value Worth may not count, or plays them badly.
- **Picks:** Learned Expert fields fewer kinds of Item. In Sword, for example, it fields Wind Slash Talisman in 13% of Runs against the heuristic Expert's 61%, and Thunder Hawk in 10% against 64%. It also fields Echo Scroll in 54% of Mage Runs (x1.00, on budget).
- **Next:** M44 uses these numbers when it resumes (14r, decision 3). Still to do in M46: the Mac's check of the Learned fingerprint. Ban tests stay for later, only for the Items this report flags.

## 14ab. M47 decisions: slain Pose, Issued Item, tutorial and Evolved Item redesign

Decided with the developer on 2026-12-09.

### Order

One PR each, in order: (1) the slain Pose plays once, (2) the Issued Item, (3) the tutorial, (4) the Evolved Item redesign, one Sect per sub-step.

### Step 1: the slain Pose plays once

Today every Pose's frames loop at 6 per second, so a slain enemy (the Iron-Back Ape most visibly) falls over again and again. From M47 **slain plays once and holds its last frame**, dimmed as now, for the rest of the fight. This applies to enemies, the Cultivator and the Rival screen. Idle, victory, afflicted and the other Poses keep looping.

### Step 2: the Issued Item

- Every Run starts with the Sect's **Issued Item** already in the Backpack: a basic damage Item of the Sect's boosted Type, on a fixed cell. Both are content, per Sect in `paths.json`, the same for every Cultivator of the Sect.

  | Sect | Issued Item | Cell |
  |---|---|---|
  | Sword | Rusty Jian | upright in the left column of the start area |
  | Alchemy | Fire Pill | (picked when built) |
  | Mage | Fireball Scroll | the top-left start cell, to show Head Start |
  | Formation | Command Flag | (picked when built) |

- After the Run starts it is an ordinary Item: it can be moved, sold and Refined, and it counts as discovered in the Collection Log. Rivals keep their own scripted Backpacks.
- It is not meta-progression power (section 10): every player gets it on every Run, unlocked or not.
- **Balance:** run the Simulator against the M44 targets with the Issued Item, and retune only if a Sect leaves them. Spirit Stones are not cut in advance.
- **Learned Expert:** it was trained on Runs that start with an empty Backpack, so it is retrained with the Issued Item. If M46 step 4 (the first full training) has not run yet, that training simply includes it.
- **As built (M47 step 2):** `issuedItem` in each Sect of `paths.json` (Sword: Rusty Jian at cells 1,2 and 1,3; Mage: Fireball Scroll top left; Alchemy: Fire Pill; Formation: Command Flag). Content validation requires one per Sect: a damage-dealing Base Item of the Sect's boosted Type on starting cells. The Run logs it as found.
- **Measured (300 Runs per Sect, seed 1, all Items; before → with the Issued Item):**

  | | Sword | Alchemy | Mage | Formation | Spread |
  |---|---|---|---|---|---|
  | Expert | 67.3 → **77.0** | 58.3 → **75.7** | 65.0 → **80.3** | 60.3 → **75.3** | 9.0 → 5.0 |
  | Novice | 14.0 → **21.7** | 17.7 → **25.3** | 11.0 → **28.0** | 19.7 → **22.3** | 8.7 → 6.3 |
  | New player (Novice Sword, starting Items) | 2.3 → **5.0** | | | | |

  Novice moves into its 20 to 30% target in every Sect and the spreads narrow, but Expert goes past the 75% stretch in every Sect. Under the Novice-first rule this is left for the developer: no content is retuned in this step. The new player stays far under its 15% floor, as before.

### Step 3: the tutorial

Replaces the four-tip banner of section 11 and 14h.
- **Guided first Run:** starts on the first Begin Run (the Sword Disciple), and again from Settings' replay. A **Skip tutorial** button ends the scripting and the Run goes on on its normal seed. Rewards, Insight and the Collection Log are normal.
- **Rounds 1 to 3 are scripted** in `tutorial.json` (content, checked for determinism in `GameCore`): R1 buy and drag, rotate and fight with the Issued Rusty Jian, against an easy scripted enemy; R2 a Whetstone in the shop to teach Refinement into Honed Jian, then a second Weapon to teach a Line; R3 the Storage Ring, selling and Seal. After R3 the seed plays on as usual.
- **First-time tips:** a tip the first time each later topic comes up: buying cells, Breakthroughs, the Fortuitous Encounter, Bosses, the Treasure Pavilion and Statuses.
- **Other Sects:** one tip on the first Round of each Sect's first Run, explaining its grid rule and linking to the Sect details Info tab.
- **As built (M47 step 3):** `Content/tutorial.json` holds the Sword script: seed 1, the shop offers and enemies of Rounds 1 to 3 (Wild Boar, Fang Wolf, an Outer Disciple), ten steps, and the first-time tip texts. A step ends on a Run action (buy, rotate, fight, Refine, store, sell, Seal), on a held state (a Line in the Backpack) or on **Got it**; steps already true advance at once. A scripted Round has no Rival (Round 2 is the first Rival Round), so the guided Run meets its Rival first at the next Rival Round. Content validation checks the script (Sword Items only, Base Items, no Boss Round, every tip written). Settings keeps `guidedRunDone` and the tips already seen; saves from before M47 that had finished the old four tips count the guided Run as done.

### Step 4: the Evolved Item redesign

Today most Evolved Items are drawn as their ingredients side by side, one per cell (M32), and many L, T and P shapes have no reason in the object.
- **The object first:** each Evolved Item is **one new object** in which a trait of each ingredient shows as a feature (for example, Phoenix Edge as a blade whose guard is a pair of flame wings), with both Elements' colors where they differ. A player should be able to guess the Recipe from it.
- **The shape follows the object.** Footprints may change, within these rules: the **cell count stays the same** (so the M32 power raise holds), it covers more cells than its Vessel and no fewer than its Reagent, it fits the start area once rotated, and **no line is longer than 4** (5-cell Items stay P-shaped or 2 by 3 minus a corner). Most blades are expected to become lines.
- **All 60 Evolved Items**, one Sect per sub-step, **Sword first**. Each sub-step starts with a draft table (concept, how each ingredient shows, shape) for the developer's sign-off, like `docs/m32-item-sizes-draft.md`, then the art at Lantern resolution (ADR 0011).
- **As built, Sword (2026-12-09):** the draft is `docs/m47-sword-evolved-draft.md`, signed off by the developer after three rounds (Thunderclap Saber became the Hawk-beak saber, Mountain Cleaver's mountain spine moved to the left over the handle, Tribulation Saber kept its cloud and took Thunderclap's hawk hilt). Concepts are in `docs/concept-art/m47/`. `tools/lantern_evolved_sword.py` draws the 15 in Lantern pixel at 80 pixels to a cell, redrawn at 64 and cleared outside the footprint; `tools/make_sheets.py` takes it, and only those 15 sheets changed. Every footprint stayed, so no numbers changed. Checked in the iOS Simulator on an iPhone 15 Pro Max.
- **Signed off, Alchemy, Mage, Formation and the shared Items (2026-12-09):** the drafts are `docs/m47-alchemy-evolved-draft.md`, `docs/m47-mage-evolved-draft.md`, `docs/m47-formation-evolved-draft.md` and `docs/m47-shared-evolved-draft.md` (Greater Healing Pill, Black Tortoise Shell and Jade Fortune Charm, which no Sect owns), drawn by `tools/concept_evolved_others.py`. All 45 were approved after one redraw round: Frostfire Scroll became a scroll unrolled onto the floor that ends in the Frost Lotus, Guardian Qilin a seated qilin with the War Banner as its saddle cloth, and Storm Banner the flag with its thundercloud beside its top. Storm Banner is the one footprint change: L to r, the same 3 cells turned, so no numbers change. The Lantern drawings for these follow, one sub-step per Sect.
- **As built, Alchemy and the shared Items (2026-12-09):** `tools/lantern_evolved_alchemy.py` draws the 14 Alchemy Evolved Items and the 3 no Sect owns in Lantern pixel, from the signed-off concepts; `tools/lantern_evolved.py` holds the parts the three remaining Sects share (the redraw at 64 with clearing outside the footprint, the contact sheet, pills, bolts, flames, scrolls, flags, clouds). `tools/make_sheets.py` takes it, and only those 17 sheets changed. Every footprint stayed, so no numbers changed.
- **As built, Mage (2026-12-09):** `tools/lantern_evolved_mage.py` draws the 14 Mage Evolved Items in Lantern pixel from the signed-off concepts. `tools/make_sheets.py` takes it, and only those 14 sheets changed. Every footprint stayed, so no numbers changed.
- **As built, Formation (2026-12-09):** `tools/lantern_evolved_formation.py` draws the 14 Formation Evolved Items in Lantern pixel from the signed-off concepts, and only those 14 sheets changed. Storm Banner's footprint turned from L to r in `Content/items.json`, with its fallback sprite in `Content/sprites.json` and its one Rival placement in `Content/rivals.json` (now rotation 3, so it holds the same cells). The Simulator on the same seeds, 300 Formation Runs each: Expert 75.3% and Novice 22.3%, with 0 Runs changed. The trained Learned Expert weights now warn that the content hash changed.

## 14ac. M48 decisions: per-Sect Recipes for the shared Items

Decided with the developer on 2026-12-11. The reviewed table is `docs/m48-shared-recipes-draft.md`.

### Rules

- **Every shared Item has its own Recipe on every Sect** (14k). Before M48 only the Whetstone did. The 37 missing pairs each get a Recipe: Sword 5, Alchemy 11, Mage 10, Formation 11.
- **New Evolved Items:** every Recipe makes a new Evolved Item; no result is shared between Sects, since each has a Sect ingredient (see "Decisions after review" below for when a result may be shared).
- **Vessel and Reagent:** the Sect's own Item is the Vessel and the shared Item the Reagent. Most results take the Sect's boosted Type, so the shared Item feeds the Sect's grid rule.
- **No new mechanics:** only effects, conditions and relations that already exist.
- **Count:** 97 Recipes and 97 Evolved Items when all four Sects are done.
- **Art:** each Sect ships with **temporary sprites** in `tools/make_sprites.py` (`M48_ITEMS`), pasted from the Vessel's and Reagent's drawings in the new footprint as M32 did. The Lantern drawings follow, from concept sheets the developer approves, after all four Sects are in.
- **Order:** one PR per Sect: Sword, Alchemy, Mage, Formation. Each has the JSON, the content test and a Simulator pass. `testEachSectHasItsOwnRecipeForEverySharedItem` lists the Sects done so far.

### As built, Sword (2026-12-11)

- **Content:** 5 Recipes and 5 Evolved Items as in the table: Mending Needle, Ironhide Pike, Tidal Glaive, Shellback Greatsword, Coin Sword. The two spears lie flat (3 cells in a row), like the Iron and Glacier Spears.
- **Tuning (Simulator, paired with `main` on the same seeds):** the table's numbers raised Sword Expert by **10.5 points** (200 Runs), nearly all from the Ironhide Pike's opening shield, which turned a 2-Stone consumable into a shield every battle. Changed **(tune)**:
  - **Ironhide Pike:** the opening shield 1.5x is now **Below half: shield 1.0x**, and damage is **1.3x** (was 1.2x).
  - **Mending Needle**, **Tidal Glaive**, **Shellback Greatsword** and **Coin Sword** keep the table's numbers.
- **Result (400 Runs each):** Expert **81.5%** against `main`'s 78.0% (+3.5, interval -0.3 to +7.3) and Novice **19.8%** against 22.2% (-2.5, interval -5.2 to +0.2). Neither change is clear. Novice now sits just under its 20 to 30% target: it stumbles into the Pike and Needle Recipes, giving up a Ghost Needle (HIGH) or an Iron Skin Pill (HIGH) for them. Raising the Needle's heal to 0.015x brought Novice to 21.2% but Expert to +7.0, so it was left at 0.01x.

### As built, Alchemy (2026-12-11)

- **Content:** 11 Recipes and 11 Evolved Items as in the table, 9 of them Pills, so they join Clusters and echo.
- **Tuning (Simulator, paired with `main`):** the table's numbers raised Alchemy Novice by **11.5 points** to 34.5% (200 Runs), above its target. Removing one Recipe at a time showed most of it came from three Pills whose poison and burn every echo copies (poison never fades). Changed **(tune)**:
  - **Spirit Dew Pill:** shield **0.5x** (was 0.7x), poison **1** (was 3).
  - **Withering Vine Pill:** poison **4** (was 8).
  - **Golden Crow Pill:** burn **2** (was 3).
- **Result (400 Runs each):** Novice **28.0%** against `main`'s 25.5% (+2.5, interval -1.5 to +6.5), inside its target. Expert **77.2%** against 76.2% (+1.0, interval -3.9 to +5.9). Neither change is clear.

### As built, Mage (2026-12-11)

- **Content:** 10 Recipes and 10 Evolved Items as in the table, 8 of them Scrolls, so their adjacent rules reach 3 cells.
- **Tuning (Simulator, paired with `main`):** the table's numbers raised Mage Expert by a clear **5.2 points** (400 Runs). Removing one Recipe at a time traced it to two cheap Scrolls. Changed **(tune)**:
  - **Frozen Dew Scroll:** damage **0.7x** (was 0.8x), shield **0.4x** (was 0.5x).
  - **Firebird Scroll:** damage **0.9x** (was 1.0x), burn **1** (was 2). Its Fire synergy reaches 3 cells on Mage.
  - A first cut (0.6x and 0.3x, 0.8x and burn 1) went too far: Novice -4.2, Expert -2.5.
- **Result (400 Runs each):** Novice **24.8%** against `main`'s 27.0% (-2.2, interval -6.6 to +2.1), inside its target. Expert **82.8%** against 81.0% (+1.8, interval -2.8 to +6.3). Neither change is clear.

### As built, Formation (2026-12-11)

- **Content:** 11 Recipes and 11 Evolved Items as in the table, 8 of them Flags. With this PR every shared Item has a Recipe on every Sect: **97** Recipes in all.
- **Tuning (Simulator, paired with `main`):** the table's numbers raised Formation Novice by a clear **5.5 points** to 29.8% (400 Runs), at the top of its target. Removing one Recipe at a time showed it spread over three Flags. Changed **(tune)**:
  - **Cutting Wind Pennant:** damage to all **0.5x** (was 0.6x).
  - **Ember Crow Banner:** burn **3** (was 4).
  - **Creeping Vine Banner:** heal **0.03x** (was 0.04x).
- **Result (400 Runs each):** Novice **26.5%** against `main`'s 24.2% (+2.2, interval -1.8 to +6.3), inside its target. Expert **75.8%** against 76.5% (-0.8, interval -5.7 to +4.2). Neither change is clear.
- **Checked in the app** (iPhone 15 Pro Max): the Collection Log lists all 37 new Recipes, and their overlays show the temporary sprites and effect text.

### Lantern art (2026-12-11)

- **Concepts:** `tools/concept_m48.py` drew each of the 37 Items as one new object (`docs/concept-art/m48/m48-<sect>.png`). The developer asked for two redraws, the Coin Sword (its hilt was hidden) and the Fox Pearl Pill (now a whole fox with its pearl in its mouth), then approved all 37.
- **Drawings:** `tools/lantern_m48.py` draws them in Lantern, at 80 pixels to a cell and redrawn at 64, cleared outside the footprint, like the M47 Evolved Items. `tools/make_sheets.py` takes the game's sheets from it. The 16-pixel `M48_ITEMS` drawings stay as the fallback. Contact sheet: `docs/concept-art/m48/m48-lantern-items.png`.
- Two drawings changed from their concept while being drawn: the Iron Mane Lion's face and seated body were redrawn so it reads as a guardian lion, and the Shellback Greatsword's shell was moved aside so its wrapped grip and gold guard show.

### Decisions after review (2026-12-12)

- **Sword Novice at 19.8% is accepted for now.** A full balance pass across all four Sects is needed later to account for the 37 new Items; that pass also takes up the Expert rates already above the 75% ceiling on `main`.
- **Shared results:** an Evolved Item may be shared between Sects only if both of its ingredients are shared Items. Any Recipe with a Sect ingredient makes an Item unique to that Sect. This matches today's content: the shared-plus-shared results (Greater Healing Pill, Black Tortoise Shell, Jade Fortune Charm) are already open to every Sect, and none of the 37 M48 Recipes uses two shared Items, so all 37 stay unique and nothing changes in `GameCore`.

---

## 14ad. M49 decisions: the Celestial Orrery, Immortal Jade, Fate Lots and the Daily Check-In

Decided with the developer on 2026-12-15. All numbers are **(tune)**. One PR per step, in this order.

### M49a: the Celestial Orrery

- **The problem:** the Orrery is made from a Star Chart (Vessel) and a Resonance Focus (Reagent), but only keeps auras. The Reagent's "fire adjacent Scrolls" is lost, so making it can feel like a step down.
- **Change:** the Orrery fires adjacent **Scrolls** on a cooldown of about **3.9s** (the Resonance Focus's), so its trigger becomes cooldown, not passive. Its two auras (adjacent Scrolls, adjacent Lightning Items) drop from +25 to about **+15** power, so it is a combined upgrade rather than the sum of both ingredients.
- **Scope:** this Item only. There is no general rule that an Evolved Item keeps its Reagent's effect.
- **Balance:** a Simulator pass, paired with `main`. Mage Expert is already above its ceiling (14ac), so the auras or cooldown give way first if it rises.
- **As built (2026-12-15):** cooldown **3.9s**, fire adjacent Scrolls, auras **+15** and **+15**, as decided. Simulator, Mage, 400 Runs each, paired with `main`: Expert **82.5%** against 82.8% (-0.2, interval -1.1 to +0.6, 3 Runs changed) and Novice **24.8%** against 24.8% (no Run changed). The Orrery is rare (held in 46 Expert battles), so nothing else was tuned. Its Worth is now x1.12 of its Tier budget.

### M49b: Immortal Jade

- **Immortal Jade** is a second meta currency, kept between Runs like Insight and never earned or spent inside a Run. Spirit Stones stay the in-Run currency only.
- **It buys cosmetics:** Skins cost **60 Jade** (were 60 Insight). Backpack themes are sold in the **Wardrobe** for **30 Jade** each, since the Daily Check-In no longer gives them.
- **It comes from** the Daily Check-In (M49d) and Fate Lots (M49c).
- **Insight** still buys Items, Cultivators (80) and Fate Lots.
- **Saves:** Skins and themes already owned stay owned. Jade is a new field in `meta.json`.
- **As built (2026-12-15):** `immortalJade` in `meta.json` (optional, no schema bump), `price` on each theme in `cosmetics.json`. The Themes screen is gone: the **Wardrobe** lists the Backpack themes above the Skins, with Use or Buy, and shows Jade in place of Insight. The main menu shows Insight and Jade side by side. Checked in the app (iPhone 15 Pro Max): bought Jade Dawn for 30 Jade and it was put on at once.

### M49c: Fate Lots

- **A Fate Lot** is one random draw from one Sect's own pool. A pool holds that Sect's 3 non-Disciple Cultivators, its 4 Skins and Jade.
- **Price:** **10 Insight** a draw. Only unlocked Sects can be drawn from, as with buying a Cultivator.
- **Odds:** Cultivator **10%**, Skin **30%**, Jade **60%** (a random **5 to 15**). Owned Cultivators and Skins stay in the pool, so the odds never shift unseen.
- **Pity:** the **10th** draw in a row on a Sect without a Cultivator gives one. The count is kept per Sect.
- **Duplicates:** a Skin already owned becomes **20 Jade**; a Cultivator already owned becomes **40 Jade**.
- **Alongside, not instead:** Cultivators can still be bought directly for 80 Insight. Drawing pays more on average (at worst 100 Insight for a random Cultivator plus Skins and Jade); buying directly pays for choosing.
- **Determinism:** draws use a seeded generator whose state is stored in `meta.json`, never the system generator, so `GameCore` stays deterministic and testable.
- **As built (2026-12-15):** `fateLot` in `balance.json`; the generator state and the pity counts live in `meta.json` (optional fields). The app seeds the generator once with the system generator; every draw after that comes from `GameCore`. The pool is read from the content, so it is every non-Disciple Cultivator of the Sect (the **Mage Sect has 4**, not 3) and every Skin of its Cultivators. A **Fate Lots** button on the main menu opens one card per Sect, with its Cultivators (dimmed until owned), the draws left until a Cultivator is sure, and Draw; a sheet shows the prize. Checked in the app: a Sword draw gave a Skin already owned, which became 20 Jade.

### M49d: the Daily Check-In

- The **7-day cycle** stays, and missing a day still does not reset it.
- Days **1, 2, 4 and 5** give **5, 5, 8 and 10 Insight**.
- Days **3 and 6** give **10 Immortal Jade** each.
- Day **7** gives **one free Fate Lot** from an unlocked Sect the player picks. It replaces the Backpack theme and the 20-Insight fallback.
- **Effect:** check-in Insight falls from 48 to 28 a week; the 20 Jade a week now pays for cosmetics.
- **As built (2026-12-15):** `checkInRewards` in `balance.json` lists all 7 days (it replaces `checkInInsight` and `checkInFallbackInsight`). A free Fate Lot waits in `meta.json` and is used before Insight on whichever Sect the player draws next; the Fate Lots screen then shows **Free** on every card. The check-in sheet shows each day's reward, and day 7 offers to open the Fate Lots. Checked in the app: day 3 gave 10 Jade. Day 7 is covered by unit tests only.

## 14ae. M50 decisions: the web app

Decided with the developer on 2026-12-15.

- **Dao Pack also plays in a web browser**, with every screen the iPhone app has: the main menu, Sect select and Cultivator sheets, the Round with drag, hold and double-tap, battles with the debrief and Rival reveal, Encounters, Breakthroughs, the Region Map, the Collection Log, the Wardrobe, Fate Lots, the Daily Check-In and Settings.
- **One copy of the rules:** `GameCore` runs in the page as WebAssembly (ADR 0014). The page only draws what the bridge sends and forwards the player's actions, as the SwiftUI app does.
- **Saves** live in the browser's local storage, in the same versioned JSON as the app. They are separate from the iPhone's saves; there is no sync.
- **Web-only controls:** on a computer the mouse drags, and **R** rotates the Item being dragged. A fight pauses when the tab is hidden and resumes after a reload.
- **Hosting:** built locally with `tools/build_web.sh` and served as static files. A GitHub Actions workflow builds it in the `swift:6.4.3` image and publishes it to GitHub Pages on every push to `main`. Every file URL carries a build-hash `?v=` query, so after a deploy the page, engine and content are fetched fresh together rather than mixed with files from the 10-minute Pages cache.

## 14af. M51 decisions: locked Skins, a web layout that fits, and Scenes

Decided with the developer on 2026-12-21. One PR per step, in this order.

### M51a: Skins need their Cultivator

- **A Skin can only be bought once its Cultivator is owned.** This reverses 14y, on both the iPhone and the web.
- **Shown, not hidden:** a locked Skin is dimmed in the Wardrobe and on the Skins tab, with a lock and "Requires" its Cultivator in place of the price.
- **Fate Lots are unchanged:** a draw can still give a Skin before its Cultivator, so the odds never shift. That Skin, and any bought before this change, stays owned and is worn once the Cultivator joins.

### M51b: the web app fits its window

- **Upright phones** (down to 375x667): the whole Round screen fits without scrolling, tutorial tips included. A short screen first loses spacing, then long tips are cut to one line. Reroll and Fight never leave the screen.
- **Phones on their side:** a "Turn your phone upright" message, and a fight pauses behind it.
- **Wide windows** (at least 900x520): the Round shows the Backpack on the left and everything else on the right; a battle shows a large arena beside the Backpack; menus and sheets are centered panels.
- **Between the two**, such as an upright tablet: the phone column, a little wider.
- **As built (2026-12-21):** `web/js/viewport.js` alone decides which layout shows. A script played Runs at 375x667, 393x852, 768x1024, 1000x540, 1024x768 and 1440x900 and no Round, Region Map, Encounter or summary screen scrolled; the two sizes played longest (375x667 and 1000x540) also covered Breakthroughs and the Treasure Pavilion.

### M51c: Scenes

- **A Scene** is the picture behind a screen that shows where the Cultivator is. Cosmetic only, on the web first and then on the iPhone, from one shared set of images listed in `Content/`.
- **Thirteen drawings:** the 6 Regions, the 5 Fortuitous Encounters, the Treasure Pavilion and, for the menus, a sect gate at night. Each Region also has a **Boss version**: the same drawing under another light and weather.
- **When each shows:** the Boss version for the whole Boss Round, shop included, and for Endless Bosses. A Rival is fought in the Region's own Scene. The Ancient Tomb's guardian is fought in the tomb. The Pavilion's Scene lasts while its offers are open. Breakthroughs, victory and the Run summary show the current Region.
- **How strongly:** full in battles, Encounters, the Region Map and the main menu; dimmed behind the Round and the list screens, with solid panels under text.
- **Backpack themes** keep their panel, cell and accent colors, and lightly tint the Scene.
- **Motion:** still images with a short fade at first. One light effect per Scene comes last, and respects reduced motion.
- **Concept art first:** the Bamboo Sea and its Boss version, for the developer's approval before the rest are drawn. `tools/lantern_scenes.py` draws each Scene at 640 x 400; output and in-game previews in `docs/concept-art/m51/`.
- **Listed in content:** `Content/scenes.json` names every Scene and the menus' one, and each Region names its `scene` and `bossScene`. `tools/make_scenes.py` writes all the images to `Content/scenes/`. `Run.sceneID` picks the one to show, so both apps agree.
- **The storm clears:** the Boss version ends when the Boss is beaten, so the Breakthrough shows the ordinary Region. A Run lost to the Boss keeps the Boss version. A battle being watched stays in the place it was fought.
- **In a battle** the Scene is at full strength inside the arena, and dimmed around it. Names and numbers get a dark edge, to read on snow as well as at night.
- **The title screen's** focus is the sect gate, in place of the 🎒.
- **Encounters:** the Scene changes when the Encounter is entered; the Round before it still shows the Region. The Region Map always shows the Region, even while the Pavilion is open.
- **On the iPhone** the Scenes, their strengths and their tints are the same as on the web, from the same images.
- **Ambience:** each Scene has one light movement over it: lantern motes, leaves, rain, mist, fireflies, glints, petals, embers, snow, ghost lights or dust, and a fiercer one in most Boss versions. `scenes.json` describes each as small pieces with a size, colors and speeds, so a new one needs no code.
- **Where it moves:** only where the Scene shows in full (battles, Encounters, the Region Map, the title screen). Behind the Round and the lists the Scene is still, to keep text calm and save power. It redraws 15 times a second, and reduced motion turns it off.

---

## 14ag. M52 decisions: standing on the ground

The arena's layout predated the Scenes: it stacked enemies in equal rows, so the top one stood in the sky. Settled with the developer on 2026-12-21, from mockups. Looks only: nothing here changes a battle.

- **Placement:** everyone stands on the Scene's ground. The enemy in front, the one Items hit next, is nearest the Cultivator and lowest on the screen; the others stand behind on a loose diagonal, each step back about 10% smaller. Nobody stands lower than 85% of the arena, where the marsh has water.
- **Stepping forward:** when the enemy in front falls, those behind move up a place over 0.6 s of battle time, so it follows the speed and stops with a pause. The fallen enemy moves back in the same time, to the place they left, so nobody stands on it (settled 2026-12-22).
- **Size:** each enemy has a `size` in `enemies.json`, next to the Cultivator, who is 1: Lesser Imps and Spirit Wisps 0.75, small beasts and ghosts 0.85, people 1, large demons and beasts 1.05 to 1.15, Stone Golem, Bronze Sentinel and Taotie 1.2, every Boss 1.5.
- **Shadows:** a flat pixel shadow under everyone. Spirit Wisps, Weeping and Hungry Ghosts, the Heavenly Tribulations and the mirror Bosses hover (`hovers`) and bob gently, still under reduced motion.
- **Names and health bars** sit above heads, the number inside the bar, moved apart so that they never overlap. Statuses, shield and armor show at the feet.
- **The fallen** lie behind everyone still standing, the latest nearest. Their name and bar fade away and the body dims to 45%.
- **As built:** `GameCore`'s `ArenaLayout` places everyone from the arena's size and the battle tick, and both apps draw what it says (the page asks through the bridge). `tools/make_sheets.py` measures where each drawing sits in its frame (`body`, `fallen` in `sheets.json`), so feet touch the ground. A test checks every fight in the game in six arena sizes.

## 14ah. Encounter Items and the Fate Lot draw

Asked for by the developer on 2026-12-29.

- **Check before choosing:** every Encounter option that gives an Item (Hermit's Gift and the Ancient Tomb) shows the Item at its side, with **Info**. Tapping it opens the Item info overlay (14k, M15), with no Sell or Seal. It works on options that are blocked too. The row of Items at the top of Hermit's Gift is gone, since each option now has its own.
- **Hermit's Gift never repeats an Item.** Each Sect has only 1 or 2 Tier 3 Base Items, so late in a Run the 3 offers for health were often copies of one Item. Now each Item is offered once, and Evolved Items of the same Tier that the Treasure Pavilion could sell fill the places left. If those run out too, fewer than 3 are offered: at Tier 3 that is 2 for Sword, Mage and Formation and 3 for Alchemy, because last steps of a Recipe chain must still be crafted (kept by the developer on 2026-12-29). The cost stays 20% of maximum health.
  - Simulator, 150 Runs per Sect, before and after. Expert: Sword 86.0% to 84.0%, Alchemy 76.0% to 76.0%, Mage 80.7% to 80.0%, Formation 73.3% to 73.3%. Novice: Sword 14.0% to 15.3%, Alchemy 25.3% to 25.3%, Mage 26.0% to 26.7%, Formation 24.7% to 22.7%. Nothing was tuned.
- **Drawing a Fate Lot** plays a short animation: a cup of lots is shaken, one rises, then the prize shows. A tap skips it, and reduced motion leaves it out. It gives nothing away early, and the totals behind it change only at the reveal. The prize is saved before it starts.

---

## 15. Success criteria

**First playable**

- A full Run takes **10 +/- 2 minutes**.
- The simulator shows the Sword Sect winning **about 40 to 60%** of Runs with a reasonable build heuristic.
- **No crashes** across 1,000 simulated Runs.
- The developer can finish a Run **without reading documentation**.

**Full game**

- From M44 (14z): every Sect's **Disciple wins about 25% (20 to 30%) as Novice and 60 to 70% (at most 55 to 75%) as Expert**, with every Item unlocked. The four Sects are within **10 points** of each other under each of those Play Styles. Novice's target comes first.
- Bought Cultivators win **2 to 10 points** more than their Sect's Disciple under Expert.
- (Until M44: all four Sects within 10% win rate of each other, averaged over all Play Styles, 14r.)
- The developer **voluntarily opens the game several times a day for two weeks**.

---

## 16. Post-launch ideas (not committed)

Daily seed Run, achievements, branching paths on the Region Map (14p), additional Sects (beast tamer, body cultivation), more cosmetics, a light story layer beyond flavor text, Android port.

From M11 (see 14j):

- **Skins:** the 16 looks of M28 and M29b became Cultivators (14y). Per-Cultivator Skins come with the art overhaul (M38 and later).
- **Per-Sect starting stats:** replaced by per-Cultivator stats (14y).
- A **Boss battle** music track, and a Shop track per Region. Planned for M42 (14z).
- Teaching the Simulator's auto-player to **Seal**, then a balance pass. Planned for M41 and M44 (14z): no Seal limit.

---

## Appendix A: Draft sample Items (Sword Sect first playable)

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

Target for the first playable: 25 Items, with about 8 to 10 neutral Items that work in any Sect.
