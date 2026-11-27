import Foundation
import SwiftData

/// 1匹のヘビ（ケージ1つ）。
@Model
final class Snake {
    var uid: UUID = UUID()
    var name: String = ""
    /// モルフ（ノーマル・パステルなど）。自由に書く。
    var morph: String = ""
    var sexCode: String = SnakeSex.unknown.rawValue
    var hatchedOn: Date?
    @Attribute(.externalStorage) var photo: Data?
    var order: Int = 0

    @Relationship(deleteRule: .cascade, inverse: \Meal.snake) var meals: [Meal]? = []
    @Relationship(deleteRule: .cascade, inverse: \Molt.snake) var molts: [Molt]? = []
    @Relationship(deleteRule: .cascade, inverse: \Weigh.snake) var weighs: [Weigh]? = []
    @Relationship(deleteRule: .cascade, inverse: \Climate.snake) var climates: [Climate]? = []

    init(name: String, morph: String = "", sex: SnakeSex = .unknown, hatchedOn: Date? = nil, order: Int = 0) {
        self.name = name
        self.morph = morph
        self.sexCode = sex.rawValue
        self.hatchedOn = hatchedOn
        self.order = order
    }

    var sex: SnakeSex {
        get { SnakeSex(rawValue: sexCode) ?? .unknown }
        set { sexCode = newValue.rawValue }
    }

    var ageText: String? {
        guard let hatchedOn else { return nil }
        let m = Calendar.current.dateComponents([.month], from: hatchedOn, to: Date()).month ?? 0
        if m < 12 { return "\(m)か月" }
        return m % 12 == 0 ? "\(m / 12)歳" : "\(m / 12)歳\(m % 12)か月"
    }

    var subtitle: String {
        [morph.isEmpty ? nil : morph, sex == .unknown ? nil : sex.label, ageText].compactMap { $0 }.joined(separator: "・")
    }

    var tries: [FeedTry] { (meals ?? []).map(\.value).sorted { $0.on < $1.on } }
    var masses: [MassPoint] { (weighs ?? []).map { MassPoint(on: $0.on, g: $0.grams) }.sorted { $0.on < $1.on } }
    var sheds: [ShedSpan] { (molts ?? []).map(\.value).sorted { $0.start < $1.start } }
    var airs: [AirReading] { (climates ?? []).map(\.value).sorted { $0.at < $1.at } }
}

/// ごはんを1回あげてみた記録（食べなかったときも残す）。
@Model
final class Meal {
    var on: Date = Date()
    var preyCode: String = Prey.mouse.rawValue
    var stageCode: String = PreyStage.adult.rawValue
    var preyGrams: Double?
    var outcomeCode: String = Outcome.ate.rawValue
    var memo: String = ""
    var snake: Snake?

    init(on: Date = Date(), prey: Prey, stage: PreyStage, grams: Double?, outcome: Outcome, snake: Snake? = nil) {
        self.on = on
        self.preyCode = prey.rawValue
        self.stageCode = stage.rawValue
        self.preyGrams = grams
        self.outcomeCode = outcome.rawValue
        self.snake = snake
    }

    var prey: Prey {
        get { Prey(rawValue: preyCode) ?? .mouse }
        set { preyCode = newValue.rawValue }
    }

    var stage: PreyStage {
        get { PreyStage(rawValue: stageCode) ?? .adult }
        set { stageCode = newValue.rawValue }
    }

    var outcome: Outcome {
        get { Outcome(rawValue: outcomeCode) ?? .ate }
        set { outcomeCode = newValue.rawValue }
    }

    var value: FeedTry { FeedTry(on: on, outcome: outcome, grams: preyGrams) }

    var preyText: String {
        let base = "\(prey.label)（\(stage.label)）"
        guard let preyGrams else { return base }
        return "\(base) \(Num.g(preyGrams))"
    }
}

/// 脱皮1回ぶん。目が青くなった日から、皮がむけた日まで。
@Model
final class Molt {
    var blueOn: Date?
    var shedOn: Date?
    var qualityCode: String?
    var memo: String = ""
    var snake: Snake?

    init(blueOn: Date? = nil, shedOn: Date? = nil, quality: ShedQuality? = nil, snake: Snake? = nil) {
        self.blueOn = blueOn
        self.shedOn = shedOn
        self.qualityCode = quality?.rawValue
        self.snake = snake
    }

    var quality: ShedQuality? {
        get { qualityCode.flatMap(ShedQuality.init(rawValue:)) }
        set { qualityCode = newValue?.rawValue }
    }

    var value: ShedSpan { ShedSpan(blueOn: blueOn, shedOn: shedOn, quality: quality) }
}

/// 体重（g）。
@Model
final class Weigh {
    var on: Date = Date()
    var grams: Double = 1000
    var snake: Snake?

    init(on: Date = Date(), grams: Double, snake: Snake? = nil) {
        self.on = on
        self.grams = grams
        self.snake = snake
    }
}

/// ケージのホット側・クール側の温度と湿度。
@Model
final class Climate {
    var at: Date = Date()
    var hot: Double = 31
    var cool: Double = 26
    var humidity: Double?
    var snake: Snake?

    init(at: Date = Date(), hot: Double, cool: Double, humidity: Double?, snake: Snake? = nil) {
        self.at = at
        self.hot = hot
        self.cool = cool
        self.humidity = humidity
        self.snake = snake
    }

    var value: AirReading { AirReading(at: at, hot: hot, cool: cool, humidity: humidity) }
}

enum Schema1 {
    static let all: [any PersistentModel.Type] = [Snake.self, Meal.self, Molt.self, Weigh.self, Climate.self]
}
