import Foundation
import SwiftData

/// 1日1ページ。段階の -1 は「まだ記録していない」。
@Model
final class DayPage {
    @Attribute(.unique) var key: Int
    /// ボタンで数えた回数。
    var sneezeTaps = 0
    var blowTaps = 0
    /// あとからまとめて選んだ段階。
    var sneezePick = -1
    var blowPick = -1
    var stuffy = -1
    var eye = -1
    var trouble = -1
    var yellow = false
    var fever = false
    var out = false
    var mask = false
    var laundry = false
    var window = false
    var memo = ""

    init(key: Int) { self.key = key }

    var mark: Mark {
        Mark(key: key,
             sneeze: max(sneezePick, sneezeTaps > 0 ? Scale.band(sneezeTaps) : -1),
             blow: max(blowPick, blowTaps > 0 ? Scale.band(blowTaps) : -1),
             stuffy: stuffy, eye: eye, trouble: trouble,
             yellow: yellow, fever: fever, out: out, mask: mask, laundry: laundry, window: window, memo: memo)
    }

    func pickSneeze(_ b: Int) {
        sneezePick = b
        if Scale.band(sneezeTaps) > b { sneezeTaps = 0 }
    }

    func pickBlow(_ b: Int) {
        blowPick = b
        if Scale.band(blowTaps) > b { blowTaps = 0 }
    }
}

enum Form: String, Codable, CaseIterable, Identifiable {
    case pill, nasal, eyeDrop, sublingual, other
    var id: String { rawValue }
    var title: String {
        switch self {
        case .pill: "飲み薬"
        case .nasal: "点鼻薬"
        case .eyeDrop: "目薬"
        case .sublingual: "舌下の薬"
        case .other: "そのほか"
        }
    }
    var symbol: String {
        switch self {
        case .pill: "pills.fill"
        case .nasal: "nose.fill"
        case .eyeDrop: "eye.fill"
        case .sublingual: "mouth.fill"
        case .other: "cross.vial.fill"
        }
    }
}

@Model
final class Remedy {
    var name: String
    var formRaw: String
    var perDay: Int
    /// 血管収縮剤の入った点鼻薬（市販に多い）。つづけて使った日数を見る。
    var constrictor = false
    /// 残り（回分）。-1 は数えない。
    var stock = -1
    var stockAt = Date.distantPast
    var bell = false
    var bellMinutes = 480
    var resting = false
    var made = Date()
    var ident = UUID()
    @Relationship(deleteRule: .cascade, inverse: \Dose.remedy) var doses: [Dose] = []

    init(name: String, form: Form, perDay: Int) {
        self.name = name
        formRaw = form.rawValue
        self.perDay = perDay
    }

    var form: Form { Form(rawValue: formRaw) ?? .other }

    func count(on key: Int) -> Int { doses.filter { $0.key == key }.count }

    var left: Int? {
        guard stock >= 0 else { return nil }
        return max(0, stock - doses.filter { $0.at > stockAt }.count)
    }

    var daysLeft: Int? { left.map { $0 / max(1, perDay) } }
}

@Model
final class Dose {
    var key: Int
    var at: Date
    var remedy: Remedy?

    init(key: Int, at: Date, remedy: Remedy) {
        self.key = key
        self.at = at
        self.remedy = remedy
    }
}

@Model
final class Visit {
    var date: Date
    var place: String
    var ask: String
    var ident = UUID()

    init(date: Date, place: String, ask: String) {
        self.date = date
        self.place = place
        self.ask = ask
    }
}
