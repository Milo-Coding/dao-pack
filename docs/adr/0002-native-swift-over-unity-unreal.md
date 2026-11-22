# Native Swift instead of Unity or Unreal

The game is built in native Swift (SwiftUI, with SpriteKit only if the battle view needs it). Unity and Unreal keep scenes, prefabs and UI in editor-only assets that Claude Code cannot read or edit well, and they add heavy tooling for a 2D grid game. Native Swift is all plain text, builds straight to an iPhone from Xcode, and the target is iOS only with no long-term release plan. The cost is that porting to Android later would be a rewrite of the app layer, which is accepted because `GameCore` (ADR 0001) keeps the rules portable in spirit.
