import Foundation
import Testing
@testable import ShimaShippo

@MainActor struct ForestTests {
    let now = Cal.g.date(from: DateComponents(year: 2026, month: 12, day: 27, hour: 10))!
    func day(_ back: Int) -> Date { Cal.start(Cal.add(-back, to: now)) }
    func pet(_ n: [Note]) -> Chipmunk { var c = Chipmunk(name: "t"); n.forEach { c.put($0) }; return c }
    func ids(_ n: [Note]) -> [String] { SeasonRing.words(for: pet(n), today: now).map(\.id) }

    @Test(arguments: [(9.9, "冷えすぎ"), (10, "寒い"), (14.9, "寒い"), (15, "すこし低め"), (20, "ちょうどいい"), (25, "ちょうどいい"), (25.1, "すこし暑い"), (28, "暑すぎ")])
    func roomBands(t: Double, label: String) { #expect(SeasonRing.Room(t).label == label) }

    @Test func torpor() {
        #expect(ids([Note(day: day(0), sleep: .cold)]) == ["cold"])
        #expect(ids([Note(day: day(0), sleep: .nested, room: 12)]) == ["nested"])
        #expect(ids([Note(day: day(0), sleep: .nested, room: 22)]).isEmpty)
        #expect(ids([Note(day: day(1), room: 14)]) == ["chill"])
        #expect(ids([Note(day: day(2), room: 5)]).isEmpty)
        #expect(ids([Note(day: day(0), room: 30)]) == ["hot"])
    }

    @Test func wildSeason() {
        var n = (3...12).map { Note(day: day($0), mood: .wild) }
        #expect(SeasonRing.wildRun(pet(n), today: now) == 13)
        n += [Note(day: day(2), mood: .normal), Note(day: day(1), mood: .sweet)]
        #expect(SeasonRing.wildRun(pet(n), today: now) == 13)
        n.append(Note(day: day(0), mood: .normal))
        #expect(SeasonRing.wildRun(pet(n), today: now) == nil)
        #expect(SeasonRing.wildSpans(pet(n)) == [.init(lowerBound: day(12), upperBound: day(3))])
        #expect(SeasonRing.wildRun(pet([Note(day: day(30), mood: .wild)]), today: now) == nil)
    }

    @Test func freshFood() {
        #expect(ids([Note(day: day(2), foods: [.fruit])]) == ["fresh"])
        #expect(ids([Note(day: day(1), foods: [.green])]).isEmpty)
        #expect(ids([Note(day: day(5), foods: [.nut, .seed])]).isEmpty)
        #expect(ids([Note(day: day(5), foods: [.green]), Note(day: day(3), tidied: true)]).isEmpty)
        #expect(ids([Note(day: day(5), foods: [.green], tidied: true), Note(day: day(2), foods: [.bug])]) == ["fresh"])
    }

    @Test func weightDrop() {
        #expect(ids([Note(day: day(20), grams: 100), Note(day: day(0), grams: 90)]) == ["drop"])
        #expect(ids([Note(day: day(20), grams: 100), Note(day: day(0), grams: 91)]).isEmpty)
        #expect(ids([Note(day: day(61), grams: 100), Note(day: day(0), grams: 80)]).isEmpty)
    }

    @Test func ringTakesUsualMood() {
        let jan1 = Cal.g.date(from: DateComponents(year: 2026, month: 1, day: 1))!
        let r = SeasonRing.ring(pet([Note(day: jan1, mood: .wild), Note(day: Cal.add(1, to: jan1), mood: .sweet), Note(day: Cal.add(7, to: jan1), mood: .wild), Note(day: Cal.add(8, to: jan1), mood: .sweet), Note(day: Cal.add(9, to: jan1), mood: .sweet), Note(day: Cal.add(364, to: jan1), mood: .normal), Note(day: Cal.add(-1, to: jan1), mood: .wild)]), year: 2026)
        #expect(r.count == 52 && r[0] == .wild && r[1] == .sweet && r[2] == nil && r[51] == .normal)
    }

    @Test func numbers() { #expect(Num.read("２１．５", -10...50) == 21.5 && Num.read("401", 1...400) == nil && Num.read("あ", 1...400) == nil) }

    @Test func burrowKeepsAndMoves() throws {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString), other = URL.temporaryDirectory.appending(path: UUID().uuidString)
        let a = Burrow(folder: root)
        var c = pet([Note(day: day(0), mood: .sweet, photo: "x.jpg")]); c.name = "くるみ"
        try Data([7]).write(to: root.appending(path: "photos/x.jpg"))
        a.keep(c)
        #expect(Burrow(folder: root).all == [c])
        let b = Burrow(folder: other), box = try Data(contentsOf: a.crate())
        try b.uncrate(box); try b.uncrate(box)
        #expect(b.all == [c] && FileManager.default.fileExists(atPath: other.appending(path: "photos/x.jpg").path))
        #expect(throws: (any Error).self) { try b.uncrate(Data("{}".utf8)) }
        // こわれたファイルは消さずに残す
        try Data("x".utf8).write(to: root.appending(path: "burrow.json"))
        #expect(Burrow(folder: root).all.isEmpty)
        #expect(try FileManager.default.contentsOfDirectory(atPath: root.path).contains { $0.hasSuffix(".bak") })
    }
}
