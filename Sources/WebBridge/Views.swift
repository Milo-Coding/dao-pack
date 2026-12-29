#if os(WASI)
import FoundationEssentials
#else
import Foundation
#endif
import GameCore

/// The JSON each screen draws from: what the SwiftUI views read from `AppModel`, `Run` and
/// `Describe`, gathered in one place so the page only draws (ADR 0009, ADR 0014).
extension WebApp {
    // MARK: Catalog

    /// Everything about the content that never changes during a session, sent once.
    var catalog: JSON {
        let b = content.balance
        return [
            "title": .string(GameCore.title),
            "items": .object(content.items.map { ($0.id, itemJSON($0)) }),
            "paths": .array(content.paths.map(pathJSON)),
            "patterns": .array(content.patterns.map { ["kind": .string($0.kind.rawValue), "name": .string($0.name), "text": .string($0.text)] }),
            "rounds": .int(b.rounds),
            "ambiences": .object((content.scenes?.scenes ?? []).compactMap { scene in content.ambience(of: scene).map { (scene.file, ambienceJSON($0)) } }),
            "tickSeconds": .double(BattleSimulator.tickSeconds),
            "checkInRewards": .array(b.checkInRewards.map(checkInRewardJSON)),
            "hasFateLots": .bool(b.fateLot != nil),
            "hasWardrobe": .bool(!content.skins.isEmpty || !content.cosmetics.isEmpty),
            "sealSprite": .string(SpriteSheet.sealSpriteID),
            "effectSprites": .object(EffectKind.allCases.map { ($0.rawValue, .string(SpriteSheet.effectSpriteID($0))) }),
            "poses": .object(Pose.allCases.map { ($0.rawValue, ["fallback": .string($0.fallback?.rawValue ?? ""), "loops": .bool($0.loops)]) }),
        ]
    }

    func ambienceJSON(_ a: Ambience) -> JSON {
        [
            "colors": a.colors.json, "count": .int(a.count), "width": .int(a.width), "height": .int(a.height),
            "fall": .double(a.fall), "drift": .double(a.drift), "sway": .double(a.sway),
            "twinkle": .double(a.twinkle), "opacity": .double(a.opacity), "top": .int(a.top), "bottom": .int(a.bottom),
            "rows": .array((0..<max(0, a.height)).map { [.int(a.row($0).shift), .int(a.row($0).inset)] }),
            "sceneWidth": .int(SceneDefinition.width), "sceneHeight": .int(SceneDefinition.height),
            "framesPerSecond": .double(Ambience.framesPerSecond),
        ]
    }

    func itemJSON(_ def: ItemDefinition) -> JSON {
        let offensive: Set<EffectKind> = [.damage, .damageAll, .burn, .poison, .stun, .chill, .weaken]
        let hit = def.effects.first { offensive.contains($0.kind) }
        return [
            "id": .string(def.id), "name": .string(def.name), "flavor": .string(def.flavor),
            "element": .string(def.element.rawValue), "type": .string(def.type.rawValue), "tier": .int(def.tier),
            "tierName": .string(ContentLibrary.tierName(def.tier)),
            "footprint": .array(def.footprint.map(\.json)),
            // The footprint after 0 to 3 clockwise quarter turns, with its box at (0, 0).
            "rotations": .array((0..<4).map { .array(Footprint.rotate(def.footprint, quarterTurns: $0).map(\.json)) }),
            "rules": .array(Describe.rules(for: def, content: content).map(JSON.string)),
            "evolved": .bool(def.isEvolved),
            "unlockCost": def.unlockCost.json,
            "paths": .array((def.paths ?? []).map(JSON.string)),
            "pathNames": .string((def.paths ?? []).compactMap { content.path($0)?.name }.joined(separator: ", ")),
            "motion": .string(def.resolvedMotion.rawValue),
            "travels": .bool(def.resolvedMotion.travels),
            "offensive": .bool(hit != nil),
            "impact": .string(SpriteSheet.effectSpriteID((hit ?? def.effects.first)?.kind ?? .damage)),
            "firstEffect": def.effects.first.map { .string(SpriteSheet.effectSpriteID($0.kind)) } ?? .null,
        ]
    }

    func pathJSON(_ path: PathDefinition) -> JSON {
        [
            "id": .string(path.id), "name": .string(path.name), "rule": .string(path.rule),
            "boostedType": .string(path.boostedType.rawValue), "gridRule": .string(path.gridRule.rawValue),
            "unlockAfterBosses": .int(path.unlockAfterBosses), "playable": .bool(path.playable),
        ]
    }

    func checkInRewardJSON(_ reward: CheckInReward) -> JSON {
        switch reward {
        case .insight(let n): return ["kind": "insight", "amount": .int(n)]
        case .jade(let n): return ["kind": "jade", "amount": .int(n)]
        case .fateLot(let n): return ["kind": "fateLot", "amount": .int(n)]
        }
    }

    // MARK: State

