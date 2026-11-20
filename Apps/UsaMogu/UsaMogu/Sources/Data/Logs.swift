import Foundation
import SwiftData

/// ペレット（主食）の食べぐあい。
enum Appetite: String, CaseIterable, Identifiable, Codable {
    case finished, leftSome, barely

    var id: String { rawValue }

    var label: String {
        switch self {
        case .finished: "完食"
        case .leftSome: "少し残した"
        case .barely: "ほとんど食べない"
        }
    }

    var symbol: String {
        switch self {
        case .finished: "checkmark.circle.fill"
        case .leftSome: "circle.lefthalf.filled"
        case .barely: "xmark.circle"
        }
    }
}

/// 牧草の減りぐあい。
enum HayIntake: String, CaseIterable, Identifiable, Codable {
    case plenty, usual, little

    var id: String { rawValue }

    var label: String {
        switch self {
        case .plenty: "よく食べた"
        case .usual: "いつもどおり"
        case .little: "減りが少ない"
        }
    }
}

/// うんち（いちばん大事なサイン）。
enum Droppings: String, CaseIterable, Identifiable, Codable {
    case plenty, normal, small, chained, soft, watery, none

    var id: String { rawValue }

    var label: String {
        switch self {
        case .plenty: "大きくて多い"
        case .normal: "ふつう"
        case .small: "小さい・少ない"
        case .chained: "毛でつながっている"
        case .soft: "やわらかい"
        case .watery: "水っぽい（下痢）"
        case .none: "出ていない"
        }
    }

    /// いつもどおりと言えるもの。
    var isFine: Bool { self == .plenty || self == .normal }
}

/// おしっこの色・量。
enum Pee: String, CaseIterable, Identifiable, Codable {
    case normal, reddish, cloudy, scant

    var id: String { rawValue }

    var label: String {
        switch self {
        case .normal: "ふつう"
        case .reddish: "赤っぽい"
        case .cloudy: "白くにごる"
        case .scant: "少ない・出ていない"
        }
    }
}

/// 朝・夜などに見る「おなかチェック」1回ぶん。
@Model
final class TummyCheck {
    var at: Date = Date()
    var appetiteRaw: String = Appetite.finished.rawValue
    var hayRaw: String = HayIntake.usual.rawValue
    var droppingsRaw: String = Droppings.normal.rawValue
    var peeRaw: String = Pee.normal.rawValue
    var memo: String = ""
    @Attribute(.externalStorage) var photo: Data?
    var bunny: Bunny?

    init(at: Date = Date(), appetite: Appetite = .finished, hay: HayIntake = .usual, droppings: Droppings = .normal, pee: Pee = .normal, bunny: Bunny? = nil) {
        self.at = at
        self.appetiteRaw = appetite.rawValue
        self.hayRaw = hay.rawValue
        self.droppingsRaw = droppings.rawValue
        self.peeRaw = pee.rawValue
        self.bunny = bunny
    }

    var appetite: Appetite {
        get { Appetite(rawValue: appetiteRaw) ?? .finished }
        set { appetiteRaw = newValue.rawValue }
    }

    var hay: HayIntake {
        get { HayIntake(rawValue: hayRaw) ?? .usual }
        set { hayRaw = newValue.rawValue }
    }

    var droppings: Droppings {
        get { Droppings(rawValue: droppingsRaw) ?? .normal }
        set { droppingsRaw = newValue.rawValue }
    }

    var pee: Pee {
        get { Pee(rawValue: peeRaw) ?? .normal }
        set { peeRaw = newValue.rawValue }
    }

    /// 判定ルールに渡す形。
    var snapshot: TummySnapshot {
        TummySnapshot(at: at, appetite: appetite, hay: hay, droppings: droppings, pee: pee)
    }
}

/// 体重。
@Model
final class Weighing {
    var on: Date = Date()
    var grams: Double = 0
    var bunny: Bunny?

    init(on: Date = Date(), grams: Double, bunny: Bunny? = nil) {
        self.on = on
        self.grams = grams
        self.bunny = bunny
    }
}

/// お手入れの種類。
enum GroomKind: String, CaseIterable, Identifiable, Codable {
    case brushing, nails, teeth, scentGland, ears, vet

    var id: String { rawValue }

    var label: String {
        switch self {
        case .brushing: "ブラッシング"
        case .nails: "爪切り"
        case .teeth: "歯のチェック"
        case .scentGland: "臭腺のそうじ"
        case .ears: "耳のチェック"
        case .vet: "健康診断"
        }
    }

    var symbol: String {
        switch self {
        case .brushing: "comb"
        case .nails: "scissors"
        case .teeth: "mouth"
        case .scentGland: "drop"
        case .ears: "ear"
        case .vet: "cross.case"
        }
    }
}

/// お手入れをした記録。
@Model
final class Grooming {
    var kindRaw: String = GroomKind.brushing.rawValue
    var on: Date = Date()
    var memo: String = ""
    var bunny: Bunny?

    init(kind: GroomKind, on: Date = Date(), bunny: Bunny? = nil) {
        self.kindRaw = kind.rawValue
        self.on = on
        self.bunny = bunny
    }

    var kind: GroomKind {
        get { GroomKind(rawValue: kindRaw) ?? .brushing }
        set { kindRaw = newValue.rawValue }
    }
}

/// 換毛期（始まり〜終わり）。
@Model
final class Molt {
    var startedOn: Date = Date()
    var endedOn: Date?
    var bunny: Bunny?

    init(startedOn: Date = Date(), bunny: Bunny? = nil) {
        self.startedOn = startedOn
        self.bunny = bunny
    }
}

/// 部屋の温度と湿度（うさぎ全員で1つ）。
@Model
final class RoomReading {
    var at: Date = Date()
    var celsius: Double = 22
    var humidity: Double?

    init(at: Date = Date(), celsius: Double, humidity: Double? = nil) {
        self.at = at
        self.celsius = celsius
        self.humidity = humidity
    }
}

enum Store1 {
    static let models: [any PersistentModel.Type] = [Bunny.self, TummyCheck.self, Weighing.self, Grooming.self, Molt.self, RoomReading.self]
}
