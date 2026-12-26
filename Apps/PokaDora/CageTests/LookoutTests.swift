import Foundation
import SwiftData
import Testing
@testable import PokaDora

struct LookoutTests {
    let now = Stamp.date(20261227)
    func ago(_ n: Int) -> Int { Stamp.back(n, from: now) }
    func ids(_ f: [Fact], months: Int? = 24, lamp: Lamp? = nil, resting: Bool = false) -> [String] { Lookout.scan(f, months: months, lamp: lamp, resting: resting, today: now).map(\.id) }

    @Test func baskingBorders() {
        #expect([34.5, 35, 38, 43, 43.5, 46, 46.5].map(Heat.basking) == [.cold, .mild, .good, .good, .hot, .hot, .danger])
        #expect([17, 21, 29, 32, 33].map(Heat.shade) == [.cold, .good, .good, .hot, .danger])
        #expect(ids([Fact(stamp: ago(0), hot: 47)]) == ["hot"])
        #expect(ids([Fact(stamp: ago(3), hot: 47)]).isEmpty)
    }

    @Test func plateFollowsAge() {
        #expect(Plate.ideal(months: 5).greens == 0.3 && Plate.ideal(months: 6).greens == 0.5 && Plate.ideal(months: 12).greens == 0.75 && Plate.ideal(months: nil).greens == 0.75)
        let buggy = (0..<4).map { Fact(stamp: ago($0), greens: 1, bugs: 3, calcium: true) }
        #expect(Plate.week(buggy, today: now) == 0.25)
        #expect(Plate.week(Array(buggy.prefix(2)), today: now) == nil)
        #expect(ids(buggy) == ["plate"] && ids(buggy, months: 3).isEmpty)
    }

    @Test func calciumAndFasting() {
        #expect(ids((0..<3).map { Fact(stamp: ago($0), greens: 3, bugs: 1) }) == ["calcium"])
        let none = (0..<3).map { Fact(stamp: ago($0), hot: 40) }
        #expect(ids(none) == ["fast"] && ids(none, resting: true).isEmpty)
        #expect(ids(Array(none.prefix(2))).isEmpty)
    }

    @Test func weightDrop() {
        func w(_ v: Double) -> [Notice] { Lookout.scan([Fact(stamp: ago(0), greens: 3, bugs: 1, weight: v), Fact(stamp: ago(20), greens: 3, bugs: 1, weight: 400)], months: 24, lamp: nil, resting: false, today: now) }
        #expect(w(385).isEmpty && w(380).first?.urgent == false && w(360).first?.urgent == true)
        #expect(ids([Fact(stamp: ago(0), weight: 300), Fact(stamp: ago(40), weight: 400)]).isEmpty)
    }

    @Test func lampCountsDays() {
        let l = Lamp(since: Stamp.date(20260627), months: 6, today: now)!
        #expect(l.left == 0 && ids([], lamp: l) == ["lamp"])
        #expect(Lamp(since: Stamp.date(20261227), months: 12, today: now)!.left == 365)
        #expect(Lamp(since: nil, months: 12) == nil)
    }

    @Test func urgentSignsComeFirst() {
        let n = Lookout.scan([Fact(stamp: ago(1), hot: 30, signs: [.tremble, .shed])], months: 24, lamp: nil, resting: false, today: now)
        #expect(n.map(\.id) == ["sign", "hot"] && n[0].title == "足がふるえる")
        #expect(ids([Fact(stamp: ago(0), signs: [.shed])]).isEmpty)
    }

    @MainActor @Test func archiveRoundTrip() throws {
        func box() throws -> ModelContext { ModelContext(try ModelContainer(for: Dragon.self, Day.self, configurations: ModelConfiguration(UUID().uuidString, isStoredInMemoryOnly: true))) }
        let a = try box(), b = try box()
        let d = Dragon(name: "ドン", morph: .red, lampSince: now)
        a.insert(d)
        let x = Day(stamp: 20261227)
        a.insert(x)
        (x.dragon, x.hot, x.greens, x.words, x.photo) = (d, 40.5, 3, "ぽかぽか", Data([1, 2]))
        try a.save()
        let file = try JSONEncoder().encode(Archive([d]))
        try Archive.restore(file, into: b)
        try Archive.restore(file, into: b)
        let got = try b.fetch(FetchDescriptor<Dragon>())
        #expect(got.count == 1 && got[0].morph == .red && got[0].days.count == 1)
        #expect(got[0].days[0].hot == 40.5 && got[0].days[0].words == "ぽかぽか" && got[0].days[0].photo == Data([1, 2]))
        #expect(throws: (any Error).self) { try Archive.restore(Data("{}".utf8), into: b) }
    }
}
