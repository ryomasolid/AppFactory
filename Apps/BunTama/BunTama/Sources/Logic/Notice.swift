import Foundation

/// きょうの画面の上に並べる気づき。
struct Notice: Equatable, Identifiable {
    enum Level: Int, Comparable {
        case info, watch, urgent
        static func < (a: Level, b: Level) -> Bool { a.rawValue < b.rawValue }
    }

    var level: Level
    var title: String
    var detail: String
    var symbol: String
    var id: String { title }

    init(_ level: Level, _ title: String, _ detail: String, _ symbol: String) {
        self.level = level
        self.title = title
        self.detail = detail
        self.symbol = symbol
    }
}

/// 1羽ぶんの気づきをまとめる（強いものから）。
enum Lookout {
    struct Input {
        var sex: BirdSex
        var hasNest: Bool
        var marks: [SignMark]
        var eggs: [Laying]
        var sits: [SitSpan]
        var moults: [MoultSpan]
        var grams: [GramPoint]
        var lights: [LightEntry]
        var plan: Daylight.Plan
    }

    static func all(_ i: Input, now: Date) -> [Notice] {
        var out: [Notice] = []
        let heat = Heat.read(i.marks, now: now)
        let light = Daylight.weekAverage(i.lights, plan: i.plan, now: now)
        let laying = Clutch.current(i.eggs, now: now) != nil

        if i.sex != .male {
            out += Clutch.notices(i.eggs, sits: i.sits, now: now)
            if heat.layingSoon, !laying {
                out.append(Notice(.watch, "産卵が近いかも", "大きなフンは産卵の前によく出ます。保温とカルシウムを。いきんでも卵が出ないときは急いで病院へ。", "eye.fill"))
            }
        }
        if heat.level >= .mild {
            let sub = heat.top.map(\.short).joined(separator: "・")
            let tips = Heat.tips(daylight: light, hasNest: i.hasNest, gainRatio: Mass.read(i.grams)?.ratio)
            let lv: Notice.Level = heat.level == .strong && i.sex != .male ? .watch : .info
            out.append(Notice(lv, "\(Heat.label(heat.level))（7日で\(heat.days)日・\(sub)）", "おさえるには：" + tips.joined(separator: "／"), "heart.fill"))
        } else if Daylight.level(light) == .long {
            out.append(Notice(.info, "明るい時間が平均\(Daylight.text(light))", "日が長いと発情しやすくなります。カバーを早めにかけて12時間までに。", "sun.max.fill"))
        }
        out += Moulting.notices(i.moults, laying: laying, now: now)
        out += Mass.notices(i.grams, female: i.sex == .female, heat: heat.level, now: now)
        return out.enumerated().sorted { a, b in
            a.element.level != b.element.level ? a.element.level > b.element.level : a.offset < b.offset
        }.map(\.element)
    }
}
