import Foundation
import Testing
@testable import BunTama

struct BunTamaLogicTests {
    let now = Calendar.current.date(from: DateComponents(year: 2026, month: 6, day: 15, hour: 12))!

    func ago(_ n: Int, _ h: Int = 9) -> Date {
        Calendar.current.date(bySettingHour: h, minute: 0, second: 0, of: Days.add(-n, to: now))!
    }

    @Test func daylightHoursUsePlanForMissingSide() {
        let plan = Daylight.Plan(on: 7 * 60, off: 19 * 60)
        #expect(plan.hours == 12)
        let e = LightEntry(day: Calendar.current.startOfDay(for: ago(1)), on: ago(1, 6), off: nil)
        #expect(Daylight.hours(e, plan: plan) == 13)
        #expect(Daylight.hours(LightEntry(day: ago(1), on: nil, off: nil), plan: plan) == nil)
        #expect(Daylight.level(12) == .fine)
        #expect(Daylight.level(12.5) == .bitLong)
        #expect(Daylight.level(13.5) == .long)
    }

    @Test func weekAverageFillsMissingDays() {
        let plan = Daylight.Plan(on: 7 * 60, off: 19 * 60)
        let logs = (1...3).map { LightEntry(day: Calendar.current.startOfDay(for: ago($0)), on: ago($0, 6), off: ago($0, 21)) }
        // 15時間 ×3日 + 12時間 ×4日
        #expect(abs(Daylight.weekAverage(logs, plan: plan, now: now) - (45.0 + 48.0) / 7) < 0.001)
        #expect(Daylight.longDays(logs, plan: plan, now: now) == 3)
    }

    @Test func heatLevelCountsDaysWithSigns() {
        let marks = [0, 1, 3, 4, 6, 9].map { SignMark(day: Calendar.current.startOfDay(for: ago($0)), signs: [.tailUp]) }
        let r = Heat.read(marks, now: now)
        #expect(r.days == 5)
        #expect(r.level == .strong)
        #expect(Heat.read(Array(marks.prefix(2)), now: now).level == .mild)
        #expect(Heat.read([], now: now).level == .calm)
        let soon = Heat.read([SignMark(day: Calendar.current.startOfDay(for: ago(1)), signs: [.bigDropping])], now: now)
        #expect(soon.layingSoon)
    }

    @Test func signsFilteredBySex() {
        #expect(!HeatSign.shown(for: .male).contains(.tailUp))
        #expect(!HeatSign.shown(for: .female).contains(.song))
        #expect(HeatSign.shown(for: .unknown).count == HeatSign.allCases.count)
        #expect(HeatSign.unpack(HeatSign.pack([.song, .tailUp])) == [.song, .tailUp])
    }

    @Test func clutchesSplitOnGaps() {
        let eggs = [60, 59, 57, 56, 10, 9, 8].map { Laying(at: ago($0), shell: .good) }
        let runs = Clutch.runs(eggs)
        #expect(runs.count == 2)
        #expect(runs.map { $0.eggs.count } == [4, 3])
        #expect(Clutch.current(eggs, now: now) == nil)
        let laying = eggs + [Laying(at: ago(4), shell: .soft)]
        #expect(Clutch.current(laying, now: now)?.eggs.count == 4)
        #expect(Clutch.year(laying, now: now) == Clutch.Year(eggs: 8, runs: 2, weak: 1))
    }

    @Test func clutchNotices() {
        let many = (0..<7).map { Laying(at: ago(14 - $0 * 2), shell: .good) }
        #expect(Clutch.notices(many, sits: [], now: now).first?.level == .watch)
        let tooMany = (0..<9).map { Laying(at: ago(16 - $0 * 2), shell: .good) }
        #expect(Clutch.notices(tooMany, sits: [], now: now).first?.level == .urgent)
        let weak = [Laying(at: ago(3), shell: .soft), Laying(at: ago(1), shell: .odd)]
        #expect(Clutch.notices(weak, sits: [], now: now).contains { $0.level == .urgent && $0.title.contains("殻") })
        let year = (0..<16).map { Laying(at: ago(300 - $0 * 18), shell: .good) }
        #expect(Clutch.notices(year, sits: [], now: now).contains { $0.title.contains("この1年で16個") })
        #expect(Clutch.sitting([SitSpan(from: ago(22), until: nil)], now: now) == 23)
    }

    @Test func massComparesToMedianOfMonth() {
        let pts = [27.0, 26.0, 26.5, 26.0].enumerated().map { GramPoint(at: ago(20 - $0.offset * 5), g: $0.element) } + [GramPoint(at: ago(0), g: 24.5)]
        let r = Mass.read(pts)!
        #expect(r.usual == 26.25)
        #expect(Mass.notices(pts, female: true, heat: .calm, now: now).first?.level == .watch)
        let drop = pts.dropLast() + [GramPoint(at: ago(0), g: 23.0)]
        #expect(Mass.notices(Array(drop), female: true, heat: .calm, now: now).first?.level == .urgent)
        let gain = pts.dropLast() + [GramPoint(at: ago(0), g: 28.6)]
        #expect(Mass.notices(Array(gain), female: true, heat: .mild, now: now).first?.level == .info)
        #expect(Mass.notices(Array(gain), female: false, heat: .mild, now: now).isEmpty)
        #expect(Grams.parse("２５.５") == 25.5)
        #expect(Grams.parse("abc") == nil)
    }

    @Test func moultLength() {
        let spans = [MoultSpan(from: ago(200), until: ago(161)), MoultSpan(from: ago(70), until: nil)]
        #expect(Moulting.usualLength(spans) == 40)
        #expect(Moulting.openDays(spans, now: now) == 71)
        #expect(Moulting.notices(spans, laying: true, now: now).count == 2)
    }

    @Test func lookoutSortsUrgentFirst() {
        let input = Lookout.Input(
            sex: .female, hasNest: true,
            marks: (0...5).map { SignMark(day: Calendar.current.startOfDay(for: ago($0)), signs: [.tailUp, .nesting]) },
            eggs: (0..<9).map { Laying(at: ago(16 - $0 * 2), shell: .good) },
            sits: [], moults: [], grams: [], lights: [], plan: Daylight.Plan(on: 6 * 60, off: 20 * 60))
        let all = Lookout.all(input, now: now)
        #expect(all.first?.level == .urgent)
        #expect(all.contains { $0.title.hasPrefix("発情中") && $0.detail.contains("つぼ巣") && $0.detail.contains("14時間") })
        let male = Lookout.Input(sex: .male, hasNest: false, marks: [], eggs: input.eggs, sits: [], moults: [], grams: [], lights: [], plan: .init())
        #expect(Lookout.all(male, now: now).isEmpty)
    }
}
