import Foundation
import SwiftData

/// スクショ用の見本。
/// `-demo` 見本を入れる／`-tab N` 最初のタブ／`-demoAlert` きなこの拒食で体重が1割以上減った／`-second` あずきを選ぶ／`-demoBlue` あずきの目が青い
enum Demo {
    private static var args: [String] { ProcessInfo.processInfo.arguments }
    static var isOn: Bool { args.contains("-demo") }

    static var firstTab: Int {
        guard let i = args.firstIndex(of: "-tab"), i + 1 < args.count else { return 0 }
        return Int(args[i + 1]) ?? 0
    }

    @MainActor
    static func load(into ctx: ModelContext, now: Date = Date()) {
        let cal = Calendar.current
        func back(_ n: Int, _ h: Int = 20) -> Date {
            cal.date(bySettingHour: h, minute: 30, second: 0, of: Days.add(-n, to: now))!
        }
        let heavyLoss = args.contains("-demoAlert")

        let kinako = Snake(name: "きなこ", morph: "パステル", sex: .female, hatchedOn: cal.date(byAdding: .month, value: -30, to: now), order: 0)
        let azuki = Snake(name: "あずき", morph: "ノーマル", sex: .male, hatchedOn: cal.date(byAdding: .month, value: -8, to: now), order: 1)
        ctx.insert(kinako)
        ctx.insert(azuki)
        UserDefaults.standard.set((args.contains("-second") ? azuki : kinako).uid.uuidString, forKey: Chosen.key)

        // きなこ：10日おきに食べていたが、50日前を最後に拒食。
        for n in stride(from: 200, through: 50, by: -10) {
            ctx.insert(Meal(on: back(n), prey: .rat, stage: .hopper, grams: 140, outcome: .ate, snake: kinako))
        }
        for n in [40, 30, 20, 10, 2] {
            ctx.insert(Meal(on: back(n), prey: .rat, stage: .hopper, grams: 140, outcome: .refused, snake: kinako))
        }
        for n in stride(from: 196, through: 0, by: -7) {
            let g: Double
            if n >= 50 {
                g = 1300 + Double(196 - n) * 0.7 + Double(n % 3) * 4
            } else {
                let lost = heavyLoss ? 0.115 : 0.04
                g = 1402 * (1 - lost * Double(50 - n) / 50)
            }
            ctx.insert(Weigh(on: back(n, 9), grams: g.rounded(), snake: kinako))
        }

        // あずき：7日おきにマウスを食べて育っている。
        for n in stride(from: 84, through: 7, by: -7) {
            let small = n > 42
            ctx.insert(Meal(on: back(n), prey: .mouse, stage: small ? .hopper : .adult, grams: small ? 18 : 30, outcome: .ate, snake: azuki))
        }
        for n in stride(from: 84, through: 0, by: -7) {
            ctx.insert(Weigh(on: back(n, 9), grams: (300 + Double(84 - n) * 1.45).rounded(), snake: azuki))
        }

        // 脱皮。
        for (n, q) in [(160, ShedQuality.whole), (110, .whole), (62, .pieces), (12, .whole)] {
            ctx.insert(Molt(blueOn: back(n + 9), shedOn: back(n), quality: q, snake: kinako))
        }
        for n in [72, 38] {
            ctx.insert(Molt(blueOn: back(n + 8), shedOn: back(n), quality: .whole, snake: azuki))
        }
        if args.contains("-demoBlue") {
            ctx.insert(Molt(blueOn: back(4), snake: azuki))
        }

        // ケージ。
        for n in stride(from: 27, through: 0, by: -3) {
            let wob = Double(n % 4) * 0.3
            ctx.insert(Climate(at: back(n, 21), hot: 31.5 + wob, cool: 26.0 + wob / 2, humidity: 58 + Double(n % 5), snake: kinako))
            ctx.insert(Climate(at: back(n, 21), hot: 32.0 - wob, cool: 26.5, humidity: 60, snake: azuki))
        }
    }
}
