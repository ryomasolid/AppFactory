import Foundation
import SwiftData

/// スクショ用の見本（メモリだけ）。
/// `-demo` 見本／`-tab N` 最初のタブ／`-dry` ミドリの尿酸がオレンジ・目がくぼむ／`-second` ソラを選ぶ
enum Showcase {
    private static var args: [String] { ProcessInfo.processInfo.arguments }
    static var active: Bool { args.contains("-demo") }

    static var firstTab: Int {
        guard let i = args.firstIndex(of: "-tab"), i + 1 < args.count else { return 0 }
        return Int(args[i + 1]) ?? 0
    }

    @MainActor
    static func populate(_ ctx: ModelContext, now: Date = Date()) {
        let cal = Calendar.current
        let start = cal.startOfDay(for: now)
        func at(_ n: Int, _ h: Int, _ m: Int = 0) -> Date {
            cal.date(bySettingHour: h, minute: m, second: 0, of: Day.shift(-n, start))!
        }
        let dry = args.contains("-dry")
        let hourNow = cal.component(.hour, from: now)

        let midori = Chameleon(name: "ミドリ", species: .veiled, sex: .female, hatchedOn: cal.date(byAdding: .month, value: -14, to: now), position: 0)
        let sora = Chameleon(name: "ソラ", species: .panther, sex: .male, hatchedOn: cal.date(byAdding: .month, value: -5, to: now), position: 1)
        ctx.insert(midori)
        ctx.insert(sora)
        UserDefaults.standard.set((args.contains("-second") ? sora : midori).uid.uuidString, forKey: Selected.key)

        // 霧吹き：ミドリは朝夕、ソラは1日3回。
        for n in 0...20 {
            for (h, saw) in [(8, n % 3 == 0), (18, false)] where !(n == 0 && h > hourNow) {
                if dry && (1...3).contains(n) && h == 18 { continue }
                ctx.insert(Mist(at: at(n, h, 5), method: .spray, sawDrinking: saw, chameleon: midori))
            }
            for (h, saw) in [(8, n % 2 == 0), (13, false), (18, n % 4 == 1)] where !(n == 0 && h > hourNow) {
                ctx.insert(Mist(at: at(n, h, 10), method: h == 13 ? .dripper : .spray, sawDrinking: saw, chameleon: sora))
            }
        }

        // ごはん：ミドリは3日おき、ソラは毎日。ダスティングはふだん Ca、D3・ビタミンは2週に1回。
        for n in stride(from: 42, through: 1, by: -3) {
            let dust: Dust = n == 27 || n == 12 ? .calciumD3 : n == 21 || n == 6 ? .vitamin : .calcium
            ctx.insert(Feeding(at: at(n, 10), insect: n % 2 == 0 ? .dubia : .cricket, count: 6, dust: dust, chameleon: midori))
        }
        for n in stride(from: 30, through: 0, by: -1) where !(n == 0 && hourNow < 10) {
            let dust: Dust = n == 20 || n == 6 ? .calciumD3 : n == 13 ? .vitamin : .calcium
            ctx.insert(Feeding(at: at(n, 10, 30), insect: n % 3 == 0 ? .silkworm : .cricket, count: 8, dust: dust, chameleon: sora))
        }

        // からだ。
        for n in stride(from: 12, through: 0, by: -2) {
            let c = BodyCheck(day: at(n, 9), chameleon: midori)
            c.urate = dry && n <= 2 ? .orange : .white
            c.eye = dry && n == 0 ? .sunken : .normal
            c.tone = .normal
            ctx.insert(c)
        }
        // 体重：ミドリはゆっくり、ソラは育ち盛り。
        for n in stride(from: 84, through: 0, by: -7) {
            ctx.insert(WeightLog(at: at(n, 9), grams: (dry && n == 0 ? 92 : 98 + Double(84 - n) * 0.06).rounded(), chameleon: midori))
            ctx.insert(WeightLog(at: at(n, 9, 5), grams: (38 + Double(84 - n) * 0.55).rounded(), chameleon: sora))
        }
        // 温度。
        for n in stride(from: 20, through: 0, by: -2) {
            ctx.insert(CageTemp(at: at(n, 14), basking: 33.5 + Double(n % 3) * 0.3, ambient: 27, night: 21, chameleon: midori))
            ctx.insert(CageTemp(at: at(n, 14, 5), basking: 31.5, ambient: 26, night: 20.5, chameleon: sora))
        }
    }
}
