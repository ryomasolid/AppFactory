import Foundation
import Testing
@testable import KingyoKarte

struct KarteLogicTests {
    let now = Calendar.current.date(from: DateComponents(year: 2026, month: 7, day: 20, hour: 12))!

    func back(_ n: Int) -> Date { Calendar.current.startOfDay(for: Cal.plus(-n, now)) }

    func plan(_ i: Illness = .whiteSpot, start: Int = 3, salt: Double = 0.5, dose: Double = 0, heat: Double? = 28, fasting: Bool = true) -> CurePlan {
        CurePlan(start: back(start), end: nil, illness: i, salt: salt, medicine: "", dose: dose, unit: "mL", heat: heat, fasting: fasting, liters: 10)
    }

    @Test func saltAndMedicine() {
        #expect(Dosing.salt(liters: 10, percent: 0.5) == 50)
        #expect(abs(Dosing.salt(liters: 57, percent: 0.3) - 171) < 0.001)
        #expect(Dosing.medicine(liters: 25, per10L: 2) == 5)
        let s = Dosing.steps(liters: 10, percent: 0.5)
        #expect(s.map(\.addGrams) == [30, 20])
        #expect(Dosing.steps(liters: 10, percent: 0.3).count == 1)
        #expect(Dosing.steps(liters: 10, percent: 0).isEmpty)
        let t = Dosing.taper(from: 0.6, days: 2)
        #expect(abs(t[0] - 0.4) < 0.0001 && abs(t[1] - 0.2667) < 0.001)
        #expect(Dosing.read("１２.５") == 12.5)
        #expect(Dosing.read("-1") == nil)
    }

    @Test func dayCountAndTrend() {
        #expect(Course.day(plan(start: 3), now: now) == 4)
        let log = [Mood.same, .better, .better, .better].enumerated().map { DayEntry(day: back(4 - $0.offset), temp: nil, changed: false, mood: $0.element, ate: nil) }
        #expect(Course.trend(log) == .improving)
        #expect(Course.trend(Array(log.prefix(1))) == .steady)
        let bad = [DayEntry(day: back(1), temp: nil, changed: false, mood: .worse, ate: nil), DayEntry(day: back(0), temp: nil, changed: false, mood: .worse, ate: nil)]
        #expect(Course.trend(bad) == .worsening)
        #expect(Course.trend([]) == .unknown)
    }

    @Test func alertsForWaterTempAndWorsening() {
        let p = plan(start: 4, dose: 2)
        let log = [DayEntry(day: back(1), temp: 25, changed: false, mood: .worse, ate: nil),
                   DayEntry(day: back(0), temp: nil, changed: false, mood: .worse, ate: nil)]
        let a = Course.alerts(p, log, fishName: "ふく", now: now)
        #expect(a.contains { $0.tone == .act })
        #expect(a.contains { $0.head.contains("治療水を換えて4日") && $0.body.contains("塩 17g") && $0.body.contains("薬 0.7mL") })
        #expect(a.contains { $0.head.contains("目標より低め") })
        #expect(!a.contains { $0.head.contains("治療4日目") }) // きょう記録ずみ
        let fresh = Course.alerts(plan(start: 0), [], fishName: "ふく", now: now)
        #expect(fresh.map(\.head) == ["ふく・治療1日目"])
        var ended = p
        ended.end = back(0)
        #expect(Course.alerts(ended, log, fishName: "ふく", now: now).isEmpty)
    }

    @Test func longAndReadyToFinish() {
        let long = Course.alerts(plan(.finRot, start: 20, heat: nil, fasting: false), [DayEntry(day: back(0), temp: nil, changed: true, mood: .same, ate: nil)], fishName: "べに", now: now)
        #expect(long.contains { $0.head.contains("21日目") })
        let good = (0..<3).map { DayEntry(day: back($0), temp: nil, changed: $0 == 0, mood: .better, ate: nil) }
        let ready = Course.alerts(plan(.finRot, start: 8, heat: nil, fasting: false), good, fishName: "べに", now: now)
        #expect(ready.contains { $0.head.contains("もどし") })
    }

    @Test func waterChangeOverdue() {
        #expect(Water.overdue(last: back(7), every: 7, now: now) == nil)
        #expect(Water.overdue(last: back(9), every: 7, now: now) == 9)
        #expect(Water.alert(title: "60cm", last: back(15), every: 7, now: now)?.tone == .caution)
        #expect(Water.alert(title: "60cm", last: nil, every: 7, now: now) == nil)
    }

    @Test func suspectsFromSymptoms() {
        #expect(Suspect.illnesses([.whiteDots, .clamped, .whiteDots]) == [.whiteSpot])
        #expect(Suspect.illnesses([.noFood, .bottom]).isEmpty)
        #expect(Suspect.advice([.gasping], round: false).contains("酸素"))
        #expect(Suspect.advice([.upsideDown], round: true).contains("丸い"))
    }

    @Test func historyRows() {
        var a = plan(.whiteSpot, start: 30)
        a.end = back(21)
        var b = plan(.whiteSpot, start: 60)
        b.end = back(55)
        let rows = History.rows([(a, .cured), (b, .lost), (plan(.finRot), nil)])
        #expect(rows.count == 2)
        #expect(rows[0] == History.Row(illness: .whiteSpot, count: 2, cured: 1, meanDays: 8))
        #expect(rows[1].meanDays == nil)
    }
}
