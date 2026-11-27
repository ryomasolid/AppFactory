import Foundation

/// きょうの画面に並べる「気づき」。
struct Sign: Identifiable, Equatable {
    enum Weight: Int, Comparable {
        case info = 0, watch = 1, act = 2
        static func < (l: Weight, r: Weight) -> Bool { l.rawValue < r.rawValue }
    }

    let weight: Weight
    let title: String
    let body: String
    var id: String { title }
}

extension [Sign] {
    /// 重いものから。同じ重さなら出てきた順のまま。
    func byWeight() -> [Sign] {
        enumerated()
            .sorted { $0.element.weight == $1.element.weight ? $0.offset < $1.offset : $0.element.weight > $1.element.weight }
            .map(\.element)
    }
}

enum Days {
    static func between(_ a: Date, _ b: Date) -> Int {
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: a), to: cal.startOfDay(for: b)).day ?? 0
    }

    static func add(_ n: Int, to d: Date) -> Date {
        Calendar.current.date(byAdding: .day, value: n, to: Calendar.current.startOfDay(for: d))!
    }
}
