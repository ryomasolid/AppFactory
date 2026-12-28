import Foundation
import Testing
@testable import KanshokuStop

private let tokyo: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    return calendar
}()

private func day(_ m: Int, _ d: Int) -> Date {
    tokyo.date(from: DateComponents(year: 2026, month: m, day: d, hour: 12))!
}

private func book(_ pairs: [(Int, Int, SnackStatus)]) -> [String: DayEntry] {
    var result: [String: DayEntry] = [:]
    for (m, d, s) in pairs { result[DayKey.of(day(m, d), calendar: tokyo)] = DayEntry(status: s) }
    return result
}

struct StreakTests {
    @Test func 今日まだ記録していなければ昨日までを数える() {
        let entries = book([(11, 10, .skipped), (11, 11, .skipped), (11, 12, .skipped)])
        #expect(Streak.current(entries, today: day(11, 13), calendar: tokyo) == 3)
    }

    @Test func 今日しなかったなら今日まで数える() {
        let entries = book([(11, 12, .skipped), (11, 13, .skipped)])
        #expect(Streak.current(entries, today: day(11, 13), calendar: tokyo) == 2)
    }

    @Test func 今日しちゃったら0() {
        let entries = book([(11, 12, .skipped), (11, 13, .snacked)])
        #expect(Streak.current(entries, today: day(11, 13), calendar: tokyo) == 0)
    }

    @Test func 抜けた日があると途切れる() {
        let entries = book([(11, 9, .skipped), (11, 11, .skipped), (11, 12, .skipped)])
        #expect(Streak.current(entries, today: day(11, 13), calendar: tokyo) == 2)
        #expect(Streak.best(entries, today: day(11, 13), calendar: tokyo) == 2)
    }

    @Test func 最長は月をまたいでも数える() {
        let entries = book([(10, 30, .skipped), (10, 31, .skipped), (11, 1, .skipped), (11, 2, .snacked), (11, 3, .skipped)])
        #expect(Streak.best(entries, today: day(11, 13), calendar: tokyo) == 3)
    }

    @Test func 月ごとの日数() {
        let entries = book([(10, 31, .skipped), (11, 1, .skipped), (11, 2, .snacked), (11, 3, .skipped)])
        let tally = Streak.monthTally(entries, month: day(11, 1), calendar: tokyo)
        #expect(tally.skipped == 2)
        #expect(tally.snacked == 1)
    }
}

struct LegacyStoreTests {
    @Test func 旧版のmanifestから記録を読む() throws {
        let inner = #"{"20261101":{"status":"2","weight":"55.0","memo":"がまん"},"20261102":{"status":"1","weight":"","memo":""},"20261103":{"status":"0","weight":"","memo":""}}"#
        let manifest = try JSONSerialization.data(withJSONObject: ["calendarInfo": inner])
        let entries = try #require(LegacyStore.parse(manifest: manifest) { _ in nil })
        #expect(entries.count == 2)
        #expect(entries["20261101"] == DayEntry(status: .skipped, weight: "55.0", memo: "がまん"))
        #expect(entries["20261102"]?.status == .snacked)
    }

    @Test func 大きな値は別ファイルから読む() throws {
        let manifest = Data(#"{"calendarInfo":null}"#.utf8)
        let entries = LegacyStore.parse(manifest: manifest) { key in
            key == "calendarInfo" ? #"{"20261105":{"status":"2","weight":"","memo":""}}"# : nil
        }
        #expect(entries?["20261105"]?.status == .skipped)
    }

    @Test func 旧版のファイル名はキーのMD5() {
        #expect(LegacyStore.md5("calendarInfo").count == 32)
    }
}

struct ReviewAskTests {
    @Test func 五日たまるまでは頼まない() {
        let defaults = UserDefaults(suiteName: "review-test-\(UUID())")!
        #expect(!ReviewAsk.shouldAsk(skippedDays: 4, defaults: defaults))
        let days = UserDefaults(suiteName: "review-test-\(UUID())")!
        let quiet = ProcessInfo.processInfo.arguments.contains("-quiet")
        #expect(ReviewAsk.shouldAsk(skippedDays: 5, defaults: days) != quiet)
    }

    @Test func 頼んだら100日あける() {
        let defaults = UserDefaults(suiteName: "review-test-\(UUID())")!
        let now = Date()
        ReviewAsk.markAsked(now: now, defaults: defaults)
        #expect(!ReviewAsk.shouldAsk(skippedDays: 9, now: now.addingTimeInterval(50 * 86400), defaults: defaults))
    }
}

struct EveningBellTests {
    private func at(_ m: Int, _ d: Int, _ hour: Int) -> Date {
        tokyo.date(from: DateComponents(year: 2026, month: m, day: d, hour: hour))!
    }