    /// The whole state the page draws now.
    var state: JSON {
        var pairs: [(String, JSON)] = [
            ("screen", .string(screen.rawValue)),
            ("meta", metaJSON),
            ("settings", ["haptics": .bool(settings.haptics), "soundEffects": .bool(settings.soundEffects), "music": .bool(settings.music)]),
            ("theme", themeJSON),
            ("scene", (content.scene(for: screen == .run ? run : nil, at: battle != nil ? .battle : regionMap != nil ? .regionMap : .round)?.file).json),
            ("music", musicTrack.json),
            ("toast", toast.json),
            ("askToContinue", .bool(askToContinue)),
            ("savedRunRound", savedRunRound.json),
            ("savedRunIsMidFight", .bool(savedRunIsMidFight)),
            ("canCheckIn", .bool(canCheckIn)),
            ("checkInResult", checkInResult.map { ["day": .int($0.day), "reward": checkInRewardJSON($0.reward)] } ?? .null),
            ("fateLotResult", fateLotResult.map(fateLotResultJSON) ?? .null),
        ]
        switch screen {
        case .pathSelect: pairs.append(("pathSelect", pathSelectJSON))
        case .collection: pairs.append(("collection", collectionJSON))
        case .wardrobe: pairs.append(("wardrobe", wardrobeJSON))
        case .fateLots: pairs.append(("fateLots", fateLotsJSON))
        case .run: if let run { pairs.append(("run", runJSON(run))) }
        case .home, .settings: break
        }
        return .object(pairs)
    }

    var metaJSON: JSON {
        [
            "insight": .int(meta.insight), "jade": .int(meta.jade), "runsFinished": .int(meta.runsFinished),
            "victories": .int(meta.victories), "bossesDefeated": .int(meta.bossesDefeated), "bestRound": .int(meta.bestRound),
            "nextCheckInDay": .int(meta.nextCheckInDay), "freeFateLots": .int(meta.freeFateLots ?? 0),
        ]
    }

    var themeJSON: JSON {
        guard let c = meta.activeCosmetic(content) else { return .null }
        return ["id": .string(c.id), "background": .string(c.background), "panel": .string(c.panel), "cell": .string(c.cell), "accent": .string(c.accent)]
    }

    func fateLotResultJSON(_ result: FateLotResult) -> JSON {
        var pairs: [(String, JSON)] = [("pathName", .string(content.path(result.pathID)?.name ?? "")), ("byPity", .bool(result.byPity))]
        switch result.prize {
        case .cultivator(let id, let duplicate):
            let c = content.cultivator(id)
            pairs += [("kind", "cultivator"), ("name", .string(c?.name ?? id)), ("sprite", .string(c.map(sprite) ?? id)), ("duplicateJade", duplicate.json)]
        case .skin(let id, let duplicate):
            let s = content.skin(id)
            pairs += [("kind", "skin"), ("name", .string(s?.name ?? id)), ("sprite", .string(s?.sprite ?? id)),
                      ("forName", .string(s.flatMap { content.cultivator($0.cultivator)?.name } ?? "")), ("duplicateJade", duplicate.json)]
        case .jade(let amount):
            pairs += [("kind", "jade"), ("amount", .int(amount))]
        }
        return .object(pairs)
    }

    // MARK: Sect Select

    var pathSelectJSON: JSON {
        let startable = meta.startablePaths(content)
        return [
            "paths": .array(content.paths.map { path in
                let unlocked = meta.isUnlocked(path)
                return [
                    "id": .string(path.id), "name": .string(path.name), "rule": .string(path.rule),
                    "boostedType": .string(path.boostedType.rawValue), "sprite": .string(cultivatorSprite(path: path.id)),
                    "unlocked": .bool(unlocked), "playable": .bool(path.playable), "unlockAfterBosses": .int(path.unlockAfterBosses),
                ]
            }),
            "startable": .array(startable.map { ["id": .string($0.id), "name": .string($0.name), "sprite": .string(cultivatorSprite(path: $0.id))] }),
            "bossesDefeated": .int(meta.bossesDefeated),
        ]
    }

    /// Cultivator Select and the Sect details sheet (GDD 11, 14y), for one Sect.
    func sectSheetJSON(pathID: String, randomSeed: UInt64?) -> JSON {
        guard let path = content.path(pathID) else { return .null }
        let last = meta.lastCultivator(path: path.id, content: content)
        let random = randomSeed.flatMap { meta.randomCultivator(path: path.id, seed: $0, content: content) }
        return [
            "path": pathJSON(path),
            "unlocked": .bool(meta.isUnlocked(path)),
            "insight": .int(meta.insight),
            "bossesDefeated": .int(meta.bossesDefeated),
            "randomCultivator": random.map { .string($0.id) } ?? .null,
            "cultivators": .array(content.cultivators(path: path.id).map { c in
                let lines = Describe.cultivatorStats(c, balance: content.balance)
                return [
                    "id": .string(c.id), "name": .string(c.name), "flavor": .string(c.flavor), "sprite": .string(sprite(c)),
                    "defaultSprite": .string(c.sprite),
                    "owned": .bool(meta.owns(c)), "picked": .bool(c.id == last?.id), "unlockCost": c.unlockCost.json,
                    "statLine": .string(lines.isEmpty ? "The Sect's starting numbers" : lines.joined(separator: " · ")),
                    "innate": c.innate.map { ["name": .string($0.name), "text": .string($0.text)] } ?? .null,
                    "stats": statsJSON(content.forCultivator(c).startingStats(pathID: path.id)),
                    "skins": .array(content.skins(cultivator: c.id).map(skinJSON)),
                ]
            }),
            "info": pathInfoJSON(path),
        ]
    }

