import Testing
@testable import GeoHero

/// 最初の 街から 自分の 足だけで さいごまで 行けるか。
/// `StoryTests` は 地図の つながりを 見ていないので、ここでは 1マスずつ 歩き、とどいた 相手と だけ
/// 話し・調べ・戦って、物語の 印と ボスを つみあげる。
struct WalkthroughTests {
    struct Spot: Hashable {
        let map: MapID
        let point: Point
    }

    private static func progress(_ flags: Set<StoryFlag>, _ bosses: Set<EnemyKind>, _ read: Set<PlaqueID>) -> StoryProgress {
        StoryProgress(
            flags: flags, defeatedBosses: bosses,
            stamps: Dictionary(grouping: read.intersection(World.stampPlaques), by: { $0.map.region ?? .hakodate }).mapValues(\.count),
            seen: EnemyKind.allCases.count
        )
    }

    /// その マスから 1手で 行ける マス。
    private static func next(from spot: Spot, _ progress: StoryProgress) -> [Spot] {
        let map = World.map(spot.map)
        var result: [Spot] = []
        for direction in Direction.allCases {
            let point = spot.point + direction.delta
            guard map.isWalkable(point, bossRemains: map.bossKind.map { !progress.defeatedBosses.contains($0) } ?? true,
                                 progress: progress) else { continue }
            if map.tile(at: point) == .station {
                for region in Region.allCases where progress.canTravel(to: region) {
                    if let station = World.map(region.field).station {
                        result.append(Spot(map: region.field, point: station + Point(x: 0, y: 1)))
                    }
                }
                continue
            }
            if let warp = map.warps[point] {
                // 宿屋と 道具屋は 入った 扉の 前へ 出るだけ。
                if warp.to == .innInside || warp.to == .shopInside { continue }
                let blocked = warp.requires.map { !progress.defeatedBosses.contains($0) } ?? false
                    || warp.needs.map { !progress.has($0) } ?? false
                if !blocked {
                    result.append(Spot(map: warp.to, point: warp.at))
                    continue
                }
            }
            result.append(Spot(map: spot.map, point: point))
        }
        return result
    }

    @Test func theWholeGameCanBeWalked() {
        var flags: Set<StoryFlag> = []
        var bosses: Set<EnemyKind> = []
        var read: Set<PlaqueID> = []
        var chests: Set<String> = []
        var talked: Set<Resident> = []

        for _ in 0..<200 {
            let now = Self.progress(flags, bosses, read)
            let start = Spot(map: World.startMap, point: World.startPoint)
            var seen: Set<Spot> = [start]
            var queue = [start]
            var back: [Spot: [Spot]] = [:]
            var head = 0
            while head < queue.count {
                let spot = queue[head]; head += 1
                for to in Self.next(from: spot, now) {
                    back[to, default: []].append(spot)
                    if seen.insert(to).inserted { queue.append(to) }
                }
            }

            // とどいた どこからでも 街へ もどれる（動けなくなる 場所が ない）。
            var safe = Set(seen.filter { $0.map.isTown })
            var pending = Array(safe)
            while let spot = pending.popLast() {
                for from in back[spot] ?? [] where safe.insert(from).inserted { pending.append(from) }
            }
            let stuck = seen.subtracting(safe)
            if !stuck.isEmpty {
                let places = Dictionary(grouping: stuck, by: \.map).map { "\($0.key) \($0.value.count)マス" }
                Issue.record("街へ もどれない：\(places)（倒した ボス \(bosses.count)）")
                return
            }

            let before = (flags.count, bosses.count, read.count, chests.count, talked.count)
            for (id, spots) in Dictionary(grouping: seen, by: \.map) {
                let map = World.map(id)
                let points = Set(spots.map(\.point))
                func reach(_ target: Point) -> Bool { WorldTests.canReach(target, in: points, map: map) }
                for chest in map.chests where reach(chest.position) { chests.insert(chest.id) }
                for point in map.plaques.keys where reach(point) { read.insert(PlaqueID(map: id, point: point)) }
                for npc in map.npcs(now) where reach(npc.position) {
                    guard case let .resident(resident) = npc.role else { continue }
                    talked.insert(resident)
                    let scene = resident.scene(now)
                    flags.formUnion(scene.sets)
                    if let region = scene.startsExam { flags.insert(.examPassed(region)) }
                }
            }
            // ボスは 1だんかいに 1体ずつ（倒した 直後の 地図でも 動けることを 見るため）。
            for (id, spots) in Dictionary(grouping: seen, by: \.map) {
                let map = World.map(id)
                if let kind = map.bossKind, let boss = map.boss, !bosses.contains(kind),
                   WorldTests.canReach(boss, in: Set(spots.map(\.point)), map: map) {
                    bosses.insert(kind)
                    break
                }
            }
            if before == (flags.count, bosses.count, read.count, chests.count, talked.count) { break }
        }

        #expect(bosses == Set(World.all.values.compactMap(\.bossKind)), "倒せない ボスが いる")
        let allChests = Set(World.all.values.flatMap(\.chests).map(\.id))
        #expect(chests == allChests, "とれない 宝箱：\(allChests.subtracting(chests))")
        #expect(Set(World.stampPlaques).isSubset(of: read), "読めない 看板：\(Set(World.stampPlaques).subtracting(read))")
        let everyone = Set(World.all.values.flatMap(\.npcs).compactMap { npc -> Resident? in
            if case let .resident(resident) = npc.role { resident } else { nil }
        })
        #expect(talked == everyone, "会えない 人：\(everyone.subtracting(talked))")
        let missing = Story.allFlags.filter { !Self.progress(flags, bosses, read).has($0) }
        #expect(missing.isEmpty, "立たない 印：\(missing)")
    }
}

@MainActor
struct AutosaveTests {
    @Test func onlySavesWhenTheAdventureOwnsTheSlot() {
        let game = GameStateTests.makeGame()
        game.autosaves = true
        #expect(game.canAutosave == game.ownsSave)
        game.say(["テスト"])
        #expect(!game.canAutosave, "会話の 途中で きろくしようとした")
        game.advanceMessage()
        #expect(game.canAutosave == game.ownsSave)
        game.startBattle(.squidLord)
        #expect(!game.canAutosave, "戦いの 途中で きろくしようとした")
    }

    @Test func aNewGameLeavesAnOlderSaveAlone() {
        let game = GameStateTests.makeGame()
        game.autosaves = true
        game.hasSave = true
        game.newGame()
        game.say([])
        #expect(!game.ownsSave)
        #expect(!game.canAutosave)
    }

    @Test func offByDefault() {
        #expect(!GameStateTests.makeGame().canAutosave)
    }
}
