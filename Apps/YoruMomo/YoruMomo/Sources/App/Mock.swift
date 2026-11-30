import Foundation
import SwiftData

/// スクショ・録画用の見本（保存しない）。
/// `-demo` 見本／`-tab N` 最初のタブ／`-worry` そらの体重が減り・果物多め・毛が薄い・室温 21℃／`-second` くるみを選ぶ
enum Mock {
    private static var args: [String] { ProcessInfo.processInfo.arguments }
    static var on: Bool { args.contains("-demo") }

    static var tab: Int {
        guard let i = args.firstIndex(of: "-tab"), i + 1 < args.count else { return 0 }
        return Int(args[i + 1]) ?? 0
    }

    @MainActor
    static func fill(_ ctx: ModelContext, now: Date = Date()) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        func at(_ n: Int, _ h: Int, _ m: Int = 0) -> Date {
            cal.date(bySettingHour: h, minute: m, second: 0, of: When.add(-n, today))!
        }
        let worry = args.contains("-worry")

        let sora = Glider(name: "そら", coat: .normal, sex: .male, order: 0)
        let kurumi = Glider(name: "くるみ", coat: .leucistic, sex: .female, order: 1)
        ctx.insert(sora)
        ctx.insert(kurumi)
        UserDefaults.standard.set((args.contains("-second") ? kurumi : sora).ident.uuidString, forKey: Chosen.key)

        // 体重：週1。-worry はここ2週で 128g → 117g。
        for w in 0...11 {
            let n = w * 7 + 1
            let base = 122 + Double(11 - w) * 0.6 + Double(w % 3)
            let g = worry && w <= 2 ? [117.0, 123, 128][w] : base
            ctx.insert(WeighIn(at: at(n, 20), grams: g, glider: sora))
            ctx.insert(WeighIn(at: at(n, 20, 5), grams: 104 + Double(11 - w) * 0.3 + Double((w * 2) % 3), glider: kurumi))
        }

        // 夜ごはん：毎晩（日付が変わる前の記録だけ）。
        for n in 1...20 {
            let sweet = worry && n <= 6
            ctx.insert(Plate(at: at(n, 21), fruit: sweet ? 5 : 3, veggie: sweet ? 2 : 3, protein: sweet ? 1 : 3, nectar: sweet ? 2 : 1,
                             calcium: n % 4 != 0, left: worry && n <= 2 ? .some : .none, glider: sora))
            ctx.insert(Plate(at: at(n, 21, 5), fruit: 3, veggie: 3, protein: 3, nectar: 1, calcium: true, left: n % 6 == 0 ? .some : .none, glider: kurumi))
        }

        // 室温：毎晩。
        for n in 0...13 {
            let cold = worry && n <= 1
            let v = cold ? 21.2 + Double(n) * 0.5 : 24.6 + Double((n * 5) % 4) * 0.4
            ctx.insert(RoomTemp(at: at(n, n == 0 ? 0 : 22), celsius: v, glider: sora))
            ctx.insert(RoomTemp(at: at(n, n == 0 ? 0 : 22, 2), celsius: v + 0.2, glider: kurumi))
        }

        // 夜のようす。
        let voices: [Voice] = [.chirp, .quiet, .bark, .quiet, .chirp]
        for n in stride(from: 13, through: 1, by: -1) where n % 5 != 3 {
            let s = NightLog(day: at(n, 23), glider: sora)
            s.voice = voices[n % voices.count]
            s.pace = n % 4 == 1 ? .usual : .lively
            s.fur = worry && n <= 2 ? .thin : .fine
            ctx.insert(s)
            let k = NightLog(day: at(n, 23), glider: kurumi)
            k.voice = n == 9 ? .crab : .chirp
            k.pace = .lively
            k.fur = .fine
            ctx.insert(k)
        }

        // ふれあい。
        for n in [1, 2, 3, 5, 6, 8, 9, 10, 12, 13] {
            ctx.insert(Cuddle(at: at(n, 22, 30), minutes: n % 3 == 0 ? 40 : 20, glider: sora))
            ctx.insert(Cuddle(at: at(n, 22, 40), minutes: 15, glider: kurumi))
        }
    }
}
