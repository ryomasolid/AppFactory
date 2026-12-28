import Foundation
import Testing
@testable import TeikiCheck

struct PassPlanningTests {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        return c
    }

    private func day(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    @Test func comparesOnSixMonths() {
        let input = TeikiInput(oneWayFare: 220, passPrice: 6930, commuteDaysPerMonth: 20)
        let rows = PeriodComparison.rows(input: input, offers: PassOffers(oneMonth: 6930, threeMonths: 19750, sixMonths: 37420))
        #expect(rows.map(\.total) == [37420, 39500, 41580, 52800])
        #expect(rows.first?.choice == .pass(.sixMonths))
        #expect(rows.last?.choice == .payPerRide)
    }

    @Test func payPerRideWinsWithFewDays() {
        let input = TeikiInput(oneWayFare: 220, commuteDaysPerMonth: 8)
        let rows = PeriodComparison.rows(input: input, offers: PassOffers(oneMonth: 6930, sixMonths: 37420))
        #expect(rows.first?.choice == .payPerRide)
        #expect(rows.first?.total == 21120)
    }

    @Test func extraTripsCountAsPayPerRideCost() {
        let trip = ExtraTrip(name: "買い物", oneWayFare: 200, isRoundTrip: true, timesPerMonth: 5)
        let input = TeikiInput(oneWayFare: 100, commuteDaysPerMonth: 10, extraTrips: [trip])
        let rows = PeriodComparison.rows(input: input, offers: PassOffers(oneMonth: 5000, threeMonths: 14000))
        #expect(rows.first { $0.choice == .payPerRide }?.total == 24000)
    }

    @Test func needsTwoPricesAndSkipsUnknownFare() {
        #expect(PeriodComparison.rows(input: TeikiInput(oneWayFare: 200), offers: PassOffers(oneMonth: 5000)).isEmpty)
        #expect(PeriodComparison.rows(input: TeikiInput(), offers: PassOffers(oneMonth: 5000, sixMonths: 27000)).count == 2)
    }

    @Test func daysLeftIgnoresTimeOfDay() {
        #expect(PassExpiry.daysLeft(until: day(2027, 1, 10), now: day(2027, 1, 3, 23), calendar: calendar) == 7)
        #expect(PassExpiry.daysLeft(until: day(2027, 1, 3), now: day(2027, 1, 3, 23), calendar: calendar) == 0)
        #expect(PassExpiry.daysLeft(until: day(2027, 1, 2), now: day(2027, 1, 3), calendar: calendar) == -1)
    }

    @Test func renewStartsTheNextDay() {
        // 3/31 まで → 4/1 から 6ヶ月 → 9/30 まで。
        #expect(PassExpiry.renewed(from: day(2027, 3, 31), months: 6, calendar: calendar) == day(2027, 9, 30))
        #expect(PassExpiry.renewed(from: day(2027, 1, 14), months: 1, calendar: calendar) == day(2027, 2, 14))
    }

    @Test func remindersSkipThePast() {
        let all = PassExpiry.reminders(for: day(2027, 1, 31), now: day(2027, 1, 1), calendar: calendar)
        #expect(all.map(\.daysBefore) == [7, 1, 0])
        #expect(all.first?.fire == day(2027, 1, 24, 8))
        let late = PassExpiry.reminders(for: day(2027, 1, 31), now: day(2027, 1, 30, 9), calendar: calendar)
        #expect(late.map(\.daysBefore) == [0])
    }

    @Test func draftSurvivesRelaunch() {
        let defaults = UserDefaults(suiteName: "teiki-draft-test")!
        defaults.removePersistentDomain(forName: "teiki-draft-test")
        #expect(Draft.load(defaults) == Draft())
        let draft = Draft(input: TeikiInput(oneWayFare: 220, passPrice: 6930), offers: PassOffers(threeMonths: 19750))
        draft.store(defaults)
        #expect(Draft.load(defaults) == draft)
    }
}
