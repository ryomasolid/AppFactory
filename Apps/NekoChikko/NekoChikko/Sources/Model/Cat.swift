import Foundation
import SwiftData

/// 1匹の猫。
@Model
final class Cat {
    var key: UUID = UUID()
    var name: String = ""
    var sexRaw: String = CatSex.female.rawValue
    var neutered: Bool = true
    var bornOn: Date?
    var dietRaw: String = Diet.dry.rawValue
    @Attribute(.externalStorage) var photo: Data?
    var order: Int = 0

    @Relationship(deleteRule: .cascade, inverse: \ToiletVisit.cat) var visits: [ToiletVisit]? = []
    @Relationship(deleteRule: .cascade, inverse: \Throwup.cat) var throwups: [Throwup]? = []
    @Relationship(deleteRule: .cascade, inverse: \WaterDay.cat) var water: [WaterDay]? = []
    @Relationship(deleteRule: .cascade, inverse: \BodyWeight.cat) var weights: [BodyWeight]? = []

    init(name: String, sex: CatSex, neutered: Bool = true, bornOn: Date? = nil, diet: Diet = .dry, order: Int = 0) {
        self.name = name
        self.sexRaw = sex.rawValue
        self.neutered = neutered
        self.bornOn = bornOn
        self.dietRaw = diet.rawValue
        self.order = order
    }

    var sex: CatSex {
        get { CatSex(rawValue: sexRaw) ?? .female }
        set { sexRaw = newValue.rawValue }
    }

    var diet: Diet {
        get { Diet(rawValue: dietRaw) ?? .dry }
        set { dietRaw = newValue.rawValue }
    }

    var ageYears: Int? {
        bornOn.map { Calendar.current.dateComponents([.year], from: $0, to: Date()).year ?? 0 }
    }

    var latestKg: Double? { (weights ?? []).max { $0.on < $1.on }?.kg }

    var visitMarks: [VisitMark] { (visits ?? []).map(\.mark) }
}

/// トイレ1回。
@Model
final class ToiletVisit {
    var at: Date = Date()
    var depositRaw: String = Deposit.peeMedium.rawValue
    /// 赤い・ピンクの色がついている。
    var blood: Bool = false
    /// 何度も力むのに少ししか出ない。
    var straining: Bool = false
    /// トイレ以外の場所でした。
    var outside: Bool = false
    var memo: String = ""
    var cat: Cat?

    init(at: Date = Date(), deposit: Deposit, cat: Cat? = nil) {
        self.at = at
        self.depositRaw = deposit.rawValue
        self.cat = cat
    }

    var deposit: Deposit {
        get { Deposit(rawValue: depositRaw) ?? .peeMedium }
        set { depositRaw = newValue.rawValue }
    }

    var mark: VisitMark { VisitMark(at: at, deposit: deposit, blood: blood, straining: straining, outside: outside) }
}

/// 吐いた記録。
@Model
final class Throwup {
    var at: Date = Date()
    var kindRaw: String = Vomit.hairball.rawValue
    var memo: String = ""
    var cat: Cat?

    init(at: Date = Date(), kind: Vomit, cat: Cat? = nil) {
        self.at = at
        self.kindRaw = kind.rawValue
        self.cat = cat
    }

    var kind: Vomit {
        get { Vomit(rawValue: kindRaw) ?? .hairball }
        set { kindRaw = newValue.rawValue }
    }
}

/// 1日に飲んだ水の量（入れた量 − 残った量）。
@Model
final class WaterDay {
    var day: Date = Date()
    var ml: Double = 0
    var cat: Cat?

    init(day: Date, ml: Double, cat: Cat? = nil) {
        self.day = Calendar.current.startOfDay(for: day)
        self.ml = ml
        self.cat = cat
    }
}

/// 体重。
@Model
final class BodyWeight {
    var on: Date = Date()
    var kg: Double = 4
    var cat: Cat?

    init(on: Date = Date(), kg: Double, cat: Cat? = nil) {
        self.on = on
        self.kg = kg
        self.cat = cat
    }
}

enum Models {
    static let all: [any PersistentModel.Type] = [Cat.self, ToiletVisit.self, Throwup.self, WaterDay.self, BodyWeight.self]
}
