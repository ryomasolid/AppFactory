import Foundation
import Observation

/// その日に間食したかどうか。値は旧 React Native 版の保存形式（"0"/"1"/"2"）に合わせる。
enum SnackStatus: String, Codable, Sendable {
    case none = "0"
    case snacked = "1"
    case skipped = "2"
}

/// 1日ぶんの記録。
struct DayEntry: Codable, Equatable, Sendable {
    var status: SnackStatus = .none
    /// 体重（kg）。入力された文字をそのまま持つ（旧版と同じ）。
    var weight: String = ""
    var memo: String = ""

    var isEmpty: Bool { status == .none && weight.isEmpty && memo.isEmpty }
}

/// 日付のキー（yyyyMMdd・西暦）。旧版の保存キーと同じ形。
/// 端末の暦が「和暦」でも西暦で書く（2.1 までは 0008… と書いていて、暦の設定を変えると記録が見えなくなった）。
enum DayKey {
    private static func western(_ calendar: Calendar) -> Calendar {
        var fixed = Calendar(identifier: .gregorian)
        fixed.timeZone = calendar.timeZone
        return fixed
    }

    /// 2.1 までに和暦（令和）・仏暦で書いたキーを西暦に直す。西暦のキーはそのまま。
    static func repaired(_ key: String) -> String {
        guard key.count == 8, let year = Int(key.prefix(4)) else { return key }
        let fixed: Int = switch year {
        case 1..<100: year + 2018
        case 2400...: year - 543
        default: year
        }
        return String(format: "%04d", fixed) + key.suffix(4)
    }

    static func of(_ date: Date, calendar: Calendar = .current) -> String {
        let c = western(calendar).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d%02d%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func date(_ key: String, calendar: Calendar = .current) -> Date? {
        guard key.count == 8, let y = Int(key.prefix(4)), let m = Int(key.dropFirst(4).prefix(2)), let d = Int(key.suffix(2)) else {
            return nil
        }
        return western(calendar).date(from: DateComponents(year: y, month: m, day: d))
    }
}

/// 間食の記録帳。端末の Application Support に JSON で置く。
@MainActor
@Observable
final class SnackBook {
    private(set) var entries: [String: DayEntry]
    private let fileURL: URL?
    /// ファイルはあるのに読めていない（端末の再起動直後で、まだロックが解かれていないときなど）。
    /// このまま保存すると空の内容で上書きしてしまうので、読めるまで書かない。
    private(set) var isWaitingForFile = false

    /// - Parameter fileURL: nil ならメモリの中だけ（テストとスクショ用）。
    init(fileURL: URL?, seed: [String: DayEntry] = [:]) {
        self.fileURL = fileURL
        entries = seed
        guard let fileURL, FileManager.default.fileExists(atPath: fileURL.path) else { return }
        entries = [:]
        isWaitingForFile = true
        readFile()
    }

    /// 起動のときに読めなかった記録を、画面に戻ったときにもう一度読む。
    func retryIfNeeded() {
        guard isWaitingForFile else { return }
        readFile()
        if !isWaitingForFile { save() }
    }

    private func readFile() {
        guard let fileURL, let data = try? Data(contentsOf: fileURL) else { return }
        isWaitingForFile = false
        guard let saved = try? JSONDecoder().decode([String: DayEntry].self, from: data) else {
            // 中身がこわれているときは、別名で残してから新しく始める。
            let aside = fileURL.deletingPathExtension().appendingPathExtension("broken.json")
            try? FileManager.default.removeItem(at: aside)
            try? FileManager.default.copyItem(at: fileURL, to: aside)
            return
        }
        var merged: [String: DayEntry] = [:]
        for (key, entry) in saved {
            let fixed = DayKey.repaired(key)
            // 同じ日が両方あれば、はじめから西暦で書いてあるほうを残す。
            if fixed == key || saved[fixed] == nil { merged[fixed] = entry }
        }
        // 読めるまでのあいだに付けた記録は、そちらを優先する。
        entries = merged.merging(entries) { _, new in new }
    }

    static var defaultURL: URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return support.appending(path: "snack-book.json")
    }

    /// ふだんの起動。初めての起動なら旧版の記録を引き継ぐ。
    static func open() -> SnackBook {
        let url = defaultURL
        if FileManager.default.fileExists(atPath: url.path) {
            return SnackBook(fileURL: url)
        }
        let book = SnackBook(fileURL: url, seed: LegacyStore.load() ?? [:])
        book.save()
        return book
    }

    func entry(for key: String) -> DayEntry { entries[key] ?? DayEntry() }

    func set(_ entry: DayEntry, for key: String) {
        if entry.isEmpty {
            entries[key] = nil
        } else {
            entries[key] = entry
        }
        save()
    }

    func setStatus(_ status: SnackStatus, for key: String) {
        var entry = entry(for: key)
        entry.status = status
        set(entry, for: key)
    }

    var skippedDays: Int { entries.values.filter { $0.status == .skipped }.count }

    private func save() {
        guard let fileURL, !isWaitingForFile else { return }
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(entries).write(to: fileURL, options: .atomic)
        } catch {
            print("記録を保存できませんでした: \(error)")
        }
    }
}
