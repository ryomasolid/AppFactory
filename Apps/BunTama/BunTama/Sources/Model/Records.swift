import Foundation
import SwiftData

/// 文鳥1羽。
@Model
final class Bird {
    var uid: UUID = UUID()
    var name: String = ""
    var colorCode: String = Plumage.sakura.rawValue
    var sexCode: String = BirdSex.unknown.rawValue
    var hatchedOn: Date?
    /// つぼ巣・巣箱を入れているか（発情しやすくなる）。
    var hasNest: Bool = false
    @Attribute(.externalStorage) var picture: Data?
    var order: Int = 0

    @Relationship(deleteRule: .cascade, inverse: \SignDay.bird) var signDays: [SignDay]? = []
    @Relationship(deleteRule: .cascade, inverse: \Egg.bird) var eggs: [Egg]? = []
    @Relationship(deleteRule: .cascade, inverse: \Sitting.bird) var sittings: [Sitting]? = []
    @Relationship(deleteRule: .cascade, inverse: \Moult.bird) var moults: [Moult]? = []
    @Relationship(deleteRule: .cascade, inverse: \Scale.bird) var scales: [Scale]? = []

    init(name: String, color: Plumage = .sakura, sex: BirdSex = .unknown, hatchedOn: Date? = nil, hasNest: Bool = false, order: Int = 0) {
        self.name = name
        self.colorCode = color.rawValue
        self.sexCode = sex.rawValue
        self.hatchedOn = hatchedOn
        self.hasNest = hasNest
        self.order = order
    }

    var color: Plumage {
        get { Plumage(rawValue: colorCode) ?? .other }
        set { colorCode = newValue.rawValue }
    }

    var sex: BirdSex {
        get { BirdSex(rawValue: sexCode) ?? .unknown }
        set { sexCode = newValue.rawValue }
    }

    /// 卵の欄を出すか（オスとわかっている子は出さない）。
    var mayLay: Bool { sex != .male }

    var ageText: String? {
        guard let hatchedOn else { return nil }
        let m = Calendar.current.dateComponents([.month], from: hatchedOn, to: Date()).month ?? 0
        if m < 12 { return "\(max(m, 0))か月" }
        return m % 12 == 0 ? "\(m / 12)歳" : "\(m / 12)歳\(m % 12)か月"
    }

    var caption: String {
        [color.label, sex == .unknown ? nil : sex.label, ageText].compactMap { $0 }.joined(separator: "・")
    }

    var signHistory: [SignMark] { (signDays ?? []).map(\.mark).sorted { $0.day < $1.day } }
    var layings: [Laying] { (eggs ?? []).map(\.laying).sorted { $0.at < $1.at } }
    var sits: [SitSpan] { (sittings ?? []).map(\.span).sorted { $0.from < $1.from } }
    var moultSpans: [MoultSpan] { (moults ?? []).map(\.span).sorted { $0.from < $1.from } }
    var grams: [GramPoint] { (scales ?? []).map { GramPoint(at: $0.at, g: $0.grams) }.sorted { $0.at < $1.at } }
}

/// その日に見えた発情のサイン（1日1件）。
@Model
final class SignDay {
    var day: Date = Date()
    var codes: String = ""
    var bird: Bird?

    init(day: Date, signs: Set<HeatSign>, bird: Bird? = nil) {
        self.day = Calendar.current.startOfDay(for: day)
        self.codes = HeatSign.pack(signs)
        self.bird = bird
    }

    var signs: Set<HeatSign> {
        get { HeatSign.unpack(codes) }
        set { codes = HeatSign.pack(newValue) }
    }

    var mark: SignMark { SignMark(day: day, signs: signs) }
}

/// 卵1個。
@Model
final class Egg {
    var at: Date = Date()
    var shellCode: String = Shell.good.rawValue
    var note: String = ""
    var bird: Bird?

    init(at: Date = Date(), shell: Shell = .good, note: String = "", bird: Bird? = nil) {
        self.at = at
        self.shellCode = shell.rawValue
        self.note = note
        self.bird = bird
    }

    var shell: Shell {
        get { Shell(rawValue: shellCode) ?? .good }
        set { shellCode = newValue.rawValue }
    }

    var laying: Laying { Laying(at: at, shell: shell) }
}

/// 卵を抱いていた期間。
@Model
final class Sitting {
    var from: Date = Date()
    var until: Date?
    var bird: Bird?

    init(from: Date, until: Date? = nil, bird: Bird? = nil) {
        self.from = from
        self.until = until
        self.bird = bird
    }

    var span: SitSpan { SitSpan(from: from, until: until) }
}

/// 換羽1回ぶん。
@Model
final class Moult {
    var from: Date = Date()
    var until: Date?
    var bird: Bird?

    init(from: Date, until: Date? = nil, bird: Bird? = nil) {
        self.from = from
        self.until = until
        self.bird = bird
    }

    var span: MoultSpan { MoultSpan(from: from, until: until) }
}

/// 体重（g・小数1けた）。
@Model
final class Scale {
    var at: Date = Date()
    var grams: Double = 25
    var bird: Bird?

    init(at: Date = Date(), grams: Double, bird: Bird? = nil) {
        self.at = at
        self.grams = grams
        self.bird = bird
    }
}

/// 部屋を明るくした時刻・暗くした時刻（家で1つ。日ごとに1件）。
@Model
final class LightLog {
    var day: Date = Date()
    var onAt: Date?
    var offAt: Date?

    init(day: Date, onAt: Date? = nil, offAt: Date? = nil) {
        self.day = Calendar.current.startOfDay(for: day)
        self.onAt = onAt
        self.offAt = offAt
    }

    var entry: LightEntry { LightEntry(day: day, on: onAt, off: offAt) }
}

enum StoreV1 {
    static let models: [any PersistentModel.Type] = [Bird.self, SignDay.self, Egg.self, Sitting.self, Moult.self, Scale.self, LightLog.self]
}
