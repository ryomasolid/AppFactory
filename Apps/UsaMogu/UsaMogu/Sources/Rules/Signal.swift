import Foundation

/// 画面に出す「気をつけること」1件。
struct Signal: Identifiable, Equatable {
    enum Level: Int, Comparable {
        case info, watch, hurry

        static func < (a: Level, b: Level) -> Bool { a.rawValue < b.rawValue }
    }

    let level: Level
    let title: String
    let detail: String

    var id: String { title }
}
