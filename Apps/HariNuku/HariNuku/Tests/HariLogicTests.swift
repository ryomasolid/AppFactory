import Foundation
import Testing
@testable import HariNuku

private let cal = Calendar.current
private let now = cal.date(from: DateComponents(year: 2026, month: 12, day: 10, hour: 8))!
private func hoursAgo(_ h: Double) -> Date { now.addingTimeInterval(-h * 3600) }
private func daysAgo(_ d: Int) -> Date { cal.date(byAdding: .day, value: -d, to: cal.startOfDay(for: now))! }

struct WarmthTests {
    let comfort = Comfort()

    @Test func coldIsUrgent() {
        let n = Warmth.notices([TempPoint(at: hoursAgo(1), c: 19.4, rh: nil)], comfort: comfort, now: now)
        #expect(n.first?.level == .urgent)
        #expect(n.first?.headline.contains("擬似冬眠") == true)
    }

    @Test func slightlyCoolIsCaution() {
        let n = Warmth.notices([TempPoint(at: hoursAgo(1), c: 22.5, rh: nil)], comfort: comfort, now: now)
        #expect(n.map { $0.level } == [.caution])
    }

    @Test func hotIsUrgentAndWarmIsCaution() {
        #expect(Warmth.notices([TempPoint(at: hoursAgo(1), c: 32.5, rh: nil)], comfort: comfort, now: now).first?.level == .urgent)
        #expect(Warmth.notices([TempPoint(at: hoursAgo(1), c: 30.0, rh: nil)], comfort: comfort, now: now).first?.level == .caution)
    }

    @Test func goodNowButColdOvernight() {
        let temps = [TempPoint(at: hoursAgo(3), c: 21.0, rh: nil), TempPoint(at: hoursAgo(1), c: 25.0, rh: nil)]
        let n = Warmth.notices(temps, comfort: comfort, now: now)
        #expect(n.count == 1)
        #expect(n.first?.level == .hint)
        #expect(n.first?.headline.contains("21.0℃") == true)
    }

    @Test func goodAndFreshIsQuiet() {
        let n = Warmth.notices([TempPoint(at: hoursAgo(1), c: 26, rh: 50)], comfort: comfort, now: now)
        #expect(n.isEmpty)
    }

    @Test func staleAndDryAreHints() {
        let n = Warmth.notices([TempPoint(at: hoursAgo(15), c: 26, rh: 30)], comfort: comfort, now: now)
        #expect(n.count == 2)
        #expect(n.allSatisfy { $0.level == .hint })
    }

    @Test func customRangeMovesTheLine() {
        let wide = Comfort(low: 22, high: 30)
        #expect(Warmth.notices([TempPoint(at: hoursAgo(1), c: 23, rh: nil)], comfort: wide, now: now).isEmpty)
        #expect(wide.band(19.9) == .torpor)
    }
}

struct AppetiteTests {
    private func week(_ ate: Double) -> [NightFact] {
        (2...8).map { NightFact(night: daysAgo($0), ate: ate) }
    }

    @Test func usualNeedsThreeNights() {
        let two = [NightFact(night: daysAgo(3), ate: 10), NightFact(night: daysAgo(2), ate: 12)]
        #expect(Appetite.usual(two, before: daysAgo(1)) == nil)
        #expect(Appetite.usual(week(18), before: daysAgo(1)) == 18)
    }

    @Test func halfIsCaution() {
        let n = Appetite.notices(week(18) + [NightFact(night: daysAgo(1), ate: 8)], now: now)
        #expect(n.map { $0.level } == [.caution])
    }

    @Test func twoBadNightsIsUrgent() {
        let nights = (3...9).map { NightFact(night: daysAgo($0), ate: 18) }
            + [NightFact(night: daysAgo(2), ate: 3), NightFact(night: daysAgo(1), ate: 2)]
        let n = Appetite.notices(nights, now: now)
        #expect(n.first?.level == .urgent)
    }

    @Test func wobblyAndChillyAreUrgent() {
        var last = NightFact(night: daysAgo(1), ate: 18)
        last.wobbly = true
        last.chilly = true
        let n = Appetite.notices(week(18) + [last], now: now)
        #expect(n.count == 2)
        #expect(n.allSatisfy { $0.level == .urgent })
    }

    @Test func noPoopTwoNightsIsUrgent() {
        var a = NightFact(night: daysAgo(2), ate: 18)
        a.poop = .none
        var b = NightFact(night: daysAgo(1), ate: 18)
        b.poop = .none
        let n = Appetite.notices((3...9).map { NightFact(night: daysAgo($0), ate: 18) } + [a, b], now: now)
        #expect(n.contains { $0.level == .urgent && $0.headline.contains("うんち") })
    }

    @Test func oldRecordsStayQuiet() {
        var old = NightFact(night: daysAgo(4), ate: 0)
        old.wobbly = true
        #expect(Appetite.notices([old], now: now).isEmpty)
    }
}

struct WeightTests {
    @Test func tenPercentDropIsUrgent() {
        let pts = [GramPoint(on: daysAgo(10), g: 400), GramPoint(on: daysAgo(8), g: 400), GramPoint(on: daysAgo(0), g: 356)]
        let n = Weight.notices(pts, months: 20, now: now)
        #expect(n.first?.level == .urgent)
    }

    @Test func fivePercentDropIsCaution() {
        let pts = [GramPoint(on: daysAgo(9), g: 400), GramPoint(on: daysAgo(0), g: 378)]
        #expect(Weight.notices(pts, months: 20, now: now).map { $0.level } == [.caution])
    }

    @Test func steadyIsQuiet() {
        let pts = stride(from: 30, through: 0, by: -3).map { GramPoint(on: daysAgo($0), g: 420) }
        #expect(Weight.notices(pts, months: 20, now: now).isEmpty)
    }

    @Test func babyGainIsNotFlagged() {
        let pts = [GramPoint(on: daysAgo(30), g: 250), GramPoint(on: daysAgo(0), g: 300)]
        #expect(Weight.notices(pts, months: 5, now: now).isEmpty)
        #expect(Weight.notices(pts, months: 20, now: now).map { $0.level } == [.hint])
    }

    @Test func percentText() {
        #expect(Weight.pct(-0.104) == "-10%")
        #expect(Weight.pct(0.05) == "+5%")
    }
}

struct CarePlanTests {
    @Test func dueAndLate() {
        let slots = CarePlan.slots { kind in
            switch kind {
            case .nails: daysAgo(31)
            case .bedding: daysAgo(2)
            default: nil
            }
        }
        let nails = slots.first { $0.kind == .nails }
        #expect(nails?.daysLeft(now) == -1)
        #expect(slots.first { $0.kind == .bedding }?.daysLeft(now) == 5)
        #expect(slots.first { $0.kind == .bath }?.due == nil)
        let n = CarePlan.notices(slots, now: now)
        #expect(n.count == 1)
        #expect(n.first?.headline.contains("爪切り") == true)
    }
}

struct ParseTests {
    @Test func fullWidthAndComma() {
        #expect(Fmt.parse("２５．５") == 25.5)
        #expect(Fmt.parse("25,5") == 25.5)
        #expect(Fmt.parse("abc") == nil)
    }
}
