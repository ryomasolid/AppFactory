import Foundation
import SwiftData

/// スクショ用の見本。保存はしない。
enum Showcase {
    @MainActor static func fill(_ c: ModelContext, cold: Bool) {
        let now = Date()
        func ago(_ n: Int) -> Date { Calendar.jp.date(byAdding: .day, value: -n, to: now)! }
        let d = Dragon(name: "ドン", morph: .citrus, born: ago(640), joined: ago(560), lampSince: ago(cold ? 356 : 118), lampMonths: 12)
        c.insert(d)
        let words = [0: "シェルターの上がお気に入り。ずっとこっちを見てる", 1: "小松菜をもりもり", 3: "おふろでぷかぷか", 6: "脱皮のかけらを発見！", 9: "はじめてのかぼちゃ", 14: "ベランダでひなたぼっこ"]
        for n in 0..<60 where n % 7 != 5 || n < 8 {
            let x = Day(stamp: Stamp.of(ago(n)))
            c.insert(x)
            x.dragon = d
            x.hot = cold && n == 0 ? 33 : 40 + Double((n * 7) % 5) * 0.5 - 1
            x.cool = 25 + Double((n * 3) % 4) * 0.5
            x.greens = cold ? 1 : [3, 3, 2, 3, 4][n % 5]
            x.bugs = cold ? 3 : [0, 2, 1, 0, 2][n % 5]
            x.calcium = n % 3 == 1
            x.poop = n % 2 == 0
            if n % 4 == 0 { x.weight = cold && n == 0 ? 385 : 418 - Double(n) * 0.7 + Double(n % 3) }
            x.moodRaw = (cold && n == 0 ? Mood.black : [.calm, .wave, .calm, .sleepy, .calm][n % 5]).rawValue
            if n == 6 { x.signs = [Sign.shed.rawValue] }
            x.words = words[n] ?? ""
        }
        try? c.save()
    }
}
