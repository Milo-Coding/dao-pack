# Dao Pack

A solo, offline roguelike auto-battler for iOS, also playable in a web browser (working title). Shop for Items, arrange them in a Backpack grid, then watch the Cultivator fight automatically. A Run takes about 10 minutes.

Native Swift. Built for personal enjoyment, with no monetization and no backend.

## Where to start

- [`docs/GDD.md`](docs/GDD.md): the full game design document, including the build order and milestones (M0 to M10)
- [`CONTEXT.md`](CONTEXT.md): the glossary. Use these terms exactly, in docs and in code
- [`docs/adr/`](docs/adr/): the decisions that are expensive to reverse
- [`CLAUDE.md`](CLAUDE.md): working rules for Claude Code in this repo
- [`Content/`](Content/): game content as JSON (Items, Recipes, enemies, Boons, Paths, balance)

## Build and test

- Rules and tests (no Xcode needed): `swift test`
- Balance: `swift run -c release Simulator --runs 200` (about 2s per Run); add `--starting-items` to simulate a new player, `--endless` to carry winning Runs into Endless
- Web app: install [swiftly](https://www.swift.org/install/), then `swiftly install 6.4.3` and the matching Swift SDK for WebAssembly (`swift sdk install <URL from swift.org> --checksum <checksum>`). `tools/build_web.sh` builds `build/web`; serve it with `node tools/serve_web.mjs` and open http://localhost:8080. Pushes to `main` build and publish it to GitHub Pages through `.github/workflows/pages.yml` (the SDK URL and checksum are there too). See ADR 0014.
- iPhone app: `brew install xcodegen && xcodegen generate`, open `DaoPack.xcodeproj` in Xcode, pick your iPhone, and run. With a free Apple ID the install expires after 7 days.

## Layout

- `Sources/GameCore`: pure game rules (no UI imports)
- `Sources/Simulator`: headless balance tool, depends only on `GameCore`
- `Tests/GameCoreTests`: unit tests
- `App/`: thin SwiftUI layer; `project.yml` generates the Xcode project
- `Sources/WebBridge`, `Sources/DaoPackWeb`: the JSON bridge and WebAssembly entry point for the web app
- `web/`: the web app's page (HTML, CSS, JavaScript)
- `Content/`: game content as JSON

## Status

**First playable (M0 to M4) is built**: Sword Path, 12 Rounds, 25 Items, Tier Refinement, Boss mechanics, Breakthroughs and Boons, battle playback with debrief, save and resume, and the Simulator. Decisions the GDD did not cover are listed in GDD section 14a. **M5 (meta-progression)** adds Insight, Item unlocks, the Collection Log, the Daily Check-In and Backpack themes (GDD section 14b). **M6** has begun: Recipes (GDD section 14c), and all three later Paths: **Alchemy** (14d), **Mage** (14e) and **Formation** (14f). That completes M6. **M7** adds **Endless** (14g) and original pixel art, synthesized audio, Settings and a first-Run tutorial (14h). Sprites are drawn with `tools/make_sprites.py`. **M8 (Backpack feel)** adds free arrangement with the Legal Arrangement check, the Storage Ring, tap to select with a reach highlight, double-tap to rotate, and drag to buy, store and sell (GDD 14i). M9 (Regions), M10 (living sprites), M11 (Path details, music, Seal) and M12 (new app icon, Random Path) followed. **M13** fixes each Item's Tier (1 to 6) and makes Refinement Recipe-only, with copy Recipes and chains (ADR 0006). **M14** makes a Run 18 Rounds: 6-Round Regions with a Fortuitous Encounter each, and the Treasure Pavilion after each Boss. **M15** adds the Item info overlay with its Recipe strip. **M16** re-grades Items, adds 31 Evolved Items for 41 Recipes with chains, and tunes all four Paths into the 40 to 60% target (GDD 14l). **M30** makes Item numbers multiples of the Cultivator's Qi and Defense, turns Recipes into a Vessel and a Reagent, and re-grades the Sword Path with 15 Recipes up to Tier 6 (GDD 14v, ADR 0008). **M31** re-grades Alchemy, Mage and Formation the same way, with 14 Recipes each and 15 new Evolved Items (GDD 14v). **What to work on next** is listed in GDD 14m. See GDD 14k for M12 to M16.
