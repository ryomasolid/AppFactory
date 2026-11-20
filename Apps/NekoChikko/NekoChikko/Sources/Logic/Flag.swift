import Foundation

/// 気づいたことを1件。重さ（urgency）つき。
struct Flag: Identifiable, Equatable {
    enum Urgency: Int, Comparable {
        case fyi = 0, watch = 1, vet = 2

        static func < (a: Urgency, b: Urgency) -> Bool { a.rawValue < b.rawValue }
    }

    let urgency: Urgency
    let title: String
    let advice: String

    var id: String { title }
}

/// トイレ1回（モデルから外した値）。
struct VisitMark: Equatable {
    var at: Date
    var deposit: Deposit
    var blood = false
    var straining = false
    var outside = false
}
