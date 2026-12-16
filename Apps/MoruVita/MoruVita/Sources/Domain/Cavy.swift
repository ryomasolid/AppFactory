import Foundation
import SwiftData

/// モルモット1匹。
@Model
final class Cavy {
    var ident: UUID = UUID()
    var name: String = ""
    var breedCode: String = Breed.english.rawValue
    var paintCode: String = Paint.brownWhite.rawValue
    var sexCode: String = CavySex.boar.rawValue
    /// 妊娠中・子ども・体調をくずしているなど、ビタミンCを多めにしたいとき。
    var boost: Bool = false
    @Attribute(.externalStorage) var photo: Data?
    var order: Int = 0

    @Relationship(deleteRule: .cascade, inverse: \BodyCheck.cavy) var bodyChecks: [BodyCheck]? = []
    @Relationship(deleteRule: .cascade, inverse: \Serving.cavy) var servings: [Serving]? = []
    @Relationship(deleteRule: .cascade, inverse: \Climate.cavy) var climates: [Climate]? = []
    @Relationship(deleteRule: .cascade, inverse: \Daily.cavy) var dailies: [Daily]? = []

    init(name: String, breed: Breed = .english, paint: Paint = .brownWhite, sex: CavySex = .boar, order: Int = 0) {
        self.name = name
        self.breedCode = breed.rawValue
        self.paintCode = paint.rawValue
        self.sexCode = sex.rawValue
        self.order = order
    }

    var breed: Breed {
        get { Breed(rawValue: breedCode) ?? .other }
        set { breedCode = newValue.rawValue }
    }

    var paint: Paint {
        get { Paint(rawValue: paintCode) ?? .other }
        set { paintCode = newValue.rawValue }
    }

    var sex: CavySex {
        get { CavySex(rawValue: sexCode) ?? .unknown }
        set { sexCode = newValue.rawValue }
    }

    var grams: [Gram] { (bodyChecks ?? []).map { Gram(at: $0.at, value: $0.grams) }.sorted { $0.at < $1.at } }
    var doses: [Dose] { (servings ?? []).map(\.dose).sorted { $0.at < $1.at } }
    var airs: [Air] { (climates ?? []).map { Air(at: $0.at, temp: $0.celsius, humidity: $0.humidity) }.sorted { $0.at < $1.at } }
    var days: [Look] { (dailies ?? []).map(\.look).sorted { $0.day < $1.day } }

    /// 1日のビタミンCの目安（mg）。
    var need: Double { Vita.need(grams: grams.last?.value, boost: boost) }
}

/// 体重（g）。
@Model
final class BodyCheck {
    var at: Date = Date()
    var grams: Double = 900
    var cavy: Cavy?

    init(at: Date = Date(), grams: Double, cavy: Cavy? = nil) {
        self.at = at
        self.grams = grams
        self.cavy = cavy
    }
}

/// ビタミンCをあげた1回。mg はあげたときに計算して残す（あとで設定を変えても昔の記録は変わらない）。
@Model
final class Serving {
    var at: Date = Date()
    var sourceCode: String = Source.veggie.rawValue
    var foodCode: String?
    var amount: Double = 0
    var mg: Double = 0
    var cavy: Cavy?

    init(at: Date = Date(), source: Source, food: Food? = nil, amount: Double, mg: Double, cavy: Cavy? = nil) {
        self.at = at
        self.sourceCode = source.rawValue
        self.foodCode = food?.rawValue
        self.amount = amount
        self.mg = mg
        self.cavy = cavy
    }

    var source: Source { Source(rawValue: sourceCode) ?? .veggie }
    var food: Food? { foodCode.flatMap(Food.init(rawValue:)) }

    var dose: Dose { Dose(at: at, source: source, food: food, mg: mg) }

    /// 一覧に出す名前（「赤ピーマン 20g」など）。
    var caption: String {
        switch source {
        case .veggie: "\(food?.label ?? "野菜") \(Fmt.num(amount))g"
        case .pellet: "ペレット \(Fmt.num(amount))g"
        case .tablet: "サプリ"
        }
    }
}

/// 部屋の温度と湿度。
@Model
final class Climate {
    var at: Date = Date()
    var celsius: Double = 22
    var humidity: Double?
    var cavy: Cavy?

    init(at: Date = Date(), celsius: Double, humidity: Double? = nil, cavy: Cavy? = nil) {
        self.at = at
        self.celsius = celsius
        self.humidity = humidity
        self.cavy = cavy
    }
}

/// その日のようす（1日1件）：牧草・食べ方・毛と皮膚・歩き方。
@Model
final class Daily {
    var day: Date = Date()
    var hayCode: String?
    var mouthCode: String?
    var skinCode: String?
    var gaitCode: String?
    var cavy: Cavy?

    init(day: Date, cavy: Cavy? = nil) {
        self.day = Calendar.current.startOfDay(for: day)
        self.cavy = cavy
    }

    var hay: Hay? {
        get { hayCode.flatMap(Hay.init(rawValue:)) }
        set { hayCode = newValue?.rawValue }
    }

    var mouth: Mouth? {
        get { mouthCode.flatMap(Mouth.init(rawValue:)) }
        set { mouthCode = newValue?.rawValue }
    }

    var skin: Skin? {
        get { skinCode.flatMap(Skin.init(rawValue:)) }
        set { skinCode = newValue?.rawValue }
    }

    var gait: Gait? {
        get { gaitCode.flatMap(Gait.init(rawValue:)) }
        set { gaitCode = newValue?.rawValue }
    }

    var look: Look { Look(day: day, hay: hay, mouth: mouth, skin: skin, gait: gait) }
}

enum StoreV1 {
    static let models: [any PersistentModel.Type] = [Cavy.self, BodyCheck.self, Serving.self, Climate.self, Daily.self]
}
