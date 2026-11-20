import Foundation
import Testing
@testable import BinKoyomi

private let jst: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    return c
}()

private func d(_ y: Int, _ m: Int, _ day: Int) -> Date {
    jst.date(from: DateComponents(year: y, month: m, day: day, hour: 10))!
}

struct SwapPlanTests {
    @Test func fungusIntervalsByInstar() {
        #expect(SwapPlan.intervalDays(stage: .l1, medium: .fungus, species: .ookuwa) == 60)
        #expect(SwapPlan.intervalDays(stage: .l3, medium: .fungus, species: .ookuwa) == 90)
    }

    @Test func bigRhinoEatsMatFast() {
        #expect(SwapPlan.intervalDays(stage: .l3, medium: .mat, species: .hercules) == 30)
        #expect(SwapPlan.intervalDays(stage: .l3, medium: .mat, species: .kabuto) == 45)
        #expect(SwapPlan.intervalDays(stage: .l3, medium: .mat, species: .miyama) == 60)
    }

    @Test func noSwapWhileStill() {
        #expect(SwapPlan.intervalDays(stage: .prepupa, medium: .fungus, species: .ookuwa) == nil)
        #expect(SwapPlan.intervalDays(stage: .pupa, medium: .mat, species: .hercules) == nil)
        #expect(SwapPlan.intervalDays(stage: .adult, medium: .mat, species: .kabuto) == nil)
    }

    @Test func daysLeftCountsFromLastSwap() {
        #expect(SwapPlan.daysLeft(lastSwap: d(2026, 9, 1), since: d(2026, 1, 1), interval: 90, now: d(2026, 11, 20), calendar: jst) == 10)
        #expect(SwapPlan.daysLeft(lastSwap: nil, since: d(2026, 9, 1), interval: 60, now: d(2026, 11, 20), calendar: jst) == -20)
    }

    @Test func nearPupationOnlyInThirdInstar() {
        #expect(SwapPlan.nearPupation(stage: .l3, species: .ookuwa, hatchedOn: d(2026, 2, 1), now: d(2026, 11, 20), calendar: jst))
        #expect(!SwapPlan.nearPupation(stage: .l3, species: .ookuwa, hatchedOn: d(2026, 6, 1), now: d(2026, 11, 20), calendar: jst))
        #expect(!SwapPlan.nearPupation(stage: .l2, species: .nijiiro, hatchedOn: d(2025, 1, 1), now: d(2026, 11, 20), calendar: jst))
    }

    @Test func suggestedBottleSizes() {
        #expect(SwapPlan.suggestedSize(stage: .l3, species: .ookuwa, gender: .male) == 1400)
        #expect(SwapPlan.suggestedSize(stage: .l3, species: .ookuwa, gender: .female) == 800)
        #expect(SwapPlan.suggestedSize(stage: .l3, species: .hercules, gender: .male) == 10000)
        #expect(SwapPlan.suggestedSize(stage: .l1, species: .hercules, gender: .male) == 800)
    }
}

struct PatrolRulesTests {
    private func r(_ eaten: Int = 0, water: Bool = false, wander: Bool = false, chamber: Bool = false) -> PatrolReading {
        PatrolReading(eatenPercent: eaten, water: water, mushroom: false, wandering: wander, chamber: chamber, pests: false)
    }

    @Test func chamberMeansHandsOff() {
        let n = PatrolRules.notices(r(80, water: true, chamber: true), stage: .l3, nearPupation: true)
        #expect(n.first?.weight == .now)
        #expect(n.first?.headline == "蛹室を作っています")
        // 蛹室があるときは交換をすすめない。
        #expect(!n.contains { $0.headline.hasPrefix("食痕") })
        #expect(!n.contains { $0.headline == "ビンから水が出ている" })
    }

    @Test func eatenSeventyPercentSuggestsSwap() {
        #expect(PatrolRules.notices(r(70), stage: .l2, nearPupation: false).first?.headline == "食痕が70%")
        #expect(PatrolRules.notices(r(50), stage: .l2, nearPupation: false).isEmpty)
    }

    @Test func wanderingReadsDifferentlyByStage() {
        #expect(PatrolRules.notices(r(wander: true), stage: .l3, nearPupation: true).first?.headline == "暴れているかも")
        #expect(PatrolRules.notices(r(wander: true), stage: .l1, nearPupation: false).first?.headline == "幼虫が落ちつかない")
    }
}

struct EmergenceTests {
    @Test func eclosionAndFeedingDates() {
        #expect(Emergence.eclosionDate(pupaSince: d(2026, 11, 1), species: .ookuwa, calendar: jst) == d(2026, 12, 1))
        #expect(Emergence.feedingDate(eclosedOn: d(2026, 7, 1), species: .kabuto, calendar: jst) == d(2026, 7, 11))
    }

    @Test func agendaFollowsStage() {
        let key = UUID()
        let pupa = GrubState(key: key, species: .ookuwa, stage: .pupa, stageSince: d(2026, 11, 1), medium: .fungus, lastSwap: nil, eclosedOn: nil, startedEating: false)
        #expect(Agenda.items(for: pupa, now: d(2026, 11, 20), calendar: jst) == [AgendaItem(grubKey: key, kind: .eclosion, daysLeft: 11)])
        var fed = pupa
        fed.stage = .adult
        fed.eclosedOn = d(2026, 11, 10)
        fed.startedEating = true
        #expect(Agenda.items(for: fed, now: d(2026, 11, 20), calendar: jst).isEmpty)
        var still = pupa
        still.stage = .prepupa
        #expect(Agenda.items(for: still, now: d(2026, 11, 20), calendar: jst).isEmpty)
    }

    @Test func mergedPutsOverdueFirst() {
        let a = GrubState(key: UUID(), species: .ookuwa, stage: .l3, stageSince: d(2026, 1, 1), medium: .fungus, lastSwap: d(2026, 9, 1), eclosedOn: nil, startedEating: false)
        let b = GrubState(key: UUID(), species: .hercules, stage: .l3, stageSince: d(2026, 1, 1), medium: .mat, lastSwap: d(2026, 10, 1), eclosedOn: nil, startedEating: false)
        let list = Agenda.merged([a, b], now: d(2026, 11, 20), calendar: jst)
        #expect(list.map(\.daysLeft) == [-20, 10])
    }
}

struct ThermoTests {
    @Test func hotForHercules() {
        let n = Thermo.notices(celsius: 25.5, species: [.hercules])
        #expect(n.first?.weight == .now)
        #expect(Thermo.notices(celsius: 24, species: [.hercules]).first?.weight == .check)
        #expect(Thermo.notices(celsius: 22, species: [.hercules, .ookuwa]).isEmpty)
        #expect(Thermo.notices(celsius: 31, species: [.kabuto]).first?.headline == "31℃は危険")
        #expect(Thermo.notices(celsius: 30, species: []).isEmpty)
    }
}