    func pathInfoJSON(_ path: PathDefinition) -> JSON {
        guard let details = path.details else { return ["rule": .string(path.rule)] }
        let percent = content.typePowerPercent(path)
        var pairs: [(String, JSON)] = [
            ("rule", .string(details.rule)),
            ("boostedTitle", .string("\(path.boostedType.rawValue.capitalizedWords) Items")),
            ("boostedText", .string(details.boostedType + (percent > 0 ? " +\(Int(percent))% power." : ""))),
            ("tips", .array(details.tips.map(JSON.string))),
            ("caption", .string(details.example.caption)),
        ]
        if let showcase = content.showcase(pathID: path.id) {
            pairs.append(("example", backpackJSON(showcase.backpack, cooldown: showcase.headStart, glowing: showcase.highlighted)))
        }
        return .object(pairs)
    }

    func statsJSON(_ s: PathStartingStats) -> JSON {
        [
            "maxHealth": .int(s.maxHealth), "spiritStones": .int(s.spiritStones), "storageRingSlots": .int(s.storageRingSlots),
            "freeRerollsPerRound": .int(s.freeRerollsPerRound), "columns": .int(s.columns), "rows": .int(s.rows),
            "startingCells": s.startingCells.sortedJSON,
            "breakthroughCells": .array(s.breakthroughCells.map(\.sortedJSON)),
            "buyableCells": s.buyableCells.sortedJSON,
            "buyableAfterBreakthrough": .array(s.buyableAfterBreakthrough.map(\.sortedJSON)),
        ]
    }

    func skinJSON(_ skin: SkinDefinition) -> JSON {
        let wearer = content.cultivator(skin.cultivator)
        return [
            "id": .string(skin.id), "name": .string(skin.name), "flavor": .string(skin.flavor), "sprite": .string(skin.sprite),
            "price": .int(skin.price), "cultivator": .string(skin.cultivator), "forName": .string(wearer?.name ?? skin.cultivator),
            "owned": .bool(meta.owns(skin)), "locked": .bool(meta.isLocked(skin, content: content)), "equipped": .bool(wearer.map { sprite($0) == skin.sprite } ?? false),
            "wearerOwned": .bool(wearer.map(meta.owns) ?? false),
        ]
    }

    // MARK: Collection Log, Wardrobe, Fate Lots

    var collectionJSON: JSON {
        let items = content.shopItems
        return [
            "insight": .int(meta.insight),
            "discovered": .int(items.filter { meta.isDiscovered($0.id) }.count),
            "items": .array(items.map { item in
                [
                    "id": .string(item.id), "unlocked": .bool(meta.isUnlocked(item)), "discovered": .bool(meta.isDiscovered(item.id)),
                    "inCollection": .bool(meta.collection[item.id] != nil),
                ]
            }),
            "recipes": .array(content.recipes.map { r in
                let known = meta.isDiscovered(recipe: r.id)
                let names = (r.ingredients + [r.result]).map { known ? (content.item($0)?.name ?? $0) : "???" }
                return ["id": .string(r.id), "known": .bool(known), "names": .array(names.map(JSON.string)), "result": .string(r.result)]
            }),
            "recipesKnown": .int(content.recipes.filter { meta.isDiscovered(recipe: $0.id) }.count),
        ]
    }

    func collectionDetailJSON(_ id: String) -> JSON {
        guard let item = content.item(id) else { return .null }
        let entry = meta.collection[item.id]
        let unlocked = meta.isUnlocked(item)
        var pairs: [(String, JSON)] = [("id", .string(id)), ("unlocked", .bool(unlocked)), ("insight", .int(meta.insight))]
        if let entry {
            pairs.append(("count", .string(item.isEvolved ? "Crafted \(entry.timesCrafted) times" : "Bought \(entry.timesBought) times")))
        }
        if let paths = item.paths { pairs.append(("sects", .string("Sect: " + paths.compactMap { content.path($0)?.name }.joined(separator: ", ")))) }
        if !unlocked, let cost = item.unlockCost {
            pairs.append(("cost", .int(cost)))
            if !meta.canUseInSomePath(item, content: content) {
                let names = item.paths?.compactMap { content.path($0)?.name }.joined(separator: " or ") ?? ""
                pairs.append(("lockedNote", .string("Unlock the \(names) Sect to unlock this Item (\(cost) Insight).")))
            }
        }
        return .object(pairs)
    }

    var wardrobeJSON: JSON {
        let active = meta.activeCosmetic(content)?.id
        return [
            "jade": .int(meta.jade),
            "themes": .array(content.cosmetics.map { c in
                [
                    "id": .string(c.id), "name": .string(c.name), "colors": .array([c.background, c.panel, c.cell, c.accent].map(JSON.string)),
                    "owned": .bool(meta.owns(c)), "active": .bool(c.id == active), "price": c.price.json,
                ]
            }),
            "sects": .array(content.paths.compactMap { path in
                let skins = content.cultivators(path: path.id).flatMap { content.skins(cultivator: $0.id) }
                guard !skins.isEmpty else { return nil }
                return ["name": .string("\(path.name) Sect"), "skins": .array(skins.map(skinJSON))]
            }),
        ]
    }

