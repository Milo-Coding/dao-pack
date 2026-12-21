# Cultivator Backpack Auto-Battler (working title)

A solo, offline roguelike auto-battler for iOS and the web, made for personal enjoyment. The player arranges Items in a Backpack grid between fights, and the Cultivator fights automatically based on that arrangement.

## Language

### Run structure

**Run**:
One attempt from start to finish, about 14 minutes long, made of 18 Rounds. Ends in a win, a loss, or a cash-out.
_Avoid_: Game, session, match

**Round**:
One cycle of shop, arrange, then auto-battle within a Run. A Fortuitous Encounter Round replaces all three with the Encounter.
_Avoid_: Turn, wave, level

**Region**:
A themed stretch of 6 Rounds (four fights, one Fortuitous Encounter and its Boss) with its own enemies and a shop that favors one Element. A Run crosses three Regions, one picked from each of three slots, and Endless visits Regions at random.
_Avoid_: Area, zone, level, world, realm

**Fortuitous Encounter**:
The one Round in each Region that has no shop and no ordinary battle. The player faces a chance event instead, such as a hermit's gift or a spirit spring, and chooses how to respond. Some options trade health for a bigger reward, and some can end the Run.
_Avoid_: Event, random event, mystery room

**Signature Enemy**:
An enemy found only in one Region, unique to its theme.
_Avoid_: Elite, rare spawn

**Boss**:
The enemy that ends a Region: Rounds 6, 12 and 18, and every 6 Rounds in Endless.
_Avoid_: Elite, miniboss

**Endless Boss**:
The Boss that ends each pass through a Region in Endless: that Region's Boss, grown stronger, with a second Boss's mechanic added.
_Avoid_: Super boss, raid boss

**Endless**:
The optional continuation after Round 18 with uncapped enemy scaling, where the player may cash out after any Round.
_Avoid_: Infinite mode, survival

**Cash Out**:
Voluntarily ending a Run to keep its rewards.
_Avoid_: Quit, retire

### Building

**Cultivator**:
One of the named heroes the player can play, who fights automatically using the Items in the Backpack. Each Cultivator belongs to one Sect and has their own stats and Innate. Every Sect starts with its Disciple; the other Cultivators are bought with Insight or won from Fate Lots.
_Avoid_: Hero, avatar, character

**Innate**:
A Cultivator's one special ability, stated in one sentence, such as more power for one Element, a chance to apply a Status on hit, or starting each battle with Status stacks.
_Avoid_: Talent, perk, passive, trait

**Qi**:
The Cultivator's attack strength. Item damage is stated as a multiple of it, such as "1.5x Qi".
_Avoid_: ATK, attack, power, cultivation base

**Defense**:
The Cultivator's guarding strength. Item shields are stated as a multiple of it, such as "0.8x Defense".
_Avoid_: DEF, armor (that is a Status), block, toughness

**Backpack**:
The grid in which the player places Items. Position and adjacency determine Item effects.
_Avoid_: Inventory, board, grid

**Bought Cell**:
A locked Backpack cell bought in the shop with Spirit Stones. It stays unlocked for the rest of the Run.
_Avoid_: Purchased tile, expansion slot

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
An Item's fixed grade, from 1 (Mortal) to 6 (Immortal), shown as stars and a frame color. Base Items are Tier 1 to 3; a Recipe's result is above both its Vessel and its Reagent, and one or two Tiers above its Vessel. A higher Tier shows mostly in what an Item does, not in bigger numbers.
_Avoid_: Rarity, rank, level, grade, star level

**Base Item**:
An Item that is not made by a Recipe. Only Base Items are sold in the ordinary shop.
_Avoid_: Basic item, common item, raw item

**Issued Item**:
The one Base Item a Sect gives its Cultivator at the start of every Run, already in the Backpack: a basic damage Item of the Sect's boosted Type. It is an ordinary Item from then on.
_Avoid_: Starter item, starting Item (that means the Items unlocked in the shop from the start), free item

**Element**:
A tag on an Item: Fire, Water, Wood, Metal, Earth or Lightning. Synergies and countering reference it.
_Avoid_: Affinity, school

**Type**:
A tag on an Item: Weapon, Charm, Pill, Beast, Flag or Scroll. Each Sect favors one Type.
_Avoid_: Category, class

