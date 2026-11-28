import Foundation
import Testing
@testable import ShizukuMushi

struct CareRuleTests {
    let now = Calendar.current.date(from: DateComponents(year: 2026, month: 5, day: 10, hour: 20))!

    func at(_ n: Int, _ h: Int = 9) -> Date {
        Calendar.current.date(bySettingHour: h, minute: 0, second: 0, of: Day.shift(-n, now))!
    }

    @Test func hydrationFromChecksAndMists() {
        let mists = [MistMark(at: at(1, 8), sawDrinking: false), MistMark(at: at(5, 8), sawDrinking: true)]
        let checks = [CheckMark(day: Calendar.current.startOfDay(for: at(0)), urate: .orange, eye: .sunken, tone: .dark)]
        let h = Hydration.hints(mists, checks: checks, target: 3, now: now)
        #expect(h.filter { $0.level == .urgent }.count == 2)
        #expect(h.contains { $0.title == "きのうの霧吹きは1回" })
        #expect(h.contains { $0.title == "飲むのを見てから5日" })
        #expect(h.contains { $0.title == "体の色が暗い" })
        let ok = Hydration.hints([MistMark(at: at(1, 8), sawDrinking: true), MistMark(at: at(1, 18), sawDrinking: false)], checks: [], target: 2, now: now)
        #expect(ok.isEmpty)
        // 古いチェックは見ない。
        let old = [CheckMark(day: Calendar.current.startOfDay(for: at(5)), urate: .orange, eye: nil, tone: nil)]
        #expect(Hydration.hints([], checks: old, target: 2, now: now).isEmpty)
    }

    @Test func dustingRotation() {
        #expect(Dusting.next([], now: now) == .calciumD3)
        let a = [FeedMark(at: at(3), dust: .calciumD3, count: 5)]
        #expect(Dusting.next(a, now: now) == .vitamin)
        let b = a + [FeedMark(at: at(2), dust: .vitamin, count: 5)]
        #expect(Dusting.next(b, now: now) == .calcium)
        let c = [FeedMark(at: at(15), dust: .calciumD3, count: 5), FeedMark(at: at(2), dust: .vitamin, count: 5)]
        #expect(Dusting.next(c, now: now) == .calciumD3)
    }

    @Test func dustingWarnings() {
        let d3 = [20, 12, 4].map { FeedMark(at: at($0), dust: .calciumD3, count: 5) }
        #expect(Dusting.hints(d3, now: now).map(\.title) == ["30日でD3入りが3回"])
        let none = [3, 2, 1].map { FeedMark(at: at($0), dust: .none, count: 5) }
        #expect(Dusting.hints(none, now: now).first?.title == "3回つづけてカルシウムなし")
        let vit = [3, 2, 1].map { FeedMark(at: at($0), dust: .vitamin, count: 5) }
        #expect(Dusting.hints(vit, now: now).count == 2)
    }

    @Test func mealInterval() {
        #expect(Meals.interval(months: 3) == 1)
        #expect(Meals.interval(months: 8) == 2)
        #expect(Meals.interval(months: 20) == 3)
        #expect(Meals.interval(months: nil) == 2)
        let f = [FeedMark(at: at(5), dust: .calcium, count: 5)]
        #expect(Day.count(now, Meals.nextDay(f, months: 20, now: now)) == -2)
        #expect(Meals.hints(f, months: 20, now: now).first?.title == "ごはんから5日")
        #expect(Meals.hints([FeedMark(at: at(2), dust: .calcium, count: 5)], months: 20, now: now).isEmpty)
    }

    @Test func climateBySpecies() {
        let t = [TempMark(at: at(1), basking: 28, ambient: 31, night: 25)]
        let v = Climate.hints(t, species: .veiled, now: now)
        #expect(v.count == 3)
        #expect(v[0].title.contains("低め"))
        let j = Climate.hints([TempMark(at: at(1), basking: 28, ambient: 22, night: 15)], species: .jackson, now: now)
        #expect(j.isEmpty)
        #expect(Climate.hints([TempMark(at: at(5), basking: 20, ambient: nil, night: nil)], species: .veiled, now: now).isEmpty)
    }

    @Test func weightChange() {
        let w = [WeightMark(at: at(28), grams: 100), WeightMark(at: at(14), grams: 98), WeightMark(at: at(0), grams: 89)]
        let c = Weight.change(w)!
        #expect(c.days == 28 && abs(c.ratio + 0.11) < 0.0001)
        #expect(Weight.hints(w, female: false, now: now).first?.level == .urgent)
        let gain = [WeightMark(at: at(28), grams: 100), WeightMark(at: at(0), grams: 118)]
        #expect(Weight.hints(gain, female: true, now: now).first?.level == .info)
        #expect(Weight.hints(gain, female: false, now: now).isEmpty)
        #expect(Weight.change([WeightMark(at: at(10), grams: 100), WeightMark(at: at(0), grams: 90)]) == nil)
    }

    @Test func formatting() {
        #expect(Fmt.c(32) == "32℃")
        #expect(Fmt.pct(-0.104) == "-10%")
        #expect(Fmt.num("３２.５") == 32.5)
    }
}
