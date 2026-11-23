# Cultivator Backpack Auto-Battler (working title)

A solo, offline, iOS-only roguelike auto-battler for personal enjoyment. The player arranges Items in a Backpack grid between fights, and the Cultivator fights automatically based on that arrangement.

## Language

### Run structure

**Run**:
One attempt from start to finish, about 10 minutes long, made of 12 Rounds. Ends in a win, a loss, or a cash-out.
_Avoid_: Game, session, match

**Round**:
One cycle of shop, arrange, then auto-battle within a Run.
_Avoid_: Turn, wave, level

**Region**:
A themed stretch of 4 Rounds with its own enemies, its own Boss and a shop that favors one Element. A Run crosses three Regions, and Endless keeps cycling through them.
_Avoid_: Area, zone, level, world, realm

**Signature Enemy**:
An enemy found only in one Region, unique to its theme.
_Avoid_: Elite, rare spawn

**Boss**:
The enemy that ends a Region: Rounds 4, 8 and 12, and every 4 Rounds in Endless.
_Avoid_: Elite, miniboss

**Endless Boss**:
A Boss fought in Endless that combines two Boss mechanics and grows stronger each time it returns.
_Avoid_: Super boss, raid boss

**Endless**:
The optional continuation after Round 12 with uncapped enemy scaling, where the player may cash out after any Round.
_Avoid_: Infinite mode, survival

**Cash Out**:
Voluntarily ending a Run to keep its rewards.
_Avoid_: Quit, retire

### Building

**Cultivator**:
The player's hero, who fights automatically using the Items in the Backpack.
_Avoid_: Hero, avatar, character

**Backpack**:
The grid in which the player places Items. Position and adjacency determine Item effects.
_Avoid_: Inventory, board, grid

**Item**:
A placeable object that occupies Backpack cells and triggers effects during battle on a cooldown.
_Avoid_: Gear, equipment, card

**Storage Ring**:
A few slots beside the Backpack that hold Items the player owns but is not using. Items in it take no Backpack space and do nothing in battle.
_Avoid_: Stash, bench, holding area, inventory

**Legal Arrangement**:
A Backpack in which no Items overlap and every Item sits wholly on unlocked cells. A battle can only start from one.
_Avoid_: Valid layout, locked-in board

**Tier**:
An Item's power level. Three identical Items of the same Tier are Refined into one Item of the next Tier.
_Avoid_: Rarity, level, grade

**Element**:
A tag on an Item: Fire, Water, Wood, Metal, Earth or Lightning. Synergies and countering reference it.
_Avoid_: Affinity, school

**Type**:
A tag on an Item: Weapon, Charm, Pill, Beast, Flag or Scroll. Each Path favors one Type.
_Avoid_: Category, class

**Status**:
A lasting condition on a Cultivator or enemy during battle, such as burn, shield or armor, shown as a badge with its stack count.
_Avoid_: Buff, debuff, condition, aura

**Seal**:
To mark a shop offer so it stays in the shop through rerolls and new Rounds, with its Tier and price, until it is bought or unsealed.
_Avoid_: Lock, freeze, hold, reserve

**Spirit Stones**:
The in-run currency earned from fights and spent in the shop on Items, rerolls and Backpack cells.
_Avoid_: Gold, coins

**Insight**:
The meta currency earned across Runs and spent on unlocks.
_Avoid_: XP, gems

**Refinement**:
Combining Items into a stronger or evolved Item, either by Tier or by Recipe.
_Avoid_: Merge, upgrade, fuse

**Recipe**:
A specific combination of two different Items that Refines into an evolved Item when they are placed side by side. Discovered through play.
_Avoid_: Combo, formula

**Evolved Item**:
An Item made only by a Recipe. It is never sold in the shop and is never a Recipe ingredient.
_Avoid_: Fused item, legendary

### Paths and progression

**Path**:
A class chosen at the start of a Run that changes how the Backpack grid works. Four at launch (Sword, Alchemy, Formation, Mage). Sword is unlocked from the start, the rest are locked.
_Avoid_: Class, build, archetype

**Line**:
The Sword Path's grid rule: a chain of Items side by side in a row or column, each sharing a tag with the one it touches. Every Item in a Line grows stronger.
_Avoid_: Chain, combo, row bonus

**Cluster**:
The Alchemy Path's grid rule: a connected group of Items that all share one tag. Every Item in a Cluster grows stronger, and when a Pill fires, the Pills connected to it fire too.
_Avoid_: Group, blob, pile

**Range**:
How far a Scroll's adjacent rules reach on the Mage Path, counted in steps from cell to cell. Plain adjacency is a Range of 1.
_Avoid_: Radius, reach distance

**Head Start**:
The part of an Item's cooldown already charged when a battle begins on the Mage Path. It is largest in the top-left corner and shrinks with each step away.
_Avoid_: Initiative, pre-charge

**Pattern**:
The Formation Path's grid rule: a named arrangement of Flags (Diagonal, Ring or Mirror) that grants a fixed bonus. Each Pattern counts at most once.
_Avoid_: Shape, formation bonus, array

**Breakthrough**:
A mid-Run moment after Rounds 4 and 8 where the player reshapes the Backpack grid.
_Avoid_: Level-up, evolution, ascension

**Boon**:
One of three random Path-flavored upgrades offered at each Breakthrough, of which the player picks one.
_Avoid_: Perk, blessing, talent

**Rival**:
A scripted opposing Cultivator fought at milestone Rounds, using a real build the player could make.
_Avoid_: Ghost, PvP opponent

**Collection Log**:
The persistent record of every Item and Recipe the player has discovered.
_Avoid_: Codex, bestiary

**Daily Check-In**:
A reward granted once per calendar day for opening the game, giving currency and cosmetics only, never power.
_Avoid_: Login bonus, streak reward

**Skin**:
An alternate look for one Path's Cultivator, covering every Pose. Cosmetic only.
_Avoid_: Outfit, costume

### Presentation

**Pose**:
One of the looks every Cultivator and enemy sprite must have, such as idle, attack, hit, slain, victory or afflicted.
_Avoid_: Animation state, frame, sprite state

**Body Type**:
A shape that several characters share, such as a robed figure or a four-legged beast, so their Poses can be drawn the same way.
_Avoid_: Rig, skeleton, archetype, template
