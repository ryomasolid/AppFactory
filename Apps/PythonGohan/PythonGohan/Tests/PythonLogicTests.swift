import Foundation
import Testing
@testable import PythonGohan

private let cal = Calendar.current
private let now = cal.date(from: DateComponents(year: 2026, month: 12, day: 20, hour: 12))!
private func ago(_ d: Int) -> Date { cal.date(byAdding: .day, value: -d, to: now)! }

struct FastingTests {
    @Test func oneMissIsNotAFast() {
        let f = Fasting.read([FeedTry(on: ago(20), outcome: .ate), FeedTry(on: ago(10), outcome: .refused)], [], now: now)
        #expect(f?.isOn == false)
        #expect(f?.signs.isEmpty == true)
    }

    @Test func steadyWeightIsCalm() {
        let tries = [FeedTry(on: ago(60), outcome: .ate), FeedTry(on: ago(50), outcome: .refused), FeedTry(on: ago(40), outcome: .refused)]
        let ms = [MassPoint(on: ago(62), g: 1400), MassPoint(on: ago(1), g: 1370)]
        let f = Fasting.read(tries, ms, now: now)!
        #expect(f.days == 60)
        #expect(f.misses == 2)
        #expect(f.signs.map { $0.weight } == [.info])
    }

    @Test func weightLossRaisesTheLevel() {
        let tries = [FeedTry(on: ago(60), outcome: .ate), FeedTry(on: ago(50), outcome: .refused), FeedTry(on: ago(40), outcome: .refused)]
        let watch = Fasting.read(tries, [MassPoint(on: ago(61), g: 1000), MassPoint(on: ago(1), g: 930)], now: now)!
        #expect(watch.signs.first?.weight == .watch)
        let act = Fasting.read(tries, [MassPoint(on: ago(61), g: 1000), MassPoint(on: ago(1), g: 880)], now: now)!
        #expect(act.signs.first?.weight == .act)
        #expect(act.signs.first?.title.contains("−12%") == true)
    }

    @Test func startWeightFallsBackToFirstAfter() {
        let tries = [FeedTry(on: ago(30), outcome: .ate), FeedTry(on: ago(20), outcome: .refused), FeedTry(on: ago(10), outcome: .refused)]
        let f = Fasting.read(tries, [MassPoint(on: ago(25), g: 500), MassPoint(on: ago(2), g: 480)], now: now)!
        #expect(f.startGrams == 500)
        #expect(f.nowGrams == 480)
    }
}

struct FeedingTests {
    @Test func intervalGrowsWithWeight() {
        #expect(Feeding.interval(grams: 90) == 5)
        #expect(Feeding.interval(grams: 400) == 7)
        #expect(Feeding.interval(grams: 1200) == 10)
        #expect(Feeding.interval(grams: 2000) == 14)
        #expect(Feeding.interval(grams: nil) == 7)
    }

    @Test func regurgitationWaitsTwoWeeks() {
        let p = Feeding.plan([FeedTry(on: ago(3), outcome: .regurgitated)], grams: 400, now: now)
        #expect(p.why == .afterRegurgitation)
        #expect(Days.between(ago(3), p.due) == 14)
        let s = Feeding.signs([FeedTry(on: ago(3), outcome: .regurgitated)], grams: 400, now: now)
        #expect(s.map { $0.weight } == [.watch])
    }

    @Test func twoRegurgitationsInAMonthIsUrgent() {
        let s = Feeding.signs([FeedTry(on: ago(25), outcome: .regurgitated), FeedTry(on: ago(5), outcome: .regurgitated)], grams: 400, now: now)
        #expect(s.first?.weight == .act)
    }

    @Test func preyRangeAndBigPrey() {
        #expect(Feeding.preyRange(grams: 1000) == 100...150)
        let s = Feeding.signs([FeedTry(on: ago(2), outcome: .ate, grams: 90)], grams: 400, now: now)
        #expect(s.first?.title.contains("大きめ") == true)
    }
}

struct MoltingTests {
    @Test func blueEyesCountDays() {
        let p = Molting.phase([ShedSpan(blueOn: ago(4))], now: now)
        #expect(p == .blue(day: 5, since: ago(4)))
        #expect(Molting.signs([ShedSpan(blueOn: ago(20))], now: now).first?.weight == .watch)
    }

    @Test func cycleFromLastSheds() {
        let spans = [ShedSpan(shedOn: ago(150)), ShedSpan(shedOn: ago(100)), ShedSpan(shedOn: ago(56))]
        #expect(Molting.cycle(spans) == 47)
        if case .clear(let next, let every) = Molting.phase(spans, now: now) {
            #expect(every == 47)
            #expect(next.map { Days.between(ago(56), $0) } == 47)
        } else {
            Issue.record("脱皮前ではないはず")
        }
    }

    @Test func badShedsTwiceAsksForHumidity() {
        let spans = [ShedSpan(shedOn: ago(60), quality: .pieces), ShedSpan(shedOn: ago(5), quality: .eyecaps)]
        let titles = Molting.signs(spans, now: now).map { $0.title }
        #expect(titles.contains("目に皮が残っている"))
        #expect(titles.contains { $0.contains("2回つづけて") })
    }
}

struct HabitatTests {
    @Test func coldHotSideAndDryAir() {
        let s = Habitat.signs([AirReading(at: ago(0), hot: 27, cool: 24, humidity: 40)], blue: false, now: now)
        #expect(s.contains { $0.title.contains("ホット側が低い") })
        #expect(s.contains { $0.title.contains("湿度") })
    }

    @Test func scorchingIsUrgent() {
        #expect(Habitat.signs([AirReading(at: ago(0), hot: 37, cool: 27)], blue: false, now: now).first?.weight == .act)
    }

    @Test func goodCageIsQuiet() {
        #expect(Habitat.signs([AirReading(at: ago(1), hot: 31.5, cool: 26, humidity: 60)], blue: false, now: now).isEmpty)
    }

    @Test func blueNeedsMoreHumidity() {
        #expect(Habitat.signs([AirReading(at: ago(1), hot: 31.5, cool: 26, humidity: 55)], blue: true, now: now).count == 1)
    }
}

struct MassTests {
    @Test func dropWhileEatingIsWatched() {
        let ms = [MassPoint(on: ago(31), g: 1000), MassPoint(on: ago(0), g: 880)]
        #expect(Mass.signs(ms, fasting: false, now: now).first?.weight == .watch)
        #expect(Mass.signs(ms, fasting: true, now: now).isEmpty)
    }
}
