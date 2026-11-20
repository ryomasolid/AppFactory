import Foundation
import Testing
@testable import UsaMogu

private let tokyo: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    return c
}()

private func at(_ m: Int, _ d: Int, _ h: Int = 8) -> Date {
    tokyo.date(from: DateComponents(year: 2026, month: m, day: d, hour: h))!
}

private func snap(_ date: Date, _ appetite: Appetite = .finished, _ hay: HayIntake = .usual, _ drop: Droppings = .normal, _ pee: Pee = .normal) -> TummySnapshot {
    TummySnapshot(at: date, appetite: appetite, hay: hay, droppings: drop, pee: pee)
}

struct TummyWatchTests {
    @Test func noChecksAsksForOne() {
        let s = TummyWatch.signals([], molting: false, now: at(11, 20))
        #expect(s.count == 1)
        #expect(s.first?.level == .info)
    }

    @Test func allFineSaysNothing() {
        let s = TummyWatch.signals([snap(at(11, 20, 8)), snap(at(11, 19, 21))], molting: false, now: at(11, 20, 9))
        #expect(s.isEmpty)
    }

    @Test func noDroppingsIsUrgentAtOnce() {
        let s = TummyWatch.signals([snap(at(11, 20), .finished, .usual, .none)], molting: false, now: at(11, 20, 9))
        #expect(s.first?.level == .hurry)
        #expect(s.first?.title == "うっ滞のおそれ")
    }

    @Test func notEatingIsUrgent() {
        let s = TummyWatch.signals([snap(at(11, 20), .barely)], molting: false, now: at(11, 20, 9))
        #expect(s.first?.level == .hurry)
    }

    @Test func smallDroppingsTwiceIsWatchAndMentionsMolt() {
        let checks = [snap(at(11, 20), .finished, .usual, .chained), snap(at(11, 19, 21), .finished, .usual, .small)]
        let molting = TummyWatch.signals(checks, molting: true, now: at(11, 20, 9))
        #expect(molting.first?.level == .watch)
        #expect(molting.first?.detail.contains("換毛期") == true)
        let normal = TummyWatch.signals(checks, molting: false, now: at(11, 20, 9))
        #expect(normal.first?.detail.contains("換毛期") == false)
    }

    @Test func singleSmallDroppingIsNotFlagged() {
        let s = TummyWatch.signals([snap(at(11, 20), .finished, .usual, .small), snap(at(11, 19, 21))], molting: false, now: at(11, 20, 9))
        #expect(s.isEmpty)
    }

    @Test func urgentSuppressesMilderTummyNotes() {
        let checks = [snap(at(11, 20), .leftSome, .little, .none), snap(at(11, 19, 21), .leftSome, .little, .small)]
        let s = TummyWatch.signals(checks, molting: false, now: at(11, 20, 9))
        #expect(s.count == 1)
        #expect(s[0].level == .hurry)
    }

    @Test func staleCheckIsNoted() {
        let s = TummyWatch.signals([snap(at(11, 19, 8))], molting: false, now: at(11, 20, 9))
        #expect(s.contains { $0.title == "25時間チェックしていません" })
    }

    @Test func hoursSinceGoodDroppingsSkipsBadOnes() {
        let checks = [snap(at(11, 20, 8), .finished, .usual, .small), snap(at(11, 19, 20))]
        #expect(TummyWatch.hoursSinceGoodDroppings(checks, now: at(11, 20, 8)) == 12)
        #expect(TummyWatch.hoursSinceGoodDroppings([snap(at(11, 20), .finished, .usual, .none)], now: at(11, 20)) == nil)
    }
}

struct PelletGuideTests {
    @Test func babyEatsFreely() {
        #expect(PelletGuide.advice(ageMonths: 4, weightGrams: nil) == .unlimited)
    }

    @Test func adultIsOnePointFivePercent() {
        #expect(PelletGuide.advice(ageMonths: 30, weightGrams: 1600) == .grams(24, percent: 1.5))
        #expect(PelletGuide.advice(ageMonths: 8, weightGrams: 1000) == .grams(25, percent: 2.5))
        #expect(PelletGuide.advice(ageMonths: 30, weightGrams: nil) == nil)
    }
}

struct WeightWatchTests {
    private func p(_ m: Int, _ d: Int, _ g: Double) -> WeightWatch.Point { .init(on: at(m, d), grams: g) }

    @Test func monthDropOfTenPercentIsUrgent() {
        let pts = [p(10, 20, 1600), p(11, 1, 1550), p(11, 15, 1420)]
        #expect(WeightWatch.signals(pts, breed: .hollandLop, ageMonths: 30, calendar: tokyo).first?.level == .hurry)
    }

    @Test func monthDropOfFivePercentIsWatch() {
        let pts = [p(10, 20, 1600), p(11, 15, 1510)]
        let s = WeightWatch.signals(pts, breed: .hollandLop, ageMonths: 30, calendar: tokyo)
        #expect(s.first?.level == .watch)
    }

    @Test func noComparisonWithinThreeWeeks() {
        #expect(WeightWatch.monthChangePercent([p(11, 1, 1600), p(11, 15, 1500)], calendar: tokyo) == nil)
    }

    @Test func suddenDropSincePreviousWeighing() {
        let s = WeightWatch.signals([p(11, 8, 1600), p(11, 15, 1500)], breed: .hollandLop, ageMonths: 30, calendar: tokyo)
        #expect(s.first?.title == "前回より大きく減った")
    }

    @Test func heavyAdultGetsNote() {
        let s = WeightWatch.signals([p(11, 15, 1600)], breed: .netherlandDwarf, ageMonths: 30, calendar: tokyo)
        #expect(s.first?.level == .info)
        #expect(WeightWatch.signals([p(11, 15, 1600)], breed: .netherlandDwarf, ageMonths: 5, calendar: tokyo).isEmpty)
    }
}

struct GroomPlanTests {
    @Test func brushingFollowsCoatAndMolt() {
        #expect(GroomPlan.everyDays(.brushing, longCoat: false, molting: false, ageMonths: 20) == 7)
        #expect(GroomPlan.everyDays(.brushing, longCoat: true, molting: false, ageMonths: 20) == 2)
        #expect(GroomPlan.everyDays(.brushing, longCoat: false, molting: true, ageMonths: 20) == 1)
        #expect(GroomPlan.everyDays(.vet, longCoat: false, molting: false, ageMonths: 72) == 180)
    }

    @Test func dueListCountsDaysAndSortsLateFirst() {
        let list = GroomPlan.list(last: [.nails: at(10, 10), .brushing: at(11, 18)], longCoat: false, molting: false, ageMonths: 20, now: at(11, 20), calendar: tokyo)
        let nails = list.first { $0.kind == .nails }!
        #expect(nails.daysLeft == -11)
        #expect(list.first?.kind == .nails)
        #expect(list.first { $0.kind == .brushing }?.daysLeft == 5)
        #expect(list.first { $0.kind == .teeth }?.last == nil)
        #expect(list.first { $0.kind == .teeth }?.isDue == true)
    }
}

struct RoomClimateTests {
    @Test func heatLevels() {
        #expect(RoomClimate.signals(celsius: 29, humidity: nil).first?.level == .hurry)
        #expect(RoomClimate.signals(celsius: 26.5, humidity: nil).first?.level == .watch)
        #expect(RoomClimate.signals(celsius: 22, humidity: 50).isEmpty)
        #expect(RoomClimate.signals(celsius: 22, humidity: 75).count == 1)
    }
}
