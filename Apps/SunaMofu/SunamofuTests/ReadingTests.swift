import Foundation
import Testing
@testable import SunaMofu

@MainActor
struct ReadingTests {
    let now = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 23, hour: 12))!
    let me = UUID()
    func back(_ d: Int) -> Date { Calendar.current.date(byAdding: .day, value: -d, to: now)! }
    func m(_ d: Int, _ g: Int? = nil, _ s: Set<Sign> = []) -> Moment { Moment(chin: me, at: back(d), grams: g, signs: s) }

    @Test func heatLines() {
        #expect(Heat.index(25, 60) == 137)
        #expect(Heat.of(18, 45) == .comfy)
        #expect(Heat.of(8, 45) == .cool)
        #expect(Heat.of(24, 40) == .warm)
        #expect(Heat.of(20, 72) == .warm)      // 68 + 72 = 140
        #expect(Heat.of(25, 73) == .warm)      // ちょうど150はまだ「こえて」いない
        #expect(Heat.of(25, 74) == .danger)
        #expect(Heat.of(27, 20) == .danger)
    }

    @Test func weightLines() {
        #expect(Reading.weight([m(20, 500), m(0, 480)], now: now) == nil)
        #expect(Reading.weight([m(20, 500), m(0, 475)], now: now)?.isUrgent == false)
        #expect(Reading.weight([m(20, 500), m(0, 450)], now: now)?.isUrgent == true)
        #expect(Reading.weight([m(40, 500), m(0, 450)], now: now) == nil)
        #expect(Reading.weight([m(0, 450)], now: now) == nil)
    }

    @Test func signsBecomeAlerts() {
        #expect(Reading.alerts([m(0, nil, [.drool])], now: now).map(\.id) == ["teeth"])
        #expect(Reading.alerts([m(1, nil, [.dropFood]), m(0, nil, [.noHay])], now: now).map(\.id) == ["teeth"])
        #expect(Reading.alerts([m(0, nil, [.smallPoop])], now: now).map(\.id) == ["eat"])
        #expect(Reading.alerts([m(0, nil, [.furBite, .noPoop])], now: now).map(\.id) == ["gut", "fur"])
        #expect(Reading.alerts([m(3, nil, [.drool])], now: now).isEmpty)
    }

    @Test func bathsAndWords() {
        let b = [0, 3, 6, 7].map { Bath(chin: me, at: back($0), seconds: 300) }
        #expect(Reading.recentBaths(b, now: now) == 3)
        #expect(Reading.bathWord(count: 0, last: back(5), now: now).hasPrefix("5日ぶり"))
        #expect(Reading.clock(905) == "15:05")
        #expect(MomentSheet.grams(from: "５４０") == 540)
        #expect(MomentSheet.grams(from: "5") == nil)
    }

    @Test func peaksPerDay() {
        let p = TrendPage.peaks([Air(at: now, celsius: 20, humidity: 40), Air(at: now.addingTimeInterval(60), celsius: 25, humidity: 60)])
        #expect(p.count == 1 && p[0].value == 142)
        #expect(Heat.meter(36, 30) == 153)
        #expect(Heat.meter(18, 45) == Heat.index(18, 45))
    }

    @Test func savesPhotosAndMoves() throws {
        func dir() throws -> URL { let u = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString); try FileManager.default.createDirectory(at: u, withIntermediateDirectories: true); return u }
        let one = try dir(), two = try dir()
        let k = Keeper(folder: one)
        let chin = Chin(name: "もふこ")
        k.change { $0.chins.append(chin) }
        k.put(Moment(chin: chin.id, at: now, words: "a"), newPhoto: Data([1, 2]))
        let again = Keeper(folder: one)
        #expect(again.book == k.book)
        let name = try #require(k.book.moments[0].photo)
        let other = Keeper(folder: two)
        try other.open(parcel: k.parcel())
        try other.open(parcel: k.parcel())
        #expect(other.book == k.book)
        #expect(try Data(contentsOf: two.appending(path: name)) == Data([1, 2]))
        k.remove(chin: chin)
        #expect(k.book == Book())
        #expect(!FileManager.default.fileExists(atPath: one.appending(path: name).path))
        #expect(throws: (any Error).self) { try other.open(parcel: Data("{}".utf8)) }
    }

    @Test func brokenFileIsKept() throws {
        let u = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        try Data("x".utf8).write(to: u.appending(path: "book.json"))
        #expect(Keeper(folder: u).trouble != nil)
        #expect(try FileManager.default.contentsOfDirectory(atPath: u.path).contains { $0.hasPrefix("book-broken") })
    }
}
