import Foundation
import SwiftData
import Testing
@testable import FerreBiyori

private func day(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12) -> Date {
    Calendar.current.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
}

struct WeightTests {
    private func signs(_ now: Date, _ list: [(Int, Double)]) -> [Sign] {
        SeasonalWeight.signs(list.map { WeightPoint(day: now.adding(days: -$0.0), grams: $0.1) }, now: now)
    }

    @Test func sameLossMeansDifferentThingsBySeason() {
        let list = [(30, 1000.0), (0, 930.0)]
        #expect(signs(day(2026, 12, 20), list).first?.urgency == .care)
        #expect(signs(day(2026, 6, 20), list).isEmpty)
        #expect(signs(day(2026, 6, 20), [(30, 1000), (0, 890)]).first?.urgency == .care)
    }

    @Test func fastLossIsUrgentAnySeason() {
        #expect(signs(day(2026, 6, 20), [(7, 1000), (0, 890)]).first?.urgency == .vet)
        #expect(signs(day(2026, 6, 20), [(30, 1000), (0, 840)]).first?.urgency == .vet)
    }

    @Test func oldWeightOnlyReminds() {
        let s = signs(day(2026, 12, 20), [(70, 1000), (40, 800)])
        #expect(s.count == 1)
        #expect(s.first?.urgency == .note)
        #expect(signs(day(2026, 12, 20), [(20, 1000)]).isEmpty)
    }

    @Test func yearAverageNeedsHalfYear() {
        let now = day(2026, 6, 20)
        let short = [WeightPoint(day: now.adding(days: -100), grams: 1000), WeightPoint(day: now, grams: 900)]
        #expect(SeasonalWeight.yearAverage(short, now: now) == nil)
        let slow: [(Int, Double)] = (0...10).map { (i: Int) -> (Int, Double) in (300 - i * 30, 1000 - Double(i) * 40) }
        #expect(signs(now, slow).first?.title.hasPrefix("この1年の平均より") == true)
    }
}

struct SignTests {
    let now = day(2026, 12, 20)

    @Test func wobble() {
        func e(_ n: Int, _ s: WobbleSign) -> WobbleRule.Event { .init(at: now.adding(days: -n), signs: [s]) }
        #expect(WobbleRule.signs([e(1, .stagger)], now: now).first?.urgency == .care)
        #expect(WobbleRule.signs([e(1, .stagger), e(9, .stare)], now: now).first?.urgency == .vet)
        #expect(WobbleRule.signs([e(1, .seizure)], now: now).first?.urgency == .vet)
        #expect(WobbleRule.signs([e(20, .seizure)], now: now).isEmpty)
    }

    @Test func fur() {
        let a = FurRule.Check(day: now.adding(days: -40), map: FurMap(text: "tail:1"))
        let b = FurRule.Check(day: now, map: FurMap(text: "tail:2,rump:1"))
        #expect(FurRule.signs([a, b], now: now).first?.title == "毛のうすい所が広がっている")
        #expect(FurRule.signs([b], now: now).first?.title == "しっぽと腰の毛がうすい")
        #expect(FurRule.signs([.init(day: now, map: FurMap(text: "tail:1"))], now: now).first?.urgency == .note)
        #expect(FurRule.signs([a, .init(day: now, map: FurMap())], now: now).isEmpty)
        #expect(FurMap(text: "rump:1,tail:2,x:1,back:9").text == "tail:2,rump:1")
    }

    @Test func daily() {
        func today(_ edit: (inout DayRule.Day) -> Void) -> [Sign] {
            var d = DayRule.Day(day: now)
            edit(&d)
            return DayRule.signs([d], now: now)
        }
        #expect(today { $0.meal = .plenty; $0.poop = .good }.isEmpty)
        let blocked = today { $0.meal = .nothing; $0.poop = .absent }
        #expect(blocked.count == 1)
        #expect(blocked.first?.urgency == .vet)
        #expect(today { $0.poop = .absent }.first?.urgency == .care)
        #expect(today { $0.pee = .strain }.first?.urgency == .vet)
        #expect(today { $0.gagging = true }.first?.urgency == .care)
        #expect(DayRule.signs([.init(day: now.adding(days: -3), meal: .nothing)], now: now).isEmpty)
        #expect(DayRule.signs([.init(day: now, meal: .less), .init(day: now.adding(days: -1), meal: .less)], now: now).count == 1)
    }
}

