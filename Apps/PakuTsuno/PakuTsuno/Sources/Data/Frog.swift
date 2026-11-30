import Foundation
import SwiftData

/// ツノガエル1匹（1つの容器に1匹）。
@Model
final class Frog {
    var tag: UUID = UUID()
    var name: String = ""
    var lineCode: String = Line.bell.rawValue
    var beddingCode: String = Bedding.moss.rawValue
    @Attribute(.externalStorage) var photo: Data?
    var slot: Int = 0

    @Relationship(deleteRule: .cascade, inverse: \MealRec.frog) var meals: [MealRec]? = []
    @Relationship(deleteRule: .cascade, inverse: \WeighRec.frog) var weighs: [WeighRec]? = []
    @Relationship(deleteRule: .cascade, inverse: \WetRec.frog) var wets: [WetRec]? = []
    @Relationship(deleteRule: .cascade, inverse: \HeatRec.frog) var heats: [HeatRec]? = []
    @Relationship(deleteRule: .cascade, inverse: \ShedRec.frog) var sheds: [ShedRec]? = []
    @Relationship(deleteRule: .cascade, inverse: \NapRec.frog) var naps: [NapRec]? = []

    init(name: String, line: Line = .bell, bedding: Bedding = .moss, slot: Int = 0) {
        self.name = name
        self.lineCode = line.rawValue
        self.beddingCode = bedding.rawValue
        self.slot = slot
    }

    var line: Line {
        get { Line(rawValue: lineCode) ?? .other }
        set { lineCode = newValue.rawValue }
    }

    var bedding: Bedding {
        get { Bedding(rawValue: beddingCode) ?? .moss }
        set { beddingCode = newValue.rawValue }
    }

    var grams: [Gram] { (weighs ?? []).map { Gram(at: $0.at, g: $0.grams) }.sorted { $0.at < $1.at } }
    var bites: [Bite] { (meals ?? []).map { Bite(at: $0.at, prey: $0.prey, end: $0.end) }.sorted { $0.at < $1.at } }
    var wetDays: [Date] { (wets ?? []).map(\.at).sorted() }
    var temps: [Heat] { (heats ?? []).map { Heat(at: $0.at, c: $0.celsius) }.sorted { $0.at < $1.at } }
    var shedDays: [Date] { (sheds ?? []).map(\.at).sorted() }
    var napSpans: [Doze] { (naps ?? []).map { Doze(from: $0.from, to: $0.to) }.sorted { $0.from < $1.from } }
    var openNap: NapRec? { (naps ?? []).filter { $0.to == nil }.max { $0.from < $1.from } }

    /// いちばん新しい体重（g）。
    var lastGrams: Double? { grams.last?.g }
    var phase: Phase { Phase.of(lastGrams) }
}

/// ごはん1回。
@Model
final class MealRec {
    var at: Date = Date()
    var preyCode: String = Prey.pellet.rawValue
    var endCode: String = End.ate.rawValue
    var frog: Frog?

    init(at: Date = Date(), prey: Prey, end: End = .ate, frog: Frog? = nil) {
        self.at = at
        self.preyCode = prey.rawValue
        self.endCode = end.rawValue
        self.frog = frog
    }

    var prey: Prey {
        get { Prey(rawValue: preyCode) ?? .pellet }
        set { preyCode = newValue.rawValue }
    }

    var end: End {
        get { End(rawValue: endCode) ?? .ate }
        set { endCode = newValue.rawValue }
    }
}

/// 体重（g）。
@Model
final class WeighRec {
    var at: Date = Date()
    var grams: Double = 50
    var frog: Frog?

    init(at: Date = Date(), grams: Double, frog: Frog? = nil) {
        self.at = at
        self.grams = grams
        self.frog = frog
    }
}

/// 床材の水をかえた・床材を洗った。
@Model
final class WetRec {
    var at: Date = Date()
    var frog: Frog?

    init(at: Date = Date(), frog: Frog? = nil) {
        self.at = at
        self.frog = frog
    }
}

/// 温度。
@Model
final class HeatRec {
    var at: Date = Date()
    var celsius: Double = 26
    var frog: Frog?

    init(at: Date = Date(), celsius: Double, frog: Frog? = nil) {
        self.at = at
        self.celsius = celsius
        self.frog = frog
    }
}

/// 脱皮（皮を食べているのを見た）。
@Model
final class ShedRec {
    var at: Date = Date()
    var frog: Frog?

    init(at: Date = Date(), frog: Frog? = nil) {
        self.at = at
        self.frog = frog
    }
}

/// 休眠（繭をつくって眠る）。
@Model
final class NapRec {
    var from: Date = Date()
    var to: Date?
    var frog: Frog?

    init(from: Date = Date(), to: Date? = nil, frog: Frog? = nil) {
        self.from = from
        self.to = to
        self.frog = frog
    }
}

enum Catalog {
    static let types: [any PersistentModel.Type] = [Frog.self, MealRec.self, WeighRec.self, WetRec.self, HeatRec.self, ShedRec.self, NapRec.self]
}
