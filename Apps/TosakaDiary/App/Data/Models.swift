import Foundation
import SwiftData

/// オカメインコ1羽。
@Model
final class Bird {
    var id = UUID()
    var name = ""
    var plumageRaw = Plumage.normal.rawValue
    var hatched: Date?
    var welcomed: Date?
    var addedAt = Date()

    init(name: String, plumage: Plumage, hatched: Date? = nil, welcomed: Date? = nil) {
        self.name = name
        plumageRaw = plumage.rawValue
        self.hatched = hatched
        self.welcomed = welcomed
    }

    var plumage: Plumage { Plumage(rawValue: plumageRaw) ?? .normal }
}

/// 1日1枚の日記。`birdID` と `day`（0:00）の組で1つだけ。
@Model
final class DayNote {
    var birdID = UUID()
    var day = Date()
    var crestRaw: String?
    var appetiteRaw: String?
    var droppingRaw: String?
    var grams: Double?
    var sang = false
    var outing = false
    var words = ""
    @Attribute(.externalStorage) var photo: Data?

    init(birdID: UUID, day: Date) {
        self.birdID = birdID
        self.day = Calendar.current.startOfDay(for: day)
    }

    var crest: Crest? {
        get { crestRaw.flatMap(Crest.init) }
        set { crestRaw = newValue?.rawValue }
    }
    var appetite: Appetite? { appetiteRaw.flatMap(Appetite.init) }
    var dropping: Dropping? { droppingRaw.flatMap(Dropping.init) }
}

/// オカメパニック1回。
@Model
final class Panic {
    var id = UUID()
    var birdID = UUID()
    var at = Date()
    var causeRaw = PanicCause.unknown.rawValue
    var harmRaw = Harm.none.rawValue
    /// 豆電球や常夜灯がついていたか。
    var lampOn = false
    var words = ""

    init(birdID: UUID, at: Date, cause: PanicCause, harm: Harm, lampOn: Bool, words: String = "") {
        self.birdID = birdID
        self.at = at
        causeRaw = cause.rawValue
        harmRaw = harm.rawValue
        self.lampOn = lampOn
        self.words = words
    }

    var cause: PanicCause { PanicCause(rawValue: causeRaw) ?? .unknown }
    var harm: Harm { Harm(rawValue: harmRaw) ?? .none }
}

enum Plumage: String, CaseIterable, Identifiable {
    case normal, lutino, pearl, pied, cinnamon, whiteface, other
    var id: String { rawValue }
    var label: String {
        switch self {
        case .normal: "ノーマル"
        case .lutino: "ルチノー"
        case .pearl: "パール"
        case .pied: "パイド"
        case .cinnamon: "シナモン"
        case .whiteface: "ホワイトフェイス"
        case .other: "そのほか"
        }
    }
}

/// 冠羽（とさか）のようす。
enum Crest: String, CaseIterable, Identifiable {
    case up, soft, flat
    var id: String { rawValue }
    var label: String {
        switch self {
        case .up: "ピン！"
        case .soft: "ふんわり"
        case .flat: "ぺたん"
        }
    }
    var meaning: String {
        switch self {
        case .up: "びっくり・興味しんしん"
        case .soft: "リラックス"
        case .flat: "こわい・おこっている"
        }
    }
}

enum Appetite: String, CaseIterable, Identifiable {
    case good, some, bad
    var id: String { rawValue }
    var label: String { ["good": "よく食べた", "some": "すこし", "bad": "食べない"][rawValue]! }
}

enum Dropping: String, CaseIterable, Identifiable {
    case usual, watery, few
    var id: String { rawValue }
    var label: String { ["usual": "いつもどおり", "watery": "水っぽい", "few": "少ない"][rawValue]! }
}

enum PanicCause: String, CaseIterable, Identifiable {
    case quake, noise, light, bug, dream, unknown
    var id: String { rawValue }
    var label: String {
        switch self {
        case .quake: "地震"
        case .noise: "物音"
        case .light: "光・影"
        case .bug: "虫・ほかの動物"
        case .dream: "急に暗くした"
        case .unknown: "わからない"
        }
    }
}

enum Harm: String, CaseIterable, Identifiable {
    case none, feather, blood
    var id: String { rawValue }
    var label: String { ["none": "なし", "feather": "羽がぬけた", "blood": "血が出た"][rawValue]! }
}

extension ModelContext {
    /// その日の日記。なければ作る。かならずここを通して1日1枚にする。
    func note(for bird: UUID, on date: Date) -> DayNote {
        if let found = existingNote(for: bird, on: date) { return found }
        let fresh = DayNote(birdID: bird, day: date)
        insert(fresh)
        return fresh
    }

    func existingNote(for bird: UUID, on date: Date) -> DayNote? {
        let day = Calendar.current.startOfDay(for: date)
        return try? fetch(FetchDescriptor<DayNote>(predicate: #Predicate { $0.birdID == bird && $0.day == day })).first
    }

    func erase(_ bird: Bird) {
        let id = bird.id
        for n in (try? fetch(FetchDescriptor<DayNote>(predicate: #Predicate { $0.birdID == id }))) ?? [] { delete(n) }
        for p in (try? fetch(FetchDescriptor<Panic>(predicate: #Predicate { $0.birdID == id }))) ?? [] { delete(p) }
        delete(bird)
        try? save()
    }
}