    var fateLotsJSON: JSON {
        let price = content.balance.fateLot?.price ?? 0
        return [
            "rules": .string(fateLotRules), "price": .int(price),
            "sects": .array(content.paths.filter { !content.cultivators(path: $0.id).isEmpty }.map { path in
                [
                    "id": .string(path.id), "name": .string(path.name), "unlocked": .bool(meta.isUnlocked(path)),
                    "unlockAfterBosses": .int(path.unlockAfterBosses),
                    "canDraw": .bool(meta.canDrawFateLot(path: path.id, content: content)),
                    "untilPity": meta.fateLotsUntilPity(path: path.id, content: content).json,
                    "cultivators": .array(meta.fateLotCultivators(path: path.id, content: content).map {
                        ["name": .string($0.name), "sprite": .string(sprite($0)), "owned": .bool(meta.owns($0))]
                    }),
                ]
            }),
        ]
    }

    // MARK: Backpack

    /// A Backpack to draw: its grid and Items. Battle and showcase extras ride along.
    func backpackJSON(_ pack: Backpack, cooldown: [Int: Double] = [:], glowing: Set<Int> = []) -> JSON {
        var pairs: [(String, JSON)] = [
            ("columns", .int(pack.columns)), ("rows", .int(pack.rows)),
            ("unlocked", pack.unlocked.sortedJSON),
            ("items", .array(pack.items.map(placedJSON))),
        ]
        if !cooldown.isEmpty { pairs.append(("cooldown", .object(cooldown.sorted { $0.key < $1.key }.map { (String($0.key), .double($0.value)) }))) }
        if !glowing.isEmpty { pairs.append(("glowing", .array(glowing.sorted().map(JSON.int)))) }
        return .object(pairs)
    }

    func placedJSON(_ p: PlacedItem) -> JSON {
        ["id": .int(p.id), "itemID": .string(p.itemID), "rotation": .int(p.rotation), "cells": .array(p.cells.map(\.json))]
    }

    // MARK: Run

    func runJSON(_ run: Run) -> JSON {
        var pairs: [(String, JSON)] = [
            ("round", .int(run.state.round)), ("isEndless", .bool(run.isEndless)),
            ("spiritStones", .int(run.state.spiritStones)), ("health", .int(run.state.health)), ("maxHealth", .int(run.maxHealth)),
            ("seed", .string(String(run.state.seed))),
            ("cultivatorName", .string(run.cultivator?.name ?? "Cultivator")),
            ("cultivatorSprite", .string(cultivatorSprite(run: run))),
            ("pathName", .string(run.path?.name ?? "")),
            ("phase", phaseJSON(run.state.phase)),
            ("banner", bannerJSON),
            ("regionMap", regionMap.map { walking in regionMapJSON(run, walking: walking) } ?? .null),
        ]
        if let region = run.region {
            pairs.append(("region", ["name": .string(region.name), "favoredElement": .string(region.favoredElement.rawValue.capitalizedWords)]))
        }
        if let battle {
            pairs.append(("battle", battleJSON(run, report: battle.report, backpack: battle.backpack, startTick: battle.startTick)))
        }
        switch run.state.phase {
        case .shop, .pavilion: pairs.append(("shop", shopJSON(run)))
        case .breakthrough(let offers):
            pairs.append(("breakthrough", [
                "endless": .bool(run.isEndless), "canCashOut": .bool(run.canCashOut),
                "boons": .array(offers.compactMap(content.boon).map { ["id": .string($0.id), "name": .string($0.name), "text": .string($0.text), "path": $0.path.map { .string($0.capitalizedWords) } ?? .null] }),
            ]))
        case .encounter: pairs.append(("encounter", encounterJSON(run)))
        case .victory:
            pairs.append(("victory", ["backpack": backpackJSON(run.state.backpack), "endlessOffer": .string(Describe.endlessOffer(content))]))
        case .defeat, .cashedOut: pairs.append(("summary", summaryJSON(run)))
        }
        return .object(pairs)
    }

    func phaseJSON(_ phase: RunPhase) -> JSON {
        switch phase {
        case .shop: return "shop"
        case .breakthrough: return "breakthrough"
        case .encounter: return "encounter"
        case .pavilion: return "pavilion"
        case .victory: return "victory"
        case .defeat: return "defeat"
        case .cashedOut: return "cashedOut"
        }
    }

    /// The tutorial's banner: the guided Run's step, or a first-time tip (GDD 14ab).
    var bannerJSON: JSON {
        if let step = guidedStep {
            return ["kind": "step", "text": .string(step.text), "doneWhen": .string(step.doneWhen.rawValue)]
        }
        if let tip = firstTimeTip {
            return ["kind": "tip", "text": .string(tip.text), "topic": .string(tip.topic.rawValue)]
        }
        return .null
    }

