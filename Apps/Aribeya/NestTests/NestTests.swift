import Foundation
import Testing
@testable import Aribeya

@MainActor struct NestTests {
    let now = Foreman.cal.date(from: DateComponents(year: 2026, month: 6, day: 20, hour: 12))!
    let deepWinter = Foreman.cal.date(from: DateComponents(year: 2026, month: 12, day: 20, hour: 12))!
    func nest(_ f: (inout Colony) -> Void) -> Colony { var c = Colony(name: "t", since: Foreman.plus(-100, now)); f(&c); return c }
    func at(_ n: Int) -> Date { Foreman.plus(-n, now) }

    @Test func stages() {
        #expect([0, 1, 20, 21, 100, 101].map { Foreman.Stage(workers: $0) } == [.founding, .first, .first, .growing, .growing, .city])
        #expect(Foreman.rooms(workers: 0) == 2 && Foreman.rooms(workers: 1) >= 3 && Foreman.rooms(workers: 90000) == 7)
    }

    @Test func foundingQueenNeedsOnlyWater() {
        let d = Foreman.dues(nest { $0.write(Log(at: at(3), cares: [.water])) }, now: now)
        #expect(d.map(\.care) == [.water] && d[0].left == 4)
    }

    @Test func biggerNestEatsMoreOften() {
        #expect(Foreman.interval(.protein, workers: 5, asleep: false) == 7 && Foreman.interval(.protein, workers: 50, asleep: false) == 4 && Foreman.interval(.protein, workers: 500, asleep: false) == 2)
        let c = nest { $0.write(Log(at: at(3), count: Count(workers: 50), cares: [.honey, .protein, .water, .trash])) }
        #expect(Foreman.dues(c, now: now).first == .init(care: .honey, day: at(0), left: 0))
    }

    @Test func sleepingNestNeedsWaterEveryTwoWeeks() {
        let c = nest { $0.write(Log(at: at(40), count: Count(workers: 50), cares: [.water])); $0.sleeps = [Winter(start: at(10))] }
        let d = Foreman.dues(c, now: now)
        #expect(d.count == 1 && d[0].care == .water && d[0].left == 4)
        #expect(nest { $0.sleeps = [Winter(start: at(10), end: at(1))] }.asleep == nil)
    }

    @Test func firstWorkerForecast() {
        let c = nest { $0.species = .tobiiro; $0.write(Log(at: at(10), count: Count(eggs: 3))) }
        #expect(Foreman.firstWorker(c) == Foreman.plus(25, now)...Foreman.plus(50, now))
        #expect(Foreman.firstWorker(nest { _ in }) == nil)
        #expect(Foreman.firstWorker(nest { $0.write(Log(at: at(10), count: Count(eggs: 3))); $0.write(Log(at: at(1), count: Count(workers: 1))) }) == nil)
    }

    @Test func notices() {
        func ids(_ c: Colony, _ d: Date? = nil) -> [String] { Foreman.notices(c, now: d ?? now).map(\.id) }
        #expect(ids(nest { $0.write(Log(at: at(1), count: Count(queens: 0))) }) == ["queen"])
        #expect(ids(nest { $0.write(Log(at: at(9), count: Count(workers: 10))); $0.write(Log(at: at(1), count: Count(workers: 7))) }) == ["loss"])
        #expect(ids(nest { $0.write(Log(at: at(9), count: Count(workers: 10))); $0.write(Log(at: at(1), count: Count(workers: 8))) }).isEmpty)
        #expect(ids(nest { $0.write(Log(at: at(0), temp: 32)) }) == ["hot"])
        #expect(ids(nest { $0.sleeps = [Winter(start: at(5))]; $0.write(Log(at: at(0), temp: 16)) }) == ["warm"])
        #expect(ids(nest { $0.sleeps = [Winter(start: at(5))]; $0.write(Log(at: at(0), temp: 1)) }) == ["ice"])
        #expect(ids(nest { $0.sleeps = [Winter(start: at(150))] }) == ["wake"])
        #expect(ids(nest { _ in }, deepWinter) == ["winter"])
        #expect(ids(nest { $0.sleeps = [Winter(start: Foreman.plus(-20, deepWinter))] }, deepWinter).isEmpty)
    }

    @Test func knocksAreGroupedByDay() {
        let c = nest { $0.name = "A"; $0.write(Log(at: at(0), count: Count(workers: 5), cares: [.honey, .protein, .water, .trash])) }
        let p = Knock.plan([c], from: now)
        #expect(p.count == 3 && p[0].1 == "A：みつ" && p[1].1 == "A：給水、A：虫" && p[2].0 == Foreman.plus(14, now))
    }

    @Test func words() { #expect(Words.parse("２５．５") == 25.5 && Words.parse("-3") == -3 && Words.parse("61") == nil && Words.parse("x") == nil && Words.left(-2) == "2日すぎ") }

    @Test func shelfRoundTrip() throws {
        let a = URL.temporaryDirectory.appending(path: UUID().uuidString), b = URL.temporaryDirectory.appending(path: UUID().uuidString)
        let s = Shelf(root: a); var c = nest { $0.write(Log(at: at(1), count: Count(eggs: 2), photo: "p-1.jpg")) }
        s.save(c); try Data([9]).write(to: a.appending(path: "\(c.id)/p-1.jpg"))
        c = Shelf(root: a).colonies[0]; #expect(c.logs.count == 1)
        let t = Shelf(root: b), box = try Data(contentsOf: s.parcel()); try t.receive(box); try t.receive(box)
        #expect(t.colonies.count == 1 && FileManager.default.fileExists(atPath: b.appending(path: "\(c.id)/p-1.jpg").path))
        #expect(throws: (any Error).self) { try t.receive(Data("{}".utf8)) }
        t.remove(c.id); #expect(Shelf(root: b).colonies.isEmpty)
        try Data("x".utf8).write(to: a.appending(path: "\(c.id)/colony.json")); let bad = Shelf(root: a)
        #expect(bad.colonies.isEmpty && bad.broken != nil && FileManager.default.fileExists(atPath: a.appending(path: "\(c.id)/colony.json").path))
    }
}
