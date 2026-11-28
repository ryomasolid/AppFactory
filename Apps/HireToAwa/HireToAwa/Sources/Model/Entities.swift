import Foundation
import SwiftData

/// ベタ1匹（ふつうは容器1つに1匹）。
@Model
final class Betta {
    var uid: UUID = UUID()
    var name: String = ""
    var strainCode: String = Strain.halfmoon.rawValue
    var sexCode: String = Sex.male.rawValue
    /// 容器の水の量（L）。水換えの間隔の目安に使う。
    var liters: Double = 3
    var heater: Bool = true
    @Attribute(.externalStorage) var photo: Data?
    var order: Int = 0

    @Relationship(deleteRule: .cascade, inverse: \WaterChange.betta) var changes: [WaterChange]? = []
    @Relationship(deleteRule: .cascade, inverse: \HeatLog.betta) var heats: [HeatLog]? = []
    @Relationship(deleteRule: .cascade, inverse: \Meal.betta) var meals: [Meal]? = []
    @Relationship(deleteRule: .cascade, inverse: \Look.betta) var looks: [Look]? = []
    @Relationship(deleteRule: .cascade, inverse: \FlareLog.betta) var flares: [FlareLog]? = []
    @Relationship(deleteRule: .cascade, inverse: \NestLog.betta) var nests: [NestLog]? = []

    init(name: String, strain: Strain = .halfmoon, sex: Sex = .male, liters: Double = 3, heater: Bool = true, order: Int = 0) {
        self.name = name
        self.strainCode = strain.rawValue
        self.sexCode = sex.rawValue
        self.liters = liters
        self.heater = heater
        self.order = order
    }

    var strain: Strain {
        get { Strain(rawValue: strainCode) ?? .other }
        set { strainCode = newValue.rawValue }
    }

    var sex: Sex {
        get { Sex(rawValue: sexCode) ?? .unknown }
        set { sexCode = newValue.rawValue }
    }

    var summary: String {
        [strain.label, sex == .unknown ? nil : sex.label, "\(Fmt.liters(liters))", heater ? "ヒーターあり" : "ヒーターなし"]
            .compactMap { $0 }.joined(separator: "・")
    }

    var changeNotes: [ChangeNote] {
        (changes ?? []).map { ChangeNote(at: $0.at, portion: $0.portion, conditioner: $0.conditioner) }.sorted { $0.at < $1.at }
    }
    var heatNotes: [HeatNote] { (heats ?? []).map { HeatNote(at: $0.at, celsius: $0.celsius) }.sorted { $0.at < $1.at } }
    var mealNotes: [MealNote] {
        (meals ?? []).map { MealNote(at: $0.at, food: $0.food, pieces: $0.pieces, leftover: $0.leftover) }.sorted { $0.at < $1.at }
    }
    var lookNotes: [LookNote] { (looks ?? []).map(\.note).sorted { $0.day < $1.day } }
    var flareNotes: [FlareNote] { (flares ?? []).map { FlareNote(at: $0.at, minutes: $0.minutes) }.sorted { $0.at < $1.at } }
    var nestDays: [Date] { (nests ?? []).map(\.at).sorted() }
}

@Model
final class WaterChange {
    var at: Date = Date()
    var portionCode: String = Portion.half.rawValue
    /// カルキ抜きを入れたか。
    var conditioner: Bool = true
    var betta: Betta?

    init(at: Date = Date(), portion: Portion, conditioner: Bool = true, betta: Betta? = nil) {
        self.at = at
        self.portionCode = portion.rawValue
        self.conditioner = conditioner
        self.betta = betta
    }

    var portion: Portion {
        get { Portion(rawValue: portionCode) ?? .half }
        set { portionCode = newValue.rawValue }
    }
}

@Model
final class HeatLog {
    var at: Date = Date()
    var celsius: Double = 26
    var betta: Betta?

    init(at: Date = Date(), celsius: Double, betta: Betta? = nil) {
        self.at = at
        self.celsius = celsius
        self.betta = betta
    }
}

@Model
final class Meal {
    var at: Date = Date()
    var foodCode: String = Food.pellet.rawValue
    var pieces: Int = 3
    var leftover: Bool = false
    var betta: Betta?

    init(at: Date = Date(), food: Food, pieces: Int, leftover: Bool = false, betta: Betta? = nil) {
        self.at = at
        self.foodCode = food.rawValue
        self.pieces = food == .fast ? 0 : pieces
        self.leftover = leftover
        self.betta = betta
    }

    var food: Food {
        get { Food(rawValue: foodCode) ?? .pellet }
        set { foodCode = newValue.rawValue }
    }
}

/// ヒレ・からだ・泳ぎかたのチェック（1日1件）。
@Model
final class Look {
    var day: Date = Date()
    var finCode: String?
    var skinCode: String?
    var swimCode: String?
    var betta: Betta?

    init(day: Date, betta: Betta? = nil) {
        self.day = Calendar.current.startOfDay(for: day)
        self.betta = betta
    }

    var fin: Fin? {
        get { finCode.flatMap(Fin.init(rawValue:)) }
        set { finCode = newValue?.rawValue }
    }

    var skin: Skin? {
        get { skinCode.flatMap(Skin.init(rawValue:)) }
        set { skinCode = newValue?.rawValue }
    }

    var swim: Swim? {
        get { swimCode.flatMap(Swim.init(rawValue:)) }
        set { swimCode = newValue?.rawValue }
    }

    var note: LookNote { LookNote(day: day, fin: fin, skin: skin, swim: swim) }
}

/// 鏡を見せてヒレを広げさせた（フレアリング）。
@Model
final class FlareLog {
    var at: Date = Date()
    var minutes: Int = 3
    var betta: Betta?

    init(at: Date = Date(), minutes: Int, betta: Betta? = nil) {
        self.at = at
        self.minutes = minutes
        self.betta = betta
    }
}

/// 泡巣を見つけた日。
@Model
final class NestLog {
    var at: Date = Date()
    var betta: Betta?

    init(at: Date = Date(), betta: Betta? = nil) {
        self.at = at
        self.betta = betta
    }
}

enum Store {
    static let models: [any PersistentModel.Type] = [Betta.self, WaterChange.self, HeatLog.self, Meal.self, Look.self, FlareLog.self, NestLog.self]
}
