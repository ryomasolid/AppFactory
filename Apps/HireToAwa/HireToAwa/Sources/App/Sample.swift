import Foundation
import SwiftData

/// スクショ・録画用の見本（保存しない）。
/// `-demo` 見本／`-tab N` 最初のタブ／`-sick` ルビーのヒレのふちが白い・水温低め・水換えおくれ／`-second` ミズキを選ぶ
enum Sample {
    private static var args: [String] { ProcessInfo.processInfo.arguments }
    static var on: Bool { args.contains("-demo") }

    static var startTab: Int {
        guard let i = args.firstIndex(of: "-tab"), i + 1 < args.count else { return 0 }
        return Int(args[i + 1]) ?? 0
    }

    @MainActor
    static func fill(_ ctx: ModelContext, now: Date = Date()) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        func at(_ n: Int, _ h: Int, _ m: Int = 0) -> Date {
            cal.date(bySettingHour: h, minute: m, second: 0, of: Cal.add(-n, today))!
        }
        let sick = args.contains("-sick")
        let hour = cal.component(.hour, from: now)

        let ruby = Betta(name: "ルビー", strain: .halfmoon, sex: .male, liters: 3, heater: true, order: 0)
        let mizuki = Betta(name: "ミズキ", strain: .plakat, sex: .female, liters: 1, heater: true, order: 1)
        ctx.insert(ruby)
        ctx.insert(mizuki)
        UserDefaults.standard.set((args.contains("-second") ? mizuki : ruby).uid.uuidString, forKey: Focus.key)

        // 水換え：ルビーは4日ごとに半分（-sick は前回から6日）、ミズキは2日ごとに全部。
        for n in stride(from: sick ? 30 : 28, through: sick ? 6 : 1, by: -4) {
            ctx.insert(WaterChange(at: at(n, 9), portion: n % 8 == 0 ? .third : .half, betta: ruby))
        }
        for n in stride(from: 26, through: 0, by: -2) where !(n == 0 && hour < 9) {
            ctx.insert(WaterChange(at: at(n, 9, 20), portion: .all, betta: mizuki))
        }

        // 水温：毎朝。-sick はここ2日ヒーターが弱い。
        for n in 0...13 where !(n == 0 && hour < 8) {
            let r = sick && n <= 1 ? 23.6 : 26.4 + Double((n * 7) % 5) * 0.2
            ctx.insert(HeatLog(at: at(n, 8), celsius: r, betta: ruby))
            ctx.insert(HeatLog(at: at(n, 8, 5), celsius: 26.8 + Double((n * 3) % 4) * 0.2, betta: mizuki))
        }

        // ごはん：1日2回・ペレット3粒（ときどきアカムシ）、日曜は絶食日。
        for n in 0...20 {
            let d = at(n, 8)
            let fast = cal.component(.weekday, from: d) == 1
            for b in [ruby, mizuki] {
                if fast {
                    ctx.insert(Meal(at: at(n, 8, 30), food: .fast, pieces: 0, betta: b))
                    continue
                }
                for h in [8, 19] where !(n == 0 && h > hour) {
                    let worm = h == 19 && n % 4 == 2
                    ctx.insert(Meal(at: at(n, h, 30), food: worm ? .bloodworm : .pellet, pieces: worm ? 2 : 3,
                                    leftover: sick && b === ruby && n <= 1 && h == 19, betta: b))
                }
            }
        }

        // ヒレ・からだ・泳ぎ。
        for n in stride(from: 13, through: 0, by: -1) where n % 5 != 3 {
            let l = Look(day: at(n, 9), betta: ruby)
            l.fin = sick && n == 0 ? .frayed : n == 9 ? .clamped : .fine
            l.skin = .clear
            l.swim = sick && n == 0 ? .bottom : n == 9 ? .bottom : .lively
            ctx.insert(l)
            let k = Look(day: at(n, 9), betta: mizuki)
            k.fin = .fine
            k.skin = .clear
            k.swim = .lively
            ctx.insert(k)
        }

        // フレアリングと泡巣（ルビーはオス）。
        for n in [13, 10, 8, 5, 3, 1] {
            ctx.insert(FlareLog(at: at(n, 20), minutes: n % 2 == 0 ? 3 : 5, betta: ruby))
        }
        for n in [18, 11, 4] {
            ctx.insert(NestLog(at: at(n, 7), betta: ruby))
        }
    }
}
