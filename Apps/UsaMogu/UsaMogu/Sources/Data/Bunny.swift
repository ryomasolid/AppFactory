import Foundation
import SwiftData

/// 1羽のうさぎ。チェック・体重・お手入れ・換毛は、どの子のものかを持つ。
@Model
final class Bunny {
    var key: UUID = UUID()
    var name: String = ""
    var breedRaw: String = Breed.netherlandDwarf.rawValue
    var sexRaw: String = Sex.unknown.rawValue
    var bornOn: Date?
    var cameOn: Date = Date()
    var neutered: Bool = false
    @Attribute(.externalStorage) var photo: Data?
    var order: Int = 0
    /// ペレットの量（g/日）を自分で決めているとき。nil は体重と年齢からの目安。
    var pelletGramsOverride: Double?

    @Relationship(deleteRule: .cascade, inverse: \TummyCheck.bunny) var checks: [TummyCheck]? = []
    @Relationship(deleteRule: .cascade, inverse: \Weighing.bunny) var weighings: [Weighing]? = []
    @Relationship(deleteRule: .cascade, inverse: \Grooming.bunny) var groomings: [Grooming]? = []
    @Relationship(deleteRule: .cascade, inverse: \Molt.bunny) var molts: [Molt]? = []

    init(name: String, breed: Breed, sex: Sex = .unknown, bornOn: Date? = nil, cameOn: Date = Date(), order: Int = 0) {
        self.name = name
        self.breedRaw = breed.rawValue
        self.sexRaw = sex.rawValue
        self.bornOn = bornOn
        self.cameOn = cameOn
        self.order = order
    }

    var breed: Breed {
        get { Breed(rawValue: breedRaw) ?? .other }
        set { breedRaw = newValue.rawValue }
    }

    var sex: Sex {
        get { Sex(rawValue: sexRaw) ?? .unknown }
        set { sexRaw = newValue.rawValue }
    }

    /// 年齢を出す元の日。誕生日がわからなければ、うちに来た日。
    var birthBase: Date { bornOn ?? cameOn }

    /// おなかチェックは新しい順。
    var recentChecks: [TummyCheck] { (checks ?? []).sorted { $0.at > $1.at } }

    /// 体重は古い順（グラフ用）。
    var weightLine: [Weighing] { (weighings ?? []).sorted { $0.on < $1.on } }

    var latestGrams: Double? { (weighings ?? []).max { $0.on < $1.on }?.grams }

    /// いま換毛中なら、その記録。
    var activeMolt: Molt? { (molts ?? []).first { $0.endedOn == nil } }

    func lastGrooming(_ kind: GroomKind) -> Date? {
        (groomings ?? []).filter { $0.kind == kind }.map(\.on).max()
    }
}
