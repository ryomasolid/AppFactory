import Foundation
import SwiftData

/// スクショと録画のための見本。`-studio` のときだけ、保存しない入れものに入れる。
enum Studio {
    static let args = ProcessInfo.processInfo.arguments
    static let on = args.contains("-studio")
    static let ouch = args.contains("-ouch")
    static let calm = args.contains("-calm")
    static var room: Int { args.firstIndex(of: "-room").flatMap { $0 + 1 < args.count ? Int(args[$0 + 1]) : nil } ?? 0 }

    @MainActor static func fill(_ ctx: ModelContext) {
        let p = Pup(name: "まめ", coat: .red, born: Stamp.cal.date(byAdding: .month, value: -52, to: .now), ideal: 4.8)
        p.home = ["steps", "mat", "harness"]
        ctx.insert(p)
        let words = [0: "公園の落ち葉をぜんぶ点検した", 1: "お友だちのココアちゃんと並んで散歩", 3: "日なたで長くなって寝ている", 5: "新しいハーネス、よく似合う", 8: "スロープを じょうずに のぼれた", 12: "おなかを出して いびき"]
        for n in 0..<88 where n % 11 != 6 {
            let s = Stamp.move(Stamp.today, -n)
            let kg: Double? = n % 7 == 0 ? 4.9 + Double(n) * 0.006 : nil
            let sore = (40...43).contains(n)
            p.pages.append(Page(stamp: s, gait: sore ? .sore : .fine, signs: sore ? [.refuse] : [], walk: sore ? 0 : [30, 35, 25, 40, 20][n % 5], hops: n % 4 == 1 ? 1 : 0, kilos: kg, words: words[n] ?? ""))
        }
        if ouch, let t = p.page(Stamp.today) { (t.gait, t.signs, t.walk, t.hops, t.kilos) = (.wobbly, [.refuse, .scuff], 0, 4, 5.4); p.page(Stamp.move(Stamp.today, -1))?.gait = .sore; p.page(Stamp.move(Stamp.today, -2))?.hops = 7 }
        if calm { p.rests.append(Rest(start: Stamp.move(Stamp.today, -17), days: 42)); for n in 0..<17 { p.page(Stamp.move(Stamp.today, -n))?.walk = 0; p.page(Stamp.move(Stamp.today, -n))?.hops = 0 } }
        try? ctx.save()
    }
}
