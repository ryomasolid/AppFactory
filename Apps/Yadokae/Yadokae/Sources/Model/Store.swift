import Foundation
import SwiftData

/// 飼育ケース。湿度・温度・水皿・ごはんはケースごと。
@Model
final class Habitat {
    var key: UUID = UUID()
    var title: String = "ケース"
    /// 砂の深さ（cm）。脱皮で潜るのに、いちばん大きい子の3倍ほど要る。
    var sandDepth: Double = 10
    /// 空き貝殻の数。
    var spareShells: Int = 5
    var rank: Int = 0

    @Relationship(deleteRule: .cascade, inverse: \Yado.home) var yados: [Yado]? = []
    @Relationship(deleteRule: .cascade, inverse: \AirLog.home) var airs: [AirLog]? = []
    @Relationship(deleteRule: .cascade, inverse: \DishLog.home) var dishes: [DishLog]? = []
    @Relationship(deleteRule: .cascade, inverse: \SnackLog.home) var snacks: [SnackLog]? = []

    init(title: String, sandDepth: Double = 10, spareShells: Int = 5, rank: Int = 0) {
        self.title = title
        self.sandDepth = sandDepth
        self.spareShells = spareShells
        self.rank = rank
    }

    var members: [Yado] { (yados ?? []).sorted { $0.rank < $1.rank } }
    var airMarks: [AirMark] { (airs ?? []).map { AirMark(at: $0.at, temp: $0.temp, humid: $0.humid) }.sorted { $0.at < $1.at } }
    var dishMarks: [DishMark] { (dishes ?? []).map { DishMark(at: $0.at, which: $0.which) }.sorted { $0.at < $1.at } }
    var snackMarks: [SnackMark] { (snacks ?? []).map { SnackMark(at: $0.at, menu: $0.menu) }.sorted { $0.at < $1.at } }
}

/// オカヤドカリ1匹。
@Model
final class Yado {
    var key: UUID = UUID()
    var name: String = ""
    var kindCode: String = Kind.purple.rawValue
    var sizeCode: String = Size.medium.rawValue
    @Attribute(.externalStorage) var photo: Data?
    var rank: Int = 0
    var home: Habitat?

    @Relationship(deleteRule: .cascade, inverse: \DigLog.yado) var digs: [DigLog]? = []
    @Relationship(deleteRule: .cascade, inverse: \ShellLog.yado) var shells: [ShellLog]? = []
    @Relationship(deleteRule: .cascade, inverse: \PeekLog.yado) var peeks: [PeekLog]? = []

    init(name: String, kind: Kind = .purple, size: Size = .medium, rank: Int = 0, home: Habitat? = nil) {
        self.name = name
        self.kindCode = kind.rawValue
        self.sizeCode = size.rawValue
        self.rank = rank
        self.home = home
    }

    var kind: Kind {
        get { Kind(rawValue: kindCode) ?? .other }
        set { kindCode = newValue.rawValue }
    }

    var size: Size {
        get { Size(rawValue: sizeCode) ?? .medium }
        set { sizeCode = newValue.rawValue }
    }

    var digMarks: [DigMark] { (digs ?? []).map { DigMark(down: $0.down, up: $0.up) }.sorted { $0.down < $1.down } }
    var shellDays: [Date] { (shells ?? []).map(\.at).sorted() }
    var peekMarks: [PeekMark] { (peeks ?? []).map(\.mark).sorted { $0.day < $1.day } }

    /// いま潜っているなら、その記録。
    var openDig: DigLog? { (digs ?? []).filter { $0.up == nil }.max { $0.down < $1.down } }
}

/// 温度と湿度。
@Model
final class AirLog {
    var at: Date = Date()
    var temp: Double = 26
    var humid: Double = 75
    var home: Habitat?

    init(at: Date = Date(), temp: Double, humid: Double, home: Habitat? = nil) {
        self.at = at
        self.temp = temp
        self.humid = humid
        self.home = home
    }
}

/// 水皿の水をかえた（真水・海水）。
@Model
final class DishLog {
    var at: Date = Date()
    var whichCode: String = Dish.both.rawValue
    var home: Habitat?

    init(at: Date = Date(), which: Dish, home: Habitat? = nil) {
        self.at = at
        self.whichCode = which.rawValue
        self.home = home
    }

    var which: Dish {
        get { Dish(rawValue: whichCode) ?? .both }
        set { whichCode = newValue.rawValue }
    }
}

/// ごはんを入れた。
@Model
final class SnackLog {
    var at: Date = Date()
    var menuCode: String = Bite.pellet.rawValue
    var home: Habitat?

    init(at: Date = Date(), menu: Bite, home: Habitat? = nil) {
        self.at = at
        self.menuCode = menu.rawValue
        self.home = home
    }

    var menu: Bite {
        get { Bite(rawValue: menuCode) ?? .pellet }
        set { menuCode = newValue.rawValue }
    }
}

/// 脱皮で潜った日と、出てきた日。
@Model
final class DigLog {
    var down: Date = Date()
    var up: Date?
    var yado: Yado?

    init(down: Date = Date(), up: Date? = nil, yado: Yado? = nil) {
        self.down = down
        self.up = up
        self.yado = yado
    }
}

/// 貝殻を引っ越した。
@Model
final class ShellLog {
    var at: Date = Date()
    var yado: Yado?

    init(at: Date = Date(), yado: Yado? = nil) {
        self.at = at
        self.yado = yado
    }
}

/// 1日1件のようすチェック。
@Model
final class PeekLog {
    var day: Date = Date()
    var feelerCode: String?
    var legCode: String?
    var moodCode: String?
    var yado: Yado?

    init(day: Date, yado: Yado? = nil) {
        self.day = Calendar.current.startOfDay(for: day)
        self.yado = yado
    }

    var feeler: Feeler? {
        get { feelerCode.flatMap(Feeler.init(rawValue:)) }
        set { feelerCode = newValue?.rawValue }
    }

    var leg: Leg? {
        get { legCode.flatMap(Leg.init(rawValue:)) }
        set { legCode = newValue?.rawValue }
    }

    var mood: Mood? {
        get { moodCode.flatMap(Mood.init(rawValue:)) }
        set { moodCode = newValue?.rawValue }
    }

    var mark: PeekMark { PeekMark(day: day, feeler: feeler, leg: leg, mood: mood) }
}

enum Models {
    static let all: [any PersistentModel.Type] = [Habitat.self, Yado.self, AirLog.self, DishLog.self, SnackLog.self, DigLog.self, ShellLog.self, PeekLog.self]
}
