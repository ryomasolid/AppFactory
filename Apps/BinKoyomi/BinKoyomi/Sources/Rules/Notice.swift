import Foundation

/// 画面に出す知らせ1つ。
struct Notice: Identifiable, Equatable {
    enum Weight: Int, Comparable {
        case tip, check, now

        static func < (l: Weight, r: Weight) -> Bool { l.rawValue < r.rawValue }
    }

    let weight: Weight
    let headline: String
    let body: String

    var id: String { headline }
}