struct SmallTests {
    @Test func phrases() {
        #expect(Phrase.number("８５０．５") == 850.5)
        #expect(Phrase.number("abc") == nil)
        #expect(Phrase.minutes(125) == "2時間5分")
        #expect(Phrase.age(from: day(2022, 10, 1), to: day(2026, 12, 20)) == "4歳2か月")
    }

    @Test func clocks() {
        let now = day(2026, 12, 20, 10)
        #expect(PlayClock.minutes(from: now, to: now.addingTimeInterval(20)) == 1)
        #expect(PlayClock.minutes(from: now.adding(days: -3), to: now) == 720)
        #expect(Bell.fireDate(lastDone: day(2026, 12, 15), everyDays: 7, now: now) == day(2026, 12, 22, 9))
        #expect(Bell.fireDate(lastDone: day(2026, 12, 1), everyDays: 7, now: now) == day(2026, 12, 21, 9))
        #expect(Bell.fireDate(lastDone: day(2026, 12, 1), everyDays: 7, now: day(2026, 12, 20, 8)) == day(2026, 12, 20, 9))
    }
}

@MainActor
struct StoreTests {
    private func shelf() throws -> ModelContainer {
        try ModelContainer(for: Schema(Shelf.types), configurations: ModelConfiguration(UUID().uuidString, isStoredInMemoryOnly: true))
    }

    @Test func onePagePerDay() throws {
        let box = try shelf()
        let ctx = box.mainContext
        let id = UUID()
        ctx.page(for: id, on: day(2026, 12, 20, 8)).grams = 900
        ctx.page(for: id, on: day(2026, 12, 20, 22)).memo = "夜"
        _ = ctx.page(for: UUID(), on: day(2026, 12, 20))
        let mine = try ctx.fetch(FetchDescriptor<DiaryPage>()).filter { $0.ferretID == id }
        #expect(mine.count == 1)
        #expect(mine.first?.grams == 900)
        #expect(mine.first?.memo == "夜")
    }

    @Test func archiveRoundTrip() throws {
        let one = try shelf()
        let a = one.mainContext
        let f = Ferret(name: "あんず", coat: .silver, isMale: false)
        a.insert(f)
        let p = a.page(for: f.id, on: day(2026, 12, 20))
        p.grams = 880
        p.poop = .soft
        p.fur = FurMap(text: "tail:1")
        p.photo = Data([1, 2, 3])
        a.insert(Wobble(ferretID: f.id, at: day(2026, 12, 19), signs: [.stare, .drool], hoursSinceMeal: 5, seconds: 60))
        for c in Chore.starters(for: f.id) { a.insert(c) }
        let data = try Archive(from: a).encoded()

        let two = try shelf()
        let b = two.mainContext
        // 2回読みこんでも増えない。
        for _ in 0..<2 { try Archive.decoded(data).merge(into: b) }
        #expect(try b.fetchCount(FetchDescriptor<Ferret>()) == 1)
        #expect(try b.fetchCount(FetchDescriptor<Wobble>()) == 1)
        #expect(try b.fetchCount(FetchDescriptor<Chore>()) == 6)
        let pages = try b.fetch(FetchDescriptor<DiaryPage>())
        #expect(pages.count == 1)
        #expect(pages.first?.grams == 880)
        #expect(pages.first?.poop == .soft)
        #expect(pages.first?.fur == FurMap(text: "tail:1"))
        #expect(pages.first?.photo == Data([1, 2, 3]))
    }

    @Test func farewellKeepsOthers() throws {
        let box = try shelf()
        let ctx = box.mainContext
        let a = Ferret(name: "あ"), b = Ferret(name: "い")
        ctx.insert(a)
        ctx.insert(b)
        _ = ctx.page(for: a.id, on: Date())
        _ = ctx.page(for: b.id, on: Date())
        try ctx.save()
        ctx.farewell(a)
        #expect(try ctx.fetch(FetchDescriptor<Ferret>()).map(\.name) == ["い"])
        #expect(try ctx.fetchCount(FetchDescriptor<DiaryPage>()) == 1)
    }
}