**Status**:
A lasting condition on a Cultivator or enemy during battle, such as burn, poison, stun, chill, weaken, shield or armor, shown as a badge with its stack count. Items and enemies can both apply them.
_Avoid_: Buff, debuff, condition, aura

**Tribulation Pressure**:
Damage that grows every second once a battle runs long, dealt to the Cultivator and every enemy alike and ignoring shield, so no fight can stall.
_Avoid_: Overtime, sudden death, enrage (that is an enemy's own speed-up)

**Seal**:
To mark a shop offer so it stays in the shop through rerolls and new Rounds, with its Tier and price, until it is bought or unsealed.
_Avoid_: Lock, freeze, hold, reserve

**Pass**:
To turn down the Treasure Pavilion's offers and bring in the ordinary shop. It takes the reroll button's place while the Pavilion is open.
_Avoid_: Skip (that is the battle's jump to the result), decline, close

**Spirit Stones**:
The in-run currency earned from fights and spent in the shop on Items, rerolls and Backpack cells.
_Avoid_: Gold, coins

**Insight**:
The meta currency earned across Runs and spent on unlocks.
_Avoid_: XP, gems

**Immortal Jade**:
The meta currency that buys Skins and Backpack themes in the Wardrobe. It comes from the Daily Check-In and from Fate Lots, including as the replacement for a Skin or Cultivator the player already owns. Never earned or spent inside a Run.
_Avoid_: High-grade Spirit Stones, gems, premium currency

**Fate Lot**:
One random draw from a Sect's own pool of its Cultivators, its Skins and small amounts of Immortal Jade. Each Sect has its own pool.
_Avoid_: Gacha, pull, roll, loot box, summon

**Refinement**:
Combining two Items into a stronger or changed Item by following a Recipe.
_Avoid_: Merge, upgrade, fuse, fusion

**Recipe**:
A specific Vessel and Reagent (two different Items, or two copies of one) that Refine into an Evolved Item when they are placed side by side. Recipes chain: an Evolved Item can be the Vessel or Reagent of a further Recipe. Discovered through play.
_Avoid_: Combo, formula, fusion

**Vessel**:
The Item in a Recipe that takes in the Reagent. The Evolved Item takes the Vessel's place in the Backpack.
_Avoid_: Main item, base, host

**Reagent**:
The Item in a Recipe that is used up into the Vessel, freeing its Backpack cells. Often a tool, stone or creature rather than a Weapon.
_Avoid_: Part, ingredient (for this role), component, material

**Evolved Item**:
An Item made by a Recipe. It is never sold in the ordinary shop, but can be offered in the Treasure Pavilion unless it is the last step of its Recipe chain. It always covers more cells than the Vessel it was made from.
_Avoid_: Fused item, merged item, legendary

**Treasure Pavilion**:
A special set of Evolved Item offers that fills the shop at the start of the first Round after a Boss that does not end the Run. The player may buy one of them or Pass; either way the ordinary shop then takes its place.
_Avoid_: Boss shop, special shop, reward shop, loadout

### Sects and progression

**Sect**:
The school of cultivation chosen at the start of a Run, which changes how the Backpack grid works. Four at launch (Sword, Alchemy, Formation, Mage). Sword is unlocked from the start, the rest are locked. Each Sect has its own Cultivators. Each Sect favors one Type, its boosted Type, and wherever its grid rule singles out a Type (Pills on Alchemy, Scrolls on Mage, Flags on Formation), it is that one.
_Avoid_: Path (its old name), class, build, archetype

**Line**:
The Sword Sect's grid rule: a chain of Items side by side in a row or column, each sharing a tag with the one it touches. Every Item in a Line grows stronger.
_Avoid_: Chain, combo, row bonus

**Cluster**:
The Alchemy Sect's grid rule: a connected group of Items that all share one tag. Every Item in a Cluster grows stronger, and when a Pill fires, the Pills connected to it fire too.
_Avoid_: Group, blob, pile

**Range**:
How far a Scroll's adjacent rules reach on the Mage Sect, counted in steps from cell to cell. Plain adjacency is a Range of 1.
_Avoid_: Radius, reach distance

**Head Start**:
The part of an Item's cooldown already charged when a battle begins on the Mage Sect. It is largest in the top-left corner and shrinks with each step away.
_Avoid_: Initiative, pre-charge

**Pattern**:
The Formation Sect's grid rule: a named arrangement of Flags (Diagonal, Ring or Mirror) that grants a fixed bonus. Each Pattern counts at most once.
_Avoid_: Shape, formation bonus, array

**Breakthrough**:
A mid-Run moment after Rounds 6 and 12 where the player reshapes the Backpack grid.
_Avoid_: Level-up, evolution, ascension

**Boon**:
One of three random Sect-flavored upgrades offered at each Breakthrough, of which the player picks one.
_Avoid_: Perk, blessing, talent

**Rival**:
A scripted opposing Cultivator of the player's own Sect, fought at milestone Rounds in place of a fight. A Rival fights with a real Backpack under the same rules as the player's, and that Backpack is shown to the player after the battle. Not to be confused with the Sect Disciples.
_Avoid_: Ghost, PvP opponent, Rival Disciple

**Sect Disciples**:
An enemy family of human cultivators who are not of the player's Sect: disciples of the other Sects, and a few who follow no Sect. Unlike a Rival, a Sect Disciple is an ordinary enemy.
_Avoid_: Rival Disciples

**Collection Log**:
The persistent record of every Item and Recipe the player has discovered. A discovered Item reveals which Recipes it belongs to; undiscovered partners and results stay hidden as silhouettes.
_Avoid_: Codex, bestiary

**Daily Check-In**:
A reward granted once per calendar day for opening the game, giving currency and Fate Lots only, never power.
_Avoid_: Login bonus, streak reward

**Skin**:
A look for one Cultivator, covering every Pose. Each Cultivator starts with their own look; Skins are bought with Immortal Jade in the Wardrobe or won from Fate Lots, and equipped one per Cultivator. Cosmetic only.
_Avoid_: Outfit, costume

**Cultivator Select**:
The screen a Sect opens on, where the player picks which of that Sect's Cultivators to play, or buys one. Picking one shows the Sect's details for that Cultivator, where the Run begins.
_Avoid_: Character select, hero select, roster

**Wardrobe**:
The main-menu screen where the player buys Skins and Backpack themes with Immortal Jade and equips them.
_Avoid_: Skin shop, store, closet

### Presentation

**Scene**:
The picture behind a screen that shows where the Cultivator is: a Region, its Boss's version of it, a Fortuitous Encounter, the Treasure Pavilion or the sect gate. Cosmetic only.
_Avoid_: Background, backdrop, wallpaper, arena

**Ambience**:
The light movement over a Scene, such as snow, embers or mist. Cosmetic only.
_Avoid_: weather, particles, motion (an Item's animation)

**Region Map**:
The view of the current Region's Rounds as a path of nodes, each showing its kind (fight, Fortuitous Encounter or Boss), with the Cultivator walking to the next node between Rounds.
_Avoid_: World map, level select, progress bar

**Pose**:
One of the looks every Cultivator and enemy sprite must have, such as idle, attack, hit, slain, victory or afflicted.
_Avoid_: Animation state, frame, sprite state

**Motion**:
A shared animation that several Items play when they trigger, such as a swing for swords or a throw for daggers. Each Item plays its Motion with its own sprite, so every Item's animation looks like that Item.
_Avoid_: Animation template, attack style, effect

**Body Type**:
A shape that several characters share, such as a robed figure or a four-legged beast, so their Poses can be drawn the same way.
_Avoid_: Rig, skeleton, archetype, template

### Balance testing

**Worth**:
What a battle loses when one Item is taken out of the Backpack: the enemy health it no longer takes off plus the Cultivator health it no longer keeps. Judged per cell against the Item's Tier.
_Avoid_: Value, contribution, power

**Play Style**:
One way of playing a Run that the Simulator can copy, such as spending everything every Round or saving for cells. Win rates are judged for each Sect under each Play Style.
_Avoid_: Strategy, persona, bot, AI

**Learned Play Style**:
A Play Style whose choices come from a trained network rather than hand-set weights. It learns to win by playing many Runs. The first is **Learned Expert**, a stand-in for a player who plays as well as possible.
_Avoid_: RL agent, agent, bot, AI, neural AutoPlayer
