import Foundation
import SwiftData

/// 水槽・バケツ（治療用の隔離容器もふくむ）。
@Model
final class Tank {
    var key: UUID = UUID()
    var title: String = ""
    var liters: Double = 30
    /// 治療用（隔離・薬浴）の容器か。
    var forCare: Bool = false
    /// 水換えの目安（日）。
    var everyDays: Int = 7
    var rank: Int = 0

    @Relationship(deleteRule: .nullify, inverse: \Goldfish.tank) var fish: [Goldfish]? = []
    @Relationship(deleteRule: .cascade, inverse: \WaterChange.tank) var changes: [WaterChange]? = []

    init(title: String, liters: Double, forCare: Bool = false, everyDays: Int = 7, rank: Int = 0) {
        self.title = title
        self.liters = liters
        self.forCare = forCare
        self.everyDays = everyDays
        self.rank = rank
    }

    var lastChange: Date? { (changes ?? []).map(\.at).max() }
}

/// 金魚1匹。
@Model
final class Goldfish {
    var key: UUID = UUID()
    var name: String = ""
    var breedCode: String = Breed.ryukin.rawValue
    var since: Date?
    @Attribute(.externalStorage) var photo: Data?
    var rank: Int = 0
    var tank: Tank?

    @Relationship(deleteRule: .cascade, inverse: \Treatment.fish) var treatments: [Treatment]? = []
    @Relationship(deleteRule: .cascade, inverse: \SymptomNote.fish) var notes: [SymptomNote]? = []

    init(name: String, breed: Breed = .ryukin, since: Date? = nil, tank: Tank? = nil, rank: Int = 0) {
        self.name = name
        self.breedCode = breed.rawValue
        self.since = since
        self.tank = tank
        self.rank = rank
    }

    var breed: Breed {
        get { Breed(rawValue: breedCode) ?? .other }
        set { breedCode = newValue.rawValue }
    }

    /// いま治療中のもの。
    var openTreatment: Treatment? { (treatments ?? []).filter { $0.endedOn == nil }.max { $0.startedOn < $1.startedOn } }
}

/// 治療1回ぶん（塩水浴・薬浴・加温・絶食の組み合わせ）。
@Model
final class Treatment {
    var startedOn: Date = Date()
    var endedOn: Date?
    var illnessCode: String = Illness.unknown.rawValue
    /// 塩水浴の濃度（%）。0 なら塩なし。
    var saltPercent: Double = 0.5
    /// 薬の名前（自由入力）と、10L あたりの量・単位。
    var medicine: String = ""
    var dosePer10L: Double = 0
    var doseUnit: String = "mL"
    /// 加温の目標（℃）。nil なら加温なし。
    var targetTemp: Double?
    var fasting: Bool = true
    /// 治療に使う水の量（L）。
    var liters: Double = 10
    var resultCode: String?
    var fish: Goldfish?

    @Relationship(deleteRule: .cascade, inverse: \CareDay.treatment) var days: [CareDay]? = []

    init(startedOn: Date = Date(), illness: Illness, saltPercent: Double, medicine: String = "", dosePer10L: Double = 0, doseUnit: String = "mL",
         targetTemp: Double? = nil, fasting: Bool = true, liters: Double, fish: Goldfish? = nil) {
        self.startedOn = startedOn
        self.illnessCode = illness.rawValue
        self.saltPercent = saltPercent
        self.medicine = medicine
        self.dosePer10L = dosePer10L
        self.doseUnit = doseUnit
        self.targetTemp = targetTemp
        self.fasting = fasting
        self.liters = liters
        self.fish = fish
    }

    var illness: Illness {
        get { Illness(rawValue: illnessCode) ?? .unknown }
        set { illnessCode = newValue.rawValue }
    }

    var result: Outcome? {
        get { resultCode.flatMap(Outcome.init(rawValue:)) }
        set { resultCode = newValue?.rawValue }
    }

    var plan: CurePlan {
        CurePlan(start: startedOn, end: endedOn, illness: illness, salt: saltPercent, medicine: medicine, dose: dosePer10L,
                 unit: doseUnit, heat: targetTemp, fasting: fasting, liters: liters)
    }

    var log: [DayEntry] { (days ?? []).map(\.entry).sorted { $0.day < $1.day } }
}

/// 治療中の1日のチェック。
@Model
final class CareDay {
    var day: Date = Date()
    var temp: Double?
    var changedWater: Bool = false
    var moodCode: String?
    var ate: Bool?
    var memo: String = ""
    var treatment: Treatment?

    init(day: Date, treatment: Treatment? = nil) {
        self.day = Calendar.current.startOfDay(for: day)
        self.treatment = treatment
    }

    var mood: Mood? {
        get { moodCode.flatMap(Mood.init(rawValue:)) }
        set { moodCode = newValue?.rawValue }
    }

    var entry: DayEntry { DayEntry(day: day, temp: temp, changed: changedWater, mood: mood, ate: ate) }
}

/// 気になるようすのメモ（その日に見えた症状）。
@Model
final class SymptomNote {
    var at: Date = Date()
    var codes: String = ""
    var memo: String = ""
    var fish: Goldfish?

    init(at: Date = Date(), symptoms: [Symptom], memo: String = "", fish: Goldfish? = nil) {
        self.at = at
        self.codes = symptoms.map(\.rawValue).joined(separator: ",")
        self.memo = memo
        self.fish = fish
    }

    var symptoms: [Symptom] { codes.split(separator: ",").compactMap { Symptom(rawValue: String($0)) } }
}

/// 水換え。
@Model
final class WaterChange {
    var at: Date = Date()
    /// 換えた割合（0.25〜1）。
    var share: Double = 0.33
    var tank: Tank?

    init(at: Date = Date(), share: Double, tank: Tank? = nil) {
        self.at = at
        self.share = share
        self.tank = tank
    }
}

enum Schema1 {
    static let models: [any PersistentModel.Type] = [Tank.self, Goldfish.self, Treatment.self, CareDay.self, SymptomNote.self, WaterChange.self]
}
