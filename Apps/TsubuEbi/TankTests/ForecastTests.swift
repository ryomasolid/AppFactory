import Foundation
import Testing
import UIKit
@testable import TsubuEbi

@MainActor struct ForecastTests {
    let now = Date.greg.date(from: DateComponents(year: 2026, month: 12, day: 27, hour: 12))!
    func tank(_ f: (inout Tank) -> Void = { _ in }) -> Tank { var t = Tank(name: "t", breed: .redBee, made: now.adding(-100)); f(&t); return t }
    func water(_ ago: Int, _ v: [Gauge: Double]) -> Entry { Entry(at: now.adding(-ago), kind: .measure, values: Dictionary(uniqueKeysWithValues: v.map { ($0.rawValue, $1) })) }

    @Test func daysFollowTemperature() {
        #expect([22, 24, 20, 30, 10].map(Forecast.base) == [28, 24, 32, 21, 36])
        let b = Brood(name: "a", found: now.adding(-10))
        #expect(Forecast(b, in: tank()).from == b.found.adding(25) && Forecast(b, in: tank()).to == b.found.adding(31))
        // 抱卵中に測った 24℃ だけを使う
        let t = tank { $0.entries = [water(30, [.temp: 18]), water(5, [.temp: 24])] }
        #expect(Forecast(b, in: t).left(now) == 11)
        #expect(Forecast(b, in: tank { $0.entries = [water(30, [.temp: 20])] }).left(now) == 19)
    }

    @Test func learnsFromOwnHatches() {
        let t = tank { $0.broods = [Brood(name: "old", found: now.adding(-60), end: .hatched, ended: now.adding(-28)), Brood(name: "bad", found: now.adding(-20), end: .dropped, ended: now.adding(-18))] }
        #expect(Forecast.habit(t) == 4 && Forecast.habit(tank()) == nil)
        #expect(Forecast(Brood(name: "b", found: now), in: t).left(now) == 29)
        #expect(Forecast.habit(tank { $0.broods = [Brood(name: "x", found: now.adding(-90), end: .hatched, ended: now)] }) == 7)
    }

    @Test func eyesShortenTheWindow() {
        let f = Forecast(Brood(name: "a", found: now.adding(-20), eyes: now), in: tank())
        #expect(f.left(now) == 3 && f.state(now) == .waiting && f.state(now.adding(5)) == .soon && f.state(now.adding(6)) == .late)
    }

    @Test func populationAddsUp() {
        #expect(tank().population == nil)
        let t = tank { t in
            t.entries = [Entry(at: now.adding(-50), kind: .loss, amount: 9), Entry(at: now.adding(-20), kind: .census, amount: 30), Entry(at: now.adding(-3), kind: .loss, amount: 2)]
            t.broods = [Brood(name: "a", found: now.adding(-60), end: .hatched, ended: now.adding(-30), babies: 50), Brood(name: "b", found: now.adding(-40), end: .hatched, ended: now.adding(-10), babies: 12)]
        }
        #expect(t.population == 40)
    }

    @Test func patrolWarns() {
        func ids(_ e: [Entry]) -> [String] { Patrol.check(tank { $0.entries = e }, now: now).map(\.id) }
        #expect(ids([water(0, [.temp: 22, .ph: 6.2, .gh: 5, .tds: 130])]).isEmpty)
        let hot = Patrol.check(tank { $0.entries = [water(0, [.temp: 26])] }, now: now)
        #expect(hot.map(\.id) == ["temp"] && hot[0].strong)
        #expect(Patrol.check(tank { $0.entries = [water(0, [.temp: 25.5])] }, now: now).first?.strong == false)
        #expect(ids([water(4, [.temp: 30])]).isEmpty)
        #expect(ids([water(0, [.gh: 9])]) == ["water"])
        #expect(ids([water(2, [.tds: 120]), water(0, [.tds: 150])]) == ["jump"])
        #expect(ids([water(9, [.tds: 120]), water(0, [.tds: 150])]).isEmpty)
        #expect(ids([water(1, [.ph: 6.0]), water(0, [.ph: 6.5])]) == ["jump"])
    }

    @Test func lossesPointToPlants() {
        let lost = [Entry(at: now.adding(-1), kind: .loss, amount: 1), Entry(at: now, kind: .loss, amount: 2)]
        #expect(Patrol.check(tank { $0.entries = lost }, now: now).first?.id == "loss")
        #expect(Patrol.check(tank { $0.entries = lost + [Entry(at: now.adding(-6), kind: .plant)] }, now: now).first?.detail.contains("農薬") == true)
        #expect(Patrol.check(tank { $0.entries = [lost[1], Entry(at: now.adding(-7), kind: .loss, amount: 5)] }, now: now).isEmpty)
    }

    @Test func shelfKeepsAndMoves() throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let a = Shelf(root: dir)
        let pic = UIGraphicsImageRenderer(size: CGSize(width: 30, height: 20)).image { _ in }
        var t = tank()
        t.entries = [Entry(at: now, kind: .note, text: "つまつま", picture: a.hang(pic))]
        a.put(t)
        try Data("x".utf8).write(to: dir.appending(path: "bad.tank"))
        let b = Shelf(root: dir)
        #expect(b.tanks == [t] && b.picture(t.entries[0].picture!) != nil)
        #expect(FileManager.default.fileExists(atPath: dir.appending(path: "bad.tank.broken").path))
        let c = Shelf(root: nil)
        c.put(tank { $0.name = "べつの水そう" })
        try c.open(b.crate())
        try c.open(b.crate())
        #expect(c.tanks.count == 2 && c.tanks[1].entries[0].text == "つまつま" && c.picture(c.tanks[1].entries[0].picture!) != nil)
        #expect(throws: (any Error).self) { try c.open(Data("{}".utf8)) }
        let name = t.entries[0].picture!
        b.discard(t)
        #expect(b.tanks.isEmpty && b.picture(name) == nil && Shelf(root: dir).tanks.isEmpty)
    }
}
