import Foundation

enum Breed: String, CaseIterable, Identifiable {
    case wakin, ryukin, ranchu, oranda, demekin, azuma, pearl, comet, other
    var id: String { rawValue }

    var label: String {
        switch self {
        case .wakin: "和金"
        case .ryukin: "琉金"
        case .ranchu: "らんちゅう"
        case .oranda: "オランダ獅子頭"
        case .demekin: "出目金"
        case .azuma: "東錦"
        case .pearl: "ピンポンパール"
        case .comet: "コメット"
        case .other: "そのほか"
        }
    }

    /// 体が丸くて転覆しやすい品種。
    var roundBody: Bool { [.ryukin, .ranchu, .oranda, .pearl, .azuma].contains(self) }
}

/// 病気（見立て）。日数・塩・加温はよく使われる目安。
enum Illness: String, CaseIterable, Identifiable {
    case whiteSpot, finRot, fungus, dropsy, swimBladder, gill, redSore, unknown
    var id: String { rawValue }

    var label: String {
        switch self {
        case .whiteSpot: "白点病"
        case .finRot: "尾ぐされ病"
        case .fungus: "水カビ病"
        case .dropsy: "松かさ病"
        case .swimBladder: "転覆病"
        case .gill: "エラ病"
        case .redSore: "赤斑病・穴あき病"
        case .unknown: "わからない・様子見"
        }
    }

    /// 治療の日数の目安。
    var days: Int {
        switch self {
        case .whiteSpot: 10
        case .dropsy: 14
        case .redSore: 10
        default: 7
        }
    }

    var salt: Double {
        switch self {
        case .swimBladder: 0.3
        default: 0.5
        }
    }

    /// 加温の目安（℃）。
    var heat: Double? {
        switch self {
        case .whiteSpot: 28
        case .unknown: nil
        default: 25
        }
    }

    var hint: String {
        switch self {
        case .whiteSpot: "28℃前後まで1日1〜2℃ずつ上げて、塩水浴か白点病の薬で。白い点が消えても数日つづけます。"
        case .finRot: "細菌の病気。塩水浴と、細菌に効く薬浴で。溶けたヒレは治れば少しずつ戻ります。"
        case .fungus: "傷に白い綿のようなもの。塩水浴と水カビの薬で。傷の原因（ケンカ・尖った物）も取りのぞきます。"
        case .dropsy: "うろこが逆立つ。治りにくいので早めに塩水浴と薬浴。むずかしいときは専門店や病院に相談を。"
        case .swimBladder: "ひっくり返る・浮く。まずは絶食と少し高めの水温、薄めの塩水浴（0.3%前後）。えさは沈むものを少なめに。"
        case .gill: "エラの動きが速い・片側だけ。水質の悪化が多いので、水換えと塩水浴・薬浴で。"
        case .redSore: "体が赤くただれる・穴があく。細菌の病気なので薬浴を。水換えで水をきれいに。"
        case .unknown: "まずは水換えと水温の確認。食べない・じっとしているときは、0.5%の塩水浴で様子を見る方法もあります。"
        }
    }
}

/// 見えたようす。
enum Symptom: String, CaseIterable, Identifiable {
    case whiteDots, finMelt, cotton, scalesUp, upsideDown, fastGills, redPatch, clamped, bottom, noFood, gasping
    var id: String { rawValue }

    var label: String {
        switch self {
        case .whiteDots: "白い小さな点"
        case .finMelt: "ヒレが溶ける・裂ける"
        case .cotton: "白い綿のようなもの"
        case .scalesUp: "うろこが逆立つ"
        case .upsideDown: "ひっくり返る・浮く"
        case .fastGills: "エラの動きが速い"
        case .redPatch: "赤い斑点・ただれ"
        case .clamped: "ヒレをたたんでいる"
        case .bottom: "底でじっとしている"
        case .noFood: "えさを食べない"
        case .gasping: "水面で口をパクパク"
        }
    }

    /// 疑われる病気（ないものは水質・体調の不調）。
    var suspect: Illness? {
        switch self {
        case .whiteDots: .whiteSpot
        case .finMelt: .finRot
        case .cotton: .fungus
        case .scalesUp: .dropsy
        case .upsideDown: .swimBladder
        case .fastGills: .gill
        case .redPatch: .redSore
        default: nil
        }
    }
}

enum Mood: String, CaseIterable, Identifiable {
    case better, same, worse
    var id: String { rawValue }

    var label: String {
        switch self {
        case .better: "よくなった"
        case .same: "かわらない"
        case .worse: "わるくなった"
        }
    }
}

enum Outcome: String, CaseIterable, Identifiable {
    case cured, eased, stopped, lost
    var id: String { rawValue }

    var label: String {
        switch self {
        case .cured: "治った"
        case .eased: "よくなった（様子見）"
        case .stopped: "途中でやめた"
        case .lost: "☆になった"
        }
    }
}

// MARK: - 計算に使う値

struct CurePlan: Equatable {
    var start: Date
    var end: Date?
    var illness: Illness
    var salt: Double
    var medicine: String
    var dose: Double
    var unit: String
    var heat: Double?
    var fasting: Bool
    var liters: Double
}

struct DayEntry: Equatable {
    var day: Date
    var temp: Double?
    var changed: Bool
    var mood: Mood?
    var ate: Bool?
}

/// 日付。
enum Cal {
    static var c: Calendar { Calendar.current }

    static func plus(_ n: Int, _ d: Date) -> Date { c.date(byAdding: .day, value: n, to: d)! }

    static func gap(_ a: Date, _ b: Date) -> Int {
        c.dateComponents([.day], from: c.startOfDay(for: a), to: c.startOfDay(for: b)).day ?? 0
    }

    static func same(_ a: Date, _ b: Date) -> Bool { c.isDate(a, inSameDayAs: b) }
}
