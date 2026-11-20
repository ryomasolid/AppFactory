import Foundation
import SwiftData

/// ビン（エサ）を替えた記録。そのときの幼虫の体重もここに入れる。
@Model
final class BottleSwap {
    var on: Date = Date()
    var mediumRaw: String = Medium.fungus.rawValue
    /// 容器の大きさ（cc）。
    var sizeCC: Int = 800
    var grams: Double?
    var memo: String = ""
    var grub: Grub?

    init(on: Date = Date(), medium: Medium, sizeCC: Int, grams: Double? = nil, grub: Grub? = nil) {
        self.on = on
        self.mediumRaw = medium.rawValue
        self.sizeCC = sizeCC
        self.grams = grams
        self.grub = grub
    }

    var medium: Medium {
        get { Medium(rawValue: mediumRaw) ?? .fungus }
        set { mediumRaw = newValue.rawValue }
    }
}

/// ビンの外からの見回り。
@Model
final class Patrol {
    var on: Date = Date()
    /// 食痕（食べたあと）がビンのどれくらいか（%）。
    var eatenPercent: Int = 0
    var water: Bool = false
    var mushroom: Bool = false
    var wandering: Bool = false
    var chamber: Bool = false
    var pests: Bool = false
    var memo: String = ""
    var grub: Grub?

    init(on: Date = Date(), eatenPercent: Int = 0, grub: Grub? = nil) {
        self.on = on
        self.eatenPercent = eatenPercent
        self.grub = grub
    }

    var reading: PatrolReading {
        PatrolReading(eatenPercent: eatenPercent, water: water, mushroom: mushroom, wandering: wandering, chamber: chamber, pests: pests)
    }
}

/// 飼育部屋の温度。
@Model
final class RoomTemp {
    var at: Date = Date()
    var celsius: Double = 22
    /// 最低・最高を測れる温度計なら。
    var low: Double?
    var high: Double?

    init(at: Date = Date(), celsius: Double, low: Double? = nil, high: Double? = nil) {
        self.at = at
        self.celsius = celsius
        self.low = low
        self.high = high
    }
}

enum Catalog {
    static let models: [any PersistentModel.Type] = [Grub.self, BottleSwap.self, Patrol.self, RoomTemp.self]
}