    func shopJSON(_ run: Run) -> JSON {
        let pack = run.state.backpack
        var hints: [Int: Bool] = [:]
        for hint in run.recipeHints {
            let known = meta.isDiscovered(recipe: hint.recipeID)
            for id in hint.instanceIDs { hints[id] = (hints[id] ?? false) || known }
        }
        let noRoom = Set(run.recipeHints.filter(\.noRoom).flatMap(\.instanceIDs))
        let analysis = run.analysis
        let placed: [JSON] = pack.items.map { item in
            let def = content.item(item.itemID)
            let kind = def.map { "\($0.element.rawValue.capitalizedWords) \($0.type.rawValue.capitalizedWords)" } ?? ""
            let current = analysis.item(item.id).map(Describe.current)
            let reach = run.reach(of: item.id)
            return [
                "id": .int(item.id),
                "summary": .string(kind + " · " + (current ?? def.flatMap { Describe.rules(for: $0, content: content).first } ?? "")),
                "current": current.json,
                "sellValue": .int(run.sellValue(of: item.id)),
                "reach": [
                    "outgoing": .array(reach.outgoing.map(JSON.int)), "incoming": .array(reach.incoming.map(JSON.int)),
                    "countering": .array(reach.countering.map(JSON.int)), "emptyCells": reach.emptyCells.sortedJSON,
                ],
            ]
        }
        let offers: [JSON] = run.offers.enumerated().map { slot, offer in
            guard let offer, let def = content.item(offer.itemID) else { return .null }
            let recipes = run.recipesCompleted(byBuying: offer.itemID)
            let resonance: JSON = recipes.isEmpty ? .null : .bool(recipes.contains(where: meta.isDiscovered(recipe:)))
            return [
                "itemID": .string(offer.itemID), "price": .int(offer.price), "sealed": .bool(offer.isSealed),
                "affordable": .bool(run.canAfford(slot: slot)), "resonance": resonance,
                "summary": .string("\(def.element.rawValue.capitalizedWords) \(def.type.rawValue.capitalizedWords) · " + (Describe.rules(for: def, content: content).first ?? "")),
            ]
        }
        let storage: [JSON] = run.storage.map { s in
            [
                "id": .int(s.id), "itemID": .string(s.itemID), "rotation": .int(s.rotation),
                "footprint": .array(s.footprint.map(\.json)), "sellValue": .int(run.sellValue(of: s.id)),
            ]
        }
        var pairs: [(String, JSON)] = [
            ("backpack", backpackJSON(pack)),
            ("isLegal", .bool(pack.isLegal)),
            ("illegal", .array(pack.illegalItemIDs.map(JSON.int))),
            ("hints", .object(hints.sorted { $0.key < $1.key }.map { (String($0.key), .bool($0.value)) })),
            ("noRoom", .array(noRoom.sorted().map(JSON.int))),
            ("placed", .array(placed)),
            ("storage", .array(storage)),
            ("storageSlots", .int(run.storageSlots)),
            ("offers", .array(offers)),
            ("isPavilionOpen", .bool(run.isPavilionOpen)),
            ("buyableCells", run.buyableCells.sortedJSON),
            ("cellPrice", .int(run.cellPrice)), ("canAffordCell", .bool(run.canAffordCell)),
            ("cellOffer", .string(Describe.cellOffer(run))),
            ("rerollCost", .int(run.rerollCost)), ("canReroll", .bool(run.canReroll)),
            ("canCashOut", .bool(run.canCashOut)),
            ("isEncounterRound", .bool(run.isEncounterRound)), ("canEnterEncounter", .bool(run.canEnterEncounter)),
            ("canFight", .bool(run.canFight)), ("isBossRound", .bool(run.isBossRound)),
            ("next", nextJSON(run)),
            ("help", helpJSON(run)),
        ]
        if run.path?.gridRule == .patterns {
            let active = Set(run.analysis.patterns.active)
            pairs.append(("patterns", .array(content.patterns.map { ["name": .string($0.name), "on": .bool(active.contains($0.kind))] })))
        }
        return .object(pairs)
    }

    /// What the Round header says is next: an Encounter, a Rival or a fight (GDD 14p, 14z).
    func nextJSON(_ run: Run) -> JSON {
        if let encounter = run.upcomingEncounter {
            return ["kind": "encounter", "name": .string(encounter.name), "encounterKind": .string(encounter.kind.rawValue)]
        }
        if let id = run.state.upcomingRival {
            let c = content.cultivator(id)
            var pairs: [(String, JSON)] = [
                ("kind", "rival"), ("name", .string(c?.name ?? "Rival")),
                ("innate", c?.innate.map { .string("\($0.name): \($0.text)") } ?? .null),
            ]
            if !meta.hasBeaten(rival: id), let insight = content.balance.rivalInsight, insight > 0 {
                pairs.append(("firstWin", .int(insight)))
            }
            return .object(pairs)
        }
        let enemies = run.state.upcomingEnemies.compactMap(content.enemy)
        return [
            "kind": "fight", "boss": .bool(run.isBossRound),
            "names": .string(enemies.map(\.name).joined(separator: " + ")),
            "tips": .array(Tips.forEncounter(enemies).map(JSON.string)),
        ]
    }

