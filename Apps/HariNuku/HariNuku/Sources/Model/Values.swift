import Foundation

enum HogSex: String, CaseIterable, Identifiable {
    case female, male
    var id: String { rawValue }
    var label: String { self == .male ? "男の子" : "女の子" }
}

/// 回し車をどれくらい回したか（朝の床材・カウンターで見る）。
enum WheelRun: String, CaseIterable, Identifiable {
    case none, some, lots
    var id: String { rawValue }
    var label: String {
        switch self {
        case .none: "回さず"
        case .some: "少し"
        case .lots: "たくさん"
        }
    }
}

/// うんちの様子。
enum Dropping: String, CaseIterable, Identifiable {
    case normal, green, loose, none
    var id: String { rawValue }
    var label: String {
        switch self {
        case .normal: "ふつう"
        case .green: "緑っぽい"
        case .loose: "ゆるい"
        case .none: "出ていない"
        }
    }
}

/// くり返すお世話と、そのめやすの間隔（日）。
enum CareKind: String, CaseIterable, Identifiable {
    case nails, bath, bedding, wheelWash, checkup
    var id: String { rawValue }

    var label: String {
        switch self {
        case .nails: "爪切り"
        case .bath: "おふろ"
        case .bedding: "床材の交換"
        case .wheelWash: "回し車を洗う"
        case .checkup: "健康診断"
        }
    }

    var symbol: String {
        switch self {
        case .nails: "scissors"
        case .bath: "bathtub"
        case .bedding: "leaf"
        case .wheelWash: "circle.dashed"
        case .checkup: "stethoscope"
        }
    }

    var everyDays: Int {
        switch self {
        case .nails: 30
        case .bath: 30
        case .bedding: 7
        case .wheelWash: 3
        case .checkup: 365
        }
    }
}

/// 判定に使う値だけを抜き出したもの（SwiftData から切りはなしてテストする）。
struct TempPoint: Equatable {
    let at: Date
    let c: Double
    let rh: Double?
}

struct GramPoint: Equatable {
    let on: Date
    let g: Double
}

struct NightFact: Equatable {
    let night: Date
    let ate: Double
    var worms: Int = 0
    var wheel: WheelRun = .some
    var poop: Dropping = .normal
    var wobbly = false
    var chilly = false
    var quillsOut = false
}
