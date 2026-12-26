import Foundation

/// 計算に使う1日ぶんの写し。
struct Mark: Equatable {
    var key: Int
    var sneeze = -1
    var blow = -1
    var stuffy = -1
    var eye = -1
    var trouble = -1
    var yellow = false
    var fever = false
    var out = false
    var mask = false
    var laundry = false
    var window = false
    var memo = ""

    /// 鼻の症状でいちばん強い段階。
    var nose: Int { max(sneeze, blow, stuffy) }
    var worst: Int { max(nose, eye) }
    /// 症状を1つでも記録した日。
    var filled: Bool { max(worst, trouble) >= 0 }
}

/// 段階の区切り（鼻アレルギー診療ガイドラインの「各症状の程度」にそろえる）。
enum Scale {
    static func band(_ count: Int) -> Int {
        switch count {
        case ..<1: 0
        case 1...5: 1
        case 6...10: 2
        case 11...20: 3
        default: 4
        }
    }

    static let times = ["0回", "1〜5回", "6〜10回", "11〜20回", "21回〜"]
    static let stuffy = ["なし", "少しつまる", "ときどき口呼吸", "かなり口呼吸", "1日中つまる"]
    static let eye = ["なし", "少しかゆい", "かゆい", "とてもかゆい", "がまんできない"]
    static let trouble = ["支障なし", "あまりない", "やや支障", "手につかない", "何もできない"]
}

/// 日付（20260214 の形の整数）。
enum Ymd {
    static var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "ja_JP")
        return c
    }()

    static func key(_ d: Date) -> Int {
        let c = cal.dateComponents([.year, .month, .day], from: d)
        return c.year! * 10000 + c.month! * 100 + c.day!
    }

    static func date(_ key: Int) -> Date {
        cal.date(from: DateComponents(year: key / 10000, month: key / 100 % 100, day: key % 100, hour: 12))!
    }

    static func add(_ key: Int, _ days: Int) -> Int {
        Ymd.key(cal.date(byAdding: .day, value: days, to: date(key))!)
    }

    static func gap(_ from: Int, _ to: Int) -> Int {
        Int((date(to).timeIntervalSince(date(from)) / 86400).rounded())
    }

    static func short(_ key: Int) -> String { "\(key / 100 % 100)/\(key % 100)" }

    static func long(_ key: Int) -> String {
        let w = ["日", "月", "火", "水", "木", "金", "土"][cal.component(.weekday, from: date(key)) - 1]
        return "\(key / 100 % 100)月\(key % 100)日（\(w)）"
    }
}