    @Test func 記録ずみの今日は鳴らさない() {
        let rings = EveningBell.rings(entries: book([(12, 26, .skipped)]), minute: 21 * 60, now: at(12, 26, 10), calendar: tokyo)
        #expect(rings.first?.at == at(12, 27, 21))
        #expect(rings.count == EveningBell.daysAhead - 1)
    }

    @Test func 時刻を過ぎたら今日は鳴らさない() {
        let rings = EveningBell.rings(entries: [:], minute: 21 * 60, now: at(12, 26, 22), calendar: tokyo)
        #expect(rings.first?.at == at(12, 27, 21))
    }

    @Test func 連続日数を言うのは今日だけ() {
        let rings = EveningBell.rings(entries: book([(12, 24, .skipped), (12, 25, .skipped)]), minute: 20 * 60 + 30, now: at(12, 26, 10), calendar: tokyo)
        #expect(rings[0].text.hasPrefix("2日"))
        #expect(!rings[1].text.contains("2日"))
    }
}

struct WeightLineTests {
    @Test func 体重の文字を読む() {
        #expect(WeightLine.number("55.2") == 55.2)
        #expect(WeightLine.number("５５．２") == 55.2)
        #expect(WeightLine.number("55,2") == 55.2)
        #expect(WeightLine.number("") == nil)
        #expect(WeightLine.number("552") == nil)
    }

    @Test func 期間の外と体重のない日は入れない() {
        var entries = book([(11, 1, .skipped), (12, 20, .skipped), (12, 25, .skipped), (12, 26, .snacked)])
        entries[DayKey.of(day(11, 1), calendar: tokyo)]?.weight = "57"
        entries[DayKey.of(day(12, 20), calendar: tokyo)]?.weight = "56"
        entries[DayKey.of(day(12, 26), calendar: tokyo)]?.weight = "55.5"
        #expect(WeightLine.points(entries, days: 30, today: day(12, 26), calendar: tokyo).map(\.kg) == [56, 55.5])
        #expect(WeightLine.points(entries, days: 90, today: day(12, 26), calendar: tokyo).count == 3)
    }
}

struct DayKeyTests {
    private func calendar(_ id: Calendar.Identifier) -> Calendar {
        var c = Calendar(identifier: id)
        c.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        return c
    }

    @Test(arguments: [Calendar.Identifier.japanese, .buddhist, .gregorian])
    func 端末の暦が何でも西暦のキーになる(id: Calendar.Identifier) throws {
        let c = calendar(id)
        #expect(DayKey.of(day(12, 26), calendar: c) == "20261226")
        #expect(DayKey.of(try #require(DayKey.date("20261226", calendar: c)), calendar: tokyo) == "20261226")
    }

    @Test func 和暦と仏暦で書いた古いキーを直す() {
        #expect(DayKey.repaired("00081226") == "20261226")
        #expect(DayKey.repaired("25691226") == "20261226")
        #expect(DayKey.repaired("20261226") == "20261226")
    }

    @Test func きのうだけ抜けていたら教える() {
        let entries = book([(12, 24, .skipped)])
        #expect(Streak.missedYesterday(entries, today: day(12, 26), calendar: tokyo).map { DayKey.of($0, calendar: tokyo) } == "20261225")
        #expect(Streak.missedYesterday([:], today: day(12, 26), calendar: tokyo) == nil)
        #expect(Streak.missedYesterday(book([(12, 24, .skipped), (12, 25, .snacked)]), today: day(12, 26), calendar: tokyo) == nil)
    }
}

@MainActor
struct SnackBookFileTests {
    private func place() throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appending(path: "snack-\(UUID())")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appending(path: "snack-book.json")
    }

    @Test func 和暦の端末で書いた記録も引き継ぐ() throws {
        let url = try place()
        try JSONEncoder().encode(["00081224": DayEntry(status: .skipped), "20261225": DayEntry(status: .snacked)]).write(to: url)
        let book = SnackBook(fileURL: url)
        #expect(book.entries.keys.sorted() == ["20261224", "20261225"])
    }

    @Test func 読めないあいだは上書きしない() throws {
        let url = try place()
        try JSONEncoder().encode(["20261224": DayEntry(status: .skipped)]).write(to: url)
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: url.path)
        let book = SnackBook(fileURL: url)
        #expect(book.isWaitingForFile)
        book.setStatus(.snacked, for: "20261225")
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
        book.retryIfNeeded()
        #expect(book.entries.count == 2)
        #expect(SnackBook(fileURL: url).entries == book.entries)
    }

    @Test func こわれたファイルは別名で残す() throws {
        let url = try place()
        try Data("{こわれた".utf8).write(to: url)
        let book = SnackBook(fileURL: url)
        book.setStatus(.skipped, for: "20261225")
        let aside = url.deletingPathExtension().appendingPathExtension("broken.json")
        #expect(try Data(contentsOf: aside) == Data("{こわれた".utf8))
        #expect(SnackBook(fileURL: url).entries.count == 1)
    }
}