    /// The How to play sheet's text (RoundView's HelpView).
    func helpJSON(_ run: Run) -> JSON {
        var lines: [JSON] = [
            ["text": "Drag Items from the shop onto your Backpack, arrange them, then Fight. Tap an Item to see what it affects, hold it for its full details, and double-tap to rotate. On a computer, press R while dragging to rotate. Items can overlap while you arrange, but the fight only starts once nothing overlaps or sits on a locked cell."],
            ["text": "The Storage Ring holds a few Items you own but are not using. They take no space, do nothing in battle and take part in no Recipe. Drag an Item off the Backpack to store it, and onto the shop to sell it."],
            ["text": "Your Cultivator fights on their own: every Item fires when its cooldown completes."],
            ["text": .string("Item numbers grow from your Cultivator's stats: Qi \(Int(content.balance.qi)) for damage, Defense \(Int(content.balance.defense)) for shields and maximum health for heals. \u{201C}12 damage (1.2x Qi)\u{201D} means 1.2 times your Qi.")],
            ["text": .string("Locked cells with a \u{201C}+\u{201D} next to your Backpack can be bought: tap one to see its price. \(Describe.cellPricing(run)) Breakthroughs unlock the side columns, and each corner goes on sale once its side column is open.")],
            ["text": "Every Item has a fixed Tier, from 1 star (Mortal) to 6 (Immortal). Refinement is by Recipe: a Vessel and a Reagent (sometimes two copies of one Item) placed side by side Refine into an Evolved Item one or two Tiers higher. It takes the Vessel's place, and the Reagent is used up, freeing its cells. Evolved Items can be Vessels and Reagents too. A \u{201C}?\u{201D} marks Items whose partner you own."],
        ]
        if let path = run.path {
            lines.append(["heading": .string("\(run.cultivator.map { "\($0.name), " } ?? "")\(path.name) Sect")])
            lines.append(["text": .string(path.rule)])
            if path.gridRule == .patterns {
                for p in content.patterns { lines.append(["text": .string("• \(p.name): \(p.text)")]) }
            }
            if content.typePowerPercent(path) > 0 {
                lines.append(["text": .string("\(path.boostedType.rawValue.capitalizedWords) Items gain +\(Int(content.typePowerPercent(path)))% power.")])
            }
        }
        if let region = run.region {
            lines.append(["heading": .string(region.name)])
            lines.append(["text": .string(region.flavor)])
            lines.append(["text": .string("\(region.favoredElement.rawValue.capitalizedWords) Items show up \(Format.general(content.balance.regionFavoredWeight ?? 1))x as often in the shop here. \(Describe.regionShape(content)) Beating a Boss opens the Treasure Pavilion, a one-time shop of Evolved Items.")])
        }
        lines.append(["heading": "Elements"])
        lines.append(["text": "An Item next to an Element that counters it gets only half its bonuses. Wood > Earth > Water > Fire > Metal > Wood. Lightning is neutral."])
        if !run.boons.isEmpty {
            lines.append(["heading": "Your Boons"])
            for boon in run.boons { lines.append(["text": .string("• \(boon.name): \(boon.text)")]) }
        }
        lines.append(["note": .string("Run seed: \(run.state.seed)")])
        return .array(lines)
    }

    // MARK: Item info overlay (GDD 14k)

    /// One page of the Item info overlay: an Item's info and Recipe strip, or a silhouetted
    /// Evolved Item's own Recipe.
    func codexJSON(itemID: String, hidden: Bool) -> JSON {
        let codex = ItemCodex(content: content, meta: meta)
        let hints = Set(run?.recipeHints.map(\.recipeID) ?? [])
        func slot(_ s: ItemCodex.Slot) -> JSON {
            let tap: String
            switch s.tap { case .info: tap = "info"; case .recipe: tap = "recipe"; case .none: tap = "none" }
            return ["itemID": .string(s.itemID), "shown": .bool(s.shown), "tap": .string(tap)]
        }
        func entry(_ e: ItemCodex.Entry) -> JSON {
            ["ingredients": .array(e.ingredients.map(slot)), "result": slot(e.result), "known": .bool(e.known),
             "resonates": .bool(!e.known && hints.contains(e.recipeID))]
        }
        if hidden {
            return ["itemID": .string(itemID), "hidden": true, "recipe": codex.recipe(making: itemID).map(entry) ?? .null]
        }
        return [
            "itemID": .string(itemID), "hidden": false, "discovered": .bool(meta.isDiscovered(itemID)),
            "strip": .array(codex.strip(for: itemID).map(entry)),
        ]
    }

    // MARK: Encounters (GDD 14k)

    func encounterJSON(_ run: Run) -> JSON {
        guard let encounter = run.activeEncounter else { return .null }
        let active = run.state.activeEncounter
        let gifts = encounter.kind == .gift ? (active?.itemIDs ?? []) + (active?.costlyItemIDs ?? []) : []
        return [
            "name": .string(encounter.name), "flavor": .string(encounter.flavor), "kind": .string(encounter.kind.rawValue),
            "gifts": .array(gifts.map(JSON.string)),
            "options": .array(encounterOptions.enumerated().map { index, option in
                let text = Describe.encounterOption(option, in: run, knownRecipes: knownRecipes)
                return [
                    "index": .int(index), "title": .string(text.title), "detail": .string(text.detail),
                    "healthCost": .int(option.healthCost), "lethal": .bool(option.lethal),
                    "blocked": option.blocked.map { .string(Describe.encounterBlock($0)) } ?? .null,
                ]
            }),
        ]
    }

    // MARK: Region Map (GDD 14p)

