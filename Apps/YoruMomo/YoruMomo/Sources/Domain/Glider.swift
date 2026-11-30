import Foundation
import SwiftData

/// フクロモモンガ1匹。
@Model
final class Glider {
    var ident: UUID = UUID()
    var name: String = ""
    var coatCode: String = Coat.normal.rawValue
    var sexCode: String = Gender.male.rawValue
    @Attribute(.externalStorage) var photo: Data?
    var order: Int = 0

    @Relationship(deleteRule: .cascade, inverse: \WeighIn.glider) var weighIns: [WeighIn]? = []
    @Relationship(deleteRule: .cascade, inverse: \Plate.glider) var plates: [Plate]? = []
    @Relationship(deleteRule: .cascade, inverse: \RoomTemp.glider) var rooms: [RoomTemp]? = []
    @Relationship(deleteRule: .cascade, inverse: \NightLog.glider) var nights: [NightLog]? = []
    @Relationship(deleteRule: .cascade, inverse: \Cuddle.glider) var cuddles: [Cuddle]? = []

    init(name: String, coat: Coat = .normal, sex: Gender = .male, order: Int = 0) {
        self.name = name
        self.coatCode = coat.rawValue
        self.sexCode = sex.rawValue
        self.order = order
    }

    var coat: Coat {
        get { Coat(rawValue: coatCode) ?? .other }
        set { coatCode = newValue.rawValue }
    }

    var sex: Gender {
        get { Gender(rawValue: sexCode) ?? .unknown }
        set { sexCode = newValue.rawValue }
    }

    var weights: [Mass] { (weighIns ?? []).map { Mass(at: $0.at, g: $0.grams) }.sorted { $0.at < $1.at } }
    var dishes: [Dish] { (plates ?? []).map(\.dish).sorted { $0.at < $1.at } }
    var temps: [Temp] { (rooms ?? []).map { Temp(at: $0.at, c: $0.celsius) }.sorted { $0.at < $1.at } }
    var evenings: [Evening] { (nights ?? []).map(\.evening).sorted { $0.day < $1.day } }
    var hugs: [Hug] { (cuddles ?? []).map { Hug(at: $0.at, minutes: $0.minutes) }.sorted { $0.at < $1.at } }
}

/// 体重（g）。
@Model
final class WeighIn {
    var at: Date = Date()
    var grams: Double = 120
    var glider: Glider?

    init(at: Date = Date(), grams: Double, glider: Glider? = nil) {
        self.at = at
        self.grams = grams
        self.glider = glider
    }
}

/// 夜ごはん1皿。中身の割合（皿を10としてのめやす）と、カルシウム・食べ残し。
@Model
final class Plate {
    var at: Date = Date()
    var fruit: Int = 3
    var veggie: Int = 3
    var protein: Int = 3
    var nectar: Int = 1
    var calcium: Bool = true
    var leftCode: String = Leftover.none.rawValue
    var glider: Glider?

    init(at: Date = Date(), fruit: Int, veggie: Int, protein: Int, nectar: Int, calcium: Bool, left: Leftover = .none, glider: Glider? = nil) {
        self.at = at
        self.fruit = fruit
        self.veggie = veggie
        self.protein = protein
        self.nectar = nectar
        self.calcium = calcium
        self.leftCode = left.rawValue
        self.glider = glider
    }

    var left: Leftover {
        get { Leftover(rawValue: leftCode) ?? .none }
        set { leftCode = newValue.rawValue }
    }

    var dish: Dish { Dish(at: at, fruit: fruit, veggie: veggie, protein: protein, nectar: nectar, calcium: calcium, left: left) }
}

/// 部屋の温度。
@Model
final class RoomTemp {
    var at: Date = Date()
    var celsius: Double = 25
    var glider: Glider?

    init(at: Date = Date(), celsius: Double, glider: Glider? = nil) {
        self.at = at
        self.celsius = celsius
        self.glider = glider
    }
}

/// 夜のようす（1日1件）。
@Model
final class NightLog {
    var day: Date = Date()
    var voiceCode: String?
    var paceCode: String?
    var furCode: String?
    var glider: Glider?

    init(day: Date, glider: Glider? = nil) {
        self.day = Calendar.current.startOfDay(for: day)
        self.glider = glider
    }

    var voice: Voice? {
        get { voiceCode.flatMap(Voice.init(rawValue:)) }
        set { voiceCode = newValue?.rawValue }
    }

    var pace: Pace? {
        get { paceCode.flatMap(Pace.init(rawValue:)) }
        set { paceCode = newValue?.rawValue }
    }

    var fur: Fur? {
        get { furCode.flatMap(Fur.init(rawValue:)) }
        set { furCode = newValue?.rawValue }
    }

    var evening: Evening { Evening(day: day, voice: voice, pace: pace, fur: fur) }
}

/// ふれあい（部屋んぽ・ポーチで持ち歩く）。
@Model
final class Cuddle {
    var at: Date = Date()
    var minutes: Int = 20
    var glider: Glider?

    init(at: Date = Date(), minutes: Int, glider: Glider? = nil) {
        self.at = at
        self.minutes = minutes
        self.glider = glider
    }
}

enum Schema1 {
    static let models: [any PersistentModel.Type] = [Glider.self, WeighIn.self, Plate.self, RoomTemp.self, NightLog.self, Cuddle.self]
}
