import Foundation
import SwiftData
import Testing
@testable import TosakaDiary

private let now = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 20, hour: 12))!
private func ago(_ d: Int) -> Date { Calendar.current.date(byAdding: .day, value: -d, to: now)! }

struct WatchTests {
    @Test func weightLevels() {
        func level(_ g: Double) -> Notice.Level? { Watch.weight([.init(day: ago(10), grams: 100), .init(day: ago(0), grams: g)], now: now)?.level }
        #expect(level(96) == nil)
        #expect(level(95) == .care)
        #expect(level(90) == .urgent)
    }

    @Test func weightIgnoresOldAndSingle() {
        #expect(Watch.weight([.init(day: ago(0), grams: 80)], now: now) == nil)
        #expect(Watch.weight([.init(day: ago(20), grams: 100), .init(day: ago(9), grams: 80)], now: now) == nil)
        #expect(Watch.weight([.init(day: ago(20), grams: 100), .init(day: ago(0), grams: 80)], now: now) == nil)
    }

    @Test func panicNotices() {
        let dark = [Watch.Fright(at: ago(3), lampOn: false, harm: .none), .init(at: ago(9), lampOn: false, harm: .none)]
        #expect(Watch.panic(dark, now: now).map(\.id) == ["lamp"])
        #expect(Watch.panic([.init(at: ago(1), lampOn: true, harm: .blood)], now: now).first?.level == .urgent)
        #expect(Watch.panic([.init(at: ago(5), lampOn: true, harm: .blood)], now: now).isEmpty)
        #expect(Watch.panic((1...4).map { .init(at: ago($0), lampOn: true, harm: .none) }, now: now).map(\.id) == ["often"])
    }

    @Test func crestAndDay() {
        #expect(Watch.crest([(ago(0), .flat), (ago(2), .flat), (ago(6), .flat)], now: now) != nil)
        #expect(Watch.crest([(ago(0), .flat), (ago(2), .flat), (ago(7), .flat)], now: now) == nil)
        #expect(Watch.today(appetite: .bad, dropping: .few)?.level == .urgent)
        #expect(Watch.today(appetite: .good, dropping: .few) == nil)
    }

    @Test func partyAndAge() {
        let c = Calendar.current
        let birth = c.date(from: DateComponents(year: 2024, month: 12, day: 20))!
        #expect(Watch.party(name: "ぽぽ", hatched: birth, welcomed: nil, now: now) == "きょうはぽぽの2歳の誕生日！")
        #expect(Watch.party(name: "ぽぽ", hatched: ago(0), welcomed: nil, now: now) == nil)
        #expect(Watch.age(birth, now: now) == "2歳0か月")
    }

    @Test func parseGrams() {
        #expect(NoteEditor.parse("９２．５") == 92.5)
        #expect(NoteEditor.parse("92,5") == 92.5)
        #expect(NoteEditor.parse("0") == nil)
        #expect(NoteEditor.parse("abc") == nil)
        #expect(ScaleView.usual([90, 92, 100]) == 92)
        #expect(ScaleView.usual([90, 92]) == nil)
    }

    @MainActor @Test func oneNotePerDayAndBackup() throws {
        let schema = Schema([Bird.self, DayNote.self, Panic.self])
        func shelf() throws -> ModelContainer { try ModelContainer(for: schema, configurations: ModelConfiguration(UUID().uuidString, schema: schema, isStoredInMemoryOnly: true)) }
        let a = try shelf()
        let bird = Bird(name: "ぽぽ", plumage: .pearl)
        a.mainContext.insert(bird)
        a.mainContext.note(for: bird.id, on: now).words = "a"
        a.mainContext.note(for: bird.id, on: now.addingTimeInterval(3600)).grams = 91
        a.mainContext.insert(Panic(birdID: bird.id, at: now, cause: .quake, harm: .feather, lampOn: true))
        #expect(try a.mainContext.fetchCount(FetchDescriptor<DayNote>()) == 1)
        let data = try Backup.pack(a.mainContext)
        let b = try shelf()
        try Backup.unpack(data, into: b.mainContext)
        try Backup.unpack(data, into: b.mainContext)
        let n = try b.mainContext.fetch(FetchDescriptor<DayNote>())
        #expect(n.count == 1 && n[0].words == "a" && n[0].grams == 91)
        #expect(try b.mainContext.fetchCount(FetchDescriptor<Panic>()) == 1)
        #expect(try b.mainContext.fetchCount(FetchDescriptor<Bird>()) == 1)
        b.mainContext.erase(try b.mainContext.fetch(FetchDescriptor<Bird>())[0])
        #expect(try b.mainContext.fetchCount(FetchDescriptor<DayNote>()) == 0)
        #expect(throws: (any Error).self) { try Backup.unpack(Data("{}".utf8), into: b.mainContext) }
    }
}
