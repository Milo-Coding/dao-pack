# Dao Pack

A solo, offline, iOS-only roguelike auto-battler (working title). Shop for Items, arrange them in a Backpack grid, then watch the Cultivator fight automatically. A Run takes about 10 minutes.

Native Swift. Built for personal enjoyment, with no monetization and no backend.

## Where to start

- [`docs/GDD.md`](docs/GDD.md): the full game design document, including the build order and milestones (M0 to M7)
- [`CONTEXT.md`](CONTEXT.md): the glossary. Use these terms exactly, in docs and in code
- [`docs/adr/`](docs/adr/): the decisions that are expensive to reverse
- [`CLAUDE.md`](CLAUDE.md): working rules for Claude Code in this repo
- [`Content/`](Content/): game content as JSON (Items, Recipes, enemies, Boons). Empty for now

## Status

Design complete (GDD v0.1). Next step is **M0, the project scaffold**: a Swift package `GameCore`, a SwiftUI app target and a `Simulator` command-line target.
