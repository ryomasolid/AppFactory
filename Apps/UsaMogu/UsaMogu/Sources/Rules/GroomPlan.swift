import Foundation

/// お手入れの間隔と、次にやる日。
enum GroomPlan {
    struct Due: Identifiable, Equatable {
        let kind: GroomKind
        let last: Date?
        let everyDays: Int
        /// あと何日（0 はきょう、マイナスはすぎた日数）。
        let daysLeft: Int

        var id: GroomKind { kind }
        var isDue: Bool { daysLeft <= 0 }
    }

    static func everyDays(_ kind: GroomKind, longCoat: Bool, molting: Bool, ageMonths: Int) -> Int {
        switch kind {
        case .brushing: molting ? 1 : (longCoat ? 2 : 7)
        case .nails: 30
        case .teeth: 7
        case .scentGland: 30
        case .ears: longCoat ? 7 : 14
        case .vet: ageMonths >= 60 ? 180 : 365
        }
    }

    static func list(last: [GroomKind: Date], longCoat: Bool, molting: Bool, ageMonths: Int, now: Date, calendar: Calendar = .current) -> [Due] {
        let today = calendar.startOfDay(for: now)
        return GroomKind.allCases.map { kind in
            let every = everyDays(kind, longCoat: longCoat, molting: molting, ageMonths: ageMonths)
            guard let done = last[kind] else { return Due(kind: kind, last: nil, everyDays: every, daysLeft: 0) }
            let since = calendar.dateComponents([.day], from: calendar.startOfDay(for: done), to: today).day ?? 0
            return Due(kind: kind, last: done, everyDays: every, daysLeft: every - since)
        }
        .sorted { ($0.daysLeft, $0.kind.sortKey) < ($1.daysLeft, $1.kind.sortKey) }
    }
}

private extension GroomKind {
    var sortKey: Int { GroomKind.allCases.firstIndex(of: self) ?? 0 }
}
