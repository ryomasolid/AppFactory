import Foundation

/// くり返すお世話の次の予定。
struct CareSlot: Identifiable, Equatable {
    let kind: CareKind
    let last: Date?
    let due: Date?
    var id: String { kind.rawValue }

    /// きょうから見て何日後か（マイナスは過ぎている）。記録がなければ nil。
    func daysLeft(_ now: Date = Date()) -> Int? {
        guard let due else { return nil }
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: now), to: cal.startOfDay(for: due)).day
    }
}

enum CarePlan {
    static func slots(lastDone: (CareKind) -> Date?) -> [CareSlot] {
        CareKind.allCases.map { k in
            let last = lastDone(k)
            return CareSlot(kind: k, last: last, due: last.flatMap { Calendar.current.date(byAdding: .day, value: k.everyDays, to: $0) })
        }
    }

    /// 期限が過ぎた・きょうのもの。
    static func notices(_ slots: [CareSlot], now: Date = Date()) -> [Notice] {
        let late = slots.filter { ($0.daysLeft(now) ?? 1) <= 0 && $0.kind != .checkup }
        guard !late.isEmpty else { return [] }
        let names = late.map(\.kind.label).joined(separator: "・")
        return [Notice(level: .hint, headline: "お世話の日：\(names)", detail: "済んだら「お世話」タブで記録すると、次の日を知らせます。")]
    }
}
