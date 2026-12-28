import Foundation
import SwiftData

/// 1匹のハリネズミ（ケージ1つ）。温度計もケージごとに持つ前提。
@Model
final class Hedgehog {
    var uid: UUID = UUID()
    var name: String = ""
    var sexCode: String = HogSex.female.rawValue
    var birthday: Date?
    @Attribute(.externalStorage) var picture: Data?
    var position: Int = 0

    @Relationship(deleteRule: .cascade, inverse: \RoomReading.hog) var readings: [RoomReading]? = []
    @Relationship(deleteRule: .cascade, inverse: \NightNote.hog) var nights: [NightNote]? = []
    @Relationship(deleteRule: .cascade, inverse: \Weighing.hog) var weighings: [Weighing]? = []
    @Relationship(deleteRule: .cascade, inverse: \CareDone.hog) var cares: [CareDone]? = []

    init(name: String, sex: HogSex, birthday: Date? = nil, position: Int = 0) {
        self.name = name
        self.sexCode = sex.rawValue
        self.birthday = birthday
        self.position = position
    }

    var sex: HogSex {
        get { HogSex(rawValue: sexCode) ?? .female }
        set { sexCode = newValue.rawValue }
    }

    /// 生まれてからの月数。
    var months: Int? {
        birthday.map { Calendar.current.dateComponents([.month], from: $0, to: Date()).month ?? 0 }
    }

    var ageText: String? {
        guard let m = months else { return nil }
        return m < 12 ? "\(m)か月" : "\(m / 12)歳\(m % 12 == 0 ? "" : "\(m % 12)か月")"
    }

    var temps: [TempPoint] { (readings ?? []).map(\.point).sorted { $0.at < $1.at } }
    var grams: [GramPoint] { (weighings ?? []).map { GramPoint(on: $0.on, g: $0.grams) }.sorted { $0.on < $1.on } }
    var nightFacts: [NightFact] { (nights ?? []).map(\.fact).sorted { $0.night < $1.night } }

    /// 写真つきの夜（新しい順）。
    var photoNights: [NightNote] { (nights ?? []).filter { $0.photo != nil }.sorted { $0.night > $1.night } }

    func lastCare(_ kind: CareKind) -> Date? {
        (cares ?? []).filter { $0.kind == kind }.map(\.on).max()
    }
}

/// ケージの温度・湿度を1回はかった記録。
@Model
final class RoomReading {
    var at: Date = Date()
    var celsius: Double = 25
    /// 湿度（%）。はからなかったときは nil。
    var humidity: Double?
    var hog: Hedgehog?

    init(at: Date = Date(), celsius: Double, humidity: Double? = nil, hog: Hedgehog? = nil) {
        self.at = at
        self.celsius = celsius
        self.humidity = humidity
        self.hog = hog
    }

    var point: TempPoint { TempPoint(at: at, c: celsius, rh: humidity) }
}

/// ゆうべ（夜行性なので「ひと晩」が1単位）の様子。朝にまとめてつける。
@Model
final class NightNote {
    /// その夜が始まった日（0時に丸める）。
    var night: Date = Date()
    var servedGrams: Double = 0
    var leftGrams: Double = 0
    var worms: Int = 0
    var wheelCode: String = WheelRun.some.rawValue
    var poopCode: String = Dropping.normal.rawValue
    /// ふらつく・まっすぐ歩けない。
    var wobbly: Bool = false
    /// 体がつめたい・丸まって動かない。
    var chilly: Bool = false
    /// 針がたくさん抜けた（生えかわり）。
    var quillsOut: Bool = false
    var memo: String = ""
    /// その夜の写真（1枚・任意）。
    @Attribute(.externalStorage) var photo: Data?
    var hog: Hedgehog?

    init(night: Date, served: Double, left: Double, worms: Int = 0, wheel: WheelRun = .some, poop: Dropping = .normal, hog: Hedgehog? = nil) {
        self.night = Calendar.current.startOfDay(for: night)
        self.servedGrams = served
        self.leftGrams = left
        self.worms = worms
        self.wheelCode = wheel.rawValue
        self.poopCode = poop.rawValue
        self.hog = hog
    }

    var wheel: WheelRun {
        get { WheelRun(rawValue: wheelCode) ?? .some }
        set { wheelCode = newValue.rawValue }
    }

    var poop: Dropping {
        get { Dropping(rawValue: poopCode) ?? .normal }
        set { poopCode = newValue.rawValue }
    }

    var fact: NightFact {
        NightFact(night: night, ate: max(servedGrams - leftGrams, 0), worms: worms, wheel: wheel, poop: poop, wobbly: wobbly, chilly: chilly, quillsOut: quillsOut)
    }
}

/// 体重（g）。
@Model
final class Weighing {
    var on: Date = Date()
    var grams: Double = 350
    var hog: Hedgehog?

    init(on: Date = Date(), grams: Double, hog: Hedgehog? = nil) {
        self.on = on
        self.grams = grams
        self.hog = hog
    }
}

/// お世話をした日（爪切り・おふろなど）。
@Model
final class CareDone {
    var on: Date = Date()
    var kindCode: String = CareKind.nails.rawValue
    var hog: Hedgehog?

    init(on: Date = Date(), kind: CareKind, hog: Hedgehog? = nil) {
        self.on = on
        self.kindCode = kind.rawValue
        self.hog = hog
    }

    var kind: CareKind { CareKind(rawValue: kindCode) ?? .nails }
}

enum Store {
    static let models: [any PersistentModel.Type] = [Hedgehog.self, RoomReading.self, NightNote.self, Weighing.self, CareDone.self]
}
