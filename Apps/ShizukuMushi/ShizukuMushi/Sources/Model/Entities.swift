import Foundation
import SwiftData

/// カメレオン1匹（ケージ1つ）。
@Model
final class Chameleon {
    var uid: UUID = UUID()
    var name: String = ""
    var speciesCode: String = Species.veiled.rawValue
    var sexCode: String = Gender.unknown.rawValue
    var hatchedOn: Date?
    @Attribute(.externalStorage) var image: Data?
    var position: Int = 0

    @Relationship(deleteRule: .cascade, inverse: \Mist.chameleon) var mists: [Mist]? = []
    @Relationship(deleteRule: .cascade, inverse: \Feeding.chameleon) var feedings: [Feeding]? = []
    @Relationship(deleteRule: .cascade, inverse: \BodyCheck.chameleon) var checks: [BodyCheck]? = []
    @Relationship(deleteRule: .cascade, inverse: \WeightLog.chameleon) var weights: [WeightLog]? = []
    @Relationship(deleteRule: .cascade, inverse: \CageTemp.chameleon) var temps: [CageTemp]? = []

    init(name: String, species: Species = .veiled, sex: Gender = .unknown, hatchedOn: Date? = nil, position: Int = 0) {
        self.name = name
        self.speciesCode = species.rawValue
        self.sexCode = sex.rawValue
        self.hatchedOn = hatchedOn
        self.position = position
    }

    var species: Species {
        get { Species(rawValue: speciesCode) ?? .other }
        set { speciesCode = newValue.rawValue }
    }

    var sex: Gender {
        get { Gender(rawValue: sexCode) ?? .unknown }
        set { sexCode = newValue.rawValue }
    }

    var months: Int? {
        hatchedOn.map { Calendar.current.dateComponents([.month], from: $0, to: Date()).month ?? 0 }
    }

    var line: String {
        let age: String? = months.map { $0 < 12 ? "\(max($0, 0))か月" : ($0 % 12 == 0 ? "\($0 / 12)歳" : "\($0 / 12)歳\($0 % 12)か月") }
        return [species.label, sex == .unknown ? nil : sex.label, age].compactMap { $0 }.joined(separator: "・")
    }

    var mistTimes: [MistMark] { (mists ?? []).map { MistMark(at: $0.at, sawDrinking: $0.sawDrinking) }.sorted { $0.at < $1.at } }
    var feedTimes: [FeedMark] { (feedings ?? []).map { FeedMark(at: $0.at, dust: $0.dust, count: $0.count) }.sorted { $0.at < $1.at } }
    var checkMarks: [CheckMark] { (checks ?? []).map(\.mark).sorted { $0.day < $1.day } }
    var weightMarks: [WeightMark] { (weights ?? []).map { WeightMark(at: $0.at, grams: $0.grams) }.sorted { $0.at < $1.at } }
    var tempMarks: [TempMark] { (temps ?? []).map { TempMark(at: $0.at, basking: $0.basking, ambient: $0.ambient, night: $0.night) }.sorted { $0.at < $1.at } }
}

/// 霧吹き・ドリッパー1回。
@Model
final class Mist {
    var at: Date = Date()
    var methodCode: String = MistMethod.spray.rawValue
    var sawDrinking: Bool = false
    var chameleon: Chameleon?

    init(at: Date = Date(), method: MistMethod = .spray, sawDrinking: Bool = false, chameleon: Chameleon? = nil) {
        self.at = at
        self.methodCode = method.rawValue
        self.sawDrinking = sawDrinking
        self.chameleon = chameleon
    }

    var method: MistMethod {
        get { MistMethod(rawValue: methodCode) ?? .spray }
        set { methodCode = newValue.rawValue }
    }
}

/// ごはん1回（虫の種類・数・まぶしたもの）。
@Model
final class Feeding {
    var at: Date = Date()
    var insectCode: String = Insect.cricket.rawValue
    var count: Int = 5
    var dustCode: String = Dust.calcium.rawValue
    var gutLoaded: Bool = true
    var chameleon: Chameleon?

    init(at: Date = Date(), insect: Insect, count: Int, dust: Dust, gutLoaded: Bool = true, chameleon: Chameleon? = nil) {
        self.at = at
        self.insectCode = insect.rawValue
        self.count = count
        self.dustCode = dust.rawValue
        self.gutLoaded = gutLoaded
        self.chameleon = chameleon
    }

    var insect: Insect {
        get { Insect(rawValue: insectCode) ?? .cricket }
        set { insectCode = newValue.rawValue }
    }

    var dust: Dust {
        get { Dust(rawValue: dustCode) ?? .none }
        set { dustCode = newValue.rawValue }
    }
}

/// からだのチェック（1日1件）：尿酸の色・目・体の色。
@Model
final class BodyCheck {
    var day: Date = Date()
    var urateCode: String?
    var eyeCode: String?
    var toneCode: String?
    var chameleon: Chameleon?

    init(day: Date, chameleon: Chameleon? = nil) {
        self.day = Calendar.current.startOfDay(for: day)
        self.chameleon = chameleon
    }

    var urate: Urate? {
        get { urateCode.flatMap(Urate.init(rawValue:)) }
        set { urateCode = newValue?.rawValue }
    }

    var eye: EyeState? {
        get { eyeCode.flatMap(EyeState.init(rawValue:)) }
        set { eyeCode = newValue?.rawValue }
    }

    var tone: BodyTone? {
        get { toneCode.flatMap(BodyTone.init(rawValue:)) }
        set { toneCode = newValue?.rawValue }
    }

    var mark: CheckMark { CheckMark(day: day, urate: urate, eye: eye, tone: tone) }
}

@Model
final class WeightLog {
    var at: Date = Date()
    var grams: Double = 100
    var chameleon: Chameleon?

    init(at: Date = Date(), grams: Double, chameleon: Chameleon? = nil) {
        self.at = at
        self.grams = grams
        self.chameleon = chameleon
    }
}

/// ケージの温度（ホットスポット・ケージの中・夜）。
@Model
final class CageTemp {
    var at: Date = Date()
    var basking: Double?
    var ambient: Double?
    var night: Double?
    var chameleon: Chameleon?

    init(at: Date = Date(), basking: Double?, ambient: Double?, night: Double?, chameleon: Chameleon? = nil) {
        self.at = at
        self.basking = basking
        self.ambient = ambient
        self.night = night
        self.chameleon = chameleon
    }
}

enum ModelList {
    static let all: [any PersistentModel.Type] = [Chameleon.self, Mist.self, Feeding.self, BodyCheck.self, WeightLog.self, CageTemp.self]
}
