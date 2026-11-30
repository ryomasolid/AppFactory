import Foundation
import SwiftData

/// ウーパールーパー1匹（ふつうは水槽1つに1匹）。
@Model
final class Upa {
    var uid: UUID = UUID()
    var name: String = ""
    var morphCode: String = Morph.leucistic.rawValue
    /// 登録したときの全長（cm）。測った記録がなければこれを使う。
    var firstLength: Double = 15
    var floorCode: String = Floor.bare.rawValue
    var cooler: Bool = false
    @Attribute(.externalStorage) var photo: Data?
    var position: Int = 0

    @Relationship(deleteRule: .cascade, inverse: \Reading.upa) var readings: [Reading]? = []
    @Relationship(deleteRule: .cascade, inverse: \Feeding.upa) var feedings: [Feeding]? = []
    @Relationship(deleteRule: .cascade, inverse: \Refill.upa) var refills: [Refill]? = []
    @Relationship(deleteRule: .cascade, inverse: \Scoop.upa) var scoops: [Scoop]? = []
    @Relationship(deleteRule: .cascade, inverse: \GillCheck.upa) var checks: [GillCheck]? = []
    @Relationship(deleteRule: .cascade, inverse: \Measure.upa) var measures: [Measure]? = []

    init(name: String, morph: Morph = .leucistic, length: Double = 15, floor: Floor = .bare, cooler: Bool = false, position: Int = 0) {
        self.name = name
        self.morphCode = morph.rawValue
        self.firstLength = length
        self.floorCode = floor.rawValue
        self.cooler = cooler
        self.position = position
    }

    var morph: Morph {
        get { Morph(rawValue: morphCode) ?? .other }
        set { morphCode = newValue.rawValue }
    }

    var floor: Floor {
        get { Floor(rawValue: floorCode) ?? .bare }
        set { floorCode = newValue.rawValue }
    }

    /// いちばん新しい全長。
    var length: Double { lengthPoints.last?.cm ?? firstLength }
    var stage: Stage { Stage.of(length) }

    var line: String {
        [morph.label, "\(Show.cm(length))・\(stage.label)", floor.label].joined(separator: "・")
    }

    var tempPoints: [TempPoint] { (readings ?? []).map { TempPoint(at: $0.at, celsius: $0.celsius) }.sorted { $0.at < $1.at } }
    var feedPoints: [FeedPoint] {
        (feedings ?? []).map { FeedPoint(at: $0.at, food: $0.food, ate: $0.ate) }.sorted { $0.at < $1.at }
    }
    var refillPoints: [RefillPoint] { (refills ?? []).map { RefillPoint(at: $0.at, share: $0.share) }.sorted { $0.at < $1.at } }
    var scoopDays: [Date] { (scoops ?? []).map(\.at).sorted() }
    var checkPoints: [CheckPoint] { (checks ?? []).map(\.point).sorted { $0.day < $1.day } }
    var lengthPoints: [LengthPoint] { (measures ?? []).map { LengthPoint(at: $0.at, cm: $0.cm) }.sorted { $0.at < $1.at } }
}

/// 水温を測った。
@Model
final class Reading {
    var at: Date = Date()
    var celsius: Double = 18
    var upa: Upa?

    init(at: Date = Date(), celsius: Double, upa: Upa? = nil) {
        self.at = at
        self.celsius = celsius
        self.upa = upa
    }
}

/// ごはんをあげた（食べなかった回も残す）。
@Model
final class Feeding {
    var at: Date = Date()
    var foodCode: String = Food.pellet.rawValue
    /// 食べたか。吐き出した・見向きもしないときは false。
    var ate: Bool = true
    var upa: Upa?

    init(at: Date = Date(), food: Food, ate: Bool = true, upa: Upa? = nil) {
        self.at = at
        self.foodCode = food.rawValue
        self.ate = ate
        self.upa = upa
    }

    var food: Food {
        get { Food(rawValue: foodCode) ?? .pellet }
        set { foodCode = newValue.rawValue }
    }
}

/// 水換え。
@Model
final class Refill {
    var at: Date = Date()
    var shareCode: String = Share.third.rawValue
    var upa: Upa?

    init(at: Date = Date(), share: Share, upa: Upa? = nil) {
        self.at = at
        self.shareCode = share.rawValue
        self.upa = upa
    }

    var share: Share {
        get { Share(rawValue: shareCode) ?? .third }
        set { shareCode = newValue.rawValue }
    }
}

/// スポイトでフンや食べ残しを取った。
@Model
final class Scoop {
    var at: Date = Date()
    var upa: Upa?

    init(at: Date = Date(), upa: Upa? = nil) {
        self.at = at
        self.upa = upa
    }
}

/// エラ・からだ・ようすのチェック（1日1件）。
@Model
final class GillCheck {
    var day: Date = Date()
    var gillCode: String?
    var hideCode: String?
    var moveCode: String?
    var upa: Upa?

    init(day: Date, upa: Upa? = nil) {
        self.day = Calendar.current.startOfDay(for: day)
        self.upa = upa
    }

    var gill: Gill? {
        get { gillCode.flatMap(Gill.init(rawValue:)) }
        set { gillCode = newValue?.rawValue }
    }

    var hide: Hide? {
        get { hideCode.flatMap(Hide.init(rawValue:)) }
        set { hideCode = newValue?.rawValue }
    }

    var move: Move? {
        get { moveCode.flatMap(Move.init(rawValue:)) }
        set { moveCode = newValue?.rawValue }
    }

    var point: CheckPoint { CheckPoint(day: day, gill: gill, hide: hide, move: move) }
}

/// 全長を測った（cm）。
@Model
final class Measure {
    var at: Date = Date()
    var cm: Double = 15
    var upa: Upa?

    init(at: Date = Date(), cm: Double, upa: Upa? = nil) {
        self.at = at
        self.cm = cm
        self.upa = upa
    }
}

enum Schema1 {
    static let models: [any PersistentModel.Type] = [Upa.self, Reading.self, Feeding.self, Refill.self, Scoop.self, GillCheck.self, Measure.self]
}
