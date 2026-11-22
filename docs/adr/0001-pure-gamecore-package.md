# Game rules live in a pure Swift package with no UI imports

All rules (grid, adjacency, cooldowns, Refinement, shop, economy, battle simulation, Run state) live in `GameCore`, which imports no UIKit, SwiftUI or SpriteKit. The SwiftUI app and the headless `Simulator` both depend on it. This is what lets balance be tested with thousands of simulated Runs and lets Claude Code verify rule changes without a device. Mixing rules into views would be faster for the first screen but would make the simulator impossible and rules hard to test, and this boundary is expensive to retrofit.
