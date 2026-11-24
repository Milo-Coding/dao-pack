# Dao Pack: working rules

Read `CONTEXT.md` (glossary) and `docs/GDD.md` (design) before changing anything. Read the files in `docs/adr/` before changing the architecture.

## Language

Use the terms in `CONTEXT.md` exactly, in code, comments, content and docs. For example: **Cultivator** (not hero), **Backpack** (not inventory or board), **Item** (not gear), **Refinement** (not merge), **Spirit Stones** (not gold), **Run** and **Round** (not game, level or turn). If a new concept needs a name, propose it and add it to `CONTEXT.md` in the same change. Keep `CONTEXT.md` a glossary only, with no implementation detail.

## Architecture rules

- Game rules live in the pure Swift package **`GameCore`**. It must not import UIKit, SwiftUI or SpriteKit. See ADR 0001.
- The SwiftUI app is a thin layer: it renders `GameCore` state and forwards player actions. No game rules in views.
- The **`Simulator`** command-line target depends only on `GameCore`.
- All content (Items, Recipes, enemies, Bosses, Boons, Paths, shop tables) is JSON in `Content/`. Adding an Item must not need a code change.
- Everything random uses the Run's seeded generator. Never call the system random number generator inside `GameCore`. The same Backpack, enemy and seed must give the same battle result.
- Save files are versioned JSON with a schema version from the first commit.

## Testing

- Add unit tests with every rule: placement, rotation, adjacency, cooldown order, Refinement, Recipes, economy.
- Add a determinism test: the same seed gives the same Run.
- Validate content in tests: Recipes reference real Items, footprints and tags are valid.
- Use the Simulator, not guesses, to change balance numbers. Numbers marked "(tune)" in the GDD are starting values.
- Test the app in the iOS Simulator on an **iPhone 15 Pro Max**. (This is the iOS Simulator, not the `Simulator` command-line target.)

## Process

- Work in the milestone order in GDD section 14 (M0 to M7). The first playable is the end of M4 and is **Sword Path only**.
- Keep changes small and runnable. Run the tests before saying something works.
- When a design question comes up that the GDD does not answer, ask rather than invent. Update the GDD when a decision is made.
