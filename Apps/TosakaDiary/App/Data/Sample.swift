import Foundation
import SwiftData

/// `-sample` で起動したときだけの見本（保存しない）。スクショに使う。
enum Sample {
    static let on = ProcessInfo.processInfo.arguments.contains("-sample")
    static let alarming = ProcessInfo.processInfo.arguments.contains("-alarming")
    static var tab: Int { UserDefaults.standard.integer(forKey: "tab") }

    @MainActor
    static func fill(_ ctx: ModelContext) {
        let c = Calendar.current
        func ago(_ n: Int, _ h: Int = 0, _ m: Int = 0) -> Date {
            c.date(bySettingHour: h, minute: m, second: 0, of: c.date(byAdding: .day, value: -n, to: Date())!)!
        }
        let bird = Bird(name: "ぽぽ", plumage: .lutino, hatched: ago(830), welcomed: ago(770))
        ctx.insert(bird)
        let words = ["口笛のまねが上手になった", "窓ぎわで日なたぼっこ", "豆苗をぱりぱり", "肩にのってうとうと", "鏡にごあいさつ", "カキカキのおねだり", "新しいおもちゃにそわそわ", "ずっとごきげんに歌ってた"]
        for n in 0..<75 where n % 9 != 5 {
            let note = DayNote(birdID: bird.id, day: ago(n))
            note.crest = n % 7 == 2 ? .up : n % 13 == 8 ? .flat : .soft
            note.appetiteRaw = (n % 11 == 6 ? Appetite.some : .good).rawValue
            note.droppingRaw = Dropping.usual.rawValue
            note.sang = n % 2 == 0
            note.outing = n % 3 != 1
            note.words = words[n % words.count]
            if n % 2 == 0 { note.grams = 92 + 1.6 * sin(Double(n) / 6) + (n % 4 == 0 ? 0.4 : -0.3) }
            if alarming, n == 0 { note.grams = 83; note.appetiteRaw = Appetite.some.rawValue }
            note.grams = note.grams.map { ($0 * 10).rounded() / 10 }
            ctx.insert(note)
        }
        let nights: [(Int, Int, Int, PanicCause, Harm, Bool)] = [(12, 2, 14, .noise, .none, true), (24, 3, 40, .unknown, .feather, false), (27, 1, 52, .quake, .none, false), (49, 2, 30, .noise, .none, false), (63, 4, 5, .light, .feather, false)]
        for x in nights { ctx.insert(Panic(birdID: bird.id, at: ago(x.0, x.1, x.2), cause: x.3, harm: x.4, lampOn: x.5, words: x.3 == .noise ? "外でバイクの音" : "")) }
        try? ctx.save()
    }
}