    func regionMapJSON(_ run: Run, walking: Bool) -> JSON {
        let map = run.regionMap
        return [
            "walking": .bool(walking), "regionName": .string(map.regionName),
            "breakthroughAfterBoss": .bool(map.breakthroughAfterBoss), "currentIndex": .int(map.currentIndex ?? 0),
            "nodes": .array(map.nodes.map { ["round": .int($0.round), "kind": .string($0.kind.rawValue), "cleared": .bool($0.cleared), "current": .bool($0.current)] }),
        ]
    }

    // MARK: Summary

    func summaryJSON(_ run: Run) -> JSON {
        let rounds = content.balance.rounds
        let subtitle: String
        switch (run.state.phase, run.isEndless) {
        case (.cashedOut, false): subtitle = "You beat all \(rounds) Rounds and Cashed Out."
        case (.cashedOut, true): subtitle = "You Cashed Out after Endless Round \(run.roundsCleared)."
        case (_, true): subtitle = "You fell in Endless Round \(run.state.round)."
        default: subtitle = "You fell in Round \(run.state.round)."
        }
        var pairs: [(String, JSON)] = [
            ("won", .bool(run.hasWon)), ("subtitle", .string(subtitle)),
            ("who", run.cultivator.flatMap { c in run.path.map { .string("\(c.name) · \($0.name) Sect") } } ?? .null),
            ("endNote", run.state.lastBattle?.endNote.json ?? .null),
            ("backpack", backpackJSON(run.state.backpack)),
            ("boons", .string(run.boons.map(\.name).joined(separator: ", "))),
        ]
        if let r = lastRewards {
            var lines = ["\(r.roundsCleared - r.endlessRounds) Rounds cleared (+\(r.fromRounds)) · \(r.bossesDefeated - r.endlessBosses) Bosses (+\(r.fromBosses))"
                         + (r.fromVictory > 0 ? " · victory (+\(r.fromVictory))" : "")]
            var endless: JSON = .null
            if r.endlessRounds > 0 {
                endless = .string("Endless: \(r.endlessRounds) Rounds, \(r.endlessBosses) Bosses (+\(r.fromEndless))"
                                  + (r.endlessLost > 0 ? " · \(r.endlessLost) lost in the fall" : ""))
            }
            lines = lines.filter { !$0.isEmpty }
            pairs.append(("rewards", ["total": .int(r.total), "line": .string(lines[0]), "endless": endless]))
        }
        return .object(pairs)
    }

    // MARK: Battle (GDD section 4)

    /// A finished BattleReport for the page to play back, with what each moment draws.
    func battleJSON(_ run: Run, report: BattleReport, backpack: Backpack, startTick: Double) -> JSON {
        let hits = report.events.flatMap { $0.amounts ?? [] }.filter { $0.kind == .damage }.map(\.amount).sorted()
        let bigHit = hits.isEmpty ? Int.max / 2 : max(2, hits[hits.count / 2] * 2)
        // The first tick under Tribulation Pressure.
        var pressureTick = report.ticks + 1
        for tick in 0...max(0, report.ticks) where content.isUnderPressure(atSeconds: Double(tick) * BattleSimulator.tickSeconds) {
            pressureTick = tick
            break
        }
        let rows = report.contributions.map { (id: $0.key, c: $0.value) }.filter { $0.c.total > 0 }
            .sorted { $0.c.total != $1.c.total ? $0.c.total > $1.c.total : $0.id < $1.id }
        var pairs: [(String, JSON)] = [
            ("outcome", .string(report.outcome.rawValue)), ("ticks", .int(report.ticks)), ("startTick", .double(startTick)),
            ("startHealth", .int(report.startHealth)), ("maxHealth", .int(report.maxHealth)), ("endHealth", .int(report.endHealth)),
            ("damageTaken", .int(report.damageTaken)), ("endNote", .string(report.endNote)),
            ("bigHit", .int(bigHit)), ("pressureTick", .int(pressureTick)),
            ("cultivatorName", .string(run.cultivator?.name ?? "Cultivator")),
            ("cultivatorSprite", .string(cultivatorSprite(run: run))),
            ("backpack", backpackJSON(backpack)),
            ("activeAuras", .array((report.activeAuras ?? []).map(JSON.int))),
            ("cooldownRates", .object((report.cooldownRates ?? [:]).sorted { $0.key < $1.key }.map { (String($0.key), .double($0.value)) })),
            ("itemIDs", .object(report.itemIDs.sorted { $0.key < $1.key }.map { (String($0.key), .string($0.value)) })),
            ("enemies", .array(report.enemies.map { e in
                let def = content.enemy(e.enemyID)
                return ["name": .string(e.name), "maxHealth": .int(e.maxHealth), "sprite": .string(opponentSprite(e.enemyID)),
                        "baseSprite": .string(e.enemyID.split(separator: "@").first.map(String.init) ?? e.enemyID),
                        "armor": .int(def?.armor ?? 0), "boss": .bool(def?.boss ?? false)]
            })),
            ("deaths", .array(ArenaLayout.deaths(in: report).map(\.json))),
            ("events", .array(report.events.map(eventJSON))),
            ("contributions", .array(rows.map { row in
                ["name": .string(report.sourceName(row.id, content: content, innate: run.cultivator?.innate)), "total": .int(row.c.total),
                 "damage": .int(row.c.damage), "healing": .int(row.c.healing), "prevented": .int(row.c.prevented)]
            })),
        ]
        if let rival = report.rival {
            let c = content.cultivator(rival.cultivatorID)
            let analysis = content.rivalAnalysis(rival)
            pairs.append(("rival", [
                "name": .string(c?.name ?? "Your Rival"), "sprite": .string(c?.sprite ?? ""),
                "innate": c?.innate.map { .string("\($0.name): \($0.text)") } ?? .null,
                "insight": .int(lastGains.rivalInsight),
                "backpack": backpackJSON(rival.backpack),
                "current": .object(rival.backpack.items.compactMap { p in analysis?.item(p.id).map { (String(p.id), .string(Describe.current($0))) } }),
            ]))
        }
        return .object(pairs)
    }

