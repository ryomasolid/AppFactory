import Foundation
import SwiftData

/// 1頭（卵・幼虫・蛹・成虫まで同じ記録で追う）。
@Model
final class Grub {
    var key: UUID = UUID()
    /// 個体番号（例: OK-03）。
    var code: String = ""
    var speciesRaw: String = Species.ookuwa.rawValue
    /// 血統・産地・ラインなど。
    var line: String = ""
    var genderRaw: String = Gender.unknown.rawValue
    var stageRaw: String = Stage.l1.rawValue
    /// いまの段階になった日。
    var stageSince: Date = Date()
    /// ふ化（割り出し）した日。
    var hatchedOn: Date = Date()
    var mediumRaw: String = Medium.fungus.rawValue
    /// 羽化した日（成虫になったら）。
    var eclosedOn: Date?
    /// 後食（エサを食べはじめた）日。
    var startedEatingOn: Date?
    /// 成虫の大きさ（mm）。
    var lengthMM: Double?
    var memo: String = ""
    @Attribute(.externalStorage) var photo: Data?
    var createdAt: Date = Date()

    @Relationship(deleteRule: .cascade, inverse: \BottleSwap.grub) var swaps: [BottleSwap]? = []
    @Relationship(deleteRule: .cascade, inverse: \Patrol.grub) var patrols: [Patrol]? = []

    init(code: String, species: Species, line: String = "", gender: Gender = .unknown, stage: Stage = .l1, hatchedOn: Date = Date(), stageSince: Date = Date()) {
        self.code = code
        self.speciesRaw = species.rawValue
        self.line = line
        self.genderRaw = gender.rawValue
        self.stageRaw = stage.rawValue
        self.hatchedOn = hatchedOn
        self.stageSince = stageSince
        self.mediumRaw = species.usualMedium.rawValue
    }

    var species: Species {
        get { Species(rawValue: speciesRaw) ?? .otherStag }
        set { speciesRaw = newValue.rawValue }
    }

    var gender: Gender {
        get { Gender(rawValue: genderRaw) ?? .unknown }
        set { genderRaw = newValue.rawValue }
    }

    var stage: Stage {
        get { Stage(rawValue: stageRaw) ?? .l1 }
        set { stageRaw = newValue.rawValue }
    }

    var medium: Medium {
        get { Medium(rawValue: mediumRaw) ?? .fungus }
        set { mediumRaw = newValue.rawValue }
    }

    /// 交換の記録（古い順）。
    var swapLine: [BottleSwap] { (swaps ?? []).sorted { $0.on < $1.on } }

    var lastSwap: BottleSwap? { (swaps ?? []).max { $0.on < $1.on } }

    /// いちばん新しい見回り。
    var lastPatrol: Patrol? { (patrols ?? []).max { $0.on < $1.on } }

    /// 量った体重のうち最大（g）。
    var bestGrams: Double? { (swaps ?? []).compactMap(\.grams).max() }

    var title: String { "\(code) \(gender == .unknown ? "" : gender.label)".trimmingCharacters(in: .whitespaces) }
}
