import Foundation
@testable import HeraCafe
import Testing

struct StairsTests {
    let t = 20800

    @Test func goesDownOneStepAWeek() {
        let s = Stairs(start: t, base: 360, goal: 180, percent: 15)
        #expect(s.drop == 55)
        #expect(s.steps.map(\.limit) == [305, 250, 180])
        #expect(s.steps.map(\.from) == [t, t + 7, t + 14])
        #expect(s.steps.last?.until == nil)
        #expect(s.step(on: t - 1) == nil)
        #expect(s.step(on: t + 6)?.id == 0)
        #expect(s.step(on: t + 500)?.limit == 180)
    }

    @Test func alwaysArrives() {
        for base in [20, 45, 90, 333, 2000] {
            for goal in [0, base / 2, base] {
                for p in [10, 15, 25] {
                    let s = Stairs(start: t, base: base, goal: goal, percent: p).steps
                    #expect(s.last?.limit == goal && s.count <= 11)
                }
            }
        }
    }

    @Test func stayingMovesTheRest() {
        var s = Stairs(start: t, base: 360, goal: 180, percent: 15)
        s.stay(on: t + 8)
        #expect(s.steps.map(\.from) == [t, t + 7, t + 21])
        #expect(s.step(on: t + 15)?.id == 1)
        let before = s
        s.stay(on: t + 100)
        #expect(s == before)
    }

    @Test func dayNumbersIgnoreTimeZones() {
        var tokyo = Calendar(identifier: .gregorian), la = tokyo
        tokyo.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        la.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        func at(_ c: Calendar, _ h: Int) -> Int { DayNo.of(c.date(from: DateComponents(year: 2027, month: 3, day: 1, hour: h))!, calendar: c) }
        #expect(at(tokyo, 0) == at(la, 23))
        #expect(DayNo.md(at(tokyo, 5) - 1) == "2/28")
        #expect(DayNo.of(DayNo.noon(t)) == t)
    }

    @Test func drinkAmounts() {
        let d = Dictionary(uniqueKeysWithValues: Drink.shelf.map { ($0.id, $0.mg()) })
        #expect(d["coffee"] == 90 && d["instant"] == 80 && d["black"] == 45 && d["green"] == 30 && d["decaf"] == 9 && d["energy"] == 80)
        #expect(Drink.shelf[0].mg(0.5) == 45)
    }

    @Test func advice() {
        var b = Book()
        b.stairs = Stairs(start: t - 10, base: 400, goal: 100, percent: 10)
        func ids() -> [String] { Advice.make(b, today: t).map(\.id) }
        #expect(ids().isEmpty)
        b.sips = [Sip(day: t, minute: 1, name: "", icon: "", mg: 250)]
        #expect(ids().isEmpty)
        b.expecting = true
        #expect(ids() == ["ceiling"])
        b.expecting = false
        b.notes = [t: Note(signs: ["headache": 2]), t - 2: Note(signs: ["headache": 3])]
        #expect(ids() == ["stay"])
        for i in 0..<7 { b.notes[t - i] = Note(signs: ["headache": 2]) }
        #expect(ids() == ["doctor"])
        b.notes = [t - 1: Note(none: true)]
        #expect(ids() == ["fast"])
        b.stairs?.start = t - 7
        b.notes = [:]
        #expect(ids() == ["down"])
    }

    @Test func lateSleepNeedsThreeEach() {
        var b = Book()
        for i in 1...6 {
            b.sips.append(Sip(day: t - i, minute: i <= 3 ? 1200 : 500, name: "", icon: "", mg: 90))
            b.notes[t - i + 1] = Note(night: i <= 3 ? 2 : 0)
        }
        let s = LateSleep(b, today: t)
        #expect(s?.late == 2 && s?.early == 0 && s?.lateDays == 3)
        b.sips.removeLast()
        #expect(LateSleep(b, today: t) == nil)
    }

    @Test func savesAndKeepsBrokenFiles() throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let f = dir.appending(path: "a.json")
        let k = Keeper(file: f)
        k.book.stairs = Stairs(start: t, base: 300, goal: 100, percent: 10, stays: [2: 1])
        k.drink(Drink.shelf[0], size: 0.5, on: t)
        k.note(t) { $0.night = 1 }
        #expect(Keeper(file: f).book == k.book)
        k.note(t) { $0.night = nil }
        #expect(k.book.notes[t] == nil)
        try Data("x".utf8).write(to: f)
        let again = Keeper(file: f)
        #expect(again.trouble && again.book == Book())
        #expect(try FileManager.default.contentsOfDirectory(atPath: dir.path).count == 1)
    }
}