    /// Where everyone stands at a tick of the battle being watched. The page has the sprite sheets,
    /// so it sends the measures of those it draws, the Cultivator's first.
    func arenaJSON(width: Double, height: Double, tick: Double, measures: [[Int]]) -> JSON {
        guard let report = battle?.report, measures.count == report.enemies.count + 1, measures.allSatisfy({ $0.count == 10 }) else { return .null }
        func subject(_ m: [Int], _ name: String, _ enemy: EnemyDefinition?) -> ArenaLayout.Subject {
            .init(name: name, body: Array(m[0..<4]), fallen: Array(m[4..<8]), frameSize: m[8], artSize: m[9],
                  size: enemy?.arenaSize ?? 1, hovers: enemy?.hovers ?? false)
        }
        let layout = ArenaLayout(width: width, height: height,
                                 cultivator: subject(measures[0], run?.cultivator?.name ?? "Cultivator", nil),
                                 enemies: zip(report.enemies, measures.dropFirst()).map { subject($1, $0.name, content.enemy($0.enemyID)) },
                                 deaths: ArenaLayout.deaths(in: report))
        let moment = layout.moment(at: tick)
        return .array(([moment.cultivator] + moment.enemies).map { p in
            [
                "x": .double(p.x), "y": .double(p.y), "art": .double(p.art), "footX": .double(p.footX), "footY": .double(p.footY),
                "shadow": .double(p.shadow), "fall": .double(p.fall), "bob": .double(p.bob),
                "middle": .array([.double(p.middleX), .double(p.middleY)]),
                "labelX": .double(p.labelX), "labelBottom": .double(p.labelBottom), "labelWidth": .double(p.labelWidth),
                "labelOpacity": .double(p.labelOpacity),
            ]
        })
    }

    func eventJSON(_ e: BattleEvent) -> JSON {
        let kind: JSON
        switch e.kind {
        case .itemFired(let id): kind = ["t": "item", "id": .int(id)]
        case .enemyActed(let i, let ability, let amount): kind = ["t": "enemy", "i": .int(i), "ability": .string(ability.rawValue), "amount": .int(amount)]
        case .burn: kind = ["t": "burn"]
        case .pressure(let amount): kind = ["t": "pressure", "amount": .int(amount)]
        case .reflect(let amount): kind = ["t": "reflect", "amount": .int(amount)]
        }
        var pairs: [(String, JSON)] = [
            ("tick", .int(e.tick)), ("kind", kind),
            ("ch", .int(e.cultivatorHealth)), ("cs", .int(e.cultivatorShield)),
            ("eh", .array(e.enemyHealth.map(JSON.int))), ("es", .array(e.enemyShield.map(JSON.int))),
        ]
        if let amounts = e.amounts, !amounts.isEmpty {
            pairs.append(("amounts", .array(amounts.map { ["e": $0.enemy.json, "k": .string($0.kind.rawValue), "a": .int($0.amount)] })))
        }
        if let progress = e.itemProgress, !progress.isEmpty {
            pairs.append(("progress", .object(progress.sorted { $0.key < $1.key }.map { (String($0.key), .double($0.value)) })))
        }
        let cStatus = StatusKind.allCases.map { ($0.rawValue, e.cultivatorStatus($0)) }.filter { $0.1 > 0 }
        if !cStatus.isEmpty { pairs.append(("cst", .object(cStatus.map { ($0.0, .int($0.1)) }))) }
        let eStatus: [JSON] = e.enemyHealth.indices.map { i in
            .object(StatusKind.allCases.map { ($0.rawValue, e.enemyStatus($0, i)) }.filter { $0.1 > 0 }.map { ($0.0, .int($0.1)) })
        }
        if eStatus.contains(where: { $0 != .object([]) }) { pairs.append(("est", .array(eStatus))) }
        if let stunned = e.stunnedItems, !stunned.isEmpty { pairs.append(("stunned", .array(stunned.map(JSON.int)))) }
        return .object(pairs)
    }

    /// The sprite drawn for an opponent: a Rival's Cultivator, an Ascendant Boss's base, or a
    /// Sect Disciple in their Sect's look; the page falls back to the plain Disciple when a
    /// Sect look has no sheet.
    func opponentSprite(_ id: String) -> String {
        if let c = content.cultivator(id) { return c.sprite }
        return content.enemy(id)?.spriteID ?? id
    }
}
