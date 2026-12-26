import Foundation
import SwiftData

/// スクショ用の見本（起動引数 -demo）。メモリの中だけに作る。
enum Demo {
    private static let args = ProcessInfo.processInfo.arguments
    static let on = args.contains("-demo")
    static let calm = args.contains("-calm")
    /// 画面の下のほうを撮るとき。
    static let low = args.contains("-low")
    static var tab: Int {
        guard let i = args.firstIndex(of: "-tab"), i + 1 < args.count else { return 0 }
        return Int(args[i + 1]) ?? 0
    }

    @MainActor static func fill(_ c: ModelContext) {
        let today = Ymd.key(Date())
        // 古い日 → きょう（35日）。だんだん強くなり、薬を変えて落ちつく。
        let nose = [0, 0, 1, 0, 1, 1, 1, 2, 1, 2, 2, 3, 2, 3, 3, 4, 3, 3, 4, 3, 3, 2, 3, 2, 2, 2, 1, 2, 1, 2, 1, 1, 2, 1, 2]
        for (i, n) in nose.enumerated() {
            let k = Ymd.add(today, i - nose.count + 1)
            let p = DayPage(key: k)
            p.sneezePick = max(0, n - (i % 3 == 0 ? 1 : 0))
            p.blowPick = n
            p.stuffy = max(0, n - (i % 2))
            p.eye = max(0, n - 1)
            p.trouble = max(0, n - 1)
            p.out = i % 7 < 5
            p.mask = i % 7 < 4
            p.laundry = n >= 3 && i % 4 != 0 || i == 7
            p.window = i % 5 == 0
            if i == 15 { p.memo = "夜中に鼻がつまって起きた" }
            if i == 21 { p.memo = "点鼻薬を使いはじめた" }
            if i == nose.count - 1 {
                p.sneezePick = -1
                p.blowPick = -1
                p.sneezeTaps = calm ? 2 : 7
                p.blowTaps = calm ? 3 : 9
            }
            c.insert(p)
        }
        let pill = Remedy(name: "アレルギーの飲み薬", form: .pill, perDay: 1)
        let spray = Remedy(name: "ステロイド点鼻薬", form: .nasal, perDay: 1)
        let drop = Remedy(name: "かゆみ止めの目薬", form: .eyeDrop, perDay: 4)
        for (r, start, stock) in [(pill, 25, 28), (spray, 13, 56), (drop, 20, -1)] {
            c.insert(r)
            r.stock = stock
            r.stockAt = Ymd.date(Ymd.add(today, -start - 1))
            for d in 0...start where !(d == 9 && r !== spray) {
                for _ in 0..<(d == 0 && r === drop ? 2 : r.perDay) {
                    let k = Ymd.add(today, -d)
                    c.insert(Dose(key: k, at: Ymd.date(k), remedy: r))
                }
            }
        }
        c.insert(Visit(date: Ymd.date(Ymd.add(today, 3)).addingTimeInterval(-7200), place: "耳鼻咽喉科", ask: "夜だけ鼻がつまる\n飲み薬は続けたほうがいい？"))
        try? c.save()
    }
}
